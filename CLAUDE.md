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

**Current Status:** repo set up December 2026. There is no Xcode project yet. The objectives and
scope haven't been agreed, so don't start on features or assume any before the owner has.

## Tech Stack

Not decided. The house defaults are in the studio's
[`APP_LIFECYCLE.md`](https://github.com/ImerTek/studio/blob/main/APP_LIFECYCLE.md#starting-an-app).
[ImerTek/scan](https://github.com/ImerTek/scan) is the existing app to compare against; its
minimum iOS version is newer than the house default, so ask which one Tuna should follow.

## Testing

The owner runs the tests. Claude may compile with `xcodebuild build` but not run tests, unless the
owner changes this section to authorize it.

## Git Workflow

Branch `main`; feature branches `claude/<description>`. Imperative commit messages ending with the
Co-Authored-By line. Clean build with zero warnings before a PR.
