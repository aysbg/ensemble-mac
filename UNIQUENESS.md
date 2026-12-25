# UNIQUENESS — Ensemble

## The idea
**Ensemble turns the open windows on your Mac into a living ambient score.** Each window becomes a voice. Move a window up/down to change its pitch, left/right to place it in stereo, resize it to change its body. On-device AI writes a short program note for the piece from the open apps.

It is not a window manager. It does not move, resize, or control windows. It listens to the window server's geometry and plays music. No screen recording, accessibility, microphone, camera, account, or network is needed.

## Raw ideas (40)
The first ten are the obvious category-shaped ideas. They were rejected by the brief or are crowded.

| # | Raw idea | Source / twist |
|---|---|---|
| 1 | AI chat client for Mac | obvious, excluded category |
| 2 | AI writing/rewrite menu bar tool | obvious, excluded category |
| 3 | Clipboard history with AI search | excluded category |
| 4 | Launcher with natural-language commands | excluded category |
| 5 | Window manager with AI layouts | excluded category |
| 6 | Menu bar system stats with AI advice | excluded category |
| 7 | AI wallpaper / dynamic desktop generator | excluded category |
| 8 | Calendar/weather menu bar widget | crowded utility |
| 9 | Pomodoro / focus timer | excluded category |
| 10 | Prompt library / snippet manager | excluded category |
| 11 | Haptic music: feel any track through the Force Touch trackpad | Mac sensor; crowded (see below) |
| 12 | Spatial sound stage: place sounds around your head with AirPods head tracking | Mac + AirPods; crowded |
| 13 | Pressure-sensitive trackpad theremin / synth | Mac sensor; crowded |
| 14 | Lid-angle instrument or automation | MacBook hinge sensor; crowded |
| 15 | APFS snapshot time-travel diff browser | Mac filesystem; crowded |
| 16 | Haptic metronome that follows your playing | Mac trackpad + mic; crowded |
| 17 | **Window sonification: open windows become an ambient ensemble** | **window server; survivor** |
| 18 | Cursor-over-windows harp: sweep the pointer and pluck windows | window server; prototype variant |
| 19 | Semantic constellation of files using on-device embeddings | file system; close to existing spatial file browsers |
| 20 | "Desk cinema": record window geometry over a day into a film | window server; novel but not useful weekly |
| 21 | Folder FM: sonify directory trees | file system; toy, no weekly use |
| 22 | Menu bar extras as a choir | menu bar; gimmick |
| 23 | Dock icons as a keyboard | Dock; gimmick |
| 24 | Notch as a weather diorama | notch; crowded by notch utilities |
| 25 | Room-tone map: mic + on-device sound classification | mic permission; existing ambient apps |
| 26 | Echo floor plan: speaker chirp + mic measures your room | mic permission; research/demo |
| 27 | Hand-gesture camera instrument | camera permission; Sonari exists |
| 28 | Typing-rhythm adaptive soundtrack | keyboard events; permission + existing focus music |
| 29 | Lid-angle posture coach | lid sensor; weak health claim |
| 30 | Ambient light sensor palette | sensor not public / no weekly use |
| 31 | AirPods head-mouse accessibility | crowded accessibility tools |
| 32 | Spotlight semantic map of files | crowded search/file tools |
| 33 | Weekly obituary of Trash contents | gimmick |
| 34 | Calendar as a weather forecast | crowded calendar/briefing apps |
| 35 | Quick Look sound preview for any file | existing preview/sonification tools |
| 36 | On-device icon generator | crowded icon tools |
| 37 | Finder auto-tagging with on-device model | crowded taggers |
| 38 | Screenshot-to-SwiftUI converter | crowded dev tools |
| 39 | Voice-to-instrument realtime transform | crowded audio toys |
| 40 | Bluetooth proximity "someone is near" lamp | permissions + gimmick |

## Shortlist of 6 + search evidence

Searches used: web search (Exa/Firecrawl/Parallel backends), Mac App Store, GitHub, Product Hunt, Hacker News, Reddit, Setapp, and general web. Each idea was searched with at least 8 differently worded queries, describing behavior and likely product names.

### 1. Haptic music player (feel songs through trackpad) — DROPPED
Searches included: "Mac app feel music through trackpad haptic feedback", "macOS haptic music player trackpad bass", `"haptic" "trackpad" music app macOS`, "app that lets you feel music through MacBook trackpad", "haptic music visualizer Mac trackpad Force Touch", "tactile audio Mac app deaf feel sound trackpad", `site:github.com macOS haptic audio trackpad music`, `site:producthunt.com haptic music trackpad`, plus Reddit/Setapp/HN variants.

