// Pure Dart: shared by the app and the command line tool.
import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

/// Opens [url] over https only. Redirects are followed by hand, because one of
/// them could lead to plain http.
Future<http.StreamedResponse> openHttps(
  http.Client client,
  Uri url, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  var next = url;
  for (var hop = 0; hop < 6; hop++) {
    if (!next.isScheme('https')) {
      throw HttpException('Only https addresses are allowed', uri: next);
    }
    final response = await client
        .send(http.Request('GET', next)..followRedirects = false)
        .timeout(timeout);
    final location = response.headers['location'];
    if (response.statusCode >= 300 &&
        response.statusCode < 400 &&
        location != null) {
      await response.stream.listen(null).cancel();
      next = next.resolve(location);
      continue;
    }
    if (response.statusCode != 200) {
      await response.stream.listen(null).cancel();
      throw HttpException('HTTP ${response.statusCode}', uri: next);
    }
    return response;
  }
  throw HttpException('Too many redirects', uri: url);
}

/// Reads a small answer into memory, and stops at [maxBytes].
Future<List<int>> readHttps(
  http.Client client,
  Uri url, {
  int maxBytes = 256 * 1024,
  Duration timeout = const Duration(seconds: 10),
}) async {
  final response = await openHttps(client, url, timeout: timeout);
  final bytes = <int>[];
  await for (final chunk in response.stream.timeout(timeout)) {
    bytes.addAll(chunk);
    if (bytes.length > maxBytes) {
      throw HttpException('Larger than $maxBytes bytes', uri: url);
    }
  }
  return bytes;
}

/// Downloads a video to [target]. The file only appears there once it is
/// complete, is a video and has the right hash.
Future<void> downloadVideo(
  http.Client client,
  Uri url,
  File target, {
  String? sha256Hex,
  required int maxBytes,
  Duration timeout = const Duration(seconds: 20),
}) async {
  final part = File('${target.path}.part');
  try {
    final response = await openHttps(client, url, timeout: timeout);
    final sink = part.openWrite();
    var size = 0;
    try {
      await for (final chunk in response.stream.timeout(timeout)) {
        size += chunk.length;
        if (size > maxBytes) {
          throw HttpException('Larger than $maxBytes bytes', uri: url);
        }
        sink.add(chunk);
      }
    } finally {
      await sink.close();
    }
    final expected = response.contentLength;
    if (expected != null && expected != size) {
      throw HttpException('Got $size of $expected bytes', uri: url);
    }
    if (!await looksLikeVideo(part)) {
      throw HttpException('Not an MP4, MOV or WebM file', uri: url);
    }
    if (sha256Hex != null && await hashOf(part) != sha256Hex) {
      throw HttpException('The SHA-256 does not match', uri: url);
    }
    await part.rename(target.path);
  } finally {
    if (part.existsSync()) await part.delete();
  }
}

/// The SHA-256 of [file], read in pieces.
Future<String> hashOf(File file) async =>
    '${await sha256.bind(file.openRead()).first}';

/// Checks the first bytes, so an error page saved as `.mp4` is refused.
Future<bool> looksLikeVideo(File file) async {
  final head = await file
      .openRead(0, 12)
      .fold<List<int>>([], (all, part) => all..addAll(part));
  if (head.length < 12) return false;
  final isMp4 = String.fromCharCodes(head.sublist(4, 8)) == 'ftyp';
  final isWebm =
      head[0] == 0x1A && head[1] == 0x45 && head[2] == 0xDF && head[3] == 0xA3;
  return isMp4 || isWebm;
}
