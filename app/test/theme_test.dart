import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketdevdesk/data/services/power_save.dart';
import 'package:pocketdevdesk/data/wire/chat_event.dart';
import 'package:pocketdevdesk/ui/chat/widgets/message_view.dart';
import 'package:pocketdevdesk/ui/chat/widgets/tool_row.dart';
import 'package:pocketdevdesk/ui/mods/mods_controller.dart';
import 'package:pocketdevdesk/ui/settings/settings_screen.dart';
import 'package:pocketdevdesk/ui/theme/theme_controller.dart';
import 'package:pocketdevdesk/ui/theme/themes.dart';
import 'package:pocketdevdesk/ui/theme/tokens.dart';

import 'support/home_fakes.dart';
import 'support/mods_fakes.dart';

void main() {
  tearDown(() => Tk.use(Themes.dark));

  test('terminal_is_mono_and_square', () {
    Tk.use(Themes.terminal);
    expect(Tk.fontSans, Tk.fontMono);
    expect(Tk.radiusCard, lessThan(8));
    expect(Tk.terminal, isTrue);
    Tk.use(Themes.dark);
    expect(Tk.fontSans, isNot(Tk.fontMono));
    expect(Tk.terminal, isFalse);
  });

  test('terminal_text_has_enough_contrast', () {
    double lum(Color c) {
      double ch(double v) => v <= 0.03928
          ? v / 12.92
          : math.pow((v + 0.055) / 1.055, 2.4) as double;
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    double ratio(Color a, Color b) {
      final hi = math.max(lum(a), lum(b)), lo = math.min(lum(a), lum(b));
      return (hi + 0.05) / (lo + 0.05);
    }

    final p = Themes.terminal;
    for (final bg in [p.background, p.surface, p.raised]) {
      expect(ratio(p.text, bg), greaterThanOrEqualTo(4.5));
      expect(ratio(p.textSoft, bg), greaterThanOrEqualTo(4.5));
      // Attention is the loudest: it reads on every surface and is not the
      // accent's amber.
      expect(ratio(p.attention, bg), greaterThanOrEqualTo(4.5));
    }
    expect(ratio(p.muted, p.background), greaterThanOrEqualTo(3));
    expect(p.attention, isNot(p.accent));
    expect(p.text, isNot(p.accent));
  });

  test('every_theme_reads', () {
    double lum(Color c) {
      double ch(double v) => v <= 0.03928
          ? v / 12.92
          : math.pow((v + 0.055) / 1.055, 2.4) as double;
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    double ratio(Color a, Color b) {
      final hi = math.max(lum(a), lum(b)), lo = math.min(lum(a), lum(b));
      return (hi + 0.05) / (lo + 0.05);
    }

    for (final p in Themes.all) {
      for (final bg in [p.background, p.surface, p.raised, p.sheet]) {
        final at = '${p.id} on ${bg.toARGB32().toRadixString(16)}';
        expect(ratio(p.text, bg), greaterThanOrEqualTo(7), reason: at);
        expect(ratio(p.textSoft, bg), greaterThanOrEqualTo(4.5), reason: at);
        expect(ratio(p.muted, bg), greaterThanOrEqualTo(4.5), reason: at);
        expect(ratio(p.attention, bg), greaterThanOrEqualTo(3), reason: at);
        expect(ratio(p.danger, bg), greaterThanOrEqualTo(3), reason: at);
      }
      expect(
        ratio(p.onAccent, p.accent),
        greaterThanOrEqualTo(4.5),
        reason: p.id,
      );
    }
    // Each theme's terminal has its own black, matched to its surfaces.
    expect(
      Themes.all.map((t) => t.ansi.first).toSet(),
      hasLength(Themes.all.length),
    );
    expect(Themes.all.map((t) => t.id), [
      'dark',
      'oled',
      'light',
      'terminal',
      'nord',
      'gruvbox',
      'catppuccin',
    ]);
  });

  test('oled_is_black_with_distinguishable_surfaces', () {
    double lum(Color c) {
      double ch(double v) => v <= 0.03928
          ? v / 12.92
          : math.pow((v + 0.055) / 1.055, 2.4) as double;
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    double ratio(Color a, Color b) {
      final hi = math.max(lum(a), lum(b)), lo = math.min(lum(a), lum(b));
      return (hi + 0.05) / (lo + 0.05);
    }

    final p = Themes.byId('oled');
    expect(p, same(Themes.oled));
    expect(p.name, 'OLED');
    expect(p.light, isFalse);
    expect(p.background, const Color(0xFF000000));
    // Computed: 1.10 and 1.13. Dark has 1.08 and 1.13.
    expect(ratio(p.background, p.surface), greaterThanOrEqualTo(1.08));
    expect(ratio(p.surface, p.raised), greaterThanOrEqualTo(1.12));
    for (final bg in [p.background, p.surface, p.raised, p.sheet]) {
      expect(ratio(p.muted, bg), greaterThanOrEqualTo(5.6));
    }
    // Text and signal colours are the dark theme's.
    expect(p.text, Themes.dark.text);
    expect(p.muted, Themes.dark.muted);
    expect(p.accent, Themes.dark.accent);
    expect(p.attention, Themes.dark.attention);
    // The default is still dark, with its own canvas.
    expect(Themes.byId(null).id, 'dark');
    expect(Themes.byId('nope').id, 'dark');
    expect(Themes.dark.background, const Color(0xFF131312));
  });

  test('attention_differs_from_accent_in_every_theme', () {
    for (final t in Themes.all) {
      expect(t.attention, isNot(t.accent), reason: t.id);
      expect(t.ansi, hasLength(16), reason: t.id);
    }
  });

  test('choice_survives_restart', () async {
    final prefs = MemoryPrefs();
    final c = ThemeController(prefs: prefs);
    await c.load();
    expect(c.palette.id, 'dark');
    await c.select('terminal');
    expect(Tk.background, Themes.terminal.background);
    final again = ThemeController(prefs: prefs);
    await again.load();
    expect(again.palette.id, 'terminal');
  });

  test('oled_choice_survives_restart', () async {
    final prefs = MemoryPrefs();
    final c = ThemeController(prefs: prefs);
    await c.load();
    expect(c.palette.id, 'dark');
    await c.select('oled');
    expect(Tk.background, Themes.oled.background);
    final again = ThemeController(prefs: prefs);
    await again.load();
    expect(again.palette.id, 'oled');
  });

  test('font_sizes_survive_restart', () async {
    final prefs = MemoryPrefs();
    final c = ThemeController(prefs: prefs);
    await c.load();
    expect(Tk.chatScale, 1);
    expect(Tk.terminalFont, isNull, reason: 'fit to width by default');
    await c.setChatScale(1.3);
    await c.setTerminalFont(12);
    Tk.chatScale = 1;
    Tk.terminalFont = null;
    await ThemeController(prefs: prefs).load();
    expect(Tk.chatScale, 1.3);
    expect(Tk.terminalFont, 12);
    Tk.chatScale = 1;
    Tk.terminalFont = null;
  });

  testWidgets('settings_sets_the_text_sizes', (tester) async {
    final prefs = MemoryPrefs();
    final c = ThemeController(prefs: prefs);
    await c.load();
    addTearDown(() {
      Tk.chatScale = 1;
      Tk.terminalFont = null;
    });
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          theme: c,
          mods: ModsController(
            backend: FakeMods(),
            prefs: prefs,
            machines: () => const [],
          ),
        ),
      ),
    );
    // Every theme is a tile with its name; tapping one chooses it.
    for (final t in Themes.all) {
      expect(find.text(t.name), findsOneWidget);
    }
    await tester.ensureVisible(find.text('Nord'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nord'));
    await tester.pump();
    expect(c.palette.id, 'nord');
    expect(
      tester.getSemantics(find.byKey(const Key('theme-nord'))),
      matchesSemantics(
        label: 'Nord',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Large'));
    await tester.tap(find.text('11'));
    await tester.pump();
    expect(Tk.chatScale, 1.15);
    expect(Tk.terminalFont, 11);
    await tester.tap(find.text('Fit'));
    await tester.pump();
    expect(Tk.terminalFont, isNull);
    Tk.use(Themes.dark);
  });

  testWidgets('battery_saver_stops_repeating_animations', (tester) async {
    addTearDown(() => powerSave.value = false);
    final c = ThemeController(prefs: MemoryPrefs());
    late bool still;
    await tester.pumpWidget(
      ThemedApp(
        controller: c,
        home: Builder(
          builder: (context) {
            still = MediaQuery.disableAnimationsOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(still, isFalse);
    powerSave.value = true;
    await tester.pump();
    expect(still, isTrue);
  });

  testWidgets('theme_switch_keeps_state', (tester) async {
    final c = ThemeController(prefs: MemoryPrefs());
    await c.load();
    await tester.pumpWidget(
      ThemedApp(
        controller: c,
        home: const Scaffold(body: TextField(key: Key('draft'))),
      ),
    );
    await tester.enterText(find.byKey(const Key('draft')), 'half a thought');
    await c.select('light');
    await tester.pumpAndSettle();
    expect(find.text('half a thought'), findsOneWidget);
    final bg = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      Theme.of(tester.element(find.byWidget(bg))).scaffoldBackgroundColor,
      Themes.light.background,
    );
  });

  testWidgets('terminal_draws_glyphs', (tester) async {
    Future<void> show() => tester.pumpWidget(
      MaterialApp(
        theme: PocketTheme.current(),
        // Keyed by theme: a const subtree is otherwise not rebuilt (ThemedApp rebuilds
        // every element itself).
        home: Scaffold(
          key: ValueKey(Tk.palette.id),
          body: const Column(
            children: [
              MessageView(
                message: ChatMessage(id: 'u', role: Role.user, text: 'go'),
              ),
              ToolRow(
                tool: ChatTool(
                  id: 't',
                  name: 'Bash',
                  kind: ToolKind.bash,
                  title: 'ls',
                  status: ToolStatus.ok,
                  truncated: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    Tk.use(Themes.terminal);
    await show();
    expect(find.text('›'), findsOneWidget);
    expect(find.text('●'), findsOneWidget);
    Tk.use(Themes.dark);
    await show();
    expect(find.text('›'), findsNothing);
    expect(find.text('●'), findsNothing);
  });
}
