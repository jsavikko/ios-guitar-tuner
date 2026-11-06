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
| `offPitch` | `#FF8064` | Flat / sharp state (Orange) |
| `surface` | `#E1DCD7` | Chips, cards, "Added" buttons (Cream) |
| `tickMinor` | `#857B72` | Meter ticks, sheet grabber (Stone, darkened from `#C4B8AB` to reach 3:1, Nov 2026) |
| `offPitchGraphic` | `#E04E26` | Needle and head for flat / sharp (darker Orange; `offPitch` stays for the status pill fill) |
| `textSecondary` | `#505A5F` | Secondary text, hints, captions |
| `textTertiary` | `#3F474B` | Small labels on Cream cards |
| `inactive` | `#767676` | Inactive page dots, toggle off, dashed borders |
| `inTuneBand` | `#007A5E` at 14% opacity | ±3 cent zone behind the meter |

Text on fills: `background` text on `ink` and `inTune`; `ink` text on `offPitch` and `surface`.

State must never rely on color alone: the needle position, status label, and cents text always carry it too.

### Typography

One family: **Manrope** (Google Fonts, SIL Open Font License). Bundle the Regular (400), Medium (500), and Bold (700) TTFs and register them under `UIAppFonts` in Info.plist.

| Style | Size / weight | Tracking | Use |
| --- | --- | --- | --- |
| `noteDisplay` | 120 / 500 | −0.02em | Note name on the tuner |
| `octave` | 32 / 500 | 0 | Octave digit next to the note |
| `title` | 24 / 500, line height 1.3 | 0 | Screen titles |
| `centsValue` | 20 / 700 | 0 | "+0.4 cents" |
| `rowTitle` | 16–18 / 700 | 0 | List row names, card titles, "Done" |
| `body` | 16 / 400, line height 1.5 | 0 | Body copy, input text |
| `button` | 15–16 / 700 | 0.02em | Buttons, segmented control |
| `freqLine` | 15 / 400 | 0 | Frequency readout |
| `status` | 14 / 700 | 0.03em | Status pill |
| `hint` | 13–14 / 400 | 0 | Helper text, chip labels |
| `overline` | 12 / 700, ALL CAPS | 0.08em | Section labels ("STRINGS") |
| `tuningMenu` | 12 / 700, ALL CAPS | 0.06em | Tuning selector under the title |
| `meterLabel` | 12 / 700 | 0.03em | −50 … +50 scale labels |
| `stringNumber` | 11 / 700 | 0.03em | String number on string buttons |

Support Dynamic Type for all text except `noteDisplay`, `octave`, and the meter labels (cap or keep fixed there so the layout holds).

### Spacing, shape, touch

- Spacing scale: 4, 8, 12, 16, 20, 24, 32, 40.
- Screen side margin: 20. Vertical gap between major blocks: 14 on the tuner, 16 elsewhere.
- Corner radius: **4** for buttons, inputs, string buttons; **12** for cards; **fully round** for chips, pills, toggles.
- Borders: 1 pt `ink` on outlined controls.
- Minimum touch target: 44 × 44.
- Flat design: no shadows on resting elements.

### Icons

Outline icons, 1.75–2 pt stroke, rounded caps and joins, colored with the surrounding text. SF Symbols equivalents are fine:

| Icon | Size | SF Symbol |
| --- | --- | --- |
| My instruments | 24 | `list.bullet` |
| Settings | 24 | `slider.horizontal.3` |
| Tuning menu chevron | 16 | `chevron.down` |
| Reference tone | 18 | `play` |
| Add | 12–32 | `plus` |
| Close | 24 | `xmark` |
| Reorder grip | 20 | `line.3.horizontal` |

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

1. **Top bar**
   - Left: My instruments button, 44 × 44, opens My instruments.
   - Center: page title (`title`, e.g. "Guitar"). Below it the tuning selector button (`tuningMenu`, `textSecondary`, e.g. "STANDARD · E A D G B E" plus a 16 pt chevron). Tapping it opens a tuning menu.
   - Right: Settings button, 44 × 44.
2. **Instrument chips** (centered, wrapping, gap 8): one per instrument on this page. Height 28, horizontal padding 12, fully round, `surface` fill, 13 pt regular. Example: "Classical (nylon)", "Steel-string", "Electric".
3. **Reading area** (fills remaining height, centered, gap 14):
   - **Status pill**: height 32, padding 0 16, fully round, `status` style.
     - In tune: `inTune` fill, `background` text, "In tune".
     - Flat: `offPitch` fill, `ink` text, "Flat".
     - Sharp: `offPitch` fill, `ink` text, "Sharp".
   - **Note**: note letter in `noteDisplay`, octave digit in `octave` (`textSecondary`), top-aligned, digit offset 14 down.
   - **Frequency line** (`freqLine`, `textSecondary`): "82.43 Hz · target 82.41 Hz", two decimals.
   - **Meter** (full width, 72 high):
     - 21 ticks evenly spaced from −50 to +50 cents (every 5 cents), 2 wide, bottom-aligned, radius 1.
     - Tick heights: center 56 (`ink`), ±25 and ±50 at 36 (`tickMinor`), others 20 (`tickMinor`).
     - In-tune band: ±3 cents wide (6% of the width), full height, `inTuneBand`, radius 4.
     - Needle: 4 wide, from 4 below the top to the bottom, radius 2, plus a 16 pt circular head at the top. Color `inTune` when in tune, else `offPitch`. Position = (clamped cents + 50) / 100 of the width; clamp to ±50.
     - Scale labels 8 below the meter: "−50  −25  0  +25  +50" (`meterLabel`, `textSecondary`), spread edge to edge.
   - **Cents value** (`centsValue`): "+0.4 cents", "−14.0 cents". One decimal; use a true minus sign (−).
   - **Hint** (14 pt, `textSecondary`, centered):
     - In tune: "Hold steady. You are within ±3 cents."
     - Flat: "Tighten the string to raise the pitch."
     - Sharp: "Loosen the string to lower the pitch."
