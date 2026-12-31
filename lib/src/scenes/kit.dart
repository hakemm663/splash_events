import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'scene.dart';

/// A number from 0 to 1 that is always the same for [i] and [salt].
///
/// Particles are worked out from the time alone. So nothing is stored, and a
/// test sees the same picture every time.
double rnd(int i, [int salt = 0]) {
  final x = math.sin(i * 127.1 + salt * 311.7) * 43758.5453;
  return x - x.floorToDouble();
}

/// Slows down towards the end.
double easeOut(double x) => 1 - math.pow(1 - x.clamp(0.0, 1.0), 3).toDouble();

/// A colour from its hex value, with an opacity.
Color ink(int rgb, [double opacity = 1]) =>
    Color(0xFF000000 | rgb).withValues(alpha: opacity.clamp(0.0, 1.0));

/// A flat fill.
Paint fill(int rgb, [double opacity = 1]) => Paint()..color = ink(rgb, opacity);

/// A line with round ends.
Paint line(int rgb, double width, [double opacity = 1]) => Paint()
  ..color = ink(rgb, opacity)
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// A fill from top to bottom of [r].
Paint down(Rect r, List<Color> colors, [List<double>? stops]) =>
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      ).createShader(r);

/// A soft light. A gradient, because a real blur costs too much per frame.
void glow(Canvas canvas, Offset c, double radius, int rgb, double strength) {
  final r = Rect.fromCircle(center: c, radius: radius);
  canvas.drawRect(
    r,
    Paint()
      ..shader = RadialGradient(
        colors: [ink(rgb, strength), ink(rgb, strength * 0.35), ink(rgb, 0)],
        stops: const [0, 0.4, 1],
      ).createShader(r),
  );
}

/// A ball with light from the upper left.
void ball(Canvas canvas, Offset c, double radius, int light, int dark) {
  final r = Rect.fromCircle(center: c, radius: radius);
  canvas.drawCircle(
    c,
    radius,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.45),
        radius: 1.05,
        colors: [ink(light), ink(dark)],
        stops: const [0.25, 1],
      ).createShader(r),
  );
}

/// A star with [points] tips.
Path star(Offset c, double outer, double inner, int points, [double turn = 0]) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final a = turn - math.pi / 2 + i * math.pi / points;
    final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? outer : inner);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// Small stars that twinkle in the upper part of the sky.
void twinkles(Canvas canvas, SceneFrame f, double t, int count, int rgb) {
  for (var i = 0; i < count; i++) {
    final c = Offset(rnd(i, 1) * f.w, f.topInset + rnd(i, 2) * f.h * 0.34);
    final beat = 0.5 + 0.5 * math.sin(t * (0.8 + rnd(i, 3) * 1.6) + i * 2.4);
    final size = (0.8 + rnd(i, 4) * 1.6) * f.u;
    if (i % 7 == 0) {
      canvas.drawPath(
        star(c, size * 3.2, size * 0.5, 4),
        fill(rgb, 0.25 + 0.7 * beat),
      );
    } else {
      canvas.drawCircle(c, size, fill(rgb, 0.15 + 0.6 * beat));
    }
  }
}

/// Specks of gold that rise slowly from the ground.
void goldDust(Canvas canvas, SceneFrame f, double t, int count) {
  for (var i = 0; i < count; i++) {
    final life = (rnd(i, 5) + t * (0.06 + rnd(i, 6) * 0.07)) % 1.0;
    final x = rnd(i, 7) * f.w + math.sin(t * 0.9 + i) * 10 * f.u;
    final y = f.h * (1.0 - life * 0.75);
    final light = math.sin(life * math.pi) * (0.35 + 0.65 * rnd(i, 8));
    final size = (1 + rnd(i, 9) * 1.8) * f.u;
    canvas.drawCircle(Offset(x, y), size * 2.6, fill(0xFFB84A, light * 0.16));
    canvas.drawCircle(Offset(x, y), size, fill(0xFFE3A0, light * 0.9));
  }
}

const List<int> _fireColors = [
  0xFFC76B,
  0xFF7EB6,
  0x7FD4FF,
  0xB79BFF,
  0x7DF0C8,
];

