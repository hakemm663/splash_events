import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Stands in for the native players, and remembers what it was asked to do.
class FakeVideoPlatform extends VideoPlayerPlatform {
  final List<DataSource> sources = [];
  final List<String> calls = [];
  final Map<int, StreamController<VideoEvent>> _events = {};

  /// Whether new videos fail, hang or start.
  Object? failWith;
  bool hang = false;

  /// Lets a video start that was made while [hang] was true.
  void start() => _events.values.last.add(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: length,
      size: const Size(540, 1170),
    ),
  );

  Duration length = const Duration(seconds: 2);

  void finish() =>
      _events.values.last.add(VideoEvent(eventType: VideoEventType.completed));

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    sources.add(options.dataSource);
    final id = sources.length;
    final events = StreamController<VideoEvent>(onCancel: () async {});
    _events[id] = events;
    if (failWith != null) {
      events.addError(failWith!);
    } else if (!hang) {
      events.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: length,
          size: const Size(540, 1170),
        ),
      );
    }
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async => calls.add('dispose');
  @override
  Future<void> play(int playerId) async => calls.add('play');
  @override
  Future<void> pause(int playerId) async => calls.add('pause');
  @override
  Future<void> setVolume(int playerId, double volume) async =>
      calls.add('volume $volume');
  @override
  Future<void> seekTo(int playerId, Duration position) async {}
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand(key: ValueKey<String>('video'));
}
