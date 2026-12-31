import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'campaign.dart';
import 'event.dart';
import 'event_config.dart';
import 'scenes/scene.dart';
import 'store.dart';

/// Draws the event of the season over a splash the app already has.
///
/// Taps go through to [child], and nothing of [child] is changed. Remove the
/// widget together with the splash: it draws for as long as it is there.
class SplashEventOverlay extends StatefulWidget {
  /// Creates an overlay over [child].
  const SplashEventOverlay({
    super.key,
    required this.child,
    this.events = const EventConfig(),
  });

  /// The splash or intro of the app.
  final Widget child;

  /// Which event to show. Read once, when the widget appears.
  final EventConfig events;

  @override
  State<SplashEventOverlay> createState() => _SplashEventOverlayState();
}

class _SplashEventOverlayState extends State<SplashEventOverlay> {
  late final SplashCampaign _campaign = SplashCampaign(
    widget.events,
    SplashStore.create(),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_campaign.loadSaved().then((_) => _campaign.refresh()));
  }

  @override
  void dispose() {
    _campaign.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    // The overlay may sit above MaterialApp, where nothing sets a direction.
    alignment: Alignment.topLeft,
    children: [
      widget.child,
      EventLayer(campaign: _campaign),
    ],
  );
}

/// The event alone, without anything below it.
class EventLayer extends StatelessWidget {
  /// Creates the layer.
  const EventLayer({super.key, required this.campaign, this.onLight = false});

  /// Used when the settings do not say it.
  final bool onLight;

  /// Says which event is on.
  final SplashCampaign campaign;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: withDirection(
      context,
      ListenableBuilder(
        listenable: campaign,
        builder: (context, _) {
          final active = campaign.active;
          final config = campaign.config;
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 600),
            layoutBuilder: (current, previous) => Stack(
              fit: StackFit.expand,
              alignment: Alignment.topLeft,
              children: [...previous, ?current],
            ),
            child: active == null
                ? const SizedBox.expand()
                : _EventView(
                    key: ValueKey<String>(active.event.id),
                    event: active.event,
                    logoSize: config.logoSize,
                    opacity: config.opacity,
                    onLight: config.onLight ?? onLight,
                    greeting: config.showGreeting ? active.greeting : const {},
                  ),
          );
        },
      ),
    ),
  );
}

/// Gives [child] the direction of the phone's language when it has none.
///
/// Above MaterialApp there is no direction yet, and a plain Text needs one.
Widget withDirection(BuildContext context, Widget child) {
  if (Directionality.maybeOf(context) != null) return child;
  final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  return Directionality(
    textDirection: rtlLanguages.contains(code)
        ? TextDirection.rtl
        : TextDirection.ltr,
    child: child,
  );
}

/// The languages that are written from right to left.
const Set<String> rtlLanguages = {'ar', 'fa', 'he', 'ur'};

class _EventView extends StatefulWidget {
  const _EventView({
    super.key,
    required this.event,
    required this.logoSize,
    required this.opacity,
    required this.onLight,
    required this.greeting,
  });

  final SplashEvent event;
  final Size? logoSize;
  final double opacity;
  final bool onLight;
  final Map<String, String> greeting;

  @override
  State<_EventView> createState() => _EventViewState();
}

class _EventViewState extends State<_EventView>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _seconds = ValueNotifier<double>(0);
  final ScenePictureCache _cache = ScenePictureCache();
  late final Ticker _ticker = createTicker(
    (elapsed) => _seconds.value = elapsed.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _ticker.stop();
      // One full picture: everything has come in, nothing moves.
      _seconds.value = stillMoment;
    } else if (!_ticker.isActive) {
      unawaited(_ticker.start());
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    _cache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.event.scene;
    final top = MediaQuery.maybeViewPaddingOf(context)?.top ?? 0;
    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.topLeft,
      children: [
        RepaintBoundary(
          child: Opacity(
            opacity: widget.opacity.clamp(0, 1),
            child: scene == null
                ? widget.event.builder!(context, _seconds)
                : CustomPaint(
                    isComplex: true,
                    willChange: true,
                    painter: ScenePainter(
                      scene: scene,
                      seconds: _seconds,
                      cache: _cache,
                      topInset: top,
                      logoSize: widget.logoSize,
                      onLight: widget.onLight,
                    ),
                  ),
          ),
        ),
        if (widget.greeting.isNotEmpty)
          _Greeting(texts: widget.greeting, top: top),
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.texts, required this.top});

  final Map<String, String> texts;
  final double top;

  @override
  Widget build(BuildContext context) {
    final locale =
        Localizations.maybeLocaleOf(context) ??
        WidgetsBinding.instance.platformDispatcher.locale;
    final code = texts.containsKey(locale.languageCode)
        ? locale.languageCode
        : 'en';
    final text = texts[code] ?? texts.values.first;
    final rtl = rtlLanguages.contains(code);
    return LayoutBuilder(
      builder: (context, box) => Padding(
        padding: EdgeInsets.fromLTRB(24, top + box.maxHeight * 0.2, 24, 0),
        child: Align(
          alignment: Alignment.topCenter,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(
              text,
              textAlign: TextAlign.center,
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              style: const TextStyle(
                inherit: false,
                fontSize: 24,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: Color(0xFFFFE9B8),
                shadows: [Shadow(color: Color(0xB3000000), blurRadius: 12)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
