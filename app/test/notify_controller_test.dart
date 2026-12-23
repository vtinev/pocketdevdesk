import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketdevdesk/data/repositories/agents_repository.dart';
import 'package:pocketdevdesk/data/repositories/project_info_repository.dart';
import 'package:pocketdevdesk/data/services/notifier.dart';
import 'package:pocketdevdesk/data/services/power_save.dart';
import 'package:pocketdevdesk/data/wire/agent.dart';
import 'package:pocketdevdesk/data/wire/project_info.dart';
import 'package:pocketdevdesk/ui/notify/notify_controller.dart';
import 'package:pocketdevdesk/ui/mods/mods_controller.dart';
import 'package:pocketdevdesk/ui/notify/notify_policy.dart';
import 'package:pocketdevdesk/ui/notify/project_bubbles.dart';
import 'package:pocketdevdesk/ui/settings/settings_screen.dart';
import 'package:pocketdevdesk/ui/theme/theme_controller.dart';

import 'support/home_fakes.dart';
import 'support/mods_fakes.dart';

class FakeNotifier implements Notifier {
  bool grant = true;
  final log = <String>[];
  final shows = <Show>[];
  bool bubbles = false;

  @override
  Future<bool> requestPermission() async {
    log.add('permission');
    return grant;
  }

  @override
  Future<void> show(Show s) async {
    shows.add(s);
    log.add('show ${s.key}');
  }

  @override
  Future<void> cancel(String key) async => log.add('cancel $key');

  bool all = true;

  @override
  Future<bool> allFloat() async => all;

  @override
  Future<void> openBubbleSettings() async => log.add('bubble settings');

  final synced = <List<String>>[];

  final syncedLogos = <Map<String, Uint8List>>[];

  @override
  Future<void> syncProjects(
    List<ProjectBubble> projects, {
    Map<String, Uint8List> logos = const {},
  }) async {
    syncedLogos.add(logos);
    synced.add([for (final p in projects) '${p.key}>${p.lead.agent.terminal}']);
  }

  @override
  Future<void> startWatching(
    String text, {
    bool closeAction = false,
    bool wakeLock = true,
  }) async => log.add(
    'watch $text${closeAction ? ' +close' : ''}${wakeLock ? '' : ' -lock'}',
  );

  @override
  Stream<void> get closePressed => const Stream.empty();

  @override
  Future<void> stopWatching() async => log.add('stop');

  @override
  Future<void> askBatteryExemption() async => log.add('battery');
}

/// Knows no logo until one is loaded.
class LaterInfo implements ProjectInfoBackend {
  final _known = <String, ProjectInfo>{};
  var loads = 0;
  @override
  ProjectInfo? cached(String machineId, String path) => _known[path];
  @override
  Future<ProjectInfo?> load(String machineId, String path) async {
    loads++;
    return _known[path] = ProjectInfo(
      logo: Uint8List.fromList([1, 2, 3]),
      logoName: 'logo.png',
    );
  }

  @override
  Stream<String> get machineReady => const Stream.empty();
}

class StreamSource extends FakeSource {
  StreamSource() : super([]);
  final ctrl = StreamController<List<MachineAgent>>.broadcast();

  @override
  Stream<List<MachineAgent>> get agents => ctrl.stream;
}

MachineAgent erred(String t) => onMachine('m1', agent(t, phase: Phase.error));
MachineAgent busy(String t) => onMachine('m1', agent(t, phase: Phase.working));
MachineAgent asks(String t) =>
    onMachine('m1', agent(t, phase: Phase.needsYou, ask: ask()));
MachineAgent rests(String t) => onMachine('m1', agent(t));

