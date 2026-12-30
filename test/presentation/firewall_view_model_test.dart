import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zelomuro/features/firewall/data/pigeon/firewall_api.g.dart';
import 'package:zelomuro/features/firewall/domain/entities/firewall_models.dart';
import 'package:zelomuro/features/firewall/presentation/firewall_view_model.dart';
import 'package:zelomuro/features/storage/presentation/storage_view_model.dart';

import '../helpers/fake_firewall_data_source.dart';
import '../helpers/fake_storage_data_source.dart';

void main() {
  ProviderContainer createContainer(FakeFirewallDataSource fake) {
    final container = ProviderContainer(
      overrides: [
        firewallDataSourceProvider.overrideWithValue(fake),
        storageDataSourceProvider.overrideWithValue(FakeStorageDataSource()),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('starts, updates status via listener, and handles revoke', () async {
    final fake = FakeFirewallDataSource();
    final container = createContainer(fake);
    final initial = await container.read(firewallViewModelProvider.future);
    expect(initial.status.state, FirewallTunnelState.stopped);

    final vm = container.read(firewallViewModelProvider.notifier);
    final outcome = await vm.startFirewall();
    expect(outcome, FirewallStartOutcome.started);
    expect(
      container.read(firewallViewModelProvider).value!.status.state,
      FirewallTunnelState.active,
    );

    fake.emitStatus(
      FirewallStatusSnapshot(
        state: VpnTunnelState.revoked,
        activeNetwork: NetworkTransport.none,
        bytesIn: 200,
        bytesOut: 120,
        bytesBlocked: 80,
        blockedCount: 2,
        allowedCount: 3,
        unidentifiedCount: 1,
        perAppAttributionSupported: false,
        loggingEnabled: false,
      ),
    );
    final revoked = container.read(firewallViewModelProvider).value!.status;
    expect(revoked.state, FirewallTunnelState.revoked);
    expect(revoked.isActive, isFalse);
    expect(revoked.bytesOut, 120);
    expect(revoked.bytesBlocked, 80);
    expect(revoked.bytesAttemptedOut, 200);
    expect(revoked.unidentifiedCount, 1);
    expect(revoked.perAppAttributionSupported, isFalse);
  });

  test('toggles per-app allow/block rules and reloads after wipe', () async {
    final fake = FakeFirewallDataSource();
    final container = createContainer(fake);
    await container.read(firewallViewModelProvider.future);
    final vm = container.read(firewallViewModelProvider.notifier);

    await vm.setAppAllowed('example.chat', allow: false);
    expect(
      container
          .read(firewallViewModelProvider)
          .value!
          .isBlocked('example.chat'),
      isTrue,
    );
    expect(
      container.read(firewallViewModelProvider).value!.blockedRuleCount,
      1,
    );

    // Simulate native wipe clearing rules & tracker overrides.
    await fake.setAppRule('example.chat', FirewallAction.allow);
    await vm.reloadFromHost();
    expect(
      container
          .read(firewallViewModelProvider)
          .value!
          .isBlocked('example.chat'),
      isFalse,
    );
    expect(
      container.read(firewallViewModelProvider).value!.blockedRuleCount,
      0,
    );
  });

  test('controls optional flow logging and clear', () async {
    final fake = FakeFirewallDataSource();
    fake.flows.add(
      TrafficFlowRecord(
        timestampMs: 1_700_000_000_000,
        attribution: FlowAttributionKind.unknown,
        sharedPackages: const [],
        destinationIp: '198.51.100.1',
        destinationPort: 443,
        protocol: 'TCP',
        bytesOut: 120,
        bytesIn: 0,
        action: FirewallAction.allow,
        reason: 'unknown_uid_allowed',
      ),
    );
    final container = createContainer(fake);
    final initial = await container.read(firewallViewModelProvider.future);
    expect(initial.status.loggingEnabled, isFalse);
    expect(initial.flows, isEmpty);

    final vm = container.read(firewallViewModelProvider.notifier);
    await vm.setFlowLoggingEnabled(true);
    expect(
      container.read(firewallViewModelProvider).value!.status.loggingEnabled,
      isTrue,
    );
    expect(container.read(firewallViewModelProvider).value!.flows.length, 1);

    await vm.clearFlows();
    expect(container.read(firewallViewModelProvider).value!.flows, isEmpty);
  });

  test('supports tracker alert allow-domain undo and re-block', () async {
    final fake = FakeFirewallDataSource();
    fake.blockedTrackerCount = 1;
    fake.alerts.add(
      TrackerAlertRecord(
        id: 'a1',
        timestampMs: 1_700_000_000_000,
        domain: 'ads.tracker.example',
        matchedRule: 'tracker.example',
        category: 'test_rule',
        attribution: FlowAttributionKind.app,
        packageName: 'example.app',
        appLabel: 'Example App',
        sharedPackages: const [],
        overridden: false,
      ),
    );
    final container = createContainer(fake);
    final initial = await container.read(firewallViewModelProvider.future);
    expect(initial.trackerStatus.bundledRuleCount, 26);
    expect(initial.alerts.first.overridden, isFalse);

    final vm = container.read(firewallViewModelProvider.notifier);
    await vm.allowDomain('ads.tracker.example');
    expect(
      container.read(firewallViewModelProvider).value!.alerts.first.overridden,
      isTrue,
    );

    await vm.removeDomainOverride('ads.tracker.example');
    expect(
      container.read(firewallViewModelProvider).value!.alerts.first.overridden,
      isFalse,
    );

    await vm.setTrackerBlockingEnabled(false);
    expect(
      container
          .read(firewallViewModelProvider)
          .value!
          .trackerStatus
          .trackerBlockingEnabled,
      isFalse,
    );
  });
}
