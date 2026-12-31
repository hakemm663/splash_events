import 'dart:io';

import 'package:flutter/widgets.dart';

/// What plays below the event: a video, an image or a widget.
sealed class Splash {
  const Splash({this.background = const Color(0xFF000000)});

  /// A video from the internet.
  ///
  /// The first start streams it and saves it; later starts play the saved file,
  /// also offline. [poster] is shown when it cannot play. When [sha256] is
  /// given, a downloaded file with another hash is refused.
  const factory Splash.network(
    String url, {
    String? sha256,
    ImageProvider? poster,
    BoxFit fit,
    Color background,
    int maxBytes,
  }) = NetworkSplash;

  /// A video in the assets of the app.
  const factory Splash.asset(
    String path, {
    String? package,
    ImageProvider? poster,
    BoxFit fit,
    Color background,
  }) = AssetSplash;

  /// A video file on the phone.
  const factory Splash.file(
    File file, {
    ImageProvider? poster,
    BoxFit fit,
    Color background,
  }) = FileSplash;

  /// A picture, for example the one of `flutter_native_splash`.
  ///
  /// With [width] the picture has the size it has on the system splash, so the
  /// change from one to the other cannot be seen. Without it, it fills the
  /// screen.
  const factory Splash.image(
    ImageProvider image, {
    double? width,
    Duration duration,
    BoxFit fit,
    Color background,
  }) = ImageSplash;

  /// Any widget, shown for [duration].
  const factory Splash.widget(
    Widget child, {
    Duration duration,
    Color background,
  }) = WidgetSplash;

  /// The colour behind it. Use the colour of the system splash.
  final Color background;
}

/// A splash that plays a video.
sealed class VideoSplash extends Splash {
  /// Creates it.
  const VideoSplash({this.poster, this.fit = BoxFit.cover, super.background});

  /// Shown when the video cannot play.
  final ImageProvider? poster;

  /// How the video fills the screen.
  final BoxFit fit;
}

/// See [Splash.network].
final class NetworkSplash extends VideoSplash {
  /// Creates it.
  const NetworkSplash(
    this.url, {
    this.sha256,
    super.poster,
    super.fit,
    super.background,
    this.maxBytes = 30 * 1024 * 1024,
  });

  /// The https address.
  final String url;

  /// The expected hash, or null.
  final String? sha256;

  /// Larger files are not saved.
  final int maxBytes;
}

/// See [Splash.asset].
final class AssetSplash extends VideoSplash {
  /// Creates it.
  const AssetSplash(
    this.path, {
    this.package,
    super.poster,
    super.fit,
    super.background,
  });

  /// The asset key.
  final String path;

  /// The package the asset is in.
  final String? package;
}

/// See [Splash.file].
final class FileSplash extends VideoSplash {
  /// Creates it.
  const FileSplash(this.file, {super.poster, super.fit, super.background});

  /// The file.
  final File file;
}

/// See [Splash.image].
final class ImageSplash extends Splash {
  /// Creates it.
  const ImageSplash(
    this.image, {
    this.width,
    this.duration = const Duration(milliseconds: 2500),
    this.fit = BoxFit.cover,
    super.background,
  });

  /// The picture.
  final ImageProvider image;

  /// Its width in the middle of the screen, or null to fill the screen.
  final double? width;

  /// How long it stays.
  final Duration duration;

  /// How it fills the screen when there is no [width].
  final BoxFit fit;
}

/// See [Splash.widget].
final class WidgetSplash extends Splash {
  /// Creates it.
  const WidgetSplash(
    this.child, {
    this.duration = const Duration(milliseconds: 2500),
    super.background,
  });

  /// The widget.
  final Widget child;

  /// How long it stays.
  final Duration duration;
}
