import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketdevdesk/data/services/jsonrpc_peer.dart';
import 'package:pocketdevdesk/data/services/keep_alive.dart';
import 'package:pocketdevdesk/data/services/power_save.dart';
import 'package:pocketdevdesk/data/services/link.dart';

void main() {
  test('a_call_with_no_answer_fails_as_a_dropped_link', () {
    fakeAsync((async) {
      final lines = StreamController<String>();
      final peer = JsonRpcPeer(lines.stream, (_) {});
      Object? error;
      peer
          .call('agent.send', {})
          .then(
            (_) {},
            onError: (Object e) {
              error = e;
            },
          );
      async.elapse(JsonRpcPeer.callTimeout - const Duration(seconds: 1));
      expect(error, isNull);
      async.elapse(const Duration(seconds: 2));
      expect(error, isA<LinkError>());
      expect((error! as LinkError).kind, LinkFailure.closed);
    });
  });

  test('a_late_answer_after_the_timeout_is_ignored', () {
    fakeAsync((async) {
      final lines = StreamController<String>();
      final peer = JsonRpcPeer(lines.stream, (_) {});
      var errors = 0;
      peer
          .call('x', {})
          .then(
            (_) {},
            onError: (Object _) {
              errors++;
            },
          );
      async.elapse(JsonRpcPeer.callTimeout + const Duration(seconds: 1));
      lines.add('{"jsonrpc":"2.0","id":1,"result":{}}');
      async.flushMicrotasks();
      expect(errors, 1);
    });
  });

  test('a_ping_with_no_reply_declares_the_link_dead', () {
    fakeAsync((async) {
      var dead = 0;
      var pings = 0;
      final stop = keepAlive(() {
        pings++;
        return Completer<void>().future; // never answered: a half-open link
      }, () => dead++);
      async.elapse(keepAliveInterval + keepAliveTimeout);
      expect(pings, greaterThan(0));
      expect(dead, 1);
      stop();
    });
  });

  test('answered_pings_keep_the_link', () {
    fakeAsync((async) {
      var dead = 0;
      final stop = keepAlive(() async {}, () => dead++);
      async.elapse(keepAliveInterval * 5);
      expect(dead, 0);
      stop();
      async.elapse(keepAliveInterval * 2);
    });
  });

  test('a_ping_slowed_by_an_upload_on_a_weak_uplink_keeps_the_link', () {
    fakeAsync((async) {
      var dead = 0;
      final stop = keepAlive(
        () => Future<void>.delayed(const Duration(seconds: 30)),
        () => dead++,
      );
      async.elapse(const Duration(minutes: 3));
      expect(dead, 0, reason: '2 MB queued ahead of the ping at 0.5 Mbit/s');
      stop();
    });
  });

  test('battery_saver_pings_less_often', () {
    fakeAsync((async) {
      powerSave.value = true;
      addTearDown(() => powerSave.value = false);
      var pings = 0;
      final stop = keepAlive(() async => pings++, () {});
      async.elapse(keepAliveInterval * 3);
      expect(pings, 0);
      async.elapse(keepAliveSaverInterval * 3 - keepAliveInterval * 3);
      expect(pings, 3);
      stop();
    });
  });

  test('a_stopped_keep_alive_never_declares_the_link_dead', () {
    fakeAsync((async) {
      var dead = 0;
      final stop = keepAlive(() => Completer<void>().future, () => dead++);
      async.elapse(keepAliveInterval + const Duration(seconds: 1));
      stop(); // the link closed while a ping waited
      async.elapse(keepAliveTimeout * 2);
      expect(dead, 0);
    });
  });
}