4. **Strings section** (gap 8)
   - Header row: "STRINGS" (`overline`) left; "2 of 6 in tune" (13 pt, `textSecondary`) right.
   - 6 equal columns, gap 8. Each string button: height 64, radius 4, 1 pt `ink` border, content centered vertically with gap 4:
     - Note + octave, e.g. "E2" (18 / 700).
     - String number, 6 for the lowest down to 1 (`stringNumber`).
     - Tuned marker: 16 × 3 bar, radius 2, `inTune` when that string is in tune, otherwise transparent (keep the space).
   - Selected: `ink` fill, `background` text. Unselected: `background` fill, `ink` text.
   - Order: lowest string on the left.
5. **Controls row** (gap 8)
   - Segmented control "Auto | Manual": fills the remaining width, height 44, 1 pt `ink` border, radius 4, two equal halves, `button` style. Selected half `ink` fill + `background` text.
   - Reference tone button: height 44, padding 0 16, 1 pt `ink` border, radius 4, play icon + "Ref. tone".
6. **Mode hint** (13 pt, `textSecondary`, centered)
   - Auto: "Auto picks the string closest to what you play."
   - Manual: "Locked to the selected string. Tap another to switch."
7. **Page indicator** (centered, gap 4): one item per tuner page, then a plus for the Add page.
   - Current: 20 × 8 pill, `ink`. Others: 8 × 8 dot, `inactive`. Add page: 12 pt plus, `ink` when current, `inactive` otherwise.
   - Tapping an item jumps to that page.

### 2.2 Add instrument page (last pager page)

- Top bar: My instruments button left, title "New page" centered, empty 44 × 44 on the right for balance.
- Card, vertically centered: 2 pt dashed `inactive` border, radius 12, padding 40 vertical / 24 horizontal, centered content, gap 16:
  - Icon tile 72 × 72, `surface`, radius 12, 32 pt plus in `ink`.
  - "Add an instrument" (`title`).
  - Body (16 / 400 / 1.5, `textSecondary`, max width 280): "Pick one from the library. Instruments with the same tuning share a tuner page, so your swipe stays short."
  - Primary button "Browse instruments": height 44, padding 0 24, `ink` fill, `background` text, 16 / 700, radius 4. Opens the Library sheet.
- "QUICK ADD" (`overline`), then wrapping chips (gap 8): height 44, padding 0 16, 1 pt `ink` border, fully round, 15 pt. Examples: "Ukulele", "Bass (4-string)", "7-string guitar". Tapping one adds that instrument directly.
- Page indicator with the plus as current.

### 2.3 Instrument library (sheet)

- Grabber: 36 × 5, radius 3, `tickMinor`, centered at the top.
- Header: "Instrument library" (`title`) left; "Done" (16 / 700, underlined, offset 4) right, closes the sheet.
- Search: label "Search" (14 / 700, tracking 0.04em) 4 above a field; height 48, padding 0 16, 1 pt `ink` border (3 pt when focused), radius 4, 16 pt text, placeholder "Guitar, ukulele, bass…".
- Sections with `overline` headers: "GUITARS", "OTHER STRINGED".
- Row: padding 8 vertical, 1 pt `surface` bottom divider, gap 12.
  - Left column (gap 2): name (16 / 700), tuning as "E2 A2 D3 G3 B3 E4" (13 pt, tracking 0.03em, `textSecondary`), grouping note (13 pt).
  - Right: toggle button 92 × 44, radius 4, 1 pt `ink` border, `button` style.
    - Not added: `ink` fill, `background` text, "Add".
    - Added: `surface` fill, `ink` text, "Added". Tapping removes it.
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

- Top bar: Close (44 × 44, `xmark`) left, "My instruments" (`title`) centered.
- Scrollable content, gap 12:
  - "TUNER PAGES · DRAG TO REORDER" (`overline`).
  - One card per tuner page, in pager order: `surface` fill, radius 12, padding 12 top / 16 right / 16 bottom / 8 left.
    - Left: grip icon (20 pt, `textSecondary`) in a 28 wide column; drag to reorder pages.
    - Title row: page name (18 / 700) left; tuning letters, e.g. "E A D G B E" (12 / 700, tracking 0.04em, `textTertiary`), right.
    - Member chips (gap 6): height 26, padding 0 10, fully round, `background` fill, 13 pt.
  - "Add instrument" button: full width, height 44, 1 pt `ink` border, radius 4, plus icon + label. Opens the Library sheet.
  - "SWITCHING" (`overline`, 8 extra above).
  - Toggle rows: padding 8 vertical, 1 pt `surface` bottom divider. Label (16 / 700) and help (13 / 1.4, `textSecondary`) on the left; switch on the right.

