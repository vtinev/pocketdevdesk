import 'dart:async';
import 'dart:io';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_info.dart';
import '../../data/services/local_ai.dart';
import '../../data/services/openai_compat.dart';
import '../../data/services/update_check.dart';
import '../mods/mods_controller.dart';
import '../notify/notify_controller.dart';
import '../mods/mods_settings.dart';
import '../theme/palette.dart';
import '../theme/theme_controller.dart';
import '../theme/themes.dart';
import '../theme/tokens.dart';
import '../chat/widgets/markdown_style.dart' show openLink;
import '../update/update_tile.dart';
import '../ai/ai.dart';

/// Where the project lives, and how to support it.
const repoUrl = 'https://github.com/vtinev/pocketdevdesk';
const issuesUrl = '$repoUrl/issues/new/choose';
const donateUrl = 'https://revolut.me/vasiltinev';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.theme,
    required this.mods,
    this.updates,
    this.notify,
    this.ai,
    this.localAi,
    this.openAi,
    this.open = openLink,
  });

  /// The model the AI features use; the group is left out without it.
  final AiSettings? ai;
  final LocalAi? localAi;
  final OpenAiCompatClient? openAi;

  final ThemeController theme;
  final ModsController mods;
  final UpdateChecker? updates;
  final NotifyController? notify;

  /// Opens a link in the browser.
  final Future<void> Function(String url) open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: Tk.s24),
        children: [
          if (notify case final n?)
            ListenableBuilder(
              listenable: n,
              builder: (context, _) => _Group(
                title: 'Notifications',
                children: [
                  SwitchListTile(
                    key: const Key('notify-asks'),
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text('When an agent needs me'),
                    subtitle: Text(
                      n.refused ??
                          'Keeps your machines connected while an agent works, '
                              'shown as "Watching N agents".',
                      style: TextStyle(
                        color: n.refused != null ? Tk.danger : Tk.muted,
                        fontSize: 12,
                      ),
                    ),
                    value: n.enabled,
                    onChanged: n.setEnabled,
                  ),
                  if (n.enabled && n.powerSave)
                    ListTile(
                      key: const Key('notify-power-save'),
                      leading: Icon(
                        Icons.battery_saver_outlined,
                        color: Tk.muted,
                      ),
                      title: const Text('Battery saver is on'),
                      subtitle: Text(
                        'PocketDevDesk checks its links less often until it is off.',
                        style: TextStyle(color: Tk.muted, fontSize: 12),
                      ),
                    ),
                  SwitchListTile(
                    key: const Key('notify-finished'),
                    secondary: const Icon(Icons.task_alt_outlined),
                    title: const Text("When an agent's turn ends"),
                    value: n.finished,
                    onChanged: n.enabled ? n.setFinished : null,
                  ),
                  SwitchListTile(
                    key: const Key('notify-bubbles'),
                    secondary: const Icon(Icons.bubble_chart_outlined),
                    title: const Text('Floating project chats'),
                    subtitle: Text(
                      'A bubble for each project with an agent, over any app; drag it '
                      'anywhere. The one you worked on last is in front. Tap it for the chat. '
                      'Android 11 or newer, and bubbles must be allowed for '
                      'PocketDevDesk in Android settings.',
                      style: TextStyle(color: Tk.muted, fontSize: 12),
                    ),
                    value: n.bubbles,
                    onChanged: n.enabled ? n.setBubbles : null,
                  ),
                  if (n.enabled && n.bubbles && n.bubblesPicked)
                    ListTile(
                      key: const Key('notify-bubbles-all'),
                      leading: Icon(Icons.open_in_new, color: Tk.accent),
                      title: const Text('Let every project float'),
                      subtitle: Text(
                        'Android floats only the chats you pick, one tap each. '
                        'Choose "All conversations can bubble".',
                        style: TextStyle(color: Tk.muted, fontSize: 12),
                      ),
                      onTap: n.openBubbleSettings,
                    ),
                  SwitchListTile(
                    key: const Key('notify-failures'),
                    secondary: const Icon(Icons.error_outline),
                    title: const Text('When an agent reports an error'),
                    subtitle: Text(
                      'It says only that it happened; open the chat for what.',
                      style: TextStyle(color: Tk.muted, fontSize: 12),
                    ),
                    value: n.failures,
                    onChanged: n.enabled ? n.setFailures : null,
                  ),
                ],
              ),
            ),
          ListenableBuilder(
            listenable: theme,
            builder: (context, _) => _Group(
              title: 'Appearance',
              children: [
                // One row that scrolls sideways: each theme in its own colours.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    Tk.s16,
                    Tk.s16,
                    Tk.s4,
                    Tk.s8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final t in Themes.all)
                        Padding(
                          padding: const EdgeInsets.only(right: Tk.s12),
                          child: SizedBox(
                            width: 92,
                            child: _ThemeTile(
                              key: Key('theme-${t.id}'),
                              palette: t,
                              selected: t.id == theme.palette.id,
                              onTap: () => theme.select(t.id),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _SizeChoice<double>(
                  key: const Key('chat-size'),
                  label: 'Chat text',
                  choices: {
                    0.9: 'Small',
                    1.0: 'Default',
                    1.15: 'Large',
                    1.3: 'Larger',
                  },
                  selected: Tk.chatScale,
                  onChanged: theme.setChatScale,
                ),
                _SizeChoice<double?>(
                  key: const Key('terminal-size'),
                  label: 'Terminal text',
                  choices: {null: 'Fit', 9.0: '9', 11.0: '11', 13.0: '13'},
                  selected: Tk.terminalFont,
                  onChanged: theme.setTerminalFont,
                ),
              ],
            ),
          ),
          if (ai case final ai?)
            ListenableBuilder(
              listenable: ai,
              builder: (context, _) => _Group(
                title: 'AI (Experimental)',
                children: [
                  ListTile(
                    key: const Key('ai-model'),
                    leading: const AiBadge(size: 22),
                    title: const Row(
                      children: [
                        Text('AI model'),
                        SizedBox(width: Tk.s8),
                        AiExperimentalPill(),
                      ],
                    ),
                    subtitle: Text(switch (ai.model) {
                      null => 'Off. Experimental AI features stay off until you choose one.',
                      final m =>
                        '${m.label} · ${aiCost(m, custom: ai.customEndpoint)}',
                    }, style: TextStyle(color: Tk.muted, fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _chooseAiModel(context, ai, localAi: localAi),
                  ),
                  if (ai.model == AiModel.phoneLiteRt)
                    ListTile(
                      key: const Key('ai-litert-model'),
                      leading: const Icon(Icons.memory_outlined),
                      title: const Text('Model on this phone'),
                      subtitle: Text(switch ((
                        ai.liteRtModelPath,
                        ai.download,
                      )) {
                        (_, (:final file, id: _)?) => 'Downloading $file…',
                        (null, _) => 'None yet: download or import one',
                        (final p?, _) => _modelName(p),
                      }, style: TextStyle(color: Tk.muted, fontSize: 12)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: localAi == null
                          ? null
                          : () => showModalBottomSheet<void>(
                              context: context,
                              backgroundColor: Tk.sheet,
                              showDragHandle: true,
                              isScrollControlled: true,
                              builder: (_) =>
                                  _PhoneModelsSheet(ai: ai, localAi: localAi!),
                            ),
                    ),
                  if (ai.model == AiModel.customEndpoint)
                    ListTile(
                      key: const Key('ai-custom-endpoint'),
                      leading: const Icon(Icons.hub_outlined),
                      title: const Text('Endpoint settings'),
                      subtitle: Text(
                        ai.customEndpoint?.isValid == true
                            ? '${ai.customEndpoint!.host} · ${ai.customEndpoint!.model}'
                            : 'Set Base URL, model name, and optional API token',
                        style: TextStyle(color: Tk.muted, fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _editCustomEndpoint(
                        context,
                        ai,
                        openAi ?? OpenAiCompatClient(),
                      ),
                    ),
                ],
              ),
            ),
          _Group(
            title: 'Extend',
            children: [
              ListTile(
                key: const Key('settings-mods'),
                leading: const Icon(Icons.extension_outlined),
                title: const Text('Mods'),
                subtitle: Text(
                  'Pages, home lines, widgets and buttons from your machines',
                  style: TextStyle(color: Tk.muted, fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context)
                    .push(
                      MaterialPageRoute<void>(
                        builder: (_) => ModsSettings(controller: mods),
                      ),
                    )
                    // A mod just turned on shows now, not at the next reconnect.
                    .then((_) => mods.refreshStrips(force: true)),
              ),
            ],
          ),
          _Group(
            title: 'Support',
            children: [
              _SupportCard(onDonate: () => open(donateUrl)),
              ListTile(
                key: const Key('settings-github'),
                leading: const Icon(Icons.code),
                title: const Text('Source code on GitHub'),
                subtitle: Text(
                  'github.com/vtinev/pocketdevdesk',
                  style: TextStyle(color: Tk.muted, fontSize: 12),
                ),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => open(repoUrl),
              ),
              ListTile(
                key: const Key('settings-issue'),
                leading: const Icon(Icons.bug_report_outlined),
                title: const Text('Report a problem'),
                subtitle: Text(
                  'Or ask for a feature',
                  style: TextStyle(color: Tk.muted, fontSize: 12),
                ),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => open(issuesUrl),
              ),
            ],
          ),
          _Group(
            title: 'About',
            children: [
              if (updates case final u?) ...[
                UpdateTile(checker: u),
                PreReleaseSwitch(checker: u),
              ],
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Version'),
                trailing: Text(appRelease),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Licences'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'PocketDevDesk',
                  applicationVersion: appRelease,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A titled group of rows on one rounded card, a thin line between rows.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s24, Tk.s16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Tk.s4, 0, Tk.s4, Tk.s8),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                color: Tk.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Material(
          color: Tk.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Tk.radiusCard),
            side: BorderSide(color: Tk.line),
          ),
          child: Column(
            children: [
              for (final (i, c) in children.indexed) ...[
                if (i > 0) Divider(height: 1, indent: Tk.s16, color: Tk.line),
                c,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// Why and how to support the app: one plain line and a single Donate button.
class _SupportCard extends StatelessWidget {
  const _SupportCard({required this.onDonate});

  final VoidCallback onDonate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Tk.s16),
    child: Row(
      children: [
        Icon(Icons.favorite_outline, color: Tk.accent),
        const SizedBox(width: Tk.s16),
        Expanded(
          child: Text(
            'PocketDevDesk is free and open source, made by one person. '
            'A donation keeps it going.',
            style: TextStyle(color: Tk.textSoft, fontSize: 13, height: 1.4),
          ),
        ),
        const SizedBox(width: Tk.s12),
        FilledButton(
          key: const Key('settings-donate'),
          onPressed: onDonate,
          child: const Text('Donate'),
        ),
      ],
    ),
  );
}

/// One theme as a small preview: its background, a card with a line of text,
/// its accent and its attention dot, and its name under it.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    super.key,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final Palette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final r = 14.0 * p.radius;
    Widget bar(Color c, double f) => FractionallySizedBox(
      widthFactor: f,
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: p.name,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Tk.radiusCard),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 72,
              padding: const EdgeInsets.all(Tk.s8),
              decoration: BoxDecoration(
                color: p.background,
                borderRadius: BorderRadius.circular(r + Tk.s8),
                border: Border.all(
                  color: selected ? Tk.accent : Tk.line,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Tk.s8),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(r),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: bar(p.text, 0.8)),
                              const SizedBox(width: Tk.s4),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: p.attention,
                                  shape: BoxShape.circle,
                                ),
                                child: const SizedBox.square(dimension: 6),
                              ),
                            ],
                          ),
                          const SizedBox(height: Tk.s4),
                          bar(p.muted, 0.55),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 28,
                    height: 8,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Tk.s4),
            Text(
              p.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: selected ? Tk.text : Tk.textSoft,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A label over a row of fixed choices.
class _SizeChoice<T> extends StatelessWidget {
  const _SizeChoice({
    super.key,
    required this.label,
    required this.choices,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final Map<T, String> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s4, Tk.s16, Tk.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Tk.muted, fontSize: 13)),
        const SizedBox(height: Tk.s8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [
              for (final e in choices.entries)
                ButtonSegment(
                  value: e.key,
                  label: Text(e.value, maxLines: 1, softWrap: false),
                ),
            ],
            // A stored value outside the choices selects none rather than crashing.
            selected: {if (choices.containsKey(selected)) selected},
            emptySelectionAllowed: true,
            onSelectionChanged: (s) {
              if (s.isNotEmpty) onChanged(s.single);
            },
          ),
        ),
      ],
    ),
  );
}

/// A model file's name as the person knows it: the listed label, else the file name.
String _modelName(String path) {
  final file = path.split('/').last;
  return PhoneModel.all.where((m) => m.file == file).firstOrNull?.label ?? file;
}

String _gb(int bytes) => '${(bytes / 1e9).toStringAsFixed(1)} GB';

/// The open models to download, the ones on the phone, and importing one's own file.
class _PhoneModelsSheet extends StatefulWidget {
  const _PhoneModelsSheet({required this.ai, required this.localAi});

  final AiSettings ai;
  final LocalAi localAi;

  @override
  State<_PhoneModelsSheet> createState() => _PhoneModelsSheetState();
}

class _PhoneModelsSheetState extends State<_PhoneModelsSheet> {
  String? _dir;
  List<String> _files = const [];
  bool? _engine;
  bool _gettingEngine = false;
  bool _starting = false;
  ModelDownload? _progress;
  String? _error;
  Timer? _poll;

  AiSettings get _ai => widget.ai;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final dir = await widget.localAi.modelsDir();
    final engine = (await widget.localAi.status()).engineReady;
    final pending = _ai.download?.file;
    final files = dir == null
        ? const <String>[]
        : [
            for (final f in Directory(dir).listSync().whereType<File>())
              // Hidden files are the download manager's partial ones.
              if (f.uri.pathSegments.last != pending &&
                  !f.uri.pathSegments.last.startsWith('.'))
                f.path,
          ];
    if (!mounted) return;
    final chosen = _ai.liteRtModelPath;
    if (chosen != null && !files.contains(chosen)) {
      await _ai.setLiteRtModelPath(null);
    }
    if (!mounted) return;
    setState(() {
      _engine = engine;
      _dir = dir;
      _files = files..sort();
    });
    _watch();
  }

  /// Polls Android's download manager once a second, only while this sheet shows one.
  void _watch() {
    _poll?.cancel();
    final d = _ai.download;
    if (d == null) return;
    _poll = Timer.periodic(const Duration(seconds: 1), (_) => _tick(d));
    _tick(d);
  }

  Future<void> _tick(({int id, String file}) d) async {
    final r = await settleModelDownload(_ai, widget.localAi);
    if (!mounted) return;
    if (r.running case final p?) {
      setState(() => _progress = p);
      return;
    }
    _poll?.cancel();
    setState(() {
      _progress = null;
      if (r.error != null) _error = r.error;
    });
    return _refresh();
  }

  /// Gets the engine if it is missing; false when that failed (the error is shown).
  Future<bool> _ensureEngine() async {
    if (_engine ?? false) return true;
    setState(() {
      _gettingEngine = true;
      _error = null;
    });
    try {
      await widget.localAi.installEngine();
      if (mounted) setState(() => _engine = true);
      return true;
    } on Object catch (e) {
      if (mounted) {
        setState(() => _error = "Couldn't get the engine: ${_why(e)}");
      }
      return false;
    } finally {
      if (mounted) setState(() => _gettingEngine = false);
    }
  }

  Future<void> _removeEngine() async {
    await widget.localAi.unload();
    await widget.localAi.removeEngine();
    if (mounted) setState(() => _engine = false);
  }

  Future<void> _download(PhoneModel m) async {
    if (_starting) return;
    // Set before any await: a second tap in the same frame finds it.
    setState(() {
      _starting = true;
      _error = null;
    });
    unawaited(_ensureEngine());
    try {
      final id = await widget.localAi.download(m);
      await _ai.setDownload((id: id, file: m.file));
      _watch();
    } on Object catch (e) {
      if (mounted) {
        setState(() => _error = "Couldn't start the download: ${_why(e)}");
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _cancel() async {
    final d = _ai.download;
    if (d == null) return;
    _poll?.cancel();
    await widget.localAi.cancelDownload(d.id);
    await _ai.setDownload(null);
    setState(() => _progress = null);
    await _refresh();
  }

  Future<void> _use(String path) async {
    await widget.localAi.unload();
    await _ai.setLiteRtModelPath(path);
    setState(() {});
  }

  Future<void> _delete(String path) async {
    final dir = _dir;
    if (dir == null) return;
    if (_ai.liteRtModelPath == path) {
      await widget.localAi.unload();
      await _ai.setLiteRtModelPath(null);
    }
    deleteModelFile(path, dir);
    await _refresh();
  }

  Future<void> _import() async {
    final dir = _dir;
    if (dir == null) return;
    setState(() => _error = null);
    try {
      final picked = await FlutterFileDialog.pickFile(
        params: const OpenFileDialogParams(
          dialogType: OpenFileDialogType.document,
          fileExtensionsFilter: ['litertlm', 'task'],
        ),
      );
      if (picked == null) return;
      unawaited(_ensureEngine());
      await _use(await importModelFile(picked, dir));
      await _refresh();
    } on Object catch (e) {
      if (mounted) setState(() => _error = "Couldn't import it: ${_why(e)}");
    }
  }

  Widget _row(String path, String title, String note) => ListTile(
    key: Key('phone-model-${path.split('/').last}'),
    title: Text(title),
    subtitle: Text(note, style: TextStyle(color: Tk.muted, fontSize: 12)),
    leading: _ai.liteRtModelPath == path
        ? Icon(Icons.check_circle, color: Tk.accent)
        : const Icon(Icons.radio_button_unchecked),
    trailing: IconButton(
      tooltip: 'Delete from the phone',
      icon: const Icon(Icons.delete_outline),
      onPressed: () => _delete(path),
    ),
    onTap: () => _use(path),
  );

  @override
  Widget build(BuildContext context) {
    final pending = _ai.download;
    final names = {for (final f in _files) f.split('/').last: f};
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s8),
              child: Text(
                'Open models run on this phone, with no tokens and nothing sent '
                'anywhere. Downloads use Wi-Fi only.',
                style: TextStyle(color: Tk.muted, fontSize: 13),
              ),
            ),
            ListTile(
              key: const Key('phone-model-engine'),
              leading: const Icon(Icons.memory_outlined),
              title: const Text('Model engine'),
              subtitle: Text(switch ((_engine, _gettingEngine)) {
                (_, true) => 'Getting it (about 23 MB)…',
                (true, _) => 'On this phone · runs every open model',
                _ => 'About 23 MB, once · comes with the first model',
              }, style: TextStyle(color: Tk.muted, fontSize: 12)),
              trailing: _gettingEngine
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : (_engine ?? false)
                  ? IconButton(
                      tooltip: 'Delete the engine',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _removeEngine,
                    )
                  : TextButton(
                      onPressed: _engine == null ? null : _ensureEngine,
                      child: const Text('Get'),
                    ),
            ),
            if (_dir == null)
              Padding(
                padding: const EdgeInsets.all(Tk.s16),
                child: Text(
                  'This phone has no storage for models.',
                  style: TextStyle(color: Tk.muted),
                ),
              ),
            for (final m in PhoneModel.all)
              if (names[m.file] case final path?)
                _row(path, m.label, '${_gb(m.bytes)} · ${m.note}')
              else
                ListTile(
                  key: Key('phone-model-${m.file}'),
                  title: Text(m.label),
                  subtitle: pending?.file == m.file
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: Tk.s4),
                            LinearProgressIndicator(
                              value: (_progress?.total ?? 0) > 0
                                  ? _progress!.bytes / _progress!.total
                                  : null,
                            ),
                            const SizedBox(height: Tk.s4),
                            Text(
                              _progress?.note ?? 'Starting…',
                              style: TextStyle(color: Tk.muted, fontSize: 12),
                            ),
                          ],
                        )
                      : Text(
                          '${_gb(m.bytes)} · ${m.note}',
                          style: TextStyle(color: Tk.muted, fontSize: 12),
                        ),
                  trailing: pending?.file == m.file
                      ? TextButton(
                          onPressed: _cancel,
                          child: const Text('Cancel'),
                        )
                      : TextButton(
                          onPressed:
                              pending == null && _dir != null && !_starting
                              ? () => _download(m)
                              : null,
                          child: const Text('Download'),
                        ),
                ),
            for (final f in _files)
              if (!PhoneModel.all.any((m) => f.endsWith('/${m.file}')))
                _row(f, f.split('/').last, 'Imported'),
            ListTile(
              key: const Key('phone-model-import'),
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Import a model file'),
              subtitle: Text(
                'A .litertlm or .task file already on the phone',
                style: TextStyle(color: Tk.muted, fontSize: 12),
              ),
              enabled: _dir != null,
              onTap: _import,
            ),
            if (_error case final e?)
              Padding(
                padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s16),
                child: Text(
                  e,
                  style: TextStyle(color: Tk.danger, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The AI models to choose from, grouped by On this phone, Custom endpoint, and Machine CLIs.
Future<void> _chooseAiModel(
  BuildContext context,
  AiSettings ai, {
  LocalAi? localAi,
}) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Tk.sheet,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheet) => _AiModelPickerSheet(ai: ai, localAi: localAi),
);

class _AiModelPickerSheet extends StatefulWidget {
  const _AiModelPickerSheet({required this.ai, this.localAi});

  final AiSettings ai;
  final LocalAi? localAi;

  @override
  State<_AiModelPickerSheet> createState() => _AiModelPickerSheetState();
}

class _AiModelPickerSheetState extends State<_AiModelPickerSheet> {
  LocalAiStatus? _status;
  bool _downloading = false;
  String? _downloadError;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final local = widget.localAi;
    if (local == null) return;
    final s = await local.status();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _downloadNano() async {
    final local = widget.localAi;
    if (local == null || _downloading) return;
    setState(() {
      _downloading = true;
      _downloadError = null;
    });
    try {
      await local.downloadNano();
      await _loadStatus();
    } on Object catch (e) {
      if (mounted) setState(() => _downloadError = _why(e));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s12, Tk.s16, Tk.s4),
    child: Text(
      title,
      style: TextStyle(
        color: Tk.muted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ai = widget.ai;
    final nano = _status?.nano;
    final nanoSubtitle = switch (nano) {
      NanoStatus.available => 'Ready on this phone · no tokens',
      NanoStatus.downloadable => 'Needs one-time AICore download · no tokens',
      NanoStatus.unavailable => 'Not supported on this phone',
      null => 'Runs on this phone · no tokens',
    };
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AiBadge(),
                  const SizedBox(width: Tk.s8),
                  Expanded(
                    child: Text(
                      'Experimental AI features (Summarize and Ask about a project) '
                      'run on this phone, your own OpenAI-compatible endpoint, or a '
                      'CLI on your machine.',
                      style: TextStyle(color: Tk.muted, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: Tk.s8),
                  const AiExperimentalPill(),
                ],
              ),
            ),
            ListTile(
              key: const Key('ai-off'),
              title: const Text('Off'),
              trailing: ai.model == null
                  ? Icon(Icons.check, color: Tk.accent)
                  : null,
              onTap: () {
                Navigator.of(context).pop();
                ai.select(null);
              },
            ),
            _section('On this phone'),
            ListTile(
              key: Key('ai-${AiModel.phoneNano.id}'),
              enabled: nano != NanoStatus.unavailable,
              title: Text(AiModel.phoneNano.label),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nanoSubtitle,
                    style: TextStyle(color: Tk.muted, fontSize: 12),
                  ),
                  if (_downloadError case final err?)
                    Text(err, style: TextStyle(color: Tk.danger, fontSize: 12)),
                ],
              ),
              trailing: nano == NanoStatus.downloadable
                  ? TextButton(
                      onPressed: _downloading ? null : _downloadNano,
                      child: Text(_downloading ? 'Downloading…' : 'Download'),
                    )
                  : (ai.model?.id == AiModel.phoneNano.id
                        ? Icon(Icons.check, color: Tk.accent)
                        : null),
              onTap: nano == NanoStatus.unavailable
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      ai.select(AiModel.phoneNano);
                    },
            ),
            ListTile(
              key: Key('ai-${AiModel.phoneLiteRt.id}'),
              enabled: _status?.liteRtSupported ?? true,
              title: Text(AiModel.phoneLiteRt.label),
              subtitle: Text(
                (_status?.liteRtSupported ?? true)
                    ? 'Download an open model (Gemma, Qwen) · no tokens'
                    : 'Requires a 64-bit (arm64) phone',
                style: TextStyle(color: Tk.muted, fontSize: 12),
              ),
              trailing: ai.model?.id == AiModel.phoneLiteRt.id
                  ? Icon(Icons.check, color: Tk.accent)
                  : null,
              onTap: (_status?.liteRtSupported ?? true)
                  ? () {
                      Navigator.of(context).pop();
                      ai.select(AiModel.phoneLiteRt);
                    }
                  : null,
            ),
            _section('Custom endpoint (OpenAI-compatible)'),
            ListTile(
              key: Key('ai-${AiModel.customEndpoint.id}'),
              title: Text(AiModel.customEndpoint.label),
              subtitle: Text(
                ai.customEndpoint?.isValid == true
                    ? '${ai.customEndpoint!.host} · ${ai.customEndpoint!.model}'
                    : 'Local (Ollama, LM Studio, Termux) or external API URL + token',
                style: TextStyle(color: Tk.muted, fontSize: 12),
              ),
              trailing: ai.model?.id == AiModel.customEndpoint.id
                  ? Icon(Icons.check, color: Tk.accent)
                  : null,
              onTap: () {
                Navigator.of(context).pop();
                ai.select(AiModel.customEndpoint);
              },
            ),
            _section('On your machine'),
            for (final m in AiModel.machineAll)
              ListTile(
                key: Key('ai-${m.id}'),
                title: Text(m.label),
                subtitle: m.model.isNotEmpty
                    ? null
                    : Text(
                        'Its default model',
                        style: TextStyle(color: Tk.muted, fontSize: 12),
                      ),
                trailing: ai.model?.id == m.id
                    ? Icon(Icons.check, color: Tk.accent)
                    : null,
                onTap: () {
                  Navigator.of(context).pop();
                  ai.select(m);
                },
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _editCustomEndpoint(
  BuildContext context,
  AiSettings ai,
  OpenAiCompatClient client,
) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Tk.sheet,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _CustomEndpointSheet(ai: ai, client: client),
);