/// Fireworks in the two upper corners.
///
/// One rocket goes up every 0.9 seconds and brightens softly. That is far below
/// the three flashes a second that can harm people (WCAG 2.3.1).
void fireworks(Canvas canvas, SceneFrame f, double t) {
  const every = 0.9;
  const rise = 0.55;
  const life = 2.0;
  final newest = (t / every).floor();
  for (var k = math.max(0, newest - 3); k <= newest; k++) {
    final age = t - k * every;
    if (age > rise + life) continue;
    final side = k.isEven ? 0.05 + rnd(k, 1) * 0.28 : 0.67 + rnd(k, 1) * 0.28;
    final c = Offset(side * f.w, f.topInset + f.h * (0.05 + rnd(k, 2) * 0.16));
    final rgb = _fireColors[k % _fireColors.length];
    if (age < rise) {
      final p = easeOut(age / rise);
      final head = Offset(c.dx, c.dy + (1 - p) * f.h * 0.2);
      canvas.drawLine(
        head,
        head + Offset(0, 22 * f.u * (1 - p) + 4),
        line(0xFFE9C2, 1.8 * f.u, 0.8),
      );
      continue;
    }
    final p = (age - rise) / life;
    final fade = p < 0.5 ? 1.0 : 1 - (p - 0.5) * 2;
    final reach = (52 + rnd(k, 3) * 34) * f.u;
    glow(canvas, c, reach * 1.3, rgb, 0.32 * (1 - p));
    for (var ring = 0; ring < 3; ring++) {
      final count = 22 - ring * 6;
      final far = reach * (1 - ring * 0.32) * easeOut(p * 1.5);
      final near = reach * (1 - ring * 0.32) * easeOut(p * 1.5 - 0.22);
      for (var i = 0; i < count; i++) {
        final a = (i + ring * 0.5) * 2 * math.pi / count + k;
        final way = Offset(math.cos(a), math.sin(a));
        final fall = Offset(0, 34 * f.u * p * p);
        final wobble = 0.86 + 0.14 * rnd(i, k + 11);
        final tip = c + way * far * wobble + fall;
        canvas.drawLine(
          c + way * near * wobble + fall * 0.7,
          tip,
          line(ring == 1 ? 0xFFF1D0 : rgb, 1.5 * f.u, 0.75 * fade),
        );
        canvas.drawCircle(tip, 1.7 * f.u * fade, fill(0xFFFFFF, 0.9 * fade));
      }
    }
  }
}

/// Paper strips that turn while they fall.
void confetti(Canvas canvas, SceneFrame f, double t, int count) {
  const colors = [0xF7C65B, 0x4FA8FF, 0xFF6F91, 0x5BE0B3, 0xB58CFF];
  for (var i = 0; i < count; i++) {
    final speed = 0.09 + rnd(i, 21) * 0.08;
    final y = ((rnd(i, 22) + t * speed) % 1.0) * (f.h + 40) - 20;
    final x = rnd(i, 23) * f.w + math.sin(t * 1.4 + i) * 16 * f.u;
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(t * (1 + rnd(i, 24)) + i);
    final flip = math.cos(t * (2 + rnd(i, 25) * 2) + i);
    final size = (3.4 + rnd(i, 26) * 3) * f.u;
    // Lighter in the middle of the screen, where the name of the app is.
    final middle = 1 - (y / f.h - 0.55).abs() * 2.2;
    final opacity = 0.9 - 0.5 * middle.clamp(0.0, 1.0);
    if (i % 4 == 0) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset.zero, width: size * 3, height: size * 2),
        0,
        2.6,
        false,
        line(colors[i % 5], 2 * f.u, opacity),
      );
    } else {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: size * flip.abs() + 0.6,
          height: size * 1.7,
        ),
        fill(colors[i % 5], opacity),
      );
    }
    canvas.restore();
  }
}

