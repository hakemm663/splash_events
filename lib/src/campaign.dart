import 'package:flutter/foundation.dart';

import 'event.dart';
import 'event_config.dart';
import 'manifest.dart';
import 'store.dart';

/// Decides which event is on, from the app and from the manifest.
class SplashCampaign extends ChangeNotifier {
  /// Creates it. Nothing is read before [loadSaved].
  SplashCampaign(this.config, this.store);

  /// The clock; tests replace it.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// The settings of the app.
  final EventConfig config;

  /// Where the manifest is kept.
  final SplashStore store;

  SplashManifest? _manifest;
  bool _loaded = false;
  bool _disposed = false;

  /// The manifest in use, or null when none was ever downloaded.
  SplashManifest? get manifest => _manifest;

  Uri? get _url => config.manifestUrl == null
      ? null
      : Uri.tryParse(config.manifestUrl!) ?? Uri();

  /// The event for now with its greeting, or null.
  ({SplashEvent event, Map<String, String> greeting})? get active {
    if (!_loaded) return null;
    final manifest = _manifest;
    final entry = manifest != null
        ? manifest.activeAt(clock())
        : SplashManifest(events: config.schedule).activeAt(clock());
    if (entry != null) {
      final all = [...config.customEvents, ...SplashEvent.builtIn];
      for (final event in all) {
        if (event.id == entry.id) {
          return (
            event: event,
            greeting: {...event.greeting, ...entry.greeting},
          );
        }
      }
      // A name from a newer version of the package: show the plain splash.
      return null;
    }
    final event = manifest == null ? config.event : null;
    return event == null ? null : (event: event, greeting: event.greeting);
  }

  /// Reads the saved manifest. After this, [active] has its answer.
  Future<void> loadSaved() async {
    if (_url case final url?) {
      try {
        _manifest = await store
            .savedManifest(url)
            .timeout(const Duration(seconds: 1));
      } catch (e, s) {
        reportSplashError(config.onError, e, s);
      }
    }
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  /// Asks for the newest manifest. A failure keeps the saved one.
  Future<void> refresh() async {
    final url = _url;
    if (url == null) return;
    try {
      _manifest = await store.fetchManifest(url);
      if (!_disposed) notifyListeners();
    } catch (e, s) {
      reportSplashError(config.onError, e, s);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
