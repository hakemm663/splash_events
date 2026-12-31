/// Seasonal animations over any Flutter splash, switched live without a release.
///
/// Wrap the app in [SplashEvents] to play a video or an image first, or put
/// [SplashEventOverlay] over an intro the app already has.
library;

export 'src/event.dart' show SplashEvent, SplashEventBuilder;
export 'src/event_config.dart' show EventConfig;
export 'src/manifest.dart' show ScheduledEvent, SplashManifest, SplashVideo;
export 'src/overlay.dart' show SplashEventOverlay;
export 'src/splash.dart' show Splash;
export 'src/splash_events_widget.dart' show SplashEvents;
