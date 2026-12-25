import 'dart:async';

import 'package:flutter/services.dart';

import 'package:markdown_widget/markdown_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../files/path_link.dart';
import '../../shell/toast.dart';
import '../../theme/tokens.dart';

/// Opens a tapped link in the browser. Only web and mail links: a message is
/// untrusted text, so no other scheme is ever launched.
Future<void> openLink(String url) async {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !{'http', 'https', 'mailto'}.contains(uri.scheme)) {
    return;
  }
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// The body text of a chat (also the person's own bubbles).
// A getter: the theme can change while the app runs.
TextStyle get chatTextStyle =>
    TextStyle(fontSize: 15, height: 1.45, color: Tk.text);

/// Agent markdown at the phone's text size, scaled exactly once.
///
/// markdown_widget puts list items and blocks in WidgetSpans, and Flutter scales a
/// WidgetSpan's child by the text scale again: on a phone set to large text, lists came
/// out 1.3x the paragraphs. So the block renders unscaled and the sizes carry the scale.
/// Opens a path tapped in a chat; given by the chat screen, absent elsewhere.
class PathLinks extends InheritedWidget {
  const PathLinks({
    super.key,
    required this.open,
    this.bytes,
    required super.child,
  });

  final void Function(String path) open;

  /// The file's bytes from the agent's machine, for a preview; absent offline.
  final Future<Uint8List> Function(String path)? bytes;

  static PathLinks? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PathLinks>();

  @override
  bool updateShouldNotify(PathLinks old) =>
      old.open != open || old.bytes != bytes;
}

class ChatMarkdown extends StatelessWidget {
  const ChatMarkdown(this.data, {super.key, this.onLink = openLink});

  final String data;
  final void Function(String url) onLink;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(100) / 100;
    final paths = PathLinks.maybeOf(context);
    return MediaQuery.withNoTextScaling(
      child: DefaultTextStyle.merge(
        style: chatTextStyle.copyWith(fontSize: 15 * scale),
        child: MarkdownBlock(
          data: data,
          config: chatMarkdownConfig(scale: scale),
          generator: MarkdownGenerator(
            generators: [
              SpanNodeGeneratorWithTag(
                tag: MarkdownTag.code.name,
                generator: (e, _, _) => _InlineCode(
                  e.textContent,
                  scale,
                  onTap: paths != null && looksLikePath(e.textContent)
                      ? () => paths.open(e.textContent)
                      : null,
                ),
              ),
              SpanNodeGeneratorWithTag(
                tag: MarkdownTag.a.name,
                generator: (e, _, _) {
                  final href = e.attributes['href'] ?? e.textContent;
                  // A link to a file on the agent's machine opens like a path chip.
                  final file = paths == null ? null : linkedPath(href);
                  return _Link(
                    e.textContent,
                    href,
                    file == null ? onLink : (_) => paths!.open(file),
                    scale,
                  );
                },
              ),
            ],
          ),
          selectable: false,
        ),
      ),
    );
  }
}

/// The one markdown look for agent text: phone-sized, not document-sized.
MarkdownConfig chatMarkdownConfig({double scale = 1}) {
  TextStyle h(double size) => TextStyle(
    fontSize: size * scale,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: Tk.text,
  );
  return MarkdownConfig.darkConfig.copy(
    configs: [
      PConfig(textStyle: chatTextStyle.copyWith(fontSize: 15 * scale)),
      _Heading('h1', h(20)),
      _Heading('h2', h(18)),
      _Heading('h3', h(16)),
      _Heading('h4', h(15)),
      _Heading('h5', h(15)),
      _Heading('h6', h(15)),
      ListConfig(
        marginLeft: 22 * scale,
        marker: (ordered, depth, index) => _bullet(ordered, index, scale),
      ),
      // A table wider than the phone scrolls sideways; a long cell wraps at a
      // readable width instead of making its column endless.
      TableConfig(
        defaultColumnWidth: MinColumnWidth(
          const IntrinsicColumnWidth(),
          FixedColumnWidth(220 * scale),
        ),
        border: TableBorder.all(color: Tk.muted.withValues(alpha: 0.5)),
        wrapper: (table) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: table,
        ),
      ),
      // The package's dark quote is a fixed light grey, lost on the light themes.
      BlockquoteConfig(
        sideColor: Tk.muted.withValues(alpha: 0.5),
        textColor: Tk.textSoft,
      ),
      // A calm block, no syntax colours: the command matters, not the rainbow.
      PreConfig(builder: (code, _) => _CodeBlock(code.trimRight(), scale)),
    ],
  );
}

