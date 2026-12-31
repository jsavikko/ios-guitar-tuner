# Guitar Tuner for iPhone: Product & Build Plan

Oct 3, 2026 · @Janne Savikko

## Concept and goals

A fast, accurate tuner for stringed instruments where each tuning gets its own swipeable page, and instruments that tune the same share one page. The first release covers four six-string instruments: classical (nylon), steel-string acoustic, electric guitar, and guitalele.

Goals for v1:

- **Accurate:** within ±1 cent on a steady note; "in tune" shown at ±3 cents.
- **Fast:** a stable reading within 150 ms of plucking.
- **Low effort:** open the app, pluck, read. No setup before the first use.
- **Scales to more instruments** without making navigation longer.
- **Accessible to everyone:** a person using VoiceOver, Voice Control, Switch Control, Larger Text or no colour vision can complete every common task (see "Accessibility and compliance").

Non-goals for v1: a chromatic tuner for wind instruments, metronome, Apple Watch app, and Android.

## Instrument model

The app separates three ideas: an **instrument** (what the user owns), a **tuning** (the list of target pitches), and a **tuner page** (what the user swipes to). Pages are built by grouping the user's instruments by tuning, so the three standard guitars collapse into one Guitar page while the guitalele gets its own.

- `Instrument`: id, name, family, default tuning, optional detection profile (e.g. nylon strings have fewer high harmonics than steel).
- `Tuning`: name, ordered strings, each a note name plus octave (E2). Frequencies are computed with f = 440 × 2^(n/12), so alternate tunings and a custom A4 reference (432–446 Hz) cost nothing extra.
- `TunerPage`: derived, never stored. Group key = the tuning's pitch list. Two instruments merge only when every string matches.

The starting library, all with A4 = 440 Hz:

| Instrument | Strings (low to high) | Frequencies (Hz) | Tuner page |
| --- | --- | --- | --- |
| Classical guitar (nylon) | E2 A2 D3 G3 B3 E4 | 82.41, 110.00, 146.83, 196.00, 246.94, 329.63 | Guitar |
| Steel-string acoustic | E2 A2 D3 G3 B3 E4 | same as above | Guitar |
| Electric guitar | E2 A2 D3 G3 B3 E4 | same as above | Guitar |
| Guitalele | A2 D3 G3 C4 E4 A4 | 110.00, 146.83, 196.00, 261.63, 329.63, 440.00 | Guitalele |

The guitalele is tuned like a guitar capoed at the fifth fret, so it never merges with the guitar page. If a user retunes one instrument (say the electric to Drop D), it moves out of the shared page automatically, because its group key changes. Later additions such as bass (E1 A1 D2 G2), ukulele (G4 C4 E4 A4) and 7-string guitar slot in as data, with no code changes.

## UX and navigation

The main surface is a horizontal pager of tuner pages, with an "Add instrument" page always last. Swiping is the primary way to switch; everything else is a shortcut.

Screens (see the design canvas):

1. **Tuner page.** Title and tuning menu at the top, chips naming the grouped instruments, a large note name, a ±50 cent meter with a ±3 cent "in tune" band, six string buttons with a done mark per tuned string, an Auto/Manual string toggle, and a reference tone. Page dots at the bottom.
2. **Add page.** The last swipe position. Opens the library, plus quick-add chips for likely next instruments.
3. **Instrument library (sheet).** Searchable list grouped by family. Each row says whether adding it joins an existing page or creates a new one, so the grouping rule is visible before it happens.
4. **My instruments.** Reorder pages by drag, see which instruments share a page, and set switching preferences.

Ways to switch between instruments, beyond swiping:

- **Tap the title** to open a compact page picker. Faster than swiping once there are more than three pages.
- **Follow what I play** (opt-in). If the detected note only exists on another page's instrument, for example 73 Hz (Drop D) or 41 Hz (bass E1), the app suggests or jumps to that page. Guitar and guitalele share most notes, so this works as a suggestion banner, not a silent jump.
- **Open last used page** on launch, on by default.
- **Grouping toggle.** Off splits each instrument onto its own page, for users who keep different alternate tunings per guitar.
- **Home Screen widget and Shortcuts/App Intents**, e.g. "Tune my guitalele" opens straight to that page.
- **Haptics** on reaching in-tune, so the phone can sit on a knee while tuning.

