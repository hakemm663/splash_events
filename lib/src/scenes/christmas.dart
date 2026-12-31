import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'kit.dart';
import 'scene.dart';

const List<int> _bulbs = [0xFF5A4F, 0xFFD25A, 0x55D98B, 0x5CB8FF, 0xFF8AD0];

/// Snow, a lit tree, a snowman, gifts and a string of lights.
class ChristmasScene extends EventScene {
  /// Creates the scene.
  const ChristmasScene();

  static double _ground(SceneFrame f) => f.h - 44 * f.u;

  // Close to the edge on a phone, but not lost in the corner of a tablet.
  static Offset _tree(SceneFrame f) =>
      Offset(math.max(62 * f.u, f.w * 0.16), _ground(f) + 6 * f.u);

  static Offset _snowman(SceneFrame f) =>
      Offset(f.w - math.max(62 * f.u, f.w * 0.16), _ground(f) + 10 * f.u);

  @override
  void paintStill(Canvas canvas, SceneFrame f) {
    final u = f.u;
    final g = _ground(f);
    final back = Rect.fromLTRB(0, g - 26 * u, f.w, f.h);
    canvas.drawPath(
      hills(f, g + 4 * u, 34 * u, 0.6),
      down(back, [ink(0x9DBBE8, 0.85), ink(0x5B7FBC)]),
    );
    _drawTree(canvas, _tree(f), 158 * u);
    _drawSnowman(canvas, _snowman(f), 124 * u);
    canvas.drawPath(
      hills(f, g + 20 * u, 22 * u, 2.4),
      down(back, [ink(0xF7FBFF), ink(0xB4CDF0)], const [0.3, 1]),
    );
    final tree = _tree(f);
    gift(
      canvas,
      tree + Offset(46 * u, 16 * u),
      34 * u,
      0xE5484D,
      0x9E1B25,
      0xFFE2A6,
    );
    gift(
      canvas,
      tree + Offset(-34 * u, 22 * u),
      28 * u,
      0x3E8BFF,
      0x1B4FB0,
      0xF4F7FF,
    );
    gift(
      canvas,
      _snowman(f) + Offset(-54 * u, 12 * u),
      26 * u,
      0x2FB67C,
      0x137048,
      0xFF6B6B,
    );
    // The wire of the lights.
    final wire = Path();
    for (var i = 0; i <= 60; i++) {
      final p = _wire(f, i / 60);
      i == 0 ? wire.moveTo(p.dx, p.dy) : wire.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(wire, line(0x2F5D49, 1.6 * u));
  }

  static Offset _wire(SceneFrame f, double x) => Offset(
    x * f.w,
    f.topInset + 12 * f.u + (math.sin(x * math.pi * 3)).abs() * 22 * f.u,
  );

  void _drawTree(Canvas canvas, Offset base, double h) {
    canvas.drawRect(
      Rect.fromLTWH(base.dx - h * 0.045, base.dy - h * 0.1, h * 0.09, h * 0.1),
      fill(0x5A3518),
    );
    const tiers = 5;
    for (var i = 0; i < tiers; i++) {
      final y = base.dy - h * (0.07 + i * 0.165);
      final half = h * (0.33 - i * 0.056);
      final top = y - h * 0.3;
      final tier = Path()..moveTo(base.dx, top);
      tier.quadraticBezierTo(
        base.dx + half * 0.3,
        y - h * 0.1,
        base.dx + half,
        y,
      );
      const waves = 6;
      for (var k = 0; k < waves; k++) {
        final x = base.dx + half - (k + 1) * 2 * half / waves;
        tier.quadraticBezierTo(x + half / waves, y + h * 0.045, x, y);
      }
      tier
        ..quadraticBezierTo(base.dx - half * 0.3, y - h * 0.1, base.dx, top)
        ..close();
      final box = Rect.fromLTRB(base.dx - half, top, base.dx + half, y);
      canvas
        ..drawPath(tier, fill(0x03170F, 0.35))
        ..drawPath(
          tier.shift(Offset(0, -h * 0.012)),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [ink(0x3FA36B), ink(0x1B6B45), ink(0x0B3F2A)],
            ).createShader(box),
        );
      // Snow that caught on the edge.
      for (var k = 0; k < waves; k++) {
        final x = base.dx - half + (k + 0.5) * 2 * half / waves;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, y - h * 0.004),
            width: half * 0.26,
            height: h * 0.017,
          ),
          fill(0xF2F8FF, 0.9),
        );
      }
    }
  }

  void _drawSnowman(Canvas canvas, Offset base, double h) {
    final low = base - Offset(0, h * 0.24);
    final mid = base - Offset(0, h * 0.53);
    final head = base - Offset(0, h * 0.75);
    final arm = line(0x6B4423, h * 0.022);
    canvas
      ..drawPath(
        Path()
          ..moveTo(mid.dx - h * 0.15, mid.dy)
          ..lineTo(mid.dx - h * 0.34, mid.dy - h * 0.13)
          ..moveTo(mid.dx - h * 0.27, mid.dy - h * 0.085)
          ..lineTo(mid.dx - h * 0.31, mid.dy - h * 0.18),
        arm,
      )
      ..drawPath(
        Path()
          ..moveTo(mid.dx + h * 0.15, mid.dy)
          ..lineTo(mid.dx + h * 0.32, mid.dy - h * 0.07),
        arm,
      );
    ball(canvas, low, h * 0.25, 0xFFFFFF, 0x9DB9E2);
    ball(canvas, mid, h * 0.185, 0xFFFFFF, 0xA9C2E6);
    ball(canvas, head, h * 0.145, 0xFFFFFF, 0xB2C9EA);
    // Scarf.
    final scarf = Rect.fromCenter(
      center: head + Offset(0, h * 0.135),
      width: h * 0.27,
      height: h * 0.065,
    );
    final round = RRect.fromRectAndRadius(scarf, Radius.circular(h * 0.03));
    final tail = Path()
      ..moveTo(scarf.right - h * 0.09, scarf.center.dy)
      ..lineTo(scarf.right - h * 0.01, scarf.center.dy)
      ..lineTo(scarf.right + h * 0.02, scarf.bottom + h * 0.15)
      ..lineTo(scarf.right - h * 0.06, scarf.bottom + h * 0.16)
      ..close();
    canvas
      ..drawPath(tail, fill(0xC22A33))
      ..drawRRect(round, down(scarf, [ink(0xF0525A), ink(0xB4222C)]));
    for (var i = 0; i < 2; i++) {
      canvas.drawCircle(
        mid + Offset(0, h * (0.02 + i * 0.09)),
        h * 0.014,
        fill(0x26303F),
      );
    }
    // Face.
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..drawCircle(
          head + Offset(side * h * 0.05, -h * 0.03),
          h * 0.015,
          fill(0x1D2633),
        )
        ..drawCircle(
          head + Offset(side * h * 0.085, h * 0.03),
          h * 0.024,
          fill(0xFF8FA0, 0.45),
        );
    }
    canvas
      ..drawArc(
        Rect.fromCircle(center: head + Offset(0, h * 0.01), radius: h * 0.07),
        0.6,
        math.pi - 1.2,
        false,
        line(0x1D2633, h * 0.011),
      )
      ..drawPath(
        Path()
          ..moveTo(head.dx, head.dy - h * 0.012)
          ..lineTo(head.dx - h * 0.11, head.dy + h * 0.018)
          ..lineTo(head.dx, head.dy + h * 0.022)
          ..close(),
        fill(0xF58A2C),
      );
    // Hat.
    final brim = Rect.fromCenter(
      center: head - Offset(0, h * 0.115),
      width: h * 0.29,
      height: h * 0.035,
    );
    final crown = Rect.fromLTRB(
      head.dx - h * 0.095,
      brim.top - h * 0.135,
      head.dx + h * 0.095,
      brim.center.dy,
    );
    final felt = [ink(0x3A4763), ink(0x141B2B)];
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(crown, Radius.circular(h * 0.015)),
        down(crown, felt),
      )
      ..drawRect(
        Rect.fromLTRB(crown.left, brim.top - h * 0.03, crown.right, brim.top),
        fill(0xD8323C),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(brim, Radius.circular(h * 0.02)),
        down(brim, felt),
      );
  }

  @override
  void paintMoving(Canvas canvas, SceneFrame f, double t) {
    final u = f.u;
    const lamps = 19;
    for (var i = 0; i < lamps; i++) {
      final p = _wire(f, (i + 0.5) / lamps) + Offset(0, 5 * u);
      final on = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * 2.4 + i * 1.9));
      final rgb = _bulbs[i % 5];
      glow(canvas, p, 15 * u, rgb, 0.55 * on);
      canvas
        ..drawOval(
          Rect.fromCenter(center: p, width: 5.4 * u, height: 8.4 * u),
          fill(rgb, 0.6 + 0.4 * on),
        )
        ..drawCircle(p - Offset(1 * u, 1.6 * u), 1.1 * u, fill(0xFFFFFF, on));
    }

    final tree = _tree(f);
    final h = 158 * u;
    for (var i = 0; i < 5; i++) {
      final y = tree.dy - h * (0.12 + i * 0.165);
      final half = h * (0.25 - i * 0.045);
      final count = 6 - i;
      for (var k = 0; k < count; k++) {
        final x = count == 1 ? 0.0 : (k / (count - 1)) * 2 - 1;
        final p = Offset(tree.dx + x * half, y - (1 - x * x) * h * -0.022);
        final on = 0.5 + 0.5 * math.sin(t * 2.1 + i * 2.3 + k * 1.4);
        final rgb = _bulbs[(i + k) % 5];
        glow(canvas, p, 10 * u, rgb, 0.2 + 0.55 * on);
        canvas.drawCircle(p, 2.3 * u, fill(rgb));
        canvas.drawCircle(
          p - Offset(0.6 * u, 0.6 * u),
          0.8 * u,
          fill(0xFFFFFF, 0.9),
        );
      }
    }
    final top = tree - Offset(0, h * 1.05);
    final shine = 0.75 + 0.25 * math.sin(t * 2);
    glow(canvas, top, 42 * u, 0xFFD873, 0.75 * shine);
    canvas
      ..drawPath(star(top, 25 * u * shine, 1.6 * u, 4), fill(0xFFF6D8, 0.55))
      ..drawPath(star(top, 12 * u, 5.2 * u, 5), fill(0xFFD766))
      ..drawPath(star(top, 6.5 * u, 2.8 * u, 5), fill(0xFFF5CF));

    _snow(canvas, f, t);
    if (f.logoSize case final logo?) _hat(canvas, f, logo, t);
  }

  void _snow(Canvas canvas, SceneFrame f, double t) {
    final rgb = f.onLight ? 0x8DB3E2 : 0xFFFFFF;
    final count = (90 * f.w / (390 * f.u)).clamp(90, 170).toInt();
    for (var i = 0; i < count; i++) {
      final depth = rnd(i, 31);
      final speed = 0.05 + depth * 0.075;
      final y = ((rnd(i, 32) + t * speed) % 1.0) * (f.h + 30) - 15;
      final x =
          rnd(i, 33) * f.w +
          math.sin(t * (0.5 + depth * 0.6) + i * 1.3) * (8 + 14 * depth) * f.u;
      if (i % 13 == 0) {
        _flake(
          canvas,
          Offset(x, y),
          (6 + depth * 6) * f.u,
          t * 0.4 + i,
          f.onLight ? 0x7FA9DD : 0xE8F4FF,
        );
      } else {
        final r = (0.9 + depth * 2.3) * f.u;
        if (depth > 0.7) {
          canvas.drawCircle(Offset(x, y), r * 1.9, fill(rgb, 0.16));
        }
        canvas.drawCircle(Offset(x, y), r, fill(rgb, 0.4 + depth * 0.5));
      }
    }
  }

  void _flake(Canvas canvas, Offset c, double r, double turn, int rgb) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = turn + i * math.pi / 3;
      final way = Offset(math.cos(a), math.sin(a));
      final tip = c + way * r;
      path
        ..moveTo(c.dx, c.dy)
        ..lineTo(tip.dx, tip.dy);
      for (final at in const [0.45, 0.72]) {
        final from = c + way * r * at;
        for (final side in const [-1.0, 1.0]) {
          final b = a + side * math.pi / 3.4;
          final to = from + Offset(math.cos(b), math.sin(b)) * r * 0.27;
          path
            ..moveTo(from.dx, from.dy)
            ..lineTo(to.dx, to.dy);
        }
      }
    }
    canvas.drawPath(path, line(rgb, r * 0.11, 0.75));
  }

  /// Drops on the upper right corner of the logo.
  void _hat(Canvas canvas, SceneFrame f, Size box, double t) {
    // A wide wordmark gets a hat for its height, not for its width.
    final logo = math.min(box.width, box.height * 1.6);
    final p = ((t - 0.7) / 0.7).clamp(0.0, 1.0);
    if (p == 0) return;
    final land = 1 - math.pow(2, -9 * p) * math.cos(p * 8);
    final s = logo * 0.62;
    canvas
      ..save()
      ..translate(
        f.w / 2 + box.width / 2 - logo * 0.17,
        f.h / 2 - box.height / 2 + logo * 0.07 - (1 - land) * logo * 0.7,
      )
      ..rotate(0.38);
    final cone = Path()
      ..moveTo(-s * 0.46, 0)
      ..cubicTo(-s * 0.36, -s * 0.44, -s * 0.06, -s * 0.66, s * 0.22, -s * 0.52)
      ..cubicTo(s * 0.5, -s * 0.38, s * 0.62, -s * 0.12, s * 0.66, s * 0.1)
      ..cubicTo(s * 0.56, -s * 0.02, s * 0.46, -s * 0.12, s * 0.38, -s * 0.13)
      ..quadraticBezierTo(s * 0.44, -s * 0.06, s * 0.46, 0)
      ..close();
    final around = cone.getBounds();
    canvas
      ..drawPath(cone.shift(Offset(0, s * 0.04)), fill(0x000000, 0.25 * p))
      ..drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [ink(0xFF5B58), ink(0xD3222C), ink(0x86101A)],
          ).createShader(around),
      );
    final brim = RRect.fromRectAndRadius(
      Rect.fromLTRB(-s * 0.54, -s * 0.09, s * 0.52, s * 0.11),
      Radius.circular(s * 0.1),
    );
    canvas.drawRRect(
      brim,
      down(brim.outerRect, [ink(0xFFFFFF), ink(0xC9D9EE)]),
    );
    ball(canvas, Offset(s * 0.67, s * 0.13), s * 0.105, 0xFFFFFF, 0xC3D4EB);
    canvas.restore();
  }
}
