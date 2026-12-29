# Tuna

A free guitar tuner for iPhone. No ads, no accounts, no tracking. See
[ImerTek's principles](https://github.com/ImerTek/studio/blob/main/PRINCIPLES.md).

**Status:** in early development, and not in the App Store. It can hear a plucked string and name it
on a plain test screen. How it will guide you to the right pitch is designed but not built yet: see
[`docs/DESIGN.md`](docs/DESIGN.md). [`docs/OBJECTIVES.md`](docs/OBJECTIVES.md) has what's decided so
far.

## Building it

You need Xcode 27.3 and an iPhone on iOS 27 or later. Open `Tuna.xcodeproj` and run the `Tuna`
scheme.

`Packages/TunaCore` is a Foundation-only package that works out the pitch and the string. Its tests
run without a simulator:

```bash
cd Packages/TunaCore && swift test
```

## License

MIT. See [LICENSE](LICENSE).