Visual direction: Apple's system background and label colours, green for in tune and orange for flat or sharp (Dec 2026; replaced the earlier brand palette). The needle colour, its position and the text label all carry the state, so it never relies on colour alone. A dark theme follows the system setting.

## Technical architecture

Native Swift and SwiftUI, iOS 17+, no third-party dependencies in the audio path. Apple has no pitch API, so detection is written in-house on top of AVAudioEngine and Accelerate.

Audio pipeline, running off the main thread:

1. **Capture.** `AVAudioSession` in `.measurement` mode (disables voice processing and auto gain), `AVAudioEngine` input tap at 48 kHz, 1024-sample buffers.
2. **Window.** Append to a ring buffer and analyse the latest 4096 samples (about 85 ms), enough for two to three periods of the low E (82 Hz) and lower notes later.
3. **Gate.** Skip frames below an RMS threshold so silence does not move the needle.
4. **Detect.** McLeod Pitch Method (MPM) or YIN, using `vDSP` for the autocorrelation via FFT. Parabolic interpolation gives sub-sample accuracy. Restrict the search to the current page's range (about 60 to 1400 Hz) to avoid octave errors.
5. **Smooth.** Median of the last 3 to 5 readings, then a light exponential filter for the needle. Clarity score from MPM decides whether to show a reading at all.
6. **Map.** Cents from target = 1200 × log2(f / f\_target). In Auto mode the target is the nearest string on the page; in Manual it is the selected string.

App structure:

