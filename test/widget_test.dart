import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:splash_events/splash_events.dart';
import 'package:splash_events/src/campaign.dart';
import 'package:splash_events/src/scenes/scene.dart';
import 'package:splash_events/src/store.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'fakes.dart';

/// A store without files or network, because a widget test has neither.
class MemoryStore extends SplashStore {
  SplashManifest? saved;
  Object? answer;
  File? savedFile;
  List<Uri> downloads = [];
  int dropped = 0;

  @override
  Future<SplashManifest?> savedManifest(Uri url) async => saved;
  @override
  Future<SplashManifest> fetchManifest(Uri url) async => switch (answer) {
    final SplashManifest m => m,
    final Object e => throw e,
    null => throw http.ClientException('offline'),
  };
  @override
  Future<({File file, bool exact})?> savedVideo(SplashVideo video) async =>
      savedFile == null ? null : (file: savedFile!, exact: true);
  @override
  Future<void> saveVideo(SplashVideo video, {required int maxBytes}) async =>
      downloads.add(video.url);
  @override
  Future<void> dropVideo(File file) async => dropped++;
}

const app = Directionality(
  textDirection: TextDirection.ltr,
  child: Text('home'),
);
const url = 'https://example.com/splash_events.json';
const film = Splash.network('https://example.com/a.mp4');

