# Neon City — design and implementation notes

## Reference direction

The browser build is used only as a reference for the game loop and world character. The Godot project is a clean implementation, not a port of its Three.js code.

- Arcade driving through a large Japanese city.
- A player car, a stable chase camera, and a readable speed HUD.
- An endless, deterministic road grid with distinct neighborhoods.
- Traditional machiya streets, residential blocks, commercial streets, and a denser downtown.
- Real low-poly Japanese architecture and street props from the repository asset library.
- Streaming around the player; distant chunks are released.

## World scale

- One chunk: 480 × 480 world units.
- Main block spacing: 240 units.
- The player drives along the XZ plane; forward is local -Z.
- Chunk generation is deterministic from integer chunk coordinates.
- Only a 3 × 3 neighborhood is generated around the player initially; the streaming window follows the car.

## Next gameplay systems

1. Traffic vehicles with lane-following and intersections.
2. Collision feedback, destructible street props, and repair.
3. Heat / police pursuit loop.
4. Cash, garage, vehicle selection, and upgrade economy.
5. Save data and a proper start / pause / garage interface.

These systems are deliberately not represented as fake UI or placeholder interactions. They will be implemented as actual gameplay systems.