Closest existing:
- Trackpad Music / haptic jukebox — https://jasperbernaers.com/trackpad-instrument/
- BeatPad — https://github.com/ufdmedia/beatpad
- Taptone — https://github.com/theiskaa/taptone
- megabass — https://github.com/sliday/megabass
- Hapture — https://github.com/akshetha/Hapture
- Tactile — https://github.com/Mason363/Tactile
- NoSpeaker — https://github.com/os6/nospeaker
- Tempo-Pulse (AI haptic music) — https://www.producthunt.com/products/tempo-pulse
- Trackpad Haptics (App Store) — https://apps.apple.com/us/app/trackpad-haptics/id6780054447

Why dropped: direct equivalents of the core experience already exist, several with AI. Styling would not make it unique.

### 2. Spatial audio stage with AirPods head tracking — DROPPED
Searches included: "Mac app place sounds around you AirPods head tracking spatial audio mixer", "macOS spatial audio sound placement drag sounds 3D room app", "AirPods head tracking Mac app spatial audio environment", "app create spatial soundscape place audio objects around listener Mac", `"spatial audio" "Mac" app import sounds position around head headphones`, `site:github.com macOS spatial audio head tracking AVAudioEnvironmentNode app`, `site:producthunt.com spatial audio Mac app sound placement`, Reddit "Mac app spatial audio place sounds around you AirPods", Setapp.

Closest existing:
- Foyer — https://usefoyer.app/ (Product Hunt: https://www.producthunt.com/products/foyer-4)
- prostir zvuku — https://prostirzvuku.app/ (PH: https://www.producthunt.com/products/prostir-zvuku)
- Lombry — https://lombry.com/
- Spherify — https://apps.apple.com/gb/app/spherify-immersive-studio/id6816656401
- Spadio — https://spadio3d.com/
- Roomtone — https://github.com/drilonjaha/roomtone
- atmos-control — https://github.com/yukij3/atmos-control
- Odio / Composer — https://odio.app/blog/introducing-composer--create-your-own-spatial-soundscapes/
- Drift — https://apps.apple.com/us/app/drift-ambient-sounds/id6760651116

Why dropped: crowded, including exact "place a sound in space around you" products. Our version would be a variant, not a new idea.

### 3. Pressure-sensitive trackpad instrument — DROPPED
Searches included: "Mac trackpad pressure sensitive instrument app theremin Force Touch", "playable haptic synthesizer Mac trackpad app", "macOS app use trackpad pressure to draw music or art", `"Force Touch" trackpad instrument music app`, `site:github.com trackpad theremin macOS pressure`, `site:producthunt.com trackpad instrument synth Mac`, "haptic theremin MacBook trackpad app", "pressure sensitive music controller MacBook trackpad app", Setapp.

Closest existing:
- AudioSwift 3 — https://audioswiftapp.com/
- MagicTrackpad_MPE — https://www.ostinsolo.co.uk/devices/MagicTrackpad_MPE
- iThereal — https://musictech.com/news/ithereal-for-mac-os-x/
- Trackpad Haptics — https://apps.apple.com/us/app/trackpad-haptics/id6780054447
- Trackpad Music playable pad — https://jasperbernaers.com/trackpad-instrument/
- Inklet — https://tenonedesign.com/inklet.php

Why dropped: multiple mature products already turn the trackpad into an instrument.

### 4. Lid-angle instrument / automation — DROPPED
Searches included: "MacBook lid angle sensor app macOS lid angle", "use MacBook lid angle to control app music instrument", "lid angle sensor Mac game app", `site:github.com MacBook lid angle sensor macOS app`, "MacBook hinge as musical instrument app", `site:producthunt.com MacBook lid angle`, Reddit "MacBook lid angle sensor app", "lid angle creative app MacBook", Setapp.

Closest existing:
- Lid (automation) — https://maclid.app/
- AngleFun (lid piano) — https://github.com/Banana-P0wer/AngleFun
- Mac Harmonium — https://github.com/sj9911/Mac-Harmonium
- hynthesizer (App Store) — https://apps.apple.com/us/app/hynthesizer/id6762067559
- Maccordion — https://github.com/bruiselea/MAcordion
- Ajar — https://www.producthunt.com/products/ajar
- Tilt — https://www.reddit.com/r/MacOS/comments/1x805fr/i_made_a_free_menu_bar_app_that_tilts_your/
- LidAngleSensor — https://github.com/samhenrigold/LidAngleSensor
- Mac Duo — https://www.producthunt.com/products/mac-duo

Why dropped: already a genre, with multiple instruments and automations.

