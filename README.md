# Nocturne

Menu bar app for macOS that dims the built-in screen below its system minimum, for watching videos at night.

One slider: the upper part drives the native brightness, the lower part keeps it at minimum and dims further by scaling the display gamma table. Quitting the app restores the normal gamma.

## Build

Requires the Xcode Command Line Tools (no Xcode app needed).

```bash
swift build                # debug build, to check compilation
./scripts/build-app.sh     # builds build.noindex/Nocturne.app
open build.noindex/Nocturne.app
./scripts/build-app.sh --install   # builds, replaces /Applications/Nocturne.app and launches it
```

The app icon is drawn in code: edit `scripts/make-icon.swift`, then run `swift scripts/make-icon.swift` to regenerate `Resources/AppIcon.icns`.

## Notes

- Native brightness uses the private `DisplayServices` framework, loaded at runtime. If it disappears, the whole slider falls back to gamma dimming.
- HDR video may partly bypass gamma dimming.

## License

MIT, see `LICENSE`.
