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

Four milestones, each ending in something you can put on a real guitar. Durations assume one developer part-time and are rough.

1. **Pitch engine (2 to 3 weeks).** Command-line or test-harness app: capture, MPM/YIN, smoothing, fixture tests. Gate: ±1 cent on fixtures, no octave errors on low E.
2. **Single-page tuner (2 weeks).** One hard-coded Guitar page with meter, string buttons, Auto/Manual, haptics. Gate: tunes a real guitar faster than your current tuner app.
3. **Instruments and pages (2 to 3 weeks).** Data model, bundled library with the four instruments, grouping by tuning, pager, add page, library sheet, My instruments. Gate: adding the guitalele creates a second page; adding electric does not.
4. **Polish and release (2 weeks).** Dark mode, accessibility (VoiceOver reads note and cents), reference tones, settings (A4 reference), App Store assets, TestFlight.

After v1: alternate tunings per instrument, follow-what-I-play, widget and Shortcuts, more instruments (bass, ukulele, 7-string), strobe-style display.

## Risks and open questions

- **Octave errors on low strings.** Guitar harmonics are often louder than the fundamental. Mitigation: MPM/YIN instead of FFT peak picking, and limiting the search range to the page's strings.
- **Noisy rooms.** The iPhone mic picks up everything. Mitigation: the RMS gate and clarity threshold; consider a clip-on pickup mode later.
- **Grouping surprises.** A user may expect their electric to keep its own page. The library row explains the merge before it happens, and the grouping toggle undoes it.
- **Does instrument type matter beyond tuning?** Nylon and steel strings differ in harmonic content. Worth testing whether one detector profile handles both; if not, a per-instrument profile can stay inside a shared page.
- **Decided:** free and open source (Oct 2026). No paid add-ons, so more instruments stay plain data in the bundled library. License: see `docs/RELEASE.md`.
- **Open:** iOS 17 minimum, or iOS 18 to use the newest SwiftUI and SwiftData features?