void main() {
  late FakeVideoPlatform videos;
  late MemoryStore store;
  late List<Object> errors;
  late int finished;

  setUp(() {
    VideoPlayerPlatform.instance = videos = FakeVideoPlatform();
    store = MemoryStore();
    SplashStore.debugFactory = () => store;
    SplashCampaign.clock = () => DateTime(2026, 12, 25);
    errors = [];
    finished = 0;
  });
  tearDown(() {
    SplashStore.debugFactory = null;
    SplashCampaign.clock = DateTime.now;
  });

  EventConfig config({SplashEvent? event, bool live = false}) => EventConfig(
    event: event,
    manifestUrl: live ? url : null,
    customEvents: [
      SplashEvent.custom('founders', builder: (_, _) => const Text('custom')),
    ],
    showGreeting: true,
    onError: (e, _) => errors.add(e),
  );
  Widget gate(
    Splash splash, {
    EventConfig? events,
    Future<void>? ready,
    Widget child = app,
  }) => SplashEvents(
    splash: splash,
    events: events ?? config(event: SplashEvent.christmas),
    ready: ready,
    onFinished: () => finished++,
    child: child,
  );
  Finder scene(SplashEvent event) => find.byWidgetPredicate(
    (w) =>
        w is CustomPaint &&
        w.painter is ScenePainter &&
        (w.painter! as ScenePainter).scene == event.scene,
  );
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('plays the video with the event over it, then the app', (
    tester,
  ) async {
    await tester.pumpWidget(gate(const Splash.asset('assets/intro.mp4')));
    await settle(tester);
    expect(videos.sources.single.asset, 'assets/intro.mp4');
    expect(videos.calls, containsAll(<String>['volume 0.0', 'play']));
    expect(find.byKey(const ValueKey<String>('video')), findsOneWidget);
    expect(scene(SplashEvent.christmas), findsOneWidget);
    expect(find.text('Merry Christmas'), findsOneWidget);
    expect(finished, 0);

    videos.finish();
    await settle(tester);
    expect(finished, 1);
    expect(scene(SplashEvent.christmas), findsNothing);
    expect(videos.calls.where((c) => c == 'dispose'), hasLength(1));
    expect(find.text('home'), findsOneWidget);
    expect(errors, isEmpty);
  });

  testWidgets('taps skip it once and never reach the app below', (
    tester,
  ) async {
    var pressed = 0;
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => pressed++,
    );
    await tester.pumpWidget(
      gate(const Splash.asset('assets/intro.mp4'), child: button),
    );
    await settle(tester);
    await tester.tapAt(const Offset(400, 300));
    await tester.tapAt(const Offset(400, 300));
    videos.finish();
    await settle(tester);
    expect((finished, pressed), (1, 0));
  });

  testWidgets('a video that is ready only after the skip never plays', (
    tester,
  ) async {
    videos.hang = true;
    await tester.pumpWidget(gate(film));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(400, 300));
    await settle(tester);
    expect(finished, 1);
    videos.start();
    await settle(tester);
    await tester.pump(const Duration(seconds: 10));
    expect(videos.calls, contains('dispose'));
    expect(videos.calls, isNot(contains('play')));
    expect(finished, 1);
  });

  testWidgets('waits for the app, but not for ever', (tester) async {
    final ready = Completer<void>();
    const still = Splash.widget(Text('logo'), duration: Duration(seconds: 1));
    await tester.pumpWidget(gate(still, ready: ready.future));
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(finished, 0);
    await tester.pump(const Duration(seconds: 10));
    await settle(tester);
    expect(finished, 1);
  });

  testWidgets('an app that fails to start is still shown', (tester) async {
    final ready = Completer<void>();
    const still = Splash.widget(Text('logo'), duration: Duration(seconds: 1));
    await tester.pumpWidget(gate(still, ready: ready.future));
    ready.completeError(StateError('no session'));
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(finished, 1);
    expect(errors.single, isStateError);
  });

  testWidgets('the app keeps its state when the splash goes', (tester) async {
    var created = 0;
    await tester.pumpWidget(
      gate(
        const Splash.widget(SizedBox(), duration: Duration(seconds: 1)),
        child: _Counts(onCreate: () => created++),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect((finished, created), (1, 1));
  });

  group('a video that', () {
    testWidgets('is broken gives way to the event, then the app', (
      tester,
    ) async {
      videos.failWith = PlatformException(code: 'codec', message: 'x');
      await tester.pumpWidget(gate(const Splash.asset('assets/intro.mp4')));
      await settle(tester);
      expect(scene(SplashEvent.christmas), findsOneWidget);
      expect(errors, hasLength(1));
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(finished, 1);
    });

    testWidgets('is broken with nothing else to show opens the app', (
      tester,
    ) async {
      videos.failWith = PlatformException(code: 'codec', message: 'x');
      await tester.pumpWidget(
        gate(const Splash.asset('assets/intro.mp4'), events: config()),
      );
      await settle(tester);
      expect(finished, 1);
    });

    testWidgets('never starts is given up after the timeout', (tester) async {
      videos.hang = true;
      await tester.pumpWidget(gate(film));
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(errors.single, isA<TimeoutException>());
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(finished, 1);
    });

    testWidgets('never ends is given up after its length', (tester) async {
      await tester.pumpWidget(gate(film));
      await tester.pump(const Duration(seconds: 7));
      await settle(tester);
      expect(finished, 1);
    });
  });

  testWidgets('a remote video streams once and is saved', (tester) async {
    await tester.pumpWidget(gate(film));
    await settle(tester);
    expect(videos.sources.single.uri, 'https://example.com/a.mp4');
    expect(store.downloads, [Uri.parse('https://example.com/a.mp4')]);
    videos.finish();
    await settle(tester);
  });

  testWidgets('a saved video plays from the phone', (tester) async {
    store.savedFile = File('/tmp/a.mp4');
    await tester.pumpWidget(gate(film));
    await settle(tester);
    expect(videos.sources.single.uri, startsWith('file:'));
    videos.finish();
    await settle(tester);
  });

  testWidgets('a saved video that is damaged is thrown away', (tester) async {
    store.savedFile = File('/tmp/a.mp4');
    videos.failWith = PlatformException(code: 'damaged', message: 'x');
    await tester.pumpWidget(gate(film));
    await settle(tester);
    expect(store.dropped, 1);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
  });

  testWidgets('the manifest can replace the video', (tester) async {
    store.saved = SplashManifest(
      video: SplashVideo(Uri.parse('https://example.com/new.mp4')),
    );
    await tester.pumpWidget(gate(film, events: config(live: true)));
    await settle(tester);
    expect(videos.sources.single.uri, 'https://example.com/new.mp4');
    videos.finish();
    await settle(tester);
  });

  testWidgets('pauses in the background and goes on after', (tester) async {
    await tester.pumpWidget(gate(film));
    await settle(tester);
    videos.calls.clear();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(minutes: 5));
    expect(videos.calls, contains('pause'));
    expect(finished, 0);
    videos.calls.clear();
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(videos.calls, contains('play'));
    videos.finish();
    await settle(tester);
    expect(finished, 1);
  });

  testWidgets('is clean when it is removed while playing', (tester) async {
    await tester.pumpWidget(gate(film));
    await settle(tester);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(videos.calls, contains('dispose'));
    expect(finished, 0);
  });

  group('live changes:', () {
    Widget over([EventConfig? events]) => SplashEventOverlay(
      events: events ?? config(event: SplashEvent.christmas, live: true),
      child: const ColoredBox(color: Color(0xFF000000)),
    );

    testWidgets('a new event comes in without a new build', (tester) async {
      store.answer = const SplashManifest(events: [ScheduledEvent('ramadan')]);
      await tester.pumpWidget(over());
      await settle(tester);
      expect(scene(SplashEvent.ramadan), findsOneWidget);
      expect(scene(SplashEvent.christmas), findsNothing);
    });

    testWidgets('an ended event goes, although the app has one built in', (
      tester,
    ) async {
      store.answer = const SplashManifest();
      await tester.pumpWidget(over());
      await settle(tester);
      expect(scene(SplashEvent.christmas), findsNothing);
    });

    testWidgets('offline, the saved manifest is used', (tester) async {
      store.saved = const SplashManifest(events: [ScheduledEvent('easter')]);
      await tester.pumpWidget(over());
      await settle(tester);
      expect(scene(SplashEvent.easter), findsOneWidget);
      expect(errors, hasLength(1));
    });

    testWidgets('offline on the first start, the built-in event is used', (
      tester,
    ) async {
      await tester.pumpWidget(over());
      await settle(tester);
      expect(scene(SplashEvent.christmas), findsOneWidget);
    });

    testWidgets('custom events can be started by name', (tester) async {
      store.answer = const SplashManifest(events: [ScheduledEvent('founders')]);
      await tester.pumpWidget(over());
      await settle(tester);
      expect(find.text('custom'), findsOneWidget);
    });

    testWidgets('an unknown name shows the plain splash', (tester) async {
      store.answer = const SplashManifest(events: [ScheduledEvent('later')]);
      await tester.pumpWidget(over());
      await settle(tester);
      expect(find.byType(CustomPaint), findsNothing);
      expect(errors, isEmpty);
    });

    testWidgets('a schedule in the app needs no server', (tester) async {
      await tester.pumpWidget(
        over(
          EventConfig(
            schedule: [
              ScheduledEvent('new_year', from: DateTime(2026, 12, 24)),
            ],
          ),
        ),
      );
      await settle(tester);
      expect(scene(SplashEvent.newYear), findsOneWidget);
    });
  });

  testWidgets('taps go through the overlay', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      SplashEventOverlay(
        events: config(event: SplashEvent.newYear),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => pressed++,
        ),
      ),
    );
    await settle(tester);
    await tester.tapAt(const Offset(100, 100));
    expect(pressed, 1);
  });

  testWidgets('with reduced motion nothing moves and no video plays', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(gate(film));
    await tester.pump(const Duration(milliseconds: 700));
    expect(videos.sources, isEmpty);
    final painter =
        tester.widget<CustomPaint>(scene(SplashEvent.christmas)).painter!
            as ScenePainter;
    expect(painter.seconds.value, stillMoment);
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter.seconds.value, stillMoment);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(finished, 1);
  });

  testWidgets('a screen reader hears one button', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(gate(film));
    await settle(tester);
    expect(find.bySemanticsLabel('Skip intro'), findsOneWidget);
    expect(find.bySemanticsLabel('home'), findsNothing);
    videos.finish();
    await settle(tester);
    expect(find.bySemanticsLabel('home'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the greeting follows the language of the phone', (tester) async {
    tester.platformDispatcher.localeTestValue = const Locale('ar');
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(gate(film));
    await settle(tester);
    expect(find.text('عيد ميلاد مجيد'), findsOneWidget);
    videos.finish();
    await settle(tester);
  });

  for (final event in SplashEvent.builtIn) {
    testWidgets('${event.id} leaves the colour of the brand alone', (
      tester,
    ) async {
      const size = Size(390, 844);
      const brand = 0xFFF55905;
      late final ByteData pixels;
      await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)
          ..drawRect(Offset.zero & size, Paint()..color = const Color(brand));
        ScenePainter(
          scene: event.scene!,
          seconds: ValueNotifier<double>(5),
          cache: ScenePictureCache(),
        ).paint(canvas, size);
        final image = await recorder.endRecording().toImage(390, 844);
        pixels = (await image.toByteData())!;
      });
      // From the scenery at the top to the scenery at the bottom.
      var same = 0;
      for (var y = 270; y < 620; y++) {
        for (var x = 0; x < 390; x++) {
          final rgba = pixels.getUint32((y * 390 + x) * 4);
          if (rgba == 0xF55905FF) same++;
        }
      }
      expect(same / (350 * 390), greaterThan(0.95));
    });

    testWidgets('${event.id} draws on every size', (tester) async {
      addTearDown(tester.view.reset);
      for (final size in const [
        Size(320, 480),
        Size(393, 852),
        Size(852, 393),
        Size(1024, 1366),
        Size(1, 1),
      ]) {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        await tester.pumpWidget(
          SplashEventOverlay(
            key: ValueKey<Size>(size),
            events: EventConfig(event: event, logoSize: const Size(96, 96)),
            child: const SizedBox.expand(),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 450));
        }
        expect(tester.takeException(), isNull);
      }
    });
  }
}

class _Counts extends StatefulWidget {
  const _Counts({required this.onCreate});
  final VoidCallback onCreate;
  @override
  State<_Counts> createState() => _CountsState();
}

class _CountsState extends State<_Counts> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
