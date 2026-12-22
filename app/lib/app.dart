import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'data/models/machine_profile.dart';
import 'data/services/drafts.dart';
import 'data/repositories/agents_repository.dart';
import 'data/wire/agent.dart';
import 'data/repositories/chat_repository.dart';
import 'data/app_info.dart';
import 'data/repositories/files_repository.dart';
import 'data/repositories/launch_repository.dart';
import 'data/repositories/mods_repository.dart';
import 'data/repositories/preview_repository.dart';
import 'data/services/ai_service.dart';
import 'data/services/home_widgets.dart';
import 'data/services/incoming_share.dart';
import 'data/services/link.dart';
import 'data/services/local_ai.dart';
import 'data/services/machine_store.dart';
import 'data/services/notifier.dart';
import 'data/services/update_check.dart';
import 'data/wire/mods.dart';
import 'ui/shell/drop_focus.dart';
import 'ui/update/whats_new.dart';
import 'data/repositories/machines_repository.dart';
import 'data/services/cache_store.dart';
import 'ui/chat/agent_screen_page.dart';
import 'ui/chat/chat_screen.dart';
import 'ui/chat/chat_view_model.dart';
import 'ui/chat/chat_view_models.dart';
import 'ui/chat/preview_controller.dart';
import 'ui/chat/widgets/preview_sheet.dart';
import 'ui/home/answerer.dart';
import 'ui/home/home_screen.dart';
import 'ui/home/home_view_model.dart';
import 'ui/machines/machines_screen.dart';
import 'ui/mods/home_strips.dart';
import 'ui/home/session_sheet.dart';
import 'ui/mods/mod_icon.dart';
import 'ui/ai/ai.dart';
import 'ui/mods/mod_page.dart';
import 'ui/mods/mods_controller.dart';
import 'ui/notify/notify_controller.dart';
import 'ui/notify/notify_policy.dart';
import 'ui/notify/project_bubbles.dart';
import 'ui/widgets/widget_controller.dart';
import 'ui/widgets/widget_feed.dart';
import 'ui/files/files_screen.dart';
import 'ui/projects/project_ask_sheet.dart';
import 'ui/new_agent/new_agent_screen.dart';
import 'ui/projects/projects_screen.dart';
import 'data/repositories/project_info_repository.dart';
import 'ui/projects/projects_view_model.dart';
import 'ui/theme/theme_controller.dart';
import 'ui/new_agent/new_agent_view_model.dart';
import 'ui/settings/settings_screen.dart';
import 'ui/share/share_flow.dart';
import 'ui/share/share_screen.dart';
import 'ui/shell/tabs.dart';
import 'ui/shell/toast.dart';

/// Everything the screens share, built once at start.
class AppServices {
  AppServices({
    required this.machines,
    required this.cache,
    required this.chatCache,
    required this.prefs,
    this.logos,
    this.releases,
    this.notifier,
    this.notifyTaps,
    this.launchLink,
    this.homeWidgets,
    this.shares,
  }) {
    chats = ChatRepository(feed: machines, cache: chatCache);
    files = FilesRepository(feed: machines);
    launch = LaunchRepository(feed: machines);
    projectInfo = ProjectInfoRepository(feed: machines, logos: logos);
    agents = AgentsRepository(feed: machines, cache: cache);
    projects = ProjectsViewModel(
      source: agents,
      prefs: prefs,
      machines: () => [for (final m in machines.machines) (m.id, m.name)],
      liveMachines: () => {
        for (final m in machines.machines)
          if (machines.linkStates[m.id] == LinkState.ready) m.id,
      },
    )..start();
    if (notifier case final n?) {
      notify = NotifyController(
        notifier: n,
        source: agents,
        prefs: prefs,
        recents: recents,
        info: projectInfo,
        // Nothing busy in the background: the links can close until the next open.
        onIdleInBackground: () {
          machines.pause();
          agents.pauseFeed();
        },
      );
      agents.keepAlive = () => notify!.shouldWatch;
    }
    // A preview holds the links open in the background like watching does, and shows
    // in the same keep-alive service, with a Close button.
    machines.keepAlive = () =>
        (notify?.shouldWatch ?? false) || preview.current != null;
    preview.addListener(() {
      unawaited(notify?.setPreview(preview.current?.serviceLine));
      if (preview.current == null) machines.keepAliveEnded();
    });
    notifier?.closePressed.listen((_) => unawaited(preview.close()));
    final modsRepository = ModsRepository(feed: machines);
    mods = ModsController(
      backend: modsRepository,
      installer: modsRepository,
      prefs: prefs,
      machines: () => [
        for (final m in machines.machines)
          if (machines.linkStates[m.id] == LinkState.ready) (m.id, m.name),
      ],
    );
    toasts = Toasts();
    drafts.onSaveFailed = (_) => toasts.show(
      "Couldn't save your drafts. Trying again when you leave a chat.",
    );
    answerer = Answerer(source: agents, toasts: toasts);
    chatViewModels = ChatViewModels(
      (item, sendWhenReady) => ChatViewModel(
        backend: chats,
        files: files,
        source: agents,
        initial: item,
        toasts: toasts,
        answerer: answerer,
        sendWhenReady: sendWhenReady,
        drafts: drafts,
      ),
    );
    home = HomeViewModel(
      source: agents,
      prefs: prefs,
      toasts: toasts,
      answerer: answerer,
    );
  }

