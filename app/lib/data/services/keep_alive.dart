import 'dart:async';

import 'power_save.dart';

/// How often a link is pinged, and how long a ping may wait for its reply: long enough
/// for ~2 MB (an install or a photo) queued ahead of it on a weak uplink, so a dead
/// link is found within a minute.
const keepAliveInterval = Duration(seconds: 15);
const keepAliveTimeout = Duration(seconds: 45);

/// The ping interval under battery saver: a dead link is found within two minutes, and
/// an ask still arrives at once over a live one.
const keepAliveSaverInterval = Duration(seconds: 60);

/// Pings [keepAliveInterval] after the last reply ([keepAliveSaverInterval] under
/// battery saver); a ping not answered within [keepAliveTimeout] (a half-open link
/// after a wifi → cellular switch) calls [dead] once. Returns a stop.
void Function() keepAlive(Future<void> Function() ping, void Function() dead) {
  var stopped = false;
  Timer? timer;
  void schedule() {
    final wait = powerSave.value ? keepAliveSaverInterval : keepAliveInterval;
    timer = Timer(wait, () async {
      try {
        await ping().timeout(keepAliveTimeout);
      } on Object {
        if (stopped) return;
        stopped = true;
        dead();
        return;
      }
      if (!stopped) schedule();
    });
  }

  schedule();
  return () {
    stopped = true;
    timer?.cancel();
  };
}
