import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/wire/agent.dart';
import '../../data/wire/chat_event.dart';
import '../ai/ai.dart';
import '../home/ask_card.dart';
import '../shell/hold_button.dart';
import '../shell/provider_logo.dart';
import '../shell/toast.dart';
import '../theme/tokens.dart';
import 'agent_screen_page.dart';
import 'chat_view_model.dart';
import '../../data/services/drafts.dart' show Draft;
import '../files/file_viewer.dart';
import '../files/files_screen.dart';
import '../files/path_link.dart';
import 'widgets/attach_sheet.dart';
import 'widgets/command_panel.dart';
import 'widgets/model_sheet.dart';
import 'widgets/command_suggestions.dart';
import 'widgets/composer.dart';
import 'widgets/terminal_pane.dart';
import 'widgets/markdown_style.dart';
import 'widgets/saved_copy_banner.dart';
import 'subagent_screen.dart';
import 'widgets/chat_item.dart';
import 'widgets/pending_message.dart';
import 'widgets/preview_sheet.dart';
import 'widgets/tool_group.dart';

/// One agent's native chat, or its terminal screen when there is no chat view for it.
/// The conversation sits in a sheet with a rounded top, under a slim header.
class ChatScreen extends StatelessWidget {
  const ChatScreen({
    super.key,
    required this.viewModel,
    this.preview,
    this.onNewHere,
    this.onAskProject,
  });

  /// Starts a new agent on this machine, in this project; the menu offers it when given.
  final void Function(String machineId, String folder)? onNewHere;

  /// Asks the AI about this agent's project; the menu offers it when given.
  final void Function(String machineId, String folder)? onAskProject;

  final ChatViewModel viewModel;

