import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart'
    hide NotificationVisibility;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../ui/notify/notify_policy.dart';
import '../../ui/notify/project_bubbles.dart';

/// The phone's notifications and the background watch. Nothing leaves the device.
abstract interface class Notifier {
  /// Android 13+ asks the person; false when refused.
  Future<bool> requestPermission();
  Future<void> show(Show s);
  Future<void> cancel(String key);

  /// Whether projects float as chat bubbles (Android 11+; the person also allows it in Android).
  set bubbles(bool on);

  /// Whether Android floats every chat by itself, not only the ones the person picks.
  Future<bool> allFloat();

  /// Android's bubble settings for this app, to let every chat float.
  Future<void> openBubbleSettings();

  /// The floating chat heads: exactly [projects], newest first. Others are taken down.
  /// Quiet; an ask rings through [show] and keeps its bubble until it is answered.
  Future<void> syncProjects(
    List<ProjectBubble> projects, {
    Map<String, Uint8List> logos = const {},
  });

  /// Starts, or updates, the quiet service that keeps links open ("Watching N agents",
  /// "Preview open: ..."). With [closeAction] its notification has a Close button whose
  /// presses arrive on [closePressed]. Without [wakeLock] (battery saver) the CPU may
  /// sleep between pings.
  Future<void> startWatching(
    String text, {
    bool closeAction = false,
    bool wakeLock = true,
  });
  Future<void> stopWatching();

  /// The service notification's Close button was pressed.
  Stream<void> get closePressed;

  /// Asks once to be left out of battery optimisation, so watching survives Doze.
  Future<void> askBatteryExemption();
}

/// The service's own isolate: it only passes a button press on to the app.
@pragma('vm:entry-point')
void serviceTask() => FlutterForegroundTask.setTaskHandler(_ServiceTask());

class _ServiceTask extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationButtonPressed(String id) =>
      FlutterForegroundTask.sendDataToMain(id);
}

class AndroidNotifier implements Notifier {
  AndroidNotifier();

  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  final _closes = StreamController<void>.broadcast();
  bool _watching = false;
  bool _wakeLock = true;

  static const _closeId = 'close';

  @override
  Stream<void> get closePressed => _closes.stream;

  /// The links of tapped notifications (`pocketdevdesk://agent/<machine>/<terminal>`).
  Stream<String> get taps => _taps.stream;

  /// Private: the lock screen shows no title or body (the command may be in them), only that
  /// there is a notification. The plugin has no public version, so Android's own "contents
  /// hidden" stands in for it.
  @visibleForTesting
  static const asks = AndroidNotificationDetails(
    // v2: Android fixes a channel's sound once it exists, so the app's own sound is a new channel.
    'needs_you_v2',
    'An agent needs you',
    channelDescription:
        'When an agent asks something, and when one finishes if '
        'you turned that on.',
    importance: Importance.high,
    priority: Priority.high,
    sound: RawResourceAndroidNotificationSound('pdd_ask'),
    category: AndroidNotificationCategory.message,
    visibility: NotificationVisibility.private,
  );

  /// The watch service's options; it reads them when it starts.
  static void _initService({required bool wakeLock}) {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'watching',
        channelName: 'Watching agents',
        channelDescription: 'Shown while PocketDevDesk keeps your machines connected in the background.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: wakeLock,
      ),
    );
  }

  /// Sets up both plugins; the link that launched the app, if a notification did.
  Future<String?> init() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        // The status bar's white crook; the launcher icon shrinks to a blob there.
        android: AndroidInitializationSettings('@drawable/ic_stat_crook'),
      ),
      onDidReceiveNotificationResponse: (r) {
        if (r.payload case final p?) _taps.add(p);
      },
    );
    _initService(wakeLock: true);
    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.addTaskDataCallback((Object data) {
      if (data == _closeId) _closes.add(null);
    });
    // The first channel used the system's sound; nothing of it is kept.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.deleteNotificationChannel(channelId: 'needs_you');
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp == true
        ? launch?.notificationResponse?.payload
        : null;
  }

  static int _id(String key) => key.hashCode & 0x7fffffff;

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  bool _bubbles = false;

  @override
  set bubbles(bool on) => _bubbles = on;

  static const _bubbleChannel = MethodChannel('dev.pocketdevdesk/ask_bubble');

  /// The bubble id an ask took, by its key, so answering it takes that one down.
  final _asked = <String, int>{};

  @override
  Future<void> show(Show s) async {
    if (s.bubble case final b? when _bubbles) {
      // False below Android 11: the plain notification then.
      final id = _id(b.key);
      final done = await _bubbleChannel.invokeMethod<bool>('show', {
        'id': id,
        'title': s.title,
        'body': s.body,
        'link': b.link,
      });
      if (done == true) {
        _asked[s.key] = id;
        return;
      }
    }
    await _plugin.show(
      id: _id(s.key),
      title: s.title,
      body: s.body,
      notificationDetails: const NotificationDetails(android: asks),
      payload: s.link,
    );
  }

  @override
  Future<void> cancel(String key) async {
    if (_asked.remove(key) case final id?) await _plugin.cancel(id: id);
    await _plugin.cancel(id: _id(key));
  }

  @override
  Future<bool> allFloat() async =>
      await _bubbleChannel.invokeMethod<bool>('allFloat') ?? false;

  @override
  Future<void> openBubbleSettings() =>
      _bubbleChannel.invokeMethod<void>('openBubbleSettings');

  @override
  Future<void> syncProjects(
    List<ProjectBubble> projects, {
    Map<String, Uint8List> logos = const {},
  }) async {
    if (!_bubbles && projects.isNotEmpty) return;
    // Oldest first: Android puts the one posted last in front.
    await _bubbleChannel.invokeMethod<void>('sync', {
      'projects': [
        for (final p in projects.reversed)
          {
            'id': _id(p.key),
            'title': p.name,
            'body': '${p.lead.machineName} · ${p.lead.agent.title}',
            'link': p.link,
            'logo': logos[p.key],
          },
      ],
    });
  }

  @override
  Future<void> startWatching(
    String text, {
    bool closeAction = false,
    bool wakeLock = true,
  }) async {
    // The Close button needs the service's own isolate (serviceTask); without one,
    // watching alone starts no second engine.
    final buttons = closeAction
        ? const [NotificationButton(id: _closeId, text: 'Close')]
        : const <NotificationButton>[];
    // The service takes or lets go of its wake lock only when it starts.
    if (_watching && wakeLock != _wakeLock) {
      await FlutterForegroundTask.stopService();
      _watching = false;
    }
    if (_watching) {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'PocketDevDesk',
        notificationText: text,
        notificationButtons: buttons,
        callback: closeAction ? serviceTask : null,
      );
      return;
    }
    _watching = true;
    _wakeLock = wakeLock;
    _initService(wakeLock: wakeLock);
    await FlutterForegroundTask.startService(
      serviceId: 7,
      serviceTypes: [ForegroundServiceTypes.specialUse],
      notificationTitle: 'PocketDevDesk',
      notificationText: text,
      notificationIcon: const NotificationIcon(
        metaDataName: 'dev.pocketdevdesk.STAT_ICON',
      ),
      notificationButtons: buttons,
      callback: closeAction ? serviceTask : null,
    );
  }

  @override
  Future<void> stopWatching() async {
    if (!_watching) return;
    _watching = false;
    await FlutterForegroundTask.stopService();
  }

  @override
  Future<void> askBatteryExemption() async {
    if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
      await FlutterForegroundTask.requestIgnoreBatteryOptimization();
    }
  }
}
