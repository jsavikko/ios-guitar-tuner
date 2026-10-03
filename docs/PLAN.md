# Guitar Tuner for iPhone: Product & Build Plan

Oct 3, 2026 · @Janne Savikko

## Concept and goals

A fast, accurate tuner for stringed instruments where each tuning gets its own swipeable page, and instruments that tune the same share one page. The first release covers four six-string instruments: classical (nylon), steel-string acoustic, electric guitar, and guitalele.

Goals for v1:

- **Accurate:** within ±1 cent on a steady note; "in tune" shown at ±3 cents.
- **Fast:** a stable reading within 150 ms of plucking.
- **Low effort:** open the app, pluck, read. No setup before the first use.
- **Scales to more instruments** without making navigation longer.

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

Visual direction: light Off-white surface with Anthracite text, Futurice Green for in tune and Orange for flat or sharp. The needle colour, its position and the text label all carry the state, so it never relies on colour alone. A dark theme follows the system setting.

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

## Roadmap

Milestones 1 to 4 make v1; each ends in something you can put on a real guitar. Durations assume one developer part-time and are rough.

1. **Pitch engine (2 to 3 weeks).** Command-line or test-harness app: capture, MPM/YIN, smoothing, fixture tests. Gate: ±1 cent on fixtures, no octave errors on low E.
2. **Single-page tuner (2 weeks).** One hard-coded Guitar page with meter, string buttons, Auto/Manual, haptics. Gate: tunes a real guitar faster than your current tuner app.
3. **Instruments and pages (2 to 3 weeks).** Data model, bundled library with the four instruments, grouping by tuning, pager, add page, library sheet, My instruments. Gate: adding the guitalele creates a second page; adding electric does not.
4. **Polish and release (2 weeks).** Dark mode, accessibility (VoiceOver reads note and cents), reference tones, settings (A4 reference), App Store assets, TestFlight.

## After v1

Planned in this order; each is a milestone in the same format as above (task list first, gate at the end). Drafts only: before building any of them, turn the UI notes into exact specs in `docs/DESIGN.md`.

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

**Gate:** a synthetic 82.41 Hz sine 0.2 cent sharp visibly drifts and an exact one is still; on a real guitar the bands stay stable for several seconds when tuned.

## Risks and open questions

- **Octave errors on low strings.** Guitar harmonics are often louder than the fundamental. Mitigation: MPM/YIN instead of FFT peak picking, and limiting the search range to the page's strings.
- **Noisy rooms.** The iPhone mic picks up everything. Mitigation: the RMS gate and clarity threshold; consider a clip-on pickup mode later.
- **Grouping surprises.** A user may expect their electric to keep its own page. The library row explains the merge before it happens, and the grouping toggle undoes it.
- **Does instrument type matter beyond tuning?** Nylon and steel strings differ in harmonic content. Worth testing whether one detector profile handles both; if not, a per-instrument profile can stay inside a shared page.
- **Decided:** free and open source (Oct 2026). No paid add-ons, so more instruments stay plain data in the bundled library. License: see `docs/RELEASE.md`.
- **Open:** iOS 17 minimum, or iOS 18 to use the newest SwiftUI and SwiftData features?
