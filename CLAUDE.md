# Tuna - Development Guide

**A free guitar tuner for iPhone from ImerTek**

## Project Overview

Tuna helps a guitarist who can't tune by ear get their guitar in tune. It replaces the free tuners
that bury the job under ads, misleading buttons and endless scrolling. Its owner is its first user,
and it will be given away free.

Studio rules live in [ImerTek/studio](https://github.com/ImerTek/studio). `PRINCIPLES.md` there is
binding: no ads, accounts, tracking or analytics; everything stays on the device and works
offline; one job, no upsells. Anything that would change the App Store privacy label ("Data Not
Collected") needs the owner's decision first.

**Current Status:** the app hears a plucked string, names it and says how to tune it, on a bare test
screen (`ListeningView`). The owner has tried it with a real guitar and it works. What's decided and
what's still open is in [`docs/OBJECTIVES.md`](docs/OBJECTIVES.md); read it before starting work.
How the app shows the way to the right pitch is settled but not built: a pool of water that sinks,
rises or lies flat. Follow [`docs/DESIGN.md`](docs/DESIGN.md) when building it, don't take the test
screen as a design, and never fall back on a needle. There's no app icon yet, so
`ASSETCATALOG_COMPILER_APPICON_NAME` is unset.

## Tech Stack

- **Xcode:** 27.3. The project is in Xcode 27's text format, `Tuna.xcodeproj/project.xcproj`. It can
  be edited by hand while Xcode is closed.
- **iOS Target:** 27.0, iPhone only, the same as [ImerTek/scan](https://github.com/ImerTek/scan).
  Use new APIs freely, with no `#available` checks.
- **Swift:** 5.0 language mode, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` in the app target. The
  test targets don't have it, so mark test suites that touch app types `@MainActor`.
- SwiftUI and AVFAudio. No dependencies.

## How it hears a string

`Microphone` → `Listener` → `PitchTracker` → `PitchDetector` → `StringFollower` → `StringGuide`

- `Packages/TunaCore` holds the last four. It imports Foundation only, builds in Swift 6 mode, and
  stays at iOS 18 / macOS 15 so its tests run without a simulator.
- `PitchDetector` uses the YIN method on 85 ms of sound. `PitchTracker` wants three readings in a
  row to agree before it reports a pitch.
- `Tuning.match(for:)` judges one pitch on its own. `StringFollower` builds on it to keep to a known
  string while the pitch moves gradually.
- `StringMatch` is `.unsure`, with both likely strings, when the next string is nearly as likely.
  `Listener.choose(_:)` passes in the player's answer.
- `StringGuide` turns matches into `Guidance`: the words, and whether they've faded. Its numbers are in
  `Guidance.swift`. The caller passes in the time; `Listener` counts seconds of sound received, so
  tests don't wait.
- `Microphone` ends its feed on an interruption or a change of microphone, and `Listener` reopens
  it. Sound stays in memory and is never stored.
- Launch a Debug build with `-samplePluck 110` to play it an invented string at 110 Hz, or
  `-samplePluck 130.8` for one it has to ask about.

## Testing

**Claude is authorized to build and run the automated tests in this project.** This overrides the
global "the user runs tests" default. Run them after code changes, and report failures with their
output. The owner does the testing that needs a real guitar.

- **TunaCore:** `cd Packages/TunaCore && swift test`
- **App:** `xcodebuild test -project Tuna.xcodeproj -scheme Tuna -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0' -parallel-testing-enabled NO`.
  Use one simulator at a time: booting several at once overloads the Mac and the runs hang.

## Git Workflow

Branch `main`; feature branches `claude/<description>`. Imperative commit messages ending with the
Co-Authored-By line. Clean build with zero warnings before a PR.
