# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Working rules

- Follow docs/PLAN.md and implement one roadmap milestone at a time.
- Propose a short task list for each milestone first. Each item should become roughly one commit.
- Before starting the next milestone, review the task list. Update it if needed. Also, if milestones need to be modified (added, changed, removed, re-ordered), do that and notify about it.
- Commit after each self-contained piece of work, with a clear message (e.g. "Add MPM pitch detector with sine-wave tests").
- Run the unit tests before every commit and don't commit failing code.
  - `swift test` does not compile the app: for changes in `App/`, `UITests/` or `project.yml`, also run the app build (see Commands).
  - For UI changes, also run the UI audit. It currently fails with 95 findings (`docs/ACCESSIBILITY.md`), so the bar is no new findings.
  - Exception: skip the tests for docs-only commits (only Markdown files or files under `docs/` changed).
- Don't push to any remote unless asked.
- Accessibility is part of done for every milestone: follow "Accessibility and compliance" in docs/PLAN.md (WCAG 2.2 AA via WCAG2ICT, EN 301 549, Apple HIG and Nutrition Labels). New UI needs labels/values/traits, Dynamic Type, 44 pt targets (system-sized standard controls excepted), no colour-only state, Reduce Motion handling, and a row in docs/ACCESSIBILITY.md.

## Project status

v1 (milestones 1–4) is implemented. Milestone 4a (accessibility conformance, release gate) is still open: code work (UI audit findings) and device checks. Then signing, TestFlight, final icon and name. Milestones 5–7 are post-v1. Details live in `docs/PLAN.md`, `docs/ACCESSIBILITY.md` and `docs/RELEASE.md`; keep this section short.

Layout:
- `Sources/PitchEngine`: pitch maths, MPM detector, tracker, ring buffer, `AudioCaptureService` (Swift package).
- `Sources/TunerCore`: `TunerLogic` state machine, copy/formatting, `Instrument`/`Tuning`, bundled `Resources/library.json`, derived `TunerPages`, SwiftData `InstrumentStore`. All unit-tested with `swift test`.
- `App/`: SwiftUI app (`RootView` pager, `TunerView`, `TunerEngine`, library sheet, My instruments, settings sheet, `ReferenceTonePlayer`; standard-control wrappers in `Controls.swift`, colours in `Assets.xcassets`, check with `python3 tools/check_contrast.py`). Xcode project is generated from `project.yml` with `xcodegen` (not committed; re-run it after adding files).

**Open gate items (need a real device):** M1 real pluck recordings + on-device pitch check (fixtures are synthetic); M2 "tunes a real guitar faster than your current tuner app". Remind the user (also: audible reference tone, haptic) before TestFlight.

Commands:
- All tests: `swift test`
- One test: `swift test --filter PitchDetectorTests/lowEHasNoOctaveError`
- App build: `xcodegen generate && xcodebuild -project GuitarTuner.xcodeproj -scheme GuitarTuner -destination 'generic/platform=iOS Simulator' build`
- UI audit (several minutes): `xcodegen generate && xcodebuild test -project GuitarTuner.xcodeproj -scheme GuitarTuner -destination 'platform=iOS Simulator,name=iPhone 17'`
- Colour contrast: `python3 tools/check_contrast.py`
- Simulator launch args (debug): `-inMemory` fresh data each launch, `-demoHz 82.43` feed a fixed frequency instead of the mic, `-harness` raw pitch readout screen.

- `docs/PLAN.md`: product scope, instrument model, audio pipeline, app structure, milestones, open questions.
- `docs/DESIGN.md`: **source of truth for UI**: tokens, exact measurements, copy strings, behavior rules, accessibility. Where it disagrees with the PNGs in `docs/design/`, DESIGN.md wins. Use its exact copy text (e.g. hints, status labels) and values, don't approximate.

Signing and bundle id:
- `com.example.guitartuner` is a placeholder; the final bundle id is not decided. Don't put a personal or company id in the repo without asking.
- Device installs: override on the `xcodebuild` command line (`PRODUCT_BUNDLE_IDENTIFIER`, `DEVELOPMENT_TEAM`). Reuse the same temporary id so the app on the phone keeps its data.
- The Xcode project is regenerated, so permanent signing settings belong in `project.yml`, not in Xcode.

## Stack constraints

- UI uses standard Apple controls with system font and `ink` tint (DESIGN.md §1); custom only for the note display, meter, string buttons and instrument chips.
- Native Swift + SwiftUI, iOS 17+ (iOS 18 is an open question). No third-party dependencies in the audio path; pitch detection is written in-house on AVAudioEngine + Accelerate (`vDSP`).
- Font: system font with system text styles (DESIGN.md §1); no bundled fonts. Colors: Apple's semantic colours for neutrals (`Theme.swift`); accessible green, orange and grey text in the asset catalog.

## Architecture

**Instrument model: three distinct concepts.**
- `Instrument`: what the user owns (name, family, tuning, optional detection profile).
- `Tuning`: ordered string pitches as note+octave (e.g. E2). Frequencies are always computed as `440 × 2^(n/12)` with a configurable A4 reference (432–446 Hz); never hard-code Hz.
- `TunerPage`: **derived, never stored.** Pages are the user's instruments grouped by the tuning's exact pitch list. Two instruments share a page only if every string matches; retuning one moves it to another page automatically. A "Group identical tunings" setting off = one page per instrument. A group of guitars is named "Guitar"; a single instrument uses its short name.
- New instruments/tunings must be pure data (bundled library is JSON; user data in SwiftData), with no code changes.

**Audio pipeline (off main thread):** `AVAudioSession` `.measurement` mode → `AVAudioEngine` tap at 48 kHz, 1024-sample buffers → ring buffer, every 1024 samples analyze the latest 4096 → RMS noise gate → MPM via FFT autocorrelation with parabolic interpolation, search range limited to the current page (at most 60–1400 Hz) to avoid octave errors → clarity gate → median of 5 readings + light exponential smoothing → cents = `1200 × log2(f / f_target)`.

**Components:** `AudioCaptureService` (session, permissions, interruptions/route changes), `PitchDetector` (pure function, unit-tested with generated sines and recorded pluck fixtures), `TunerEngine` (`@MainActor @Observable`, one mic session shared by all pages, a `TunerLogic` per page, ~30 Hz updates), `InstrumentStore` (SwiftData + bundled JSON library). Views: `TabView(.page)` pager with a fixed "Add instrument" page last, library as `.sheet`, My instruments as full-screen modal, meter via `Canvas`/Shapes.

## Key behavior rules

- In tune = |cents| ≤ 3; flat < −3; sharp > +3. Target accuracy ±1 cent, stable reading within 150 ms.
- Auto mode: target = nearest string on the page, selection follows it. Manual: target = tapped string, detection never changes selection.
- Below noise gate: hide needle head, show "—", hint "Play a string."
- State must never rely on color alone (needle position, label, and cents text all carry it).
- Use a true minus sign (−) in displayed cents. One light haptic on entering the in-tune zone, no repeat until it leaves. With VoiceOver on, off-pitch strings also give repeating direction pulses (soft = flat, sharp double = sharp).
- Tests must assert ±1 cent on steady notes and no octave errors on low E (82.41 Hz).
