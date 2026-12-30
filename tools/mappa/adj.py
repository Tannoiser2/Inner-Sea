import numpy as np, json, cv2
from scipy import ndimage as ndi
exec(open('seeds.py').read())
lab=np.load('lab.npy'); names=json.load(open('names.json'))
H,W=lab.shape
N=len(names)
area=np.bincount(lab.ravel(),minlength=N+1)
for i,n in enumerate(names):
    print(f"{n}:{area[i+1]}",end="; ") if area[i+1]<15000 else None
print()
# adiacenze: coppie di etichette diverse entro 7 px
cnt={}
r=7
for dy in range(-r,r+1,2):
  for dx in range(-r,r+1,2):
    if dx*dx+dy*dy>r*r or (dx==0 and dy==0): continue
    a=lab[max(0,dy):H+min(0,dy),max(0,dx):W+min(0,dx)]
    b=lab[max(0,-dy):H+min(0,-dy),max(0,-dx):W+min(0,-dx)]
    msk=(a>0)&(b>0)&(a!=b)
    pairs=a[msk].astype(np.int64)*1000+b[msk]
    u,c=np.unique(pairs,return_counts=True)
    for p,k in zip(u,c):
        x,y=int(p//1000),int(p%1000)
        key=(min(x,y),max(x,y)); cnt[key]=cnt.get(key,0)+k
adj={n:{} for n in names}
for (a,b),c in cnt.items():
    adj[names[a-1]][names[b-1]]=int(c); adj[names[b-1]][names[a-1]]=int(c)
# bordi della mappa
edge={}
fr=lab.copy()
for side,sl in (('N',(slice(24,40),slice(None))),('S',(slice(-42,-26),slice(None))),('W',(slice(None),slice(24,40))),('E',(slice(None),slice(-42,-26)))):
    for k in np.unique(fr[sl]):
        if k>0: edge.setdefault(names[k-1],set()).add(side)
# contatto con i riquadri (record e tracciato PV) = bordo sud
box=np.zeros((H,W),bool); box[1390:1700,990:1610]=1; box[1430:1700,2985:3700]=1; box[1490:1700,3700:4060]=1
bd=ndi.binary_dilation(box,iterations=8)&~box
for k in np.unique(lab[bd]):
    if k>0: edge.setdefault(names[k-1],set()).add('S*')
json.dump({'adj':adj,'edge':{k:sorted(v) for k,v in edge.items()}},open('adj.json','w'))
for n in names:
    items=sorted(adj[n].items(),key=lambda t:-t[1])
    print(n, A[n][0][0], sorted(edge.get(n,[])), ', '.join(f'{k}({v})' for k,v in items))
