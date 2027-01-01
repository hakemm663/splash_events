<p align="center">
  <img src="https://raw.githubusercontent.com/hakemm663/splash_events/main/doc/banner.png" alt="splash_events: one terminal command puts Christmas or Ramadan over the splash of an app, another one brings the plain splash back" width="100%">
</p>

<p align="center">
  <a href="https://pub.dev/packages/splash_events"><img src="https://img.shields.io/pub/v/splash_events?label=pub.dev&color=0175C2&logo=dart" alt="pub version"></a>
  <a href="https://pub.dev/packages/splash_events/score"><img src="https://img.shields.io/pub/points/splash_events?label=points&color=0175C2" alt="pub points"></a>
  <a href="https://github.com/hakemm663/splash_events/actions/workflows/ci.yml"><img src="https://github.com/hakemm663/splash_events/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/hakemm663/splash_events/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-BSD--3--Clause-blue" alt="License: BSD-3-Clause"></a>
</p>

<p align="center">
  <b>Christmas, Ramadan or Eid over your Flutter splash,<br>switched on and off without a new release.</b>
</p>

<p align="center">
  <a href="#events">Events</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#switch-events-live">Switch events live</a> ·
  <a href="#safety">Safety</a> ·
  <a href="#limits">Limits</a> ·
  <a href="#how-it-is-tested">How it is tested</a>
</p>

---

Your intro stays as it is. The package draws the event over it, for a video from
your server, a video in the app, an image, or an intro you built yourself. When
the event ends, the plain intro is back.

- **No designer and no new video.** Six events are ready.
- **No asset licenses.** Every event is drawn in Dart code. The package contains
  no images, no Lottie files and no fonts.
- **Live.** One command in the terminal changes the splash of the apps that are
  already installed.
- **Never in the way.** Offline, a broken video or a server that is down: the app
  opens anyway.

## Events

<p align="center">
  <img src="https://raw.githubusercontent.com/hakemm663/splash_events/main/doc/events.png" alt="Six phones with the Christmas, New Year, Ramadan, Eid al-Fitr, Eid al-Adha and Easter events" width="100%">
</p>

| Name | Shows |
|---|---|
| `christmas` | Snow, a lit tree, a snowman, gifts, a string of lights, a hat on your logo |
| `new_year` | Fireworks, confetti, a city at night |
| `ramadan` | Swinging lanterns, a crescent, a mosque, the iftar cannon |
| `eid_al_fitr` | An ornate crescent, fireworks, lanterns |
| `eid_al_adha` | Sheep, a crescent, a mosque, lanterns |
| `easter` | Painted eggs, flowers, butterflies |

## Quick start

```sh
flutter pub add splash_events
dart run splash_events init --video assets/intro.mp4
```

`init` writes `lib/splash_events_setup.dart` and tells you what is left to do. It
does not change your other files. The last step is one line in `lib/main.dart`:

```dart
import 'splash_events_setup.dart';

void main() => runApp(withSplashEvents(const MyApp()));
```

What does your app show today?

| Your splash | Command |
|---|---|
| A video on your server | `init --video https://example.com/intro.mp4` |
| A video in the app | `init --video assets/intro.mp4` |
| An image | `init --image assets/splash.png` |
| Only `flutter_native_splash` | `init` (it finds the image and the colour) |
| An intro widget of your own | `init --existing` |

## Switch events live

The app reads a small file, `splash_events.json`, from an https address you
choose: your server, a storage bucket, GitHub Pages. No account and no Firebase.

Set it up once, **and release the app once with it**:

```sh
dart run splash_events init --existing \
  --manifest-url https://example.com/splash_events.json \
  --publish-to https://api.example.com/splash_events.json
```

From then on, no release is needed:

```sh
dart run splash_events event christmas --live      # on
dart run splash_events end --live                  # off, the plain intro is back
```

Or plan the year. Events start and end on their own, by the day on the user's
phone, even without internet:

```sh
dart run splash_events event ramadan --from 2027-02-08 --until 2027-03-09
dart run splash_events event eid_al_fitr --from 2027-03-10 --until 2027-03-13
dart run splash_events publish
```