  /// Web preview of the agent's machine; none in tests that do not need it.
  final ChatPreview? preview;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final vm = viewModel;
        final a = vm.agent;
        final model = vm.shownModel;
        final switchable =
            vm.canSwitchModel && !vm.item.stale && a.can('model');
        // The chevron follows the model it switches; the rest comes after it.
        final where = [
          a.projectName,
          ?a.paneLabel,
          vm.item.machineName,
        ].join(' · ');
        final subtitle = model == null
            ? where
            : switchable
            ? ' · $where'
            : '$model · $where';
        final muted = TextStyle(fontSize: 12, color: Tk.muted);
        final files = vm.files;
        return ToastScope(
          toasts: vm.toasts,
          child: Scaffold(
            backgroundColor: Tk.background,
            body: PathLinks(
              bytes: files == null
                  ? null
                  : (p) => vm.fileBytes(resolvePath(p, a.cwd)),
              open: (p) {
                if (files == null) return;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FileViewer(
                      files: files,
                      machineId: vm.machineId,
                      machineName: vm.item.machineName,
                      path: resolvePath(p, a.cwd),
                    ),
                  ),
                );
              },
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Tk.s8,
                        Tk.s4,
                        Tk.s8,
                        Tk.s8,
                      ),
                      child: Row(
                        children: [
                          _RoundButton(
                            tooltip: 'Back',
                            icon: Icons.arrow_back,
                            // Nothing to pop in a floating bubble: Android collapses it.
                            onPressed: () async {
                              if (!await Navigator.of(context).maybePop()) {
                                await SystemNavigator.pop();
                              }
                            },
                          ),
                          const SizedBox(width: Tk.s8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  a.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                // The logo rides with the model, so the title gets the
                                // whole width. A tap on it switches the model.
                                InkWell(
                                  key: const Key('model-switch'),
                                  onTap: switchable
                                      ? () => showModelSheet(context, vm)
                                      : null,
                                  child: Row(
                                    children: [
                                      ProviderLogo(a.kind, size: 12),
                                      const SizedBox(width: Tk.s4),
                                      if (switchable && model != null) ...[
                                        Flexible(
                                          flex: 0,
                                          child: Text(
                                            model,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: muted,
                                          ),
                                        ),
                                        Icon(
                                          Icons.expand_more,
                                          size: 14,
                                          color: Tk.muted,
                                        ),
                                      ],
                                      Expanded(
                                        child: Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (a.hasChat)
                            _RoundButton(
                              key: const Key('open-screen'),
                              tooltip: a.whyNot('screen') ?? 'Terminal',
                              icon: Icons.terminal,
                              onPressed: a.can('screen')
                                  ? () => openAgentScreen(context, vm)
                                  : null,
                            ),
                          _RoundButton(
                            key: const Key('chat-menu'),
                            tooltip: 'More',
                            icon: Icons.more_vert,
                            onPressed: () => _showMenu(
                              context,
                              vm,
                              preview,
                              onNewHere,
                              onAskProject,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (preview case final p?) PreviewBar(preview: p),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(Tk.radiusSheet),
                        ),
                        child: ColoredBox(
                          color: Tk.sheet,
                          child: a.kind == AgentKind.shell
                              ? _Shell(viewModel: vm)
                              : a.hasChat
                              ? MediaQuery(
                                  // The chat text size from Settings, on top of the
                                  // phone's own.
                                  data: MediaQuery.of(context).copyWith(
                                    textScaler: TextScaler.linear(
                                      MediaQuery.textScalerOf(context)
                                              .scale(1) *
                                          Tk.chatScale,
                                    ),
                                  ),
                                  child: _Chat(viewModel: vm),
                                )
                              : TerminalPane(
                                  updates: () => vm.backend.screen(
                                    vm.machineId,
                                    vm.terminal,
                                  ),
                                  send: (text, hash) => vm.backend.send(
                                    vm.machineId,
                                    vm.terminal,
                                    text,
                                    screenHash: hash,
                                    runId: vm.agent.runId,
                                  ),
                                  press: (key, hash) => vm.backend.pressKeys(
                                    vm.machineId,
                                    vm.terminal,
                                    [key],
                                    screenHash: hash,
                                    runId: vm.agent.runId,
                                  ),
                                  stop: vm.stop,
                                  canStop: vm.canStop,
                                  toasts: vm.toasts,
                                  stale: vm.item.stale,
                                  offlineReason: vm.item.offlineReason,
                                  sendOff: a.whyNot('send'),
                                  keysOff: a.whyNot('keys'),
                                  note: 'No chat view for this agent yet',
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Why a menu row is dimmed: the agent's machine is not reachable, or the agent's
/// backend does not offer [capability].
Widget? _menuReason(ChatViewModel vm, [String? capability]) {
  if (vm.item.stale) return Text(vm.item.offlineReason ?? 'Offline');
  final why = capability == null ? null : vm.agent.whyNot(capability);
  return why == null ? null : Text(why);
}

Future<void> _showMenu(
  BuildContext context,
  ChatViewModel vm,
  ChatPreview? preview,
  void Function(String machineId, String folder)? onNewHere,
  void Function(String machineId, String folder)? onAskProject,
) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Tk.sheet,
  showDragHandle: true,
  builder: (_) => ListenableBuilder(
    listenable: vm,
    builder: (sheet, _) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onNewHere != null)
            ListTile(
              key: const Key('menu-new-here'),
              enabled: !vm.item.stale,
              leading: const Icon(Icons.add_comment_outlined),
              title: const Text('New session here'),
              subtitle: vm.item.stale
                  ? const Text('Its machine is offline')
                  : Text(vm.agent.projectName),
              onTap: () {
                Navigator.of(sheet).pop();
                final a = vm.agent;
                onNewHere(
                  vm.machineId,
                  (a.projectRoot ?? a.cwd).replaceAll(RegExp(r'/+$'), ''),
                );
              },
            ),
          if (onAskProject != null)
            ListTile(
              key: const Key('menu-ask-project'),
              enabled: !vm.item.stale,
              leading: const AiBadge(size: 20),
              title: const Text('Ask about this project'),
              subtitle: vm.item.stale
                  ? const Text('Its machine is offline')
                  : Text(vm.agent.projectName),
              onTap: () {
                Navigator.of(sheet).pop();
                final a = vm.agent;
                onAskProject(
                  vm.machineId,
                  (a.projectRoot ?? a.cwd).replaceAll(RegExp(r'/+$'), ''),
                );
              },
            ),
          if (vm.files case final files?)
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('Files'),
              onTap: () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FilesScreen(
                      files: files,
                      machineId: vm.machineId,
                      machineName: vm.item.machineName,
                      path: vm.agent.cwd,
                    ),
                  ),
                );
              },
            ),
          if (preview case final p?)
            ListTile(
              key: const Key('menu-preview'),
              enabled: !vm.item.stale,
              leading: const Icon(Icons.language),
              title: const Text('Preview'),
              subtitle: _menuReason(vm),
              onTap: () {
                Navigator.of(sheet).pop();
                showPreviewSheet(
                  context,
                  p,
                  machineId: vm.machineId,
                  machineName: vm.item.machineName,
                );
              },
            ),
          if (vm.canSwitchModel)
            ListTile(
              key: const Key('menu-model'),
              enabled: !vm.item.stale && vm.agent.can('model'),
              leading: const Icon(Icons.tune),
              title: const Text('Model'),
              subtitle:
                  _menuReason(vm, 'model') ??
                  (vm.shownModel == null ? null : Text(vm.shownModel!)),
              onTap: () {
                Navigator.of(sheet).pop();
                showModelSheet(context, vm);
              },
            ),
          ListTile(
            key: const Key('menu-end'),
            enabled: !vm.item.stale && vm.agent.can('end'),
            leading: Icon(Icons.stop_circle_outlined, color: Tk.danger),
            title: Text(
              vm.item.agent.kind == AgentKind.shell
                  ? 'End terminal'
                  : 'End agent',
              style: TextStyle(color: Tk.danger),
            ),
            subtitle: _menuReason(vm, 'end'),
            onTap: () {
              Navigator.of(sheet).pop();
              _confirmEnd(context, vm);
            },
          ),
        ],
      ),
    ),
  ),
);

Future<void> _confirmEnd(BuildContext context, ChatViewModel vm) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Tk.sheet,
      showDragHandle: true,
      builder: (_) => ListenableBuilder(
        listenable: vm,
        builder: (sheet, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Tk.s16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  vm.item.agent.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: Tk.s8),
                Text(
                  "Ends the program in its terminal. This can't be undone.",
                  style: TextStyle(color: Tk.muted),
                ),
                const SizedBox(height: Tk.s16),
                HoldButton(
                  label: vm.item.agent.kind == AgentKind.shell
                      ? 'End terminal'
                      : 'End agent',
                  onFire: () async {
                    Navigator.of(sheet).pop();
                    // This chat's own route: never whatever is on top by now (a
                    // subagent thread opened meanwhile). Covered, it is removed
                    // from underneath.
                    final route = ModalRoute.of(context);
                    if (await vm.end() && context.mounted && route != null) {
                      if (route.isCurrent) {
                        Navigator.of(context).pop();
                      } else {
                        Navigator.of(context).removeRoute(route);
                      }
                    }
                  },
                  enabled: !vm.item.stale && vm.agent.can('end'),
                ),
                if (vm.item.stale || !vm.agent.can('end')) ...[
                  const SizedBox(height: Tk.s8),
                  Text(
                    vm.item.stale
                        ? vm.item.offlineReason ?? 'Offline'
                        : vm.agent.whyNot('end')!,
                    key: const Key('end-reason'),
                    style: TextStyle(color: Tk.muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

/// A round, quiet button for the header: 44 dp to see, 48 dp to hit.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: Tk.raised,
      fixedSize: const Size.square(44),
    ),
    icon: Icon(icon, size: 20, color: Tk.textSoft),
  );
}

/// A plain terminal: its screen live, a line to type, and the keys to move through it.
class _Shell extends StatelessWidget {
  const _Shell({required this.viewModel});

  final ChatViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return TerminalPane(
      updates: () => vm.backend.screen(vm.machineId, vm.terminal),
      send: (text, _) => vm.backend.send(
        vm.machineId,
        vm.terminal,
        text,
        runId: vm.agent.runId,
      ),
      press: (key, _) => vm.backend.pressKeys(vm.machineId, vm.terminal, [
        key,
      ], runId: vm.agent.runId),
      stop: vm.stop,
      canStop: vm.canStop,
      toasts: vm.toasts,
      stale: vm.item.stale,
      offlineReason: vm.item.offlineReason,
      sendOff: vm.agent.whyNot('send'),
      keysOff: vm.agent.whyNot('keys'),
      guarded: false,
      hint: 'Type a command',
      typeText: (text) => vm.backend.typeText(
        vm.machineId,
        vm.terminal,
        text,
        runId: vm.agent.runId,
      ),
    );
  }
}

class _Chat extends StatefulWidget {
  const _Chat({required this.viewModel});

  final ChatViewModel viewModel;

  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  ChatViewModel get viewModel => widget.viewModel;
  final _scroll = ScrollController();
  final _newestKey = GlobalKey();

  /// The newest reply when this chat was last built; a different one is new.
  String? _newest;
  bool _built = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// A new reply that arrived while the person was at the bottom and is taller than the
  /// view: show its first line, so it reads from the top. Never on the first open.
  void _showNewReply(List<List<ChatEvent>> items) {
    final first = items.firstOrNull;
    final reply = first != null && first.length == 1
        ? switch (first.single) {
            final ChatMessage m when m.role == Role.agent => m.id,
            _ => null,
          }
        : null;
    final fresh = _built && reply != null && reply != _newest;
    _newest = reply ?? _newest;
    _built = true;
    if (!fresh) return;
    final atBottom = !_scroll.hasClients || _scroll.offset < 48;
    if (!atBottom) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _newestKey.currentContext;
      if (!mounted || ctx == null || !_scroll.hasClients) return;
      final tall = (ctx.size?.height ?? 0) > _scroll.position.viewportDimension;
      if (!tall) return;
      // The list is reversed: its trailing edge is the top of the screen.
      Scrollable.ensureVisible(
        ctx,
        alignment: 1,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _openThread(BuildContext context, ChatSubagent sub) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SubagentScreen(
            backend: viewModel.backend,
            machineId: viewModel.machineId,
            terminal: viewModel.terminal,
            subagent: sub,
            parent: viewModel,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final items = foldWork(vm.state.events).reversed.toList();
    _showNewReply(items);
    // Newest at the bottom: messages on their way come first in this reversed list.
    final pending = vm.outbox.reversed.toList();
    final ask = vm.pinnedAsk;
    return Column(
      children: [
        if (vm.error != null)
          Container(
            width: double.infinity,
            color: Tk.raised,
            padding: const EdgeInsets.symmetric(
              horizontal: Tk.s16,
              vertical: Tk.s4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "Couldn't open this chat: ${vm.errorText}",
                    style: TextStyle(color: Tk.danger, fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: vm.reopen,
                  child: const Text('Try again'),
                ),
              ],
            ),
          )
        else if (vm.state.stale)
          SavedCopyBanner(offlineReason: vm.item.offlineReason),
        Expanded(
          child:
              items.isEmpty &&
                  pending.isEmpty &&
                  !vm.state.stale &&
                  vm.error == null
              // pocketd found no log (an empty cursor file): a fresh agent, or one it
              // can't match. Say so rather than claim the chat is empty.
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Tk.s16),
                    child: Text(
                      vm.state.cursor?.file == ''
                          ? 'No chat log found yet. The terminal shows what it is doing.'
                          : 'No messages yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Tk.muted),
                    ),
                  ),
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 300) vm.loadOlder();
                    return false;
                  },
                  child: ListView.builder(
                    controller: _scroll,
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(
                      Tk.s16,
                      Tk.s8,
                      Tk.s16,
                      Tk.s16,
                    ),
                    itemCount:
                        pending.length +
                        items.length +
                        (vm.loadingOlder ? 1 : 0),
                    itemBuilder: (context, at) {
                      if (at < pending.length) {
                        final out = pending[at];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: Tk.s4),
                          child: PendingMessage(
                            key: ValueKey('out/${out.id}'),
                            message: out,
                            onCheckScreen: () => openAgentScreen(context, vm),
                            onSendAgain: () => vm.resend(out.id),
                            onEdit: () => vm.takeBack(out.id),
                          ),
                        );
                      }
                      final i = at - pending.length;
                      if (i == items.length) {
                        return Padding(
                          padding: EdgeInsets.all(Tk.s12),
                          child: Center(
                            child: Text(
                              'Loading older…',
                              style: TextStyle(color: Tk.muted),
                            ),
                          ),
                        );
                      }
                      return Padding(
                        key: i == 0 ? _newestKey : null,
                        padding: const EdgeInsets.symmetric(vertical: Tk.s4),
                        child: chatItem(
                          items[i],
                          onSubagent: (sub) => _openThread(context, sub),
                        ),
                      );
                    },
                  ),
                ),
        ),
        if (ask != null)
          // A tall prompt (a deep folder path at large text) scrolls inside this box
          // instead of pushing the composer off the screen. Nothing in it is cut. The
          // share is of what the keyboard leaves, or an open keyboard hides the composer.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  (MediaQuery.sizeOf(context).height -
                      MediaQuery.viewInsetsOf(context).bottom) *
                  0.45,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Tk.s12),
              child: AskCard(
                key: ValueKey('ask/${ask.id}'),
                ask: ask,
                enabled:
                    !vm.item.stale && !vm.answering && vm.agent.can('answer'),
                onChoose: vm.answer,
                onSubmit: vm.answerMany,
                refusal: vm.refusal ?? vm.agent.whyNot('answer'),
              ),
            ),
          ),
        // Waiting on the person with nothing the phone could read (and not an answer just
        // given): point at the real screen, where the prompt is. Never a blank chat.
        if (ask == null &&
            vm.agent.ask == null &&
            vm.agent.phase == Phase.needsYou &&
            !vm.item.stale)
          InkWell(
            onTap: () => openAgentScreen(context, vm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Tk.minTouch),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Tk.s16 + Tk.s4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Needs you - open the screen to answer',
                    style: TextStyle(color: Tk.attention, fontSize: 13),
                  ),
                ),
              ),
            ),
          ),
        if (vm.agent.phase == Phase.working && !vm.item.stale)
          _WorkingLine(
            activity: vm.agent.activity,
            live: vm.state.stale ? null : vm.state.live,
          ),
        if (vm.restoreOffer case final waiting?)
          _RestoreDraftRow(viewModel: vm, waiting: waiting),
        if (vm.suggestions case final list when list.isNotEmpty)
          CommandSuggestions(commands: list, onPick: vm.pick),
        if (vm.agentNotice case final notice?)
          Padding(
            key: const Key('agent-notice'),
            padding: const EdgeInsets.fromLTRB(
              Tk.s16 + Tk.s4,
              Tk.s4,
              Tk.s16,
              0,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                notice,
                style: TextStyle(color: Tk.muted, fontSize: 13),
              ),
            ),
          ),
        Composer(
          draft: () => vm.draft,
          listenable: vm,
          onChanged: vm.edit,
          canSend: vm.canSend,
          attachments: vm.attachments,
          onRemoveAttachment: vm.removeAttachment,
          enabled: !vm.ended && vm.agent.can('send'),
          onPaste: vm.item.stale || vm.ended || !vm.agent.can('send')
              ? null
              : (p) => vm.attach(p.$1, p.$2),
          onAttach: vm.item.stale || vm.ended || !vm.agent.can('send')
              ? null
              : () async {
                  final picked = await pickAttachments(context);
                  // All show at once, in the order picked, and upload together.
                  await Future.wait([for (final f in picked) vm.attachFile(f)]);
                },
          onSend: () async {
            if (vm.takeModelCommand()) {
              await showModelSheet(context, vm);
              return;
            }
            final panel = await vm.send();
            if (panel != null && context.mounted) {
              await showCommandPanel(
                context,
                command: panel,
                updates: () => vm.backend.screen(vm.machineId, vm.terminal),
                stale: () => vm.item.stale,
                listenable: vm,
                press: vm.press,
              );
            }
          },
          onStop: vm.stop,
          canStop: vm.canStop,
          sending: vm.sending,
        ),
      ],
    );
  }
}

