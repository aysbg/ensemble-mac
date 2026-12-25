# Design Brief — Ensemble

## In one sentence
Ensemble turns the open windows on your Mac into a living ambient score; every window is a voice, and the desktop is the score.

## The feeling
A quiet room with good light. Warm paper, ink, and the hush of a small ensemble tuning. It should feel like a printed score that happens to be alive, not a dashboard or a synthesizer plugin. The user should feel clever for noticing that moving a real window changes the music, and calm enough to leave it running while they work.

## Signature moment
Drag any window across the desktop. In Ensemble, that window's card glides across the field, its note name changes as it rises or falls, and the sound glides with it in real time. Resize it and the voice gains or loses body. Close it and the voice fades out. That is the 10-second "how does this not exist?" moment. Everything else supports it.

## Main interaction
- Open Ensemble and any other app window. The other window appears as a voice chip on the field: higher on screen = higher pitch, left/right = stereo position, larger = more gain.
- Move or resize real windows. Voices glide and change body.
- Click a voice to inspect it. Press S to solo it, Esc to clear.
- Press Space to pause, H to hold the current chord (freeze the ensemble), 1–4 to change mood.
- On-device AI writes a short title and program note for the current piece. It never blocks the music.

## Visual direction
**The Living Score.** Warm ivory paper, deep ink, vermilion accent, muted teal and ochre. A left-hand editorial rail with a serif wordmark, mood list, selected-voice note, and transport. A large field on the right with faint staff rules and a 2D map of the desktop: horizontal = stereo place, vertical = pitch. Voice chips are small letterpress-like tickets with the app icon, name, note, and pan. Dotted comet trails show recent movement. A program-note line sits at the bottom like a concert program.

### Typography
- Display and mood names: system serif (New York) at large sizes. Warm, editorial, a little old-fashioned in the best way.
- UI labels: SF Pro, 11–13 pt, with 10 pt tracked-out uppercase kickers.
- Technical values (notes, pan, voice count, clock): SF Mono at 9–10 pt.
- No all-caps body copy. No huge marketing headline inside the app.

### Color
Light (as shipped, tuned for text contrast): paper `#F7F2E7`, rail `#EFE7D8`, surface `#FBF7EE`, ink `#1B2430`, muted `#6F6758`, faint `#706654`, hairline `#D6CCBA`, vermilion `#B34223`, teal `#2E6F6A`, ochre `#8A601E`, slate blue `#3E5C86`, rose `#A84A5E`.
Dark (as shipped): paper `#111820`, rail `#0C1218`, surface `#17212B`, cream `#F2EADB`, muted `#A3A39B`, faint `#85919D`, hairline `#2A3642`, vermilion `#F07A54`, teal `#63B7AC`, ochre `#E0B35A`, slate `#7EA0CC`, rose `#D9869B`.
The light accent, ochre and faint tones were darkened after the first render so 9–10 pt labels clear 4.5:1 on paper, rail and surface (measured ratios in ISSUES.md).
No purple-blue gradient, no glowing orbs, no glass cards. Flat planes and hairline rules. Color is used as a voice identity and an accent, not decoration.

### Motion
- Voice chips move with a physical spring (response ~0.5 s, damping ~0.85) when windows move.
- Trails are a fading dotted path, not a glowing smear.
- New voices scale/fade in; closed voices fade out.
- Play indicator breathes slowly (disabled with Reduce Motion).
- All movement is interruptible; nothing blocks input. No auto-playing intro animation.

### Sound
Warm, consonant, ambient. Each mood is a different pentatonic scale and instrument palette:
- Sunroom — D major pentatonic, bright bells and glass.
- Dusk — A minor pentatonic, warm strings and pad.
- Deep — G minor pentatonic, low drones and felt piano.
- Playful — G major pentatonic, mallets and plucks.
Long attacks, long releases, large-hall reverb, soft saturation. No drums. No harsh high end. Master output starts at a comfortable level.

### Icon
A midnight-ink squircle with a subtle inner rim and a cream four-pane window. Each pane is a voice colour (vermilion, teal, ochre, slate) with three cream equalizer bars that rise from a shared baseline. The icon reads at 16 px and looks at home between Music and Notes. No letter E, no sparkle. Generated at 2048 px by `Tools/generate_icon.py`, downsampled to every macOS icon slot.

## Alternatives explored
- **B Oscilloscope**: near-black CRT, neon green, monospaced, radar rings and a waveform strip. Distinct, but reads as a generic cyberpunk utility, and the radar is a less direct mapping of the desktop.
- **C Blueprint**: cobalt construction grid, giant grotesk exclamation typography, offset-shadow window cards. Bold and memorable, but shouts over the music and feels like a poster, not a tool you leave open.
- **A The Living Score** (chosen): the quietest and most confident. It makes the desktop map feel like sheet music, uses real typographic hierarchy, and stays readable at 8-hour exposure. The program-note line gives AI a natural home without a chat interface.

