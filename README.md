# Ensemble

**The open windows on your Mac become a live ambient score.**

Every window is a voice: higher on screen sounds higher, left/right sets its place in stereo, and a larger window has more body. Move a window and its voice glides; close it and the voice fades. On-device AI writes a short program note for the piece from your open apps.

No permissions. No account. No network.

![Ensemble live in light appearance](shots/01-live-light.png)

## What it does

- **Plays your desktop.** Reads only WindowServer geometry and app names — never window titles, files, or screen contents.
- **Always consonant.** Four pentatonic moods: Sunroom, Dusk, Deep, Playful. Any mix of windows sounds good together.
- **Feels physical.** Chiming additive synth with bell, glass, strings, felt piano, mallet and pad voices, spring-animated cards, and fading motion trails.
- **Writes a program note.** Foundation Models writes a title and one sentence on-device when Apple Intelligence is available; otherwise a deterministic field note names the scale and apps.
- **Lives everywhere.** Warm paper and ink design, light/dark, compact to large windows, keyboard shortcuts, native menus, a menu bar panel that survives closing the window, and a real full-screen mode.

| Dark | Selected voice |
|---|---|
| ![Dark appearance](shots/02-live-dark.png) | ![Selected voice](shots/03-selected-voice.png) |
| **Held chord** | **Solo** |
| ![Held chord](shots/04-held-chord.png) | ![Solo voice](shots/05-solo-voice.png) |
| **Dusk mood** | **Empty stage** |
| ![Dusk mood](shots/06-dusk-mood.png) | ![Empty stage](shots/07-empty-stage.png) |

**Motion:** move a window and its voice card and trail follow. A 12-frame capture from a real moving helper window:

![Motion sequence](design/motion-sequence.png)

| Menu bar — light | Menu bar — dark | Full screen — frozen |
|---|---|---|
| ![Menu bar light](shots/12-menu-bar-light.png) | ![Menu bar dark](shots/13-menu-bar-dark.png) | ![Full screen frozen](shots/14-fullscreen-frozen.png) |

## Try it

1. Build and open Ensemble (see below) with one or more other windows open. On a quiet desktop, press **Open a TextEdit window**.
2. Drag or resize a real window and listen: pitch follows vertical position, pan follows horizontal position, body follows size.
3. Click a voice card to inspect it; press **S** to solo, **Esc** to clear.

| Action | Shortcut |
|---|---|
| Play / pause | `Space` · `⌘P` |
| Hold / release chord | `H` · `⇧⌘H` |
| Solo / release selected voice | `S` · `⇧⌘S` |
| Mood | `1`–`4` · `⌘[` / `⌘]` |
| Fresh program note | `R` · `⌘R` |

Close the window and Ensemble keeps playing in the menu bar; open its panel and choose **Open Ensemble** to bring the window back.

## Build and test

Requires macOS 27+ and Xcode 27. `xcodegen` is only needed to regenerate the project. No third-party dependencies.

```bash
xcodegen generate
xcodebuild -project Ensemble.xcodeproj -scheme Ensemble -configuration Debug \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData test
xcodebuild -project Ensemble.xcodeproj -scheme Ensemble -configuration Release \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData build
```

The Release build is written to `build/DerivedData/Build/Products/Release/Ensemble.app` (arm64, ad-hoc signed). Tests and QA evidence are in [`docs/qa/`](docs/qa), including 50 passing unit tests, self-test logs, performance and contrast checks.

## Limits worth knowing

- Reflects the current desktop/Space. Native full screen freezes the last live ensemble (labelled **FROZEN**) because other Spaces' windows are not visible there.
- Window titles are not read, so multiple windows from one app share a name; they are distinguished by note, pan, colour.
- Simple ambient synth: no recording, export, MIDI, custom scales, or per-voice volume.
- **macOS 27+ only**, arm64, unsandboxed local build. No Swift compiler warnings; one Xcode `appintentsmetadataprocessor` diagnostic remains.
- **Not auditioned by a human**: audio is verified by offline rendering tests and engine startup, not by ear. Remaining human checks (listening, Reduce Motion off, sleep/wake, closing a staging Preview window) are in [`NEEDS_HUMAN.md`](NEEDS_HUMAN.md).

## More

- [`DESIGN_BRIEF.md`](DESIGN_BRIEF.md) — design direction, palette, motion, sound, as-built notes
- [`UNIQUENESS.md`](UNIQUENESS.md) — 40 ideas considered, 6 shortlisted, 8+ searches each, prototypes
- [`DECISIONS.md`](DECISIONS.md) — tradeoffs
- [`ISSUES.md`](ISSUES.md) — every QA finding, fix and open limitation
- [`NEEDS_HUMAN.md`](NEEDS_HUMAN.md) · [`PROGRESS.md`](PROGRESS.md)

## License

Source-available under the **MIT + NO CLAUDE License (MITNC-1.0)** (`LicenseRef-MITNC-1.0`). Free to use, modify, and sell — except by Anthropic, PBC and its affiliates. See [`LICENSE`](LICENSE). Not OSI-approved open source; GitHub classifies it as "Other".
