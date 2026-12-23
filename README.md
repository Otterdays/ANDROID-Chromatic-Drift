<div align="center">

<img src="./assets/hero-banner.svg" alt="Chromatic Drift — triple-coded neon arcade survival hero banner" width="100%" />

# Chromatic Drift

**A one-thumb neon arcade survival game for Android built with Godot 4.3, GDScript 2.0, and a real-time chromatic aberration shader.**

<p align="center">
  <a href="https://github.com/Otterdays/ANDROID-Chromatic-Drift/releases"><img src="https://img.shields.io/badge/Version-1.0.0-FF2E6B?style=for-the-badge&labelColor=0A0D1C" alt="Version 1.0.0" /></a>
  <a href="#tech-stack"><img src="https://img.shields.io/badge/Godot-4.3-14C7FF?style=for-the-badge&labelColor=0A0D1C&logo=godotengine&logoColor=white" alt="Godot 4.3" /></a>
  <a href="#tech-stack"><img src="https://img.shields.io/badge/GDScript-2.0-12F9A0?style=for-the-badge&labelColor=0A0D1C" alt="GDScript 2.0" /></a>
  <a href="#tech-stack"><img src="https://img.shields.io/badge/Renderer-Vulkan_Mobile-14C7FF?style=for-the-badge&labelColor=0A0D1C" alt="Vulkan Mobile" /></a>
  <a href="#android-development"><img src="https://img.shields.io/badge/Android-API_24+-FF2E6B?style=for-the-badge&labelColor=0A0D1C&logo=android&logoColor=white" alt="Android API 24+" /></a>
  <a href="https://github.com/Otterdays/ANDROID-Chromatic-Drift/stargazers"><img src="https://img.shields.io/github/stars/Otterdays/ANDROID-Chromatic-Drift?style=for-the-badge&labelColor=0A0D1C&color=12F9A0&logo=github&logoColor=white" alt="GitHub Stars" /></a>
</p>

<p align="center">
  <a href="#core-mechanics">Mechanics</a> &nbsp;·&nbsp;
  <a href="#architecture">Architecture</a> &nbsp;·&nbsp;
  <a href="#controls">Controls</a> &nbsp;·&nbsp;
  <a href="#android-development">Android Setup</a> &nbsp;·&nbsp;
  <a href="#project-structure">Structure</a> &nbsp;·&nbsp;
  <a href="#documentation">Docs</a>
</p>

</div>

---

## Core Mechanics

Hazards are **triple-coded** (color + shape + letter) so channel identity never depends on color alone.

| Mechanic | How It Works |
| :--- | :--- |
| **Phase Shifting** | Tap (or press `Space` / Right-Click) to cycle your active channel: **RED triangle (`R`) → GREEN diamond (`G`) → BLUE circle (`B`)**. |
| **Phase Graze & Skim** | Hollow dashed hazards matching your active channel are safe — pass through for a **Phase Graze** bonus. Skimming a solid hazard's edge awards a **Skim** bonus. Touching a solid bar costs 1 of 3 shield pips (with brief shift-grace). |
| **Combo & FEVER** | Prism shards build combo up to `x8` (with step-down decay if you stop collecting). Grazes, skims, and shards charge the **FEVER** meter — at 100%, scoring surges up to `x10`. |
| **Powerups & Chains** | **Heal** cross, **Magnet** horseshoe, **Chrono** slow-mo clock, and a screen-clearing **Nova** star. Grab all 5 shards in a formation for a flat chain bonus. |
| **Chroma Gates** | Every 5 waves, survive 3 triple-lane gates — one lane always matches your phase so you can move or tap-shift in time. |
| **9 Wave Pattern Families** | Gate, staggered, sweeper/pincer, wide, zipper, split-V, diagonal rain, weaving drifters, and rush hour — with capped speed/interval scaling and a scripted opener. |

## Game Flow & Polish

- **Attract-mode main menu** behind a translucent panel: the core demos itself, hazards hollow out on match, and channels silently cycle.
- **Persistent screens:** How To Play, Settings (sound FX, music, vibration, screen shake, reduced flashing, shader perf toggle), Stats (best score/wave, runs, dailies, grazes, prisms, time, two-tap reset).
- **Daily seed run:** deterministic date-hash run every day with dedicated best daily score tracking.
- **Pause & resume:** button, `Esc` / `P`, Android Back, or app focus-out (progress saves automatically).
- **Game over breakdown:** wave, grazes, prisms, time, max combo, and one-tap **Copy Score** to clipboard.
- **First-run onboarding:** 3 non-blocking hints (steer → tap-shift → graze) with a `SKIP` button.
- **Zero-asset audio & shader juice:** synthesized code-generated SFX and a generative synthwave music loop, trauma world-shake, hitstop/death slow-mo, particle bursts, shockwave rings, aurora/starfield backdrop, and a real-time chromatic aberration shader (`tint wash`, `vignette`, `low-HP pulse`, `fever speed-lines`, `damage glitch`).

## Controls

| Action | Touch / Android | Desktop / Keyboard |
| :--- | :--- | :--- |
| **Steer Prism Core** | Drag anywhere (relative touch drag) | Mouse drag or `WASD` / Arrow keys |
| **Cycle Channel (`R → G → B`)** | Tap anywhere (or second-thumb tap) | `Space` or Right-Click |
| **Pause / Resume** | On-screen `PAUSE` button or Android Back | `Esc` or `P` |

## Architecture

A scene-based Godot 4.3 architecture powered by a single `Global` autoload for state, signals, persistence, and timers.

