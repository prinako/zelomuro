import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../storage/presentation/storage_view_model.dart';
import '../data/firewall_platform_data_source.dart';
import '../data/firewall_repository_impl.dart';
import '../domain/entities/firewall_models.dart';
import '../domain/repositories/firewall_repository.dart';

@immutable
class FirewallViewState {
  const FirewallViewState({
    this.status = const FirewallStatus(),
    this.rules = const {},
    this.flows = const [],
    this.trackerStatus = const TrackerStatus(),
    this.alerts = const [],
    this.gaps = const [],
    this.searchQuery = '',
    this.showSystemApps = false,
  });

  final FirewallStatus status;
  final Map<String, FirewallPolicyAction> rules;
  final List<TrafficFlow> flows;
  final TrackerStatus trackerStatus;
  final List<TrackerAlert> alerts;
  final List<MonitoringGap> gaps;
  final String searchQuery;
  final bool showSystemApps;

  bool isBlocked(String packageName) =>
      rules[packageName] == FirewallPolicyAction.block;

  int get blockedRuleCount =>
      rules.values.where((a) => a == FirewallPolicyAction.block).length;

  FirewallViewState copyWith({
    FirewallStatus? status,
    Map<String, FirewallPolicyAction>? rules,
    List<TrafficFlow>? flows,
    TrackerStatus? trackerStatus,
    List<TrackerAlert>? alerts,
    List<MonitoringGap>? gaps,
    String? searchQuery,
    bool? showSystemApps,
  }) {
    return FirewallViewState(
      status: status ?? this.status,
      rules: rules ?? this.rules,
      flows: flows ?? this.flows,
      trackerStatus: trackerStatus ?? this.trackerStatus,
      alerts: alerts ?? this.alerts,
      gaps: gaps ?? this.gaps,
      searchQuery: searchQuery ?? this.searchQuery,
      showSystemApps: showSystemApps ?? this.showSystemApps,
    );
  }
}

final firewallDataSourceProvider = Provider<FirewallPlatformDataSource>(
  (ref) => PigeonFirewallDataSource(),
);

final firewallRepositoryProvider = Provider<FirewallRepository>(
  (ref) => FirewallRepositoryImpl(ref.watch(firewallDataSourceProvider)),
);

class FirewallViewModel extends AsyncNotifier<FirewallViewState> {
  @override
  Future<FirewallViewState> build() async {
    final repo = ref.watch(firewallRepositoryProvider);
    repo.listenStatusChanges(_onStatusChanged);
    ref.onDispose(repo.stopListening);

    final status = await repo.getStatus();
    final rules = await repo.getRules();
    final trackerStatus = await repo.getTrackerStatus();
    final alerts = await repo.getTrackerAlerts();
    final gaps = await repo.getMonitoringGaps();
    final flows = status.loggingEnabled
        ? await repo.getRecentFlows()
        : const <TrafficFlow>[];

    return FirewallViewState(
      status: status,
      rules: rules,
      flows: flows,
      trackerStatus: trackerStatus,
      alerts: alerts,
      gaps: gaps,
    );
  }

