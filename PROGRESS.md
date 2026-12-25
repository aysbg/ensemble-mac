# PROGRESS — final

## Status: COMPLETE (Phases 1–4, deliverables in place)

## Preflight
- Xcode 27.3, Swift 6.4.4, macOS 27.3 arm64, >400 GiB free, web search available. PASS.
- `screencapture` and System Events denied (no TCC human). Workarounds: in-app theme-frame snapshot + in-process NSEvents/AX. No app permission dialogs needed.
- Displays during QA: PA32QCV 3008×1692 + built-in 1728×1117 at −1728. Geometry union path exercised.

## Phase 1 — complete
- 40 raw ideas, 6 shortlisted, 8+ searches each; 5 rejected for direct equivalents.
- Survivor: window sonification. Two prototypes (Ensemble vs Harp). Ensemble chosen. Evidence: `UNIQUENESS.md`, `prototypes/`.

## Phase 2 — complete
- 3 rendered directions in `design/mockups/`; The Living Score chosen.
- Brief: `DESIGN_BRIEF.md` (with as-built notes). 20 decisions: `DECISIONS.md`.

## Phase 3 — complete
- Swift/SwiftUI/AppKit app built with xcodegen; source in `Ensemble/`; generated `Ensemble.xcodeproj`.
- Features: live window voices, 4 moods, hold, select/solo, play/pause, volume, AI program note + title (Foundation Models) with field-note fallback, status-item panel, custom icon, light/dark, full-screen freeze, compact rail, empty/error/no-AI states, menus, shortcuts, VoiceOver labels, Reduce Motion branches, persistence.
- No permissions, no account, no network.

## Phase 4 — complete
- Unit tests: **50 pass** (`xcodebuild ... test`), logs `docs/qa/unit-tests.log`.
- Full active self-test: **43 PASS** including AX press and status panel buttons (`docs/qa/selftest-full-ax.log`).
- Final unattended self-test: **27 PASS / 0 FAIL / 2 explicit SKIP** (AX checks skipped because host refused activation; same build, earlier active run covers them). `docs/qa/selftest-final.log`.
- Self-test coverage: main window, audio running, Space pause/resume, H hold/release, S solo/release, Esc, keys 1–4, Score/Mood menus, AX play/pause/mood/voice/solo/clear, posted mouse click, status item panel open, panel Pause/Hold/Dusk/Sunroom, close main window + reopen from panel.
- Visual QA: 5 rounds logged in `ISSUES.md`; 20 issues fixed, 11 open limitations documented.
- Edge cases checked: empty, min 900×620, large 1680×1040, dark/light, no-AI fallback, audio-error injection, paused, held, solo, 8-voice cap (10 helper windows + real windows → 8 voices), full-screen freeze + round-trip, persistence across relaunch, menu bar light/dark, Reduce Motion off override + motion sequence.
- Performance: Release idle top samples **4.4–4.9%** (1 s), ~**15.8%** with a window moving, RSS ~104 MB (`docs/qa/performance.log`). Fixed 23% idle CPU caused by trail idle equality bug and optimized synth trig.
- Release build: **`dist/Ensemble.app`** (arm64, ad-hoc signed, Info icon, Foundation Models framework linked). Launches via `open`; in-app snapshot from Release exit 0.
- Clean checkout build/test: `build/clean-checkout` cloned at commit `592afb2`; `xcodegen generate` exit 0; **50 tests pass**; Release build success; zero Swift warnings; log `docs/qa/clean-build.log`.
- Screenshots curated in `shots/01`–`18`; raw QA in `shots/raw/` (ignored).

## Final known limitations (all in ISSUES.md / NEEDS_HUMAN.md / README)
- Unattended host refused app activation in final session; AX-only self-test checks skipped there (full active log preserved).
- XCUITest runner could not load its bundle on this Xcode 27; removed.
- Subjective audio listen, sleep/wake, and full human VoiceOver walk-through remain human checks.
- Preview window `icon_1024.png` left open (Preview ignored AppleEvent close; no force-quit).
- Xcode emits one non-source `appintentsmetadataprocessor` diagnostic; no Swift compiler warnings.
- macOS 27+ only; unsandboxed local build; synth is intentionally simple ambient.

## Deliverables
- Source + Xcode project: `Ensemble/`, `Ensemble.xcodeproj`, `project.yml`, `EnsembleTests/`
- Built app: `dist/Ensemble.app`
- Icon: `Ensemble/Resources/Assets.xcassets/AppIcon.appiconset/` + `shots/16-app-icon.png`
- Screenshots: `shots/01`–`18`
- README, DESIGN_BRIEF, UNIQUENESS, ISSUES, DECISIONS, NEEDS_HUMAN, PROGRESS
- QA logs: `docs/qa/`
