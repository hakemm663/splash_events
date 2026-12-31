import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'kit.dart';
import 'scene.dart';

/// An ornate crescent, fireworks, lanterns and a mosque at dusk.
class EidAlFitrScene extends EventScene {
  /// Creates the scene.
  const EidAlFitrScene();

  @override
  void paintStill(Canvas canvas, SceneFrame f) {
    final u = f.u;
    final g = f.h - 30 * u;
    final dusk = Rect.fromLTRB(0, f.h - 230 * u, f.w, f.h);
    canvas.drawRect(
      dusk,
      down(dusk, [ink(0x7B3F8C, 0), ink(0xB4567E, 0.38), ink(0xF0955C, 0.6)]),
    );
    crescent(
      canvas,
      Offset(math.max(74 * u, f.w * 0.2), f.topInset + 104 * u),
      58 * u,
      ornate: true,
    );
    final width = math.min(f.w * 0.74, 320 * u);
    mosque(
      canvas,
      f,
      ground: g,
      left: f.w - width - math.max(6 * u, f.w * 0.05),
      width: width,
      top: 0x6A4186,
      bottom: 0x2C1B4E,
    );
    final floor = Rect.fromLTRB(0, g - 1, f.w, f.h);
    canvas.drawRect(floor, down(floor, [ink(0x4A2A5E), ink(0x1A0F33)]));
  }

  @override
  void paintMoving(Canvas canvas, SceneFrame f, double t) {
    final u = f.u;
    twinkles(canvas, f, t, 26, 0xFFE6F0);
    fireworks(canvas, f, t);
    goldDust(canvas, f, t, 26);
    final foot = f.h - 14 * u;
    final x = math.max(34 * u, f.w * 0.08);
    for (final (i, dx, size) in [(0, 0.0, 62.0), (1, 44.0, 40.0)]) {
      lantern(
        canvas,
        Offset(x + dx * u, foot - size * 1.45 * u),
        0,
        size * u,
        0,
        flicker(t, i),
      );
    }
  }
}

/// Sheep on a hill, a crescent, lanterns and a mosque skyline.
class EidAlAdhaScene extends EventScene {
  /// Creates the scene.
  const EidAlAdhaScene();

  static double _ground(SceneFrame f) => f.h - 40 * f.u;

  @override
  void paintStill(Canvas canvas, SceneFrame f) {
    final u = f.u;
    final g = _ground(f);
    groundShade(canvas, f, f.h - 200 * u, 0x0A2436);
    crescent(canvas, Offset(f.w * 0.78, f.topInset + 74 * u), 34 * u);
    glow(canvas, Offset(f.w * 0.5, g - 20 * u), 200 * u, 0xFFC36B, 0.2);
    final width = math.min(f.w * 0.62, 260 * u);
    mosque(
      canvas,
      f,
      ground: g + 2 * u,
      left: (f.w - width) / 2,
      width: width,
      top: 0x2C6E78,
      bottom: 0x12323F,
    );
    final grass = Rect.fromLTRB(0, g - 20 * u, f.w, f.h);
    canvas
      ..drawPath(
        hills(f, g + 6 * u, 26 * u, 1.2),
        down(grass, [ink(0x2F7A5A), ink(0x0F3A33)]),
      )
      ..drawPath(
        hills(f, g + 24 * u, 22 * u, 3.6),
        down(grass, [ink(0x4FA36E), ink(0x15503F)]),
      );
  }

  @override
  void paintMoving(Canvas canvas, SceneFrame f, double t) {
    final u = f.u;
    final g = _ground(f);
    twinkles(canvas, f, t, 34, 0xFFF0CF);
    goldDust(canvas, f, t, 28);
    for (final (i, x, cord, size) in [
      (0, 0.1, 74.0, 34.0),
      (1, 0.27, 40.0, 24.0),
      (2, 0.95, 48.0, 25.0),
    ]) {
      lantern(
        canvas,
        Offset(f.w * x, 0),
        f.topInset + cord * u,
        size * u,
        sway(t, i),
        flicker(t, i),
      );
    }
    final edge = math.max(58 * u, f.w * 0.14);
    _sheep(canvas, Offset(edge, g + 12 * u), 1.05 * u, 1, t, 0);
    _sheep(canvas, Offset(f.w - edge, g + 18 * u), 1.2 * u, -1, t, 1);
    _sheep(canvas, Offset(f.w - edge * 2.25, g + 20 * u), 0.72 * u, 1, t, 2);
  }

  /// [way] is 1 when it looks to the right.
  void _sheep(
    Canvas canvas,
    Offset base,
    double s,
    double way,
    double t,
    int i,
  ) {
    canvas
      ..save()
      ..translate(base.dx, base.dy)
      ..scale(s * way, s)
      ..drawOval(
        Rect.fromCenter(center: const Offset(0, 1), width: 74, height: 9),
        fill(0x04201A, 0.35),
      );
    for (final x in const [-20.0, -9.0, 10.0, 20.0]) {
      canvas.drawLine(Offset(x, -18), Offset(x, -1), line(0x3B2F33, 5));
    }
    const wool = [
      (-24.0, -32.0, 13.0),
      (-14.0, -43.0, 14.0),
      (2.0, -46.0, 14.5),
      (17.0, -41.0, 13.0),
      (25.0, -30.0, 12.0),
      (14.0, -21.0, 12.0),
      (-2.0, -19.0, 12.5),
      (-17.0, -21.0, 12.0),
      (0.0, -32.0, 19.0),
    ];
    for (final (x, y, r) in wool) {
      ball(canvas, Offset(x, y), r, 0xFFFDF6, 0xD9CDBB);
    }
    canvas.drawCircle(const Offset(-37, -34), 6, fill(0xEFE6D8));
    // A curl here and there.
    for (final (x, y, _) in wool.take(8)) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(x, y), radius: 4.5),
        0.4,
        4,
        false,
        line(0xC9BBA6, 1.2, 0.8),
      );
    }
    final nod = math.sin(t * 1.5 + i * 2.1);
    canvas
      ..translate(31, -44)
      ..rotate(0.1 + nod * 0.09);
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(side * 9 + 2, -4)
        ..rotate(side * (0.55 + 0.1 * math.sin(t * 3 + i)))
        ..drawOval(
          Rect.fromCenter(center: Offset(side * 6, 0), width: 14, height: 7),
          fill(0x4A3B40),
        )
        ..restore();
    }
    final face = Rect.fromCenter(
      center: const Offset(3, 5),
      width: 21,
      height: 28,
    );
    canvas.drawOval(face, down(face, [ink(0x5C4A50), ink(0x36292E)]));
    for (final (x, y) in const [(-6.0, -9.0), (1.0, -12.0), (9.0, -9.0)]) {
      ball(canvas, Offset(x + 1, y), 6.4, 0xFFFDF6, 0xDDD1C0);
    }
    final blink = (t + i * 1.3) % 3.4 < 0.14;
    for (final x in const [-1.5, 7.5]) {
      if (blink) {
        canvas.drawLine(
          Offset(x - 2, 2),
          Offset(x + 2, 2),
          line(0xFFFFFF, 1.2),
        );
      } else {
        canvas
          ..drawCircle(Offset(x, 2), 2.9, fill(0xFFFFFF))
          ..drawCircle(Offset(x + 0.6, 2.4), 1.6, fill(0x17110F));
      }
    }
    canvas
      ..drawArc(
        Rect.fromCenter(center: const Offset(3, 11), width: 9, height: 7),
        0.3,
        math.pi - 0.6,
        false,
        line(0xE7B7B0, 1.3),
      )
      ..restore();
  }
}
