import '../../data/repositories/agents_repository.dart';
import '../../data/wire/agent.dart';
import 'project_bubbles.dart';

sealed class NotifyAction {
  const NotifyAction(this.key);

  /// `machine/terminal`, or [NotifyPolicy.summaryKey].
  final String key;
}

class Show extends NotifyAction {
  const Show(
    super.key, {
    required this.title,
    required this.body,
    this.link,
    this.bubble,
  });

  final String title;
  final String body;

  /// Opens that agent's chat (`pocketdevdesk://agent/<machine>/<terminal>[?run=<run>]`).
  final String? link;

  /// An ask: it may float as its project's bubble, opening on this agent, if the person
  /// allowed it. Null for anything that is not an ask.
  final ProjectBubble? bubble;
}

class Cancel extends NotifyAction {
  const Cancel(super.key);
}

/// What to announce as agents change. Pure: fed the agent list and the time.
///
/// - an agent that starts needing the person is announced; one that already did when
///   watching began is not;
/// - at most [burstMax] in a [burstWindow], then one summary;
/// - one agent at most once per [flapGap];
/// - withdrawn when it stops needing the person or goes away;
/// - nothing is announced while the app is open, and opening it clears them all.
class NotifyPolicy {
  NotifyPolicy({
    this.finished = false,
    this.failures = false,
    this.burstMax = 3,
    this.burstWindow = const Duration(seconds: 30),
    this.flapGap = const Duration(minutes: 1),
  });

  /// Also announce an agent whose turn ended (working, then done or idle).
  final bool finished;

  /// Also announce an agent that reports an error.
  final bool failures;
  final int burstMax;
  final Duration burstWindow;
  final Duration flapGap;

  static const summaryKey = 'summary';

  Map<String, ({Phase phase, String? run, bool stale})>? _phases;
  final _announced = <String, DateTime>{};
  final _shown = <String>{};
  DateTime? _burstStart;
  int _burstCount = 0;
  int _summarised = 0;
  bool _summaryAllAsks = true;

  List<NotifyAction> update(
    List<MachineAgent> agents,
    DateTime now, {
    required bool foreground,
  }) {
    // A plain terminal never needs the person: it is not watched at all.
    final next = {
      for (final a in agents)
        if (a.agent.kind != AgentKind.shell)
          '${a.machineId}/${a.agent.terminal}': a,
    };
    final before = _phases;
    _phases = {
      for (final e in next.entries)
        e.key: (
          phase: e.value.agent.phase,
          run: e.value.agent.runId,
          stale: e.value.stale,
        ),
    };
    if (before == null) return const [];

    final out = <NotifyAction>[];
    if (foreground) {
      out.addAll([for (final k in _shown) Cancel(k)]);
      _shown.clear();
      _summarised = 0;
      _summaryAllAsks = true;
      return out;
    }

    for (final k in before.keys.where((k) => !next.containsKey(k)).toList()) {
      if (_shown.remove(k)) out.add(Cancel(k));
    }

    final candidates = <Show>[];
    final askKeys = <String>{};
    for (final MapEntry(key: k, value: a) in next.entries) {
      final prev = before[k];
      final phase = a.agent.phase;
      final run = a.agent.runId;
      if (prev != null && prev.run != null && run != null && prev.run != run) {
        // A new agent at an old address: its alert's link names the old run.
        if (_shown.remove(k)) out.add(Cancel(k));
        continue;
      }
      final was = prev?.phase;
      final calm = !a.stale && prev?.stale == false;
      if (phase == Phase.needsYou && was != Phase.needsYou) {
        final last = _announced[k];
        if (last != null && now.difference(last) < flapGap) continue;
        candidates.add(_ask(k, a));
        askKeys.add(k);
      } else if (was == Phase.needsYou && phase != Phase.needsYou) {
        if (_shown.remove(k)) out.add(Cancel(k));
      } else if (was == Phase.error && phase != Phase.error) {
        if (_shown.remove(k)) out.add(Cancel(k));
      } else if (!calm) {
        // Across a stale link the change may be old news: start a new baseline.
        continue;
      } else if (failures &&
          was != null &&
          was != Phase.error &&
          phase == Phase.error) {
        final last = _announced[k];
        if (last != null && now.difference(last) < flapGap) continue;
        // Never the error text: it can hold anything, and the lock screen shows it.
        candidates.add(
          Show(
            k,
            title: '${a.agent.title} reported an error',
            body: a.machineName,
            link: agentLink(a),
          ),
        );
      } else if (finished &&
          was == Phase.working &&
          // herdr-core reports a finished turn nobody has looked at as done.
          (phase == Phase.idle || phase == Phase.done)) {
        candidates.add(
          Show(
            k,
            title: '${a.agent.title}: turn ended',
            body: a.machineName,
            link: agentLink(a),
          ),
        );
      }
    }

    if (_burstStart == null || now.difference(_burstStart!) > burstWindow) {
      _burstStart = now;
      _burstCount = 0;
    }
    var extra = 0;
    for (final s in candidates) {
      _announced[s.key] = now;
      if (_burstCount < burstMax) {
        _burstCount++;
        _shown.add(s.key);
        out.add(s);
      } else {
        extra++;
        if (!askKeys.contains(s.key)) _summaryAllAsks = false;
      }
    }
    if (extra > 0) {
      _summarised += extra;
      _shown.add(summaryKey);
      out.add(
        Show(
          summaryKey,
          title: _summaryAllAsks
              ? '$_summarised more agent${_summarised == 1 ? '' : 's'} need${_summarised == 1 ? 's' : ''} you'
              : '$_summarised more agent update${_summarised == 1 ? '' : 's'}',
          body: 'Open PocketDevDesk to see them.',
        ),
      );
    }
    return out;
  }

  Show _ask(String key, MachineAgent a) {
    final ask = a.agent.ask;
    return Show(
      key,
      title: '${a.agent.title} needs you',
      body: [
        a.machineName,
        if (ask != null)
          ask.command?.isNotEmpty == true ? ask.command! : ask.subject,
      ].join(' · '),
      link: agentLink(a),
      bubble: ProjectBubble(
        key: projectKeyOf(a),
        machineId: a.machineId,
        path: projectPathOf(a),
        name: a.agent.projectName,
        lead: a,
        needsYou: true,
      ),
    );
  }
}

/// Opens that agent's chat: a notification's or a home-screen widget's target. Names the
/// agent's run when it has one, so opening it later can tell a replaced agent.
String agentLink(MachineAgent a) {
  final base =
      'pocketdevdesk://agent/${Uri.encodeComponent(a.machineId)}/${Uri.encodeComponent(a.agent.terminal)}';
  final run = a.agent.runId;
  return run == null ? base : '$base?run=${Uri.encodeQueryComponent(run)}';
}

/// The machine, terminal and run a notification's link opens; null for anything else. A
/// link from before runs has no `run`.
({String machineId, String terminal, String? runId})? parseAgentLink(
  String link,
) {
  final u = Uri.tryParse(link);
  if (u == null || u.scheme != 'pocketdevdesk' || u.host != 'agent') {
    return null;
  }
  final parts = u.pathSegments;
  if (parts.length != 2 || parts.any((p) => p.isEmpty)) return null;
  final run = u.queryParameters['run'];
  return (
    machineId: parts[0],
    terminal: parts[1],
    runId: run == null || run.isEmpty ? null : run,
  );
}
