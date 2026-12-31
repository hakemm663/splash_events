// Pure Dart: `dart run` has no Flutter engine.
import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:http/http.dart' as http;

import 'manifest.dart';
import 'net.dart';

const _usage = '''
Run seasonal events over your Flutter splash.

Usage: dart run splash_events <command> [options]

  init                 Look at the project, write splash_events.json and a
                       ready wrapper in lib/splash_events_setup.dart.
  event <name>         Start an event today, or plan it with dates.
  end [name]           End the running event, or remove one by name.
  status               Show what is running and what is planned.
  list                 Show the events in the package.
  video <https-url>    Use another video. "video none" goes back.
  publish              Send splash_events.json to where the app reads it.

Options:
''';

const _file = 'splash_events.json';
const _settingsFile = 'splash_events.config.json';
const _setupFile = 'lib/splash_events_setup.dart';
const _names = {
  'christmas': 'snow, tree, snowman, gifts, lights',
  'new_year': 'fireworks, confetti, city at night',
  'ramadan': 'lanterns, crescent, mosque, iftar cannon',
  'eid_al_fitr': 'ornate crescent, fireworks, lanterns',
  'eid_al_adha': 'sheep, crescent, mosque, lanterns',
  'easter': 'painted eggs, flowers, butterflies',
};

/// A mistake of the person at the keyboard: shown without a stack trace.
class CliError implements Exception {
  /// Creates it.
  const CliError(this.message);

  /// What went wrong and what to do.
  final String message;
}

/// The `splash_events` command.
class SplashEventsCli {
  /// Creates it. Tests give their own folder, output, clock and client.
  SplashEventsCli({
    Directory? root,
    StringSink? out,
    DateTime Function()? clock,
    http.Client Function()? client,
    Map<String, String>? environment,
  }) : _root = root ?? Directory.current,
       _out = out ?? stdout,
       _clock = clock ?? DateTime.now,
       _client = client ?? http.Client.new,
       _env = environment ?? Platform.environment;

  final Directory _root;
  final StringSink _out;
  final DateTime Function() _clock;
  final http.Client Function() _client;
  final Map<String, String> _env;

  static final ArgParser _parser = ArgParser()
    ..addOption('from', help: 'First day, YYYY-MM-DD. Today when left out.')
    ..addOption('until', help: 'Last day, YYYY-MM-DD.')
    ..addOption('greeting-en', help: 'Own greeting in English.')
    ..addOption('greeting-ar', help: 'Own greeting in Arabic.')
    ..addFlag('live', negatable: false, help: 'Publish right after the change.')
    ..addOption('video', help: 'init: an https address or an asset path.')
    ..addOption('image', help: 'init: an image asset.')
    ..addFlag('existing', negatable: false, help: 'init: keep your own intro.')
    ..addOption('manifest-url', help: 'init: where the app reads the file.')
    ..addOption(
      'publish-to',
      help: 'init: "git", or an https address that takes a PUT.',
    )
    ..addFlag('help', abbr: 'h', negatable: false);

  File _at(String path) => File('${_root.path}/$path');

  /// Runs one command and returns the exit code: 0 done, 1 failed, 2 misused.
  Future<int> run(List<String> args) async {
    try {
      final options = _parser.parse(args);
      final rest = options.rest;
      if (options.flag('help') || rest.isEmpty) {
        _out.writeln('$_usage${_parser.usage}');
        return rest.isEmpty && !options.flag('help') ? 2 : 0;
      }
      final name = rest.length > 1 ? rest[1] : null;
      switch (rest.first) {
        case 'init':
          await _init(options);
        case 'event':
          await _event(name, options);
        case 'end':
          await _end(name, options);
        case 'status':
          _status(_read());
        case 'list':
          _names.forEach((id, art) => _out.writeln('${id.padRight(13)}$art'));
        case 'video':
          await _video(name, options);
        case 'publish':
          await _publish();
        default:
          throw CliError('Unknown command "${rest.first}". Try --help.');
      }
      return 0;
    } on CliError catch (e) {
      _out.writeln('Error: ${e.message}');
      return 1;
    } on FormatException catch (e) {
      _out.writeln('Error: ${e.message}');
      return 2;
    } on IOException catch (e) {
      _out.writeln('Error: $e');
      return 1;
    } on http.ClientException catch (e) {
      _out.writeln('Error: ${e.message}');
      return 1;
    }
  }

  SplashManifest _read() {
    final file = _at(_file);
    if (!file.existsSync()) return const SplashManifest();
    return SplashManifest.fromJson(jsonDecode(file.readAsStringSync()));
  }

