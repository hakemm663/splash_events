import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:splash_events/src/cli.dart';

void main() {
  late Directory root;
  late StringBuffer out;
  late List<http.Request> sent;
  late Future<http.Response> Function(http.Request) answer;

  setUp(() {
    root = Directory.systemTemp.createTempSync('splash_cli');
    out = StringBuffer();
    sent = [];
    answer = (_) async => http.Response('', 200);
    File('${root.path}/pubspec.yaml').writeAsStringSync('''
name: demo
dependencies:
  flutter:
    sdk: flutter
flutter_native_splash:
  color: "#04070c"
  image: assets/splash.png
  android_12:
    color: "#ffffff"
flutter:
  assets:
    - assets/
''');
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<int> run(String line, {Map<String, String> env = const {}}) =>
      SplashEventsCli(
        root: root,
        out: out,
        clock: () => DateTime(2026, 12, 31, 20),
        environment: env,
        client: () => MockClient((r) {
          sent.add(r);
          return answer(r);
        }),
      ).run(line.split(' '));
  File file(String path) => File('${root.path}/$path');
  List<Object?> events() =>
      (jsonDecode(file('splash_events.json').readAsStringSync())
              as Map<String, Object?>)['events']!
          as List<Object?>;

  test('event starts today, end gives the plain splash back', () async {
    expect(await run('event christmas'), 0);
    expect(events(), [
      {'event': 'christmas', 'from': '2026-12-31'},
    ]);
    expect(out.toString(), contains('Running now: christmas'));
    expect(await run('end'), 0);
    expect(events(), isEmpty);
    expect(out.toString(), contains('Running now: nothing'));
  });

  test('plans events and keeps the ones that are not over', () async {
    await run('event christmas --until 2027-01-07');
    await run('event ramadan --from 2027-02-08 --until 2027-03-09');
    expect(out.toString(), contains('(planned)'));
    await run('end');
    expect(events(), [
      {'event': 'ramadan', 'from': '2027-02-08', 'until': '2027-03-09'},
    ]);
  });

  test('understands other ways to write a name', () async {
    for (final (typed, id) in [
      ('eidAlAdha', 'eid_al_adha'),
      ('New-Year', 'new_year'),
      ('eid', 'eid_al_fitr'),
    ]) {
      expect(await run('event $typed'), 0);
      expect((events().last! as Map<String, Object?>)['event'], id);
    }
  });

  test('a wrong date changes nothing', () async {
    await run('event christmas');
    expect(await run('event easter --until 2020-01-01'), 2);
    expect(await run('event easter --from soon'), 2);
    expect(events(), hasLength(1));
  });

  test('init takes the picture and colour of flutter_native_splash', () async {
    expect(await run('init'), 0);
    final setup = file('lib/splash_events_setup.dart').readAsStringSync();
    expect(setup, contains("AssetImage('assets/splash.png')"));
    expect(setup, contains('Color(0xFF04070C)'));
    expect(file('splash_events.json').existsSync(), isTrue);
  });

  test('init never overwrites and never edits what it did not write', () async {
    final pubspec = file('pubspec.yaml').readAsStringSync();
    file('lib/splash_events_setup.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('mine');
    file('android/app/src/main/AndroidManifest.xml')
      ..createSync(recursive: true)
      ..writeAsStringSync('<manifest/>');
    expect(await run('init --video https://example.com/a.mp4'), 0);
    expect(file('lib/splash_events_setup.dart').readAsStringSync(), 'mine');
    expect(file('pubspec.yaml').readAsStringSync(), pubspec);
    expect(out.toString(), contains('android.permission.INTERNET'));
  });

  test('init writes safe Dart for any address', () async {
    final url = r"https://example.com/a'$b.json";
    expect(await run('init --existing --manifest-url $url'), 0);
    expect(
      file('lib/splash_events_setup.dart').readAsStringSync(),
      contains(r"'https://example.com/a\'\$b.json'"),
    );
  });

  test('init refuses what cannot work', () async {
    expect(await run('init --video http://example.com/a.mp4'), 2);
    expect(await run('init --video assets/missing.mp4'), 1);
    expect(await run('init --existing --image assets/splash.png'), 1);
    file('pubspec.yaml').writeAsStringSync('name: server');
    expect(await run('init --existing'), 1);
  });

  group('publish', () {
    const target = '--publish-to https://api.example.com/splash';
    const read = '--manifest-url https://cdn.example.com/splash_events.json';

    test('sends the file with the token and checks the result', () async {
      await run('init --existing $target $read');
      answer = (r) async => r.method == 'PUT'
          ? http.Response('', 204)
          : http.Response(file('splash_events.json').readAsStringSync(), 200);
      final code = await run(
        'event christmas --live',
        env: {'SPLASH_EVENTS_TOKEN': 'secret'},
      );
      expect(code, 0);
      expect(sent.first.headers['authorization'], 'Bearer secret');
      expect(sent.first.body, contains('christmas'));
      expect(out.toString(), contains('Live: https://cdn.example.com'));
      expect(out.toString(), isNot(contains('secret')));
    });

    test('says so when the server refuses', () async {
      await run('init --existing $target');
      answer = (_) async => http.Response('', 401);
      expect(await run('event christmas --live'), 1);
      expect(out.toString(), contains('HTTP 401'));
    });

    test('says so when there is no place to send it to', () async {
      expect(await run('event christmas --live'), 1);
      expect(out.toString(), contains('Nowhere to publish'));
    });

    test('with git commits only its own file', () async {
      final remote = Directory('${root.path}/remote.git')..createSync();
      void git(List<String> args, [Directory? at]) {
        final r = Process.runSync(
          'git',
          args,
          workingDirectory: (at ?? root).path,
        );
        expect(r.exitCode, 0, reason: '${r.stderr}');
      }

      git(['init', '-q', '--bare'], remote);
      git(['init', '-q', '-b', 'main']);
      git(['config', 'user.email', 'dev@example.com']);
      git(['config', 'user.name', 'Dev']);
      git(['config', 'push.autoSetupRemote', 'true']);
      git(['remote', 'add', 'origin', remote.path]);
      file('work.txt').writeAsStringSync('not finished');
      git(['add', 'work.txt']);
      await run('init --existing --publish-to git');
      expect(await run('event christmas --live'), 0, reason: '$out');
      final names = Process.runSync('git', [
        'ls-tree',
        '--name-only',
        'main',
      ], workingDirectory: remote.path);
      expect('${names.stdout}'.trim(), 'splash_events.json');
    });
  });

  test('video stores the hash of a real video and refuses a page', () async {
    answer = (_) async => http.Response.bytes([
      0, 0, 0, 24, ...'ftypisom'.codeUnits, //
    ], 200);
    expect(await run('video https://example.com/a.mp4'), 0);
    expect(
      file('splash_events.json').readAsStringSync(),
      contains(RegExp('"sha256": "[0-9a-f]{64}"')),
    );
    answer = (_) async => http.Response('<html>no video here</html>', 200);
    expect(await run('video https://example.com/b.mp4'), 1);
    expect(await run('video none'), 0);
    expect(
      file('splash_events.json').readAsStringSync(),
      isNot(contains('video')),
    );
  });

  test('help, a wrong command and a wrong option', () async {
    expect(await run('--help'), 0);
    expect(await run('dance'), 1);
    expect(await run('event christmas --nope'), 2);
  });
}
