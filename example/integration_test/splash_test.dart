// Runs on a real Android or iOS system, with the real video players.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:splash_events/splash_events.dart';
import 'package:video_player/video_player.dart';

// Not raw.githubusercontent.com: Android 7.0 does not know the root of its
// certificate (ISRG Root X1, added in Android 7.1.1).
const _host = 'https://cdn.jsdelivr.net/gh/hakemm663/splash_events@live-demo';
const _remoteVideo = '$_host/intro.mp4';
const _manifest = '$_host/test.json';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  /// Plays a splash to its end and returns the problems it reported.
  Future<List<Object>> play(
    WidgetTester tester,
    Splash splash, {
    SplashEvent? event,
    String? manifestUrl,
    Future<void> Function()? during,
  }) async {
    final errors = <Object>[];
    final finished = Completer<void>();
    await tester.pumpWidget(
      SplashEvents(
        key: UniqueKey(),
        splash: splash,
        startTimeout: const Duration(seconds: 20),
        events: EventConfig(
          event: event,
          manifestUrl: manifestUrl,
          logoSize: Size(110, 110),
          onError: (e, _) => errors.add(e),
        ),
        onFinished: finished.complete,
        child: const MaterialApp(home: Text('home')),
      ),
    );
    try {
      await during?.call();
    } on TestFailure {
      // The reason is in what the package reported.
      fail('The splash did not show. Reported: $errors');
    }
    await tester.runAsync(
      () => finished.future.timeout(const Duration(seconds: 60)),
    );
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(VideoPlayer), findsNothing);
    return errors;
  }

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    final end = DateTime.now().add(const Duration(seconds: 30));
    while (finder.evaluate().isEmpty && DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  for (final event in SplashEvent.builtIn) {
    testWidgets('${event.id} over a bundled video', (tester) async {
      final errors = await play(
        tester,
        const Splash.asset('assets/intro.mp4'),
        event: event,
        during: () => waitFor(tester, find.byType(VideoPlayer)),
      );
      expect(errors, isEmpty);
    });
  }

  testWidgets('a tap skips the video', (tester) async {
    final watch = Stopwatch();
    await play(
      tester,
      const Splash.asset('assets/intro.mp4'),
      event: SplashEvent.newYear,
      during: () async {
        await waitFor(tester, find.byType(VideoPlayer));
        watch.start();
        await tester.tapAt(const Offset(100, 300));
      },
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
  });

  testWidgets('a missing video does not stop the app', (tester) async {
    final errors = await play(
      tester,
      const Splash.asset('assets/missing.mp4'),
      event: SplashEvent.ramadan,
    );
    expect(errors, isNotEmpty);
  });

  testWidgets('a remote video with an event from the live manifest', (
    tester,
  ) async {
    // Twice: the first start streams and saves, the second plays the file.
    for (var start = 0; start < 2; start++) {
      final errors = await play(
        tester,
        const Splash.network(_remoteVideo),
        manifestUrl: _manifest,
        during: () => waitFor(tester, find.byType(VideoPlayer)),
      );
      expect(errors, isEmpty);
    }
  });
}