  void _write(SplashManifest manifest) {
    // Read it back first: what the app could not read is never written.
    final text = const JsonEncoder.withIndent('  ').convert(manifest.toJson());
    SplashManifest.fromJson(jsonDecode(text));
    _at(_file).writeAsStringSync('$text\n');
  }

  static String _id(String name) {
    final id = name
        .replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}')
        .replaceAll(RegExp(r'[\s-]+'), '_')
        .replaceAll(RegExp('_+'), '_')
        .replaceFirst(RegExp('^_'), '');
    return switch (id) {
      'eid' || 'eid_fitr' || 'eid_al_aftar' => 'eid_al_fitr',
      'eid_adha' => 'eid_al_adha',
      'newyear' => 'new_year',
      _ => id,
    };
  }

  Future<void> _event(String? name, ArgResults options) async {
    if (name == null) throw const CliError('Which event? Try: event christmas');
    final id = _id(name);
    if (!builtInEventIds.contains(id)) {
      _out.writeln(
        'Note: "$id" is not in the package. The app shows it only if it lists '
        'a custom event with that name.',
      );
    }
    final entry = ScheduledEvent.fromJson({
      'event': id,
      'from': options.option('from') ?? dayText(_clock()),
      'until': options.option('until'),
      'greeting': {
        'en': ?options.option('greeting-en'),
        'ar': ?options.option('greeting-ar'),
      },
    });
    final old = _read();
    _write(
      SplashManifest(
        events: [
          for (final e in old.events)
            if (e.id != id) e,
          entry,
        ],
        video: old.video,
      ),
    );
    _status(_read());
    await _after(options);
  }

  Future<void> _end(String? name, ArgResults options) async {
    final old = _read();
    final now = _clock();
    final gone = name == null
        ? old.events.where((e) => e.isActiveAt(now)).toList()
        : old.events.where((e) => e.id == _id(name)).toList();
    if (gone.isEmpty) {
      _out.writeln(name == null ? 'No event is running.' : 'No event "$name".');
    }
    _write(
      SplashManifest(
        enabled: old.enabled,
        events: [
          for (final e in old.events)
            if (!gone.contains(e)) e,
        ],
        video: old.video,
      ),
    );
    _status(_read());
    await _after(options);
  }

  Future<void> _video(String? url, ArgResults options) async {
    if (url == null) {
      throw const CliError('Which video? Give an https address, or "none".');
    }
    SplashVideo? video;
    if (url != 'none') {
      final address = SplashVideo.fromJson({'url': url}).url;
      final folder = Directory.systemTemp.createTempSync('splash_events');
      final client = _client();
      try {
        final file = File('${folder.path}/video');
        await downloadVideo(client, address, file, maxBytes: 100 << 20);
        final mb = (file.lengthSync() / (1 << 20)).toStringAsFixed(1);
        video = SplashVideo(address, sha256: await hashOf(file));
        _out.writeln('Video checked: $mb MB, its hash is in the manifest.');
      } finally {
        client.close();
        folder.deleteSync(recursive: true);
      }
    }
    final old = _read();
    _write(
      SplashManifest(enabled: old.enabled, events: old.events, video: video),
    );
    _status(_read());
    await _after(options);
  }

  void _status(SplashManifest manifest) {
    final now = _clock();
    final active = manifest.activeAt(now);
    _out.writeln('Running now: ${active?.id ?? 'nothing, the plain splash'}');
    for (final e in manifest.events) {
      final from = e.from == null ? 'always' : dayText(e.from!);
      final until = e.until == null ? 'until you end it' : dayText(e.until!);
      final state = identical(e, active)
          ? 'running'
          : e.until != null && now.isAfter(e.until!)
          ? 'over'
          : e.isActiveAt(now)
          ? 'covered by another event'
          : 'planned';
      _out.writeln('  ${e.id.padRight(13)}$from -> $until  ($state)');
    }
    if (manifest.video != null) _out.writeln('Video: ${manifest.video!.url}');
  }

  Map<String, String> _settings() {
    final file = _at(_settingsFile);
    if (!file.existsSync()) return const {};
    final json = jsonDecode(file.readAsStringSync());
    if (json is! Map<String, Object?>) {
      throw const CliError('$_settingsFile is not a JSON object.');
    }
    return {
      for (final e in json.entries)
        if (e.value case final String v) e.key: v,
    };
  }

  Future<void> _after(ArgResults options) async {
    if (options.flag('live')) {
      await _publish();
    } else {
      _out.writeln(
        'Saved in $_file. Add --live, or run "publish", to send it.',
      );
    }
  }

  Future<void> _publish() async {
    final settings = _settings();
    final target = settings['publishTo'];
    final manifest = _at(_file);
    if (!manifest.existsSync()) throw const CliError('There is no $_file yet.');
    _read(); // Never send a file that the app cannot read.
    if (target == null) {
      throw const CliError(
        'Nowhere to publish to. Run init with --publish-to git, or with an '
        'https address that takes a PUT. Or upload $_file yourself.',
      );
    }
    if (target == 'git') {
      _git(['add', '--', _file]);
      final changed = Process.runSync('git', [
        'diff',
        '--cached',
        '--quiet',
        '--',
        _file,
      ], workingDirectory: _root.path).exitCode;
      if (changed != 0) {
        // Only this file: other work in the index stays out of the commit.
        _git(['commit', '-m', 'chore: update splash events', '--', _file]);
      }
      _git(['push']);
    } else {
      final url = Uri.tryParse(target);
      if (url == null || !url.isScheme('https')) {
        throw const CliError('publishTo must be "git" or an https address.');
      }
      final token = _env['SPLASH_EVENTS_TOKEN'];
      final client = _client();
      try {
        final answer = await client.put(
          url,
          headers: {
            'content-type': 'application/json',
            if (token != null) 'authorization': 'Bearer $token',
          },
          body: manifest.readAsBytesSync(),
        );
        if (answer.statusCode ~/ 100 != 2) {
          throw CliError('The server answered HTTP ${answer.statusCode}.');
        }
      } finally {
        client.close();
      }
    }
    _out.writeln('Published.');
    await _verify(settings['manifestUrl']);
  }

  void _git(List<String> args) {
    final result = Process.runSync('git', args, workingDirectory: _root.path);
    if (result.exitCode != 0) {
      throw CliError('git ${args.first} failed: ${result.stderr}'.trim());
    }
  }

  Future<void> _verify(String? url) async {
    if (url == null) return;
    final client = _client();
    try {
      final live = utf8.decode(await readHttps(client, Uri.parse(url)));
      _out.writeln(
        live.trim() == _at(_file).readAsStringSync().trim()
            ? 'Live: $url has the new version. Apps get it on their next start.'
            : 'Sent, but $url still gives the old version. A cache in front of '
                  'it can take a few minutes.',
      );
    } on Exception catch (e) {
      _out.writeln('Sent, but $url could not be read: $e');
    } finally {
      client.close();
    }
  }

  Future<void> _init(ArgResults options) async {
    final pubspec = _at('pubspec.yaml');
    if (!pubspec.existsSync() ||
        !pubspec.readAsStringSync().contains('sdk: flutter')) {
      throw const CliError('Run this in the folder of a Flutter app.');
    }
    final video = options.option('video');
    final image = options.option('image');
    final existing = options.flag('existing');
    if ([video != null, image != null, existing].where((v) => v).length > 1) {
      throw const CliError('Choose one of --video, --image and --existing.');
    }
    final url = options.option('manifest-url');
    if (url != null && !(Uri.tryParse(url)?.isScheme('https') ?? false)) {
      throw const CliError('--manifest-url must be an https address.');
    }
    final asset = image ?? (video?.contains('://') ?? false ? null : video);
    if (asset != null && !_at(asset).existsSync()) {
      throw CliError('There is no file $asset.');
    }
    if (video != null && video.contains('://')) {
      SplashVideo.fromJson({'url': video}); // https only
    }

    final native = _nativeSplash();
    final picture = image ?? (video == null && !existing ? native.image : null);
    if (video == null && picture == null && !existing) {
      throw const CliError(
        'No splash found. Say what the app shows:\n'
        '  --video https://example.com/intro.mp4   a video on your server\n'
        '  --video assets/intro.mp4                a video in the app\n'
        '  --image assets/splash.png               a picture\n'
        '  --existing                              your own intro widget',
      );
    }

    final setup = _at(_setupFile);
    if (setup.existsSync()) {
      _out.writeln('Kept   $_setupFile (it was there already)');
    } else {
      setup.parent.createSync(recursive: true);
      setup.writeAsStringSync(
        _setup(video, picture, existing, url, native.color),
      );
      _out.writeln('Wrote  $_setupFile');
    }
    if (_at(_file).existsSync()) {
      _out.writeln('Kept   $_file (it was there already)');
    } else {
      _write(const SplashManifest());
      _out.writeln('Wrote  $_file');
    }
    final settings = {
      ..._settings(),
      'manifestUrl': ?url,
      'publishTo': ?options.option('publish-to'),
    };
    if (settings.isNotEmpty) {
      _at(_settingsFile).writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(settings)}\n',
      );
      _out.writeln('Wrote  $_settingsFile');
    }

    if (video?.contains('://') ?? url != null) _checkInternet();
    final used = asset ?? picture;
    if (used != null && !_isListed(pubspec.readAsStringSync(), used)) {
      _out.writeln(
        'To do  add "- $used" under flutter: assets: in pubspec.yaml',
      );
    }
    _out
      ..writeln()
      ..writeln('Last step, in lib/main.dart:')
      ..writeln("  import 'splash_events_setup.dart';")
      ..writeln(
        existing
            ? '  and put withSplashEvent(...) around your intro widget.'
            : '  runApp(withSplashEvents(const MyApp()));',
      )
      ..writeln()
      ..writeln('Then: dart run splash_events event christmas');
  }

  // Debug builds have this permission and release builds do not, so a missing
  // line shows up only at the users.
  void _checkInternet() {
    final file = _at('android/app/src/main/AndroidManifest.xml');
    if (!file.existsSync() ||
        file.readAsStringSync().contains('android.permission.INTERNET')) {
      return;
    }
    _out.writeln(
      'To do  add this to android/app/src/main/AndroidManifest.xml, above '
      '<application>:\n'
      '       <uses-permission android:name="android.permission.INTERNET"/>',
    );
  }

  static bool _isListed(String pubspec, String asset) {
    final folder = asset.contains('/')
        ? asset.substring(0, asset.lastIndexOf('/') + 1)
        : asset;
    final entry = RegExp(
      '^\\s*-\\s*["\']?(${RegExp.escape(asset)}|${RegExp.escape(folder)})'
      '["\']?\\s*(#.*)?\$',
      multiLine: true,
    );
    return entry.hasMatch(pubspec);
  }

  /// The picture and colour that flutter_native_splash uses, if any.
  ({String? image, String? color}) _nativeSplash() {
    for (final name in ['flutter_native_splash.yaml', 'pubspec.yaml']) {
      final file = _at(name);
      if (!file.existsSync()) continue;
      final block = RegExp(
        r'^flutter_native_splash:[^\n]*\n((?:[ \t]+[^\n]*\n?|\s*#[^\n]*\n|\n)*)',
        multiLine: true,
      ).firstMatch(file.readAsStringSync())?.group(1);
      if (block == null) continue;
      String? value(String key) => RegExp(
        '^  $key:\\s*["\']?([^"\'\\s]+)',
        multiLine: true,
      ).firstMatch(block)?.group(1);
      final color = value('color')?.replaceFirst('#', '');
      return (
        image: value('image'),
        color: color != null && RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(color)
            ? color.toUpperCase()
            : null,
      );
    }
    return (image: null, color: null);
  }

  static String _setup(
    String? video,
    String? image,
    bool existing,
    String? url,
    String? color,
  ) {
    // Text from the command line goes into Dart code, so it must be escaped.
    String text(String s) =>
        "'${s.replaceAllMapped(RegExp(r"[\\'$]"), (m) => '\\${m[0]}')}'";
    final events = url == null
        ? '    // Add manifestUrl to switch events without a release.\n'
              '    event: SplashEvent.christmas,\n'
        : '    manifestUrl: ${text(url)},\n';
    final config = 'const EventConfig(\n$events  )';
    if (existing) {
      return '''
import 'package:flutter/widgets.dart';
import 'package:splash_events/splash_events.dart';

/// Draws the event of the season over the intro the app already has.
Widget withSplashEvent(Widget intro) => SplashEventOverlay(
  events: $config,
  child: intro,
);
''';
    }
    final background = color == null
        ? ''
        : '    background: const Color(0xFF$color),\n';
    final splash = video == null
        ? 'Splash.image(\n    const AssetImage(${text(image!)}),\n'
        : 'Splash.${video.contains('://') ? 'network' : 'asset'}(\n'
              '    ${text(video)},\n';
    return '''
import 'package:flutter/widgets.dart';
import 'package:splash_events/splash_events.dart';

/// Plays the splash with the event of the season, then shows [app].
Widget withSplashEvents(Widget app) => SplashEvents(
  splash: $splash$background  ),
  events: $config,
  child: app,
);
''';
  }
}
