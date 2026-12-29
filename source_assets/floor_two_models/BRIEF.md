# Floor two of the game: the photoreal pieces

A first person psychological horror game. Floor two is a Japanese business hotel turned into a maze ("backrooms"): narrow papered corridors, thick carpet, doors, low ceilings,
every storey is the tenth. A playable white box of it exists; each of its pieces is now replaced by a realistic one with the same name, place and size.
The user judges by one question: does it look like a phone video of a real hotel? First priority is PBR material quality and light, then the pseudo-documentary feeling.
A photoreal film of the same hotel is finished; its makers (walls, doors, ceilings, lamps, room, window) are what you build with, so your piece must sit beside theirs without a seam in quality.

## What "real" looks like: look before you build
- The user's own phone footage: ref pictures in S/ref/hi/*.jpg (corridor), S/ref/6597_a.jpg and S/ref/room, S/ref/win (room and window), S/ref/doors.jpg, S/real/ref_*.jpg.  (S = /tmp/aphasia_work)
- The film: /path/to/meme-game/exports/第二章_飯店後室/劇照/*.png; frames S/renders/v2_b_g/f_*.png.
- The corridors of the maze as they are now: S/floor2/shots/plain/*.png. Lessons learned on the film: S/real/REALISM.md (read it).
- What gave earlier versions away: edges without radius, no thickness, no joints or seals, even wear, one colour without variation, things that touch without a contact shadow or that float, repeated copies,
  wrong size, noise that looks painted on, too dark or too yellow. The hotel is clean and maintained: wear is slight and where hands, shoes and trolleys really get to.
- 95 % real, one thing wrong. The wrong thing is the plan's (a corridor upside down, a room too long); never add horror decoration, blood, dirt, eyes, warnings.

## Axes, places, sizes
Metres. x right, y ahead, z up, origin on the floor in the middle of the hall's south wall. All coordinates are the maze's own plan. The shape of every white box piece is in
/path/to/meme-game/source_assets/floor_two_whitebox/whitebox.js (read the lines of your pieces; `box(x0,y0,z0,x1,y1,z1)`, `quad`), sizes and origins in pieces.json beside it, the plan in S/floor2/plan.json.
A corridor is 1.6 wide, 2.18 high; the player is a circle of radius 0.34 with eyes at 1.56. The way must stay as wide as in the white box, wall faces and floors must lie where they lie there. Things may only be thicker outwards (door reveals, wall thickness).

## How you build
S/floor2/maze_lib.py is the library: read it completely (it is short), then S/floor2/pieces/plain.py as an example. It gives you every material and maker of the film: `K` hotel_kit, `SC` hotel_scene, `SIGNS` hotel_signs, `HM` hotel_materials, from
S/film2_src/hotel (READ ONLY; read the maker you use). Your part is one file S/floor2/pieces/<part>.py with

    from maze_lib import *
    VIEWS = {"name": (eye, target[, horizontal fov, default 100])}     # what the player really sees: eye height 1.56, from where he stands
    WALK = [[(x, y), (x, y)], ...]                                      # where he walks (or {"right": [...], "wrong": [...]})
    def build(s, state=None): ...                                       # s is a Site; s.put(mesh, piece, matrix), s.corridor(...), s.node(...), s.lamp(...), s.light(...)

- Every object belongs to a piece (`s.put(me, "piece_name", mx)`): the names of pieces.json. Parts with two states build ONE of them per call (`state="right"` or `"wrong"`; None means "right").
- Meshes: closed or never seen from behind, normals outwards, no two faces closer than 1 mm behind each other, no mirrored matrices (mirror the mesh data and flip its faces, or turn things instead of mirroring them: lettering must stay readable).
  Small radius (1-4 mm, 2-3 segments) on every edge one can see from near, `f.smooth` and sharp edges set so that no flat face looks bent. UVMap in metres (1 UV = 1 m) for surfaces with repeating textures.
- Materials: use the film's wherever one fits. New ones are Principled with textures you draw yourself (numpy/PIL, S/venv/bin/python; base colour, roughness, normal or height; at most 2048, seamless where they repeat; in S/floor2/tex/<part>/) and only
  the node types that check.py allows, because they are translated into the game's shaders by a program. Vary roughness, not only colour: that is what light shows. Colours are linear, in the range of the film's (the camera's white balance is warm: a neutral white wall is (0.70, 0.62, 0.52)).
- Light comes only from things one sees: `s.lamp(piece, mx)` for the hotel's downlights, `s.light(piece, mx, watts, ...)` in front of something that visibly glows (an emissive face of the same brightness). No fill lights. Light is baked later with Cycles; nothing that moves by itself.
- Budget: a prop up to 30 000 triangles, a corridor piece about what plain.py makes per metre. Bevels and silhouettes first, invisible insides never.
- No downloads. No brands, logos or product names; Japanese lettering is right for this hotel (short, correct, as on real equipment). No faces of real people.

## Tools (nothing else may start Blender)
- `S/floor2/look.sh PART --clay --views a,b --res 960x540`: shape only, about 5 s. Use it for everything about shape.
- `S/floor2/look.sh PART --views a --res 640x360 --spp 40`: in the light of the film, developed like the film (about 1 min, queued for everybody, so take few and look at them well; 960x540 --spp 96 for the final ones). Pictures: S/floor2/shots/PART/<view>.png.
  Options: `--eye x,y,z,tx,ty,tz` for a view of your own (saved as own.png), `--fov 40` to go near, `--state wrong`, `--near 0` without the ordinary corridors around, `--with other_part`.
- `S/floor2/check.sh PART [--state ...]`: measures size, free way, holes, back faces, fighting faces, materials, UV scale. Lines that begin with BAD must be repaired, or explained (rays may leave where another part is still missing).
- The Mac is shared with other people's renders: never run Blender, Godot or anything heavy in another way, never use more than one of these commands at a time, never touch processes you did not start.
- Write only in: S/floor2/pieces/<your part>.py, S/floor2/tex/<your part>/, S/floor2/shots/<your part>/, S/floor2/ref/<your part>/. If maze_lib.py lacks something, put it into your own file and say so in your report. Never write into the user's project folders. No git commands.

## How you work
1. Look at the reference pictures that matter for your part (Read them), read the white box lines, maze_lib.py, plain.py, the makers you will use.
2. Know the real thing: how is it made, what parts, what sizes in mm, what joints, screws, seals, labels, where is it worn. Write the ten features that make it recognisable as a comment at the top of your file.
3. Shape with --clay from near and from far. Then materials and light with a few real looks. Put your picture beside a reference at the same size and say honestly what gives it away; repair the worst first; at least three rounds.
4. Run check.sh for every state. Take final pictures of every view.
5. Report. Be honest: what is still weak matters more than praise. Somebody else will compare your pictures with the footage.

## 26 December: what changed (this section wins over everything above)
The user walked through the first version and said, in their words: "the hotel should feel more like the backrooms. Suitcases and clothes make it feel far too lived in. The whole scene a little like the backrooms: not quite
reasonable, and yet it looks fairly normal: an uncanny feeling." So:
- **Nobody lives here.** No belongings, no clothes, no luggage, nothing left behind by a person. Clean, empty, repeating, maintained by nobody one ever sees.
- **The uncanny comes from ordinary hotel parts in a wrong place, number, size or direction,** built exactly as well as in a real hotel, as if the builder had thought nothing of it. Slightly, never a spectacle: no decay, dirt, blood,
  no faces, no messages. If a stranger glanced at a picture he should think "a hotel", and only then "wait".
- Every storey is the tenth; deep in the maze every room is 1010.
- The way through floor two now: lift -> the small hotel the film was made of (hall without a lift in its well, long corridor) -> fire door -> a small concrete lobby -> second fire door -> the maze, which begins with the wrung corridor
  -> ... -> the same hall, and now a lift stands in its well. So the maze's own hall is seen only at the very end; the maze begins at the crossing (2,0), whose west side is the lobby's second door.

New in the tools:
- `HANG = {"piece": [(x, y, z, turn_about_z_in_radians), ...]}` in a part: that piece is built at its own origin (a door leaf at its hinge, a machine at its own foot) and the game carries it about. look.sh, check.sh and assemble.py
  put it to the first place (its light is baked there) and copies to the others. Use it for everything that moves, that stands in two places or that the game swaps.
- `WRONG = (r"regex", ...)` in a part: pieces that exist only in the state "wrong"; the piece they replace is then not built. States: `build(s, state)` gets "right" (or None), "wrong", "storey", or "lobby".
- `s.own_end(x, y, r)`: the closed side r (0 north, 1 east, 2 south, 3 west) of the crossing at x, y is built by you: the papered wall there goes, and what you build has to close the side again, 1.6 m wide, carpet to ceiling.
- `with s.cell_of("n-3,6"):` what you put down for "maze" in there belongs to that crossing however far behind its wall it lies (a niche, a stair, a room): it is shown together with it.
- `NEW_PIECES = ("name", ...)` in a part: names that are not in pieces.json.
- Your predecessors' reports: S/floor2/ref/<part>/handover.txt. The state before today: S/floor2/before_1226/ (read only).
- The game puts its own shaders on your materials by translating the node trees: stay with the node types check.py allows. Things with glass, water or a picture that changes: give the material a clear name of its own and say in your
  report what it should do; I write that shader by hand.
- Time and money are limited today: decide quickly, get the shape right with --clay, take few pictures in the light, and write your file early so that nothing is lost if you are stopped. Aim to be done in about an hour.
  When others hold the graphics card, prepare the next change meanwhile; do not poll in short intervals.
