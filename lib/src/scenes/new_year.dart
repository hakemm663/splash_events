import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'kit.dart';
import 'scene.dart';

/// Fireworks and confetti over a city at night.
class NewYearScene extends EventScene {
  /// Creates the scene.
  const NewYearScene();

  @override
  void paintStill(Canvas canvas, SceneFrame f) {
    final u = f.u;
    final g = f.h - 22 * u;
    final sky = Rect.fromLTRB(0, f.h - 220 * u, f.w, f.h);
    canvas.drawRect(
      sky,
      down(sky, [ink(0x3B4CC0, 0), ink(0x4A55C8, 0.3), ink(0x9A5AC0, 0.45)]),
    );
    _city(canvas, f, g, 0.72, 0x34479A, 0x1B2660, 50, 0.35);
    _city(canvas, f, g, 1, 0x1F2C68, 0x0B1130, 80, 0.85);
    final floor = Rect.fromLTRB(0, g - 1, f.w, f.h);
    canvas.drawRect(floor, down(floor, [ink(0x131A45), ink(0x070A1E)]));
    final edge = math.max(40 * u, f.w * 0.1);
    gift(
      canvas,
      Offset(edge, f.h - 12 * u),
      50 * u,
      0x3E8BFF,
      0x1B3F9B,
      0xF7C65B,
    );
    gift(
      canvas,
      Offset(edge + 44 * u, f.h - 8 * u),
      32 * u,
      0xF2F5FF,
      0xA9B6DA,
      0xE5484D,
    );
    gift(
      canvas,
      Offset(f.w - edge, f.h - 12 * u),
      46 * u,
      0x8A5BE0,
      0x4B2A93,
      0xF7C65B,
    );
  }

  void _city(
    Canvas canvas,
    SceneFrame f,
    double ground,
    double scale,
    int top,
    int bottom,
    int salt,
    double lit,
  ) {
    final u = f.u;
    var x = -6 * u;
    for (var i = 0; x < f.w; i++) {
      final w = (24 + rnd(i, salt) * 22) * u;
      // Lower in the middle, where the skip hint of the app is.
      final side = (((x + w / 2) / f.w - 0.5).abs() * 2).clamp(0.0, 1.0);
      final h =
          (36 + rnd(i, salt + 1) * 52 + side * 34) * u * (1.75 - scale * 0.75);
      final r = Rect.fromLTRB(x, ground - h, x + w - 2 * u, ground);
      canvas.drawRect(r, down(r, [ink(top), ink(bottom)]));
      if (i % 3 == 1) {
        canvas
          ..drawLine(
            r.topCenter,
            r.topCenter - Offset(0, 16 * u),
            line(top, 1.6 * u),
          )
          ..drawCircle(
            r.topCenter - Offset(0, 16 * u),
            1.6 * u,
            fill(0xFF6F7D),
          );
      }
      final across = math.max(2, (w / (8 * u)).floor());
      final rows = (h / (10 * u)).floor() - 1;
      for (var a = 0; a < across; a++) {
        for (var b = 0; b < rows; b++) {
          if (rnd(a + b * 7 + i * 31, salt + 2) > 0.45) continue;
          canvas.drawRect(
            Rect.fromLTWH(
              r.left + (a + 0.3) * r.width / across,
              r.top + (7 + b * 10) * u,
              3.4 * u,
              4.6 * u,
            ),
            fill(b % 3 == 0 ? 0x9FD0FF : 0xFFD88A, lit),
          );
        }
      }
      x += w;
    }
  }

  @override
  void paintMoving(Canvas canvas, SceneFrame f, double t) {
    twinkles(canvas, f, t, 22, 0xFFFFFF);
    fireworks(canvas, f, t);
    confetti(canvas, f, t, 54);
  }
}
