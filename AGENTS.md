# Project Guide & Rules — Abyss Haven

## Overview
This repository holds **Abyss Haven**, a 2D pixel-art ocean diving, treasure hunting, shark combat, and surface base-building web game built with zero-dependency HTML5 Canvas and ES Modules.

## Tech Stack & Constraints
- **Runtime**: Browser ES Modules (`index.html` + `src/`) served via Node.js (`node server.mjs`, port `4173`) — **keep dependencies zero** unless the user explicitly asks to introduce a bundler or framework.
- **Pixel Graphics Standard**:
  - Internal render buffer MUST stay fixed at **`480 × 270`** (`VIRTUAL_WIDTH × VIRTUAL_HEIGHT`) with `ctx.imageSmoothingEnabled = false` and CSS `image-rendering: pixelated`.
  - Sprites in `src/rendering/sprites.js` use dark outlines (`#0c1628` or similar) and high-contrast highlights so entities remain clearly readable against every ocean depth biome.
  - Deep-water lighting darkness should remain capped (`<= 0.58`) with a clear headlamp radial halo so terrain and enemies stay readable ("nhìn rõ rõ đẹp đẹp").
- **Testing**:
  - All logic changes in `src/core/`, `src/world/`, `src/entities/`, `src/config/`, or `src/rendering/sprites.js` must pass `npm test` (`node --test tests/*.test.js`).
  - Keep pure game rules (`src/core/state.js`, `src/world/worldGen.js`) decoupled from DOM APIs so `node --test` can run them headless without a browser.

## Architecture Conventions
- `src/config/gameData.js`: Single source of truth for map constants (`WORLD_COLS`, `WORLD_ROWS`, `SURFACE_ROW`), biomes, resources, relics, `BASE_SLOTS`, `GEAR_UPGRADES`, and `ENEMY_TYPES`.
- `src/core/state.js`: All progression math (`computePlayerStats`, `buildOrUpgradeStructure`, `upgradeGearItem`, `bankDiveBag`, save serialization).
- `src/world/worldGen.js`: Seeded procedural generation (`createRng(seed)`). Always guarantee unobstructed swim shafts from the Surface Pier down to the Abyssal Vault (`tests/gameLogic.test.js` checks BFS reachability).
- `src/entities/`: Diver, enemies, and pickups/effects update loops.
- `src/rendering/`: Integer-snapped rendering (`Math.round` coordinates for sharp pixels).
- `src/ui/hud.js`: HUD bars, resource strip, and Base/Gear/Vault modals.

## Git & Cross-Machine Handoff Workflow
- The user develops across an office PC and a home PC via Git (`origin/main`).
- Before ending a session or pushing changes, update `HANDOFF.md` with what was built, verified test results, and suggested next features.
---

## Scope B: VỰC XANH (`game3d/` — Godot 4.7.2 3D Desktop)

### Tech Stack & Direction
- **Engine & Runtime**: **Godot Engine `4.7.2.stable.official`** + **GDScript**, `Forward Plus` renderer, targeting Windows Desktop offline (`i7-8700 / GTX 1050 Ti / 16 GB RAM` reference PC).
- **Visual & UI Standard**:
  - First-person 3D, soft low-poly tropical aesthetic (`#EADFC8` sand cream, `#3A9E9A` shallow teal, `#102C3A` deep slate-blue, `#69866B` soft foliage green, `#D98969` coral orange, `#F5F1E7` ivory text).
  - Vietnamese UI (`Tiếng Việt`) using bundled `NotoSans-Regular.ttf` / `NotoSans-Bold.ttf` (`game3d/assets/fonts/`).
- **Module Boundaries (`game3d/scripts/`)**:
  - `data/`: Config constants with explicit units (`seconds`, `meters`, `mps`, `kg`), starter definitions — decoupled from UI and physics.
  - `core/`: Pure `RefCounted` simulation rules (`SurvivalModel`, input setup, audio synth) decoupled from UI.
  - `world/`: Seeded island/pier/lagoon/reef terrain, water `Area3D`, and `InteractableItem` nodes.
  - `player/`: `CharacterBody3D` walk/swim/pier-exit locomotion, smooth camera, `RayCast3D` look-at targeting, pause handling.
  - `ui/`: Dive-computer HUD, return-bearing indicator, and Pause menu (reads state, emits intents; never mutates resources directly).
- **Save Isolation**: Use `user://vuc_xanh_save_v1.json` (and backup `.bak.json`); never touch `abyss_haven_save_v1`.
- **Verification**: Run `godot --headless --path game3d --import` and `godot --headless --path game3d --script res://tests/smoke_test.gd` alongside live playtesting, distinguishing automated headless checks from live visual/playtest measurements.