"""reads_all.py ROOT OUT.json   for every shader of the project: which vertex data it reads (None = could not be told)"""
import sys,os,json; sys.path.insert(0,"/tmp/aphasia_work/shrink/tools"); W,OUT=sys.argv[1:3]; sys.argv=["reads.py",W]
import reads; from concurrent.futures import ThreadPoolExecutor
fs=[os.path.join(d,f) for d,_,n in os.walk(os.path.join(W,"shaders")) for f in n if f.endswith(".gdshader")]
def one(p):
    try: r=reads.reads(p); return None if "error" in r else sorted(r)
    except Exception as e: return None
with ThreadPoolExecutor(8) as x: got=dict(zip(["res://"+os.path.relpath(p,W) for p in fs],x.map(one,fs)))
json.dump(got,open(sys.argv[2] if len(sys.argv)>2 else OUT,"w"))
