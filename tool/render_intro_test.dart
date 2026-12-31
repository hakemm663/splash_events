// Draws the frames of the example's intro video. The video is original work of
// this repository. To make it again, on a Mac:
//   flutter test tool/render_intro_test.dart
//   swift tool/encode_video.swift build/intro example/assets/intro.mp4
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splash_events/src/scenes/kit.dart';

const _size = Size(540, 1170);
const _frames = 120; // 4 seconds

void _paint(Canvas canvas, double t) {
  final screen = Offset.zero & _size;
  canvas.drawRect(
    screen,
    down(screen, [ink(0x0B1E3F), ink(0x071026), ink(0x03060F)]),
  );
  final c = screen.center;
  final grow = easeOut(t / 1.4);
  glow(canvas, c, 330 * grow, 0x2F7BFF, 0.45);
  // Rings that open.
  for (var i = 0; i < 4; i++) {
    final p = easeOut((t - i * 0.18) / 1.6);
    canvas.drawCircle(
      c,
      (110 + i * 62) * p,
      line(0x6FC8FF, 1.6, 0.4 - i * 0.08),
    );
  }
  canvas
    ..save()
    ..translate(c.dx, c.dy)
    ..rotate(t * 1.4);
  for (var i = 0; i < 60; i++) {
    final a = i * math.pi / 30;
    final way = Offset(math.cos(a), math.sin(a));
    final r = 200.0 * grow;
    canvas.drawLine(
      way * r,
      way * (r + (i % 5 == 0 ? 18 : 9)),
      line(i < 60 * (t / 3.4) ? 0x4FE0C0 : 0x3D5F8F, 2.4, 0.85),
    );
  }
  canvas.restore();
  // The mark: a rising sun of three bars in a rounded square.
  final s = 136 * (0.6 + 0.4 * easeOut(t / 0.9));
  final box = Rect.fromCenter(center: c, width: s, height: s);
  canvas.drawRRect(
    RRect.fromRectAndRadius(box, Radius.circular(s * 0.23)),
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [ink(0x3C8CFF), ink(0x18C9A6)],
      ).createShader(box),
  );
  for (var i = 0; i < 3; i++) {
    final p = easeOut((t - 0.5 - i * 0.16) / 0.7);
    final x = c.dx + (i - 1) * s * 0.2;
    final base = c.dy + s * 0.26;
    canvas.drawLine(
      Offset(x, base),
      Offset(x, base - s * (0.2 + i * 0.15) * p),
      line(0xFFFFFF, s * 0.11, p),
    );
  }
}

void main() {
  testWidgets('draws the frames', (tester) async {
    await tester.runAsync(() async {
      final folder = Directory('build/intro')..createSync(recursive: true);
      for (var i = 0; i < _frames; i++) {
        final recorder = ui.PictureRecorder();
        _paint(Canvas(recorder), i / 30);
        final image = await recorder.endRecording().toImage(540, 1170);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final name = '$i'.padLeft(4, '0');
        File(
          '${folder.path}/$name.png',
        ).writeAsBytesSync(png!.buffer.asUint8List());
        if (i == _frames - 1) {
          File(
            'example/assets/poster.png',
          ).writeAsBytesSync(png.buffer.asUint8List());
        }
      }
    });
  });
}