- `AudioCaptureService` (engine, session, permissions, interruptions such as calls and route changes).
- `PitchDetector` (pure function, unit-testable with generated sine waves and recorded plucks).
- `TunerViewModel` (`@Observable`, publishes note, cents, state at about 30 Hz).
- `InstrumentStore` (SwiftData for the user's instruments and settings; the bundled library ships as JSON).
- SwiftUI views: `TabView` with `.page` style for the pager, `.sheet` for the library, `Canvas` or Shapes for the meter.

Testing: a fixture set of recorded plucks per instrument with known pitches, run in CI, asserting ±1 cent on steady notes and no octave errors on the low E.

## Accessibility and compliance

Accessibility is a release requirement and part of the definition of done for every milestone, not a polish step. The app is free and open source, so legal scope is probably narrow (for instance, the European Accessibility Act covers specific consumer products and services, and this is likely outside it; this plan is not a legal opinion). The standards below are adopted as the quality bar regardless.

### Targets

| Source | Target | How it applies to a native iOS app |
| --- | --- | --- |
| Apple Human Interface Guidelines, Accessibility | Followed in full | Design baseline: 44 × 44 pt touch targets, Dynamic Type, system accessibility settings honoured, no gesture-only actions, never colour alone. |
| Apple developer accessibility documentation | Followed in full | UIKit/SwiftUI accessibility APIs (labels, values, traits, actions, rotors, announcements), Accessibility Inspector and `performAccessibilityAudit()` for testing. |
| Apple Accessibility Nutrition Labels | Claim only what is verified | App Store Connect labels per device: VoiceOver, Voice Control, Larger Text, Dark Interface, Differentiate Without Color Alone, Sufficient Contrast, Reduced Motion, Captions, Audio Descriptions. A label may be claimed only if *all common tasks* can be done with that feature (see "Common tasks"). Captions and Audio Descriptions: the app has no video or speech media; follow Apple's current guidance for that case when submitting. |
| WCAG 2.2 Level AA (includes 2.0 and 2.1 AA) | Conform to every A and AA criterion that applies | Read through WCAG2ICT. It is the criterion-by-criterion checklist. |
| WCAG2ICT (W3C Note, WCAG 2.x applied to non-web ICT) | Mapping rules | Replace "web page" with "software screen/view". Criteria that only make sense for sets of web pages or markup (e.g. 2.4.1 Bypass Blocks, 2.4.5 Multiple Ways, 3.2.3 and 3.2.4 across pages, 1.4.12 Text Spacing without user style overrides) are N/A or reinterpreted; each N/A needs a one-line reason in the conformance table. |
| EN 301 549 (v3.2.1 now; track the revision aligned to WCAG 2.2) | Conform for clauses that apply to non-web software | Clause 11 (software, which pulls in WCAG A/AA via WCAG2ICT), clause 5 (generic requirements, e.g. operable parts, preservation of accessibility information), clause 12 (documentation and support services). Clause numbers are verified against the current standard when `docs/ACCESSIBILITY.md` is written. |

Interpretation notes: WCAG 2.0 AA is a subset of 2.2 AA, so conforming to 2.2 AA covers it. 4.1.1 Parsing is obsolete in 2.2 and not applicable.

### Common tasks (the unit Nutrition Labels are judged on)

1. Grant microphone access and recover from "denied" and "interrupted".
2. Read the current note, cents offset and in-tune state, then tune a string (Auto and Manual).
3. Select a string manually.
4. Switch between instrument pages, including the Add page.
5. Add, remove and reorder instruments (library sheet, My instruments).
6. Play and stop the reference tone.
7. Change settings (A4 reference, grouping, keep screen on, switching preferences).

Every task must work with each feature in the table with that feature alone, and with combinations that are common (VoiceOver plus Larger Text plus dark mode).

### Requirements by area

**Perceivable**
- Dynamic Type: all text scales, including accessibility sizes (AX1–AX5), with layouts that reflow rather than clip or truncate (WCAG 1.4.4, 1.4.10). `noteDisplay`, `octave` and meter labels are currently fixed in DESIGN.md; they must scale too, using `@ScaledMetric` and an adapted layout at large sizes (the meter shrinks, the note stays readable). Fixed sizes remain only if the exception is justified in the conformance table; the redundant VoiceOver value does not remove the visual requirement.
- Contrast: text 4.5:1 (3:1 for large text); meaningful graphics and UI components 3:1 (WCAG 1.4.3, 1.4.11). The two light-mode exceptions currently kept as designed (`offPitch` 2.4:1, `tickMinor` 1.9:1) are not acceptable for v1: needle, tick marks and zone edges carry meaning and need 3:1, and Apple's Sufficient Contrast label cannot be claimed otherwise. Fix the palette or add an outline/shape; no "kept as designed" exceptions.
- Increase Contrast: asset colours get High Contrast variants; respond to `colorSchemeContrast`. Bold Text (`legibilityWeight`) and Button Shapes are respected.
- Colour never alone (WCAG 1.4.1, Differentiate Without Color): in-tune and off-pitch also differ by glyph and shape (✓ marker, ▲/▼ for sharp/flat), text label and needle position. Checked with `accessibilityDifferentiateWithoutColor` and a greyscale pass.
- Orientation: do not lock orientation unless essential (WCAG 1.3.4); verify the layout in landscape at large text sizes or document why portrait only is essential.
- Reduce Motion, Reduce Transparency, Prefer Cross-Fade: needle easing, pager and banner animations fall back to fades or none (WCAG 2.3.3 is AAA but Apple's label requires it). No flashing above 3 per second (WCAG 2.3.1), see milestone 7.
- Non-text content: the meter, strings and page dots have labels, values and traits; decorative drawing is hidden from assistive technology (WCAG 1.1.1). Help and status text does not depend on shape or colour ("the green button", WCAG 1.3.3).
- Audio: the reference tone is user-started, has an obvious stop control and stops by itself (WCAG 1.4.2). The app has no speech, video or captions-dependent content (WCAG 1.2.x N/A).

**Operable**
- Touch targets at least 44 × 44 pt (Apple); this also meets WCAG 2.5.8 (24 × 24 px minimum). Includes page dots, the banner close button and string buttons.
- No gesture-only actions (WCAG 2.5.1, 2.5.7 Dragging Movements): the swipe pager has the title page picker, page dots and VoiceOver adjustable/scroll actions; drag-to-reorder in My instruments has Move Up / Move Down accessibility actions or an edit mode.
- Keyboard and switch access (WCAG 2.1.1, 2.1.2, 2.4.3, 2.4.7, 2.4.11): everything is reachable with Full Keyboard Access, Switch Control and Voice Control; focus order follows reading order; sticky overlays (the banner, toasts) never cover the focused element.
- Voice Control and Label in Name (WCAG 2.5.3): the accessible name of a control contains its visible text. Check string buttons ("String 6, E2" vs the visible note) and the title.
- Time limits (WCAG 2.2.1): the banner (6 s auto-hide) and undo toast in milestone 6 must not vanish before a VoiceOver or Switch Control user can reach them. While those are running, they persist until dismissed. Live meter updates are essential and exempt from pause/stop rules (2.2.2).
- Meaningful sequence and titles: headings trait on page titles and sheet titles; sheets and the modal have a close action and escape gesture (accessibilityPerformEscape).
- No motion actuation (shake or tilt, WCAG 2.5.4) and no path-based gestures.

**Understandable**
- Language is declared and copy is plain, short and consistent (WCAG 3.1.1; repeated controls keep the same names and order, 3.2.3 and 3.2.4 interpreted per screen). Localization is an open question below.
- Changes of context only on user action, or via a mechanism the user can turn off (WCAG 3.2.1, 3.2.2): the optional automatic page jump in milestone 6 is off by default and has an undo.
- Errors (microphone problems, custom tuning validation) are text, name the problem and the fix, and are announced (WCAG 3.3.1, 3.3.3, 4.1.3). No authentication or redundant entry exists (WCAG 3.3.7, 3.3.8 N/A).

**Robust**
- Name, role, value for every custom control (WCAG 4.1.2): string buttons have the selected trait; the meter is an `accessibilityElement` with a combined value ("E2, 0.4 cents sharp, in tune") (read-only, not adjustable).
- Status messages (WCAG 4.1.3): in-tune reached, mic interrupted and banner appearance are posted as announcements, only on state change and never more than once per second. The needle itself is not announced continuously.

### Tuning without sight or without hearing

The tuner depends on an audio input and gives visual output, so equivalent non-visual output is a real requirement, not a nicety.
- **Non-visual feedback.** A VoiceOver user cannot watch the needle, and a one-per-second spoken value is too slow to tune by. Add distinct haptic patterns for flat, sharp and in tune (Core Haptics, gated by the system haptics setting and a toggle), and consider an optional "Audio guidance" that plays a short direction cue. Spoken feedback played over the speaker can be picked up by the microphone and disturb detection, so test before adopting; prefer haptics, and duck or pause detection while VoiceOver speaks.
- **Hearing.** The visual meter, label and haptics carry everything; no information exists only as sound except the user-requested reference tone (a Deaf or hard-of-hearing user can ignore it).
- Verify with real users who use VoiceOver daily and with a Deaf/hard-of-hearing musician before claiming the labels.

### Verification

1. **Conformance table** in `docs/ACCESSIBILITY.md`: every WCAG 2.2 A and AA success criterion (read through WCAG2ICT) with status Supports / Partially / Does not support / N/A, how it is met and where it is tested. A second table maps EN 301 549 clauses (5, 11, 12) to the same evidence. Format follows the VPAT 2.x International edition so it can be turned into an Accessibility Conformance Report if anyone asks.
2. **Automated:** a UI test target running `performAccessibilityAudit()` on each screen (contrast, element description, hit region, Dynamic Type, traits), run at default and AX5 text sizes, light and dark, Increase Contrast on; `tools/check_contrast.py` fails the build on any pair below its threshold (4.5:1 text, 3:1 graphics) including High Contrast variants; unit tests for the copy and the VoiceOver value strings.
3. **Manual script** (kept in `docs/ACCESSIBILITY.md`, run before each release on a real device): VoiceOver, Voice Control (with "Show names" and "Show numbers"), Switch Control, Full Keyboard Access, Larger Text AX5 plus Bold Text, Increase Contrast, Differentiate Without Color, Reduce Motion, Reduce Transparency, greyscale, landscape, and each common task above with each feature.
4. **Accessibility Inspector** audit in Xcode for every screen, results recorded.
5. **Publication:** App Store Connect Accessibility Nutrition Labels (only verified ones), an accessibility statement with a feedback channel in `docs/ACCESSIBILITY.md` and the README (EN 301 549 clause 12 support information), and a release checklist entry in `docs/RELEASE.md`.

## Roadmap

Milestones 1 to 4 make v1; each ends in something you can put on a real guitar. Durations assume one developer part-time and are rough.

1. **Pitch engine (2 to 3 weeks).** Command-line or test-harness app: capture, MPM/YIN, smoothing, fixture tests. Gate: ±1 cent on fixtures, no octave errors on low E.
2. **Single-page tuner (2 weeks).** One hard-coded Guitar page with meter, string buttons, Auto/Manual, haptics. Gate: tunes a real guitar faster than your current tuner app.
3. **Instruments and pages (2 to 3 weeks).** Data model, bundled library with the four instruments, grouping by tuning, pager, add page, library sheet, My instruments. Gate: adding the guitalele creates a second page; adding electric does not.
4. **Polish and release (2 weeks).** Dark mode, basic accessibility (VoiceOver reads note and cents), reference tones, settings (A4 reference), App Store assets. Implemented in code; the full accessibility conformance pass moved to 4a, which must finish before TestFlight.
4a. **Accessibility conformance (2 to 3 weeks, release gate for v1).** Brings the app to the targets in "Accessibility and compliance". Tasks, each roughly one commit:
    1. [x] `docs/ACCESSIBILITY.md`: WCAG 2.2 A/AA conformance table (via WCAG2ICT), EN 301 549 clause mapping, common tasks, manual test script, accessibility statement with feedback channel. Initial statuses from an honest audit of the current build.
    2. [x] Contrast: remove the light-mode exceptions (`offPitch`, `tickMinor`) with a palette or outline fix, add High Contrast colour variants, extend `tools/check_contrast.py` to every pair with thresholds (4.5:1 text, 3:1 graphics); update DESIGN.md §1, §5.
    3. [x] (Bold Text open) Dynamic Type: scale `noteDisplay`, `octave` and meter labels, reflow layouts at AX1–AX5, Bold Text and Button Shapes support, landscape check.
    4. [x] VoiceOver, Voice Control, Switch Control, Full Keyboard Access: label-in-name, focus order, headings, pager and reorder alternatives (adjustable action, Move Up/Down), 44 pt targets, escape on sheets, status announcements with throttling.
    5. [x] Non-visual tuning feedback: haptic patterns for flat/sharp/in tune, test whether audio guidance is viable alongside the microphone.
    6. [x] (no auto-stop: the tone is user-started with a Stop button) Differentiate Without Color glyphs, Reduce Motion / Reduce Transparency / Prefer Cross-Fade fallbacks, reference tone stop control and auto-stop.
    7. [x] Automated checks: UI test target with `performAccessibilityAudit()` at default and AX5 sizes, light/dark, Increase Contrast; contrast script in the test run.
    8. [ ] Manual run of the test script on a real device with each feature; record results; fix findings.
    9. [ ] Release: Accessibility Nutrition Labels for verified features, statement published, `docs/RELEASE.md` checklist updated.

    Status (6 Nov 2026): tasks 1–7 implemented in code; 8–9 and the gate wait on a device and the maintainer, see "Open items that need the maintainer" in `docs/ACCESSIBILITY.md`. Bold Text and optional haptic guidance setting remain open. Update 28 Dec 2026: most controls moved to standard Apple components (DESIGN.md §1); the UI audit now runs and still reports findings (`docs/ACCESSIBILITY.md`). 29 Dec 2026: all text moved to the system font, so Bold Text now applies (device check open).

    Gate: every WCAG 2.2 A and AA criterion is Supports or N/A with a reason (any Partially has a named fix or an accepted, documented exception); the audit and contrast checks pass; a daily VoiceOver user tunes all six strings unaided (real-person check, open like the M1/M2 device gates).

## After v1

Planned in this order; each is a milestone in the same format as above (task list first, gate at the end). Drafts only: before building any of them, turn the UI notes into exact specs in `docs/DESIGN.md`.

Every milestone below also meets "Accessibility and compliance": its new screens and controls are added to the conformance table in `docs/ACCESSIBILITY.md`, covered by the audit tests, and run through the manual script before it is done. Specific points are listed per milestone.

Later, unscheduled: Home Screen widget and Shortcuts/App Intents ("Tune my guitalele"), and more library instruments (these are data only: add entries to `library.json`).

### 5. Alternate tunings per instrument (2 to 3 weeks)

**Goal:** an instrument can be tuned to something other than its library tuning (Drop D, DADGAD, Open G, half step down, or a custom tuning), and the page structure follows automatically.

**UX.** The tuning label under the page title (`STANDARD · E A D G B E ⌄`) becomes a real menu button.

- The menu lists tuning presets for the page's instrument family, with a check on the current one, and a final "Custom…" item.
- If the page has several instruments (the Guitar page has three), the menu starts with a "For: Electric ▾" row choosing which instrument is retuned. A single-instrument page skips it.
- Choosing a tuning applies to that one instrument. Its grouping key changes, so it leaves the shared page and gets its own, titled with its short name and labelled e.g. `DROP D · D A D G B E`. Choosing Standard again merges it back. Nothing is toggled in place, so string buttons never change under the user.
- The new page is inserted right after the page it came from, so swipe positions don't jump. The library row hint ("Shares a tuner page with 2 others") and My instruments update from the existing grouping code.
- "Custom…" opens an editor with one row per string: a note picker (letter, sharp/flat, octave) and a live Hz readout, plus a name field. Custom tunings are saved and show up in the menu for that family.
- Chips on My instruments cards show the tuning name when it isn't Standard.

**Tasks:**
1. Tuning presets as data: `tuningPresets` per family in the bundled JSON (Standard, Drop D, DADGAD, Open G, Open D, half-step down, full-step down for guitar; common ones for bass, ukulele, mandolin); decode and test.
2. Page insertion rule: a retuned instrument's page is placed after its origin page (extend `TunerPages.build` ordering, tests for merge back and for order persistence).
3. Store: persist custom tunings (SwiftData), expose `setTuning` for presets and custom (the store already has `setTuning(_:for:)`); tests.
4. Tuning menu UI on the tuner page, including the instrument picker row.
5. Custom tuning editor sheet; validation (2 to 8 strings, notes within the detector's 60 to 1400 Hz range, ascending or re-entrant allowed).
6. Search range per page already derives from the strings, so check low tunings (e.g. drop C, B1 on a 7-string) against the detector's lower bound (60 Hz) and lower it if needed with new fixtures.
7. Accessibility: the tuning menu button has a label and value ("Tuning: Standard, E A D G B E") and the instrument picker row works with VoiceOver; the custom editor's note pickers are adjustable with a spoken Hz value, never drag-only (WCAG 2.5.7); validation errors are text and announced; the editor reflows at AX5.

**Gate:** retune the electric to Drop D: a new Electric page appears after Guitar, the Guitar page keeps two instruments, and the low string target reads 73.42 Hz. Retune it back and the pages merge.

### 6. Follow what I play (1 to 2 weeks)

**Goal:** if the note you play isn't on the current page but is on another page's instrument, offer to jump there.

**UX.**
- A banner slides in below the top bar: "Sounds like Drop D (Electric). Switch" with the whole banner tappable. Tapping jumps to that page and selects the matching string. A small close button dismisses it.
- It never appears when the played note belongs to the current page's strings, which is why guitar and guitalele (many shared notes) don't fight each other.
- After a dismissal that page isn't suggested again for 30 seconds; the banner auto-hides after 6 seconds without a match.
- The banner never switches pages by itself: only a tap does. Suggestions are off until the user turns on "Follow what I play"; the exact default is the open question below.
- Settings (My instruments > Switching) gets two toggle rows, each with the usual two-line help text under the label:
  - "Follow what I play": "Suggests the page whose strings match the note you play. You choose whether to switch."
  - "Jump automatically" (indented, only available while the row above is on, default off): "Switches pages without asking. It can jump by mistake when instruments share notes or you play open strings between tunings. Off keeps the banner."
- After an automatic jump a short toast, "Switched to Drop D · Undo", lets the user go back with one tap.
- Open question: whether suggestions should default on once alternate tunings exist; the banner is unobtrusive enough to consider it. Automatic jumping stays off by default regardless.

**Technical:**
- Pure `PageMatcher`: given a stable detected frequency and the pages, return the page whose strings contain the pitch within ±40 cents, preferring pages with more matches; nothing if the current page matches.
- Stability: require the same match for at least 4 consecutive tracker readings (about 300 ms) with clarity above the display threshold, so a transient doesn't trigger it.
- While the feature is on, the detector's search range is the union of all pages' strings (currently only the current page's), with fixtures for octave errors in the wider range. Detection already runs only on the visible tuner page, never on the Add page.

**Tasks:** (1) `PageMatcher` with tests, including the shared-note cases; (2) wide search range and octave fixtures; (3) engine hook with stability and cool-down; (4) banner view and jump; (5) auto-jump toggle, its warning help text, and the undo toast; (6) settings wiring and VoiceOver announcement of the banner.

**Accessibility:** the 6 s auto-hide and the undo toast are time limits (WCAG 2.2.1): while VoiceOver, Switch Control or Voice Control is running, they persist until dismissed, and the toast's Undo is also reachable from My instruments. The banner is announced once per appearance, never covers the focused element (2.4.11), and automatic jumping is an opt-in mechanism that can be turned off (3.2.1, 3.2.2).

**Gate:** with Standard guitar and a Drop D electric, plucking the drop-D string on the Guitar page shows the banner and one tap lands on the right page and string; plucking any standard string shows nothing.

### 7. Strobe-style display (2 to 3 weeks)

**Goal:** an optional meter that shows very small pitch errors, for intonation and setup work.

**What it is:** horizontal bands that drift sideways when the pitch is off and stand still when exactly in tune; speed and direction show how far and which way. Stroboscopic tuners read to about 0.1 cent.

**UX.**
- Settings: "Display: Needle | Strobe". Needle stays the default. The strobe replaces the meter area; the note, cents value (now with two decimals), status pill and string buttons stay.
- Two or three rows of bands for the fundamental and its octaves, as on hardware strobe tuners. Colour follows the same rule as the needle (green when frozen inside the zone, orange otherwise) but state is still carried by the label and cents text.
- Reduce Motion: the strobe falls back to the needle. Motion is capped well below flashing rates (no pattern change above about 3 Hz) for photosensitivity.

**Technical:**
- The band phase advances by the frequency difference to the target: `phase += (f − f_target) · dt`, with the band rows scaled by harmonic. It is drawn in a `TimelineView` with `Canvas`.
- Needs precision beyond the needle's 1 cent: switch to an 8192-sample window while a note is steady, a tighter smoother, and tests with synthetic sines at ±0.1, ±0.5 and ±1 cent. The microphone's clock error (about 10 ppm, 0.02 cent) is not the limit; analysis noise is.
- Only worth shipping if the detector reaches about 0.2 cent on real strings, so milestone 1's real recordings decide this.

**Tasks:** (1) high-precision detector mode with tests; (2) strobe phase model as a pure, tested type; (3) `StrobeView` (Canvas) and the display setting; (4) Reduce Motion fallback, rate cap, accessibility labels; (5) two-decimal cents readout.

**Accessibility:** the strobe is decorative for assistive technology and hidden from it; the same combined VoiceOver value, label and cents text remain. It never relies on motion or colour alone (the frozen state also shows a ✓ and text), respects Reduce Motion and keeps pattern changes under 3 per second (WCAG 2.3.1), and meets 3:1 contrast for the bands in both appearances.

**Gate:** a synthetic 82.41 Hz sine 0.2 cent sharp visibly drifts and an exact one is still; on a real guitar the bands stay stable for several seconds when tuned.

## Risks and open questions

- **Octave errors on low strings.** Guitar harmonics are often louder than the fundamental. Mitigation: MPM/YIN instead of FFT peak picking, and limiting the search range to the page's strings.
- **Noisy rooms.** The iPhone mic picks up everything. Mitigation: the RMS gate and clarity threshold; consider a clip-on pickup mode later.
- **Grouping surprises.** A user may expect their electric to keep its own page. The library row explains the merge before it happens, and the grouping toggle undoes it.
- **Does instrument type matter beyond tuning?** Nylon and steel strings differ in harmonic content. Worth testing whether one detector profile handles both; if not, a per-instrument profile can stay inside a shared page.
- **Accessibility gaps in the current build.** Found in the first audit: two light-mode colours below 3:1, fixed-size note and meter text, a label-in-name mismatch and drag-only reordering. Fixed in code in 4a tasks 2–6; still open: Bold Text support and everything that needs a device.
- **Speech and the microphone.** VoiceOver or audio guidance played through the speaker can be picked up by the mic. Mitigate by preferring haptics, throttling announcements, and testing detection with VoiceOver on.
- **Standards drift.** EN 301 549 is being revised towards WCAG 2.2 and Apple's Nutrition Label criteria may change; re-check both at each release and note the date in `docs/ACCESSIBILITY.md`.
- **Open:** localization. WCAG and EN 301 549 need the language declared; v1 is English only. Decide whether to add Finnish and other languages (copy lives in TunerCore, so it is a data and string-catalog task).
- **Decided:** free and open source (Oct 2026). No paid add-ons, so more instruments stay plain data in the bundled library. License: see `docs/RELEASE.md`.
- **Open:** iOS 17 minimum, or iOS 18 to use the newest SwiftUI and SwiftData features?
