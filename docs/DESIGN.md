# Tuner App – Design Spec

Source of truth for visual design and UI behavior. Screen images live in `docs/design/`; this file gives the exact values. Where the two disagree, this file wins.

Measurements are in points (pt) for a 390 × 844 pt iPhone screen. Respect safe areas instead of hard-coding top/bottom padding.

---

## 1. Design tokens

### Colors

| Token | Hex | Use |
| --- | --- | --- |
| `background` | `#FDFCFD` | Screen background (Off-white) |
| `ink` | `#0F0F0F` | Primary text, borders, selected fills (Anthracite) |
| `inTune` | `#007A5E` | In-tune state, positive notes, toggle on (Green) |
| `surface` | `#E1DCD7` | Chips, cards, "Added" buttons (Cream) |
| `tickMinor` | `#857B72` | Meter ticks, sheet grabber (Stone, darkened from `#C4B8AB` to reach 3:1, Nov 2026) |
| `offPitchGraphic` | `#E04E26` | Needle and head for flat / sharp (darker Orange); also the flat / sharp status icon |
| `textSecondary` | `#505A5F` | Secondary text, hints, captions |
| `textTertiary` | `#3F474B` | Small labels on Cream cards |
| `inactive` | `#767676` | Inactive page dots, toggle off, dashed borders |
| `inTuneBand` | `#007A5E` at 14% opacity | ±3 cent zone behind the meter |

Text on fills: `background` text on `ink`; `ink` text on `surface`.

State must never rely on color alone: the needle position, status label, and cents text always carry it too.

### Typography

Two families. Standard Apple controls (below) use the **system font** and its text styles. The tuner's own content (note, readouts, meter, strings, chips, hints) uses **Manrope** (Google Fonts, SIL Open Font License). Bundle the Regular (400), Medium (500), and Bold (700) TTFs and register them under `UIAppFonts` in Info.plist.

| Style | Size / weight | Tracking | Use |
| --- | --- | --- | --- |
| `noteDisplay` | 120 / 500 | −0.02em | Note name on the tuner |
| `octave` | 32 / 500 | 0 | Octave digit next to the note |
| `centsValue` | 20 / 700 | 0 | "+0.4 cents" |
| `freqLine` | 15 / 400 | 0 | Frequency readout |
| `hint` | 13–14 / 400 | 0 | Helper text, chip labels |
| `meterLabel` | 12 / 700 | 0.03em | −50 … +50 scale labels |
| `stringNumber` | 11 / 700 | 0.03em | String number on string buttons |

All text supports Dynamic Type, including `noteDisplay`, `octave` and the meter labels.

### Standard controls

Buttons, bars, lists, pickers and other controls are stock SwiftUI / UIKit components with their default shape, size and font (Dec 2026). Don't restyle them; only these choices are ours:

- **Secondary text** in lists and forms is `textSecondary`, not the system grey (below 4.5:1 on grouped backgrounds). The Settings sheet has an opaque background for the same reason.
- **Tint** is `ink` for the whole app, not system blue (blue text on the bordered fill misses 4.5:1). Switches are tinted `inTune`.
- A **prominent** button's label is `background`, so it stays readable in dark mode.
- The **iOS 26+ look** (glass toolbar buttons, subtitle, confirm / close roles) is the reference. iOS 17–18 shows the same controls in that system's style, with "Done" and a `xmark` button.

Custom by design (no standard equivalent): note display, meter, string buttons, instrument chips.

### Spacing, shape, touch

- Spacing scale: 4, 8, 12, 16, 20, 24, 32, 40.
- Screen side margin: 20. Vertical gap between major blocks: 14 on the tuner, 16 elsewhere.
- Custom elements: corner radius **4** and a 1 pt `ink` border on string buttons; chips are fully round. Standard controls keep their own shape.
- Minimum touch target: 44 × 44. Exception: the standard segmented control and stepper are about 32 pt high; we keep Apple's size (it meets WCAG 2.5.8).
- Flat design: no shadows on resting elements.

### Icons

Outline icons, 1.75–2 pt stroke, rounded caps and joins, colored with the surrounding text. SF Symbols equivalents are fine:

| Icon | SF Symbol |
| --- | --- |
| My instruments | `list.bullet` |
| Settings | `slider.horizontal.3` |
| Reference tone | `play.fill` / `stop.fill` |
| Status | `checkmark.circle.fill` / `arrow.up.circle.fill` / `arrow.down.circle.fill` |
| Add | `plus` |

### Motion

