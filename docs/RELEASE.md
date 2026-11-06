# Release checklist and App Store draft

Status after milestone 4. Items marked **You** need your Apple Developer account, a decision, or a real device.

## Before the first TestFlight build

- [ ] **You:** pick the final app name and bundle id. Today: display name "Guitar Tuner", `com.futurice.guitartuner` (`project.yml`). Check the name is free in App Store Connect.
- [ ] **You:** set the signing team (`DEVELOPMENT_TEAM` in `project.yml`, or in Xcode after `xcodegen generate`) and create the app record in App Store Connect.
- [ ] **You:** replace the placeholder icon. `tools/make_icon.swift` generates a 1024 px meter motif; hand a final 1024×1024 PNG to `App/Assets.xcassets/AppIcon.appiconset/AppIcon.png`.
- [ ] **You:** run the device checks that gate milestones 1 and 2 (real pluck recordings per string, on-device tuning, audible reference tone, haptic on entering tune).
- [ ] Archive: `xcodebuild -project GuitarTuner.xcodeproj -scheme GuitarTuner -configuration Release -destination 'generic/platform=iOS' archive` (after setting the team), then upload from Xcode Organizer.

Verified here: Release build for the iOS device SDK compiles (unsigned); bundle contains `PrivacyInfo.xcprivacy`, Manrope, `ITSAppUsesNonExemptEncryption = NO`, iPhone-only, iOS 17.0 minimum. Debug launch arguments (`-demoHz`, `-inMemory`, `-harness`) are compiled out of Release.

## Open source

- License: **MIT** (`LICENSE`, copyright 2026 Janne Savikko). Compatible with App Store distribution. If the copyright holder should be Futurice instead, change the name in `LICENSE`.
- [ ] **You:** before making the repository public, check with Futurice who owns the code and whether the Futurice name and green may be used (see `docs/THIRD_PARTY.md`).
- [ ] Add the Manrope OFL text and notice (TODO in `docs/THIRD_PARTY.md`).
- Third-party components: only Manrope (OFL 1.1), documented in `docs/THIRD_PARTY.md`.

## Design TODOs

- [x] Light-mode contrast fixed in milestone 4a task 2 (`tickMinor` darkened, new `offPitchGraphic` for the needle, Increase Contrast variants). **You:** look at the darker ticks on a device and approve with a designer; the Orange pill is unchanged.
- Dark palette confirmed (Oct 2026).

## Accessibility (milestone 4a, blocks TestFlight)

Code work for tasks 1–7 is done; the open items for you are listed in `docs/ACCESSIBILITY.md` ("Open items that need the maintainer").

- [ ] `docs/ACCESSIBILITY.md` conformance table: no WCAG 2.2 A/AA criterion left unrated or "Does not support".
- [ ] Accessibility Inspector audit and `performAccessibilityAudit()` tests pass; `tools/check_contrast.py` passes.
- [ ] **You:** manual script run on a real device; a daily VoiceOver user tunes all six strings unaided.
- [ ] Accessibility Nutrition Labels declared in App Store Connect, only for verified features.
- [ ] Accessibility statement and feedback channel published (README and `docs/ACCESSIBILITY.md`).
- [ ] Re-check the current EN 301 549 version and Apple's label criteria; note the date.

## Privacy (App Store Connect "App Privacy")

- Data collected: **None.** Audio from the microphone is analysed on the device and never stored or sent.
- Tracking: No. No third-party SDKs, no network access.
- Microphone purpose string: "The microphone is used to hear the string you play and show how far it is from tune."
- Privacy manifest declares UserDefaults (reason CA92.1).

## Listing draft

**Name:** Guitar Tuner (30 characters max; alternatives needed if taken)
**Subtitle:** One page per tuning, no setup

**Promotional text:** Open, pluck, read. Guitar, classical, electric and guitalele, with a page for every tuning.

**Description:**
A fast, accurate tuner for stringed instruments. Pluck a string and see right away whether it is flat, sharp or in tune, to within a cent.

- Auto mode finds the string you are playing; Manual locks to the string you tap.
- One swipeable page per tuning. Classical, steel-string and electric guitars share a Guitar page; the guitalele gets its own. Add more from the library, and instruments with the same tuning join the same page.
- Reference tone for any string, so you can tune by ear too.
- Adjustable A4 reference from 432 to 446 Hz.
- Light and dark appearance, VoiceOver and large text supported.
- Works offline. The microphone is used only to hear your instrument; nothing is recorded or sent anywhere.

**Keywords:** guitar,tuner,tuning,guitalele,ukulele,bass,mandolin,chromatic,pitch,instrument

**Category:** Music. **Age rating:** 4+. **Price:** Free (decided; the project is open source).

## Screenshots (6.9" and 6.5" iPhone sets)

Suggested set, light and dark: tuner in tune (Guitar), tuner flat (Guitalele page), library sheet, My instruments. For simulator captures use launch arguments `-inMemory -demoHz 82.43` (in tune) or `-demoHz 79.5` (flat), and `xcrun simctl ui <device> appearance dark`.

## Known gaps carried to after v1

Follow what I play and alternate tunings are not in v1, so their controls are hidden: the tuning label has no chevron, and My instruments has no "Follow what I play" row (the setting is already stored). Widget and Shortcuts and the strobe display come later. See `docs/PLAN.md`.

## Behaviour added after the milestone 4 review

- Microphone problems (permission denied, interrupted, failed to start) replace the hint with a message and an "Open Settings" or "Try again" button.
- The microphone, reference tone and screen-awake override are released when the app goes to the background.
- Screen stays awake while a tuner page is listening (Settings > Keep screen on while tuning, default on), and locks as usual after 5 minutes without sound.
- Still to verify on a real device: interruption by a phone call, headphone/Bluetooth route changes, and the denied-permission flow after the user turns the microphone on in Settings and returns.
