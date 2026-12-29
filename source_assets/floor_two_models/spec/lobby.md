# RESUMED 26 Dec 13:35 (read this first)
The work on this part was interrupted, not finished. Read ref/<part>/notes.md and look at the newest pictures in shots/<part>/ before anything else, keep what is good, finish what is open, then report. Do not start over.
Open: (1) your own list (screws in the conduit's saddles only if quick). (2) In the game, standing 0.7 m before door B and looking at it, a beige vertical strip as high as the picture shows at the far left and at the far right, just inside the lobby's side walls: something of the maze's first corridor seems to reach into the lobby (maze x 6.90 to 9.40, y 1.60 to 3.50), or a side wall is missing its last centimetres before door B. Find it (render or shoot rays from (8.55, 2.55, 1.56) towards the side walls with the surroundings of state wrong and state right on), and repair it in your part, or say exactly which part must be cut and where. (3) Keep the names and places of all pieces.

# Part "lobby": fire door, small concrete lobby, second fire door (pieces/lobby.py)

The hinge between the two halves of floor two, and the player's first strong moment: he walks 29 m along the film's dim papered corridor towards a steel fire door under a green exit light; from behind it comes the buzz of a phone on
metal. He pushes the door open, stands in a bare little room of tile and concrete lit green, the door falls shut behind him; then light comes on behind the wired glass of the second door and through it he sees the next corridor, wrung like a towel.
In a Japanese hotel this room is the 附室 (前室) of the emergency stairs. Here there are no stairs.

## Own frame
Origin on the floor in the middle of door A, on the corridor's wall face. +y the way he walks, +x to his right, z up. In the maze this frame lies at turn(6.90, 2.55, EAST) (plan.json "lobby").
- y 0 ... 0.15 wall with door A; room x -0.95 ... 0.95, y 0.15 ... 2.35, z 0 ... 2.40; y 2.35 ... 2.50 wall with door B, whose far face (y = 2.50) is the west side of the maze's first crossing.
- Both openings: clear 0.90 wide, 2.05 high, middle x = 0. Both leaves 40 mm thick, steel, open AWAY from him.
  Leaf A: hinged at (-0.45, 0.15), flush with the lobby's wall face, swings +90 degrees into the lobby. Leaf B: hinged at (+0.45, 2.50), flush with the maze's wall face, swings -90 degrees out into the maze.
- On the left wall a steel cabinet (standpipe outlet, 連結送水管 放水口): x -0.95 ... -0.70, y 1.20 ... 1.70, z 0.15 ... 0.95, red position lamp above it. The phone lies buzzing on its top at (-0.82, 1.45, 0.95). Keep x > -0.45 free for walking.

## Two states
state "lobby": a scene of its own, baked by itself, nothing of the maze in it. Build at the origin:
- piece "shade": the end of the film's long corridor: `s.corridor("shade", T((0, -10.8, 0)), 10.8, left=..., right=..., dead=(1, 2, 3, 5))` (lamps lit at y -9.72 and -2.52 as in the small hotel; doors where `SC.branch_doors(8)` has them, measured
  from the hall: subtract 29.14).
- piece "end_wall": the wall that ends that corridor: x -0.80 ... 0.80, z 0 ... 2.18, face at y = 0: the hotel's paper and skirting, the steel frame of door A with its reveal, a sill of stainless steel from carpet to concrete,
  and the hotel's hanging exit light (SIGNS.exit_sign, as in the film) under the ceiling at y about -0.55, lit.
- piece "lobby": the room, with the inner sides of both frames and reveals.
- pieces with HANG at their hinges: "lobby_a" (leaf A, both faces, hardware), "lobby_b" (leaf B: the face to the lobby and the edges, hardware of that side), "lobby_pane" (the wired glass of leaf B, in leaf B's frame; behind it a black
  plane of piece "shade", 0.3 m away, for this state).
- piece "lobby_phone" (HANG on the cabinet, slightly askew): the phone of props_signs.py (import it, `phone(s.M)`), with its screen's light as there.
state "right": in the maze: into piece "maze" the wall that closes the west side of the crossing (2,0): plane x = 9.40, y 1.75 ... 3.35, z 0 ... 2.18, seen from +x: paper, skirting, door B's frame from that side; piece "lobby_b_out" (HANG at the
hinge: (9.40, 2.10, 0, -pi/2)): leaf B's other face with its hardware and the pane's frame; piece "hall" gets the closed roller shutter that fills the hall's east mouth (opening y 1.75 ... 3.35 in the hall's wall x = 8.1, slats at about x = 8.30,
seen only from the hall across the well): use the shutter of tower.py.

## How it is
- Doors: real Japanese steel fire doors (特定防火設備, 常閉): two 1.6 mm sheets on a frame, a hair of play in the gap, folded edges, smoke seal in the frame, three chunky stainless automatic hinges (オートヒンジ) and no closer arm, stainless lever
  handle on a small rose, thumb-turn cylinder, strike plate, rubber stop; leaf A painted in the grey of the hotel's shaft doors on the corridor side and a pale institutional green-grey inside; a small sticker 「防火戸 常時閉鎖」 at eye height on
  both leaves; leaf B with one wired glass window (網入りガラス), clear opening 0.20 x 0.60, middle x = 0, z 1.20 ... 1.80, steel glazing beads and screws. The wires: a 13 mm square mesh, 0.5 mm steel, in the middle of a 6.8 mm pane, with slight waves; make them as a
  texture with alpha (material name "lb_pane").
- Room: walls tiled up to 1.20 m with the hall's tile (hall_tile and how the hall lays it, grouted corners, one cut row at the top edge with a trim), raw concrete with formwork joints and plug holes above, raw concrete ceiling with a shallow beam,
  one red-painted fire main with clamps and a grey conduit with a junction box running across; floor of grey vinyl sheet with welded seams, coved 60 mm up the walls, dull with a polished track from door to door; a stencilled "10" (0.35 m high) in worn dark grey
  paint on the concrete right of door B. Everything built with care, in good order, empty.
- Light only from: a wall-mounted exit light over door B (避難口誘導灯, green and white, 0.20 high, z about 2.13 ... 2.35), the red position lamp above the cabinet, the phone's screen. Bright green near the sign, falling off to nearly black in the
  corners by door A; the glossy tile and the vinyl floor mirror it. Developed: wall beside the sign about 130-160/255, far corners 10-25/255. The room must be readable at once, and uneasy.
- Views to make: along the corridor to the door from y = -9, -4 and -1.2; inside from (0, 0.55) to door B, from (0.3, 1.2) to the cabinet and phone, back to door A from (0, 1.9); pane from 0.6 m; and in state right the west wall of the crossing from (11.6, 2.55).
This part decides the first impression of the maze: spend your care on door, tile, concrete and light.

For state "lobby" call look.sh and check.sh with `--state lobby --near 0` (nothing of the maze is round it). For state "right" as usual.
