<!-- PRESERVATION RULE: Never delete or replace content. Append or annotate only. -->
# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

### Changed
- `DOCS/GAME_SUGGESTIONS.md` — Restructured for better scannability and expanded with **Gemini 3 Flash** specialized sensor-driven ideas (Haptic Sculptor, Gyro-Scope, Ambient Ghost).
- `DOCS/GAME_SUGGESTIONS.md` — Appended **Gemini 3.1 Pro (High)** expansion pack, introducing deep-system game hooks leveraging advanced Godot 4 features (Compute Shaders, Audio capture, Mesh deformation).

### Added
- Git repository (branch `main`), root `.gitignore` for Godot 4 / Android export artifacts and secrets.
- `DOCS/GAME_SUGGESTIONS.md` — brainstorm of novel Android/Godot-friendly game concepts and a shortlist rubric.
- `DOCS/ROADMAP_BARE.md` — minimal roadmap scaffold (North Star, constraints, phased checklists, decision log).
- Initial core documentation (`DOCS/` folder).
- Project README.
- Initial architecture overview.

### Added (2026-12-04 — Chromatic Drift MVP)
- `shaders/chromatic_drift.gdshader` — Full-screen post-process RGB channel-splitting shader driven by active channel, wave drift intensity, and impact/phase flash.
- `scripts/autoload/Global.gd` — Channel enum (`RED`, `GREEN`, `BLUE`), HP/combo/score/wave signals, Android haptic helper (`Input.vibrate_handheld`), and `ConfigFile` high-score persistence (`user://save_data.cfg`).
- `scripts/entities/player_core.gd` & `scenes/entities/player_core.tscn` — One-thumb relative-drag Prism Core with tap/Space/right-click phase-shifting, motion trail, and phase-graze collision.
- `scripts/entities/hazard_bar.gd` & `scenes/entities/hazard_bar.tscn` — Color-channel hazard bars (solid when mismatched, translucent hollow wireframe with R/G/B glyph when matched).
- `scripts/entities/prism_shard.gd` & `scenes/entities/prism_shard.tscn` — Collectible combo/score shards.
- `scripts/core/wave_spawner.gd` & `scripts/core/arena_backdrop.gd` — Escalating wave patterns and scrolling neon grid with screen shake.
- `scenes/main/main.tscn` & `scripts/main/main.gd` — Complete MVP loop (Title overlay, HUD, Phase button, Toast feedback, Game Over + Retry).

### Added (2026-12-09 — Visual/Fun/Menu Pass)
- **Main menu flow** (`scripts/main/main.gd`): attract mode (orbiting demo core, demo hazards, silent channel cycling), PLAY / DAILY (date-seeded) / HOW TO PLAY / SETTINGS / STATS pages, pause menu (button, Esc/P, focus-out auto-pause), first-run onboarding hints, game-over breakdown + COPY SCORE, two-tap stats reset.
- **Juice layer** (`scripts/core/fx_layer.gd`, `scripts/core/sfx.gd`): code-drawn particle bursts, shockwave rings, floating score popups, ambient menu sparkles; synthesized 16-bit WAV SFX generated in code (phase/graze/shard/heal/hurt/wave/fever/gameover) over a pooled player bank — zero audio assets.
- **Fun systems** (`Global.gd`): decaying combo (forgiving step-down), FEVER meter (x2-capped multiplier up to x10), magnet timer, shard-chain tracking, flat-score bonuses, daily/meta persistence (best wave, runs, grazes, prisms, time, daily best, onboarding flag, 5 settings).
- **Entities**: skim near-miss bonuses with visible skim ring; overlap polling every physics tick with 0.12s shift-grace (fixes the enter-only collision rule); shape-coded hazard badges repeated along bars + dashed hollow phase state; 5 shard kinds (normal/heal/magnet/chrono/nova); drifter hazards; velocity-stretched player prism with channel pips and engine flame.
- **Spawner**: scripted opener, weighted no-repeat patterns unlocking by wave (zipper, split-V, pincer, diagonal rain, drifters, rush hour), shard chains, timed powerups, Chroma Gate boss every 5 waves, capped speed/interval/shard-speed curves.
- **Backdrop & shader**: layered aurora/starfield/lane-guide/fever-streaks backdrop under a whole-world trauma shake (new `World` node); shader gained tint wash, vignette, danger pulse, fever glow/speed-lines, damage glitch, tinted flash — still 3 texture taps, mipmap hint removed, drift capped at 9px.
- **Audit fixes**: touch-emulation double-drag disabled in `project.godot`; tap uses finger displacement (second-thumb tap shifts); delta clamps everywhere; gate lanes widened to 260px; ASCII-only HUD text for font safety; `icon.svg` added; export app id set to `com.otterdays.chromaticdrift`; orphaned `chromatic_aberration.gdshader` removed; ChannelButton is now a non-interactive indicator label.

### Changed (2026-12-10 — Refine pass: music, balance, visual/UX polish)
- **Generative music** (`scripts/core/music_bank.gd`): seamless 4-bar Am-F-C-G synthwave loop at 112 BPM rendered in code at startup via a sine table (pad/bass/arp/kick/hats, wrap-crossfaded). Menu plays it pitched-down/quiet, gameplay full, FEVER pitches up; damage ducks it. New MUSIC settings toggle (`settings/music`), SFX rebalanced (-11 dB) with a crunchy noise-layered hurt.
- **Balance tuning** (from MAX-agent audit): survival tick flat +10/s; chain completion no longer grants the +1 combo (flat payout 250->500); FEVER multiplier is now true x2 capped at x10 with trimmed gains (skim 12 / shard 14 / chain 20), 5s duration, faster decay, -45 on hit; skim radius 58->46 (below gate half-gap); graze 25->40, skim 50->75, chrono/nova 50->75; combo window 4.5s with 0.85s step-down; opener retimed 1.0/3.4/6.4s (one lesson at a time); wave 12s; speed 290+22 cap 540; interval floor 0.85s; rush/stagger multipliers calmed; gate speed/spacing/delay softened; invuln 0.95s; tap window 20px/0.20s; drag gain 1.08; keyboard 900; wider playfield margins; wave/gate/nova flat payouts scale.
- **Visual polish** (from rendered captures): phased bars far more readable (fill .14, border .78 @ 4.5px, 26/12 dash, white badge letter); shard halo de-muddied with crisp ring and bigger diamond; player core/pips/trail enlarged (hitbox unchanged); backdrop grid/lanes brighter, danger edges intentional; shader smear trimmed (drift cap 7, vignette .24, tint .045, glitch x9, scanline .02) so world-space popups stay legible; popup lanes stagger deterministically; draw-call trims (backdrop strips/stars, fx particle cap, font cache).
- **UX polish**: honest dynamic FEVER labels (actual multiplier), longer-scaling toasts, LAST SHIELD warning replaces duplicate damage toast, pause restart now two-tap confirm with BEST shown, shake toggle truly off, settings toggles show ON/OFF state and MUSIC row, stats renamed RESET PROGRESS with footer + disarm-on-close, REPLAY TUTORIAL button, shorter onboarding/how-to copy, game-over panel taller with score as hero (72px) and daily tag, title NO RUNS YET state, keyboard focus restored for menus (disabled only on in-game buttons), daily DONE suffix, export preset to targetSdk 35 / AAB / v1.0.0, project description + stretch aspect keep, icon.svg rearranged into a separated shape cluster.
