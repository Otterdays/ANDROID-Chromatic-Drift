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
