// Draws every event to a PNG, for the README and to look at while drawing:
//   flutter test tool/render_scenes_test.dart
// Then tool/banner.sh puts three of them in the banner.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splash_events/splash_events.dart';
import 'package:splash_events/src/scenes/scene.dart';

const _seconds = 5.35;

Future<void> _save(Size size, String path, void Function(Canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final image = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

/// The logo of the package: a drop, for the splash, with a star, for the event.
/// The same shape is in banner.html.
void _logo(Canvas canvas, Rect box) {
  canvas
    ..drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(box.width * .23)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F8BFF), Color(0xFF16C7A5)],
        ).createShader(box),
    )
    ..save()
    ..translate(box.left, box.top)
    ..scale(box.width / 96);
  final drop = Path()
    ..moveTo(48, 15)
    ..cubicTo(56, 29, 72, 41, 72, 57)
    ..cubicTo(72, 71, 61, 81, 48, 81)
    ..cubicTo(35, 81, 24, 71, 24, 57)
    ..cubicTo(24, 41, 40, 29, 48, 15)
    ..close();
  final star = Path()
    ..moveTo(48, 40)
    ..quadraticBezierTo(50, 55, 65, 57)
    ..quadraticBezierTo(50, 59, 48, 74)
    ..quadraticBezierTo(46, 59, 31, 57)
    ..quadraticBezierTo(46, 55, 48, 40)
    ..close();
  canvas
    ..drawPath(
      Path.combine(PathOperation.difference, drop, star),
      Paint()..color = const Color(0xFFFFFFFF),
    )
    ..restore();
}

void _phone(Canvas canvas, Size size, SplashEvent? event) {
  final screen = Offset.zero & size;
  canvas.drawRect(
    screen,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFF12315F), Color(0xFF050A18)],
      ).createShader(screen),
  );
  const logo = 96.0;
  final box = Rect.fromCircle(center: screen.center, radius: logo / 2);
  _logo(canvas, box);
  if (event == null) return;
  ScenePainter(
    scene: event.scene!,
    seconds: ValueNotifier<double>(_seconds),
    cache: ScenePictureCache(),
    topInset: size.width < size.height ? 47 : 0,
    logoSize: const Size(logo, logo),
  ).paint(canvas, size);
}

void main() {
  const size = Size(390, 844);
  testWidgets('draws the events', (tester) async {
    await tester.runAsync(() async {
      const gap = 16.0;
      const count = 6;
      final sheet = Size(size.width * count + gap * (count + 1), 876);
      await _save(sheet, 'doc/events.png', (canvas) {
        for (final (i, event) in SplashEvent.builtIn.indexed) {
          canvas
            ..save()
            ..translate(gap + i * (size.width + gap), gap)
            ..clipRRect(
              RRect.fromRectAndRadius(
                Offset.zero & size,
                const Radius.circular(36),
              ),
            );
          _phone(canvas, size, event);
          canvas.restore();
        }
      });
      for (final (name, event) in const [
        ('plain', null),
        ('christmas', SplashEvent.christmas),
        ('ramadan', SplashEvent.ramadan),
      ]) {
        await _save(size * 2, 'build/render/$name.png', (canvas) {
          canvas.scale(2);
          _phone(canvas, size, event);
        });
      }
      for (final (name, s) in const [
        ('small', Size(320, 568)),
        ('tablet', Size(1024, 1366)),
        ('landscape', Size(844, 390)),
      ]) {
        await _save(
          s,
          'build/render/$name.png',
          (c) => _phone(c, s, SplashEvent.christmas),
        );
      }
    });
  });
}
