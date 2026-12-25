# Ensemble

**Ensemble turns the open windows on your Mac into a living ambient score.** Each window becomes a voice: higher on screen is higher in pitch, left/right is stereo place, and a larger window has more body. Move a window and its voice glides; close it and the voice fades out. On-device AI writes a short program note for the piece from your open apps.

It is not a window manager, music player, chat client or system monitor. It reads the WindowServer's window geometry and plays music from it. **No permissions, no account, no network.**

![Ensemble live in light appearance](shots/01-live-light.png)

## What it feels like
Warm paper, ink, a serif title, four moods, and a field that mirrors your desktop as a score. The signature moment takes ten seconds: drag any real window across the screen and its voice card moves with it, its note changes, and the sound glides. Resize it for more body; close it and the voice fades. The built-in program note is written locally by Apple's Foundation Models when available; otherwise a deterministic field note names the scale and apps.

| Dark | Selected voice |
|---|---|
| ![Dark appearance](shots/02-live-dark.png) | ![Selected voice](shots/03-selected-voice.png) |

## How to use
1. Open **Ensemble** and at least one other app window. On a quiet desktop, press **Open a TextEdit window**; it creates a starter document in the app's temporary folder and opens it.
2. Move a real window: the chip follows its screen position. Up/down changes pitch, left/right changes stereo, size changes body. The music glides while you drag.
3. Click a voice chip to inspect it in the rail. Press **S** to solo it; **Esc** clears selection.
4. Press **Space** to pause, **H** to hold the current chord (windows keep moving; the chord stays frozen), **1–4** for moods, **R** to request a fresh program note.
5. Close the main window: Ensemble keeps playing and stays in the menu bar. Click its pane-and-bars glyph to open the panel (play/pause, hold, moods, Open Ensemble, Quit). **Open Ensemble** reopens the closed window.

### Controls
| Action | Key / gesture |
|---|---|
| Play / pause | `Space` · `⌘P` |
| Hold / release chord | `H` · `⇧⌘H` |
| Select a voice | Click its chip |
| Solo / release selected voice | `S` · `⇧⌘S` |
| Clear solo + selection | `Esc` · `⌥⌘C` |
| Mood | `1` Sunroom · `2` Dusk · `3` Deep · `4` Playful · `⌘]` / `⌘[` |
| Fresh program note | `R` · `⌘R` |
| Menus | **Score** and **Mood** in the menu bar |
| Menu bar panel | Click the status item (survives window close) |

### Moods
| Mood | Scale | Palette |
|---|---|---|
| **Sunroom** | D major pentatonic, D3–D6 | bell, glass, felt piano, mallet |
| **Dusk** | A minor pentatonic, A2–A5 | strings, piano, glass, pad |
| **Deep** | G minor pentatonic, G2–G5 | drone, felt piano, bass, pad |
| **Playful** | G major pentatonic, G3–G6 | mallet, pluck, bell, glass |

Any mixture of windows is consonant because every mood is pentatonic. Voices are capped at the 8 largest windows to keep dense desktops readable and the mix calm.

### More states
| Held chord | Solo |
|---|---|
| ![](shots/04-held-chord.png) | ![](shots/05-solo-voice.png) |
| **Dusk + on-device note** | **Field-note fallback (no Apple Intelligence / AI disabled)** |
| ![](shots/06-dusk-mood.png) | ![](shots/09-field-note.png) |
| **Empty stage** | **Audio error + retry** |
| ![](shots/07-empty-stage.png) | ![](shots/08-audio-error.png) |
| **Minimum window 900×620** | **Large window, dark** |
| ![](shots/10-min-window.png) | ![](shots/11-large-window.png) |

### Menu bar panel, full screen, motion
| Menu bar — light | Menu bar — dark |
|---|---|
| ![](shots/12-menu-bar-light.png) | ![](shots/13-menu-bar-dark.png) |

