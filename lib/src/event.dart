import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'scenes/christmas.dart';
import 'scenes/easter.dart';
import 'scenes/eid.dart';
import 'scenes/new_year.dart';
import 'scenes/ramadan.dart';
import 'scenes/scene.dart';

/// Builds the picture of a custom event. [seconds] counts up while the event is
/// on screen and stands still when the user asked for less motion.
typedef SplashEventBuilder =
    Widget Function(BuildContext context, ValueListenable<double> seconds);

/// A seasonal animation that is drawn over the splash.
///
/// The built-in ones are drawn in code, so there are no files to license.
@immutable
class SplashEvent {
  const SplashEvent._(this.id, this.scene, this.greeting) : builder = null;

  /// Your own event, with any widget: a painter, an image, a Lottie file.
  ///
  /// List it in `EventConfig.customEvents` to start it from the manifest.
  const SplashEvent.custom(
    this.id, {
    required SplashEventBuilder this.builder,
    this.greeting = const {},
  }) : scene = null;

  /// Snow, a lit tree, a snowman, gifts and a string of lights.
  static const SplashEvent christmas = SplashEvent._(
    'christmas',
    ChristmasScene(),
    {'en': 'Merry Christmas', 'ar': 'عيد ميلاد مجيد'},
  );

  /// Fireworks and confetti over a city at night.
  static const SplashEvent newYear = SplashEvent._('new_year', NewYearScene(), {
    'en': 'Happy New Year',
    'ar': 'سنة جديدة سعيدة',
  });

  /// Swinging lanterns, a crescent, a mosque skyline and the iftar cannon.
  static const SplashEvent ramadan = SplashEvent._('ramadan', RamadanScene(), {
    'en': 'Ramadan Kareem',
    'ar': 'رمضان كريم',
  });

  /// An ornate crescent, fireworks, lanterns and a mosque at dusk.
  static const SplashEvent eidAlFitr = SplashEvent._(
    'eid_al_fitr',
    EidAlFitrScene(),
    {'en': 'Eid Mubarak', 'ar': 'عيد فطر مبارك'},
  );

  /// Sheep on a hill, a crescent, lanterns and a mosque skyline.
  static const SplashEvent eidAlAdha = SplashEvent._(
    'eid_al_adha',
    EidAlAdhaScene(),
    {'en': 'Eid al-Adha Mubarak', 'ar': 'عيد أضحى مبارك'},
  );

  /// Painted eggs, spring flowers, butterflies and falling petals.
  static const SplashEvent easter = SplashEvent._('easter', EasterScene(), {
    'en': 'Happy Easter',
    'ar': 'عيد قيامة مجيد',
  });

  /// Every event in the package.
  static const List<SplashEvent> builtIn = [
    christmas,
    newYear,
    ramadan,
    eidAlFitr,
    eidAlAdha,
    easter,
  ];

  /// The name used in the manifest and in the terminal.
  final String id;

  /// The greeting by language code. English is used when a language is missing.
  final Map<String, String> greeting;

  /// The widget of a custom event.
  final SplashEventBuilder? builder;

  /// The drawing of a built-in event.
  @internal
  final EventScene? scene;

  @override
  bool operator ==(Object other) =>
      other is SplashEvent &&
      other.id == id &&
      other.builder == builder &&
      other.scene == scene;

  @override
  int get hashCode => Object.hash(id, builder, scene);
}
