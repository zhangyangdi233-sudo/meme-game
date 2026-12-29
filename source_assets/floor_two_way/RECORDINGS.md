# Recordings in the maze of floor two

The fall into the gap (`FloorTwoFall`), the things that got stuck (`FloorTwoDoubles`) and the steps in the tiled film's water (`film_water.gd`).

Every recording named here was published by its author under Creative Commons 0 (read on its page on 2026-12-27), so that no credit is owed; they are
named all the same. The recordings themselves are not kept in the project, only the cut pieces are. `cut_fall.py` says what was taken from where, to the
hundredth of a second.

| Recording | Author | Page |
|---|---|---|
| Light Rain Jacket Ruffle | Dee113311 | <https://freesound.org/people/Dee113311/sounds/881526/> |
| fabric movement fast (polyester) | Yuval | <https://freesound.org/people/Yuval/sounds/188175/> |
| Rubbing The Wind Screen of My Microphone | Seth_Makes_Sounds | <https://freesound.org/people/Seth_Makes_Sounds/sounds/621311/> |
| handling noises.WAV | lartti | <https://freesound.org/people/lartti/sounds/523833/> |
| Barrel Bangs | unfa | <https://freesound.org/people/unfa/sounds/212463/> |
| Plastic Camera Handling Noises.wav | bmacphail | <https://freesound.org/people/bmacphail/sounds/569534/> |
| Plastic break | timtimmerson58 | <https://freesound.org/people/timtimmerson58/sounds/869580/> |

| File (`assets/floor_two_way/sound/`) | What one hears | Made of |
|---|---|---|
| `falls.res` | her jacket and the air at the microphone, faster and faster, and every storey's edge going by | wind screen, jacket, cloth, one step on the hotel's carpet |
| `lands.res` | the camera hits the carpet, hops once, slides and lies | barrel (an octave lower), handling, plastic, steps on the hotel's carpet |
| `taken.res` | a hand comes and picks it up | cloth, handling, camera, jacket |
| `jerks_0.res` to `jerks_2.res` | a tenth of a second, four times over | handling, a step on the hotel's carpet |

The steps on the hotel's carpet come from the planner's own clips of the hotel (`source_assets/hotel_sounds_v1/`).

`assets/film_floors/sound/wet_1.res` to `wet_12.res` are cut out of the church's wading (`assets/church/`), which the planner has approved: the slap and the
spray of the foot, without the long gurgle of the leg that is pulled through the water (`cut_wet_steps.py`).

    python3 -I source_assets/floor_two_way/cut_fall.py OUT                 # needs the recordings, in the folders its SOURCES name
    godot --headless --path . --script res://tools/build_way_sounds.gd -- from=OUT [to=res://assets/film_floors/sound/]
