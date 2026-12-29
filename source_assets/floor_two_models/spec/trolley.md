# RESUMED 26 Dec 13:35 (read this first)
The work on this part was interrupted, not finished. Read ref/<part>/notes.md and look at the newest pictures in shots/<part>/ before anything else, keep what is good, finish what is open, then report. Do not start over.
CHANGED PLACE: the cart does not stand at (-10.2, 38.25) any more but at crossing (-4,7), north side: HANG (-20.4, 38.25, 0, 0) for cart_linen and cart_medical. Check that nothing else hangs or stands on that side of (-4,7).
Open: final pictures, then report.

# Part "trolley": the linen cart that is a hospital trolley for a moment (pieces/trolley.py)

The user's words: "when the player sees the hotel's cleaning cart for the first time it changes a little: it becomes a hospital hand cart, and what is on it becomes infusion bottles, syringes and the like."
Place: crossing (-2,7), against its south wall: turn(-10.2, 38.25, SOUTH), i.e. HANG = [(-10.2, 38.25, 0, -pi)]; own frame as `linen_cart(M)` in S/floor2/before_1226/pieces/props_hotel.py (x right, y to the wall at 0.80, foot on z = 0). The player comes from the north and sees it straight ahead from 5 m, then passes at 0.8 m.
It may stick out of the wall 0.50 m at most and be 0.95 m wide.
- "cart_linen" (state right): copy the existing cart and make it better: weak points were equal white towels (vary the folds, one stack a little askew), a stiff corner of the sheet, wheels that did not press the carpet, the grey bumper. Hotel things only: sheets, towels, toilet rolls, bin bag, spray bottle
  without brand. No belongings of guests.
- "cart_medical" (state wrong only, WRONG = ("cart_medical",)): the same footprint and height of the push handle, so that in the blink of a flickering lamp the one becomes the other: a Japanese hospital dressing cart (処置カート) of stainless steel and white enamel: two or three shelves with raised rims, push handle, 100 mm castors
  with brakes, a waste hopper with a pedal; on it: a drip stand rising to 1.85 m with a clear infusion bag (label 生理食塩液 500 mL, half full, drip chamber, thin tube with roller clamp that hangs in a loop and lies on the top shelf), a stainless kidney dish with two disposable syringes and
  capped needles, a rack of small vials with rubber stoppers, a steel tray with gauze, a roll of tape, a box of gloves, a sharps box, a folded white sheet where the towels lay, a metal chart holder with a blank form. Everything clean, in order, unused, cold: no blood, no drama.
  Bag, tube, syringes and vials are what one recognises first: they must be excellent. Clear plastic: a material that looks right with check.py's nodes, or give it a name of its own ("tr_clear", "tr_fluid") and tell me how it should look.
- Views: from (-10.2, 42.8) and (-10.0, 40.2) southwards; from 0.9 m; both states from the same eyes, so that they can be laid over each other.
