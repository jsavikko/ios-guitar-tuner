# Accessibility

Targets and rationale: `docs/PLAN.md` "Accessibility and compliance". This file is the working record: conformance table, EN 301 549 mapping, test script and the public statement. Update it in the same commit as any UI change.

- **Audit basis (6 Nov 2026):** code review of `App/` and `Sources/TunerCore` at commit `3b7728c`, plus `tools/check_contrast.py`. **No on-device run yet**, so anything that needs one is "Not yet verified". Milestone 4a task 8 replaces those with real results.
- **Standards:** WCAG 2.2 Level A and AA (includes 2.0 and 2.1) read through WCAG2ICT; EN 301 549 clauses 5, 11, 12; Apple HIG and Nutrition Labels. Clause numbers and Apple criteria are checked against the live texts before the statement is published (PLAN risk "Standards drift").

Status values: **Implemented, verify** (fix is in the code, needs the on-device check), **Supports**, **Partially**, **Does not support**, **N/A** (reason given), **Not yet verified** (interim; none may remain at the 4a gate).

## Common tasks

These are what the Nutrition Labels are judged on. Each must work with VoiceOver, Voice Control, Larger Text, Switch Control and Full Keyboard Access on its own.

| # | Task | Notes from audit |
| --- | --- | --- |
| T1 | Grant microphone access; recover from denied/interrupted | Message and "Open Settings"/"Try again" button exist. Change is not announced (see 4.1.3). |
| T2 | Read note, cents, state; tune a string | One combined VoiceOver value, refreshed at most once per second. Too slow to tune by; no non-visual feedback except one light haptic on entering in tune. |
| T3 | Select a string manually | Buttons with selected trait. |
| T4 | Switch pages, including Add | System page control (adjustable, labelled with the page name), so there is a non-swipe route. |
| T5 | Add, remove, reorder instruments | Standard list: a Move up / Move down menu on each row, Edit mode handles, press and hold to drag, and accessibility actions. |
| T6 | Play and stop the reference tone | Label-in-name fixed (2.5.3). |
| T7 | Change settings | Standard form with stepper and switch. Not yet verified at large text. |

## Standard controls (Dec 2026)

Most controls are now stock Apple components (DESIGN.md §1). Statuses below that mention VoiceOver, Voice Control or large text were set against the earlier custom controls and need the on-device run. Apple's 44 pt guidance is not met by the system segmented control, stepper and page control; this is an accepted exception.

## WCAG 2.2 conformance (A and AA)

Read through WCAG2ICT: "web page" means the screen or view, and criteria about sets of pages or markup are N/A or reinterpreted.

### 1 Perceivable

| SC | Status | Evidence / gap | Fix |
| --- | --- | --- | --- |
| 1.1.1 Non-text content | Supports | Meter, ticks, pill and decorative drawing are hidden; the reading area has one label and value. Icon buttons have labels. | |
| 1.2.1–1.2.5 Time-based media | N/A | No prerecorded or live video, no speech audio. The reference tone is a sound, not media with content. | |
| 1.3.1 Info and relationships | Implemented, verify | Page titles, section titles and sheet titles carry the heading trait; Auto/Manual is a labelled group. |  |
| 1.3.2 Meaningful sequence | Not yet verified | Reading order of the tuner screen with VoiceOver. | 4a-8 |
| 1.3.3 Sensory characteristics | Supports | Copy names controls by name, not colour or shape (check again when milestone 5/6 copy lands). | |
| 1.3.4 Orientation | Implemented, verify | Portrait and both landscape orientations supported; landscape has a two-column tuner layout and every screen scrolls when height is short. |  |
| 1.3.5 Identify input purpose | N/A | No user-data inputs. | |
| 1.4.1 Use of color | Supports | Status icon and text (always both shown), cents text and needle position carry the state. | |
| 1.4.2 Audio control | Not yet verified | Reference tone is user-started with a Stop control; auto-stop and interaction with VoiceOver speech to be confirmed. | 4a-6 |
| 1.4.3 Contrast (minimum) | Supports | `check_contrast.py` passes all text pairs in light, dark and Increase Contrast variants. | |
| 1.4.4 Resize text | Implemented, verify | Note, octave and meter labels now scale (largeTitle, title, caption2 curves, shrink-to-fit on the note); layout allows up to AX5, with 3-per-row string buttons at accessibility sizes and a ScrollView fallback. |  |
| 1.4.5 Images of text | N/A | No images of text. | |
| 1.4.10 Reflow | Implemented, verify | Tuner, Add page and Settings fall back to scrolling; My instruments and the library already scroll. UI audit runs at AX5. |  |
| 1.4.11 Non-text contrast | Supports | Ticks `systemGray` 3.3:1, green needle 4.5:1 and orange needle 4.5:1 on light background; all graphics checked at 3:1 in four appearances by `tools/check_contrast.py`. The ±3 cent band is supplementary (also stated by label and cents text). Fixed in 4a task 2. | |
| 1.4.12 Text spacing | N/A | Applies to markup text with user style overrides; not available in native views. | |
| 1.4.13 Content on hover or focus | N/A | No hover or focus popups. | |

