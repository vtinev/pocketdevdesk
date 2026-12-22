import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/wire/agent.dart';
import '../../data/wire/mods.dart';
import '../mods/mod_icon.dart';
import '../mods/mod_logo.dart';
import '../shell/provider_logo.dart';
import '../theme/tokens.dart';

/// Pixels per dp in the widget pictures: sharp on any phone, small as files.
const widgetScale = 3.0;

Future<PictureInfo> _svgAsset(String name) =>
    vg.loadPicture(SvgAssetLoader('assets/logos/$name.svg'), null);

/// Draws [info] into [rect], keeping its shape, in one [color].
void _drawSvg(Canvas c, PictureInfo info, Rect rect, Color color) {
  final s = math.min(
    rect.width / info.size.width,
    rect.height / info.size.height,
  );
  final w = info.size.width * s, h = info.size.height * s;
  c.saveLayer(
    rect,
    Paint()..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
  );
  c.translate(
    rect.left + (rect.width - w) / 2,
    rect.top + (rect.height - h) / 2,
  );
  c.scale(s);
  c.drawPicture(info.picture);
  c.restore();
}

void _text(
  Canvas c,
  String text,
  Offset center, {
  required double size,
  required Color color,
  FontWeight weight = FontWeight.w600,
  String? family,
}) {
  final b =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textAlign: TextAlign.center,
            fontFamily: family ?? Tk.fontSans,
            fontSize: size,
            fontWeight: weight,
            maxLines: 1,
          ),
        )
        ..pushStyle(ui.TextStyle(color: color))
        ..addText(text);
  final p = b.build()..layout(const ui.ParagraphConstraints(width: 400));
  c.drawParagraph(p, Offset(center.dx - 200, center.dy - p.height / 2));
}

Future<Uint8List> _png(double w, double h, void Function(Canvas) paint) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..scale(widgetScale);
  paint(c);
  final img = await rec.endRecording().toImage(
    (w * widgetScale).round(),
    (h * widgetScale).round(),
  );
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return bytes!.buffer.asUint8List();
}

/// A project's logo, as the Projects tab draws it: the logo file, or its initial.
class ProjectLook {
  const ProjectLook({required this.name, this.logo, this.logoIsSvg = false});

  final String name;
  final Uint8List? logo;
  final bool logoIsSvg;
}

/// A project's logo decoded for drawing [size] dp wide; both null without one, or when
/// it does not decode (the initial then, as in the app).
Future<({ui.Image? bitmap, PictureInfo? svg})> _loadLogo(
  ProjectLook project,
  double size,
) async {
  final logo = project.logo;
  if (logo != null) {
    try {
      if (project.logoIsSvg) {
        return (
          bitmap: null,
          svg: await vg.loadPicture(SvgBytesLoader(logo), null),
        );
      }
      final codec = await ui.instantiateImageCodec(
        logo,
        targetWidth: (size * widgetScale).round(),
      );
      return (bitmap: (await codec.getNextFrame()).image, svg: null);
    } on Object {
      // Does not decode: drawn as having none.
    }
  }
  return (bitmap: null, svg: null);
}

/// Fills [rect] with the logo, cropped to it.
void _drawLogo(Canvas c, Rect rect, ui.Image? bitmap, PictureInfo? svg) {
  if (bitmap != null) {
    final src = Rect.fromLTWH(
      0,
      0,
      bitmap.width.toDouble(),
      bitmap.height.toDouble(),
    );
    c.drawImageRect(
      bitmap,
      src,
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  } else if (svg != null) {
    final s = math.max(
      rect.width / svg.size.width,
      rect.height / svg.size.height,
    );
    c
      ..save()
      ..clipRect(rect)
      ..translate(rect.left, rect.top)
      ..scale(s)
      ..drawPicture(svg.picture)
      ..restore();
  }
}

/// Size of a bubble icon, in dp: an adaptive icon, whose middle two thirds show in
/// the circle Android masks it to.
const bubbleIconSize = 72.0;

/// A project's bubble icon: its logo filling the circle, on the app's ground. Null
/// without a logo that decodes: the bubble then shows the project's initials.
Future<Uint8List?> paintBubbleIcon(ProjectLook project) async {
  const shown = bubbleIconSize * 2 / 3, inset = (bubbleIconSize - shown) / 2;
  final (:bitmap, :svg) = await _loadLogo(project, shown);
  if (bitmap == null && svg == null) return null;
  final png = await _png(bubbleIconSize, bubbleIconSize, (c) {
    c.drawColor(Tk.sheet, BlendMode.src);
    _drawLogo(c, const Rect.fromLTWH(inset, inset, shown, shown), bitmap, svg);
  });
  bitmap?.dispose();
  svg?.picture.dispose();
  return png;
}

/// Size of a row icon, in dp: the project tile and the agent badge over its corner.
const rowIconSize = 30.0;

/// A widget row's icon: the project's logo with the agent's provider logo as a badge
/// in its corner, on a ring of the row's [card] colour.
Future<Uint8List> paintRowIcon(
  ProjectLook project,
  AgentKind kind, {
  required Color card,
}) async {
  const tile = 24.0, radius = 6.0;
  final provider = await _svgAsset(
    ProviderLogo.assetFor(kind).split('/').last.replaceAll('.svg', ''),
  );
  final (:bitmap, :svg) = await _loadLogo(project, tile);
  final png = await _png(rowIconSize, rowIconSize, (c) {
    final r = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, tile, tile),
      const Radius.circular(radius),
    );
    c.save();
    c.clipRRect(r);
    c.drawRect(r.outerRect, Paint()..color = Tk.sheet);
    if (bitmap != null || svg != null) {
      _drawLogo(c, r.outerRect, bitmap, svg);
    } else {
      final name = project.name;
      _text(
        c,
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        const Offset(tile / 2, tile / 2),
        size: 12,
        color: Tk.muted,
      );
    }
    c.restore();
    // The badge: a ring of the card's colour cut into the tile's corner.
    const center = Offset(23, 23), outer = 7.0, inner = 5.75;
    c.drawCircle(center, outer, Paint()..color = card);
    c.drawCircle(center, inner, Paint()..color = Tk.raised);
    _drawSvg(
      c,
      provider,
      Rect.fromCircle(center: center, radius: 3.75),
      Tk.text,
    );
  });
  bitmap?.dispose();
  provider.picture.dispose();
  svg?.picture.dispose();
  return png;
}

