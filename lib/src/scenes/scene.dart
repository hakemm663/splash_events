import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The moment shown when the user asked for less motion.
const double stillMoment = 2.6;

/// The measures one frame is drawn with.
class SceneFrame {
  /// Works out the scale from [size].
  SceneFrame(this.size, this.topInset, {this.logoSize, this.onLight = false})
    : u = math
          .min(size.width / 390, size.height / 780)
          .clamp(0.45, 1.9)
          .toDouble();

  /// The whole screen.
  final Size size;

  /// The status bar or notch, which stays free.
  final double topInset;

  /// The size of the logo in the middle, or null.
  final Size? logoSize;

  /// Whether the splash is so light that white would not be seen on it.
  final bool onLight;

  /// One design unit: 1 on a phone that is 390 wide.
  final double u;

  /// The width.
  double get w => size.width;

  /// The height.
  double get h => size.height;
}

/// The drawing of an event.
///
/// The middle of the screen belongs to the logo and the name of the app, so
/// scenery keeps to the top and the bottom. Only small particles cross it. A
/// scene never colours the background: that is the brand of the app.
abstract class EventScene {
  /// Creates a scene.
  const EventScene();

  /// Draws what never moves. It is recorded once for each screen size.
  void paintStill(Canvas canvas, SceneFrame f);

  /// Draws what moves, [t] seconds after the start.
  void paintMoving(Canvas canvas, SceneFrame f, double t);
}

/// Keeps the recording of the part that never moves.
class ScenePictureCache {
  ui.Picture? _picture;
  Object? _key;

  /// Draws the recording and makes it first when [key] is new.
  void draw(Canvas canvas, Object key, void Function(Canvas) paint) {
    if (_key != key) {
      _picture?.dispose();
      final recorder = ui.PictureRecorder();
      paint(Canvas(recorder));
      _picture = recorder.endRecording();
      _key = key;
    }
    canvas.drawPicture(_picture!);
  }

  /// Frees the recording.
  void dispose() {
    _picture?.dispose();
    _picture = null;
    _key = null;
  }
}

/// Paints a scene for the time in [seconds].
class ScenePainter extends CustomPainter {
  /// Creates it.
  ScenePainter({
    required this.scene,
    required this.seconds,
    required this.cache,
    this.topInset = 0,
    this.logoSize,
    this.onLight = false,
  }) : super(repaint: seconds);

  /// The drawing.
  final EventScene scene;

  /// The clock.
  final ValueListenable<double> seconds;

  /// The recording of the still part.
  final ScenePictureCache cache;

  /// See [SceneFrame.topInset].
  final double topInset;

  /// See [SceneFrame.logoSize].
  final Size? logoSize;

  /// See [SceneFrame.onLight].
  final bool onLight;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final f = SceneFrame(size, topInset, logoSize: logoSize, onLight: onLight);
    cache.draw(canvas, (scene, size, topInset), (c) => scene.paintStill(c, f));
    scene.paintMoving(canvas, f, seconds.value);
  }

  @override
  bool shouldRepaint(ScenePainter old) =>
      old.scene != scene ||
      old.topInset != topInset ||
      old.logoSize != logoSize ||
      old.onLight != onLight;
}