### 2 Operable

| SC | Status | Evidence / gap | Fix |
| --- | --- | --- | --- |
| 2.1.1 Keyboard | Not yet verified | Needs a Full Keyboard Access pass, including the sheets and the reorder list. | 4a-8 |
| 2.1.2 No keyboard trap | Not yet verified | Same pass. | 4a-8 |
| 2.1.4 Character key shortcuts | N/A | None. | |
| 2.2.1 Timing adjustable | Supports | No time limits in v1. Milestone 6 banner/toast are specified to persist for AT users. | |
| 2.2.2 Pause, stop, hide | Supports | The live meter is essential information; no other moving content. | |
| 2.3.1 Three flashes | Supports | No flashing. Milestone 7 caps the strobe. | |
| 2.4.1 Bypass blocks | N/A | No repeated blocks across pages (WCAG2ICT). | |
| 2.4.2 Page titled | N/A | Native screens; sheets have visible titles. | |
| 2.4.3 Focus order | Not yet verified | VoiceOver and keyboard order. | 4a-8 |
| 2.4.4 Link purpose | Supports | Buttons are named by purpose. | |
| 2.4.5 Multiple ways | N/A | Not a set of pages. | |
| 2.4.6 Headings and labels | Implemented, verify | Heading traits added (see 1.3.1). |  |
| 2.4.7 Focus visible | Not yet verified | Custom buttons use `.buttonStyle(.plain)`; the Full Keyboard Access focus ring needs checking. | 4a-8 |
| 2.4.11 Focus not obscured | Supports | No sticky overlays today; revisit with the milestone 6 banner. | |
| 2.5.1 Pointer gestures | Supports | Swiping pages has the page indicator buttons; no path-based or multi-finger gestures. | |
| 2.5.2 Pointer cancellation | Supports | Standard SwiftUI buttons act on release. | |
| 2.5.3 Label in name | Implemented, verify | Reference tone: name "Ref. tone"/"Stop reference tone" plus Voice Control input labels. Strings: "E2, string 6" matches the visible order. |  |
| 2.5.4 Motion actuation | N/A | No motion input. | |
| 2.5.7 Dragging movements | Implemented, verify | Each row in My instruments has a single-tap menu with Move up / Move down, besides dragging. |  |
| 2.5.8 Target size (minimum) | Supports | Custom controls are at least 44 × 44 pt. Standard segmented control, stepper and page control use system sizes (about 32 pt high), above the 24 px minimum. |  |

### 3 Understandable