/// A gift box that stands on [base].
void gift(Canvas canvas, Offset base, double s, int light, int dark, int bow) {
  final box = Rect.fromLTWH(base.dx - s / 2, base.dy - s * 0.8, s, s * 0.8);
  final lid = Rect.fromLTWH(
    box.left - s * 0.05,
    box.top - s * 0.04,
    s * 1.1,
    s * 0.22,
  );
  Paint sides(Rect r, int a, int b) =>
      Paint()
        ..shader = LinearGradient(colors: [ink(a), ink(b)]).createShader(r);
  canvas
    ..drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(s * 0.05)),
      sides(box, light, dark),
    )
    ..drawRect(
      Rect.fromLTWH(base.dx - s * 0.08, box.top, s * 0.16, box.height),
      fill(bow, 0.95),
    )
    ..drawRect(
      Rect.fromLTWH(lid.left, lid.bottom, lid.width, s * 0.05),
      fill(0x000000, 0.18),
    )
    ..drawRRect(
      RRect.fromRectAndRadius(lid, Radius.circular(s * 0.05)),
      sides(lid, light, dark),
    )
    ..drawRect(
      Rect.fromLTWH(base.dx - s * 0.09, lid.top, s * 0.18, lid.height),
      fill(bow),
    );
  final knot = Offset(base.dx, lid.top);
  for (final side in const [-1.0, 1.0]) {
    final loop = Path()
      ..moveTo(knot.dx, knot.dy)
      ..cubicTo(
        knot.dx + side * s * 0.12,
        knot.dy - s * 0.34,
        knot.dx + side * s * 0.44,
        knot.dy - s * 0.26,
        knot.dx + side * s * 0.34,
        knot.dy - s * 0.06,
      )
      ..close();
    canvas
      ..drawPath(loop, fill(bow))
      ..drawPath(loop, line(0x000000, s * 0.015, 0.2));
  }
  canvas.drawCircle(knot, s * 0.075, fill(bow));
}

/// A thin moon with its light.
void crescent(Canvas canvas, Offset c, double r, {bool ornate = false}) {
  glow(canvas, c, r * 2.3, 0xFFCF7A, 0.34);
  final full = Path()..addOval(Rect.fromCircle(center: c, radius: r));
  final bite = Path()
    ..addOval(
      Rect.fromCircle(
        center: c + Offset(r * 0.42, -r * 0.16),
        radius: r * 0.82,
      ),
    );
  final moon = Path.combine(PathOperation.difference, full, bite);
  final box = Rect.fromCircle(center: c, radius: r);
  canvas.drawPath(
    moon,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF3CF), Color(0xFFF2C063), Color(0xFFB87A2A)],
      ).createShader(box),
  );
  if (!ornate) return;
  // Pierced metal: rows of petals along the widest part.
  canvas
    ..save()
    ..clipPath(moon);
  for (var ring = 0; ring < 4; ring++) {
    final far = r * (0.93 - ring * 0.13);
    const count = 34;
    for (var i = 0; i < count; i++) {
      final a = (i + (ring.isOdd ? 0.5 : 0)) * 2 * math.pi / count;
      final p = c + Offset(math.cos(a), math.sin(a)) * far;
      canvas.drawPath(
        star(p, r * 0.062, r * 0.026, 4, a),
        fill(0x6B3F12, 0.75),
      );
    }
  }
  canvas
    ..restore()
    ..drawPath(moon, line(0xFFF0C4, r * 0.025, 0.95));
}

/// A brass lantern that hangs from [top] and swings by [angle].
void lantern(
  Canvas canvas,
  Offset top,
  double cord,
  double s,
  double angle,
  double light,
) {
  canvas
    ..save()
    ..translate(top.dx, top.dy)
    ..rotate(angle);
  if (cord > 0) {
    canvas.drawLine(Offset.zero, Offset(0, cord), line(0xC9974A, 1.2, 0.8));
  }
  canvas.translate(0, cord);
  _lanternBody(canvas, s, light);
  canvas.restore();
}

