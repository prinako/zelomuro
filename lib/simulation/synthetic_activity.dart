import 'simulated.dart';

enum SimulatedEventKind {
  observedBlocked,
  observedAllowed,
  observedPermChange,
  inferredRisk,
  osLimit,
  monitoringGap,
}

class SimulatedActivityEvent {
  const SimulatedActivityEvent({
    required this.id,
    required this.kind,
    this.monospaceTitle = false,
  });

  final String id;
  final SimulatedEventKind kind;
  final bool monospaceTitle;
}

const Simulated<List<SimulatedActivityEvent>> kSimulatedActivityEvents =
    Simulated([
      SimulatedActivityEvent(
        id: 'tracker',
        kind: SimulatedEventKind.observedBlocked,
        monospaceTitle: true,
      ),
      SimulatedActivityEvent(
        id: 'spike',
        kind: SimulatedEventKind.inferredRisk,
      ),
      SimulatedActivityEvent(id: 'gap', kind: SimulatedEventKind.monitoringGap),
      SimulatedActivityEvent(id: 'system', kind: SimulatedEventKind.osLimit),
      SimulatedActivityEvent(
        id: 'perm',
        kind: SimulatedEventKind.observedPermChange,
      ),
      SimulatedActivityEvent(
        id: 'allowed',
        kind: SimulatedEventKind.observedAllowed,
        monospaceTitle: true,
      ),
    ]);