These dates are examples. Ramadan, Eid and Easter move every year and differ by
country, so the package never guesses them.

`--publish-to` takes one of these:

- an https address. The file is sent with `PUT`, and with
  `Authorization: Bearer $SPLASH_EVENTS_TOKEN` when that variable is set. The
  token is never written to a file.
- `git`. Commits only `splash_events.json` and pushes the current branch.

Or leave it out, and upload the file yourself.

<details>
<summary><b>No server? A branch of your public GitHub repo is enough</b></summary>

Keep the file on a branch of its own, so switching an event never touches the
code of your app. In a new empty folder, add this `pubspec.yaml`:

```yaml
name: my_app_splash
publish_to: none
environment:
  sdk: ^3.12.0
dependencies:
  flutter:
    sdk: flutter
  splash_events: ^0.1.0
```

Then, with your own repo in the two addresses:

```sh
git init -b splash-live
git remote add origin https://github.com/you/your_app.git
echo ".dart_tool/" > .gitignore
flutter pub get
dart run splash_events init --existing --publish-to git \
  --manifest-url https://raw.githubusercontent.com/you/your_app/splash-live/splash_events.json
git add . && git commit -m "Start" && git push -u origin splash-live
```

Give your app the same address as its manifest URL and release it once. From
then on, run `event` and `end` with `--live` in this folder. Never merge this
branch. GitHub caches the file for a few minutes. In a private repo the address
does not work, because phones cannot sign in.

</details>

**When do users see it?** On their next start with internet. The splash uses the
saved file at once and asks for a new one behind it. When the answer comes while
the splash is still up, the event fades in right then. A cache in front of your
file can delay it.

<details>
<summary><b>All commands and the format of the file</b></summary>

| Command | What it does |
|---|---|
| `init` | Looks at the project and writes the setup |
| `event <name> [--from] [--until] [--greeting-en] [--greeting-ar]` | Starts an event today, or plans it |
| `end [name]` | Ends the running event, or removes one by name |
| `status` | Shows what is running and what is planned |
| `list` | Shows the events in the package |
| `video <https-url>` | Downloads and checks another video and uses it; `video none` goes back |
| `publish` | Sends the file, then checks that the address has it |

Add `--live` to `event`, `end` and `video` to publish at once.

```json
{
  "version": 1,
  "enabled": true,
  "events": [
    { "event": "christmas", "from": "2026-12-20", "until": "2027-01-07" },
    { "event": "new_year", "from": "2026-12-31", "until": "2027-01-01",
      "greeting": { "en": "Hello 2027", "ar": "أهلا ٢٠٢٧" } }
  ],
  "video": { "url": "https://example.com/new.mp4", "sha256": "..." }
}
```

When two events overlap, the one that started last wins. Once a file has been
downloaded, it decides alone, and `event` and `schedule` in the app are not used
any more. `video` only replaces the video of a `Splash.network`.

</details>

## Fit it to your app

### Your brand stays

An event only adds drawings. It never colours, blurs or covers your background,
and a test checks that for every event. The scenery keeps to the top and the
bottom; the middle belongs to your logo.

- `opacity: 0.5` makes the event softer, for a quiet hint.
- On a light splash, snow and stars are drawn darker so that they can be seen.
  This follows the `background` colour, or set `onLight`.
- `logoSize: Size(230, 80)` puts the Christmas hat on a wide wordmark too.

### Your own event

Any widget works, also a Lottie file you have a license for:

```dart
const founders = SplashEvent.custom(
  'founders_day',
  builder: buildFounders, // Widget Function(BuildContext, ValueListenable<double> seconds)
  greeting: {'en': 'Ten years of us'},
);

EventConfig(customEvents: [founders], manifestUrl: '...')
```

Then `dart run splash_events event founders_day --live` starts it. The app must
have been released with it, because no code is ever downloaded.

## In code

Around the whole app, when the package plays the intro:

