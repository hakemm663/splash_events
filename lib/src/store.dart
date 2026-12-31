import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'manifest.dart';
import 'net.dart';

/// Reports a problem that the splash survived.
typedef SplashErrorCallback = void Function(Object error, StackTrace stack);

/// Tells the developer, and nobody else: the app goes on.
void reportSplashError(
  SplashErrorCallback? onError,
  Object error,
  StackTrace stack,
) {
  if (onError != null) {
    onError(error, stack);
  } else if (kDebugMode) {
    debugPrint('splash_events: $error');
  }
}

/// Keeps the last good manifest and the last good video on the phone.
class SplashStore {
  /// Creates a store. Tests give their own [client] and [folder].
  SplashStore({http.Client Function()? client, this.folder})
    : _client = client ?? http.Client.new;

  /// Replaces the folder of every store in tests.
  @visibleForTesting
  static SplashStore Function()? debugFactory;

  /// The store the widgets use.
  static SplashStore create() => debugFactory?.call() ?? SplashStore();

  final http.Client Function() _client;

  /// Where the files go; the app's cache folder when null.
  final Directory? folder;

  Future<Directory> _dir() async {
    final base = folder ?? await getApplicationCacheDirectory();
    return Directory('${base.path}/splash_events').create(recursive: true);
  }

  // Named after the address, so an update that brings a new address does not
  // start with the answer of the old one. Nothing from the network is ever
  // part of a path.
  static String _name(Uri url) =>
      sha256.convert(utf8.encode('$url')).toString().substring(0, 32);

  /// The manifest saved last time, or null.
  Future<SplashManifest?> savedManifest(Uri url) async {
    final file = File('${(await _dir()).path}/${_name(url)}.json');
    if (!file.existsSync()) return null;
    return SplashManifest.fromJson(jsonDecode(await file.readAsString()));
  }

  /// Downloads the manifest and saves it only when it can be read.
  Future<SplashManifest> fetchManifest(Uri url) async {
    final client = _client();
    try {
      final bytes = await readHttps(client, url);
      final text = utf8.decode(bytes);
      final manifest = SplashManifest.fromJson(jsonDecode(text));
      final file = File('${(await _dir()).path}/${_name(url)}.json');
      final part = File('${file.path}.part');
      await part.writeAsString(text, flush: true);
      await part.rename(file.path);
      return manifest;
    } finally {
      client.close();
    }
  }

  static String _videoName(SplashVideo video) =>
      '${_name(video.url)}${video.sha256 == null ? '' : '-${video.sha256!.substring(0, 12)}'}.mp4';

  /// The saved file of [video]; `exact` is false when it is an older one.
  Future<({File file, bool exact})?> savedVideo(SplashVideo video) async {
    final dir = await _dir();
    final exact = File('${dir.path}/${_videoName(video)}');
    if (exact.existsSync()) return (file: exact, exact: true);
    for (final file in dir.listSync().whereType<File>()) {
      if (file.path.endsWith('.mp4')) return (file: file, exact: false);
    }
    return null;
  }

  /// Downloads [video] for the next start, then removes the older ones.
  Future<void> saveVideo(SplashVideo video, {required int maxBytes}) async {
    final dir = await _dir();
    final target = File('${dir.path}/${_videoName(video)}');
    if (target.existsSync()) return;
    final client = _client();
    try {
      await downloadVideo(
        client,
        video.url,
        target,
        sha256Hex: video.sha256,
        maxBytes: maxBytes,
      );
    } finally {
      client.close();
    }
    for (final file in dir.listSync().whereType<File>()) {
      // By name: on Windows a listed path has other slashes than ours.
      final name = file.uri.pathSegments.last;
      if (name.endsWith('.mp4') && name != _videoName(video)) {
        await file.delete();
      }
    }
  }

  /// Removes a saved video that would not play.
  Future<void> dropVideo(File file) async {
    if (file.existsSync()) await file.delete();
  }
}