  final MachinesRepository machines;
  final CacheStore cache;
  final ChatCache chatCache;
  final PrefStore prefs;
  final LogoStore? logos;
  late final ChatRepository chats;

  /// Each agent's chat, kept when it is left: draft, photos, outbox, first message.
  late final ChatViewModels chatViewModels;
  late final FilesRepository files;
  late final LaunchRepository launch;
  late final ProjectInfoRepository projectInfo;
  late final ProjectsViewModel projects;
  late final RecentAgents recents = RecentAgents(prefs);
  late final ThemeController theme = ThemeController(prefs: prefs);

  /// The model the AI features use (summaries, project Q&A); none until chosen.
  late final AiSettings ai = AiSettings(
    prefs: prefs,
    secrets: const FlutterSecretStore(),
  );
  late final LocalAi localAi = const MethodChannelLocalAi();
  late final AiService aiService = AiService(
    remote: PocketdAiRemote((machineId) {
      final c = machines.clientFor(machineId);
      if (c == null || machines.linkStates[machineId] != LinkState.ready) {
        throw StateError('This machine is not reachable.');
      }
      return c;
    }),
    localAi: localAi,
    settings: ai,
  );

  /// What was typed to each agent and not sent, across app runs.
  late final Drafts drafts = Drafts(prefs);
  late final ModsController mods;

  /// The one web preview the app can have open.
  late final PreviewController preview = PreviewController(
    transportFor: machines.previewFor,
  );

  /// What a chat's Preview needs: the machine's ports, the recent ones, the one preview.
  late final ChatPreview chatPreview = ChatPreview(
    backend: PreviewRepository(feed: machines, prefs: prefs),
    controller: preview,
  );

  /// Notifications; none in tests.
  final Notifier? notifier;
  NotifyController? notify;

  /// The home-screen widgets; none in tests.
  final HomeWidgets? homeWidgets;

  /// What other apps shared into this one; none in tests that don't share.
  final ShareSource? shares;
  HomeWidgetsController? widgets;

  /// Links of tapped notifications and widgets, and the one that launched the app.
  final Stream<String>? notifyTaps;
  final String? launchLink;
  final navigatorKey = GlobalKey<NavigatorState>();

  /// Where newer releases are looked up; none in tests, so they never touch the network.
  final ReleaseSource? releases;
  late final UpdateChecker? updates = releases == null
      ? null
      : UpdateChecker(source: releases!, prefs: prefs, current: appRelease);

  /// On while a newer release is out.
  final updateDot = ValueNotifier(false);
  late final AgentsRepository agents;
  late final Toasts toasts;
  late final HomeViewModel home;
  late final Answerer answerer;

  final _connected = <String, String>{};

