# Chromatic Drift

A one-thumb neon arcade survival game for Android built with **Godot 4.3**, **GDScript 2.0**, and a real-time **Chromatic Aberration** post-process shader.

## Core Mechanic
- **Drag anywhere** to steer the Prism Core (relative touch/mouse drag + WASD/Arrow keys).
- **Tap** (or press `Space` / Right-Click / a second-thumb tap) to cycle your active color channel (**RED triangle -> GREEN diamond -> BLUE circle**). Hazards are triple-coded: color + shape + letter, so channel ID never depends on color alone.
- **Phase Through:** Hollow dashed hazards matching your shape are safe — pass through for a **Phase Graze** bonus. Skimming a solid hazard's edge (dashed ring) pays a **Skim** bonus. Touching a solid hazard costs 1 of 3 shield pips (with a brief shift-grace so tapping while overlapped is not an insta-hit).
- **Combo & Fever:** Prism shards build combo up to `x8`, but combo now decays if you stop collecting. Grazes/skims/shards fill the FEVER meter — at 100% everything scores at up to `x10` for 6 seconds.
- **Powerups:** Heal cross, magnet horseshoe, chrono slow-mo clock, and a nova star that clears the screen. Shard chains: grab all 5 in a formation for a flat bonus.
- **Chroma Gates:** Every 5 waves, survive 3 triple-lane gates. One lane always matches your current phase — move, or tap-shift in time.
- **Waves:** 9 pattern families unlock as you climb (gate, staggered, sweeper/pincer, wide, zipper, split-V, diagonal rain, drifters that weave, rush hour), with capped speed/interval scaling. A scripted opener teaches chain -> graze gate -> dodge in the first seconds.

## Flow
- **Attract-mode main menu** behind a translucent panel: the core demos itself, hazards hollow out on match, channels silently cycle.
- **Pages:** How To Play, Settings (sound FX, vibration, screen shake, reduced flashing, shader perf toggle — all persisted), Stats (best score/wave, runs, dailies, grazes, prisms, time, two-tap reset).
- **Daily seed** run: same date hash every day, best daily score tracked.
- **Pause** via button, `Esc`/`P`, or app focus-out. Game over shows score breakdown (wave/grazes/prisms/time/max combo) + Copy Score to clipboard.
- **First-run onboarding:** 3 non-blocking hint steps (steer -> tap-shift -> graze) with a SKIP button.
- Juice: trauma world-shake, hitstop/death slow-mo, particle bursts/shockwave rings/floating score popups, synthesized code-generated SFX and a generative synthwave music loop (zero audio assets), wave banners, survival tick, layered aurora/starfield backdrop, and a shader with tint wash, vignette, low-HP danger pulse, fever speed-lines, and damage glitch.

## Getting Started
- See [DOCS/SUMMARY.md](./DOCS/SUMMARY.md) for project status.
- Current tasks are in [DOCS/SCRATCHPAD.md](./DOCS/SCRATCHPAD.md).
- Roadmap & MVP scope are in [DOCS/ROADMAP_BARE.md](./DOCS/ROADMAP_BARE.md).

## Android Development
- **One-Click Deploy:** Connect your Android device via USB and click the Android icon in the top right of the Godot Editor.
- **Remote Debugging:** Enable `Deploy with Remote Debug` in the `Project -> Export` menu to see GDScript errors and prints from your device in the editor console.
- **Logcat:** Use `adb logcat -s godot` to view engine-level logs from the device.
- **Pause:** Esc/P, the on-screen PAUSE button, Android Back, or switching apps auto-pauses (progress saves on focus-out).
- Touch emulation is disabled in `project.godot` so Android drags do not double-fire as mouse motion.