| SC | Status | Evidence / gap | Fix |
| --- | --- | --- | --- |
| 3.1.1 Language of page | Supports | English only; development region set. Localization is open in the plan. | |
| 3.1.2 Language of parts | N/A | Single language. | |
| 3.2.1 On focus | Supports | Focus changes nothing. | |
| 3.2.2 On input | Supports | Only the user's actions change screens. Milestone 6's automatic jump is opt-in with undo. | |
| 3.2.3 Consistent navigation | Supports | Same top bar and page indicator on each page. | |
| 3.2.4 Consistent identification | Supports | Same names for the same controls. | |
| 3.2.6 Consistent help | N/A | No help mechanism yet; revisit if one is added. | |
| 3.3.1 Error identification | Supports | Microphone errors are text. Custom tuning validation arrives in milestone 5. | |
| 3.3.2 Labels or instructions | Supports | Controls are labelled. | |
| 3.3.3 Error suggestion | Supports | Messages say what to do ("Try again", "Open Settings"). | |
| 3.3.4 Error prevention | N/A | No legal, financial or irreversible data. | |
| 3.3.7 Redundant entry | N/A | No multi-step entry. | |
| 3.3.8 Accessible authentication | N/A | No authentication. | |

### 4 Robust

| SC | Status | Evidence / gap | Fix |
| --- | --- | --- | --- |
| 4.1.2 Name, role, value | Implemented, verify | Auto/Manual group named "String selection"; selected traits on strings and segments. |  |
| 4.1.3 Status messages | Implemented, verify | Microphone problems and entering in tune are announced when VoiceOver is on (state changes only). |  |

4.1.1 Parsing is obsolete in WCAG 2.2.

## Apple features beyond WCAG

| Feature | Status | Notes |
| --- | --- | --- |
| VoiceOver | Implemented, verify | Labels, values, headings, announcements and haptic direction pulses (flat: one soft pulse; sharp: two sharp pulses; in tune: one light tap) are in; needs a real user. |
| Voice Control | Implemented, verify | Label-in-name fixed; check with Show names / Show numbers. |
| Larger Text | Implemented, verify | All text scales to AX5; check clipping on device. |
| Dark Interface | Supports | Light and dark colour variants exist. |
| Differentiate Without Color Alone | Implemented, verify | The status always has an icon and text; the icon shape differs for in tune, flat and sharp. |
| Sufficient Contrast | Supports | 4.5:1 text and 3:1 graphics in four appearances. Confirm visually on device. |
| Reduced Motion | Supports | Needle easing and the page-indicator animation are disabled with Reduce Motion; the pager transition is system-owned. To confirm on device. |
| Captions, Audio Descriptions | N/A | No video or speech media; decide how to declare it per Apple's guidance at submission. |
| Bold Text | Implemented, verify | All text uses the system font, which follows the setting. |
| Button Shapes, Reduce Transparency | Not yet verified | Controls have visible outlines or fills; no transparency apart from the decorative band. |

Nutrition Labels may be claimed only for rows that are Supports after the 4a manual run.

## EN 301 549 mapping

Clause numbers follow v3.2.1; verify against the standard text before publishing.

| Clause | Requirement | Status | Evidence |
| --- | --- | --- | --- |
| 5.1 Closed functionality | Not closed | N/A | Runs on iOS with assistive technology available. |
| 5.2 Activation of accessibility features | Platform features not disrupted | Supports | Uses system settings; no overriding. |
| 5.3–5.4 Biometrics; preservation of accessibility info | | N/A | None used; no conversion of content. |
| 5.5–5.9 Operable parts, locking controls, key repeat, simultaneous actions | | Supports | Standard controls; no simultaneous actions. Verify discernibility with Button Shapes. |
| 6, 7, 8, 13 Voice, video, hardware, relay | | N/A | Not provided. |
| 9, 10 Web, non-web documents | | N/A / see 12.1 | Not a web product. |
| 11.1–11.4 Software perceivable/operable/understandable/robust | Via WCAG A/AA | See table above | |
| 11.5 Interoperability with assistive technology | Uses platform accessibility API | Implemented, verify | Custom controls need verification (4a-8). |
| 11.6–11.7 Documented features; user preferences | Honour platform preferences | Partially | Dynamic Type, Bold Text, Reduce Motion and Increase Contrast honoured in code; not verified on a device. |
| 12.1 Product documentation | Accessible docs | Supports | Markdown in the repository; the statement below. |
| 12.2 Support services | Accessible support channel | **Open** | Needs a published feedback channel (4a-9). |

## Manual test script

Run on a real iPhone before each release. Record date, device, iOS version and outcome per line in the release notes. For every item, perform tasks T1–T7.

