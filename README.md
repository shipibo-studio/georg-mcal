<p align="center"><img src="docs/assets/icon.svg" width="112" alt="Georg mcal"></p>

# Georg mcal

A small calendar for the macOS menu bar: whether you have meetings left today, when the
next one starts, and a month to check dates. It belongs to the georg family.

<p align="center"><img src="docs/assets/screenshot.png" width="364" alt="The Georg mcal window in dark mode: December 2026 with marks on the days that have meetings, two meetings today, one with a Join button, and Open Calendar at the bottom"></p>

- **The icon tells you.** A plain calendar means the day is clear; with a clock, there are
  meetings left. It turns amber with the minutes to go when one is close, and red when it
  starts.
- **Today's meetings**, with a *Join* button for video calls. Click one to open it in
  Calendar.
- **The month**, with a mark on the days that have meetings. Click a day to open Calendar
  there. `←` and `→` change the month, `T` returns to today, `Esc` closes.
- **Options** on right click, or on the gear: how early to highlight, which calendars to
  show, open at login.

A meeting is a timed event that is neither cancelled nor declined by you. All-day events
are left out.

About 1 MB on disk and 12 MB of memory until you first open it. It never polls: macOS says
when the calendar changes. Light and dark. English, Spanish and Portuguese.

## Privacy

Georg mcal reads your calendars and never writes to them. It runs in Apple's sandbox
**without network access**, so it has no connection of its own to send them anywhere.

macOS asks for two permissions:

| Permission | When | Without it |
| --- | --- | --- |
| Calendars (full access) | First launch | There is nothing to show. macOS has no read-only level, so it says "full" |
| Control Calendar | First click on a day | Calendar opens, but on the day it was last showing |

## Install

Download the `.dmg` of the [latest release](https://github.com/shipibo-studio/georg-mcal/releases/latest),
open it and drag Georg mcal to Applications. It needs macOS 14 or later on Apple silicon.
The app is signed with a Developer ID and notarized by Apple. It has no network access, so
it cannot look for updates: they are published on the releases page.

## Build

Requirements: macOS 14 or later on Apple silicon, Xcode and
[XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
make run        # build and open
make install    # build and copy to /Applications
make demo       # invented meetings, no permission needed
make test       # unit tests
make release    # Developer ID, notarized disk image
```

Everyday builds are signed ad hoc, so macOS may ask for the permissions again after a
rebuild. A `make release` build keeps them.

## The icon does not appear

It starts beside the system icons. If an app that hides menu bar items (Hidden Bar,
Bartender, Ice) folds it away, expand that app and drag the icon with `⌘` to the visible
side. Opening Georg mcal again from Finder or Spotlight always shows its window.

## Documentation

[`AGENTS.md`](AGENTS.md) for the rules and decisions, [`CHANGELOG.md`](CHANGELOG.md) and
[`CREDITS.md`](CREDITS.md).

## Contributing

Issues and pull requests are welcome. Read [`CONTRIBUTING.md`](CONTRIBUTING.md) first, and
follow the [Code of Conduct](CODE_OF_CONDUCT.md). The app is minimal on purpose, so open an
issue before writing a feature.

| For | Where |
| --- | --- |
| Bugs and feature proposals | [Issues](https://github.com/shipibo-studio/georg-mcal/issues/new/choose) |
| Security vulnerabilities (never in public) | [Private advisory](https://github.com/shipibo-studio/georg-mcal/security/advisories/new) or **security@dasgeorg.cc** |
| Code of conduct reports | **oi@dasgeorg.cc** |
| Anything else | **support@dasgeorg.cc** |

Inspired by [Dato](https://sindresorhus.com/dato), which does much more. Georg mcal is not
affiliated with it.

## License

[MIT](LICENSE) © 2026 Shipibo Studio. The bundled Geist fonts are under the
[SIL Open Font License](Sources/Resources/Fonts/Geist-OFL.txt). The Georg name and logo
identify the family's own products: give a modified version you distribute a name and icon of
its own. Apple, macOS and Calendar are trademarks of Apple Inc.
