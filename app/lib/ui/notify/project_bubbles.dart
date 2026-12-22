import 'dart:convert';

import '../../data/repositories/agents_repository.dart';
import '../../data/services/cache_store.dart';
import '../../data/wire/agent.dart';

/// One floating chat head: a project (a folder on a machine) with a live agent in it.
class ProjectBubble {
  const ProjectBubble({
    required this.key,
    required this.machineId,
    required this.path,
    required this.name,
    required this.lead,
    required this.needsYou,
  });

  /// `machine/path`: the same project is always the same bubble.
  final String key;
  final String machineId;
  final String path;
  final String name;

  /// The agent the bubble opens on: the one touched last.
  final MachineAgent lead;
  final bool needsYou;

  String get link =>
      projectLink(machineId, path, terminal: lead.agent.terminal);
}

/// The projects with a live agent, the one worked on last first, at most [max] of them
/// (Android folds the rest of a stack away anyway). [touched] is when the person last had
/// each agent (`machine/terminal`) open, in epoch ms; an agent never opened from the phone
/// counts by when its log was last written.
List<ProjectBubble> planBubbles(
  List<MachineAgent> all,
  Map<String, int> touched, {
  int max = 5,
}) {
  int recency(MachineAgent a) =>
      touched['${a.machineId}/${a.agent.terminal}'] ??
      a.agent.activeMs ??
      a.agent.phaseSinceMs;
  final byProject = <String, List<MachineAgent>>{};
  for (final a in all) {
    if (a.agent.kind == AgentKind.shell || a.stale) continue;
    byProject.putIfAbsent(projectKeyOf(a), () => []).add(a);
  }
  final out = <(int, ProjectBubble)>[];
  for (final e in byProject.entries) {
    final live = e.value.where(
      (a) => a.agent.phase == Phase.working || a.agent.phase == Phase.needsYou,
    );
    if (live.isEmpty) continue;
    // The agent touched last, among all of the project's, so the bubble opens where the
    // person was; one that asks wins over that, it is why they come.
    final asking = live.where((a) => a.agent.phase == Phase.needsYou);
    final pool = asking.isNotEmpty ? asking : e.value;
    final lead = pool.reduce((a, b) => recency(b) > recency(a) ? b : a);
    final newest = e.value.map(recency).reduce((a, b) => a > b ? a : b);
    out.add((
      newest,
      ProjectBubble(
        key: e.key,
        machineId: lead.machineId,
        path: projectPathOf(lead),
        name: lead.agent.projectName,
        lead: lead,
        needsYou: asking.isNotEmpty,
      ),
    ));
  }
  out.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final (_, b) in out.take(max)) b];
}

String projectPathOf(MachineAgent a) {
  final p = a.agent.projectRoot ?? a.agent.cwd;
  return p.length > 1 && p.endsWith('/') ? p.substring(0, p.length - 1) : p;
}

String projectKeyOf(MachineAgent a) => '${a.machineId}/${projectPathOf(a)}';

/// Opens a project's floating chat, on [terminal] when given.
String projectLink(String machineId, String path, {String? terminal}) {
  final base =
      'pocketdevdesk://project/${Uri.encodeComponent(machineId)}/${Uri.encodeComponent(path)}';
  return terminal == null
      ? base
      : '$base?agent=${Uri.encodeQueryComponent(terminal)}';
}

({String machineId, String path, String? terminal})? parseProjectLink(
  String link,
) {
  final u = Uri.tryParse(link);
  if (u == null || u.scheme != 'pocketdevdesk' || u.host != 'project') {
    return null;
  }
  final parts = u.pathSegments;
  if (parts.length != 2 || parts.any((p) => p.isEmpty)) return null;
  final t = u.queryParameters['agent'];
  return (
    machineId: parts[0],
    path: parts[1],
    terminal: t == null || t.isEmpty ? null : t,
  );
}

/// When each agent was last open in a chat on this phone, kept in the prefs so the app and
/// the bubble (two engines) agree on what was touched last.
class RecentAgents {
  RecentAgents(this.prefs, {this.clock = DateTime.now});

  final PrefStore prefs;
  final DateTime Function() clock;
  static const _key = 'bubbles.recent';
  static const _keep = 60;

  Future<Map<String, int>> read() async {
    final raw = await prefs.read(_key);
    if (raw == null) return {};
    try {
      return {
        for (final e in (jsonDecode(raw) as Map).entries)
          if (e.value case final int ms) e.key as String: ms,
      };
    } on FormatException {
      return {};
    }
  }

  Future<void> touch(String machineId, String terminal) async {
    final all = await read();
    all['$machineId/$terminal'] = clock().millisecondsSinceEpoch;
    final newest = all.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    await prefs.write(
      _key,
      jsonEncode({for (final e in newest.take(_keep)) e.key: e.value}),
    );
  }
}