  /// Load what was saved, connect every machine, and keep connecting new or edited ones.
  Future<void> start() async {
    // Before the links: stored logos paint at once, then each fetch refreshes them.
    await projectInfo.warm();
    await machines.load();
    await home.load();
    await mods.load();
    await ai.load();
    // A model that finished downloading while the app was closed or the sheet shut.
    unawaited(settleModelDownload(ai, localAi));
    unawaited(
      removeOldImportedModels().then((old) {
        final p = ai.liteRtModelPath;
        if (old != null && p != null && p.startsWith('$old/')) {
          return ai.setLiteRtModelPath(null);
        }
      }),
    );
    await projects.load();
    if (notify case final n?) {
      await n.load();
      n.start();
      WidgetsBinding.instance.addObserver(n);
    }
    if (updates case final u?) {
      u.addListener(() => updateDot.value = u.available != null);
      // At most once a day; a failure stays quiet until the person looks in Settings.
      unawaited(u.check());
    }
    // Strips when a machine comes up, throttled inside; never for a mod that is off.
    machines.links.listen((states) {
      if (states.values.contains(LinkState.ready)) mods.refreshStrips();
    });
    if (homeWidgets case final w?) {
      widgets = HomeWidgetsController(
        out: w,
        source: agents,
        links: machines.links,
        // The feed, not the links: in the background the feed stops at once and
        // marks everything stale while the links linger for a grace period.
        live: () =>
            !agents.paused &&
            machines.linkStates.values.contains(LinkState.ready),
        mods: mods,
        theme: theme,
        info: projectInfo,
        pins: () => home.pins,
        summaries: () => aiService.cachedSummaries,
        hasAi: () => ai.model != null,
        extraListenables: [home, ai, aiService],
      )..start();
    }
    machines.changes.listen((_) => _connectChanged());
    _connectChanged();
    WidgetsBinding.instance.addObserver(machines);
    WidgetsBinding.instance.addObserver(chatViewModels);
    // A model download finishes while the app rests: take it when the person returns.
    AppLifecycleListener(
      onResume: () => unawaited(settleModelDownload(ai, localAi)),
    );
    await agents.start();
  }

  /// A widget's refresh button: with the app in the background, look once at
  /// every machine and its mods, write the widgets, and rest again.
  Future<void> refreshWidgets() async {
    final resting = agents.paused;
    if (resting) {
      machines.resume();
      agents.resumeFeed();
    }
    await agents.settled();
    await mods.refreshStrips(force: true);
    widgets?.rewrite();
    final front =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (resting && !front && !(machines.keepAlive?.call() ?? false)) {
      machines.pause();
      agents.pauseFeed();
    }
  }

  void _connectChanged() {
    final current = {for (final m in machines.machines) m.id: connectKey(m)};
    _connected.removeWhere((id, _) => !current.containsKey(id));
    for (final e in current.entries) {
      if (_connected[e.key] != e.value) {
        _connected[e.key] = e.value;
        unawaited(machines.connect(e.key));
      }
    }
  }
}

/// What a reconnect depends on. The host keys are left out: saving the key trusted on the
/// first connect must not reconnect the machine it just connected.
@visibleForTesting
String connectKey(MachineProfile m) => jsonEncode(
  m.toJson()
    ..remove('host_key')
    ..remove('jump_host_key'),
);

class PocketDevDeskApp extends StatefulWidget {
  const PocketDevDeskApp({super.key, required this.services, this.bubbleLink});

  final AppServices services;

  /// Set in the floating bubble: the agent link it shows, and nothing else.
  final String? bubbleLink;

  @override
  State<PocketDevDeskApp> createState() => _PocketDevDeskAppState();
}

class _PocketDevDeskAppState extends State<PocketDevDeskApp> {
  AppServices get services => widget.services;
  StreamSubscription<String>? _taps;
  late final _top = _TopRoute(onUncovered: () => _shares?.check());
  ShareFlow? _shares;

