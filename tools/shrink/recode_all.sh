#!/bin/bash
# recode_all.sh   every BC7 picture of the copy through the recoder, then packed; the results lie in recoded/, nothing in w is touched
cd /tmp/aphasia_work/shrink; G=/path/to/Godot_4.6.3/Godot.app/Contents/MacOS/Godot; mkdir -p rec recoded
python3 - <<'PY'
import re,os
R="/tmp/aphasia_work/shrink/"; W=R+"w/"; L=[]; B=[]
for l in open(R+"out/bc7_rows.tsv"):
    s,r,q,w,h,m,raw,p=l.rstrip("\n").split("\t"); n=os.path.basename(p); out=R+"rec/"+raw.split("/")[-2]+"_"+os.path.basename(raw)
    lam,cap=5,2.2
    if re.search(r"height|direction_\d",n): lam,cap=2,1.0
    if re.search(r"direction_\d",n): lam,cap=3,1.5
    if re.search(r"normal|_n\.res|slope|fine",n): lam,cap=4,1.8
    if float(q)<.3: lam,cap=1,.6
    L.append((int(r),"%s %s %s %s %d %s %s"%(raw,out,w,h,int(m)+1,lam,cap)))
    B.append((int(r),"\t".join((W+p[6:],raw,out,w,h,m,"22",R+"recoded/"+p[6:].replace(".ctex",".res")))))
L.sort(reverse=True); open(R+"out/rdo_list.txt","w").write("\n".join(x[1] for x in L)+"\n")
parts=[[] for _ in range(5)]; load=[0]*5
for r,x in sorted(B,reverse=True): i=load.index(min(load)); parts[i].append(x); load[i]+=r
for i in range(5): open(R+"out/put_%d.txt"%i,"w").write("\n".join(parts[i])+"\n")
PY
nice -n 8 rdo/rdo out/rdo_list.txt 7 10 > out/rdo_all.log 2>&1; echo "RECODED $(date) $(wc -l < out/rdo_all.log)"
for i in 0 1 2 3 4; do mkdir -p homes/rz$i; HOME=$PWD/homes/rz$i nice -n 8 "$G" --headless --path $PWD/tool_project --script res://put_back.gd -- $PWD/out/put_$i.txt > out/put_$i.log 2>&1 & done; wait
grep -hv "^OK" out/put_?.log | grep -v "Godot Engine\|^$"
awk -F'\t' '$1=="OK"{r+=$2; a+=$3; b+=($5=="recoded"?$4:$3); n++; if($5=="recoded") k++} END {printf "PACKED %d files: raw %.1f MB, lossless %.1f MB, with %d recoded %.1f MB\n", n, r/1e6, a/1e6, k, b/1e6}' out/put_?.log; date
