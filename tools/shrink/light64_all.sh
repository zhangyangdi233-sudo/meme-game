#!/bin/bash
cd /tmp/aphasia_work/shrink; G=/path/to/Godot_4.6.3/Godot.app/Contents/MacOS/Godot; L=$PWD/light64
one() { mkdir -p homes/l6_$2; [ -s $L/$2.res ] && [ -s $L/raw/$2.now ] || HOME=$PWD/homes/l6_$2 nice -n 9 "$G" --headless --path $PWD/el --script $PWD/tools/pack_light64.gd -- $1 $L/$2.res $L/raw/$2 2>&1 | grep -E "PACKED|FAILED|TOO|rror"; }
export -f one; export G L
{ for i in 10 12 11 6 3 9 7 5 4 2 8 1 0; do echo "res://assets/floor_two_hotel/light/light_$i.res light_$i"; done; for f in ds wes ret sub pt; do for i in 0 1; do echo "res://assets/film_floors/$f/real/light_$i.res ${f}_light_$i"; done; done; } | xargs -P 3 -L 1 bash -c 'one "$@"' _
echo LIGHT64 DONE $(date)