### 5. APFS snapshot time-travel browser — DROPPED
Searches included: "Mac app show what files changed since yesterday APFS local snapshots timeline", "macOS app visualize file changes timeline disk history", "browse APFS snapshots Mac app diff files", `"APFS snapshot" "diff" Mac app`, `Mac app "what changed" files since last week visual`, `site:github.com macOS APFS snapshot browser diff app`, `site:producthunt.com Mac file history timeline APFS`, Reddit "browse local snapshots see changed files", Setapp.

Closest existing:
- DeltaSnap — https://scaleninja.com/deltasnap/
- Backup Atlas — https://backupatlas.app/ (PH: https://www.producthunt.com/products/backup-atlas)
- BackThen — https://shiponfriday.com/apps/backthen/
- Reverta — https://www.banjosoft.co.uk/reverta.html
- Espresso Timeline — https://docs.espressoformac.com/timeline
- WhatChanged — https://apps.apple.com/id/app/whatchanged-folder-compare/id6759179141
- httm — https://github.com/kimono-koans/httm

Why dropped: direct equivalents exist, and the best version needs permissions/root-adjacent access for full value.

### 6. Window sonification — SURVIVOR
Searches included: the six for its harp variant plus:
- "Mac app turns open windows into music sonification desktop"
- `"window" "sonification" macOS app music`
- "desktop sonification app windows sounds generative music"
- `site:github.com macOS window sonification music app`
- "app that makes music from your open windows Mac"
- "turn window positions into sound Mac app"
- "generative music from desktop activity Mac app"
- `"windows" "orchestra" Mac app music`
- `site:producthunt.com windows music desktop generative`
- `site:reddit.com app music open windows Mac`
- `site:news.ycombinator.com Mac app music open windows desktop`
- `site:setapp.com generative music windows desktop`
- `site:apps.apple.com Mac "windows" generative music ambient`
- HN "sonification windows desktop music"
- Setapp "music from open windows"
- Mac App Store "open windows" music
- additional Reddit/PH/Setapp/HN queries.

Closest existing:
- Sound Window (single window is itself an instrument; no multi-window ensemble) — https://github.com/tonioloz/Sound-Window
- Deskestra (cursor over menu bar strings, not window geometry) — https://safabulat.github.io/deskestra-site
- Music Mouse / Theremini (pointer instrument, not windows) — https://www.eventideaudio.com/music-mouse/ , https://www.glaze.app/app/theremini-2ZasAZ
- Generators like Wotja, Tonin, selftone (play independently of window geometry) — https://wotja.com/app/ , https://toninapp.com/ , https://selftone.app/
- BackThen/DeltaSnap etc. are file history, unrelated.

Why kept: no product was found that maps the actual open-window geometry of the Mac desktop into a continuous multi-voice ambient score. Search queries for this behavior returned generic music visualizers, pointer instruments, window managers, ambient players, and a single-window sound toy — none equivalent.

No absolute proof of uniqueness is possible. The claim is: **no equivalent was found** in the searches above.

## Top 2 interaction prototypes
Two interaction shapes of window sonification were prototyped in `prototypes/WindowLab.swift` and run against the real WindowServer:

| Prototype | Interaction | Result |
|---|---|---|
| **Ensemble** | Every open window is a continuous voice; geometry = pitch/pan/gain; on-device program note | 3 real windows mapped (Brave Browser D5 center, Mail D5 left, Finder F#4 left). 6.0s float WAV rendered, RMS 0.0869, peak 0.2396. Continuous, useful as a background instrument. |
| **Harp** | Sweep the pointer across the screen; windows pluck as the cursor enters them | 3 real windows plucked. 8.0s WAV rendered. Fun 10-second toy, but repeated plucks while the cursor stays in a large window are noisy and it asks you to stop working to play it. |

Winner: **Ensemble**. It is surprising within 10 seconds (drag a window, hear the note glide), useful next week (an ambient score that follows your actual desktop; no setup, no account), and more Mac-native (WindowServer, AppKit/SwiftUI, AVAudioEngine, on-device Foundation Models).

## What makes Ensemble different
- Uses the Mac WindowServer's real window geometry as the score. No other product found does this.
- No permissions. No screen capture. No accessibility. No mic. It only reads window owner, bounds, and layer, then maps them to sound.
- The music is not "generated then played". It is a live function of the desktop. Move/Safari window → the voice glides. Open an app → a new voice enters. Close it → the voice fades.
- On-device AI is not a chat box: Foundation Models writes a one-sentence program note and title from the open apps, on-device, with a non-AI fallback. The AI is local and optional.
- The design identity (warm editorial score, paper and ink, not neon/glass) comes from the idea of a musical score drawn from a desktop plan.
