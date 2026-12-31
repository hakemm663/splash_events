import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:splash_events/splash_events.dart';
import 'package:splash_events/src/store.dart';

final mp4 = [0, 0, 0, 24, ...'ftypisom'.codeUnits, ...List.filled(500, 7)];
final manifestUrl = Uri.parse('https://example.com/splash_events.json');
final video = SplashVideo(Uri.parse('https://example.com/a.mp4'));

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('splash_store'));
  tearDown(() => folder.deleteSync(recursive: true));

  SplashStore store(Future<http.Response> Function(http.Request) answer) =>
      SplashStore(client: () => MockClient(answer), folder: folder);
  List<String> files() => [
    for (final f in folder.listSync(recursive: true).whereType<File>())
      f.uri.pathSegments.last,
  ];

  test('a bad answer never replaces the saved manifest', () async {
    const good = '{"version":1,"events":[{"event":"christmas"}]}';
    var body = good;
    var code = 200;
    final s = store((_) async => http.Response(body, code));
    await s.fetchManifest(manifestUrl);
    for (final (text, status) in [
      ('<html>', 200),
      ('{"version":9}', 200),
      ('', 500),
    ]) {
      body = text;
      code = status;
      await expectLater(s.fetchManifest(manifestUrl), throwsA(anything));
    }
    final saved = await s.savedManifest(manifestUrl);
    expect(saved!.events.single.id, 'christmas');
    expect(files().where((f) => f.endsWith('.part')), isEmpty);
  });

  test('a manifest that never ends is cut off', () async {
    final s = store((_) async => http.Response(' ' * 300000, 200));
    await expectLater(
      s.fetchManifest(manifestUrl),
      throwsA(isA<HttpException>()),
    );
  });

  test('a redirect to plain http is not followed', () async {
    final asked = <Uri>[];
    final s = store((r) async {
      asked.add(r.url);
      return http.Response(
        '',
        302,
        headers: {'location': 'http://evil.example/x.json'},
      );
    });
    await expectLater(
      s.fetchManifest(manifestUrl),
      throwsA(isA<HttpException>()),
    );
    expect(asked, [manifestUrl]);
  });

  test('a redirect to https is followed, an endless one is not', () async {
    var loop = false;
    final s = store(
      (r) async => loop || r.url == manifestUrl
          ? http.Response('', 301, headers: {'location': '/moved.json'})
          : http.Response('{"version":1}', 200),
    );
    await s.fetchManifest(manifestUrl);
    loop = true;
    await expectLater(
      s.fetchManifest(manifestUrl),
      throwsA(isA<HttpException>()),
    );
  });

  test('a new video replaces the old one only when it is complete', () async {
    var body = mp4;
    final s = store((_) async => http.Response.bytes(body, 200));
    await s.saveVideo(video, maxBytes: 1000);
    expect((await s.savedVideo(video))!.exact, isTrue);

    final next = SplashVideo(Uri.parse('https://example.com/b.mp4'));
    final wrongHash = SplashVideo(next.url, sha256: 'a' * 64);
    body = '<html>not a video</html>'.codeUnits;
    await expectLater(s.saveVideo(next, maxBytes: 1000), throwsA(anything));
    body = mp4;
    await expectLater(
      s.saveVideo(wrongHash, maxBytes: 1000),
      throwsA(anything),
    );
    await expectLater(s.saveVideo(next, maxBytes: 100), throwsA(anything));
    expect(files(), hasLength(1));
    expect((await s.savedVideo(next))!.exact, isFalse);

    await s.saveVideo(
      SplashVideo(next.url, sha256: '${sha256.convert(mp4)}'),
      maxBytes: 1000,
    );
    expect(files(), hasLength(1));
    expect((await s.savedVideo(video))!.exact, isFalse);
  });

  test('an address cannot choose where the file goes', () async {
    final s = store((_) async => http.Response.bytes(mp4, 200));
    await s.saveVideo(
      SplashVideo(Uri.parse('https://example.com/..%2F..%2Fetc/passwd')),
      maxBytes: 1000,
    );
    expect(files().single, matches(RegExp(r'^[0-9a-f]{32}\.mp4$')));
  });
}
