# Credits

Third-party assets Georg mcal ships or follows, with their licenses and exact versions.

**Rule:** anything added from outside this repository is recorded here in the same
pull request that adds it, after reviewing its license. Updating a pinned asset means
updating its row: version, commit and checksum.

## Fonts

Bundled in `Sources/Resources/Fonts/` and registered for the app's process only
(`GeorgFonts`); nothing is installed on the reader's system. Each family's license
ships next to its files, as the OFL requires.

| Font | Files | Role | License | Source, pinned |
| --- | --- | --- | --- | --- |
| Geist | `Geist-{Regular,Medium,SemiBold}.ttf` | Interface text | [SIL Open Font License 1.1](Sources/Resources/Fonts/Geist-OFL.txt) | [vercel/geist-font](https://github.com/vercel/geist-font) release **v1.8.1**, `geist-font-v1.8.1.zip` (sha256 `70f42c1452fb6df12ea183e20a65999157354f91d11dac18b4c713e383808ec2`), static TTFs from `geist-font/Geist/ttf` |
| Geist Mono | `GeistMono-Regular.ttf` | Data: times | [SIL Open Font License 1.1](Sources/Resources/Fonts/Geist-OFL.txt) | Same release, `geist-font/GeistMono/ttf` |

Static Geist faces rather than the variable font, so SwiftUI's `.weight()` maps to a
real face without depending on variation-axis support.

## Design system

| Asset | Where | License | Source, pinned |
| --- | --- | --- | --- |
| georg-ds tokens (colors, shadows, glow, radii, type sizes, motion) | `Tools/georg-ds/tokens.json` → `Sources/Design/GeorgTokens+Generated.swift` (`make tokens`) | MIT, same owner | shipibo-studio/georg-ds release **v0.13.0**, `tokens.json` (sha256 `471094ab0d491925e92dd7e4c39463e95c5c340e55710fd0580e5e5d77ff30c0`) |
| georg logo, Georg mcal app icon (**provisional**) | `docs/assets/icon.svg` → `AppIcon.appiconset` (`make icon`) | Same owner; see the note on the name and logo in the [README](README.md#license) | shipibo-studio/georg-ds release **v0.13.0**, `src/brand/port-icon-light.svg` with the square in teal, `#006e78`. To be replaced once georg-ds has that accent |

## Icons

SF Symbols, through SwiftUI's `Image(systemName:)`, under Apple's terms for use in apps
on Apple platforms. georg-ds's rule for native apps: SF Symbols in native UI, Tabler on
the web and in brand pieces, with one concept table for both (`docs/native.md`).

## Reference

[Dato](https://sindresorhus.com/dato) by Sindre Sorhus is the reference for what a menu
bar calendar should do. It is a closed-source app and
design reference only: no code, text or asset was copied. Georg mcal is not affiliated with
it.
