import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'round.dart';

// dart format off
enum _Light {
  morning(null, Color(0x00000000)),
  sunset(
    ColorFilter.matrix([
      0.60, 0.62, 0, 0, 6,
      0.20, 0.67, 0, 0, 5,
      0.15, 0, 0.73, 0, 12,
      0, 0, 0, 1, 0,
    ]),
    Color(0x70f78299),
  ),
  twilight(
    ColorFilter.matrix([
      0.56, 0.19, 0, 0, 12,
      0.03, 0.68, 0, 0, 8,
      0.31, 0.28, 0.41, 0, 32,
      0, 0, 0, 1, 0,
    ]),
    Color(0xb055499e),
  );

  // dart format on
  const _Light(this.filter, this.sky);
  final ColorFilter? filter;
  final Color sky;
}

class Room {
  Room(this.image);

  final ui.Image image;
  final _paint = Paint()..filterQuality = FilterQuality.medium;
  static const _boxesPerLight = 2;

  void paint(Canvas canvas, Size size, Run run, double time) {
    // Fade during the result so the light is steady while aiming.
    final step = run.boxIndex ~/ _boxesPerLight;
    final changing =
        run.phase == Phase.landed && (run.boxIndex + 1) % _boxesPerLight == 0;
    final mix = changing
        ? Curves.easeInOut.transform(
            (run.elapsed / Run.resultDuration - .2).clamp(0, .8) / .8,
          )
        : 0.0;
    const lights = _Light.values;
    final current = lights[step % lights.length];
    final next = lights[(step + 1) % lights.length];
    final rect = Offset.zero & size;
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    _paint
      ..colorFilter = current.filter
      ..color = Colors.white;
    canvas.drawImageRect(image, source, rect, _paint);
    if (mix > 0) {
      _paint
        ..colorFilter = next.filter
        ..color = Colors.white.withValues(alpha: mix);
      canvas.drawImageRect(image, source, rect, _paint);
    }

    final sky = Color.lerp(current.sky, next.sky, mix)!;
    if (sky.a > 0) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height * .84),
            [sky, sky.withValues(alpha: 0)],
          ),
      );
    }
    _particles(canvas, size, current, time, 1 - mix);
    if (mix > 0) _particles(canvas, size, next, time, mix);
  }

  void _particles(
    Canvas canvas,
    Size size,
    _Light light,
    double t,
    double opacity,
  ) {
    final paint = Paint();
    final unit = min(size.width, size.height * .52) / 390;
    final dusk = light == _Light.twilight;
    for (var i = 0; i < (dusk ? 30 : 15); i++) {
      final phase = i * 2.4;
      final pulse = .5 + .5 * sin(phase + t * (1.1 + i % 4 * .28));
      final x =
          size.width * ((.13 + i * .618) % 1) +
          12 * unit * sin(t * .65 + phase);
      final progress =
          (i * .37 + .14 * sin(i * 7.6) + (dusk ? 0 : t * .045)) % 1;
      final y = size.height * (.12 + .61 * progress);
      final fade = opacity * min(1.0, 12 * min(progress, 1 - progress));
      final r = unit * (1.3 + i % 4 * .65);
      switch (light) {
        case _Light.morning:
          paint.color = const Color(
            0xfffffaca,
          ).withValues(alpha: pulse * fade * .8);
          canvas.drawCircle(Offset(x, y), r * .72, paint);
        case _Light.sunset:
          paint.color = const Color(
            0xfffff0da,
          ).withValues(alpha: (.35 + pulse * .5) * fade);
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(phase + t * .8);
          canvas.drawOval(Rect.fromLTRB(-r * 2, -r, r * 2, r), paint);
          canvas.restore();
        case _Light.twilight:
          drawSparkle(
            canvas,
            Offset(x, y),
            r * (1 + pulse),
            opacity * (.2 + .8 * pulse),
          );
      }
    }
  }
}

final _star = Path()
  ..moveTo(0, -1)
  ..quadraticBezierTo(.12, -.12, .82, 0)
  ..quadraticBezierTo(.12, .12, 0, 1)
  ..quadraticBezierTo(-.12, .12, -.82, 0)
  ..quadraticBezierTo(-.12, -.12, 0, -1);

void drawSparkle(Canvas canvas, Offset center, double radius, double opacity) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(radius);
  canvas.drawPath(
    _star,
    Paint()..color = const Color(0xfffffccd).withValues(alpha: opacity),
  );
  canvas.restore();
}
