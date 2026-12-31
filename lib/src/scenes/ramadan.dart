import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'kit.dart';
import 'scene.dart';

/// Swinging lanterns, a crescent, a mosque skyline and the iftar cannon.
class RamadanScene extends EventScene {
  /// Creates the scene.
  const RamadanScene();

  static double _ground(SceneFrame f) => f.h - 34 * f.u;

  static Offset _cannon(SceneFrame f) =>
      Offset(f.w - math.max(56 * f.u, f.w * 0.14), _ground(f) + 6 * f.u);

  @override
  void paintStill(Canvas canvas, SceneFrame f) {
    final u = f.u;
    final g = _ground(f);
    groundShade(canvas, f, f.h - 190 * u, 0x0B1230);
    _arch(canvas, f);
    crescent(canvas, Offset(f.w * 0.3, f.topInset + 78 * u), 32 * u);
    glow(canvas, Offset(f.w * 0.34, g - 30 * u), 190 * u, 0xFF9E3D, 0.24);
    final width = math.min(f.w * 0.64, 270 * u);
    mosque(
      canvas,
      f,
      ground: g,
      left: math.max(8 * u, f.w * 0.2 - width * 0.28),
      width: width,
      top: 0x5A4676,
      bottom: 0x231B45,
    );
    final sand = Rect.fromLTRB(0, g - 14 * u, f.w, f.h);
    canvas.drawPath(
      hills(f, g + 12 * u, 18 * u, 4.2),
      down(sand, [ink(0x6B4A35), ink(0x231723)]),
    );
    _drawCannon(canvas, _cannon(f), u);
  }

  /// A pointed arch with a pierced screen in the two upper corners.
  void _arch(Canvas canvas, SceneFrame f) {
    final u = f.u;
    final reach = f.topInset + 118 * u;
    final frame = Path()
      ..moveTo(0, 0)
      ..lineTo(f.w, 0)
      ..lineTo(f.w, reach)
      ..cubicTo(
        f.w - 12 * u,
        reach * 0.52,
        f.w * 0.72,
        reach * 0.24,
        f.w / 2,
        f.topInset * 0.12,
      )
      ..cubicTo(f.w * 0.28, reach * 0.24, 12 * u, reach * 0.52, 0, reach)
      ..close();
    final box = Rect.fromLTRB(0, 0, f.w, reach);
    canvas
      ..drawPath(frame, down(box, [ink(0x160F2B, 0.95), ink(0x3A2743, 0.9)]))
      ..save()
      ..clipPath(frame);
    final step = 23 * u;
    final gold = line(0xE0AC5A, 0.9 * u, 0.42);
    for (var y = 0.0; y < reach + step; y += step) {
      for (var x = f.w / 2 % step - step; x < f.w + step; x += step) {
        final c = Offset(x, y);
        canvas
          ..drawPath(star(c, step * 0.5, step * 0.34, 8), gold)
          ..drawCircle(c, step * 0.13, gold);
      }
    }
    canvas
      ..restore()
      ..drawPath(frame, line(0xF0C274, 1.6 * u, 0.85));
  }

  void _drawCannon(Canvas canvas, Offset base, double u) {
    canvas
      ..save()
      ..translate(base.dx, base.dy - 15 * u)
      ..rotate(0.42);
    final barrel = Rect.fromLTRB(-46 * u, -9 * u, 14 * u, 9 * u);
    canvas.drawPath(
      Path()
        ..moveTo(-46 * u, -7 * u)
        ..lineTo(12 * u, -10 * u)
        ..quadraticBezierTo(22 * u, 0, 12 * u, 10 * u)
        ..lineTo(-46 * u, 7 * u)
        ..close(),
      down(barrel, [ink(0xE2B064), ink(0x8A5A24), ink(0x3C2412)]),
    );
    for (final x in const [-48.0, -22.0, 4.0]) {
      final band = Rect.fromLTRB(x * u, -10.5 * u, (x + 6) * u, 10.5 * u);
      canvas.drawRRect(
        RRect.fromRectAndRadius(band, Radius.circular(2 * u)),
        down(band, [ink(0xFFD998), ink(0x7C4E1C)]),
      );
    }
    canvas.restore();
    final hub = base - Offset(0, 5 * u);
    final wood = line(0x9A6632, 3.4 * u);
    canvas
      ..drawLine(hub, base + Offset(34 * u, 9 * u), line(0x6E4420, 6 * u))
      ..drawCircle(hub, 16 * u, fill(0x2B1911, 0.6))
      ..drawCircle(hub, 16 * u, wood);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        hub,
        hub + Offset(math.cos(a), math.sin(a)) * 15 * u,
        line(0x9A6632, 2 * u),
      );
    }
    canvas.drawCircle(hub, 4 * u, fill(0xE2B064));
  }

  @override
  void paintMoving(Canvas canvas, SceneFrame f, double t) {
    final u = f.u;
    twinkles(canvas, f, t, 34, 0xFFE8BE);
    goldDust(canvas, f, t, 34);
    _shot(canvas, f, t);
    final top = f.topInset;
    final hung = [
      (0.07, 58.0, 25.0),
      (0.66, 46.0, 24.0),
      (0.81, 92.0, 40.0),
      (0.95, 40.0, 27.0),
    ];
    for (var i = 0; i < hung.length; i++) {
      final (x, cord, size) = hung[i];
      lantern(
        canvas,
        Offset(f.w * x, 0),
        top + cord * u,
        size * u,
        sway(t, i),
        flicker(t, i),
      );
    }
  }

  /// The cannon that is heard at sunset. The light grows and fades softly.
  void _shot(Canvas canvas, SceneFrame f, double t) {
    if (t < 1) return;
    final u = f.u;
    final age = (t - 1) % 4.0;
    if (age > 2.4) return;
    const way = Offset(-0.913, -0.407);
    final mouth = _cannon(f) - Offset(0, 15 * u) + way * 50 * u;
    if (age < 0.5) {
      final light = math.sin(age / 0.5 * math.pi);
      glow(canvas, mouth, 54 * u, 0xFFB347, 0.85 * light);
      canvas.drawPath(
        star(mouth + way * 6 * u, 18 * u * light, 7 * u * light, 7),
        fill(0xFFE7A8, 0.9 * light),
      );
    }
    final p = age / 2.4;
    for (var i = 0; i < 9; i++) {
      final far = easeOut(p) * (16 + 34 * rnd(i, 41)) * u;
      final c =
          mouth +
          way * far +
          Offset((rnd(i, 42) - 0.5) * 26 * u * p, -26 * u * p * rnd(i, 43));
      canvas.drawCircle(
        c,
        (5 + 13 * p + 4 * rnd(i, 44)) * u,
        fill(0xE9DCD0, 0.24 * (1 - p) * math.min(1, age * 6)),
      );
    }
  }
}