  late final _lifecycle = dropFocusWhenLeaving();

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _taps = services.notifyTaps?.listen(_openLink);
    if (services.shares case final s?) {
      _shares = ShareFlow(
        source: s,
        present: _presentShare,
        routeIsQuiet: () => !_top.covered,
      );
      // The navigator exists only after the first frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _shares?.start());
    }
    if (services.launchLink case final l?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openLink(l));
    }
    unawaited(_whatsNew());
  }

  /// After an update, once: what this version added.
  Future<void> _whatsNew() async {
    // The navigator exists only after the first frame.
    await WidgetsBinding.instance.endOfFrame;
    final r = await services.updates?.whatsNew();
    final context = services.navigatorKey.currentContext;
    if (r == null || context == null || !context.mounted) return;
    await showWhatsNew(context, r);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_taps?.cancel());
    _shares?.dispose();
    super.dispose();
  }

  /// One share: where it goes, picked on the share screen. Nothing is sent: it lands in
  /// a chat's composer. Back leaves it pending for the next time the app comes up.
  Future<void> _presentShare(ShareReceipt r) async {
    final shares = services.shares!;
    if (r.isEmpty) {
      if (notAddedText(r.rejected) case final t?) services.toasts.show(t);
      await shares.acknowledge(r.id);
      return;
    }
    final nav = services.navigatorKey.currentState;
    if (nav == null || !mounted) return;
    // Back from New agent without starting one comes back here, not to the app.
    while (true) {
      // Made once per screen: a builder that rebuilds must not subscribe again.
      final agents = services.agents.agents;
      final picked = await nav.push<Object>(
        MaterialPageRoute(
          builder: (context) => LiveShareScreen(
            receipt: r,
            agents: agents,
            links: services.machines.links,
            linksNow: services.machines.linkStates,
            onAgent: (a) => Navigator.of(context).pop(a),
            onNewAgent: () => Navigator.of(context).pop(_ShareTo.newAgent),
            onDiscard: () => Navigator.of(context).pop(_ShareTo.discard),
          ),
        ),
      );
      if (picked == null) return;
      if (picked == _ShareTo.discard) {
        await shares.acknowledge(r.id);
        services.toasts.show('Discarded');
        return;
      }
      nav.popUntil((route) => route.isFirst);
      final context = services.navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      if (picked == _ShareTo.newAgent) {
        if (await _newAgent(context, share: r) || !mounted) return;
        continue;
      }
      // Done once the chat has taken it (or been left), so the next share waits.
      final taken = Completer<void>();
      unawaited(
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => _ChatRoute(
              onNewHere: _newHere,
              services: services,
              item: picked as MachineAgent,
              share: r,
              shareTaken: taken,
            ),
          ),
        ),
      );
      await taken.future;
      return;
    }
  }

  /// A tapped notification opens that agent's chat, once hc has reported it.
  Future<void> _openLink(String link) async {
    if (link == 'pocketdevdesk://ask') {
      List<Project> live() => [
        for (final p in services.projects.projects)
          if (!p.stale) p,
      ];
      var liveProjects = live();
      if (liveProjects.isEmpty) {
        // From a cold start the machines are still connecting: wait, as an agent link does.
        final found = Completer<void>();
        void check() {
          if (live().isNotEmpty && !found.isCompleted) found.complete();
        }

        services.projects.addListener(check);
        await found.future.timeout(
          const Duration(seconds: 15),
          onTimeout: () {},
        );
        services.projects.removeListener(check);
        liveProjects = live();
      }
      final ctx = services.navigatorKey.currentContext;
      if (ctx == null || !ctx.mounted || liveProjects.isEmpty) {
        services.toasts.show('No live project to ask about right now.');
        return;
      }
      var picked = liveProjects.first;
      if (liveProjects.length > 1) {
        final choice = await showModalBottomSheet<Project>(
          context: ctx,
          showDragHandle: true,
          builder: (sheet) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final p in liveProjects)
                  ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(p.name),
                    subtitle: Text(p.machineName),
                    onTap: () => Navigator.of(sheet).pop(p),
                  ),
              ],
            ),
          ),
        );
        if (choice == null || !ctx.mounted) return;
        picked = choice;
      }
      unawaited(
        showProjectAskSheet(
          ctx,
          project: picked,
          ai: services.ai,
          aiService: services.aiService,
          toasts: services.toasts,
        ),
      );
      return;
    }
    if (parseModLink(link) case final mod?) return _openMod(mod);
    final target = parseAgentLink(link);
    if (target == null) return;
    final (:machineId, :terminal, :runId) = target;
    final item = await services.agents.agents
        .map(
          (all) => all.where(
            (a) => a.machineId == machineId && a.agent.terminal == terminal,
          ),
        )
        .firstWhere((m) => m.isNotEmpty)
        .timeout(const Duration(seconds: 15), onTimeout: () => const [])
        .then((m) => m.firstOrNull);
    final nav = services.navigatorKey.currentState;
    if (item == null || nav == null) {
      services.toasts.show("That agent isn't there any more.");
      return;
    }
    nav.popUntil((r) => r.isFirst);
    unawaited(
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              _ChatRoute(onNewHere: _newHere, services: services, item: item),
        ),
      ),
    );
    // The alert was about an agent that is no longer the one at this address.
    final now = item.agent.runId;
    if (runId != null && now != null && now != runId) {
      services.toasts.show('A new agent started here since this alert');
    }
  }

  /// The mod button in the bottom bar opens its page.
  void _openTab(ModTab t) {
    final machine = [
      for (final (id, name) in services.mods.machines())
        if (id == t.machineId) name,
    ].firstOrNull;
    if (machine == null) {
      services.toasts.show("That mod's machine isn't set up any more.");
      return;
    }
    services.navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => ModPage(
          mods: services.mods.backend,
          machineId: t.machineId,
          machineName: machine,
          mod: ModInfo(
            name: t.name,
            title: t.title,
            version: '',
            places: const ['page', 'tab'],
            icon: t.icon,
          ),
          options: services.mods.options(t.machineId, t.name),
        ),
      ),
    );
  }

  /// A tapped mod widget opens that mod's page, once its strips are read.
  Future<void> _openMod((String, String) target) async {
    final (machine, name) = target;
    // A mod may have a widget and no home strip.
    (String, String, ModInfo)? find() => [
      for (final s in services.mods.strips) (s.machineId, s.machineName, s.mod),
      for (final w in services.mods.widgets)
        (w.machineId, w.machineName, w.mod),
    ].where((m) => m.$1 == machine && m.$3.name == name).firstOrNull;
    var strip = find();
    if (strip == null) {
      final found = Completer<void>();
      void check() {
        if (find() != null && !found.isCompleted) found.complete();
      }

      services.mods.addListener(check);
      await found.future.timeout(const Duration(seconds: 15), onTimeout: () {});
      services.mods.removeListener(check);
      strip = find();
    }
    final nav = services.navigatorKey.currentState;
    if (strip == null || nav == null) {
      services.toasts.show("That mod isn't on this machine any more.");
      return;
    }
    nav.popUntil((r) => r.isFirst);
    unawaited(
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => ModPage(
            mods: services.mods.backend,
            machineId: strip!.$1,
            machineName: strip.$2,
            mod: strip.$3,
            options: services.mods.options(strip.$1, strip.$3.name),
          ),
        ),
      ),
    );
  }

  /// The terminal screen of an agent: where a prompt the phone could not read shows.
  void _openScreen(BuildContext context, MachineAgent item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AgentScreenPage(
          backend: services.chats,
          source: services.agents,
          item: item,
          toasts: services.toasts,
        ),
      ),
    );
  }

  void _openChat(BuildContext context, MachineAgent item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _ChatRoute(services: services, item: item, onNewHere: _newHere),
      ),
    );
  }

  /// The chat menu's New session here: from the navigator, the chat's route stays below.
  void _newHere(String machineId, String folder) {
    final ctx = services.navigatorKey.currentContext;
    if (ctx != null) _newAgent(ctx, machineId: machineId, folder: folder);
  }

  /// Opens New agent; true once it started one.
  Future<bool> _newAgent(
    BuildContext context, {
    String? machineId,
    String? folder,
    ShareReceipt? share,
  }) async {
    // On the first open there is nothing to start an agent on: add a machine instead.
    if (services.machines.machines.isEmpty && share == null) {
      await openMachineForm(
        context,
        services.machines,
        toasts: services.toasts,
      );
      return false;
    }
    final ready = [
      for (final m in services.machines.machines)
        if (services.machines.linkStates[m.id] == LinkState.ready)
          (m.id, m.name),
    ];
    if (ready.isEmpty) {
      services.toasts.show('No machine is reachable right now.');
      return false;
    }
    final agents = await services.agents.agents.first;
    if (!context.mounted) return false;
    final nav = Navigator.of(context);
    final vm = NewAgentViewModel(
      launch: services.launch,
      machines: ready,
      agents: agents,
      machineId: ready.any((m) => m.$1 == machineId) ? machineId : null,
      folder: folder,
      remembered: services.projects.remembered,
    );
    var started = false;
    await nav.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: newAgentRoute),
        builder: (_) => NewAgentScreen(
          viewModel: vm,
          files: services.files,
          share: share,
          onStarted: (s) async {
            started = true;
            if (vm.folder case final f? when f.startsWith('/')) {
              unawaited(services.projects.remember(s.machineId, f));
            }
            // The agent shows up once hc reports it; open its chat then.
            final item = await services.agents.agents
                .map(
                  (all) => all.where(
                    (a) =>
                        a.machineId == s.machineId &&
                        a.agent.terminal == s.terminal,
                  ),
                )
                .firstWhere((m) => m.isNotEmpty)
                .timeout(const Duration(seconds: 20), onTimeout: () => const [])
                .then((m) => m.firstOrNull);
            if (item == null) {
              services.toasts.show(
                "Started, but it hasn't shown up yet. It will appear in the list.",
              );
              nav.pop();
              return;
            }
            nav.pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => _ChatRoute(
                  onNewHere: _newHere,
                  services: services,
                  item: item,
                  sendWhenReady: s.sendWhenReady,
                  share: share,
                ),
              ),
            );
          },
        ),
      ),
    );
    vm.dispose();
    return started;
  }

  @override
  Widget build(BuildContext context) {
    return ThemedApp(
      controller: services.theme,
      navigatorKey: services.navigatorKey,
      navigatorObservers: [_top],
      // Honour the phone's text size, up to a point: past 1.15x a phone-sized layout
      // turns into a few words per line (seen on a phone set to large text).
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(maxScaleFactor: 1.15),
          ),
          child: child!,
        );
      },
      home: widget.bubbleLink != null
          ? ToastHost(
              toasts: services.toasts,
              child: _BubbleHome(
                services: services,
                link: widget.bubbleLink!,
                onNewHere: (_, _) => services.toasts.show(
                  'Open PocketDevDesk to start a session here.',
                ),
              ),
            )
          : ToastHost(
              toasts: services.toasts,
              // The mod button in the bottom bar comes and goes with the mod settings.
              child: ListenableBuilder(
                listenable: services.mods,
                builder: (context, _) => Tabs(
                  extra: switch (services.mods.tab) {
                    final t? => (
                      icon: modIcon(t.icon),
                      label: t.title,
                      onTap: () => _openTab(t),
                    ),
                    null => null,
                  },
                  // Builder: `context` above is outside the MaterialApp's Navigator.
                  agents: Builder(
                    builder: (context) => HomeScreen(
                      viewModel: services.home,
                      onOpen: (item) => _openChat(context, item),
                      onHold: (item) => showSessionSheet(
                        context,
                        item: item,
                        home: services.home,
                        backend: services.chats,
                        ai: services.ai,
                        toasts: services.toasts,
                        aiService: services.aiService,
                      ),
                      onOpenScreen: (item) => _openScreen(context, item),
                      onNew: () => _newAgent(context),
                      top: HomeStrips(controller: services.mods),
                      info: services.projectInfo,
                    ),
                  ),
                  projects: Builder(
                    builder: (context) => ProjectsScreen(
                      viewModel: services.projects,
                      info: services.projectInfo,
                      onOpenAgent: (item) => _openChat(context, item),
                      onFiles: (p) => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => FilesScreen(
                            files: services.files,
                            machineId: p.machineId,
                            machineName: p.machineName,
                            path: p.path,
                          ),
                        ),
                      ),
                      files: services.files,
                      toasts: services.toasts,
                      machines: () => [
                        for (final m in services.machines.machines)
                          (m.id, m.name),
                      ],
                      onNewAgent: (p) => _newAgent(
                        context,
                        machineId: p.machineId,
                        folder: p.path,
                      ),
                      onAddMachine: () => openMachineForm(
                        context,
                        services.machines,
                        toasts: services.toasts,
                      ),
                      ai: services.ai,
                      aiService: services.aiService,
                    ),
                  ),
                  machines: MachinesScreen(
                    repository: services.machines,
                    toasts: services.toasts,
                  ),
                  settings: SettingsScreen(
                    theme: services.theme,
                    mods: services.mods,
                    updates: services.updates,
                    notify: services.notify,
                    ai: services.ai,
                    localAi: services.localAi,
                    openAi: services.aiService.openAi,
                  ),
                  settingsDot: services.updateDot,
                ),
              ),
            ),
    );
  }
}

