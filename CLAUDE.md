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

**Current Status:** repo set up December 2026. There is no Xcode project yet. What's decided and
what's still open is in [`docs/OBJECTIVES.md`](docs/OBJECTIVES.md); read it before starting work.
In particular, how the app shows you're in tune is the owner's separate design project: don't
design or build it, and don't fall back on a needle, until that's settled.

## Tech Stack

- **iOS Target:** 27.0, iPhone only, the same as [ImerTek/scan](https://github.com/ImerTek/scan).
  Use new APIs freely, with no `#available` checks.
- Otherwise the house defaults in the studio's
  [`APP_LIFECYCLE.md`](https://github.com/ImerTek/studio/blob/main/APP_LIFECYCLE.md#starting-an-app)
  apply, including keeping logic with no UI in a Foundation-only local Swift package.

## Testing

**Claude is authorized to build and run the automated tests in this project.** This overrides the
global "the user runs tests" default. Run them after code changes, and report failures with their
output. The owner does the testing that needs a real guitar.

## Git Workflow

Branch `main`; feature branches `claude/<description>`. Imperative commit messages ending with the
Co-Authored-By line. Clean build with zero warnings before a PR.
