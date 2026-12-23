import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../data/repositories/agents_repository.dart';
import '../../data/repositories/project_info_repository.dart';
import '../../data/services/cache_store.dart';
import '../../data/services/notifier.dart';
import '../../data/services/power_save.dart' as power;
import '../../data/wire/agent.dart';
import '../widgets/widget_painter.dart';
import 'notify_policy.dart';
import 'project_bubbles.dart';

/// Settings › Notifications and the watch behind it. While it is on and an agent is
/// working or needs the person, the app keeps its links open in the background behind
/// a quiet "Watching N agents" service; once nothing is busy it stops, and the links
/// close ([onIdleInBackground]).
class NotifyController extends ChangeNotifier with WidgetsBindingObserver {
  NotifyController({
    required this.notifier,
    required this.source,
    required this.prefs,
    this.onIdleInBackground,
    this.recents,
    this.info,
    this.paintLogo = paintBubbleIcon,
    this.clock = DateTime.now,
  });

  final Notifier notifier;
  final AgentsSource source;
  final PrefStore prefs;
  final VoidCallback? onIdleInBackground;

  /// What the person had open last, for the order of the bubbles.
  final RecentAgents? recents;

  /// Project logos for the bubbles; initials without it.
  final ProjectInfoBackend? info;
  final Future<Uint8List?> Function(ProjectLook) paintLogo;
  final DateTime Function() clock;

  static const _enabledKey = 'notify.enabled';
  static const _finishedKey = 'notify.finished';
  static const _failuresKey = 'notify.failures';
  static const _bubblesKey = 'notify.bubbles';
  static const _batteryKey = 'notify.battery_asked';

  bool enabled = false;
  bool finished = false;
  bool failures = false;

  /// Projects with an agent float over other apps as chat bubbles.
  bool bubbles = false;

  /// On, but Android floats only the chats the person picks, one tap each.
  bool bubblesPicked = false;

  /// Why it is off after being turned on: the permission was refused.
  String? refused;

  NotifyPolicy _policy = NotifyPolicy();
  List<MachineAgent> _last = const [];
  bool _foreground = true;
  bool _watching = false;
  String? _watchText;
  bool _watchLock = true;

  /// Battery saver is on: the watch checks less often and holds no wake lock.
  bool get powerSave => power.powerSave.value;
  StreamSubscription<List<MachineAgent>>? _sub;

  /// The service's line for an open preview, or null.
  String? _preview;

  /// Busy: an agent is working or needs the person, as last known. A stale one counts
  /// for [staleGrace] after its machine dropped: a link that drops for a moment in the
  /// background must keep reconnecting behind the service, but a machine that stays
  /// offline must not keep the radio up for good. A stale copy never seen to drop
  /// (saved from an earlier run) does not count.
  bool get _busy => _last.any(_counts);

  /// How long a working agent on a dropped machine keeps the watch going.
  static const staleGrace = Duration(minutes: 10);

  bool _counts(MachineAgent a) =>
      a.agent.kind != AgentKind.shell &&
      (a.agent.phase == Phase.working || a.agent.phase == Phase.needsYou) &&
      (!a.stale || _graceEnd(a)?.isAfter(clock()) == true);

  DateTime? _graceEnd(MachineAgent a) => a.seenAt?.add(staleGrace);

  /// Looks again when the grace of a stale agent that keeps the watch going ends.
  Timer? _recheck;

  /// Whether links should stay open when the app goes to the background.
  bool get shouldWatch => enabled && _busy;

  Future<void> load() async {
    enabled = await prefs.read(_enabledKey) == '1';
    finished = await prefs.read(_finishedKey) == '1';
    failures = await prefs.read(_failuresKey) == '1';
    bubbles = await prefs.read(_bubblesKey) == '1';
    notifier.bubbles = bubbles;
    _policy = _newPolicy();
    notifyListeners();
    await _checkFloat();
  }

  /// Looks again whether every chat floats, and posts them again once they all may.
  Future<void> _checkFloat() async {
    final picked = bubbles && !await notifier.allFloat();
    if (picked == bubblesPicked) return;
    bubblesPicked = picked;
    notifyListeners();
    if (!picked) {
      _bubbleSig = null;
      await _syncBubbles(cancelled: true);
    }
  }

  /// Android's bubble page, where "All conversations can bubble" is one tap.
  Future<void> openBubbleSettings() => notifier.openBubbleSettings();

  NotifyPolicy _newPolicy() =>
      NotifyPolicy(finished: finished, failures: failures);

  void start() {
    power.powerSave.addListener(_powerSaveChanged);
    _sub = source.agents.listen((list) {
      _last = list;
      unawaited(_apply());
    });
  }

  void _powerSaveChanged() {
    notifyListeners();
    unawaited(_apply());
  }

  Future<void> setEnabled(bool on) async {
    refused = null;
    if (on && !await notifier.requestPermission()) {
      refused =
          'Notifications are turned off for PocketDevDesk in Android settings.';
      enabled = false;
      notifyListeners();
      return;
    }
    enabled = on;
    _policy = _newPolicy();
    notifyListeners();
    await prefs.write(_enabledKey, on ? '1' : '0');
    if (on && await prefs.read(_batteryKey) != '1') {
      await prefs.write(_batteryKey, '1');
      await notifier.askBatteryExemption();
    }
    await _apply();
  }

