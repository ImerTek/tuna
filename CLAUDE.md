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

**Current Status:** the app hears a plucked string, names it and shows how to tune it with a pool of
water that sinks, rises or lies flat. The owner has tried it with a real guitar and it
works; heat, battery use and VoiceOver on a real iPhone haven't been checked. What's decided and what's still open is in [`docs/OBJECTIVES.md`](docs/OBJECTIVES.md);
read it before starting work. Follow [`docs/DESIGN.md`](docs/DESIGN.md) when changing the screen, and
never fall back on a needle. Not built yet: noticing a noisy room, VoiceOver announcements, other
tunings and an app icon (so `ASSETCATALOG_COMPILER_APPICON_NAME` is unset).

## Tech Stack

- **Xcode:** 27.3. The project is in Xcode 27's text format, `Tuna.xcodeproj/project.xcproj`. It can
  be edited by hand while Xcode is closed.
- **iOS Target:** 27.0, iPhone only, the same as [ImerTek/scan](https://github.com/ImerTek/scan).
  Use new APIs freely, with no `#available` checks.
- **Swift:** 5.0 language mode, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` in the app target. The
  test targets don't have it, so mark test suites that touch app types `@MainActor`.
- SwiftUI, Metal and AVFAudio. No dependencies.
- Building needs Xcode's Metal Toolchain, a separate download:
  `xcodebuild -downloadComponent MetalToolchain`.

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

## How it draws the water

`Guidance` and `Listener.cents` → `Water` → `PoolView` → `Pool.metal`

- `Water`, in TunaCore, turns the guidance into a `WaterLook` (height, chop, colour, rim light) and
  eases towards it. It also keeps the spin and the ripple. All the numbers for motion are there.
- `Pool.metal` draws one frame. It follows a line from the eye through each pixel to the water's
  surface, so it's the costly part. The palette is at the top.
- `PoolView` stops drawing whenever `Water.isStill`, and otherwise draws up to 60 times a second.
- `TunerView` lays out the pool and the words; `InstructionView` has the words, the two string
  buttons and the microphone messages.

## Seeing each state without a guitar

Launch a Debug build with `-samplePluck` and one of these. A list plays in order, two seconds each,
and the last item repeats.

| Value | Shows |
| --- | --- |
| `silence` | Nothing heard yet |
| `104`, `116` | A too low, A too high |
| `65`, `392` | Low E far too low, high E far too high |
| `110.2` | Almost there |
| `110` | In tune |
| `130.8` | Unsure: A or D |
| `104,silence` | Faded |
| `102,106,109,110` | A string being tuned |
| `denied`, `busy` | The microphone messages |

Add `-viewingAngle 25` to set the tilt.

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
