import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import 'campaign.dart';
import 'event_config.dart';
import 'manifest.dart';
import 'overlay.dart';
import 'splash.dart';
import 'store.dart';

/// Plays a splash with the event of the season over the app, then goes away.
///
/// Put it around the whole app:
///
/// ```dart
/// runApp(
///   const SplashEvents(
///     splash: Splash.asset('assets/intro.mp4'),
///     events: EventConfig(event: SplashEvent.christmas),
///     child: MyApp(),
///   ),
/// );
/// ```
///
/// The system splash stays until the first picture is ready, so there is no
/// empty frame in between. [child] is built below and loads meanwhile.
class SplashEvents extends StatefulWidget {
  /// Creates a splash over [child].
  const SplashEvents({
    super.key,
    required this.splash,
    required this.child,
    this.events = const EventConfig(),
    this.ready,
    this.allowSkip = true,
    this.skipLabel,
    this.muted = true,
    this.startTimeout = const Duration(seconds: 3),
    this.readyTimeout = const Duration(seconds: 10),
    this.onFinished,
  });

  /// What plays below the event.
  final Splash splash;

  /// The app.
  final Widget child;

  /// Which event is drawn over the splash.
  final EventConfig events;

  /// The work the app must finish first. The splash stays on its last picture
  /// until then, but never longer than [readyTimeout].
  final Future<void>? ready;

  /// Whether a tap ends the splash.
  final bool allowSkip;

  /// A visible hint near the bottom, for example `Tap to skip`.
  final String? skipLabel;

  /// Whether the video is silent.
  final bool muted;

  /// How long the video may take to show its first picture. After that the
  /// poster is shown.
  final Duration startTimeout;

  /// How long to wait for [ready] once the splash has ended.
  final Duration readyTimeout;

  /// Called once, when the splash is gone.
  final VoidCallback? onFinished;

  @override
  State<SplashEvents> createState() => _SplashEventsState();
}

