import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketdevdesk/data/repositories/agents_repository.dart';
import 'package:pocketdevdesk/data/wire/agent.dart';
import 'package:pocketdevdesk/ui/notify/notify_controller.dart';
import 'package:pocketdevdesk/ui/notify/project_bubbles.dart';

import 'notify_controller_test.dart' show FakeNotifier, StreamSource;
import 'support/home_fakes.dart';

void main() {
  MachineAgent a(
    String t, {
    String cwd = '/p/one',
    Phase phase = Phase.working,
    String machine = 'm1',
    AgentKind kind = AgentKind.claude,
    int since = 1000,
  }) => onMachine(
    machine,
    agent(t, phase: phase, cwd: cwd, kind: kind, since: since),
  );

  group('planBubbles', () {
    test('one_bubble_per_project_with_an_agent_idle_or_not', () {
      final plan = planBubbles([
        a('t1'),
        a('t2', phase: Phase.needsYou),
        a('t3', cwd: '/p/two', phase: Phase.idle),
        a('t4', cwd: '/p/three', kind: AgentKind.shell),
      ], {});
      expect(plan.map((b) => b.path).toSet(), {'/p/one', '/p/two'});
      expect(plan.firstWhere((b) => b.path == '/p/one').needsYou, isTrue);
      expect(plan.firstWhere((b) => b.path == '/p/two').needsYou, isFalse);
    });

    test('the_project_touched_last_is_first', () {
      final all = [a('t1'), a('t2', cwd: '/p/two'), a('t3', cwd: '/p/three')];
      final plan = planBubbles(all, {'m1/t1': 30, 'm1/t2': 10, 'm1/t3': 20});
      expect(plan.map((b) => b.path), ['/p/one', '/p/three', '/p/two']);
    });

    test('the_bubble_opens_on_the_agent_touched_last', () {
      final plan = planBubbles([a('t1'), a('t2')], {'m1/t1': 5, 'm1/t2': 9});
      expect(plan.single.lead.agent.terminal, 't2');
      expect(plan.single.link, contains('agent=t2'));
    });

    test('an_asking_agent_wins_over_the_one_touched_last', () {
      final plan = planBubbles(
        [a('t1', phase: Phase.needsYou), a('t2')],
        {'m1/t1': 5, 'm1/t2': 9},
      );
      expect(plan.single.lead.agent.terminal, 't1');
    });

    test('capped_and_an_offline_machine_keeps_its_bubble', () {
      final many = [for (var i = 0; i < 8; i++) a('t$i', cwd: '/p/$i')];
      expect(planBubbles(many, {}), hasLength(5));
      expect(planBubbles(many, {}, max: 2), hasLength(2));
      final stale = onMachine(
        'm1',
        agent('t1', phase: Phase.working),
        stale: true,
      );
      expect(planBubbles([stale], {}), hasLength(1));
    });

    test('the_same_folder_on_two_machines_is_two_projects', () {
      final plan = planBubbles([a('t1'), a('t1', machine: 'm2')], {});
      expect(plan, hasLength(2));
    });
  });

  test('project_links_round_trip_with_odd_characters', () {
    const path = '/home/me/my proj/é?&#';
    final l = projectLink('m/1', path, terminal: 't 1&x');
    final p = parseProjectLink(l)!;
    expect((p.machineId, p.path, p.terminal), ('m/1', path, 't 1&x'));
    expect(parseProjectLink(projectLink('m1', '/p'))!.terminal, isNull);
    expect(parseProjectLink('pocketdevdesk://agent/m1/t1'), isNull);
    expect(parseProjectLink('https://project/a/b'), isNull);
  });

  test('recent_agents_remember_and_keep_only_the_newest', () async {
    final prefs = MemoryPrefs();
    var ms = 0;
    final r = RecentAgents(
      prefs,
      clock: () => DateTime.fromMillisecondsSinceEpoch(++ms),
    );
    for (var i = 0; i < 70; i++) {
      await r.touch('m', 't$i');
    }
    final all = await r.read();
    expect(all, hasLength(60));
    expect(all['m/t69'], 70);
    expect(all.containsKey('m/t0'), isFalse);
  });

  group('controller sync', () {
    late FakeNotifier n;
    late StreamSource src;
    late NotifyController c;
    late RecentAgents recents;

    Future<void> feed(List<MachineAgent> l) async {
      src.ctrl.add(l);
      await pumpEventQueue();
    }

    setUp(() async {
      n = FakeNotifier();
      src = StreamSource();
      final prefs = MemoryPrefs();
      recents = RecentAgents(prefs);
      c = NotifyController(
        notifier: n,
        source: src,
        prefs: prefs,
        recents: recents,
      );
      await c.load();
      await c.setEnabled(true);
      await c.setBubbles(true);
      c.start();
    });

    test('posts_while_open_and_not_again_when_nothing_changed', () async {
      await feed([a('t1')]);
      expect(n.synced, [
        ['m1//p/one>t1'],
      ], reason: 'Android floats only what a foreground app posts');
      c.didChangeAppLifecycleState(AppLifecycleState.paused);
      await pumpEventQueue();
      await feed([a('t1', since: 2000)]);
      expect(n.synced, hasLength(1));
    });

    test('an_idle_project_keeps_its_bubble', () async {
      await feed([a('t1')]);
      await feed([a('t1', phase: Phase.idle)]);
      expect(n.synced.last, ['m1//p/one>t1']);
    });

    test('a_project_with_no_agent_left_is_taken_down', () async {
      await feed([a('t1')]);
      await feed([]);
      expect(n.synced.last, isEmpty);
    });

    test('an_answered_ask_puts_the_quiet_bubble_back', () async {
      c.didChangeAppLifecycleState(AppLifecycleState.paused);
      await feed([a('t1', phase: Phase.needsYou)]);
      final before = n.synced.length;
      await feed([a('t1')]);
      expect(n.synced.length, greaterThan(before));
      expect(n.synced.last, ['m1//p/one>t1']);
    });

    test('switch_off_posts_nothing', () async {
      await c.setBubbles(false);
      n.synced.clear();
      c.didChangeAppLifecycleState(AppLifecycleState.paused);
      await feed([a('t1')]);
      expect(n.synced.expand((e) => e), isEmpty);
    });
  });
}
