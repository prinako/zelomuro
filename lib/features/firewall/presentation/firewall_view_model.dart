import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
    this.searchQuery = '',
    this.showSystemApps = false,
  });

  final FirewallStatus status;
  final Map<String, FirewallPolicyAction> rules;
  final List<TrafficFlow> flows;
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
    String? searchQuery,
    bool? showSystemApps,
  }) {
    return FirewallViewState(
      status: status ?? this.status,
      rules: rules ?? this.rules,
      flows: flows ?? this.flows,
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
    final flows = status.loggingEnabled
        ? await repo.getRecentFlows()
        : const <TrafficFlow>[];

    return FirewallViewState(status: status, rules: rules, flows: flows);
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
  }

  Future<void> refreshFlows() async {
    final repo = ref.read(firewallRepositoryProvider);
    final flows = await repo.getRecentFlows();
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(current.copyWith(flows: flows));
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