1. **VoiceOver:** swipe through the tuner screen: order is top bar, title, reading, strings, controls. Tune a string by ear plus VoiceOver only. Hear microphone problems when they appear (deny permission, then retry). Reorder pages with Move up/down.
2. **Voice Control:** "Show names" and "Show numbers": every control can be tapped by its visible name ("Ref. tone", "Auto", "String 3").
3. **Switch Control:** all controls reachable; page change and reorder possible (Edit mode in My instruments).
4. **Full Keyboard Access:** Tab through everything, focus ring visible, sheets can be closed, no trap.
5. **Larger Text:** every size up to AX5, with Bold Text: nothing clipped; note and meter readable; scroll works.
6. **Increase Contrast, Dark Interface, Differentiate Without Color, Reduce Transparency, greyscale:** state is clear without colour; ticks and needle visible.
7. **Reduce Motion:** needle does not animate; no motion beyond system page transitions.
8. **Orientation:** landscape (once supported) at default and large text.
9. **Audio:** reference tone with VoiceOver speaking: tone stops from the button; detection is not disturbed by speech.
10. **Hearing:** all tuning feedback available without sound (meter, label, haptic).

Automated checks (milestone 4a task 7): `performAccessibilityAudit()` UI tests, `python3 tools/check_contrast.py`, `swift test` for copy and spoken-value strings.

## Accessibility statement (draft)

Guitar Tuner aims to meet WCAG 2.2 Level AA and EN 301 549 for non-web software on iOS. **Current state:** partly conforming; known gaps are listed above and are being fixed before the first release. Last assessed: 6 Nov 2026 (code review; device testing pending).

**Feedback:** to report an accessibility problem or request an alternative, open an issue in the project repository, or contact the maintainer. *(TODO: add the public issue-tracker link and contact address when the repository is public.)* Reports are acknowledged and the target response time is stated here once the channel exists.

## Open items that need the maintainer

Collected during milestone 4a; none can be done from the code alone.

1. **On-device test run** (manual script above) with VoiceOver, Voice Control, Switch Control, Full Keyboard Access, AX5 text, Increase Contrast, Differentiate Without Color, Reduce Motion, landscape. Record results here.
2. **UI audit tests fail.** 95 findings on the iOS 27.0 simulator (triaged 31 Dec 2026; the test now prints an `AUDIT|` line per finding with the element, when the audit gives one).
   - 73 "Dynamic Type font sizes are partially unsupported": treated as false positives. They include standard controls; the tuner text above the fold grew when the size was changed with the app running, and the other screens scale when launched at AX5.
   - 18 "Text clipped": 14 on the tuner page at AX5, no element named, nothing clipped in scrolled screenshots; 2 on the Settings A4 footer, which shows in full; 2 on My instruments at default size, no element named (not explained).
   - 4 "Potentially inaccessible text" on Settings: no element named (not explained; check with VoiceOver on a device).
   - Found by screenshots at AX5, not by the audit, and fixed: quick-add buttons ran off the Add page; instrument names broke mid-word in My instruments.
   Run with `xcodebuild test -scheme GuitarTuner -destination 'platform=iOS Simulator,name=<device>'`.
3. **Daily VoiceOver user** to tune all six strings (the 4a gate); ideally also a Deaf or hard-of-hearing musician. Check the haptic direction pulses feel distinct and whether VoiceOver speech disturbs detection.
4. **Visual approval** of the darker meter ticks and the new `offPitchGraphic` needle colour (with a designer), and of the landscape layout.
5. **Bold Text:** check on a device that all text follows the setting (system font since 29 Dec 2026).
6. **Public feedback channel** (issue tracker link and contact) for the statement and EN 301 549 clause 12.2, once the repository is public.
7. **Nutrition Labels:** after item 1, declare only the verified features in App Store Connect; decide how to declare Captions and Audio Descriptions (no media).
8. **Check the live texts:** current EN 301 549 version and clause numbers, and Apple's Nutrition Label criteria, then note the date here.
9. **Optional:** a setting to turn haptic guidance on without VoiceOver (needs a `TunerSettings` field and a toggle row; not added to avoid a model change).
10. **Localization** decision (English only now).
