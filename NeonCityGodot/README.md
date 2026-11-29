# Neon City — Godot Edition

A new Godot 4 project built from the Neon City browser game as a gameplay and art-direction reference. This is a separate implementation; the original HTML is not used at runtime.

## Run

1. Open Godot 4.3 or newer.
2. Import `NeonCityGodot/project.godot`.
3. Wait for the GLB assets to import.
4. Press F6/F5 or run the main scene.

## Controls

- W / Up — accelerate
- S / Down — brake / reverse
- A / Left — steer left
- D / Right — steer right
- Space — handbrake
- L — headlights

## Current foundation

- Arcade driving controller with a chase camera.
- Chunk streaming around the player.
- Deterministic road grid and district-based building selection.
- Curated Japanese GLB architecture and street props.
- Separate HUD and world rendering.
- Initial canal sections and atmospheric lighting.

The project is intentionally isolated in this folder. The 16 curated GLB files are copied into the project asset tree from the repository's existing asset library; the original library remains untouched. The source HTML remains available as a reference and is not modified by this Godot rebuild.
