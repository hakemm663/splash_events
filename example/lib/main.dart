import 'package:flutter/material.dart';
import 'package:splash_events/splash_events.dart';

/// Where this app asks which event is on. Change it with
/// `--dart-define=MANIFEST_URL=https://...`.
const _manifestUrl = String.fromEnvironment(
  'MANIFEST_URL',
  defaultValue:
      'https://raw.githubusercontent.com/hakemm663/splash_events/live-demo/splash_events.json',
);

void main() => runApp(
  // This is all an app needs: one widget around it.
  const SplashEvents(
    splash: Splash.asset(
      'assets/intro.mp4',
      poster: AssetImage('assets/poster.png'),
      background: Color(0xFF03060F),
    ),
    events: EventConfig(
      event: SplashEvent.christmas,
      manifestUrl: _manifestUrl,
      logoSize: Size(110, 110),
    ),
    skipLabel: 'Tap to skip',
    child: ExampleApp(),
  ),
);

/// The app behind the splash: a small gallery of the events.
class ExampleApp extends StatelessWidget {
  /// Creates the app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Splash Events',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF2F7BFF)),
    darkTheme: ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: const Color(0xFF2F7BFF),
    ),
    home: const GalleryPage(),
  );
}

enum _Base { video, image, widget }

/// Chooses an event and what is below it, and plays them.
class GalleryPage extends StatefulWidget {
  /// Creates the page.
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  _Base _base = _Base.video;

  Splash get _splash => switch (_base) {
    _Base.video => const Splash.asset('assets/intro.mp4'),
    _Base.image => const Splash.image(
      AssetImage('assets/poster.png'),
      duration: Duration(seconds: 5),
    ),
    // An intro that the app draws itself.
    _Base.widget => const Splash.widget(
      Center(child: FlutterLogo(size: 110)),
      background: Color(0xFF071026),
      duration: Duration(seconds: 5),
    ),
  };

  void _play(SplashEvent event) {
    final navigator = Navigator.of(context);
    navigator.push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => SplashEvents(
          splash: _splash,
          events: EventConfig(
            event: event,
            logoSize: const Size(110, 110),
            showGreeting: true,
          ),
          onFinished: navigator.pop,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Splash Events')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<_Base>(
          segments: const [
            ButtonSegment(value: _Base.video, label: Text('Video')),
            ButtonSegment(value: _Base.image, label: Text('Image')),
            ButtonSegment(value: _Base.widget, label: Text('Widget')),
          ],
          selected: {_base},
          onSelectionChanged: (s) => setState(() => _base = s.single),
        ),
        const SizedBox(height: 16),
        for (final event in SplashEvent.builtIn)
          Card(
            child: ListTile(
              title: Text(event.greeting['en']!),
              subtitle: Text(event.id),
              trailing: const Icon(Icons.play_arrow_rounded),
              onTap: () => _play(event),
            ),
          ),
      ],
    ),
  );
}
