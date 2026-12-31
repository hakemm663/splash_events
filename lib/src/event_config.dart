import 'dart:ui' show Size;

import 'event.dart';
import 'manifest.dart';
import 'store.dart';

/// Which event to show, and where to ask for changes.
class EventConfig {
  /// Creates the settings. All of them are optional.
  const EventConfig({
    this.event,
    this.schedule = const [],
    this.manifestUrl,
    this.customEvents = const [],
    this.logoSize,
    this.opacity = 1,
    this.onLight,
    this.showGreeting = false,
    this.onError,
  });

  /// Shown on every start, until a manifest has been downloaded.
  final SplashEvent? event;

  /// Events with dates, built into the app. They need no server.
  final List<ScheduledEvent> schedule;

  /// The https address of `splash_events.json`.
  ///
  /// The saved copy is used at once and works offline. A new one is fetched
  /// behind it. As soon as there is one, it decides alone: [event] and
  /// [schedule] are only for the time before the first download.
  final String? manifestUrl;

  /// Your own events, so that the manifest can start them by name.
  final List<SplashEvent> customEvents;

  /// The size of a logo that sits in the middle of the splash. When set, the
  /// Christmas event puts a hat on it.
  final Size? logoSize;

  /// How strong the event is, from 0 to 1. Lower it for an event that stays
  /// softly behind your brand. The splash itself never changes.
  final double opacity;

  /// Whether the splash is light, so that snow and stars must be darker to be
  /// seen. Null asks the background colour of the splash.
  final bool? onLight;

  /// Writes the greeting of the event near the top, in the phone's language.
  final bool showGreeting;

  /// Told about problems the splash survived, for example a failed download.
  final SplashErrorCallback? onError;
}
