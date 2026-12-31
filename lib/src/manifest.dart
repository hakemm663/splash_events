// Pure Dart: the command line tool reads this file too, so no Flutter imports.

/// The ids of the events that ship with the package.
const List<String> builtInEventIds = [
  'christmas',
  'new_year',
  'ramadan',
  'eid_al_fitr',
  'eid_al_adha',
  'easter',
];

/// What the app downloads: which event runs when, and optionally which video.
class SplashManifest {
  /// Creates a manifest.
  const SplashManifest({
    this.enabled = true,
    this.events = const [],
    this.video,
  });

  /// Reads a manifest, or throws a [FormatException] that names the bad field.
  factory SplashManifest.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('The manifest must be a JSON object');
    }
    final version = json['version'];
    if (version != currentVersion) {
      throw FormatException('Unsupported manifest version: $version');
    }
    final enabled = json['enabled'] ?? true;
    if (enabled is! bool) {
      throw const FormatException('"enabled" must be true or false');
    }
    final events = json['events'] ?? const <Object?>[];
    if (events is! List<Object?>) {
      throw const FormatException('"events" must be a list');
    }
    final video = json['video'];
    return SplashManifest(
      enabled: enabled,
      events: [for (final e in events) ScheduledEvent.fromJson(e)],
      video: video == null ? null : SplashVideo.fromJson(video),
    );
  }

  /// The manifest format this version of the package reads and writes.
  static const int currentVersion = 1;

  /// False turns every event off, whatever its dates say.
  final bool enabled;

  /// The events, with their dates.
  final List<ScheduledEvent> events;

  /// Replaces the video of a `Splash.network`. Null keeps the one in the app.
  final SplashVideo? video;

  /// The event to show at [now], or null when there is none.
  ///
  /// When two overlap, the one that started last wins. So a New Year event can
  /// sit inside a longer Christmas one.
  ScheduledEvent? activeAt(DateTime now) {
    if (!enabled) return null;
    ScheduledEvent? best;
    for (final event in events) {
      if (!event.isActiveAt(now)) continue;
      final from = event.from;
      final bestFrom = best?.from;
      if (best == null ||
          bestFrom == null ||
          (from != null && !from.isBefore(bestFrom))) {
        best = event;
      }
    }
    return best;
  }

  /// The JSON form.
  Map<String, Object?> toJson() => {
    'version': currentVersion,
    'enabled': enabled,
    'events': [for (final e in events) e.toJson()],
    if (video != null) 'video': video!.toJson(),
  };
}

/// One event and the days it runs.
class ScheduledEvent {
  /// Creates an entry. Without dates the event runs until it is removed.
  const ScheduledEvent(
    this.id, {
    this.from,
    this.until,
    this.greeting = const {},
  });

  /// Reads one entry of the `events` list.
  factory ScheduledEvent.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('Each event must be a JSON object');
    }
    final id = json['event'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Each event needs an "event" name');
    }
    final greeting = json['greeting'] ?? const <String, Object?>{};
    if (greeting is! Map<String, Object?> ||
        greeting.values.any((v) => v is! String)) {
      throw const FormatException(
        '"greeting" must map a language code to a text',
      );
    }
    final from = _date(json['from'], 'from');
    final until = _date(json['until'], 'until', endOfDay: true);
    if (from != null && until != null && until.isBefore(from)) {
      throw FormatException('"$id" ends before it starts');
    }
    return ScheduledEvent(
      id,
      from: from,
      until: until,
      greeting: greeting.cast<String, String>(),
    );
  }

  /// The event name, for example `christmas`.
  final String id;

  /// The first moment, or null for no start.
  final DateTime? from;

  /// The last moment, or null for no end.
  final DateTime? until;

  /// Replaces the event's own greeting, by language code.
  final Map<String, String> greeting;

  /// Whether the event runs at [now].
  bool isActiveAt(DateTime now) =>
      (from == null || !now.isBefore(from!)) &&
      (until == null || !now.isAfter(until!));

  /// The JSON form.
  Map<String, Object?> toJson() => {
    'event': id,
    if (from != null) 'from': _text(from!, endOfDay: false),
    if (until != null) 'until': _text(until!, endOfDay: true),
    if (greeting.isNotEmpty) 'greeting': greeting,
  };

  static final RegExp _dayOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  // A plain day is the user's own day, and the last day counts to its end.
  static DateTime? _date(Object? value, String field, {bool endOfDay = false}) {
    if (value == null) return null;
    final date = value is String ? DateTime.tryParse(value) : null;
    if (date == null) throw FormatException('"$field" is not a date: $value');
    if (_dayOnly.hasMatch(value as String)) {
      // DateTime rolls 2026-02-31 over to March; that is a typing mistake.
      if (dayText(date) != value) {
        throw FormatException('"$field" is not a date: $value');
      }
      if (endOfDay) return lastMomentOf(date);
    }
    return date;
  }

  static String _text(DateTime d, {required bool endOfDay}) {
    final edge = endOfDay ? lastMomentOf(d) : DateTime(d.year, d.month, d.day);
    return !d.isUtc && d == edge ? dayText(d) : d.toIso8601String();
  }
}

/// `2026-12-25`.
String dayText(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The end of the day of [d], in local time.
DateTime lastMomentOf(DateTime d) =>
    DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

/// A remote video and, optionally, the hash its file must have.
class SplashVideo {
  /// Creates a video entry.
  const SplashVideo(this.url, {this.sha256});

  /// Reads the `video` object.
  factory SplashVideo.fromJson(Object? json) {
    final url = json is Map<String, Object?> ? json['url'] : null;
    final uri = url is String ? Uri.tryParse(url) : null;
    if (uri == null || !uri.isScheme('https') || uri.host.isEmpty) {
      throw FormatException('"video.url" must be an https address: $url');
    }
    final hash = (json as Map<String, Object?>)['sha256'];
    if (hash != null &&
        (hash is! String || !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hash))) {
      throw const FormatException('"video.sha256" must be 64 hex characters');
    }
    return SplashVideo(uri, sha256: (hash as String?)?.toLowerCase());
  }

  /// Where the video is.
  final Uri url;

  /// The SHA-256 of the file in lower-case hex, or null to skip that check.
  final String? sha256;

  /// The JSON form.
  Map<String, Object?> toJson() => {
    'url': '$url',
    if (sha256 != null) 'sha256': sha256,
  };
}
