# The realistic basement, prologue floor and camera (2026-12-16)

The planner asked for the first basement to look as real as it can, with the unmodified version as the base: the dark
green striped paper, the dim light and the cream stair side stay; wear is light and comes second. The rules of the rooms,
the colliders and the node names are the v3b model's.

## Outside sources

From ambientCG (<https://ambientcg.com>, CC0 1.0), 4K-JPG sets downloaded 2026-12-16: `Concrete042A`, `Concrete042C`,
`Concrete028`, `Carpet016`. They are not kept in the repository; `make_real_surfaces.py` needs them unpacked side by side.
Everything else is made by the scripts here. The television's lettering is set in the project's own Roboto Condensed.

## What each script makes (into `assets/chapter1/real/`)

| Script | Makes |
| --- | --- |
| `make_real_surfaces.py <scans> <out>` | concrete, plaster, masks, carpet pile and plan, lens dirt |
| `make_wallpaper.py <out>` | `Real_Paper_marks.png`, `Real_Paper.obj` (the paper that has lifted) |
| `make_wood.py <out>` | `Real_Wood_*` |
| `make_props.py` (Blender, with `props_kit.py`) | `Basement_Real_Props_v1.glb`: tables, chairs, console, sealed door, tape |
| `make_tv.py` (Blender, with `props_kit.py`), `make_tv_print.py <font> <out>` | `Basement_Real_Tv_v1.glb`, `Real_Tv_print.png` |
| `dump_stage.gd`, then `bake_light.py` (Blender), `pack_light.py` (Blender), `save_cubes.gd` | `Basement_Real_v1.glb` (the shell with a light map UV), `Real_Light_*`, the ambient cubes |

Each script's head says how it is called. Bake again after moving a lamp, a wall or a large prop; changing a lamp's
energy needs no new bake, since the light is stored lamp by lamp and follows the lamps in the game.

## In the game

- `scripts/world/basement_real.gd` swaps the meshes in (`refine`) and lays the materials and baked light (`dress`).
- `scripts/world/prologue_water.gd`: the opening's black floor, lit by the white door alone (planner, 2026-12-16: no other
  lamps, no glow round the door, as close to the unmodified opening as it can be).
- `scripts/world/motion_blur.gd`: the blur of the moving camera. Without a renderer (headless) it is absent.
- `tests/test_basement_real.gd` holds what must not change.