- **Full screen:** native full screen puts the app in its own Space; WindowServer no longer lists other apps' windows. Ensemble keeps the last live ensemble audible and marks it **FROZEN** / “Full-screen score”. Leaving full screen resumes live scanning. See `shots/14-fullscreen-frozen.png`.
- **Motion:** chips spring to new positions; comet trails hold the last 2.4 s and fade after 0.9 s at rest. `design/motion-sequence.png` / `shots/15-motion-sequence.png` is a 12-frame in-app capture of a real helper window moving. Reduce Motion (system setting) hides trails and removes spring/press animations.
- **App icon:** `shots/16-app-icon.png`; source generator in `Tools/generate_icon.py`; all macOS sizes are built into `Assets.car`.

## How it works (short)
- **Window scan:** `CGWindowListCopyWindowInfo(.optionOnScreenOnly)` at 8.3 Hz. Keeps layer-0, visible, non-system windows at least 120×80 pt; skips own PID, Dock/Control Center/Spotlight/loginwindow/etc. Window **titles are never read** (they require Screen Recording). App name + bundle ID + pid come from `NSRunningApplication`.
- **Mapping:** normalized center in the union of active displays → MIDI scale degree (three octaves), pan (−0.92…+0.92), gain from sqrt(area), stable FNV-1a hash per bundle ID for colour/instrument. Trails are 24 normalized points with idle fade.
- **Synth:** custom `AVAudioSourceNode` + `AVAudioUnitReverb` (large hall, 27% wet). Per-voice 4-harmonic additive oscillator, instrument-specific harmonic weights, slow vibrato and shimmer, constant-power pan, 1.35 s linear attack / 1.9 s release, soft saturation. 12 slots so old voices can fade while new ones enter. `AVAudioEngineConfigurationChange` triggers a restart; failure surfaces the AUDIO ERROR state.
- **AI program note:** `FoundationModels` (`@Generable` title + note) only when `SystemLanguageModel.default.availability == .available`; prompt includes mood, scale and unique open apps. Result cleaned and capped (title ≤ 54 chars, note ≤ 220). Everywhere else the deterministic field note is shown and labelled **FIELD NOTE**. Music never waits for AI.
- **UI:** SwiftUI (`@Observable` AppModel, Canvas staff/trails, custom layout) hosted in an AppKit `NSWindow` (hidden title bar, full-size content) with an AppKit `NSStatusItem` + `NSPopover` panel.
- **Persistence:** mood, volume and play state in `UserDefaults`; window frame via AppKit. Preferences are local only.

## Build and test
Requirements: macOS 27, Xcode 27, `xcodegen` (`brew install xcodegen`) only if you want to regenerate the project. No third-party packages.

```bash
xcodegen generate
# Unit tests (50)
xcodebuild -project Ensemble.xcodeproj -scheme Ensemble -configuration Debug \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData test
# Release app
xcodebuild -project Ensemble.xcodeproj -scheme Ensemble -configuration Release \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData build
open build/DerivedData/Build/Products/Release/Ensemble.app
```

A Release build is already at **`dist/Ensemble.app`**. The generated `Ensemble.xcodeproj` is checked in; `project.yml` is the source of truth.

### QA harness
```bash
source Tools/qa.sh
qa_selftest                     # keys, menus, mouse click, AX, status panel, reopen
qa_snapshot hero default light  # real window snapshot via in-app cacheDisplay
```
- `--self-test` posts real `NSEvent`s through the app's local key monitor, invokes real menu actions, clicks the play button with posted mouse events, presses accessibility buttons, opens the real status item popover, and closes/reopens the main window. It writes a report to `$ENSEMBLE_QA_REPORT`.
- `--snapshot <path>` / `--sequence <dir>` capture the real theme frame with `bitmapImageRepForCachingDisplay` (no Screen Recording permission) under a scenario (`default`, `select`, `solo`, `hold`, `mood-dusk`, `mood-deep`, `mood-playful`, `pause`, `error`, `empty`).
- A small external helper, `Tools/StageWindow.swift`, creates real WindowServer windows and moves one on a timer for the signature-interaction and motion-sequence checks.
- Full evidence: `docs/qa/selftest-full-ax.log` (43 passes, all AX + panel checks while active), `docs/qa/selftest-final.log` (27 pass / 0 fail / 2 explicit SKIP because the unattended host refused activation), `docs/qa/unit-tests.log`, `docs/qa/performance.log`, `docs/qa/contrast.md`, `ISSUES.md`.