void _lanternBody(Canvas canvas, double s, double light) {
  final middle = Offset(0, s * 0.92);
  glow(canvas, middle, s * 1.9, 0xFFA63D, 0.42 * light);
  Paint brass(Rect r) => Paint()
    ..shader = const LinearGradient(
      colors: [
        Color(0xFF7A4B17),
        Color(0xFFF6CF7F),
        Color(0xFFB57A2B),
        Color(0xFF6A3F12),
      ],
      stops: [0, 0.35, 0.7, 1],
    ).createShader(r);

  canvas.drawCircle(Offset(0, s * 0.07), s * 0.07, line(0xE9BE6C, s * 0.035));
  // Dome.
  final dome = Path()
    ..moveTo(-s * 0.3, s * 0.52)
    ..cubicTo(-s * 0.3, s * 0.3, -s * 0.06, s * 0.3, 0, s * 0.13)
    ..cubicTo(s * 0.06, s * 0.3, s * 0.3, s * 0.3, s * 0.3, s * 0.52)
    ..close();
  canvas.drawPath(dome, brass(Rect.fromLTWH(-s * 0.3, 0, s * 0.6, s * 0.5)));

  // Glass, wide in the middle.
  final glass = Path()
    ..moveTo(-s * 0.26, s * 0.58)
    ..lineTo(s * 0.26, s * 0.58)
    ..lineTo(s * 0.36, s * 0.86)
    ..lineTo(s * 0.24, s * 1.28)
    ..lineTo(-s * 0.24, s * 1.28)
    ..lineTo(-s * 0.36, s * 0.86)
    ..close();
  final box = Rect.fromLTRB(-s * 0.36, s * 0.58, s * 0.36, s * 1.28);
  canvas.drawPath(
    glass,
    Paint()
      ..shader = RadialGradient(
        radius: 0.75,
        colors: [
          ink(0xFFF8DC),
          Color.lerp(ink(0xF08C22), ink(0xFFC04D), light)!,
          ink(0x9A4A0E),
        ],
        stops: const [0.05, 0.5, 1],
      ).createShader(box),
  );
  final rib = line(0x6A3F12, s * 0.03);
  for (final x in const [-0.5, 0.0, 0.5]) {
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.26 * x, s * 0.58)
        ..lineTo(s * 0.36 * x, s * 0.86)
        ..lineTo(s * 0.24 * x, s * 1.28),
      rib,
    );
  }
  canvas
    ..drawLine(Offset(-s * 0.36, s * 0.86), Offset(s * 0.36, s * 0.86), rib)
    ..drawPath(glass, line(0xD9A24E, s * 0.035));

  for (final (double y, double half) in [(0.52, 0.33), (1.28, 0.29)]) {
    final band = Rect.fromLTRB(-s * half, s * y, s * half, s * (y + 0.07));
    canvas.drawRRect(
      RRect.fromRectAndRadius(band, Radius.circular(s * 0.03)),
      brass(band),
    );
  }
  final foot = Rect.fromLTRB(-s * 0.2, s * 1.35, s * 0.2, s * 1.45);
  canvas.drawPath(
    Path()
      ..moveTo(-s * 0.2, s * 1.35)
      ..lineTo(s * 0.2, s * 1.35)
      ..lineTo(s * 0.27, s * 1.45)
      ..lineTo(-s * 0.27, s * 1.45)
      ..close(),
    brass(foot),
  );
}

/// The small swing of a hanging thing.
double sway(double t, int i) => math.sin(t * 1.1 + i * 1.7) * 0.06;

/// A flame that is never quite steady.
double flicker(double t, int i) =>
    0.82 + 0.1 * math.sin(t * 5 + i * 2) + 0.08 * math.sin(t * 8.3 + i);

