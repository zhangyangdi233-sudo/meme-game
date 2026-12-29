# The ride to floor two (2026-12-25)

What lies in `assets/elevator_ride/`, where it comes from, and how it is made again. The planner approved the ride as a
page first (「他遮住了鏡頭」: `research_notes/第二層電梯監視器方案` in the main copy, `meme-game`); everything here was
taken over from that page. The code is `scripts/world/elevator_ride*.gd` and `shaders/elevator_ride*`.

## What each file is and which script makes it

Every script was run again on 2026-12-25 and gave the files in the game back byte for byte. `素材` is the folder
`research_notes/第二層電梯監視器方案/素材` in the main copy.

| File | What it is | Made by |
| --- | --- | --- |
| `elevator_ride_hand.glb` | his left hand and cuff, 18 bones, with the whole slap as one animation | `export_hand.py hand.bin hand.json <out.glb>` |
| `palm.png` | the palm: r its lines, g how rosy, b the veins, seen in night vision only | 素材 `scripts/maps.py` |
| `print_film.png` | the print on the glass, for the player's own eyes | 素材 `scripts/maps.py` |
| `print_soft.png` | its soft layers: r mist, g the print out of focus, b which part dries last | `pack_print.py <素材> <out.png>` |
| `elevator_ride_body.glb`, `body_atlas.png`, `body_face.png` | him: the green low-poly EMIDA of the planner's website, with `idle`, `walk` and `look_up` | `trim_body.py <ciba_rigged.glb> <out folder>` |
| `eye_glyphs.png` | the 59 characters the eyes are made of, dark to light | `make_glyphs.py <DejaVuSansMono-Bold.ttf> <out.png>` |
| `sound_hum_loop.wav`, `sound_doors.wav` | the elevator as the camera's thin microphone has it | `cut_sounds.py` from `assets/audio/sfx/elevator_ride_loop.wav` and `elevator_doors.wav` |
| `sound_breath.wav`, since 2026-12-26 | the breath in the car: a girl's, as the planner asked | the CC0 recording in `assets/audio/body/SOURCE.md`, cut by `tools/hotel/body_sounds.py`; as long as before, breathing in and out at the same moments |
| `sound_*.res`, since 2026-12-27 | all that she and her hand do and the eyes' lids: real recordings (the planner found the reckoned ones too artificial), and the keyboard the texts are typed on | cut from the recordings named in `RECORDINGS.md`; `res://tools/build_way_sounds.gd -- from=DIR to=res://assets/elevator_ride/` saves them |
| `sound_swell_told.res`, since 2026-12-27 | the same tone as `sound_swell.wav`, longer, for a ride that is told: the eyes stare longer over the page that falls apart | `swell_told.py <sound_swell.wav> <out.wav> 4.86`, by the page's own recipe; saved like the recordings above |
| `broken_type.res`, since 2026-12-27 | the characters of that page (`ElevatorRideBroken`), each of them heavy with ink and worn | `broken_type.py <folder> <cmtt10.ttf>`, then `res://tools/build_elevator_ride_type.gd -- <folder>`. It reads its characters out of `scripts/world/elevator_ride_broken.gd`: run both again after changing the words there |
| `sound_swell.wav`, `sound_tick.wav`, `sound_turned.wav` | the tone of the eyes' stare, which the planner likes as it is, and the camera's own clicks | `page_sounds.js` in the page, then `cut_sounds.py` |

`hand.bin` and `hand.json` are the hand as the page has it; the scripts that model it are in 素材 `scripts/`
(`base.py`, `hand1.py`, `hand2.py`, `maps.py`). The page's breath, steps and typing are made of random noise, so
`page_sounds.js` gives sounds that are alike and not the same to the byte.

## Numbers that stand in two places

- When the hand hits, slips and rests: `HIT`, `SLIP`, `REST` in `export_hand.py` and `HIT`, `SLIPS`, `REST_*` in
  `scripts/world/elevator_ride.gd`. Change them together; `test_elevator_ride` holds the clip against the ride.
- The curve of the camera's lens: `BARREL` and `UNBENT` in `shaders/elevator_ride.gdshaderinc` and `_bend` in
  `scripts/world/elevator_ride_eyes.gd`. The curve of the game's own filter: `lens_barrel` and `lens_edge` in
  `shaders/vhs_screen.gdshader` and in `shaders/elevator_ride_print.gdshader`, which stands still under it. The same test
  compares both.
- `HUM` and `VOLUME` in `cut_sounds.py` and `HUM_AT` in `scripts/world/elevator_ride_sound.gd`.
- `tests/fixtures/elevator_ride.json` holds the page's own timeline; the ride is tested against it. `page_timeline.js` in
  the page gives that file, byte for byte. Whoever changes the timeline on purpose has to change the page too, or write the
  file by hand.

## Where the game is not the page

- Over the doors the page lights 3 and then 2, the game 1 and then 2: the dream's own elevator shows 1 before the cut to
  the camera, and the sign must not jump there.
- Before the open doors the page shows a picture of the dream and of floor two, the game what really stands there.
- The keys are shown from when they move him, 2.2 s into the ride, the page shows them a second earlier.

The game is made for the Forward+ renderer. A computer that can do neither Vulkan, Direct3D 12 nor Metal falls back to the
Compatibility renderer: the ride runs there too, but its colours are pale and the hand's sleeve is pink, because that
renderer keeps no numbers above 1 in a picture (`OF_HAND`). The rest of the game loses its fog and reflections there.

## Whose work it is

- **The crimson eyes** are after [crimson-ascii-eye](https://github.com/Deathmetal-1/crimson-ascii-eye) by larp.archive,
  MIT licence. The credits have to name it, and `assets/elevator_ride/LICENSE-crimson-ascii-eye.txt` has to go with every
  copy of the game: the export leaves text files out, so `exports/_build/build_demo.sh` puts it beside the program.
- **The eyes' characters** are drawn with DejaVu Sans Mono Bold (`LICENSE_DEJAVU`).
- **The page that falls apart** is set in the game's own Noto Sans SC Medium (OFL) and in Computer Modern Typewriter (`cmtt10` of the BaKoMa fonts,
  Copyright 1994, 1995 Basil K. Malyshev; it comes with matplotlib, whose `LICENSE` holds its terms). Its use and embedding are free and need no
  notice; the game has pictures of its letters and not the font. How it looks is after pictures the planner chose; nothing of them is in it.
- **The elevator's hum and doors** are cut from CC0 recordings, see `assets/audio/dream/SOURCE.md`. The hand, the steps, the cloth, the eyes' lids and the
  keyboard are cut from recordings that are all CC0; who made them and where they were published is in `RECORDINGS.md`. Only the
  stare's tone and the camera's clicks are synthesised by the page.
- **The body** is the planner's own, from their website (`3d-assets/character/rigged/ciba_rigged.glb`). The hand, its
  palm and its print were made for this ride.
