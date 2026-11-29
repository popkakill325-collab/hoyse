# Neon City — Godot Edition

A native Godot 4.7.2 3D city-driving project. The browser build is reference material only; the original HTML is not used at runtime.

## Run

1. Open the project with **Godot 4.7.2 stable** (the project targets this exact stable release).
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

## Engine and rendering baseline

- Target engine: Godot 4.7.2 stable.
- Desktop renderer: Forward+ (Vulkan), enabling the modern 3D rendering pipeline.
- Mobile renderer override: Mobile, for a future mobile export profile.
- GL Compatibility is no longer the project's default renderer.

## Implemented foundation

- Arcade driving controller with a smooth chase camera.
- Chunk streaming around the player.
- Deterministic road grid and district-based building selection.
- Curated Japanese GLB architecture and street props.
- Separate HUD and world rendering.
- Initial canal sections and atmospheric lighting.

## Not ported yet

Traffic AI, police pursuit, destruction/economy progression, vehicle garage and saving are planned gameplay systems, not fake buttons in the current foundation. See [DESIGN_NOTES.md](DESIGN_NOTES.md).

The project is isolated in this folder. The 16 curated GLB files are copied into the project asset tree from the repository's existing asset library; the original library remains untouched.
