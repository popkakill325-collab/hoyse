# Godot Edition

A native 3D city-driving project built with **Godot 4.7.2 stable**. The browser build is reference material only; the original HTML is not used at runtime.

## Run

1. Open `NeonCityGodot/project.godot` with Godot **4.7.2 stable**.
2. Let Godot import the GLB assets.
3. Press F6/F5 or run the main scene.

The repository contains **25 building GLB models** and **33 prop GLB models**. The city generator currently places the building set; prop placement is kept out of the active generator until the road and building layout is locked down.

## Controls

- W / Up — accelerate
- S / Down — brake / reverse
- A / Left — steer left
- D / Right — steer right
- Space — handbrake
- L — headlights

## Godot 4.7.2 renderer setup

- Desktop: **Forward+ (Vulkan)**.
- Mobile renderer override: **Mobile**.
- Procedural sky with sky-based ambient and reflected lighting.
- Filmic tonemapping, distance fog, SSAO and screen-space reflections.
- Directional sunlight with a bounded shadow distance.

## City streaming and performance

- Deterministic **480 × 480 m** chunks, streamed in a 3 × 3 active window.
- Building GLBs are requested with `ResourceLoader.load_threaded_request()`; the game polls their status while the scene is active.
- Road, sidewalk and lane-marking geometry uses `MultiMeshInstance3D` instead of hundreds of separate mesh nodes.
- Chunk construction is queued nearest-first and budgeted across frames.
- Each chunk uses one static physics body for its ground and building collision shapes.
- Imported model bounds are cached and reused when placing repeated buildings.
- Building geometry fades out by distance to avoid rendering the entire streamed skyline at full detail.
- District layout separates dense low-rise housing, full-size apartment slabs, commercial/resort areas and downtown blocks. Apartment GLBs are placed on larger two-lot parcels to preserve their authored height.

## Validation

The repository includes a headless Godot validation workflow. It imports the project with Godot 4.7.2, launches the main scene, waits for asset loading and checks that the streamed chunks and building instances were created.

Run the same check locally from the repository root:

```bash
godot --headless --path NeonCityGodot --script res://tools/ci_validate.gd
```

The asset audit tool can be run separately:

```bash
godot --headless --path NeonCityGodot --script res://tools/asset_audit.gd
```

## Not implemented yet

Traffic AI, police pursuit, destruction/economy progression, vehicle garage and saving are not represented by fake buttons. They remain future gameplay systems.