  void _onStatusChanged(FirewallStatus status) {
    final current = state.asData?.value;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(status: status));
  }

  Future<FirewallStartOutcome> startFirewall() async {
    final repo = ref.read(firewallRepositoryProvider);
    return repo.startFirewall();
  }

  Future<void> stopFirewall() async {
    final repo = ref.read(firewallRepositoryProvider);
    await repo.stopFirewall();
    await refreshTelemetry();
  }

  Future<void> setAppAllowed(String packageName, {required bool allow}) async {
    final repo = ref.read(firewallRepositoryProvider);
    final action = allow
        ? FirewallPolicyAction.allow
        : FirewallPolicyAction.block;
    await repo.setAppRule(packageName, action);

    final current = state.asData?.value;
    if (current != null) {
      final updated = Map<String, FirewallPolicyAction>.from(current.rules);
      if (allow) {
        updated.remove(packageName);
      } else {
        updated[packageName] = FirewallPolicyAction.block;
      }
      state = AsyncData(current.copyWith(rules: updated));
    }
    await ref.read(storageViewModelProvider.notifier).refreshStatus();
  }

  Future<void> setTrackerBlockingEnabled(bool enabled) async {
    final repo = ref.read(firewallRepositoryProvider);
    await repo.setTrackerBlockingEnabled(enabled);
    final trackerStatus = await repo.getTrackerStatus();
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(current.copyWith(trackerStatus: trackerStatus));
    }
    await ref.read(storageViewModelProvider.notifier).refreshStatus();
  }

  Future<void> allowDomain(String domain) async {
    final repo = ref.read(firewallRepositoryProvider);
    await repo.allowDomain(domain);
    await refreshTelemetry();
    await ref.read(storageViewModelProvider.notifier).refreshStatus();
  }

  Future<void> removeDomainOverride(String domain) async {
    final repo = ref.read(firewallRepositoryProvider);
    await repo.removeDomainOverride(domain);
    await refreshTelemetry();
    await ref.read(storageViewModelProvider.notifier).refreshStatus();
  }

  Future<void> clearAlerts() async {
    final repo = ref.read(firewallRepositoryProvider);
    await repo.clearAlerts();
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(current.copyWith(alerts: const []));
    }
  }

  Future<void> setFlowLoggingEnabled(bool enabled) async {
    final repo = ref.read(firewallRepositoryProvider);
    await repo.setFlowLoggingEnabled(enabled);

    final current = state.asData?.value;
    if (current != null) {
      final flows = enabled ? await repo.getRecentFlows() : current.flows;
      state = AsyncData(
        current.copyWith(
          status: current.status.copyWith(loggingEnabled: enabled),
          flows: flows,
        ),
      );
    }
    await ref.read(storageViewModelProvider.notifier).refreshStatus();
  }

  Future<void> reloadFromHost() async {
    final repo = ref.read(firewallRepositoryProvider);
    final status = await repo.getStatus();
    final rules = await repo.getRules();
    final trackerStatus = await repo.getTrackerStatus();
    final alerts = await repo.getTrackerAlerts();
    final gaps = await repo.getMonitoringGaps();
    final flows = status.loggingEnabled
        ? await repo.getRecentFlows()
        : const <TrafficFlow>[];
    final current = state.asData?.value;
    state = AsyncData(
      FirewallViewState(
        status: status,
        rules: rules,
        flows: flows,
        trackerStatus: trackerStatus,
        alerts: alerts,
        gaps: gaps,
        searchQuery: current?.searchQuery ?? '',
        showSystemApps: current?.showSystemApps ?? false,
      ),
    );
  }

  Future<void> refreshFlows() async {
    final repo = ref.read(firewallRepositoryProvider);
    final flows = await repo.getRecentFlows();
    final trackerStatus = await repo.getTrackerStatus();
    final alerts = await repo.getTrackerAlerts();
    final gaps = await repo.getMonitoringGaps();
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          flows: flows,
          trackerStatus: trackerStatus,
          alerts: alerts,
          gaps: gaps,
        ),
      );
    }
  }

  Future<void> refreshTelemetry() async {
    final repo = ref.read(firewallRepositoryProvider);
    final trackerStatus = await repo.getTrackerStatus();
    final alerts = await repo.getTrackerAlerts();
    final gaps = await repo.getMonitoringGaps();
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          trackerStatus: trackerStatus,
          alerts: alerts,
          gaps: gaps,
        ),
      );
    }
  }

  Future<void> clearFlows() async {
    final repo = ref.read(firewallRepositoryProvider);
    await repo.clearFlows();
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(current.copyWith(flows: const []));
    }
  }

  void setSearchQuery(String query) {
    final current = state.asData?.value;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(searchQuery: query));
  }

  void setShowSystemApps(bool value) {
    final current = state.asData?.value;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(showSystemApps: value));
  }
}

final firewallViewModelProvider =
    AsyncNotifierProvider<FirewallViewModel, FirewallViewState>(
      FirewallViewModel.new,
    );
