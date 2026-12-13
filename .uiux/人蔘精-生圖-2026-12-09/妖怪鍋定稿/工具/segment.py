import sys, numpy as np
from PIL import Image
def segs(path, mingap=30, minw=250):
    im=np.array(Image.open(path).convert('RGB')).astype(int)
    bg=np.median(im[:40,:40].reshape(-1,3),0)
    d=np.abs(im-bg).sum(2)
    m=d>int(sys.argv[0] and 110)
    col=m.sum(0)>3
    out=[];inside=False
    for x,v in enumerate(col):
        if v and not inside: s=x;inside=True
        if not v and inside: out.append([s,x]);inside=False
    if inside: out.append([s,len(col)])
    merged=[]
    for a in out:
        if merged and a[0]-merged[-1][1]<mingap: merged[-1][1]=a[1]
        else: merged.append(a)
    merged=[a for a in merged if a[1]-a[0]>=minw or True]
    res=[]
    for a,b in merged:
        rows=np.nonzero(m[:,a:b].sum(1)>2)[0]
        res.append((a,rows.min(),b,rows.max(),b-a))
    return res
if __name__=='__main__':
    for p in sys.argv[1:]:
        print(p, segs(p))
