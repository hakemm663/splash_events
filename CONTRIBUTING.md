# Contributing

1. Branch from `main`, and open the pull request against it.
2. Run the checks below. CI runs them again on Linux, macOS and Windows, and
   plays the example on Android and iOS.
3. A bug fix comes with a test that fails without it.

```sh
dart format .
flutter analyze --fatal-infos
flutter test
tool/banner.sh   # draws doc/banner.png and doc/events.png, needs Chrome
cd example && flutter test integration_test # needs a phone or an emulator
```

## A new event

Add a class to `lib/src/scenes/`, an entry to `SplashEvent.builtIn`, and its
name to `builtInEventIds` and the list in `lib/src/cli.dart`.

- Draw it in code. Pull requests with image or animation files are not merged:
  this is what keeps the package free of asset licenses.
- Leave the middle of the screen to the logo and the name of the app.
- Work everything out from the time. No state, no `Random`, no blur filters.
- No more than three flashes in a second.
- Draw no holy persons, and nothing that makes fun of a religion.

## Release

1. Set the version in `pubspec.yaml` and `CHANGELOG.md`, and merge to `main`.
2. Create a GitHub release with the new tag `v<version>` on `main`.
3. `publish.yml` runs every check again. Approve the `pub.dev` environment in
   the run, and it uploads to pub.dev.