- Easing: ease-out, `cubic-bezier(0.2, 0, 0, 1)`.
- Durations: 120 ms for presses, 200 ms for standard UI changes, 360 ms for sheets and larger transitions.
- Needle: animate position continuously (smoothed, about 30 updates/s); never spring or bounce.
- Haptic: one light success haptic when a string first enters the in-tune zone; no repeat until it leaves the zone.

---

## 2. Screens

Navigation: a horizontal pager of **tuner pages**, one per distinct tuning, followed by a fixed **Add instrument** page as the last page. The Library opens as a sheet; My instruments opens as a full-screen modal.

### 2.1 Tuner page

Top to bottom:

1. **Top bar** (navigation bar, inline title)
   - Leading toolbar button: My instruments (`list.bullet`), opens My instruments.
   - Title: page name, e.g. "Guitar". Subtitle: tuning, e.g. "Standard · E A D G B E" (iOS 17–18: a two-line principal item). The tuning menu (milestone 5) is the title menu.
   - Trailing toolbar button: Settings (`slider.horizontal.3`).
2. **Instrument chips** (centered, wrapping, gap 8): one per instrument on this page. Height at least 28 (grows with text size), horizontal padding 12, vertical 4, fully round, `surface` fill, 13 pt regular. Example: "Classical (nylon)", "Steel-string", "Electric".
3. **Reading area** (fills remaining height, centered, gap 14):
   - **Status**: a `Label` in headline style with a filled icon. The icon and text are always both shown.
     - In tune: `checkmark.circle.fill` in `inTune`, "In tune" in `inTuneText`.
     - Flat: `arrow.up.circle.fill` in `offPitchGraphic`, "Flat" in `ink`.
     - Sharp: `arrow.down.circle.fill` in `offPitchGraphic`, "Sharp" in `ink`.
   - **Note**: note letter in `noteDisplay`, octave digit in `octave` (`textSecondary`), top-aligned, digit offset 14 down.
   - **Frequency line** (`freqLine`, `textSecondary`): "82.43 Hz · target 82.41 Hz", two decimals.
   - **Meter** (full width, 72 high):
     - 21 ticks evenly spaced from −50 to +50 cents (every 5 cents), 2 wide, bottom-aligned, radius 1.
     - Tick heights: center 56 (`ink`), ±25 and ±50 at 36 (`tickMinor`), others 20 (`tickMinor`).
     - In-tune band: ±3 cents wide (6% of the width), full height, `inTuneBand`, radius 4.
     - Needle: 4 wide, from 4 below the top to the bottom, radius 2, plus a 16 pt circular head at the top. Color `inTune` when in tune, else `offPitch`. Position = (clamped cents + 50) / 100 of the width; clamp to ±50.
     - Scale labels 8 below the meter: "−50  −25  0  +25  +50" (`meterLabel`, `textSecondary`), spread edge to edge. If they don't fit at large text sizes, show −50, 0, +50, then only −50 and +50.
   - **Cents value** (`centsValue`): "+0.4 cents", "−14.0 cents". One decimal; use a true minus sign (−).
   - **Hint** (14 pt, `textSecondary`, centered):
     - In tune: "Hold steady. You are within ±3 cents."
     - Flat: "Tighten the string to raise the pitch."
     - Sharp: "Loosen the string to lower the pitch."
4. **Strings section** (gap 8)
   - Header row: "Strings" (system headline) left; "2 of 6 in tune" (system subheadline, `textSecondary`) right.
   - 6 equal columns, gap 8. Each string button: height 64, radius 4, 1 pt `ink` border, content centered vertically with gap 4:
     - Note + octave, e.g. "E2" (18 / 700).
     - String number, 6 for the lowest down to 1 (`stringNumber`).
     - Tuned marker: 16 × 3 bar, radius 2, `inTune` when that string is in tune, otherwise transparent (keep the space).
   - Selected: `ink` fill, `background` text. Unselected: `background` fill, `ink` text.
   - Order: lowest string on the left.
