import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android's battery saver, followed live; false elsewhere and until known. While it is
/// on, links are pinged less often, the watch holds no wake lock and nothing repeats
/// its animation.
final powerSave = ValueNotifier<bool>(false);

/// Starts following battery saver: once per engine, Android only.
void followPowerSave() {
  if (!Platform.isAndroid) return;
  const EventChannel('dev.pocketdevdesk/power_save')
      .receiveBroadcastStream()
      .listen((on) => powerSave.value = on == true, onError: (Object _) {});
}