  /// Shows [line] in the keep-alive service while a preview is open, with a Close
  /// button, whether or not notifications are on; null when it has closed.
  Future<void> setPreview(String? line) async {
    if (line == _preview) return;
    _preview = line;
    await _apply();
  }

  Future<void> setFinished(bool on) async {
    finished = on;
    _policy = _newPolicy();
    notifyListeners();
    await prefs.write(_finishedKey, on ? '1' : '0');
  }

  Future<void> setBubbles(bool on) async {
    bubbles = on;
    notifier.bubbles = on;
    notifyListeners();
    await prefs.write(_bubblesKey, on ? '1' : '0');
    await _checkFloat();
    if (bubblesPicked) await notifier.openBubbleSettings();
  }

  Future<void> setFailures(bool on) async {
    failures = on;
    _policy = _newPolicy();
    notifyListeners();
    await prefs.write(_failuresKey, on ? '1' : '0');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final fg = state == AppLifecycleState.resumed;
    if (fg == _foreground) return;
    _foreground = fg;
    // Back from Android's settings: the person may have let every chat float.
    if (fg) unawaited(_checkFloat());
    unawaited(_apply());
  }

  /// What the bubbles last showed, as keys and leads in order: the same again is not re-posted.
  String? _bubbleSig;

  Future<void> _syncBubbles({required bool cancelled}) async {
    // Posted while the app is open: Android floats only what a foreground app posts, and a
    // bubble then stays afloat after the app goes behind.
    final want = enabled && bubbles;
    final plan = want
        ? planBubbles(_last, await recents?.read() ?? const {})
        : const <ProjectBubble>[];
    final logos = <String, Uint8List>{};
    for (final b in plan) {
      if (await _logo(b) case final l?) logos[b.key] = l;
    }
    final sig = plan
        .map((b) => '${b.key}>${b.lead.agent.terminal}>${logos[b.key]?.length}')
        .join('|');
    // Taking an ask down takes its bubble with it: post the quiet one again.
    if (sig == _bubbleSig && !cancelled) return;
    if (_bubbleSig == null && plan.isEmpty) return;
    _bubbleSig = plan.isEmpty ? null : sig;
    await notifier.syncProjects(plan, logos: logos);
  }

  /// Per project, the logo last drawn and its icon.
  final _icons = <String, (Uint8List, Uint8List?)>{};
  final _asked = <String>{};

  Future<Uint8List?> _logo(ProjectBubble b) async {
    final logo = info?.cached(b.machineId, b.path)?.logo;
    if (logo == null) {
      if (info != null && _asked.add(b.key)) {
        // Not known yet: ask once, and post again with the logo when it comes.
        unawaited(
          info!.load(b.machineId, b.path).then((got) {
            if (got?.logo != null) unawaited(_syncBubbles(cancelled: false));
          }, onError: (Object _) {}),
        );
      }
      return null;
    }
    final had = _icons[b.key];
    if (had != null && identical(had.$1, logo)) return had.$2;
    final look = ProjectLook(
      name: b.name,
      logo: logo,
      logoIsSvg: info!.cached(b.machineId, b.path)?.logoIsSvg ?? false,
    );
    final icon = await paintLogo(look);
    _icons[b.key] = (logo, icon);
    return icon;
  }

  Future<void> _apply() async {
    var cancelled = false;
    if (enabled) {
      for (final a in _policy.update(_last, clock(), foreground: _foreground)) {
        switch (a) {
          case final Show s:
            await notifier.show(s);
          case Cancel(:final key):
            cancelled = true;
            await notifier.cancel(key);
        }
      }
    }
    await _syncBubbles(cancelled: cancelled);
    final watch = enabled && !_foreground && _busy;
    _recheck?.cancel();
    _recheck = null;
    if (watch) {
      final ends = _last.where((a) => a.stale && _counts(a)).map(_graceEnd);
      final next = ends.nonNulls.fold<DateTime?>(
        null,
        (m, e) => m == null || e.isBefore(m) ? e : m,
      );
      if (next != null) {
        _recheck = Timer(next.difference(clock()), () => unawaited(_apply()));
      }
    }
    final parts = [
      ?_preview,
      if (watch) _watchLine(),
      if (watch && powerSave) 'battery saver: checks less often',
    ];
    if (parts.isNotEmpty) {
      final text = parts.join(' · ');
      final lock = !powerSave;
      if (!_watching || text != _watchText || lock != _watchLock) {
        _watching = true;
        _watchText = text;
        _watchLock = lock;
        await notifier.startWatching(
          text,
          closeAction: _preview != null,
          wakeLock: lock,
        );
      }
    } else if (_watching) {
      await _stop();
      if (!_foreground) onIdleInBackground?.call();
    }
  }

  String _watchLine() {
    final n = _last
        .where(
          (a) =>
              a.agent.kind != AgentKind.shell &&
              !a.stale &&
              a.agent.phase != Phase.idle,
        )
        .length;
    return 'Watching $n agent${n == 1 ? '' : 's'}';
  }

  Future<void> _stop() async {
    _watching = false;
    _watchText = null;
    await notifier.stopWatching();
  }

  @override
  void dispose() {
    power.powerSave.removeListener(_powerSaveChanged);
    _recheck?.cancel();
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