void main() {
  late FakeNotifier n;
  late StreamSource src;
  late NotifyController c;
  late MemoryPrefs prefs;
  var idled = 0;
  var now = DateTime(2026, 12, 16, 12);

  Future<void> feed(List<MachineAgent> l) async {
    src.ctrl.add(l);
    await pumpEventQueue();
  }

  setUp(() async {
    n = FakeNotifier();
    src = StreamSource();
    idled = 0;
    prefs = MemoryPrefs();
    c = NotifyController(
      notifier: n,
      source: src,
      prefs: prefs,
      onIdleInBackground: () => idled++,
      clock: () => now,
    );
    await c.load();
    c.start();
    final mine = c;
    addTearDown(() {
      powerSave.value = false;
      mine.dispose();
    });
  });

  test('off_does_nothing', () async {
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await feed([busy('t1')]);
    await feed([asks('t1')]);
    expect(n.log, isEmpty);
    expect(c.shouldWatch, isFalse);
  });

  test('refused_permission_keeps_it_off_with_the_reason', () async {
    n.grant = false;
    await c.setEnabled(true);
    expect(c.enabled, isFalse);
    expect(c.refused, isNotNull);
  });

  test('turning_it_on_asks_for_the_battery_exemption_once', () async {
    await c.setEnabled(true);
    await c.setEnabled(false);
    await c.setEnabled(true);
    expect(n.log.where((l) => l == 'battery'), hasLength(1));
  });

  test('watches_in_the_background_only_while_an_agent_is_busy', () async {
    await c.setEnabled(true);
    n.log.clear();
    await feed([busy('t1'), rests('t2')]);
    expect(n.log, isEmpty, reason: 'not while the app is open');
    expect(c.shouldWatch, isTrue, reason: 'links stay up when it goes away');
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();
    expect(n.log, ['watch Watching 1 agent']);
    await feed([asks('t1'), rests('t2')]);
    expect(n.log.last, 'show m1/t1');
    await feed([rests('t1'), rests('t2')]);
    expect(n.log.sublist(n.log.length - 2), ['cancel m1/t1', 'stop']);
    expect(idled, 1, reason: 'nothing to watch: the links can close');
    expect(c.shouldWatch, isFalse);
  });

  test('a_dropped_link_in_the_background_keeps_watching', () async {
    // The radio drops for a moment: the agents turn stale. Stopping now would close the
    // links for good, and nothing would be announced until the app is opened again.
    await c.setEnabled(true);
    await feed([busy('t1')]);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();
    await feed([
      onMachine(
        'm1',
        agent('t1', phase: Phase.working),
        stale: true,
        seenAt: now,
      ),
    ]);
    expect(idled, 0, reason: 'the links keep reconnecting behind the service');
    expect(c.shouldWatch, isTrue);
    expect(n.log, isNot(contains('stop')));
  });

  test('a_machine_that_stays_offline_stops_the_watch_after_a_while', () {
    fakeAsync((async) {
      final start = DateTime(2026, 12, 16, 12);
      final c = NotifyController(
        notifier: n,
        source: src,
        prefs: prefs,
        onIdleInBackground: () => idled++,
        clock: () => start.add(async.elapsed),
      )..start();
      unawaited(c.setEnabled(true));
      async.flushMicrotasks();
      src.ctrl.add([busy('t1')]);
      c.didChangeAppLifecycleState(AppLifecycleState.paused);
      async.flushMicrotasks();
      src.ctrl.add([
        onMachine(
          'm1',
          agent('t1', phase: Phase.working),
          stale: true,
          seenAt: start,
        ),
      ]);
      async.flushMicrotasks();
      async.elapse(NotifyController.staleGrace - const Duration(seconds: 1));
      expect(c.shouldWatch, isTrue, reason: 'still within the grace');
      expect(n.log, isNot(contains('stop')));
      async.elapse(const Duration(seconds: 1));
      expect(c.shouldWatch, isFalse);
      expect(n.log.last, 'stop');
      expect(idled, 1, reason: 'the links can close');
      c.dispose();
    });
  });

  test('a_saved_copy_never_seen_to_drop_does_not_keep_the_watch', () async {
    await c.setEnabled(true);
    await feed([
      onMachine('m1', agent('t1', phase: Phase.working), stale: true),
    ]);
    expect(c.shouldWatch, isFalse);
  });

  test('coming_back_stops_watching_and_clears', () async {
    await c.setEnabled(true);
    await feed([busy('t1')]);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await feed([asks('t1')]);
    n.log.clear();
    c.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await pumpEventQueue();
    expect(n.log, containsAll(['stop', 'cancel m1/t1']));
  });

  test('a_busy_shell_is_not_watched', () async {
    await c.setEnabled(true);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    final shell = onMachine(
      'm1',
      agent('t5', kind: AgentKind.shell, phase: Phase.working, hasChat: false),
    );
    await feed([shell]);
    expect(c.shouldWatch, isFalse);
    expect(n.log.where((l) => l.startsWith('watch')), isEmpty);
    await feed([shell, busy('t1')]);
    expect(n.log.last, 'watch Watching 1 agent', reason: 'only the agent');
    expect(c.shouldWatch, isTrue);
  });

  test(
    'a_preview_keeps_the_service_with_a_close_button_even_when_off',
    () async {
      expect(c.enabled, isFalse);
      await c.setPreview('Preview open: WSL, port 5173');
      expect(n.log, ['watch Preview open: WSL, port 5173 +close']);
      await c.setPreview(null);
      expect(n.log.last, 'stop');
      expect(idled, 0, reason: 'in front, nothing has to close');
    },
  );

  test('a_preview_closed_in_the_background_lets_the_links_close', () async {
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await c.setPreview('Preview open: WSL, port 5173');
    await c.setPreview(null);
    expect(n.log.last, 'stop');
    expect(idled, 1);
  });

  test('preview_and_watching_share_one_service', () async {
    await c.setEnabled(true);
    await feed([busy('t1')]);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();
    n.log.clear();
    await c.setPreview('Preview open: WSL, port 5173');
    expect(n.log, [
      'watch Preview open: WSL, port 5173 · Watching 1 agent +close',
    ]);
    await c.setPreview(null);
    expect(n.log.last, 'watch Watching 1 agent', reason: 'still watching');
    expect(n.log, isNot(contains('stop')));
    expect(idled, 0);
  });

  test('failures_switch_is_off_by_default_and_persists', () async {
    expect(c.failures, isFalse);
    await c.setFailures(true);
    expect(prefs.values['notify.failures'], '1');
    final d = NotifyController(notifier: n, source: src, prefs: prefs);
    await d.load();
    expect(d.failures, isTrue);
  });

  test(
    'bubbles_switch_is_off_by_default_persists_and_reaches_the_notifier',
    () async {
      expect(c.bubbles, isFalse);
      await c.setBubbles(true);
      expect(n.bubbles, isTrue);
      expect(prefs.values['notify.bubbles'], '1');
      final fresh = FakeNotifier();
      final d = NotifyController(notifier: fresh, source: src, prefs: prefs);
      await d.load();
      expect(d.bubbles, isTrue);
      expect(fresh.bubbles, isTrue, reason: 'a restart keeps floating asks');
    },
  );

  test('a_bubble_gets_its_project_logo_once_it_is_known', () async {
    final info = LaterInfo();
    final painted = <String>[];
    final d = NotifyController(
      notifier: n,
      source: src,
      prefs: prefs,
      info: info,
      paintLogo: (p) async {
        painted.add(p.name);
        return Uint8List.fromList([9]);
      },
    );
    await d.load();
    d.start();
    await d.setEnabled(true);
    await d.setBubbles(true);
    final a = rests('t1');
    await feed([a]);
    final key = projectKeyOf(a);
    expect(n.syncedLogos.first, isEmpty, reason: 'initials until it is known');
    expect(n.syncedLogos.last[key], [9], reason: 'posted again with it');
    await feed([a]);
    expect(painted, hasLength(1), reason: 'drawn once per logo');
    expect(info.loads, 1, reason: 'asked once');
    d.dispose();
  });

  test(
    'bubbles_that_float_only_when_picked_lead_to_android_settings',
    () async {
      n.all = false;
      await c.setEnabled(true);
      await c.setBubbles(true);
      expect(c.bubblesPicked, isTrue);
      expect(n.log, contains('bubble settings'));
      final a = rests('t1');
      await feed([a]);
      final before = n.synced.length;
      // Back from Android's settings with every chat allowed: posted again to float.
      n.all = true;
      c.didChangeAppLifecycleState(AppLifecycleState.paused);
      c.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(c.bubblesPicked, isFalse);
      expect(n.synced.length, greaterThan(before));
      expect(n.synced.last, ['${projectKeyOf(a)}>t1']);
    },
  );

  test('failures_on_announces_an_error_in_background', () async {
    await c.setEnabled(true);
    await c.setFailures(true);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await feed([busy('t1')]);
    await feed([erred('t1')]);
    expect(n.shows.single.title, endsWith('reported an error'));
  });

  test('turning_finished_on_keeps_failures', () async {
    await c.setEnabled(true);
    await c.setFailures(true);
    await c.setFinished(true);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await feed([busy('t1')]);
    await feed([erred('t1')]);
    expect(n.shows.single.title, endsWith('reported an error'));
  });

  test('permission_refused_leaves_everything_off', () async {
    n.grant = false;
    await c.setFailures(true);
    await c.setEnabled(true);
    expect(c.enabled, isFalse);
    expect(c.failures, isTrue, reason: 'the switch alone enables nothing');
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await feed([busy('t1')]);
    await feed([erred('t1')]);
    expect(n.shows, isEmpty);
  });

  test('background_disable_stops_announcing', () async {
    await c.setEnabled(true);
    await c.setFailures(true);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await c.setEnabled(false);
    await feed([busy('t1')]);
    await feed([erred('t1')]);
    expect(n.shows, isEmpty);
  });

  test('battery_saver_slows_the_watch_and_drops_its_wake_lock', () async {
    await c.setEnabled(true);
    await feed([busy('t1')]);
    c.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();
    powerSave.value = true;
    await pumpEventQueue();
    expect(
      n.log.last,
      'watch Watching 1 agent · battery saver: checks less often -lock',
    );
    expect(c.powerSave, isTrue);
    powerSave.value = false;
    await pumpEventQueue();
    expect(
      n.log.last,
      'watch Watching 1 agent',
      reason: 'the wake lock is back',
    );
  });

  testWidgets('settings_says_when_battery_saver_is_on', (tester) async {
    final theme = ThemeController(prefs: prefs);
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          theme: theme,
          notify: c,
          mods: ModsController(
            backend: FakeMods(),
            prefs: prefs,
            machines: () => const [],
          ),
        ),
      ),
    );
    await tester.runAsync(() => c.setEnabled(true));
    await tester.pump();
    expect(find.byKey(const Key('notify-power-save')), findsNothing);
    powerSave.value = true;
    await tester.pump();
    expect(find.text('Battery saver is on'), findsOneWidget);
  });

  testWidgets('settings_failures_switch_follows_notifications', (tester) async {
    final theme = ThemeController(prefs: prefs);
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          theme: theme,
          notify: c,
          mods: ModsController(
            backend: FakeMods(),
            prefs: prefs,
            machines: () => const [],
          ),
        ),
      ),
    );
    Finder sw() => find.byKey(const Key('notify-failures'));
    expect(tester.widget<SwitchListTile>(sw()).onChanged, isNull);
    await tester.runAsync(() => c.setEnabled(true));
    await tester.pump();
    expect(tester.widget<SwitchListTile>(sw()).onChanged, isNotNull);
    await tester.tap(sw());
    await tester.pump();
    expect(c.failures, isTrue);
  });
}
