# NEEDS HUMAN — Ensemble

The app requires **no permissions, no account and no network**. Everything below is either a subjective check that an unattended agent cannot perform, or cleanup/verification in the real desktop session.

## Required cleanup
- **Close the Preview window `icon_1024.png`.** It was opened by `open -a Preview` to add a real Preview voice to final screenshots. Preview ignored the AppleEvent close request (timed out). I did **not** force-quit Preview because another pre-existing Preview window (`Province_ID_map.png`) was open. Close only the `icon_1024.png` window. TextEdit and Calculator instances launched for staging were quit; their test documents remain in `build/stage/` (ignored by git).

## Human checks that remain
1. **Listen to the audio.** Play moods Sunroom, Dusk, Deep, Playful with 2–6 windows; check balance, loudness, reverb amount, and that high windows are not piercing. Offline tests prove signal/fade/pan and the engine starts, but nobody has auditioned the mix by ear.
2. **Reduce Motion off.** This Mac has system Reduce Motion enabled, so normal launches hide trails/springs. To see the motion design, turn Reduce Motion off in System Settings > Accessibility > Display and move a real window. QA inspected the same branches with `ENSEMBLE_FORCE_MOTION=1` (`design/motion-sequence.png`).
3. **Sleep / wake and audio device switch.** Not exercised physically. `AVAudioEngineConfigurationChange` is handled and failures show the AUDIO ERROR state, but a real sleep/wake and AirPods connect/disconnect should be checked.
4. **Full screen on your own desktop.** Native full screen is verified with a programmatic round-trip (freeze → FROZEN → return live). Check that the freeze behavior feels right to you; it is intentional because other Spaces' windows are not listed while full screen.
5. **Multiple displays (optional).** Two displays were active during QA (3008×1692 external + built-in 1728×1117). A Preview window on the secondary display appeared at the left of the field. Moving the Ensemble window itself between displays was not exercised.
6. **VoiceOver session (optional).** AX labels, values and AXPress were verified programmatically. A short VoiceOver walk-through on a real machine is still worthwhile.
7. **Menu bar icon in situ.** The custom template glyph was verified by clicking the status item and capturing the popover; a visual look at the icon in the menu bar at 1×/2× is a quick human check.

## Not blockers
- XCUITest could not run on this Xcode 27 install (runner failed to load the test bundle). The in-process `--self-test` covers the same interactions; see `docs/qa/`.
- Xcode prints one `appintentsmetadataprocessor` diagnostic on builds because the app does not link AppIntents. There are no Swift compiler warnings.