/// List markers in the muted text colour; the package default is nearly invisible on dark.
Widget _bullet(bool ordered, int index, double scale) => ordered
    ? Text(
        '${index + 1}.',
        style: TextStyle(color: Tk.muted, fontSize: 15 * scale, height: 1.45),
      )
    : Padding(
        padding: EdgeInsets.only(top: 9 * scale),
        child: SizedBox.square(
          dimension: 5 * scale,
          child: DecoratedBox(
            decoration: BoxDecoration(color: Tk.muted, shape: BoxShape.circle),
          ),
        ),
      );

/// Headings without the package's rule underneath (it read as a page break).
class _Heading extends HeadingConfig {
  _Heading(this.tag, this.style);

  @override
  final String tag;

  @override
  final TextStyle style;
}

/// A command or a file's lines, with a copy button: a long line scrolls sideways, which
/// a selection drag would fight, so one tap takes the whole block.
class _CodeBlock extends StatelessWidget {
  const _CodeBlock(this.code, this.scale);

  final String code;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: Tk.s8),
    padding: const EdgeInsets.only(left: Tk.s12),
    decoration: BoxDecoration(
      color: Tk.background,
      borderRadius: BorderRadius.circular(Tk.radiusChip),
      border: Border.all(color: Tk.line),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: Tk.s12),
            child: Text(
              code,
              style: TextStyle(
                fontFamily: Tk.fontMono,
                fontSize: 12.5 * scale,
                height: 1.5,
                color: Tk.textSoft,
              ),
            ),
          ),
        ),
        IconButton(
          key: const Key('code-copy'),
          tooltip: 'Copy',
          icon: Icon(Icons.content_copy_outlined, size: 16, color: Tk.muted),
          onPressed: () {
            unawaited(Clipboard.setData(ClipboardData(text: code)));
            ToastScope.maybeOf(context)?.show('Copied');
          },
        ),
      ],
    ),
  );
}

/// File names and commands in a sentence: a rounded accent chip, a size down from the
/// prose. The package's own node let the paragraph size win and had square corners.
class _InlineCode extends SpanNode {
  _InlineCode(this.text, this.scale, {this.onTap});

  final String text;
  final double scale;

  /// Set for a path: the chip opens the file.
  final VoidCallback? onTap;

  @override
  InlineSpan build() => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: onTap == null
        ? _chip()
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: _chip(),
          ),
  );

  Widget _chip() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
    padding: EdgeInsets.symmetric(horizontal: 5 * scale, vertical: 1),
    decoration: BoxDecoration(
      color: Tk.accent.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: Tk.accent.withValues(alpha: 0.22)),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: Tk.fontMono,
        fontSize: 13 * scale,
        height: 1.35,
        color: Tk.accentSoft,
      ),
    ),
  );
}

/// A link: accent text in a rounded outline, so it reads as something to tap.
class _Link extends SpanNode {
  _Link(this.text, this.href, this.onLink, this.scale);

  final String text;
  final String href;
  final void Function(String url) onLink;
  final double scale;

  @override
  InlineSpan build() => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onLink(href),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
        padding: EdgeInsets.symmetric(horizontal: 6 * scale, vertical: 1),
        decoration: BoxDecoration(
          color: Tk.accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Tk.accent.withValues(alpha: 0.35)),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14 * scale,
            height: 1.35,
            color: Tk.accent,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ),
  );
}
