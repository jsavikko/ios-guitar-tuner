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

- [ ] **You:** choose a license and add `LICENSE` (nothing is added yet). Recommendation: **Apache-2.0** (or MIT if you prefer brevity). Both work with App Store distribution; Apache-2.0 adds an explicit patent grant. Avoid GPL/AGPL for an App Store app, because the App Store terms conflict with the GPL; MPL-2.0 is the copyleft option that does work if you want modifications to the files themselves kept open.
- [ ] **You:** before making the repository public, check with Futurice who owns the code and whether the Futurice name and green may be used (see `docs/THIRD_PARTY.md`).
- [ ] Add the Manrope OFL text and notice (TODO in `docs/THIRD_PARTY.md`).
- Third-party components: only Manrope (OFL 1.1), documented in `docs/THIRD_PARTY.md`.

## Design TODOs

- [ ] **Check light-mode contrast:** `offPitch` (#FF8064) and `tickMinor` (#C4B8AB) on Off-white are 2.4:1 and 1.9:1, below the 3:1 guideline for graphics. Kept as designed; state is also carried by the label, cents text and needle position. Revisit with a designer (`tools/check_contrast.py` lists them as notes).
- Dark palette confirmed (Oct 2026).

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

Follow what I play (setting is stored, behaviour not built), alternate tunings per instrument (tuning menu is inert), widget and Shortcuts, strobe display.