```dart
runApp(
  SplashEvents(
    splash: const Splash.network(
      'https://example.com/intro.mp4',
      poster: AssetImage('assets/splash.png'),
      background: Color(0xFF04070C),
    ),
    events: const EventConfig(
      event: SplashEvent.christmas, // before the first download
      manifestUrl: 'https://example.com/splash_events.json',
      logoSize: Size(96, 96), // puts the hat on a logo in the middle
      showGreeting: true,
    ),
    ready: restoreSession(), // the last picture stays until this is done
    skipLabel: 'Tap to skip',
    child: const MyApp(),
  ),
);
```

Around your own intro, when you already have one. Its taps, timing and routing
stay as they are:

```dart
SplashEventOverlay(
  events: const EventConfig(manifestUrl: 'https://example.com/splash_events.json'),
  child: MyIntro(),
)
```

## The same intro as your website

When the website plays a video file, use its address in `Splash.network`: site
and app then share one file.

Many websites draw their intro with CSS instead, so there is no file. The
repository has a tool that turns such an intro into an MP4, frame by frame
(needs a Mac, Node 22 and Chrome):

```sh
node tool/record_web_intro.mjs https://example.com '.intro' 4.4 frames
swift tool/encode_video.swift frames intro.mp4
```

Only record a website that is yours.

## Android 12, older Android, and iOS

No system lets an app replace its launch screen with a video. Android 12 and
newer shows an icon on a colour, older Android a drawable, iOS a storyboard. So
keep the launch screen you have, for example from
[`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash). The
package keeps it up until the first picture of your intro is ready, and then
takes over without an empty frame. Give both the same background colour.

The event starts at that moment, not on the launch screen itself.

If you call `FlutterNativeSplash.preserve()`, keep your call to `remove()`.

| | |
|---|---|
| Android | 7.0 (API 24) and newer |
| iOS | What your Flutter version supports |
| Flutter | 3.44 and newer |

A remote video or manifest needs the `INTERNET` permission in
`android/app/src/main/AndroidManifest.xml`. Debug builds have it on their own and
release builds do not. `init` tells you when it is missing.

Use H.264 in an MP4 file: every phone plays it. Below 5 MB is best.

## Safety

- The app never waits for the network: the video has 3 seconds to start, and
  `ready` has 10. Both can be changed.
- Only https, also after redirects. Files are cut off at a maximum size.
- A new video replaces the old one only when it is complete, really is a video,
  and has the right SHA-256 if you gave one. `splash_events video` adds it.
- A file that cannot be read never replaces the last good one.
- The file holds names, dates and texts. No code is downloaded.
- Nothing is collected or sent about your users.
- Errors go to `onError`, and to the console in debug builds.

## Accessibility

With reduced motion on, the video does not play and the event stands still.
Screen readers find one "Skip intro" button. The sound is off unless you turn it
on. Fireworks stay below three flashes a second. Greetings follow the language
of the phone, English and Arabic are included, and you can add others.

## Limits

- A network video streams on the very first start. On a slow connection the
  poster is shown instead, and the saved video plays the next time.
- The dates use the clock of the phone.
- Android 7.0 does not trust Let's Encrypt certificates, which GitHub and many
  other hosts use. There the poster is shown and the bundled event plays. Android
  7.1.1 and newer are fine.
- Android and iOS only.

## How it is tested

Every pull request runs unit, widget and command line tests on Linux, macOS and
Windows with the oldest and the newest Flutter. Then the example plays real
videos on emulators with Android 7, 11, 12 and 15 and on an iPhone simulator.
The emulators from Android 11 on draw with Skia, because the emulator crashes when
Impeller draws a video without a graphics card.
See the [latest runs](https://github.com/hakemm663/splash_events/actions/workflows/ci.yml).

## License

[BSD-3-Clause](LICENSE). Free for private and commercial apps. The drawings are
original work and part of the code, so the same license covers them.

Found a problem or want another holiday?
[Open an issue](https://github.com/hakemm663/splash_events/issues), or read
[how to contribute](https://github.com/hakemm663/splash_events/blob/main/CONTRIBUTING.md).
