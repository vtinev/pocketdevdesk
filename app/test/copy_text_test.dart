import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketdevdesk/data/services/pocketd_client.dart';
import 'package:pocketdevdesk/ui/chat/widgets/diff_view.dart';
import 'package:pocketdevdesk/ui/chat/widgets/live_terminal.dart';
import 'package:pocketdevdesk/ui/chat/widgets/markdown_style.dart';
import 'package:pocketdevdesk/ui/chat/widgets/message_view.dart';
import 'package:pocketdevdesk/ui/shell/toast.dart';
import 'package:xterm/xterm.dart';

/// What went to the clipboard, in order.
List<String> mockClipboard(WidgetTester tester) {
  final copied = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copied;
}

Uint8List bytes(String s) => Uint8List.fromList(s.codeUnits);

void main() {
  group('an agent reply', () {
    const md =
        'Fixed **the bug** in `lib/a.dart`, see [the docs](https://x.dev).';

    Future<Toasts> show(
      WidgetTester tester, {
      void Function(String)? onLink,
      void Function(String)? onPath,
    }) async {
      final toasts = Toasts();
      await tester.pumpWidget(
        MaterialApp(
          home: ToastScope(
            toasts: toasts,
            child: PathLinks(
              open: onPath ?? (_) {},
              child: Scaffold(
                body: AgentText(text: md, onLink: onLink ?? (_) {}),
              ),
            ),
          ),
        ),
      );
      return toasts;
    }

    testWidgets('a_long_press_selects_and_copy_message_copies_the_markdown', (
      tester,
    ) async {
      final copied = mockClipboard(tester);
      final toasts = await show(tester);
      await tester.longPress(find.textContaining('Fixed', findRichText: true));
      await tester.pump();
      expect(find.text('Copy message'), findsOneWidget);
      await tester.tap(find.text('Copy message'));
      await tester.pump();
      expect(copied, [md], reason: 'the raw markdown, as written');
      expect(toasts.message, 'Copied');
      expect(find.text('Copy message'), findsNothing, reason: 'menu closed');
    });

    testWidgets('the_selection_itself_can_be_copied', (tester) async {
      final copied = mockClipboard(tester);
      await show(tester);
      // Long-press the start of the paragraph: the first word is selected.
      final para = find.textContaining('Fixed', findRichText: true).first;
      await tester.longPressAt(tester.getTopLeft(para) + const Offset(4, 8));
      await tester.pump();
      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(copied, ['Fixed']);
    });

    testWidgets('a_code_block_copies_whole_with_one_tap', (tester) async {
      final copied = mockClipboard(tester);
      final toasts = Toasts();
      const line =
          'cd /opt/wordtavern && deploy/deploy.sh --env prod --with-a-very-long-tail';
      await tester.pumpWidget(
        MaterialApp(
          home: ToastScope(
            toasts: toasts,
            child: Scaffold(
              body: AgentText(
                text: 'Run:\n\n```sh\n$line\n```\n',
                onLink: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('code-copy')));
      await tester.pump();
      expect(copied, [
        line,
      ], reason: 'the whole command, past the visible edge');
      expect(toasts.message, 'Copied');
    });

    testWidgets('links_and_path_chips_still_open_on_a_tap', (tester) async {
      String? link, path;
      await show(tester, onLink: (u) => link = u, onPath: (p) => path = p);
      await tester.tap(find.text('the docs'));
      await tester.tap(find.text('lib/a.dart'));
      expect(link, 'https://x.dev');
      expect(path, 'lib/a.dart');
    });

    testWidgets('a_link_to_a_file_opens_its_path_not_the_browser', (
      tester,
    ) async {
      String? link, path;
      await tester.pumpWidget(
        MaterialApp(
          home: PathLinks(
            open: (p) => path = p,
            child: Scaffold(
              body: AgentText(
                text: '[the report](file:///w/r/My%20report.html)',
                onLink: (u) => link = u,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('the report'));
      expect(path, '/w/r/My report.html');
      expect(link, isNull);
    });
  });

  testWidgets('a_swipe_over_agent_text_still_scrolls_the_chat', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: scroll,
            children: [
              for (var i = 0; i < 40; i++) AgentText(text: 'Reply number $i'),
            ],
          ),
        ),
      ),
    );
    await tester.drag(
      find.textContaining('Reply number 3', findRichText: true).first,
      const Offset(0, -300),
    );
    await tester.pump();
    expect(scroll.offset, greaterThan(0));
    expect(find.text('Copy message'), findsNothing);
  });

  testWidgets('a_diff_is_one_selectable_block', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: DiffView(diff: '+one\n-two\n same')),
      ),
    );
    final t = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(t.textSpan!.toPlainText(), '+one\n-two\n same');
  });

  group('terminal text', () {
    test('is_plain_text_without_escapes_and_keeps_gaps', () {
      final t = Terminal()..resize(20, 4);
      t.write('\x1b[31mred\x1b[0m   \x1b[1mbold\x1b[0m\r\n');
      t.write('a\x1b[5Cb\r\n');
      t.write('wide: 日本');
      expect(terminalText(t), 'red   bold\na     b\nwide: 日本');
    });

    test('joins_a_wrapped_line_and_copies_only_the_screen', () {
      final t = Terminal()..resize(10, 2);
      t.write('old line\r\n0123456789abc\r\nlast');
      // The first two rows scrolled off: the screen is the wrap's tail and the last.
      expect(terminalText(t), 'old line\n0123456789abc\nlast');
      expect(terminalText(t, screenOnly: true), 'abc\nlast');
    });
  });

  group('the live terminal', () {
    late StreamController<ScreenUpdate> updates;
    setUp(() => updates = StreamController<ScreenUpdate>());
    tearDown(() => unawaited(updates.close()));

    Future<Toasts> show(WidgetTester tester) async {
      final toasts = Toasts();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LiveTerminal(
              updates: updates.stream,
              paused: false,
              onHash: (_) {},
              toasts: toasts,
            ),
          ),
        ),
      );
      updates
        ..add(const ScreenStart(40, 5))
        ..add(ScreenBytes(1, bytes('\x1b[32m\$ ls\x1b[0m\r\nfirst file\r\n')));
      await tester.pump();
      await tester.pump();
      return toasts;
    }

    Future<void> choose(WidgetTester tester, String item) async {
      await tester.tap(find.byKey(const Key('terminal-copy')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    testWidgets('select_text_shows_a_frozen_selectable_copy', (tester) async {
      final copied = mockClipboard(tester);
      final toasts = await show(tester);
      await choose(tester, 'Select text');
      final text = find.byKey(const Key('terminal-text'));
      expect(tester.widget<SelectableText>(text).data, '\$ ls\nfirst file');
      // New output while selecting: the copy holds still.
      updates.add(ScreenBytes(2, bytes('second file\r\n')));
      await tester.pump();
      await tester.pump();
      expect(tester.widget<SelectableText>(text).data, '\$ ls\nfirst file');
      await tester.tap(find.byKey(const Key('terminal-copy-all')));
      await tester.pump();
      expect(copied, ['\$ ls\nfirst file']);
      expect(toasts.message, 'Copied');
      // Done: back to the live screen, which kept up.
      await tester.tap(find.byKey(const Key('terminal-select-done')));
      await tester.pump();
      expect(text, findsNothing);
      final live = tester.widget<TerminalView>(find.byType(TerminalView));
      expect(terminalText(live.terminal), contains('second file'));
    });

    testWidgets('copy_screen_copies_the_screen_as_plain_text', (tester) async {
      final copied = mockClipboard(tester);
      final toasts = await show(tester);
      await choose(tester, 'Copy screen');
      expect(copied, ['\$ ls\nfirst file']);
      expect(toasts.message, 'Copied');
    });
  });
}
