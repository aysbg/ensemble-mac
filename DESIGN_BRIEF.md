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
Light: paper `#F7F2E7`, rail `#EFE7D8`, ink `#1B2430`, muted `#6F6758`, hairline `#D6CCBA`, vermilion `#C14827`, teal `#2E6F6A`, ochre `#B5842F`, slate blue `#3E5C86`.
Dark: ink-charcoal `#111820`, rail `#0C1218`, surface `#17212B`, cream `#F2EADB`, muted `#A3A39B`, hairline `#2A3642`, vermilion `#F07A54`, teal `#63B7AC`, ochre `#E0B35A`, slate `#7EA0CC`.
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
A midnight-ink squircle containing a four-pane window in cream, with each pane holding a small colored waveform / note (vermilion, teal, ochre, slate). The lower-right pane is offset like a voice stepping forward. Reads at 16 px and looks at home between Music and Notes. No letter E, no sparkle.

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
