# Echoes of the Celestial Staff

A Godot game project built with **GDScript** using the **GL Compatibility** renderer (`Godot 4.7`).

## Project Structure

- `assets/` — Art, audio, and game assets
- `data/` — Structured game data definitions
- `docs/` — Project documentation
- `scenes/` — Godot scenes (main scene: `res://scenes/core/bootstrap.tscn`)
- `scripts/` — GDScript gameplay and core autoload systems
- `tests/` — Automated project tests
- `PROJECT_PLAN.md` — Development roadmap and planning notes
- `PHASE_0_REPORT.md` — Phase 0 progress report

## Core Autoload Singletons

| Singleton | Script |
|---|---|
| `DebugManager` | `res://scripts/core/debug_manager.gd` |
| `EventBus` | `res://scripts/core/event_bus.gd` |
| `GameManager` | `res://scripts/core/game_manager.gd` |
| `InputManager` | `res://scripts/core/input_manager.gd` |
| `AudioManager` | `res://scripts/core/audio_manager.gd` |
| `SceneManager` | `res://scripts/core/scene_manager.gd` |

## Getting Started

1. Open **Godot 4.7** (or compatible Godot 4.x version).
2. Import `project.godot`.
3. Press **F5** to run from `res://scenes/core/bootstrap.tscn`.