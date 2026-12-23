import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'data/app_info.dart';
import 'data/repositories/machines_repository.dart';
import 'data/services/cache_store.dart';
import 'data/services/home_widgets.dart';
import 'data/services/incoming_share.dart';
import 'data/services/machine_store.dart';
import 'data/services/notifier.dart';
import 'data/services/power_save.dart';
import 'data/services/ssh_link.dart';
import 'data/services/update_check.dart';

Future<void> main() => _run(bubble: false);

/// The entry of the floating bubble (`BubbleActivity`): the same data layer, one agent's
/// chat and nothing else. It watches nothing and notifies nothing.
@pragma('vm:entry-point')
Future<void> bubbleMain() => _run(bubble: true);

Future<void> _run({required bool bubble}) async {
  WidgetsFlutterBinding.ensureInitialized();
  followPowerSave();
  final dir = await getApplicationSupportDirectory();
  final notifier = bubble ? null : AndroidNotifier();
  // getApplicationSupportDirectory is the app's files folder, where Android reads them.
  final widgets = bubble
      ? null
      : AndroidHomeWidgets(Directory('${dir.path}/widgets'));
  final bubbleLink = bubble
      ? await const MethodChannel('dev.pocketdevdesk/bubble')
            .invokeMethod<String>('link')
      : null;
  final launchLink = bubble
      ? null
      : await notifier!.init() ?? await widgets!.initialLink();
  final taps = StreamController<String>.broadcast();
  notifier?.taps.listen(taps.add);
  widgets?.taps.listen(taps.add);
  final sums = await rootBundle.loadString('assets/pocketd/SHA256SUMS');
  final services = AppServices(
    machines: MachinesRepository(
      store: MachineStore(const FlutterSecretStore()),
      linkFactory: () => SshLink(
        version: appVersion,
        sumsText: sums,
        loadAsset: (name) async =>
            (await rootBundle.load('assets/pocketd/$name')).buffer
                .asUint8List(),
      ),
    ),
    cache: FileCacheStore(dir),
    chatCache: FileChatCache(dir),
    prefs: FilePrefStore(dir),
    logos: FileLogoStore(dir),
    releases: bubble ? null : const GithubReleases(),
    notifier: notifier,
    notifyTaps: taps.stream,
    launchLink: launchLink,
    homeWidgets: widgets,
    shares: bubble ? null : IncomingShare(),
  );
  widgets?.refreshes.listen((_) => unawaited(services.refreshWidgets()));
  // Before the first frame, so the app never flashes the default theme.
  await services.theme.load();
  await services.drafts.load();
  runApp(PocketDevDeskApp(services: services, bubbleLink: bubbleLink));
  await services.start();
}
