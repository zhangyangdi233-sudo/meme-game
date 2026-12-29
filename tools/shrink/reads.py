"""reads.py ROOT SHADER...   which vertex data a shader really reads: includes put in, conditions resolved by the C preprocessor, only functions reached from vertex(), fragment(), light()"""
import re,subprocess,sys,os,json,glob
W=sys.argv[1]
def inline(t,here):
    def put(m):
        p=m.group(1); q=os.path.join(W,p[6:]) if p.startswith("res://") else os.path.join(here,p); return inline(open(q,encoding="utf-8").read(),os.path.dirname(q))
    t=re.sub(r"(?<!:)//[^\n]*","",t); t=re.sub(r"/\*.*?\*/","",t,flags=re.S)
    return re.sub(r'(?m)^\s*#include\s+"([^"]+)"',put,t)
WORDS=("UV","UV2","TANGENT","BINORMAL","NORMAL_MAP","COLOR","CUSTOM0","CUSTOM1","CUSTOM2","CUSTOM3")
def reads(path):
    t=inline(open(path,encoding="utf-8").read(),os.path.dirname(path))
    r=subprocess.run(["clang","-E","-P","-w","-undef","-x","c","-"],input=t,capture_output=True,text=True)
    c=r.stdout
    if r.returncode: return {"error":r.stderr[:300]}
    fs={}
    for m in re.finditer(r"\b(?:void|float|int|bool|uint|[iub]?vec[234]|mat[234]|[A-Z]\w*)\s+(\w+)\s*\(([^)]*)\)\s*\{",c):
        i=m.end(); d=1
        while d and i<len(c): d+=(c[i]=="{")-(c[i]=="}"); i+=1
        fs.setdefault(m.group(1),"") ; fs[m.group(1)]+=c[m.start():i]
    todo=[f for f in ("vertex","fragment","light") if f in fs]; got=set(todo)
    while todo:
        b=fs[todo.pop()]
        for w in set(re.findall(r"\b(\w+)\s*\(",b)):
            if w in fs and w not in got: got.add(w); todo.append(w)
    body="\n".join(fs[f] for f in got); return {w:len(re.findall(r"\b%s\b"%w,body)) for w in WORDS if re.search(r"\b%s\b"%w,body)}
if __name__=="__main__":
    for p in sys.argv[2:]: print(os.path.basename(p),reads(p))
