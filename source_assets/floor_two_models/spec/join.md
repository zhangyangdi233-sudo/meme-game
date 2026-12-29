# Joining the two maps (decided 26 Dec, 10:50). Code goes to S/final/scripts/world/floor_two/

User: 「一个大的迷宫两个口 进来的时候没有电梯 但是走到的时候是有电梯的」. Way: ride -> HotelVisit (small hotel, no lift in the well) -> its long corridor -> fire door A -> lobby -> fire door B -> maze (crossing (2,0), wrung corridor) ... -> the hall with the lift = the end.

ONE WORLD, NO JUMP: hotel shaders and maze shaders reckon in the mesh's own space, so the maze node is simply put down turned:
  lobby frame L = T(0, 0, -39.34) in the small hotel (own +y = walking direction = -z). In the maze L = turn(6.90, 2.55, EAST).
  maze node transform M = L_hotel * L_maze^-1  -> maze (x, y) lies at hotel plan (2.55 - y, x + 32.44); yaw of the maze node +90 degrees. FloorTwoVisit already works at any transform (place(), look() take global_rotation off).
  Only the maze's own HALL overlaps the small hotel's long corridor; it stays hidden until the end (HALL_SEEN / sight table / Plan.ground: east mouth is wall now). Everything else is free, so both may be visible at once; the small hotel is freed after door A has shut.

floor_two_way.gd (ElevatorRideLevel): build() = hotel + lobby pack; is_built() = both; receive() -> hotel.receive, then the maze is read (never two big reads at once); when read, it is put into the tree hidden, piece by piece over frames; stages HOTEL -> LOBBY -> MAZE.
  handover in the lobby (physics body -> rules): rules.x/y from the feet, velocity, yaw/pitch; camera changes from the player's (HotelVisit.filming) to floor_two.camera: copy the BodyCamera state (shake, _yaw, _pitch, _until_hold), rest of the difference fades in 0.4 s.
  leads() true from then on. left -> from the maze. No title anywhere.
floor_two_lobby.gd: leaves A (+90 deg) and B (-90 deg), pushed open by walking at them (<0.9 m, facing), A falls shut by itself behind the player with a slam; B stays locked (handle rattles) until the maze is ready; when A is shut light flickers on behind B's wired glass (= maze chunks n2_0, st1 level 0 -> 1). Leaf B afterwards follows rules.lobby_door.
  Phone: piece lobby_phone lies on the cabinet at once; the maze's own "phone" piece is not shown while call_place == 0. Buzz heard from outside through door A (low-pass), from the end of the ride on? no: from 14 m before the door.
End wall of the small hotel: faces of branch_far_* and of collision.res with y > 39.30 are cut by a tool (tools/cut_hotel_end.gd -> assets/floor_two_way/), run again whenever the hotel is baked anew; test compares triangle counts.
floor_two_well.gd: the show in the small hotel's hall, asked for by the user (v2 film + structure animation): when the player comes near the parapet (or looks up > 20 deg, or 12 s after coming in; never within 2 s of the ride's end) storeys from the top down turn about the well's axis (0, -6.05) and go dark,
  each 0.30 s after the last (getting faster), each turn 1.7 s ease in-out cubic, 15 deg more per storey; heavy relay clack + concrete grinding, nearer and louder; the storeys below all at once; ours flickers, goes dark 0.6 s (exit light and hydrant lamp stay), comes back lamp by lamp. They stay twisted.
  Uses HotelFloor.set_storey(k, turn, light) and storeys() (asked of session local_37987cdf). At the end of the maze the reverse: rules.rise -> storeys turn straight, lamps on as each arrives (floor_two_side._show_hall).
Asked of others at 10:40: maze session (local_56b6e806): Plan.LOBBY, begin() in the lobby, rules.lobby_door, CALLS[0], empty room, landmarks, _blocks depth, put_right_by_words. hotel session (local_37987cdf): set_storey, slab undersides, room without belongings. ride session (local_b05fbca3): camera flight back into her eyes, no titles.
Baking: level.sh gets a fifth state "lobby" (parts lobby, own small pack) and ALL gets lobby,machine,trolley,odd,empty; only() for "wrong" adds the names on the "WRONG " line of assemble.py; mirrors: one more cube for the lobby and one for the empty room.

# Tangut writing (user, 26 Dec 10:51): 「在整张地图里面零零散散的放一些西夏字 写的是醒过来 我是谁 这两段话 有一两个西夏字是不用x-ray就可以看到的在墙上稍微小一点 有些是要用x-ray在一些地方才能有的」
Who am I = U+179D3 U+1758B U+187C2 U+179D3 (I who be 1sg; L2098 L0432 L0508 L2098). Awake = U+17AE8 U+185B3 (L3613 "awaken, feel", L5000 "realize, come to, awaken").
Sources: STEDT LFW1997 glosses (stedtdb.johnblowe.com), Unicode TangutSources.txt (L2008 numbers -> code points), Nie Hongyin 2020 (Xixiaxue 21) pp.109-110 for word order: subject - predicate - ŋwu2, ŋa2 repeated after the verb as 1sg. Composed, not an attested sentence.
Font asked for: Noto Serif Tangut (OFL), 5687188 bytes, raw.githubusercontent.com/google/fonts/main/ofl/notoseriftangut/NotoSerifTangut-Regular.ttf. NOT downloaded before the user says yes.
Making: quads 0.5 mm before the wall, blend_mul (ink darkens the lit wall, needs no light of its own), atlas from the font's outlines made uneven like brush and pencil. Two plain ones, small (5 cm): small hotel's long corridor right wall near the lamp at y 26.0; pillar of the empty room. The others only in the X-ray's inside world (Side with inside = true).