/// Holds an agent's kept chat view model while the chat is open.
class _ChatRoute extends StatefulWidget {
  const _ChatRoute({
    super.key,
    required this.services,
    required this.item,
    required this.onNewHere,
    this.sendWhenReady,
    this.share,
    this.shareTaken,
  });

  final AppServices services;
  final MachineAgent item;
  final String? sendWhenReady;

  /// Starts a new agent in this one's project.
  final void Function(String machineId, String folder) onNewHere;

  /// Something shared from another app, put into the composer once the chat is up.
  final ShareReceipt? share;

  /// Completed once [share] was offered to the chat, or the chat was left.
  final Completer<void>? shareTaken;

  @override
  State<_ChatRoute> createState() => _ChatRouteState();
}

class _ChatRouteState extends State<_ChatRoute> {
  late final ChatViewModel _vm = widget.services.chatViewModels.open(
    widget.item,
    sendWhenReady: widget.sendWhenReady,
  );

  @override
  void initState() {
    super.initState();
    // Not while the route builds: the home list listens.
    final home = widget.services.home, item = widget.item;
    scheduleMicrotask(() => home.markSeen(item));
    unawaited(
      widget.services.recents.touch(item.machineId, item.agent.terminal),
    );
    if (widget.share case final r?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _takeShare(r));
    }
  }

  Future<void> _takeShare(ShareReceipt r) async {
    try {
      final shares = widget.services.shares;
      if (!mounted || shares == null) return;
      await _vm.acceptShare(
        r,
        confirmMerge: _confirmMerge,
        acknowledge: shares.acknowledge,
      );
    } finally {
      _shareDone();
    }
  }

  void _shareDone() {
    final done = widget.shareTaken;
    if (done != null && !done.isCompleted) done.complete();
  }

  Future<bool> _confirmMerge() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add to your draft?'),
        content: const Text('What you shared goes below what you were typing.'),
        actions: [
          TextButton(
            key: const Key('share-merge-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('share-merge-add'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    return yes ?? false;
  }

  @override
  void dispose() {
    // A turn that ended while the chat was open was seen; after this frame, as the
    // tree is locked while routes are disposed.
    final home = widget.services.home, item = widget.item;
    scheduleMicrotask(() => home.markSeen(item));
    _shareDone();
    widget.services.chatViewModels.close(_vm);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChatScreen(
    viewModel: _vm,
    preview: widget.services.chatPreview,
    onNewHere: widget.onNewHere,
    onAskProject: (machineId, folder) {
      final p = widget.services.projects.projects
          .where((p) => p.machineId == machineId && p.path == folder)
          .firstOrNull;
      if (p == null) {
        widget.services.toasts.show("This project isn't listed yet.");
        return;
      }
      unawaited(
        showProjectAskSheet(
          context,
          project: p,
          ai: widget.services.ai,
          aiService: widget.services.aiService,
          toasts: widget.services.toasts,
        ),
      );
    },
  );
}

/// The floating bubble's whole app: a project's chat, or (an older link) one agent's.
class _BubbleHome extends StatelessWidget {
  const _BubbleHome({
    required this.services,
    required this.link,
    required this.onNewHere,
  });

  final AppServices services;
  final String link;
  final void Function(String machineId, String folder) onNewHere;

  Future<MachineAgent?> _find() async {
    final t = parseAgentLink(link);
    if (t == null) return null;
    return services.agents.agents
        .map(
          (all) => all.where(
            (a) => a.machineId == t.machineId && a.agent.terminal == t.terminal,
          ),
        )
        .firstWhere((m) => m.isNotEmpty)
        .timeout(const Duration(seconds: 20), onTimeout: () => const [])
        .then((m) => m.firstOrNull);
  }

  @override
  Widget build(BuildContext context) {
    final p = parseProjectLink(link);
    if (p != null) {
      return _ProjectBubble(services: services, link: p, onNewHere: onNewHere);
    }
    return _agentBubble();
  }

  Widget _agentBubble() => FutureBuilder<MachineAgent?>(
    future: _find(),
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: Text('Connecting...')));
      }
      final item = snap.data;
      if (item == null) {
        return const Scaffold(
          body: Center(child: Text("That agent isn't there any more.")),
        );
      }
      return _ChatRoute(services: services, item: item, onNewHere: onNewHere);
    },
  );
}

