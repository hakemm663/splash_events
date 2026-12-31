## 0.1.1

- README: how to switch events live without a server, from a branch of a public
  GitHub repo. The code is the same as in 0.1.0.
- First version published by GitHub Actions, from a tag.

## 0.1.0

First release.

- Six events drawn in code: Christmas, New Year, Ramadan, Eid al-Fitr,
  Eid al-Adha and Easter. Custom events with any widget.
- `SplashEvents` plays a remote video, a bundled video, an image or a widget,
  then shows the app. `SplashEventOverlay` adds an event to an existing intro.
- Events never change the colour of the splash. `opacity` makes them softer.
- `splash_events.json` switches events and videos live, with start and end dates.
- The last good manifest and video are kept for starts without internet.
- `dart run splash_events` sets up a project, and starts, plans, ends and
  publishes events.
