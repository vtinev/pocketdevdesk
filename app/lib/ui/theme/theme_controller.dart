import 'package:material_ui/material_ui.dart';

import '../../data/services/power_save.dart';
import '../../data/services/cache_store.dart';
import 'palette.dart';
import 'themes.dart';
import 'tokens.dart';

/// The chosen theme, remembered on the phone.
class ThemeController extends ChangeNotifier {
  ThemeController({required this.prefs});

  final PrefStore prefs;
  Palette palette = Themes.dark;

  static const _key = 'theme';
  static const _chatKey = 'chat_scale';
  static const _termKey = 'terminal_font';

  Future<void> load() async {
    palette = Themes.byId(await prefs.read(_key));
    Tk.use(palette);
    Tk.chatScale = double.tryParse(await prefs.read(_chatKey) ?? '') ?? 1;
    Tk.terminalFont = double.tryParse(await prefs.read(_termKey) ?? '');
    notifyListeners();
  }

  Future<void> setChatScale(double v) async {
    Tk.chatScale = v;
    notifyListeners();
    await prefs.write(_chatKey, '$v');
  }

  /// Null fits the terminal's width.
  Future<void> setTerminalFont(double? v) async {
    Tk.terminalFont = v;
    notifyListeners();
    await prefs.write(_termKey, v == null ? '' : '$v');
  }

  Future<void> select(String id) async {
    palette = Themes.byId(id);
    Tk.use(palette);
    notifyListeners();
    await prefs.write(_key, palette.id);
  }
}

/// The MaterialApp, rebuilt in place when the theme changes. Every widget reads its
/// colours from [Tk], so every element is rebuilt; state (a half-typed draft, the open
/// chat) is kept because nothing is replaced.
class ThemedApp extends StatefulWidget {
  const ThemedApp({
    super.key,
    required this.controller,
    required this.home,
    this.builder,
    this.navigatorKey,
    this.navigatorObservers = const [],
    this.title = 'PocketDevDesk',
  });

  final ThemeController controller;
  final Widget home;
  final TransitionBuilder? builder;
  final GlobalKey<NavigatorState>? navigatorKey;
  final List<NavigatorObserver> navigatorObservers;
  final String title;

  @override
  State<ThemedApp> createState() => _ThemedAppState();
}

class _ThemedAppState extends State<ThemedApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    setState(() {});
    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: widget.title,
    navigatorKey: widget.navigatorKey,
    navigatorObservers: widget.navigatorObservers,
    theme: PocketTheme.current(),
    // Battery saver stops repeating animations, as Android's "Remove animations" does.
    builder: (context, child) => ValueListenableBuilder(
      valueListenable: powerSave,
      builder: (context, save, _) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: save || MediaQuery.disableAnimationsOf(context),
        ),
        child: widget.builder?.call(context, child) ?? child!,
      ),
    ),
    home: widget.home,
  );
}