/// One project's chat in a bubble: opens on the agent given (else the one touched last), with
/// a strip to switch to the project's other agents.
class _ProjectBubble extends StatefulWidget {
  const _ProjectBubble({
    required this.services,
    required this.link,
    required this.onNewHere,
  });

  final AppServices services;
  final ({String machineId, String path, String? terminal}) link;
  final void Function(String machineId, String folder) onNewHere;

  @override
  State<_ProjectBubble> createState() => _ProjectBubbleState();
}

class _ProjectBubbleState extends State<_ProjectBubble> {
  String? _chosen;
  Map<String, int> _touched = const {};
  late final Future<List<MachineAgent>> _first = widget.services.agents.agents
      .map(_mine)
      .firstWhere((m) => m.isNotEmpty)
      .timeout(const Duration(seconds: 20), onTimeout: () => const []);

  @override
  void initState() {
    super.initState();
    _chosen = widget.link.terminal;
    unawaited(
      widget.services.recents.read().then((t) {
        if (mounted) setState(() => _touched = t);
      }),
    );
  }

  List<MachineAgent> _mine(List<MachineAgent> all) => [
    for (final a in all)
      if (a.machineId == widget.link.machineId &&
          a.agent.kind != AgentKind.shell &&
          projectPathOf(a) == widget.link.path)
        a,
  ];

