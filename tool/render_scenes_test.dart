// Draws every event to a PNG, for the README and to look at while drawing:
//   flutter test tool/render_scenes_test.dart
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

void _phone(Canvas canvas, Size size, SplashEvent event) {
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
  canvas.drawRRect(
    RRect.fromRectAndRadius(box, const Radius.circular(22)),
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF2F8BFF), Color(0xFF16C7A5)],
      ).createShader(box),
  );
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
