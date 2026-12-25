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

## D10 — Release target: macOS 27+, built with Xcode 27
- **Decision:** Deployment target 27.0, Swift 5 language mode, no third-party dependencies. (Initially set to 15.0; changed during build, see D11.)
- **Why:** Current OS, native APIs, no compatibility shims. Foundation Models is still availability-gated in source.


## D11 — Target macOS 27 to use the non-deprecated audio connect API
- **Decision:** Raise deployment target from 15.0 to 27.0 and call `AVAudioEngine.connectNode(_:to:format:)`.
- **Why:** macOS 27 marks `connect(_:to:format:)` deprecated; the replacement is only available in 27. A 15+ target would either emit a deprecation warning or require an availability shim around a deprecated call. Clean build and current-OS correctness won.
- **Tradeoff:** Older Macs cannot run this build. The app is arm64, built and tested on macOS 27.3.

## D12 — Custom NSStatusItem + NSPopover instead of SwiftUI MenuBarExtra
- **Decision:** Own the status item in AppDelegate with a hand-drawn template pane glyph and a 304×336 popover hosting MenuBarView.
- **Why:** SwiftUI `MenuBarExtra` exposed an `NSStatusBarButton` with no target/action; unattended clicks did nothing. The AppKit item is fully testable (`performClick`, panel open, AX presses) and allows reopening the main scene after close.
- **Tradeoff:** More AppKit lifecycle code; light/dark QA override must be pushed into the hosted view explicitly. Normal appearance still follows the system.

## D13 — Static menu command titles and toggle-safe actions
- **Decision:** Score and Mood menus use static titles (“Play/Pause Live Score”, “Hold or Release Chord”, etc.) and never disable items based on transient state.
- **Why:** SwiftUI `Commands` did not re-evaluate an `@Observable` model; state-dependent titles and `.disabled` values stayed frozen from launch. Static titles avoid misleading UI. Toggle methods are idempotent/safe when there is no voice or selection.
- **Tradeoff:** Menu items cannot show a checkmark or grey out when unavailable. Dynamic status is carried by the rail, badge and menu bar panel.

## D14 — Full-screen behavior: freeze the last ensemble
- **Decision:** In native full screen (own Space), if WindowServer returns no external windows, keep the last live voices and mark them FROZEN; resume on exit. If the user had no voices, the empty state remains.
- **Why:** Native full screen removes other Spaces’ windows from the on-screen list. Letting the score empty would make full screen useless for its main purpose. Freezing is truthful and keeps the music going.
- **Tradeoff:** Window geometry is not live while in full screen. This is labeled in the rail and badge, not hidden.

## D15 — Motion model: 24-sample trails with idle fade, canonical rest
- **Decision:** Trails keep 24 samples (2.4 s at 0.12 s scan). At rest for 9 ticks they begin pruning one point per tick; an empty trail has `idle = 0` and stays empty until movement. On movement after a fade, a new trail starts from the last known point. Reduce Motion hides the canvas and springs.
- **Why:** 12 samples were largely hidden under the chip; trails persisted forever. Canonical rest also fixed a CPU bug where changing idle counters forced 10 Hz SwiftUI updates and audio target pushes even on a static desktop.
- **Tradeoff:** The trail is subtle by design; it is a fade tail, not a glow. QA needed a motion override because the test Mac has system Reduce Motion enabled.

## D16 — Performance: optimized additive synth and 0.12 s window scan
- **Decision:** Derive four harmonics from one sin/cos pair with multiple-angle identities; smooth left/right pan gains instead of per-sample trig; scan windows at 0.12 s.
- **Why:** Release idle CPU was 18–23% (ps) after the first renderer. Steady-state top samples after fixes: 4.4–4.9% idle, ~15.8% with a window in motion; RSS ~104 MB.
- **Tradeoff:** Temperatures/frequencies are quantized to 0.12 s scans; the spring and audio glides hide the step. Synth remains intentionally simple ambient additive, not a full sampler.

## D17 — App sandbox disabled for this local build
- **Decision:** Ship the local build without App Sandbox entitlement.
- **Why:** The unattended in-app QA harness must write PNGs and logs to the project folder. The app itself uses no network APIs, no user file access, no TCC-protected APIs, and writes only its own UserDefaults. Sandbox was not required for any core feature.
- **Tradeoff:** Less defense in depth than a sandboxed build. A distribution build could re-enable sandbox and route QA snapshots into the container; that path was not implemented.

## D18 — QA strategy: in-process self-test, no XCUITest
- **Decision:** Remove the XCUITest target; use `--self-test` in the app plus `--snapshot` / `--sequence` harnesses.
- **Why:** The XCUITest runner failed to load its test bundle on this Xcode 27 install (dlopen 3588), and System Events is denied. In-process tests can post real NSEvents, press AX elements, open the real status item/popover, click the real play button, close and reopen the window. Snapshot/sequence modes capture real theme-frame pixels without Screen Recording permission.
- **Tradeoff:** Harness code ships in the Debug/Release binary behind launch arguments. Production behavior is unaffected unless those arguments are passed. AX checks require the host to yield activation; the final unattended run explicitly skips them when it does not. A full active run is preserved in `docs/qa/selftest-full-ax.log`.

## D19 — Accessibility labels and contrast palette
- **Decision:** Add stable accessibility identifiers and labels/values/hints to all custom controls; darken light faint/accent/ochre and dark faint; keep text on flat surfaces.
- **Why:** Contrast measurements found failures (faint 3.25–3.73, ochre 2.98, accent 4.05–4.45). AX traversal showed SwiftUI Text exposes its string through AXValue (not AXLabel); every custom control exposes AXButton/AXSlider with a label, and AXPress works.
- **Tradeoff:** Accent is a deeper brick (#B34223) and ochre a darker bronze (#8A601E) than the first mockup. They retain the warm paper identity and now pass 4.5:1 for small text.

## D20 — Audio verification without ears
- **Decision:** Verify the synth by deterministic offline rendering tests (signal RMS, fade, hard-pan, mute, solo) and a real `SynthEngine` start/stop test, plus app-level “audio running” checks. Do not claim a subjective listening review.
- **Why:** The unattended agent cannot hear output. These tests catch silence, channel errors, stuck voices, and engine failure; they cannot judge timbre taste or loudness on real speakers.
- **Tradeoff:** Subjective sound quality remains a human check, listed in NEEDS_HUMAN.md.
