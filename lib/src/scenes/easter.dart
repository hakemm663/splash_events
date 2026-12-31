import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'kit.dart';
import 'scene.dart';

/// Painted eggs, spring flowers, butterflies and falling petals.
class EasterScene extends EventScene {
  /// Creates the scene.
  const EasterScene();

  @override
  void paintStill(Canvas canvas, SceneFrame f) {
    final u = f.u;
    final g = f.h - 42 * u;
    glow(canvas, Offset(f.w / 2, f.h), 230 * u, 0xFFE9A0, 0.3);
    final grass = Rect.fromLTRB(0, g - 24 * u, f.w, f.h);
    canvas.drawPath(
      hills(f, g + 4 * u, 30 * u, 0.4),
      down(grass, [ink(0x6CC48A), ink(0x2B7A5A)]),
    );
    for (var i = 0; i < 9; i++) {
      final x = f.w * (i + 0.5) / 9 + (rnd(i, 61) - 0.5) * 20 * u;
      final far = (x / f.w - 0.5).abs() * 2;
      _flower(
        canvas,
        Offset(x, g + 12 * u),
        (22 + 34 * far * rnd(i, 62) + 14 * far) * u,
        const [0xFF8FB8, 0xFFD166, 0xC9A2FF, 0xFFFFFF][i % 4],
        u,
      );
    }
    final edge = math.max(46 * u, f.w * 0.11);
    _egg(
      canvas,
      Offset(edge, g + 16 * u),
      60 * u,
      -0.12,
      0x5CB8FF,
      0x2C6FCF,
      0xFFE38A,
      0,
    );
    _egg(
      canvas,
      Offset(edge + 44 * u, g + 22 * u),
      44 * u,
      0.16,
      0xFF9CC2,
      0xD9568D,
      0xFFFFFF,
      1,
    );
    _egg(
      canvas,
      Offset(f.w - edge, g + 16 * u),
      64 * u,
      0.1,
      0xB894FF,
      0x7450CF,
      0x8FF0D0,
      1,
    );
    _egg(
      canvas,
      Offset(f.w - edge - 46 * u, g + 23 * u),
      42 * u,
      -0.14,
      0xFFC45E,
      0xE58A24,
      0xFFFFFF,
      0,
    );
    canvas.drawPath(
      hills(f, g + 27 * u, 14 * u, 2.6),
      down(grass, [ink(0x8FDB8E), ink(0x2F8A5C)]),
    );
    for (var i = 0; i < 70; i++) {
      final x = f.w * rnd(i, 63);
      final y = g + (18 + 10 * rnd(i, 64)) * u;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + (rnd(i, 65) - 0.5) * 8 * u, y - (7 + 7 * rnd(i, 66)) * u),
        line(i.isEven ? 0xA8EBA0 : 0x57B678, 1.6 * u, 0.9),
      );
    }
  }

  void _flower(Canvas canvas, Offset base, double h, int rgb, double u) {
    final head = base - Offset(0, h);
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(base.dx + 5 * u, base.dy - h / 2, head.dx, head.dy),
      line(0x3C9A63, 2 * u),
    );
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      ball(
        canvas,
        head + Offset(math.cos(a), math.sin(a)) * 5.4 * u,
        4.3 * u,
        rgb,
        Color.lerp(ink(rgb), ink(0x8A4A8A), 0.25)!.toARGB32() & 0xFFFFFF,
      );
    }
    canvas.drawCircle(head, 3.6 * u, fill(0xF6B73C));
  }

  void _egg(
    Canvas canvas,
    Offset base,
    double h,
    double tilt,
    int light,
    int dark,
    int trim,
    int pattern,
  ) {
    canvas
      ..save()
      ..translate(base.dx, base.dy)
      ..rotate(tilt);
    final w = h * 0.38;
    final egg = Path()
      ..moveTo(0, -h)
      ..cubicTo(w * 0.75, -h, w, -h * 0.55, w, -h * 0.38)
      ..cubicTo(w, -h * 0.12, w * 0.55, 0, 0, 0)
      ..cubicTo(-w * 0.55, 0, -w, -h * 0.12, -w, -h * 0.38)
      ..cubicTo(-w, -h * 0.55, -w * 0.75, -h, 0, -h)
      ..close();
    final box = Rect.fromLTRB(-w, -h, w, 0);
    canvas
      ..drawPath(
        egg,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.35),
            radius: 1,
            colors: [ink(light), ink(dark)],
          ).createShader(box),
      )
      ..save()
      ..clipPath(egg);
    for (final y in const [0.28, 0.62]) {
      if (pattern == 0) {
        final wave = Path()..moveTo(-w, -h * y);
        for (var i = 0; i < 8; i++) {
          wave.lineTo(-w + (i + 1) * w / 4, -h * (y + (i.isEven ? 0.08 : 0)));
        }
        canvas.drawPath(wave, line(trim, h * 0.035));
      } else {
        canvas.drawRect(
          Rect.fromLTRB(-w, -h * (y + 0.09), w, -h * y),
          fill(trim, 0.9),
        );
      }
    }
    for (var i = -2; i <= 2; i++) {
      canvas.drawCircle(Offset(i * w * 0.42, -h * 0.5), h * 0.032, fill(trim));
    }
    canvas
      ..restore()
      ..drawOval(
        Rect.fromCenter(
          center: Offset(-w * 0.42, -h * 0.7),
          width: w * 0.3,
          height: h * 0.17,
        ),
        fill(0xFFFFFF, 0.4),
      )
      ..restore();
  }

  @override
  void paintMoving(Canvas canvas, SceneFrame f, double t) {
    final u = f.u;
    for (var i = 0; i < 30; i++) {
      final y = ((rnd(i, 71) + t * (0.05 + 0.05 * rnd(i, 72))) % 1) * f.h;
      final x = rnd(i, 73) * f.w + math.sin(t + i) * 22 * u;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(t * 0.8 + i)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: (6 + 4 * rnd(i, 74)) * u,
            height: 4 * u,
          ),
          fill(i.isEven ? 0xFFB7D2 : 0xFFE4EE, 0.75),
        )
        ..restore();
    }
    for (var i = 0; i < 5; i++) {
      final low = i > 2;
      final x = f.w * (0.12 + 0.19 * i) + math.sin(t * 0.7 + i * 2) * 26 * u;
      final y =
          (low ? f.h - 165 * u : f.topInset + (44 + 26 * (i % 3)) * u) +
          math.sin(t * 1.3 + i) * 14 * u;
      _butterfly(canvas, Offset(x, y), (11 + 4 * rnd(i, 75)) * u, t, i);
    }
  }

  void _butterfly(Canvas canvas, Offset c, double s, double t, int i) {
    final open = 0.35 + 0.65 * math.sin(t * 9 + i * 2).abs();
    final rgb = const [0xFFB84D, 0x6FC8FF, 0xFF8FC0, 0xB79BFF, 0x7DE8B8][i];
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(math.sin(t * 0.7 + i * 2) * 0.35);
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..scale(side * open, 1);
      final wing = Path()
        ..moveTo(0, 0)
        ..cubicTo(s * 0.4, -s * 1.3, s * 1.5, -s * 1.1, s * 1.15, -s * 0.2)
        ..cubicTo(s * 1.05, 0, s * 0.6, s * 0.1, 0, 0)
        ..cubicTo(s * 0.9, 0, s * 1.05, s * 0.75, s * 0.55, s * 0.85)
        ..cubicTo(s * 0.25, s * 0.85, s * 0.05, s * 0.4, 0, 0)
        ..close();
      canvas
        ..drawPath(wing, fill(rgb, 0.95))
        ..drawPath(wing, line(0x3A2440, s * 0.09, 0.7))
        ..drawCircle(Offset(s * 0.8, -s * 0.55), s * 0.16, fill(0xFFFFFF, 0.8))
        ..restore();
    }
    canvas
      ..drawLine(
        Offset(0, -s * 0.4),
        Offset(0, s * 0.5),
        line(0x3A2440, s * 0.17),
      )
      ..restore();
  }
}