## Why this look belongs to the idea
The concept is "your desktop as a score". Paper, staff rules, a pitch axis, and a printed concert program are literal descendants of that idea. A neon visualizer would say "audio toy"; a glass dashboard would say "AI product". The Living Score says "this is a small instrument made of the room you are already working in."

## Accessibility & platform behavior
- All controls are real Buttons with VoiceOver labels, values, and hints.
- Single-key shortcuts are handled by a local event monitor only while Ensemble is active; standard menu items also have ⌘ shortcuts.
- Reduce Motion removes springs, trails and pulses; Reduce Transparency is irrelevant (no materials).
- Contrast targets: body ≥ 4.5:1, large display ≥ 3:1 in both appearances.
- Native window chrome, traffic lights, full screen, multiple displays, resizable from 900×620 to any size.
- Menu bar extra keeps playback reachable when the main window is closed.
- No account, no permissions, no network. Preferences stored in UserDefaults. Music never leaves the Mac.

## Anti-goals
Not a window manager. Not a system monitor. Not a chat client. Not a music player. Not a visualizer of audio already playing. No fake data, no placeholders, no upsell, no settings maze.


## As-built notes (after Phase 4 QA)
- **Deployment target:** macOS 27.0. macOS 27 replaced `AVAudioEngine.connect(_:to:format:)` with the throwing `connectNode`; supporting older systems would require the deprecated path and a compiler warning. This build is for current Macs.
- **Menu bar:** a custom AppKit `NSStatusItem` with a hand-drawn template pane glyph, and an `NSPopover` hosting `MenuBarView` (304×336). This replaced SwiftUI `MenuBarExtra`, whose status button could not be driven or inspected in unattended QA.
- **Window chrome:** hidden title bar with full-size content; the theme frame is captured in screenshots so the real traffic lights and rounded shape appear. The window is draggable by background, resizable from 900×620, and persists its frame.
- **Compact rail:** below 700 pt height the subtitle and “The field” guide are hidden, type and spacing tighten, and the transport stays on screen at 900×620.
- **Empty state:** “Quiet score” kicker, title “Sunroom quiet”, badge “WAITING”, a short explanation, and one real action: open a starter document in TextEdit so a voice appears.
- **Full screen:** native full screen puts the app in its own Space, where the WindowServer lists no other app windows. The last live ensemble is kept frozen and audible; the badge reads FROZEN and the rail explains that voices return on exit. Leaving full screen resumes live updates. Verified with a full-screen round-trip capture.
- **Motion:** voice chips spring to new positions (response ≈0.52 s, damping 0.86). Trails hold up to 24 samples (2.4 s at the 0.12 s scan interval), begin fading after 0.9 s at rest, and disappear completely. A static, fully faded voice compares equal scan-to-scan, so the UI and audio targets are not touched when nothing changes.
- **Reduce Motion:** system Reduce Motion hides trails and removes spring/press animations. The QA Mac has Reduce Motion enabled; a QA-only launch override (`ENSEMBLE_FORCE_MOTION=1`) was used to capture and inspect the motion sequence. The system setting is always honored in normal launches.
- **Audio:** additive 4-harmonic synth (harmonic amplitudes per instrument, vibrato, shimmer, constant-power pan, soft saturation) into a large-hall reverb. Harmonically related partials use multiple-angle identities from one sin/cos pair. 12 voice slots; 0.035…0.15 gain per voice; linear attack 1.35 s / release 1.9 s. Process exits cleanly with the engine stopped.
- **Program note:** Foundation Models `@Generable` title + one-sentence note when macOS 26+ and Apple Intelligence are available; otherwise a deterministic “field note” that still names the scale and open apps. UI labels the two sources ON-DEVICE vs FIELD NOTE. Generation is debounced by a semantic key (mood, voice count, unique app names), so moving windows does not rewrite the note.
- **Accessibility:** buttons have labels/values/hints and stable identifiers. Text is exposed by SwiftUI as AXStaticText with its string in AXValue. Every animation has a Reduce Motion branch. Contrast check is in `docs/qa/contrast.md`.
- **No permissions; unsandboxed local build:** the app reads only WindowServer geometry/owner/pid and writes only its own UserDefaults; it never accesses network APIs, user files, microphone or camera. Sandbox was disabled so the unattended QA harness can write screenshots to the project folder; the shipping build has no sandbox entitlement.