## Honest strengths and weaknesses
**Strengths**
- One clear idea, obvious in seconds, with a physical, Mac-only hook: real window geometry → real-time sound. No equivalent product was found in extensive searches (`UNIQUENESS.md`).
- No permissions, no account, no network; AI is local and optional; the program note is a natural part of the concert-score concept, not a chat box.
- Distinct identity: warm paper/ink editorial score, custom serif hierarchy, custom icon, physical motion, light/dark, compact and full-screen layouts, real menus, shortcuts, menu bar panel, accessible labels and tested contrast.
- Honest failure/fallback states and deterministic tests for mapping, trails, layout, note cleanup, audio rendering and app state.

**Weaknesses**
- **The score reflects the current desktop/Space.** Switch Spaces and the ensemble changes; native full screen freezes rather than tracks other Spaces (labelled FROZEN). A user who wants all windows across all Spaces continuously would need a different window model.
- **Multiple windows from the same app share a name/icon.** Window titles are deliberately not read, so chips are distinguished only by note, pan and colour.
- **Simple synth.** It is an ambient additive pad/bell/pluck engine, not a sampler, DAW instrument or MIDI device. No recording/export, custom scales, per-voice volume or MIDI.
- **Subjective audio quality is unverified by ear** in this unattended run; offline tests prove signal/fade/pan and engine start, not taste. See `NEEDS_HUMAN.md`.
- **macOS 27+ only**, arm64 build; no universal binary, no sandbox, no notarization. These are documented tradeoffs for the current-OS, local-build scope.
- **XCUITest does not run on this Xcode 27 install** (runner bundle load failure). In-process self-test covers the interactions; the full AX self-test requires a host that yields activation and was preserved from an active run. The final unattended run explicitly skips AX-only checks when the host does not yield activation.
- **One Xcode tool diagnostic remains:** `appintentsmetadataprocessor` prints “Metadata extraction skipped, no AppIntents.framework dependency found” even with quiet warnings; there are **zero Swift compiler warnings**.
- **Long AI notes** are capped; at 900×620 a very long note may ellipsize at three lines (not observed in QA).
- **CPU:** Release steady idle measured 4.4–4.9% (top, 1 s samples) and ~15.8% with a window moving; RSS ~104 MB. Reasonable for a live audio synth, not zero.

## Needs human
All items from `NEEDS_HUMAN.md`:
1. Close the `icon_1024.png` window left open in Preview from staging (Preview ignored AppleEvent close; unrelated Preview windows were not touched).
2. Listen to the music on real speakers/headphones and judge balance, loudness and reverb.
3. Optionally turn system Reduce Motion off and move a real window to see the spring/trail motion live.
4. Check sleep/wake and audio-device switching on a real session.
5. Confirm full-screen FROZEN behavior and moving the app window across multiple displays.
6. Optional VoiceOver walk-through and a glance at the custom menu bar glyph in situ.

## More documents
- `DESIGN_BRIEF.md` — feeling, signature moment, typography, colour, motion, sound, icon, three visual directions, as-built notes.
- `UNIQUENESS.md` — 40 raw ideas, 6 shortlisted, 8+ searches each, closest products, prototypes, why Ensemble.
- `ISSUES.md` — every QA finding, fix, verification, open limitation, five QA rounds.
- `DECISIONS.md` — 20 decisions and tradeoffs.
- `PROGRESS.md` — running state of the build.
- `design/mockups/` — three rendered directions; `design/motion-sequence.png` — in-app motion frames.
- `prototypes/` — Phase 1 WindowLab prototype (ensemble vs harp) and probes.
- `shots/` — final screenshots (01–18); `docs/qa/` — logs and contrast/performance evidence.
