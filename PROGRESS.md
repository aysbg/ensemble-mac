# PROGRESS

## Preflight (2026-12-25)
- Xcode 27.3 (27C47), Swift 6.4.4, macOS 27.3 arm64. PASS.
- Disk: 417 GiB free. PASS.
- Web search: available. PASS.
- Launch app: `open -a TextEdit` works. PASS.
- Screen capture: `screencapture` fails with "could not create image from display" (no Screen Recording permission). WORKAROUND: in-app self-snapshot via `bitmapImageRepForCachingDisplay` / `ImageRenderer`, written to PNG by a launch-argument debug harness. It captures the real running app window without TCC screen recording.
- UI scripting: `osascript` System Events keystroke/accessibility denied (1002 / -1719). WORKAROUND: in-process local key monitor + launch-argument automation driver + XCTest/XCUITest. No permission needed.
- No human available for TCC dialogs. Chosen idea requires no permissions.

## Phase 1 — complete
- 40 raw ideas, 6 shortlisted, 8+ searches each. See UNIQUENESS.md.
- 5 shortlisted ideas dropped: existing direct equivalents.
- Survivor family: window sonification. Two interaction prototypes built and run (`prototypes/WindowLab.swift`):
  - "Ensemble" (ambient continuous voices from open windows): rendered 6.0s float WAV, RMS 0.0869, peak 0.2396, 3 real windows mapped to MIDI/pan.
  - "Harp" (cursor strums across windows): rendered 8.0s WAV; repeated plucks, more toy-like, less useful for repeated listening.
- Decision: **Ensemble** — turns open windows into a living ambient score. No equivalent found.

## Phase 2 — in progress
- 3 rendered visual directions in `design/mockups/`: A The Living Score, B Oscilloscope, C Blueprint.
- Chosen: A. Warm paper, editorial serif, live sonic field, on-device program note.
- Design brief pending in documents.

## Next
- Scaffold Xcode project (xcodegen), implement core, tests, snapshots, automation.
