import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'box.dart';
import 'room.dart';
import 'round.dart';

class Scene {
  Scene({required ui.Image room, required ui.Image box, required this.cats})
    : _room = Room(room),
      _box = BoxSprite(box);

  final Room _room;
  final BoxSprite _box;
  final ui.Image cats;
  double _time = 0;
  void update(double dt) => _time += dt;
  void dispose() => _box.dispose();
  final _paint = Paint()..filterQuality = FilterQuality.medium;

  // Trim margins individually so the visible belly defines the fit.
  static const _frames = [
    Rect.fromLTRB(90, 14, 450, 501),
    Rect.fromLTRB(588, 14, 948, 501),
    Rect.fromLTRB(1087, 14, 1449, 501),
    Rect.fromLTRB(89, 525, 459, 1012),
    Rect.fromLTRB(586, 525, 953, 1012),
    Rect.fromLTRB(1041, 542, 1479, 995),
  ];

  void paint(Canvas canvas, double w, double h, Run run, double bottomInset) {
    if (w <= 0 || h <= 0) return;
    final field = min(w, h * 0.52);
    final cx = w / 2;
    _room.paint(canvas, Size(w, h), run, _time);

    final opening = field * run.boxWidth;
    // The aperture in the box sprite spans x=319..1455 at y=220.
    final scale = opening / 1136;
    final base = min(h * 0.87, h - bottomInset - 72);
    final rim = base - (805 - 220) * scale;
    final boxRect = Rect.fromLTWH(
      cx - 887 * scale,
      rim - 220 * scale,
      1774 * scale,
      887 * scale,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, base),
        width: opening * 1.18,
        height: opening * 0.085,
      ),
      Paint()
        ..color = const Color(0x60442110)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, field * 0.018),
    );
    _box.paint(canvas, boxRect, run, _time);

    final time = run.elapsed;
    final over = run.phase == Phase.gameOver;
    final width = field * run.catWidth;
    if (over && run.rating == Rating.tooSmall) {
      _peek(canvas, cx, rim, width, time);
      return;
    }
    final stuck = over && run.rating == Rating.oops;
    final landed = run.phase == Phase.landed;
    final falling = run.phase == Phase.falling;
    final dropping = falling || stuck || landed;
    final idle = run.phase == Phase.ready;
    final frame = _frames[landed || stuck ? run.rating.index + 1 : 0];
    final drop = falling ? pow(time / Run.fallDuration, 2).toDouble() : 0.0;
    final start = h * 0.39 + width * 0.50;
    var catH = min(width * frame.height / frame.width, start - h * .155);
    final depth = switch (run.rating) {
      Rating.oops => 0.0,
      Rating.tooSmall => catH,
      _ => width * 0.48,
    };
    final end = rim + depth;
    var bottom = dropping
        ? (falling ? ui.lerpDouble(start, end, drop)! : end)
        : start;
    if (idle) bottom += sin(time * 3) * field * 0.012;

    var catW = width;
    var dx = 0.0;
    if (landed || stuck) {
      final impact = exp(-time * 8) * sin(time * 26);
      catH *= 1 - 0.20 * impact;
      catW *= 1 + 0.10 * impact;
      if (stuck) {
        dx = field * 0.038 * sin(time * 46) * exp(-time * 5);
        catH = min(catH, h * 0.39);
        bottom += field * 0.023;
      }
    }
    // Occlude only the part below the box lip, including during descent.
    canvas.save();
    if (!stuck) canvas.clipRect(Rect.fromLTRB(0, 0, w, rim));
    final target = Rect.fromCenter(
      center: Offset(cx + dx, bottom - catH / 2),
      width: catW,
      height: catH,
    );
    canvas.drawImageRect(cats, frame, target, _paint);
    canvas.restore();
    if (run.phase == Phase.growing) {
      _motion(canvas, target, time);
    } else if (landed && run.percent >= 95 && time < 1.1) {
      _confetti(canvas, cx, rim, field, time);
    }
  }

  // Isolate the ears and face in the second sprite, leaving the tail and bow inside.
  static final _head = Path()
    ..moveTo(623, 269)
    ..quadraticBezierTo(646, 243, 691, 225)
    ..quadraticBezierTo(696, 194, 713, 175)
    ..quadraticBezierTo(720, 171, 746, 195)
    ..quadraticBezierTo(771, 191, 795, 196)
    ..quadraticBezierTo(823, 168, 829, 177)
    ..quadraticBezierTo(844, 194, 850, 224)
    ..quadraticBezierTo(895, 243, 917, 269)
    ..close();

  void _peek(Canvas canvas, double cx, double rim, double width, double time) {
    const delay = .15;
    if (time <= delay) return;
    final rise = Curves.easeOutBack.transform(
      ((time - delay) / .43).clamp(0, 1),
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(cx - width / 2, 0, cx + width / 2, rim));
    canvas.translate(cx, rim);
    canvas.scale(width / 300);
    canvas.translate(-771, -170 - 89 * rise);
    canvas.clipPath(_head);
    canvas.drawImageRect(cats, _frames[1], _frames[1], _paint);
    canvas.restore();
  }

  void _motion(Canvas canvas, Rect bounds, double time) {
    final stroke = Paint()
      ..color = const Color(0xff492719)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final sign in [-1, 1]) {
      for (var i = 0; i < 2; i++) {
        final x =
            bounds.center.dx +
            sign * (bounds.width / 2 + 8 + i * 8 + sin(time * 15) * 2);
        final y = bounds.top + bounds.height * 0.69;
        final r = bounds.height * (0.055 - 0.015 * i);
        canvas.drawPath(
          Path()
            ..moveTo(x, y - r)
            ..quadraticBezierTo(x + sign * r * .45, y, x, y + r),
          stroke,
        );
      }
    }
  }

  void _confetti(Canvas canvas, double cx, double rim, double field, double t) {
    const colors = [0xfff76c50, 0xffffc328, 0xff46b8e2, 0xffa476e6];
    final paint = Paint();
    for (var i = 0; i < 26; i++) {
      final x =
          cx +
          field * (i.isEven ? -1 : 1) * (0.18 + t * (0.15 + (i % 7) * 0.1));
      final y = rim - field * (0.12 + (2.1 + (i % 9) * .13) * t - 2.65 * t * t);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i + t * 8);
      paint.color = Color(
        colors[i % colors.length],
      ).withValues(alpha: min(1, (1.1 - t) * 4));
      canvas.drawRRect(
        RRect.fromLTRBR(-4, -6, 4, 6, const Radius.circular(2)),
        paint,
      );
      canvas.restore();
    }
  }
}
