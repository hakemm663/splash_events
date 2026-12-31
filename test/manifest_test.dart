import 'package:flutter_test/flutter_test.dart';
import 'package:splash_events/splash_events.dart';
import 'package:splash_events/src/manifest.dart';

SplashManifest read(List<Map<String, Object?>> events, {bool enabled = true}) =>
    SplashManifest.fromJson({
      'version': 1,
      'enabled': enabled,
      'events': events,
    });

void main() {
  test('every built-in event has one name for the app and the terminal', () {
    expect(SplashEvent.builtIn.map((e) => e.id), builtInEventIds);
    for (final event in SplashEvent.builtIn) {
      expect(event.greeting.keys, containsAll(<String>['en', 'ar']));
    }
  });

  test('the first and the last day count in full', () {
    final m = read([
      {'event': 'christmas', 'from': '2026-12-20', 'until': '2027-01-07'},
    ]);
    String? at(DateTime d) => m.activeAt(d)?.id;
    expect(at(DateTime(2026, 12, 19, 23, 59, 59)), isNull);
    expect(at(DateTime(2026, 12, 20)), 'christmas');
    expect(at(DateTime(2027, 1, 7, 23, 59, 59)), 'christmas');
    expect(at(DateTime(2027, 1, 8)), isNull);
  });

  test('of two events the one that started last wins', () {
    final events = [
      {'event': 'new_year', 'from': '2026-12-31', 'until': '2027-01-01'},
      {'event': 'christmas', 'from': '2026-12-20', 'until': '2027-01-07'},
      {'event': 'easter'},
    ];
    for (final list in [events, events.reversed.toList()]) {
      final m = read(list);
      expect(m.activeAt(DateTime(2026, 12, 31, 12))!.id, 'new_year');
      expect(m.activeAt(DateTime(2027, 1, 2))!.id, 'christmas');
      expect(m.activeAt(DateTime(2027, 3))!.id, 'easter');
    }
  });

  test('enabled: false turns everything off', () {
    final m = read([
      {'event': 'christmas'},
    ], enabled: false);
    expect(m.activeAt(DateTime(2026)), isNull);
  });

  test('writes what it reads', () {
    final json = {
      'version': 1,
      'enabled': true,
      'events': [
        {
          'event': 'ramadan',
          'from': '2027-02-08',
          'until': '2027-03-09',
          'greeting': {'en': 'Hello'},
        },
        {'event': 'easter', 'from': '2027-03-28T06:00:00.000Z'},
      ],
      'video': {'url': 'https://example.com/a.mp4', 'sha256': 'a' * 64},
    };
    expect(SplashManifest.fromJson(json).toJson(), json);
  });

  group('refuses', () {
    final bad = <String, Object?>{
      'a list': <Object?>[],
      'another version': {'version': 2},
      'no version': <String, Object?>{},
      'events that are no list': {'version': 1, 'events': 'christmas'},
      'an event without a name': {
        'version': 1,
        'events': [<String, Object?>{}],
      },
      'a day that does not exist': {
        'version': 1,
        'events': [
          {'event': 'a', 'from': '2026-02-31'},
        ],
      },
      'an end before the start': {
        'version': 1,
        'events': [
          {'event': 'a', 'from': '2026-02-02', 'until': '2026-02-01'},
        ],
      },
      'a greeting that is no text': {
        'version': 1,
        'events': [
          {
            'event': 'a',
            'greeting': {'en': 1},
          },
        ],
      },
      'a video without https': {
        'version': 1,
        'video': {'url': 'http://example.com/a.mp4'},
      },
      'a hash of the wrong length': {
        'version': 1,
        'video': {'url': 'https://example.com/a.mp4', 'sha256': 'abc'},
      },
    };
    bad.forEach((name, json) {
      test(name, () {
        expect(() => SplashManifest.fromJson(json), throwsFormatException);
      });
    });
  });
}