class _CustomEndpointSheet extends StatefulWidget {
  const _CustomEndpointSheet({required this.ai, required this.client});

  final AiSettings ai;
  final OpenAiCompatClient client;

  @override
  State<_CustomEndpointSheet> createState() => _CustomEndpointSheetState();
}

class _CustomEndpointSheetState extends State<_CustomEndpointSheet> {
  late final TextEditingController _url;
  late final TextEditingController _model;
  late final TextEditingController _token;
  bool _testing = false;
  String? _testMessage;
  bool _testOk = false;

  @override
  void initState() {
    super.initState();
    final cur = widget.ai.customEndpoint;
    _url = TextEditingController(text: cur?.baseUrl ?? '');
    _model = TextEditingController(text: cur?.model ?? '');
    _token = TextEditingController(text: cur?.token ?? '');
  }

  @override
  void dispose() {
    _url.dispose();
    _model.dispose();
    _token.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testMessage = null;
      _testOk = false;
    });
    try {
      await widget.client.test(baseUrl: _url.text, token: _token.text);
      if (mounted) {
        setState(() {
          _testing = false;
          _testOk = true;
          _testMessage = 'Connected';
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _testing = false;
          _testOk = false;
          _testMessage = _why(e);
        });
      }
    }
  }

  Future<void> _save() async {
    final cfg = CustomEndpointConfig(
      baseUrl: _url.text.trim(),
      model: _model.text.trim(),
      token: _token.text.trim(),
    );
    await widget.ai.setCustomEndpoint(cfg.isValid ? cfg : null);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final insecure = OpenAiCompatClient.isInsecureRemote(_url.text);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  AiBadge(),
                  SizedBox(width: Tk.s8),
                  Text(
                    'Custom endpoint',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  SizedBox(width: Tk.s8),
                  AiExperimentalPill(),
                ],
              ),
              const SizedBox(height: Tk.s12),
              TextField(
                key: const Key('custom-ai-url'),
                controller: _url,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  hintText:
                      'http://127.0.0.1:11434/v1 or https://api.openai.com/v1',
                  border: OutlineInputBorder(),
                ),
              ),
              if (insecure)
                Padding(
                  padding: const EdgeInsets.only(top: Tk.s4),
                  child: Text(
                    'Warning: plain HTTP sends prompts and tokens unencrypted over the network.',
                    style: TextStyle(color: Tk.attention, fontSize: 12),
                  ),
                ),
              const SizedBox(height: Tk.s12),
              TextField(
                key: const Key('custom-ai-model'),
                controller: _model,
                decoration: const InputDecoration(
                  labelText: 'Model',
                  hintText: 'e.g. qwen2.5-coder:7b or gpt-4o-mini',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: Tk.s12),
              TextField(
                key: const Key('custom-ai-token'),
                controller: _token,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'API token (optional for local servers)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_testMessage case final msg?)
                Padding(
                  padding: const EdgeInsets.only(top: Tk.s8),
                  child: Text(
                    msg,
                    style: TextStyle(
                      color: _testOk ? Tk.ok : Tk.danger,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: Tk.s12),
              Row(
                children: [
                  OutlinedButton(
                    key: const Key('custom-ai-test'),
                    onPressed: _testing ? null : _test,
                    child: Text(_testing ? 'Testing…' : 'Test'),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('custom-ai-save'),
                    onPressed: _save,
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What went wrong, without Dart's "Bad state:" prefix.
String _why(Object e) => e is StateError ? e.message : '$e';
