# AGENTS.md

Instructions for AI coding agents working in this repository.

## Project

**Georg mcal** is a native macOS menu bar calendar (AppKit shell, SwiftUI popover, macOS
14+, Apple silicon): an icon that says whether there are meetings left today and changes
colour when one is close, today's meetings, and a month whose days open Calendar. It is a
minimal take on [Dato](https://sindresorhus.com/dato), which is design reference only.

- **Name:** Georg mcal, lowercase descriptor, as every family product.
- **Bundle id:** `cc.dasgeorg.calendar`, not `.mcal`: that one was tied to another app's menu
  bar permission before the first release (see Build and test). Never change it again:
  macOS ties the calendar permission, the login item and the settings to it. **App file:** `Georg mcal.app`. **Target, scheme
  and module:** `GeorgMcal`.
- **Status:** released (0.1.0). `make release` builds the disk image (Developer ID of team
  `34BRMF8X9A`, notarized and stapled); publishing it is a separate step that needs the
  user's explicit go-ahead. Everyday builds are ad-hoc.
- **Public repository (MIT).** Everything committed here is public: no secrets, no personal
  data or real meetings, no local paths, and nothing copied from the family's private
  repositories beyond the design tokens and the icon. Local notes go in `rscs/`, which git
  ignores.
- **Scope: minimal on purpose.** Low memory, low weight and no idle work come before
  features. No event editing, reminders, time zones, widgets or notifications.

## Related repositories

Expected local layout: sibling directories under the same parent folder.

| Repository | Local path | Relationship |
| --- | --- | --- |
| georg-port (private) | `../georg-port` | The base of this repository: build, tools, token layer and conventions. A fix to a shared tool belongs in both |
| georg-ds (private) | `../georg-ds` | Design system. Tokens from a pinned release; native rules in `docs/native.md` |
| georg-use (private) | `../georg-use` | The family's other menu bar app; writes the shared theme and accent this one reads |

## Build and test

```sh
make build | make test | make run
make demo                 # debug build with invented meetings, no permissions
```

After any visual change, render the popover (light and dark) and the menu bar images to PNG
and look at them. The folder is printed to the file:

```sh
make build CONFIG=Debug
rm -f /tmp/mcal-snapshots.txt && open -n -W --stdout /tmp/mcal-snapshots.txt \
    "build/DerivedData/Build/Products/Debug/Georg mcal.app" --args --demo --snapshots
```

**Never run the executable inside the bundle directly: always use `open`.** macOS assigns a
menu bar item to the app that started the process. Run from a terminal or an agent, it
belongs to that app; if that one is not allowed in *System Settings → Menu Bar*, the icon is
blocked, and it stays blocked for that bundle id however it is opened later. Debug builds
have their own id (`cc.dasgeorg.calendar.debug`) to protect the real one.

## Performance rules

1. **Nothing polls.** The calendar is read on `EKEventStoreChanged`, when the day, clock or
   time zone changes, and when the popover opens.
2. **One timer, one shot,** set for the next moment the icon must change
   (`MeetingIndicator.evaluate`). None at all on a free day.
3. **The popover exists only while it is open.** Views, month data and fonts load when it
   opens; the views and data are dropped when it closes.
4. **No SwiftUI views before the popover opens.** That is why the app is an
   `NSApplicationDelegate` and not a SwiftUI `App`: 12 MB instead of 30.
5. No third-party dependencies. Only the font files in use are bundled.

## Security rules

- Every feature or fix gets a security and good-practice review (organization rule).
- **Never add a network entitlement.** Sandbox without network is what makes "nothing
  leaves this Mac" true. An update check would need another design.
- **Read only.** Nothing here saves, edits or removes an event.
- **Invitations are untrusted input:** anyone can send one. Titles go through
  `UntrustedText` and `Text(verbatim:)`; *Join* only opens `https` links to the services
  and paths in `VideoCallLink`. Never open any other URL found in an event.
- Automation is limited to Calendar's `com.apple.iCal.UI` group, which cannot read or
  change events.
- Do not log titles, attendees or links.
- Do not commit secrets, environment files, keys or certificates.

## Design

- Tokens come from the `tokens.json` of the georg-ds release pinned as `GEORG_DS` in the
  `Makefile`. `make tokens` regenerates `GeorgTokens+Generated.swift`; never edit it. It needs
  access to georg-ds; building does not, because the result is committed.
- Theme and accent are the family's (`cc.dasgeorg.shared`), read when the popover opens and
  never written here.
- Every pair of colours drawn has a line in `Tests/ContrastTests.swift` (WCAG AA).
- **The app icon is incubated here.** Every georg-ds accent is taken, so the square uses a
  proposed one, teal: `#006e78` light, `#2bb5ad` dark. It meets AA on both backgrounds and
  keeps its distance from the other accents and from the state colours. Replace the file
  with georg-ds's own once the accent lands there.
- **Departure from the brand manual:** the menu bar shows a calendar and not the g, because
  the icon itself is the information.

## Decisions worth not undoing

- **Days open through an Apple event, meetings through a link.** Calendar registers no URL
  for a date, only `ical://ekevent/…` for an event. The link needs no permission, so it is
  used wherever it can be.
- **The event is sent as raw codes, not AppleScript,** which would load a whole language
  runtime for one command. The codes are in `sdef /System/Applications/Calendar.app`.
- **Attention states are a solid capsule, not tinted text.** The menu bar takes the colour
  of the wallpaper, and tinted text can disappear on it.
- **The popover has an anchor of its own when the icon is off screen.** Menu bar managers
  push new items thousands of points to the left, and a popover anchored there opened in
  the bottom corner of the screen.
- **The icon asks for its first place** (`firstPosition`). macOS puts a new item at the far
  left, where menu bar managers and the notch hide it.
- **The timer runs on the wall clock** (`wallDeadline`), so a change that passes during
  sleep shows on wake.
- **Days are calendar days, never 24 hours.** In Chile, one day a year starts at 01:00.
- **Hidden calendars are stored, not visible ones,** so a new calendar appears on its own.

## Standards

- Everything in the repository is in English. User-facing text goes through the String
  Catalogs (English, Spanish without voseo, Portuguese).
- Clean Code, [`CONTRIBUTING.md`](CONTRIBUTING.md), Conventional Commits, and a
  `CHANGELOG.md` entry with every change a user would notice.
- Never commit the generated `.xcodeproj`, `build/` or `Sources/Info.plist`.
