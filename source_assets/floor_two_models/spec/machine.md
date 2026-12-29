# RESUMED 26 Dec 13:35 (read this first)
The work on this part was interrupted, not finished. Read ref/<part>/notes.md and look at the newest pictures in shots/<part>/ before anything else, keep what is good, finish what is open, then report. Do not start over.
CHANGED PLACE: the first machine does not stand at (0, 43.35) any more but at crossing (-1,8), north side: HANG (-5.1, 43.35, 0, 0). The second stays at (-5.1, 28.05, 0, -pi/2). Change HANG and check that nothing else hangs or stands on that side of (-1,8).
Open: the fall (best so far seed 2, flap mass 2 to 3.5: 33 bottles stay in, 7 come out). Choose, write the final ref/machine/fall.json and tex-free data beside it, look at five moments of it in pictures, then the final pictures of all four states (drinks, pills, jammed flap, red water) in the light, then report.

# Part "machine": the drinks machine, twice, and what happens in it (pieces/machine.py)

The user's words: "the drinks machine is a bit too flat, a normal one is deeper." and: "when the player sees the machine for the first time, what is in it suddenly becomes strange: no drinks but medicine bottles, one beside the other; then one hears them fall one
by one into the mouth below until it is jammed full. When he sees a machine the second time and comes near, red water runs out of it, and after a moment everything is normal again at once." It belongs to the main character's inner world (hospital, medicine).

Take the machine that exists (`vend(M)`, `bottle`, `can`, its materials and `vend_lights` in S/floor2/before_1226/pieces/props_hotel.py, textures S/floor2/tex/props_hotel) as the base: copy the code you need into your own file and your textures' names begin with mc_.
Its front, light and size are good. New:
- **Depth 0.62 m** instead of 0.39: own frame as there (x right, y to the wall, wall face at y = 0.80, foot on z = 0): the back stays 25 mm off the wall, the front face is now at y = 0.18. Real sides: steel panels with a horizontal bead or a pressed field, a seam where the door
  meets the body (door slab about 90 mm deep), hinges, ventilation louvres low at the side, levelling feet, a power cord to the socket beside it, a slight gap to the floor with a kick plate. Seen from the side from 3 m it must be a real 62 cm deep machine.
  The mouth behind the flap is a real bin now: 0.600 wide, 0.21 high, about 0.20 deep, sloping, with a back wall and the slot the cans come out of.
- Weak points of the old one: bottles stood in perfect rows and the water was milky: turn each a little, vary fill level and caps, clear water; the grey bumper; carpet not pressed under the feet.
- Two places: HANG for all its pieces = [(0.0, 43.35, 0, 0), (-5.1, 28.05, 0, -pi/2)] (crossings (0,8) north side and (-1,5) east side; `turn(x, y, r)` is T(x, y) and a turn of -r*pi/2).
- Pieces: "vend" (cabinet with everything that never changes; the tubes' glowing faces in a material of their own, "mc_tube", because they flicker), "vend_flap" (origin at its hinge line, x along it), "vend_drinks" (state right), "vend_pills" (state wrong only: in the same windows,
  on the same shelves, medicine bottles in rows: brown and white plastic, 45-55 mm wide and 85-110 mm high, white child-proof caps, paper labels in Japanese as from a hospital pharmacy: 内用薬 / エミダ 様 / 1日3回 毎食後 / 28日分; prices and buttons below stay as they are).
  "vend_bottle_a", "vend_bottle_b", "vend_bottle_c": single bottles, origin in their middle, up to 900 triangles each, for the ones that fall: HANG them in the mouth for their light.
  The tubes' light as in `vend_lights`, at both places, into piece "maze" (the machine lights its crossing alone).
- **The fall**: 34-40 bottles come out of the slot one after another, first single ones 0.8 s apart, then faster, until the mouth is jammed to the top, the flap stands pushed open and the last six or so have tumbled over the lip onto the carpet and rolled a little.
  Compute it with Blender's rigid bodies in a script of your own (S/floor2/pieces/machine_fall.py, started with S/gd2/tools/run.sh -P script; convex or cylinder shapes, bin, slot, flap on a hinge, lip, floor, front face), choose the best of a few runs, no bottle inside
  another or the machine at the end. Write S/floor2/ref/machine/fall.json: {"fps": 60, "bottles": [{"mesh": "a|b|c", "from": frame, "track": [[x, y, z, qx, qy, qz, qw], ...until it rests (every 2nd frame is enough)]}], "flap": [angle per frame], "hits": [[time, strength 0..1,
  "bin|bottle|flap|floor"], ...]} in the machine's own frame.
- **The red water** (second meeting): piece "vend_flow" (state wrong only): a skin 1.5 mm in front of everything water runs over: out of the mouth over the lip and flap, out of the seam under the windows, down the front and kick plate; and piece "vend_pool": a flat skin 3 mm over the carpet
  in front of the machine (about 1.5 x 1.1 m, soft irregular outline). UVMap 0..1 over each, and for each a map S/floor2/tex/machine/mc_flow.png, mc_pool.png, 1024, 16 bit: R = when the water arrives there (0 first, 1 last; streams that wander, join, hang in beads at edges;
  the pool grows from the kick plate outwards along the pile), G = how thick, B = edge noise. Water is thin, dark red like old dye, not blood gore. The material names "mc_flow", "mc_pool"; I write their shader.
- Views: from the corridor 3 m away in front, from the side, from 0.8 m to the windows, into the mouth; state wrong: the pills in the windows from 0.8 m, the jammed mouth (put the end of the fall there: a third argument or state "jam" for pictures is fine).