5. **Controls row** (gap 8; stacks vertically when it doesn't fit)
   - Segmented `Picker` "Auto | Manual", fills the remaining width.
   - Reference tone: `.bordered` button, large control size, "Ref. tone" with `play.fill`. While playing: `.borderedProminent`, "Stop" with `stop.fill`.
6. **Mode hint** (13 pt, `textSecondary`, centered)
   - Auto: "Auto picks the string closest to what you play."
   - Manual: "Locked to the selected string. Tap another to switch."
7. **Page indicator**: a `UIPageControl`, one dot per tuner page, with a `plus` as the image of the last (Add) page. Current dot `ink`, others `inactive`. Tapping or adjusting it changes the page.

### 2.2 Add instrument page (last pager page)

- Navigation bar: My instruments button leading, title "New page".
- `ContentUnavailableView`, vertically centered:
  - Label "Add an instrument" with `plus`.
  - Description: "Pick one from the library. Instruments with the same tuning share a tuner page, so your swipe stays short."
  - `.borderedProminent` button "Browse instruments", large. Opens the Library sheet.
- "Quick add" (system headline), then wrapping `.bordered` capsule buttons, large, with `plus`: "Ukulele", "Bass (4-string)", "7-string guitar". Tapping one adds that instrument directly.
- Page indicator with the plus as current.

### 2.3 Instrument library (sheet)

- A sheet with the system drag indicator and a `NavigationStack`: title "Instrument library", confirm ("Done") toolbar button.
- Search: `.searchable`, prompt "Guitar, ukulele, bass…", always shown. No results: `ContentUnavailableView` "No instruments match “query”."
- Inset grouped `List`, one `Section` per family: "Guitars", "Other stringed".
- Row: name (body), tuning "E2 A2 D3 G3 B3 E4" and the grouping note (both footnote); trailing `.bordered` button "Add" / "Added". Tapping "Added" removes it.
- Grouping note text (computed live):
  - Added, shares its tuning with other added instruments: "Shares a tuner page with N other(s)", in `inTune`.
  - Added, unique tuning: "Has its own tuner page", in `textSecondary`.
  - Not added, matches an added tuning: "Would join an existing tuner page", in `textSecondary`.
  - Not added, new tuning: "Would add a new tuner page", in `textSecondary`.

Initial library (A4 = 440 Hz):

| Instrument | Section | Strings, low to high | Added by default |
| --- | --- | --- | --- |
| Classical guitar (nylon) | Guitars | E2 A2 D3 G3 B3 E4 | Yes |
| Steel-string acoustic | Guitars | E2 A2 D3 G3 B3 E4 | Yes |
| Electric guitar | Guitars | E2 A2 D3 G3 B3 E4 | Yes |
| Guitalele | Guitars | A2 D3 G3 C4 E4 A4 | Yes |
| 7-string guitar | Guitars | B1 E2 A2 D3 G3 B3 E4 | No |
| Bass guitar (4-string) | Other stringed | E1 A1 D2 G2 | No |
| Ukulele (soprano) | Other stringed | G4 C4 E4 A4 (re-entrant) | No |
| Mandolin | Other stringed | G3 D4 A4 E5 | No |

### 2.4 My instruments

- Full-screen `NavigationStack`: title "My instruments", close button leading, `EditButton` trailing (when there is more than one page).
- Inset grouped `List`:
  - Section "Tuner pages", footer "Use a row's menu or Edit to reorder.": one row per page in pager order: name (headline) with tuning letters trailing, member names below (subheadline, secondary). Reorder with `.onMove` (Edit mode handles, or press and hold); each row has a menu (`ellipsis.circle`, 44 × 44, "Reorder <page>") with Move up / Move down, also offered as accessibility actions.
  - "Add instrument" `.bordered` button with `plus`, large, full width. Opens the Library sheet.
  - Section "Switching": `Toggle` rows with label and help (footnote, secondary).

| Toggle | Help text | Default |
| --- | --- | --- |
| Group identical tunings | Instruments that tune the same share one page. | On |
| Follow what I play | Jump to the page whose strings match the note you play. | Off |
| Open last used page | Start where you left off. | On |

- Switches: tinted `inTune`.
- Turning grouping off immediately shows one card per instrument (e.g. three guitar cards instead of one).

---

## 3. Behavior rules

- **In tune** = |cents| ≤ 3. Flat = cents < −3. Sharp = cents > +3.
- **Cents** = 1200 × log2(f_detected / f_target).
- **Target frequency** = 440 × 2^(n / 12), n = semitones from A4. Keep the reference (440) configurable.
- **Auto mode:** target = the page's string nearest to the detected pitch; the selected string button follows it.
- **Manual mode:** target = the tapped string; detection never changes the selection.
- **Tuned marker** on a string button appears once that string has been in tune, and stays for the current session on that page.
- **No signal:** when the input is below the noise gate, hide the needle head, show "—" for note and cents, and hint "Play a string."
- **Grouping:** instruments merge into one page only when every string pitch is identical. Changing one instrument's tuning moves it to its own page (or to the page that matches the new tuning).
- **Page naming:** a group of guitars is named "Guitar"; a single instrument uses its own short name.

---

### 2.5 Settings (sheet)

- Same sheet chrome as the library: drag indicator, title "Settings", confirm button. Medium and large detents.
- `Form`:
  - Section "A4 reference": `Stepper` showing "440 Hz", 432–446 in 1 Hz steps; "Reset to 440 Hz" `.bordered` button when changed; footer "The pitch of the A above middle C. Every string target is computed from it. Standard is 440 Hz; range 432–446 Hz."
  - Section "Screen": `Toggle` "Keep screen on while tuning", help "Stops the screen from locking while a tuner page is open. It locks as usual after 5 minutes without sound."

### Microphone problems

When capture can't run, the frequency line, meter and cents value are hidden and the hint is replaced by one sentence (system subheadline, `ink`) plus an action (button: `.borderedProminent`, large):

| State | Message | Button |
| --- | --- | --- |
| Permission denied | "Microphone access is off. Turn it on in Settings to tune." | "Open Settings" |
| Interrupted | "Audio was interrupted. Tuning resumes when it ends." | none |
| Failed to start | "Couldn't start the microphone. Try again." | "Try again" |

### Hidden until their milestones

The tuning menu (alternate tunings, milestone 5) and the "Follow what I play" toggle (milestone 6) are not shown in v1; the specs above remain the target.

## 4. Accessibility

- VoiceOver on the reading area reads one combined value, e.g. "E2, 0.4 cents sharp, in tune". Update it at most once per second.
- String buttons: label "E2, string 6" (visible order, so Voice Control and VoiceOver agree), with ", in tune" when tuned and the selected trait when selected.
- Icon-only buttons: labels "My instruments", "Tuner settings", "Close". The reference tone button is named "Ref. tone" / "Stop reference tone" (contains the visible text).
- Haptics: one light tap on entering in tune; with VoiceOver on, off-pitch strings also pulse (flat: one soft pulse, sharp: two sharp pulses, about every 0.8 s). The status label always carries an icon, so it never relies on color.
- All text scales to the largest accessibility size; string buttons go three per row at accessibility sizes; landscape uses two columns.
- Page indicator: the system page control, labelled with the current page name.
- Contrast meets WCAG AA for text with the color pairings in section 1.
- Full requirements, targets (WCAG 2.2 AA via WCAG2ICT, EN 301 549, Apple HIG and Nutrition Labels) and verification are in `docs/PLAN.md` "Accessibility and compliance"; milestone 4a implements them. This section is the minimum; where they differ, the stricter one applies. In particular the light-mode contrast exceptions in section 5 are to be removed, not kept (graphics need 3:1), and fixed-size note/meter text is to be made scalable.

---

## 5. Dark mode

Status: confirmed. Contrast fixed in milestone 4a (see below).

Follows the system setting. Colors live in `App/Assets.xcassets` with light and dark variants; run `python3 tools/check_contrast.py` after changing any of them.

| Token | Light | Dark | Note |
| --- | --- | --- | --- |
| `background` | `#FDFCFD` | `#0F0F0F` | |
| `ink` | `#0F0F0F` | `#FDFCFD` | selected fills swap with it |
| `surface` | `#E1DCD7` | `#2A2826` | |
| `tickMinor` | `#C4B8AB` | `#766D64` | proposed `#5C554E` was 2.6:1; 3:1 needed |
| `textSecondary` | `#505A5F` | `#A7AEB2` | |
| `textTertiary` | `#3F474B` | `#C3C9CC` | |
| `inactive` | `#767676` | `#8E8E8E` | |
| `inTune` | `#007A5E` | `#007A5E` | status icon, toggle |
| `inTuneText` | `#007A5E` | `#34C79F` | green text, needle, tuned marker; `inTune` is only 3.6:1 on dark |
| `inTuneBand` | `inTune` 14% | `inTune` 40% | ±3 cent zone; 14% is invisible on dark |

No contrast exceptions remain (milestone 4a task 2). `tickMinor` is now `#857B72` (4.0:1). Every pairing is checked in four appearances (light, dark, and both with Increase Contrast) by `tools/check_contrast.py`, which fails the build on any miss.

Increase Contrast variants (asset catalog "High Contrast" slots; `tickMinor`, `offPitchGraphic`, `textSecondary`, `textTertiary`, `inactive`, `inTuneText`, `inTune` (light), `inTuneBand`) are darker in light and lighter in dark so each pairing gains margin. The ±3 cent band is a supplementary backdrop: the zone is also stated by the status label and the cents text, and the needle and centre tick over it are checked at 3:1.