/// The newest draft typed to another agent at this address: Restore puts it in the
/// composer, Discard drops it for good, behind a hold (there is no Undo).
class _RestoreDraftRow extends StatelessWidget {
  const _RestoreDraftRow({required this.viewModel, required this.waiting});

  final ChatViewModel viewModel;
  final Draft waiting;

  @override
  Widget build(BuildContext context) {
    final more = viewModel.moreWaiting;
    return Container(
      width: double.infinity,
      color: Tk.raised,
      padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s4, Tk.s8, Tk.s4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Draft for ${waiting.stamp.title ?? 'an earlier agent'}'
              '${more > 0 ? ' · +$more more' : ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Tk.textSoft, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: viewModel.restoreDraft,
            child: const Text('Restore'),
          ),
          HoldButton(
            label: 'Discard',
            dense: true,
            onFire: viewModel.discardDraft,
          ),
        ],
      ),
    );
  }
}

/// What the agent is doing now, under the chat: the first line its screen shows ahead of
/// the log (Claude's status with time and tokens), else hc's word for it, then the last
/// few lines of that (a reply still being written, a step still running). Quiet: muted, the oldest line fading out.
class _WorkingLine extends StatelessWidget {
  const _WorkingLine({required this.activity, this.live});

  final String? activity;
  final String? live;

