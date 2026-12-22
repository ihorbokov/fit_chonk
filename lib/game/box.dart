import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'room.dart';
import 'round.dart';

// Keep the original texture and dark rim in every palette.
// dart format off
enum _Style {
  cardboard(null),
  lagoon(
    ColorFilter.matrix([
      0, .45, .54, 0, 10,
      .46, .53, 0, 0, 0,
      .78, .24, 0, 0, 0,
      0, 0, 0, 1, 0,
    ]),
  ),
  berry(
    ColorFilter.matrix([
      1, 0, 0, 0, 0,
      0, .55, .50, 0, 5,
      .29, .14, .85, 0, 3,
      0, 0, 0, 1, 0,
    ]),
  ),
  lilac(
    ColorFilter.matrix([
      .42, .49, .14, 0, 4,
      0, .82, .24, 0, 0,
      .75, .30, .10, 0, 0,
      0, 0, 0, 1, 0,
    ]),
  ),
  gold(
    ColorFilter.matrix([
      1.12, 0, 0, 0, 0,
      .31, .92, 0, 0, 0,
      0, 0, .74, 0, 0,
      0, 0, 0, 1, 0,
    ]),
  );

  // dart format on
  const _Style(this.filter);
  final ColorFilter? filter;
}

class BoxSprite {
  BoxSprite(this.image);

  final ui.Image image;
  final _paint = Paint()..filterQuality = FilterQuality.medium;
  static const _ink = Color(0xff51291f);
  static const _paper = Color(0xfffff1d0);
  static const _styles = [
    _Style.cardboard,
    _Style.lagoon,
    _Style.berry,
    _Style.lilac,
  ];
  final _bonus = TextPainter(
    text: const TextSpan(
      text: '×2',
      style: TextStyle(
        color: _paper,
        fontFamily: 'Fredoka',
        fontWeight: FontWeight.w700,
        fontSize: 57,
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void dispose() => _bonus.dispose();

  void paint(Canvas canvas, Rect bounds, Run run, double time) {
    final style = run.goldenBox
        ? _Style.gold
        : _styles[run.boxIndex % _styles.length];
    _paint.colorFilter = style.filter;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      bounds,
      _paint,
    );
    if (style == _Style.cardboard) return;

    // The sticker covers the paw print, clear of the tape above and below.
    canvas.save();
    canvas.translate(bounds.center.dx, bounds.top + bounds.height * .576);
    canvas.scale(bounds.width / 500);
    canvas.rotate(style == _Style.berry ? .14 : -.11);
    final paint = Paint()..color = const Color(0x602c180f);
    canvas.drawOval(const Rect.fromLTRB(-53, -40, 53, 48), paint);
    canvas.drawOval(const Rect.fromLTRB(-53, -44, 53, 44), paint..color = _ink);
    canvas.drawOval(
      const Rect.fromLTRB(-50, -41, 50, 41),
      paint..color = _paper,
    );
    switch (style) {
      case _Style.cardboard:
        break;
      case _Style.lagoon:
        final fish = Path()
          ..moveTo(-40, -18)
          ..lineTo(-18, -9)
          ..cubicTo(-2, -30, 28, -24, 40, 0)
          ..cubicTo(28, 24, -2, 30, -18, 9)
          ..lineTo(-40, 18)
          ..quadraticBezierTo(-33, 0, -40, -18)
          ..close();
        _icon(canvas, fish, const Color(0xff43bcd2));
        canvas.drawCircle(const Offset(23, -4), 4.5, paint..color = _ink);
        canvas.drawPath(
          Path()
            ..moveTo(8, -19)
            ..quadraticBezierTo(-4, 0, 8, 19),
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
      case _Style.berry:
        final heart = Path()
          ..moveTo(0, 29)
          ..cubicTo(-58, -6, -20, -43, 0, -18)
          ..cubicTo(20, -43, 58, -6, 0, 29)
          ..close();
        _icon(canvas, heart, const Color(0xffff566c));
        canvas.drawOval(
          const Rect.fromLTRB(-21, -18, -10, -11),
          paint..color = _paper,
        );
      case _Style.lilac:
        final moon = Path()
          ..moveTo(1, -28)
          ..cubicTo(-16, 0, 7, 19, 27, 8)
          ..cubicTo(16, 40, -31, 31, -29, -2)
          ..quadraticBezierTo(-26, -29, 1, -28)
          ..close();
        _icon(canvas, moon, const Color(0xffffc342));
        canvas.drawCircle(
          const Offset(17, -13),
          10,
          paint..color = const Color(0xff8359b8),
        );
        drawSparkle(canvas, const Offset(17, -13), 8, 1);
      case _Style.gold:
        canvas.drawOval(
          const Rect.fromLTRB(-45, -36, 45, 36),
          paint..color = const Color(0xffa43622),
        );
        _bonus.paint(canvas, -_bonus.size.center(Offset.zero));
    }
    canvas.restore();

    if (style == _Style.gold) {
      for (var i = 0; i < 6; i++) {
        final pulse = .5 + .5 * sin(time * 4 + i * 2.4);
        final center =
            bounds.topLeft +
            Offset(
              bounds.width * (.23 + (i % 3) * .06 + (i ~/ 3) * .42),
              bounds.height * (.40 + (i * 3 % 5) * .09),
            );
        drawSparkle(canvas, center, bounds.width * .042 * pulse, 1);
      }
    }
  }

  void _icon(Canvas canvas, Path path, Color color) {
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 4,
    );
  }
}
