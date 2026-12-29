"""check_sheets.py   rebuilds the pages from the sheets, block by block (squares and their rims), and reads a million places the way the shader does"""
import numpy as np, sys
S="/tmp/aphasia_work/shrink/out/"
def pages(p,w,h,unit,dt,k): return np.fromfile(S+p+".raw",dt).reshape((-1,h//unit,w//unit)+((k,) if k>1 else ()))
def check(what,old,new,where,w,h,sw,sh,unit,dt,k,nothing):
    a=pages(old,w,h,unit,dt,k); b=pages(new,sw,sh,unit,dt,k); m=np.fromfile(S+where+".raw",np.uint8).reshape(len(a),h//128,w//128,3); u=128//unit; r=132//unit; bad=rims=empty=0
    for p in range(len(a)):
        for y in range(h//128):
            for x in range(w//128):
                c,l,s=(int(v) for v in m[p,y,x]); got=b[s,l*r:l*r+r,c*r:c*r+r]; want=np.empty_like(got); want[...]=nothing; part=a[p,y*u:y*u+r,x*u:x*u+r]; want[:part.shape[0],:part.shape[1]]=part
                empty+=(c,l,s)==(0,0,0); bad+=int((got[:u,:u]!=want[:u,:u]).sum()); rims+=int((got!=want).sum())
    print(f"{what}: {m[...,0].size} squares, {empty} of them empty, wrong in the squares {bad}, with their rims {rims}")
E=np.frombuffer(bytes.fromhex("03000000000000000000000000000000"),np.uint64); N=np.frombuffer(bytes.fromhex("010f0f0f0f0f0f0f0f4f7d7bdbb66ddb"),np.uint64)
check("maze light","occ/light","sheets_raw/maze_light_sheet","sheets_raw/maze_light_where",4096,2048,1716,4620,4,np.uint64,2,E)
check("maze direction","occ/direction","sheets_raw/maze_direction_sheet","sheets_raw/maze_light_where",4096,2048,1716,4620,4,np.uint64,2,N)
check("maze looks","occ/looks","sheets_raw/maze_looks_sheet","sheets_raw/maze_looks_where",2048,1024,1188,6732,4,np.uint64,2,E)
check("lobby light","occ2/light","sheets_raw/lobby_light_sheet","sheets_raw/lobby_light_where",2048,1024,1716,660,1,np.uint32,1,0)
check("lobby direction","occ2/direction","sheets_raw/lobby_direction_sheet","sheets_raw/lobby_light_where",2048,1024,1716,660,4,np.uint64,2,N)
# the arithmetic of on_sheet() with the numbers of a graphics card (float32): do the same four texels come out, with the same shares?
rng=np.random.default_rng(1); f=np.float32
for what,where,W,H,sw,sh,P in (("light","maze_light_where",4096,2048,1716,4620,27),("looks","maze_looks_where",2048,1024,1188,6732,115)):
    m=np.fromfile(S+f"sheets_raw/{where}.raw",np.uint8).reshape(P*H//128,W//128,3); n=4_000_000; kind=np.arange(n)%4
    t=np.where(kind[:,None]==0, rng.integers(0,[W,H],(n,2))+0.5, np.where(kind[:,None]==1, rng.integers(0,[W//128,H//128],(n,2))*128.0+rng.choice([-0.5,0.5,0.0,127.5],(n,2)), rng.uniform(0.5,[W-0.5,H-0.5],(n,2))))
    t=np.clip(t,0.5,[W-0.5,H-0.5]); uv=(t/np.array([W,H])).astype(f); page=rng.integers(0,P,n); size=np.array([W,H],f)
    at=uv*size-f(0.5); low=np.floor(at+f(1/2048)); sq=np.floor(low/f(128)); pl=m[(sq[:,1]+page*(H//128)).astype(int),sq[:,0].astype(int)].astype(f)
    out=(pl[:,:2]*f(132)+low-sq*f(128)+f(0.5)+np.maximum(at-low,f(1/2048)))/np.array([sw,sh],f)
    a=uv.astype(np.float64)*size-0.5; b=out.astype(np.float64)*np.array([sw,sh])-0.5; al=np.floor(a+1/512); bl=np.floor(b+1/512)     # a share of less than 1/256 counts as none
    same=(bl-pl[:,:2]*132==al-np.floor(al/128)*128)&(np.floor(al/128)==sq); inside=(bl-pl[:,:2]*132>=0)&(bl-pl[:,:2]*132<=128)
    print(f"{what}: {n} places, other texels {int((~same).any(1).sum())}, outside of their square {int((~inside).any(1).sum())}, shares differ by at most {np.abs((a-al)-(b-bl))[same].max():.5f} (a card counts in steps of {1/256:.5f})")
