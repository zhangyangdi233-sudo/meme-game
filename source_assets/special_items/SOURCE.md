# The special items

One for each floor, and the six slips with a Tangut word on them. All of them were modelled and painted for this game; nothing in them was taken from
elsewhere but the typefaces and the Tangut characters named in `交接.md` and in the scripts. The handing-over (sizes, nodes, materials, how to make them anew)
is `交接.md`.

| Id | What it is | Where it is | In the game |
|---|---|---|---|
| `red_post` | the red post | floor one, out of one of the televisions in the second round | `assets/special/red_post.scn` |
| `logos` | a blue fountain pen (the planner, 2026-12-27: instead of the blue post) | on the white cloth of the church's altar, for whoever has the three bronzes | `assets/special_items/logos*.res`, in the hand `assets/special/logos.scn` |
| `enoch` | the green book | not in the game yet | |
| `diagnosis` | the ward's diagnosis | not in the game yet | |
| `slip`, `slip_b`, `slip_c` | three sheets folded in three ways; six slips are written on them | floor two, one in each look (`FloorTwoPlan.SLIPS`) | on the carpet `assets/floor_two/models/slip_1.scn` to `slip_6.scn`, in the hand `assets/special/slip_1.scn` to `slip_6.scn` |

The large models (`*.glb`, 29 to 86 MB each) with their pictures and scripts lie in the asset library, `exports/3D資產庫/特殊物品/` of `meme-game`.

    godot --path . --script res://tools/build_special_items.gd -- from=DIRECTORY items=logos                       # the pen on the cloth
    godot --path . --script res://tools/build_floor_two_papers.gd -- from=DIRECTORY shades=DIRECTORY               # the slips on the carpet
    godot --headless --path . --script res://source_assets/words_v1/build_special.gd -- logos FILE.glb lies        # what she holds in her hand

`shades` are pictures of how the carpet darkens round each sheet; `slip_shade.py` makes them.