```mermaid
flowchart LR
    MAIN["Main Scene (main.tscn)"] --> GLOBAL["Global Autoload (State & Save)"]
    MAIN --> PLAYER["PlayerCore (player_core.gd)"]
    MAIN --> SPAWNER["WaveSpawner (wave_spawner.gd)"]
    MAIN --> BG["ArenaBackdrop + FX Layer"]
    MAIN --> AUDIO["MusicBank + Synth SFX"]
    SPAWNER --> HAZARD["HazardBar (R / G / B)"]
    SPAWNER --> SHARD["PrismShard + Powerups"]
    GLOBAL --> SHADER["chromatic_drift.gdshader"]
```

## Tech Stack

| Component | Configuration |
| :--- | :--- |
| **Engine** | Godot `4.3` (`config_version=5`) |
| **Language** | GDScript `2.0` |
| **Renderer** | `Vulkan Mobile` (`textures/vram_compression/import_etc2_astc=true`) |
| **Viewport** | `1080×1920` portrait (`canvas_items`, aspect `keep`) |
| **Android Package** | `com.otterdays.chromaticdrift` (`minSdk=24`, `targetSdk=35`, `arm64-v8a`) |
| **Audio** | Low-latency procedural SFX + generative synthwave loop (zero audio files) |
| **Shaders** | Custom `chromatic_drift.gdshader` post-process pass |

## Android Development

> [!TIP]
> Touch emulation is intentionally disabled in `project.godot` (`emulate_touch_from_mouse=false`, `emulate_mouse_from_touch=false`) so Android drags never double-fire as mouse motion.

### Prerequisites

- **Godot 4.3** (with Android Export Templates installed)
- **Android SDK / NDK** and **JDK** configured in Godot Editor Settings
- An Android device (`arm64-v8a`, API 24+) with USB debugging enabled

### Clone & Run

```bash
git clone https://github.com/Otterdays/ANDROID-Chromatic-Drift.git
cd ANDROID-Chromatic-Drift
```

1. Open `project.godot` in **Godot 4.3**.
2. Connect your Android device via USB and click the **Android** one-click deploy icon in the top-right toolbar.
3. Optional: enable **Deploy with Remote Debug** under `Project → Export` to stream GDScript prints and errors to the editor console.

### Useful Commands

| Task | Command |
| :--- | :--- |
| **Inspect engine logs on device** | `adb logcat -s godot` |
| **Verify Gradle export output path** | Defined in `export_presets.cfg` → `bin/game.apk` |

## Project Structure

```text
ANDROID-Chromatic-Drift/
├── android/
│   └── build/                                  # Custom Android Gradle build template
├── assets/
│   └── hero-banner.svg                         # GitHub-safe Chromatic Drift hero banner
├── DOCS/
│   ├── ARCHITECTURE.md                         # System & Android build pipeline diagrams
│   ├── CHANGELOG.md                            # Release & polish pass history
│   ├── GAME_SUGGESTIONS.md                     # Feature & polish backlog ideas
│   ├── My_Thoughts.md                          # Design notes
│   ├── ROADMAP_BARE.md                         # Roadmap & MVP scope
│   ├── SBOM.md                                 # Software bill of materials
│   ├── SCRATCHPAD.md                           # Active tasks & scratch notes
│   ├── STYLE_GUIDE.md                          # Coding & visual conventions
│   └── SUMMARY.md                              # Project status overview
├── scenes/
│   ├── entities/
│   │   ├── hazard_bar.tscn                     # Triple-coded hazard bar scene
│   │   ├── player_core.tscn                    # Player Prism Core scene
│   │   └── prism_shard.tscn                    # Collectible shard & powerup scene
│   └── main/
│       └── main.tscn                           # Root game & UI entry scene
├── scripts/
│   ├── autoload/
│   │   └── Global.gd                           # State, channels, combos, fever & saves
│   ├── core/
│   │   ├── arena_backdrop.gd                   # Layered aurora & starfield backdrop
│   │   ├── fx_layer.gd                         # Particles, shockwaves & popups
│   │   ├── music_bank.gd                       # Generative synthwave music loop
│   │   ├── sfx.gd                              # Synthesized zero-asset sound effects
│   │   └── wave_spawner.gd                     # 9 wave pattern families & chroma gates
│   ├── entities/
│   │   ├── hazard_bar.gd                       # Phase matching & skim/graze logic
│   │   ├── player_core.gd                      # Relative drag, channel shift & shield
│   │   └── prism_shard.gd                      # Shard chains & powerup behavior
│   └── main/
│       └── main.gd                             # Attract mode, menus, pause & game flow
├── shaders/
│   └── chromatic_drift.gdshader                # Post-process aberration & fever FX
├── export_presets.cfg                          # Android export configuration (API 24–35)
├── icon.svg                                    # Triple-coded launcher icon
├── project.godot                               # Godot 4.3 project configuration
└── README.md                                   # This document
```

## Documentation

- [DOCS/SUMMARY.md](./DOCS/SUMMARY.md) — current playable status and overview.
- [DOCS/ARCHITECTURE.md](./DOCS/ARCHITECTURE.md) — system structure and Android Gradle build pipeline.
- [DOCS/ROADMAP_BARE.md](./DOCS/ROADMAP_BARE.md) — roadmap and MVP scope.
- [DOCS/SCRATCHPAD.md](./DOCS/SCRATCHPAD.md) — active tasks and follow-ups.
- [DOCS/CHANGELOG.md](./DOCS/CHANGELOG.md) — detailed change history.

---

<div align="center">

<sub>One-thumb neon arcade built with Godot 4.3 &nbsp;·&nbsp; <a href="#chromatic-drift">Back to top ↑</a></sub>

</div>
