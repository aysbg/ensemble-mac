# Decisions

## D1 — Idea: Ensemble (window sonification)
- **Options considered:** haptic music player, spatial audio stage, trackpad instrument, lid-angle instrument, APFS time-travel browser, window sonification.
- **Decision:** Window sonification with continuous voices.
- **Why:** Five shortlisted ideas had direct existing equivalents. Window sonification had no equivalent found, needs no permissions, and the signature interaction (drag a window → hear a pitch/pan glide) is immediate and Mac-only.
- **Tradeoff:** Less obviously "AI" than a chat wrapper. Mitigated with an on-device Foundation Models program note that is a natural part of a concert score, not a bolted-on assistant.

## D2 — Two interaction prototypes; choose Ensemble over Harp
- **Decision:** Continuous ambient voices, not cursor plucking.
- **Why:** Continuous voices stay useful while working; Harp demands attention and becomes noisy when the cursor rests inside a large window.
- **Evidence:** prototype outputs in `prototypes/` and UNIQUENESS.md.

## D3 — Visual direction: The Living Score
- **Decision:** Direction A.
- **Why:** B reads as generic cyberpunk; C is a poster that competes with the music. A is quiet enough to leave open, has real hierarchy, and directly expresses "desktop as score".
- **Tradeoff:** Needs careful typography/spacing to avoid looking like a static mockup. Addressed with physical motion, trails, live data, and dark appearance.

## D4 — No permissions
- **Decision:** Do not use screen capture, accessibility, microphone, camera, or screen recording.
- **Why:** Window owner, bounds, and layer are available from `CGWindowListCopyWindowInfo` without TCC prompts. Core experience is fully testable unattended. Window titles are intentionally not used (they require screen recording on current macOS), so voices are labelled by app name and note.
- **Tradeoff:** Multiple windows from the same app share a label. The note/pan/color still distinguish them.

## D5 — AI: on-device program note, optional and labelled
- **Decision:** Use Foundation Models on macOS 26+ when `SystemLanguageModel.default.availability == .available`; otherwise use a deterministic field note.
- **Why:** AI makes something new possible (a title and one-sentence program note for the live piece) without turning the app into a chat box. Fully local. No network or API key.
- **Tradeoff:** Availability varies by Mac/Apple Intelligence setting. Fallback is honest and labelled "FIELD NOTE", not "ON-DEVICE".

## D6 — Screenshot / UI automation workaround
- **Decision:** Build a launch-argument automation harness into the app for snapshots and scripted state transitions. Use in-process `bitmapImageRepForCachingDisplay` for real-window screenshots.
- **Why:** `screencapture` and System Events are denied on this machine. The harness lets us verify the actual running app without TCC changes. No fake UI: snapshots are of the real window hierarchy after real state changes.
- **Tradeoff:** Cannot automate clicks on other apps' windows. A small helper process (`Tools/StageWindow.swift`) provides a real external window whose owner code can move itself, to verify the live mapping.

## D7 — Polling window server at 10 Hz
- **Decision:** `Timer` at 0.1 s in common run-loop modes, diff windows by ID.
- **Why:** Cheap, responsive enough for gliding voices, no private APIs. `CGWindowListCopyWindowInfo` is a public API. Common modes keep updates alive during scrolling/tracking.
- **Tradeoff:** Up to ~100 ms latency between window move and sound; the synth glides so it feels continuous. CPU measured later.

## D8 — Audio: custom AVAudioSourceNode synth + AVAudioUnitReverb
- **Decision:** One render block synthesizes up to 12 voice slots; additive partials; per-voice smoothing; fixed target snapshot copied under an unfair lock; large hall reverb.
- **Why:** No AVAudioUnitSampler sample assets, no external dependencies, smooth continuous pitch/pan/gain, fully offline-renderable for tests.
- **Tradeoff:** Synth is intentionally simple and ambient, not a full instrument. We can shape it with harmonic partial weights and vibrato.

## D9 — Scope: few perfect features
- **Included:** live window voices; moods; play/pause; volume; hold; select/solo; on-device program note; menu bar extra; keyboard shortcuts; empty/loading/error states; light/dark; Reduce Motion; VoiceOver.
- **Excluded:** recording/export, MIDI, custom scales, window control, permissions, accounts, updates. These would dilute the core and add untestable surface.

## D10 — Release target: macOS 15+, built with Xcode 27
- **Decision:** Deployment target 15.0, Swift 5 language mode, no third-party dependencies.
- **Why:** Broad enough for modern Macs, allows `@Observable`, `MenuBarExtra`, `onKeyPress`. Foundation Models is gated at runtime with `#available(macOS 26.0, *)`.
