# Neon City — asset library

This repository contains the original Neon City HTML game and a collection of Japanese low-poly asset packs.

## Quick rules

- **Runtime format:** prefer GLB for Three.js. It can carry mesh and material data in one file.
- **FBX / OBJ / MTL:** keep as source or conversion alternatives; do not load all formats at runtime.
- **BLEND:** authoring source files; not browser runtime assets.
- **LOD:** use lower-detail variants for distant buildings where available.
- **Textures:** check paths and material references before moving files. Keep source pack folders intact until dependencies are verified.
- **Performance:** load only assets needed by visible chunks; cache loaded GLTF scenes and reuse geometry/materials. Do not instantiate hundreds of unique meshes every frame.

## Asset packs

| Pack | Files | GLB | FBX | OBJ | BLEND |
|---|---:|---:|---:|---:|---:|
| `LowPolyCastleTown_v1.0` | 107 | 26 | 26 | 26 | 1 |
| `LowPolyIzakayaAlleyPack_v1.0` | 99 | 24 | 24 | 24 | 1 |
| `LowPolyJapaneseTownBuildings_Blend_v1.2.1` | 110 | 0 | 0 | 0 | 99 |
| `LowPolyJapaneseTownBuildings_FBX_v1.2.2` | 161 | 0 | 148 | 0 | 0 |
| `LowPolyJapaneseTownBuildings_GLB_v1.2.1` | 163 | 144 | 0 | 0 | 0 |
| `LowPolyJapaneseTown_v1.0` | 127 | 31 | 31 | 31 | 1 |
| `LowPolyOnsenPack_v1.0` | 115 | 28 | 28 | 28 | 1 |
| `LowPolyShrinePack_v1.0` | 119 | 29 | 29 | 29 | 1 |
| `LowPolySushiJapanStreet_v1.0` | 119 | 29 | 29 | 29 | 1 |
| `SushiCounter_v1.0` | 132 | 32 | 32 | 32 | 1 |

## Curated catalog

See [assets/_catalog/README.md](assets/_catalog/README.md) for the Russian, category-based library. It contains 11 subfolders with indexes for all 343 GLB models, including variant groups, LOD levels, original paths and usage notes. The original source packs remain untouched.

The raw machine-readable source list remains available at [assets/manifest.json](assets/manifest.json).

## Integration status

The current `Neon City 3D (4).html` builds its city procedurally with Three.js r128. The asset library is stored separately and is **not yet loaded by the game**. Integration should be incremental: first replace selected procedural landmark/building props, then verify scale, orientation, materials, chunk lifecycle, draw calls and frame time before expanding.

## Important

Original asset pack directories are preserved. No source assets have been deleted, renamed, or converted by this catalog update.