  // Room for a step's title, its two results and three subagents, which pocketd sends.
  static const _tailLines = 6;

  @override
  Widget build(BuildContext context) {
    final lines = [
      for (final l in live?.split('\n') ?? const <String>[])
        if (l.trim().isNotEmpty) l,
    ];
    // The screen's own status line (time, tokens) beats hc's word for it.
    final head = lines.isNotEmpty ? lines.first : activity ?? 'Working…';
    final rest = lines.skip(1).toList();
    final tail = rest.length > _tailLines
        ? rest.sublist(rest.length - _tailLines)
        : rest;
    final faded = rest.length > _tailLines;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Tk.s16 + Tk.s4, Tk.s4, Tk.s16, Tk.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _Pulse(),
              const SizedBox(width: Tk.s8),
              Expanded(
                child: Text(
                  head,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Tk.muted, fontSize: 13),
                ),
              ),
            ],
          ),
          if (tail.isNotEmpty)
            Padding(
              // Under the text, not the dot: it belongs to that line.
              padding: const EdgeInsets.only(left: 7 + Tk.s8, top: Tk.s4),
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: faded ? 0.25 : 1),
                    Colors.white,
                  ],
                  stops: const [0, 0.6],
                ).createShader(r),
                // A row per screen line, each cut to one: the newest stays at the
                // bottom and the block never grows past its lines while text wraps.
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final l in tail)
                      Text(
                        l,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Tk.textSoft,
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The working dot, breathing: one small layer repaints, nothing else. Still when the
/// phone asks for no animations; gone with the line when the work ends.
class _Pulse extends StatefulWidget {
  const _Pulse();

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    lowerBound: 0.35,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c
        ..stop()
        ..value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: FadeTransition(
      key: const Key('working-pulse'),
      opacity: _c,
      child: DecoratedBox(
        decoration: BoxDecoration(color: Tk.accent, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: 7),
      ),
    ),
  );
}

/// The agent's own terminal screen, where the person can see what a message did.
void openAgentScreen(BuildContext context, ChatViewModel vm) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AgentScreenPage(
          backend: vm.backend,
          source: vm.source,
          item: vm.item,
          toasts: vm.toasts,
          title: 'Terminal',
        ),
      ),
    );
