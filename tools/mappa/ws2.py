import numpy as np, cv2, json
from PIL import Image, ImageDraw
from skimage.segmentation import watershed, find_boundaries
from scipy import ndimage as ndi
exec(open('seeds.py').read())
m=np.array(Image.open('/home/claude/inner-sea/assets/boards/mappa.webp').convert('RGB')).astype(np.float32)
H,W,_=m.shape
R,G,B=m[...,0],m[...,1],m[...,2]
luma=0.3*R+0.59*G+0.11*B
blur=cv2.GaussianBlur(luma,(0,0),9)
sea=(B>R+10)
sea=ndi.binary_opening(sea,iterations=2); sea=ndi.binary_closing(sea,iterations=2)
gold=((R>150)&(G>115)&(B<150)&(R-B>45))
frame=np.ones((H,W),bool); frame[:24,:]=0; frame[-26:,:]=0; frame[:,:24]=0; frame[:,-26:]=0
frame[1390:1700,990:1610]=0; frame[1430:1700,2985:3700]=0; frame[1490:1700,3700:4060]=0
elev=np.clip((120-luma)/40,0,1)*3 + np.clip((luma-blur-6)/10,0,1)*sea*2 + np.clip((blur-luma-8)/10,0,1)*sea*2
elev=cv2.GaussianBlur(elev.astype(np.float32),(0,0),1.2)
names=list(A.keys()); idx={n:i+1 for i,n in enumerate(names)}
DT=None
def run(kinds,mask):
    global DT
    DT=ndi.distance_transform_edt(mask&(elev<0.4))
    mk=np.zeros((H,W),np.int32)
    for n in names:
        if A[n][0] in kinds:
            for x,y in A[n][1]:
                y0,y1,x0,x1=max(0,y-70),y+71,max(0,x-70),x+71
                dt=DT[y0:y1,x0:x1]*mask[y0:y1,x0:x1]
                j=np.unravel_index(np.argmax(dt),dt.shape); best=(int(j[1]+x0),int(j[0]+y0))
                cv2.circle(mk,best,2,idx[n],-1)
    mk[~mask]=0
    return watershed(elev,mk,mask=mask)
labL=run(("land",),(~sea)&frame)
labS=run(('sea','deep'),sea&frame)
lab=np.where(labL>0,labL,labS)
np.save('lab.npy',lab); json.dump(names,open('names.json','w'))
# controlli
for n in names:
    k=idx[n]; ys,xs=np.nonzero(lab==k)
    sx,sy=A[n][1][0]
    if len(xs)==0: print('VUOTO',n); continue
    cx,cy=xs.mean(),ys.mean()
    if abs(cx-sx)>160 or abs(cy-sy)>160: print('CENTRO LONTANO',n,int(cx),int(cy),'seme',sx,sy,len(xs))
rng=np.random.default_rng(5)
cols=rng.integers(40,230,(len(names)+1,3)).astype(np.uint8); cols[0]=0
vis=(0.5*cols[lab]+0.5*m).astype(np.uint8)
bd=find_boundaries(lab); vis[bd]=(255,255,255)
im=Image.fromarray(vis); d=ImageDraw.Draw(im)
for n in names:
    x,y=A[n][1][0]; d.text((x-20,y),n[:14],fill=(255,255,0))
for k,(x0,x1) in enumerate(((0,1500),(1450,2950),(2900,4400))):
    im.crop((x0,0,x1,1700)).resize((1100,int(1700*1100/(x1-x0)))).save(f'/home/claude/prev/ws{k}.png')