class _SplashEventsState extends State<SplashEvents>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final SplashStore _store = SplashStore.create();
  late final SplashCampaign _campaign = SplashCampaign(widget.events, _store);
  late final AnimationController _out = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );

  // Keeps the app where it is in the tree when the splash is taken away, so its
  // state survives.
  final GlobalKey _app = GlobalKey();

  VideoPlayerController? _video;
  Timer? _end;
  bool _holdsFirstFrame = false;
  bool _shown = false;
  bool _played = false;
  bool _ready = false;
  bool _leaving = false;
  bool _gone = false;

  bool get _light => widget.splash.background.computeLuminance() > 0.5;

  bool get _still => WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
      ..addObserver(this)
      // Leaves the system splash on screen until the first picture is there.
      ..deferFirstFrame();
    _holdsFirstFrame = true;
    unawaited(_waitForApp());
    unawaited(_start());
  }

  Future<void> _waitForApp() async {
    try {
      await widget.ready;
    } catch (e, s) {
      // The app shows its own errors; the splash must not hide them.
      reportSplashError(widget.events.onError, e, s);
    }
    _ready = true;
    _leaveIfDone();
  }

  Future<void> _start() async {
    await _campaign.loadSaved();
    if (!mounted) return;
    SplashVideo? toSave;
    final splash = widget.splash;
    switch (splash) {
      case _ when _leaving:
        break; // Skipped before there was anything to show.
      case VideoSplash() when _still:
        _hold(const Duration(milliseconds: 1200));
      case VideoSplash():
        toSave = await _startVideo(splash);
      case ImageSplash(:final image, :final duration):
        await precacheImage(
          image,
          context,
          onError: _report,
        ).timeout(widget.startTimeout, onTimeout: () {});
        _hold(duration);
      case WidgetSplash(:final duration):
        _hold(duration);
    }
    // The network has its turn when the picture is up.
    await _campaign.refresh();
    if (splash is NetworkSplash) {
      final video = _campaign.manifest?.video ?? toSave ?? _bundled(splash);
      if (video != null) {
        try {
          await _store.saveVideo(video, maxBytes: splash.maxBytes);
        } catch (e, s) {
          reportSplashError(widget.events.onError, e, s);
        }
      }
    }
  }

  void _report(Object error, StackTrace? stack) => reportSplashError(
    widget.events.onError,
    error,
    stack ?? StackTrace.current,
  );

  SplashVideo? _bundled(NetworkSplash splash) {
    try {
      return SplashVideo.fromJson({
        'url': splash.url,
        if (splash.sha256 != null) 'sha256': splash.sha256,
      });
    } on FormatException catch (e, s) {
      _report(e, s);
      return null;
    }
  }

  /// Plays the video, or falls back. Returns the address that was wanted.
  Future<SplashVideo?> _startVideo(VideoSplash splash) async {
    final options = VideoPlayerOptions(mixWithOthers: true);
    SplashVideo? wanted;
    File? saved;
    VideoPlayerController? video;
    try {
      switch (splash) {
        case AssetSplash(:final path, :final package):
          video = VideoPlayerController.asset(
            path,
            package: package,
            videoPlayerOptions: options,
          );
        case FileSplash(:final file):
          video = VideoPlayerController.file(file, videoPlayerOptions: options);
        case NetworkSplash():
          wanted = _campaign.manifest?.video ?? _bundled(splash);
          if (wanted == null) break;
          saved = (await _store.savedVideo(wanted))?.file;
          video = saved != null
              ? VideoPlayerController.file(saved, videoPlayerOptions: options)
              : VideoPlayerController.networkUrl(
                  wanted.url,
                  videoPlayerOptions: options,
                );
      }
      if (video != null) {
        await video.initialize().timeout(widget.startTimeout);
        await video.setVolume(widget.muted ? 0 : 1);
      }
    } catch (e, s) {
      _report(e, s);
      // Not awaited: a player that hangs may never finish closing.
      unawaited(video?.dispose());
      video = null;
      // A damaged file must not fail again on every start.
      if (saved != null && e is! TimeoutException) {
        await _store.dropVideo(saved);
      }
    }
    // The user may have skipped while it was loading.
    if (!mounted || _leaving) {
      unawaited(video?.dispose());
      return wanted;
    }
    if (video == null) {
      // With nothing to show, the app is the best thing to show.
      final empty = splash.poster == null && _campaign.active == null;
      _hold(empty ? Duration.zero : const Duration(milliseconds: 2500));
      return wanted;
    }
    _video = video..addListener(_onVideo);
    _show();
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused) {
      await _play(video);
    }
    return wanted;
  }

  Future<void> _play(VideoPlayerController video) async {
    await video.play();
    if (!mounted) return;
    // A player that hangs without an error must not hold the app.
    final left = video.value.duration - video.value.position;
    _end?.cancel();
    _end = Timer(left + const Duration(seconds: 4), _done);
  }

  void _onVideo() {
    final value = _video!.value;
    if (value.hasError) {
      _report(
        StateError('Video: ${value.errorDescription}'),
        StackTrace.current,
      );
    }
    if (value.isCompleted || value.hasError) _done();
  }

  void _hold(Duration time) {
    if (!mounted || _leaving) return;
    _show();
    _end = Timer(time, _done);
  }

  void _show() {
    if (_shown) return;
    setState(() => _shown = true);
    _releaseFirstFrame();
  }

  void _releaseFirstFrame() {
    if (!_holdsFirstFrame) return;
    _holdsFirstFrame = false;
    WidgetsBinding.instance.allowFirstFrame();
  }

  void _done() {
    if (_played || !mounted) return;
    _played = true;
    _end?.cancel();
    _end = _ready ? null : Timer(widget.readyTimeout, _leave);
    _leaveIfDone();
  }

  void _leaveIfDone() {
    if (_played && _ready) _leave();
  }

  void _leave() {
    if (_leaving || !mounted) return;
    _leaving = true;
    _end?.cancel();
    // whenComplete would also run after a dispose; orCancel does not.
    unawaited(
      _out.forward().orCancel.then<void>((_) {
        if (!mounted) return;
        setState(() => _gone = true);
        _releaseFirstFrame();
        final video = _video?..removeListener(_onVideo);
        _video = null;
        unawaited(video?.dispose());
        widget.onFinished?.call();
      }, onError: (Object _) {}),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final video = _video;
    if (video == null || _played) return;
    if (state == AppLifecycleState.paused) {
      _end?.cancel();
      unawaited(video.pause());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_play(video));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _releaseFirstFrame();
    _end?.cancel();
    _video?.removeListener(_onVideo);
    unawaited(_video?.dispose());
    _out.dispose();
    _campaign.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    // Above MaterialApp nothing sets a direction yet.
    alignment: Alignment.topLeft,
    children: [
      ExcludeFocus(
        excluding: !_gone,
        child: KeyedSubtree(key: _app, child: widget.child),
      ),
      if (!_gone)
        BlockSemantics(child: withDirection(context, _buildSplash(context))),
    ],
  );

  Widget _buildSplash(BuildContext context) {
    final arabic =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar';
    return FadeTransition(
      opacity: ReverseAnimation(_out),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        child: Semantics(
          button: widget.allowSkip,
          label: widget.allowSkip
              ? widget.skipLabel ?? (arabic ? 'تخطي المقدمة' : 'Skip intro')
              : null,
          onTap: widget.allowSkip ? _done : null,
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.allowSkip ? _done : null,
            child: ColoredBox(
              color: widget.splash.background,
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.topLeft,
                children: [
                  if (_shown) ...[
                    _buildBase(),
                    EventLayer(campaign: _campaign, onLight: _light),
                    if (widget.allowSkip && widget.skipLabel != null)
                      _SkipHint(widget.skipLabel!),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBase() {
    final splash = widget.splash;
    return switch (splash) {
      VideoSplash(:final fit, :final poster) => switch (_video) {
        final video? => ClipRect(
          child: FittedBox(
            fit: fit,
            child: SizedBox.fromSize(
              size: video.value.size,
              child: VideoPlayer(video),
            ),
          ),
        ),
        null when poster != null => _picture(poster, fit),
        null => const SizedBox.expand(),
      },
      ImageSplash(:final image, :final width, :final fit) =>
        width == null
            ? _picture(image, fit)
            : Center(
                child: SizedBox(
                  width: width,
                  child: _picture(image, BoxFit.contain),
                ),
              ),
      WidgetSplash(:final child) => child,
    };
  }

  // A missing picture was reported while loading; the background is enough.
  Widget _picture(ImageProvider image, BoxFit fit) => Image(
    image: image,
    fit: fit,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}

class _SkipHint extends StatelessWidget {
  const _SkipHint(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: Padding(
      padding: EdgeInsets.only(
        bottom: (MediaQuery.maybeViewPaddingOf(context)?.bottom ?? 0) + 14,
      ),
      // The event may put snow or grass behind the text.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x59000000),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(
            label,
            textDirection: RegExp('[\u0590-\u08FF]').hasMatch(label)
                ? TextDirection.rtl
                : TextDirection.ltr,
            style: const TextStyle(
              inherit: false,
              fontSize: 13,
              color: Color(0xF2FFFFFF),
            ),
          ),
        ),
      ),
    ),
  );
}