/// Domes and minarets along the ground, with lit windows.
void mosque(
  Canvas canvas,
  SceneFrame f, {
  required double ground,
  required double left,
  required double width,
  required int top,
  required int bottom,
}) {
  final s = width / 200;
  final shape = Path();
  void block(double x, double w, double h) =>
      shape.addRect(Rect.fromLTWH(left + x * s, ground - h * s, w * s, h * s));
  void dome(double cx, double r, double base) {
    final x = left + cx * s;
    final y = ground - base * s;
    final k = r * s;
    shape.addPath(
      Path()
        ..moveTo(x - k, y + 0.5)
        ..cubicTo(
          x - k * 1.25,
          y - k * 0.8,
          x - k * 0.35,
          y - k * 1.05,
          x,
          y - k * 1.55,
        )
        ..cubicTo(
          x + k * 0.35,
          y - k * 1.05,
          x + k * 1.25,
          y - k * 0.8,
          x + k,
          y + 0.5,
        )
        ..close(),
      Offset.zero,
    );
  }

  void minaret(double cx, double h) {
    block(cx - 4, 8, h);
    block(cx - 6.5, 13, 4);
    shape
      ..addRect(
        Rect.fromLTWH(left + (cx - 6.5) * s, ground - h * s, 13 * s, 3 * s),
      )
      ..addRect(
        Rect.fromLTWH(
          left + (cx - 6) * s,
          ground - h * 0.68 * s,
          12 * s,
          3 * s,
        ),
      );
    dome(cx, 4.6, h);
  }

  block(0, 200, 16);
  block(44, 112, 34);
  block(68, 64, 48);
  dome(100, 27, 48);
  dome(56, 11, 34);
  dome(144, 11, 34);
  dome(24, 9, 16);
  dome(176, 9, 16);
  minaret(38, 82);
  minaret(162, 82);
  minaret(8, 56);
  minaret(192, 56);

  final area = Rect.fromLTRB(left, ground - 100 * s, left + width, ground);
  canvas
    ..drawPath(shape, down(area, [ink(top), ink(bottom)]))
    ..drawPath(shape, line(0xFFD58A, 0.6 * f.u, 0.35));

  // Finials.
  for (final (double x, double y) in const [
    (100.0, 90.0),
    (38.0, 89.0),
    (162.0, 89.0),
  ]) {
    final p = Offset(left + x * s, ground - (y + 6) * s);
    canvas
      ..drawLine(p, p + Offset(0, 6 * s), line(0xF2C063, 1.1 * s))
      ..drawArc(
        Rect.fromCircle(center: p - Offset(0, 1.5 * s), radius: 2.4 * s),
        -0.6,
        4.4,
        false,
        line(0xF2C063, 1.1 * s),
      );
  }
  void window(double x, double y, double w, double h) {
    final r = Rect.fromLTWH(left + x * s, ground - y * s, w * s, h * s);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        r,
        topLeft: Radius.circular(w * s / 2),
        topRight: Radius.circular(w * s / 2),
      ),
      down(r, [ink(0xFFE9A8), ink(0xF09A35)]),
    );
  }

  for (final x in const [50.0, 60.0, 134.0, 144.0]) {
    window(x, 27, 5, 11);
  }
  for (final x in const [75.0, 87.0, 107.0, 119.0]) {
    window(x, 42, 5.5, 12);
  }
  window(93, 26, 14, 26);
  for (final x in const [12.0, 22.0, 32.0, 165.0, 175.0, 185.0]) {
    window(x - 2, 11, 4, 8);
  }
  for (final x in const [38.0, 162.0]) {
    window(x - 1.4, 72, 2.8, 7);
  }
}

/// Darkens the lower edge, so that the scenery sits on something.
void groundShade(Canvas canvas, SceneFrame f, double from, int rgb) {
  final r = Rect.fromLTRB(0, from, f.w, f.h);
  canvas.drawRect(
    r,
    down(r, [ink(rgb, 0), ink(rgb, 0.75), ink(rgb)], const [0, 0.55, 1]),
  );
}

/// A line of hills across the whole width.
Path hills(SceneFrame f, double y, double height, double phase) {
  final path = Path()..moveTo(0, f.h);
  for (var i = 0; i <= 24; i++) {
    final x = f.w * i / 24;
    path.lineTo(
      x,
      y -
          height *
              (0.5 +
                  0.35 * math.sin(i / 24 * math.pi * 2 + phase) +
                  0.15 * math.sin(i / 24 * math.pi * 5 + phase * 2)),
    );
  }
  return path
    ..lineTo(f.w, f.h)
    ..close();
}