  MachineAgent _pick(List<MachineAgent> mine) {
    int at(MachineAgent a) =>
        _touched['${a.machineId}/${a.agent.terminal}'] ?? a.agent.activeMs ?? 0;
    return mine.firstWhere(
      (a) => a.agent.terminal == _chosen,
      orElse: () => mine.reduce((a, b) => at(b) > at(a) ? b : a),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<MachineAgent>>(
    stream: widget.services.agents.agents.map(_mine),
    builder: (context, live) => FutureBuilder<List<MachineAgent>>(
      future: _first,
      builder: (context, first) {
        final mine = live.data?.isNotEmpty == true
            ? live.data!
            : first.data ?? const [];
        if (mine.isEmpty) {
          return Scaffold(
            body: Center(
              child: Text(
                first.connectionState == ConnectionState.done
                    ? 'That project has no agents any more.'
                    : 'Connecting...',
              ),
            ),
          );
        }
        final item = _pick(mine);
        return Scaffold(
          body: Column(
            children: [
              if (mine.length > 1)
                SafeArea(
                  bottom: false,
                  child: SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      children: [
                        for (final a in mine)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              key: Key('bubble-agent-${a.agent.terminal}'),
                              label: Text(a.agent.title),
                              avatar: a.agent.phase == Phase.needsYou
                                  ? const Icon(Icons.circle, size: 10)
                                  : null,
                              selected: a.agent.terminal == item.agent.terminal,
                              onSelected: (_) =>
                                  setState(() => _chosen = a.agent.terminal),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _ChatRoute(
                  key: ValueKey('${item.machineId}/${item.agent.terminal}'),
                  services: widget.services,
                  item: item,
                  onNewHere: widget.onNewHere,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

enum _ShareTo { newAgent, discard }

/// Whether a popup (an approval sheet, a dialog) is on top, and a nudge when one goes.
class _TopRoute extends NavigatorObserver {
  _TopRoute({required this.onUncovered});

  final VoidCallback onUncovered;
  Route<dynamic>? _top;

  bool get covered => _top is PopupRoute;

  void _set(Route<dynamic>? top) {
    final was = covered;
    _top = top;
    if (was && !covered) onUncovered();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == _top) _set(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute == _top) _set(newRoute);
  }
}
