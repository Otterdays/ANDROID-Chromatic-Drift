<!-- PRESERVATION RULE: Never delete or replace content. Append or annotate only. -->
# Roadmap (Bare Scaffold)

Fill sections as decisions land. Keep this file thin until scope is real — expand into phased tasks in `SCRATCHPAD.md` or a future detailed roadmap.

---

## North Star

- **Product one-liner:** _[e.g. “One-thumb puzzle where color channels drift apart.”]_
- **Chosen concept (from suggestions):** _[link or name from GAME_SUGGESTIONS.md]_
- **Non-goals for v1:** _[e.g. no multiplayer, no IAP, no narrative campaign]_

---

## Constraints

| Area | Record |
|------|--------|
| Engine | Godot 4.x, GDScript |
| Platform | Android (min SDK / target SDK: TBD) |
| Input | Touch primary; optional gyro / haptics: TBD |
| Session target | _[e.g. 2–5 min]_ |
| Team / time | _[solo / pair; weeks available]_ |

---

## Phases (empty checklist)

### Phase 0 — Intent
- [ ] Lock North Star + non-goals
- [ ] Pick vertical slice mechanic
- [ ] Note risks (tech, scope, content)

### Phase 1 — Vertical slice
- [ ] Single playable scene (greybox)
- [ ] Win / lose / restart
- [ ] Build runs on device

### Phase 2 — Android pipeline
- [ ] Export preset(s) verified
- [ ] Signing / keystore process documented (no secrets in repo)
- [ ] Performance pass on target devices

### Phase 3 — Content & UX
- [ ] Level or wave structure (as applicable)
- [ ] UI pass (menus, settings, accessibility basics)
- [ ] Audio pass (optional for slice)

### Phase 4 — Ship candidate
- [ ] Store listing assets checklist
- [ ] Privacy / permissions review
- [ ] Release build + smoke test

---

## Decision log

| Date | Decision | Rationale |
|------|----------|-----------|
| _YYYY-MM-DD_ | _…_ | _…_ |

---

## Links

- [GAME_SUGGESTIONS.md](./GAME_SUGGESTIONS.md)
- [SUMMARY.md](./SUMMARY.md)
- [ARCHITECTURE.md](./ARCHITECTURE.md)

---

## MVP Lock-In (2026-12-04)

- **Chosen Concept:** **Chromatic Drift** (Tier A — `GAME_SUGGESTIONS.md`)
- **Product One-Liner:** One-thumb neon arcade survival where you drag to steer and tap to phase-shift between R/G/B color channels as a live chromatic aberration shader splits the world.
- **Core Loop (v1 MVP):**
  - Drag anywhere to steer the Prism Core (relative touch/mouse drag + WASD/Arrows fallback).
  - Tap (or Space/Right-Click) to cycle active channel (`RED` -> `GREEN` -> `BLUE`), triggering a Chromatic Snap shader pulse and Android haptics (`Input.vibrate_handheld()`).
  - Hazards matching your active channel phase harmlessly through you (+Phase Graze bonus); mismatched hazards damage your 3-pip Shield.
  - Collect Prism Shards for bonus points and combo multipliers; survive escalating waves.
  - Title overlay -> Active Play -> Game Over with Best Score persistence (`user://save_data.cfg`) -> Instant Retry.
- **Non-goals for v1:** No multiplayer, no IAP, no external asset packs (100% procedural/vector + shader visuals), no narrative campaign.

### Decision Log (Appended)
| Date | Decision | Rationale |
|------|----------|-----------|
| 2026-12-04 | Selected **Chromatic Drift** for MVP | Builds directly on `shaders/chromatic_aberration.gdshader`, fits 1080x1920 portrait one-thumb play, and delivers high visual polish with zero external art dependencies. |