/// Size of one ring picture in dp; Android lays as many as fit across the pill.
const ringSize = 72.0;

/// One ring of a mod's `rings` widget, on a clear ground: a track, an arc filled to the
/// value in white (the attention colour from 90%), and inside it the logo, the percentage and what the
/// percentage is ([unit], "used" for Plan Quotas). Android draws the pill around it.
Future<Uint8List> paintRing(ModRing r, {String unit = ''}) async {
  final asset = modLogoAsset(r.logo);
  final picture = asset == null
      ? null
      : await vg.loadPicture(SvgAssetLoader(asset), null);
  final png = await _png(ringSize, ringSize, (c) {
    const center = Offset(ringSize / 2, ringSize / 2);
    const radius = 31.0, stroke = 5.5;
    final rect = Rect.fromCircle(center: center, radius: radius);
    c.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Tk.muted.withValues(alpha: 0.22),
    );
    if (r.fraction > 0) {
      c.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * r.fraction,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          // White like the rest of the app; the attention colour only near the limit.
          ..color = r.shownTone == ModTone.bad ? Tk.attention : Tk.text,
      );
    }
    final logoRect = Rect.fromCenter(
      center: center.translate(0, -12),
      width: 14,
      height: 14,
    );
    if (picture != null) {
      _drawSvg(c, picture, logoRect, Tk.text);
    } else if (modIcons[r.logo] case final icon?) {
      _text(
        c,
        String.fromCharCode(icon.codePoint),
        logoRect.center,
        size: 14,
        color: Tk.text,
        weight: FontWeight.w400,
        family: icon.fontFamily,
      );
    } else {
      _text(
        c,
        r.label.isEmpty ? '?' : r.label.characters.first.toUpperCase(),
        logoRect.center,
        size: 12,
        color: Tk.text,
      );
    }
    _text(
      c,
      '${(r.fraction * 100).round()}%',
      center.translate(0, unit.isEmpty ? 6 : 3),
      size: 13,
      color: Tk.text,
    );
    if (unit.isNotEmpty) {
      _text(
        c,
        unit,
        center.translate(0, 15.5),
        size: 8.5,
        color: Tk.muted,
        weight: FontWeight.w500,
      );
    }
  });
  picture?.picture.dispose();
  return png;
}

/// Size of one meter bar picture in dp; Android stretches it across the widget.
const meterBarWidth = 240.0;
const meterBarHeight = 6.0;

/// One bar of a `meters` widget: a track and the fill, white like the rings (the
/// attention colour when [m] is `bad`).
Future<Uint8List> paintMeterBar(ModRing m) =>
    _png(meterBarWidth, meterBarHeight, (c) {
      const radius = Radius.circular(meterBarHeight / 2);
      c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, meterBarWidth, meterBarHeight),
          radius,
        ),
        Paint()..color = Tk.muted.withValues(alpha: 0.22),
      );
      if (m.fraction > 0) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, meterBarWidth * m.fraction, meterBarHeight),
            radius,
          ),
          Paint()..color = m.shownTone == ModTone.bad ? Tk.attention : Tk.text,
        );
      }
    });