| Toggle | Help text | Default |
| --- | --- | --- |
| Group identical tunings | Instruments that tune the same share one page. | On |
| Follow what I play | Jump to the page whose strings match the note you play. | Off |
| Open last used page | Start where you left off. | On |

- Switch: native `Toggle` tinted `inTune` (designed as 52 × 32 track, 26 pt knob, `inactive` when off).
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

### Microphone problems

When capture can't run, the frequency line, meter and cents value are hidden and the hint is replaced by one sentence plus an action (button: `ink` fill, height 44):

| State | Message | Button |
| --- | --- | --- |
| Permission denied | "Microphone access is off. Turn it on in Settings to tune." | "Open Settings" |
| Interrupted | "Audio was interrupted. Tuning resumes when it ends." | none |
| Failed to start | "Couldn't start the microphone. Try again." | "Try again" |

### Hidden until their milestones

The tuning menu chevron (alternate tunings, milestone 5) and the "Follow what I play" toggle (milestone 6) are not shown in v1; the specs above remain the target.

## 4. Accessibility

- VoiceOver on the reading area reads one combined value, e.g. "E2, 0.4 cents sharp, in tune". Update it at most once per second.
- String buttons: label "E2, string 6" (visible order, so Voice Control and VoiceOver agree), with ", in tune" when tuned and the selected trait when selected.
- Icon-only buttons: labels "My instruments", "Tuner settings", "Close". The reference tone button is named "Ref. tone" / "Stop reference tone" (contains the visible text).
- Haptics: one light tap on entering in tune; with VoiceOver on, off-pitch strings also pulse (flat: one soft pulse, sharp: two sharp pulses, about every 0.8 s). With Differentiate Without Color on, the status pill adds ✓, ▲ (flat) or ▼ (sharp).
- All text scales to the largest accessibility size; string buttons go three per row at accessibility sizes; landscape uses two columns.
- Page indicator items: labels with the page name ("Guitar", "Guitalele", "Add instrument").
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
| `inTune` | `#007A5E` | `#007A5E` | fills (status pill, toggle) |
| `inTuneText` | `#007A5E` | `#34C79F` | green text, needle, tuned marker; `inTune` is only 3.6:1 on dark |
| `offPitch` | `#FF8064` | `#FF8064` | |
| `onInTune` | `#FDFCFD` | `#FDFCFD` | text on `inTune`; does not swap |
| `onOffPitch` | `#0F0F0F` | `#0F0F0F` | text on `offPitch`; `ink` would be 2.4:1 in dark |
| `inTuneBand` | `inTune` 14% | `inTune` 40% | ±3 cent zone; 14% is invisible on dark |

No contrast exceptions remain (milestone 4a task 2). `offPitch` (2.41:1 on Off-white) is used only as the status pill fill, where the label text (`onOffPitch`, 4.5:1+) carries the state; the needle uses `offPitchGraphic` (3.9:1). `tickMinor` is now `#857B72` (4.0:1). Every pairing is checked in four appearances (light, dark, and both with Increase Contrast) by `tools/check_contrast.py`, which fails the build on any miss.

Increase Contrast variants (asset catalog "High Contrast" slots; `tickMinor`, `offPitchGraphic`, `textSecondary`, `textTertiary`, `inactive`, `inTuneText`, `inTune` (light), `inTuneBand`) are darker in light and lighter in dark so each pairing gains margin. The ±3 cent band is a supplementary backdrop: the zone is also stated by the status label and the cents text, and the needle and centre tick over it are checked at 3:1.

---

## 6. SwiftUI starting point

```swift
import SwiftUI

extension Color {
    static let tunerBackground = Color(hex: 0xFDFCFD)
    static let tunerInk        = Color(hex: 0x0F0F0F)
    static let tunerInTune     = Color(hex: 0x007A5E)
    static let tunerOffPitch   = Color(hex: 0xFF8064)
    static let tunerSurface    = Color(hex: 0xE1DCD7)
    static let tunerTickMinor  = Color(hex: 0xC4B8AB)
    static let tunerTextSecondary = Color(hex: 0x505A5F)
    static let tunerTextTertiary  = Color(hex: 0x3F474B)
    static let tunerInactive   = Color(hex: 0x767676)

    init(hex: UInt32) {
        self.init(
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue:  Double(hex & 0xFF) / 255
        )
    }
}

enum TunerFont {
    static func manrope(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .bold:   name = "Manrope-Bold"
        case .medium: name = "Manrope-Medium"
        default:      name = "Manrope-Regular"
        }
        return .custom(name, size: size)
    }
}
```

Put colors in the asset catalog instead once dark mode is designed, so light and dark variants switch automatically.
