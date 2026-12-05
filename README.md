# Chromatic Drift

A one-thumb neon arcade survival game for Android built with **Godot 4.3**, **GDScript 2.0**, and a real-time **Chromatic Aberration** post-process shader.

## Core Mechanic
- **Drag anywhere** to steer the Prism Core (relative touch/mouse drag + WASD/Arrow keys).
- **Tap** (or press `Space` / Right-Click) to cycle your active color channel (**RED → GREEN → BLUE**).
- **Phase Through:** Hazards matching your active channel turn hollow and harmlessly pass through you for a **Phase Graze** bonus; mismatched hazards damage your 3-pip shield.
- **Prism Shards:** Collect shards to build up to an `8x` combo multiplier as waves escalate.

## Getting Started
- See [DOCS/SUMMARY.md](./DOCS/SUMMARY.md) for project status.
- Current tasks are in [DOCS/SCRATCHPAD.md](./DOCS/SCRATCHPAD.md).
- Roadmap & MVP scope are in [DOCS/ROADMAP_BARE.md](./DOCS/ROADMAP_BARE.md).

## Android Development
- **One-Click Deploy:** Connect your Android device via USB and click the Android icon in the top right of the Godot Editor.
- **Remote Debugging:** Enable `Deploy with Remote Debug` in the `Project -> Export` menu to see GDScript errors and prints from your device in the editor console.
- **Logcat:** Use `adb logcat -s godot` to view engine-level logs from the device.
