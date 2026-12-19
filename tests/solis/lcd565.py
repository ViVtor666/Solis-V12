"""Desktop Lua widget and EdgeTX-compatible 320×240 RGB565 display fixture."""
import struct,functools
import numpy as np
from PIL import Image
assets={}
W,H=320,240
screen=np.zeros((H,W,3),np.int32)
shifts=np.array([3,2,3])
maximum=np.array([31,63,31])
@functools.lru_cache(None)
def color(c): return np.array([(c>>19)&31,(c>>10)&63,(c>>3)&31],np.int32)
def rect(x,y,w,h,c):
    x,y,w,h=map(int,(x,y,w,h))
    screen[max(0,y):max(0,y+h),max(0,x):max(0,x+w)]=color(c)
def disc(x,y,r,c):
    yy,xx=np.ogrid[:240,:320]
    screen[(xx-x)**2+(yy-y)**2<=r*r]=color(c)
def tri(x0,y0,x1,y1,x2,y2,c):
    (y0,x0),(y1,x1),(y2,x2)=sorted([(int(y0),int(x0)),(int(y1),int(x1)),(int(y2),int(x2))])
    if y0==y2:rect(x0,y0,x2-x0+1,1,c);return
    for y in range(max(y0,0),min(y2+1,H)):
        if y<y1 or y1==y2: x=x0+int((x1-x0)*(y-y0)/(y1-y0))
        else: x=x1+int((x2-x1)*(y-y1)/(y2-y1))
        z=x0+int((x2-x0)*(y-y0)/(y2-y0))
        if z<x:x,z=z,x
        screen[y,max(0,x):max(0,z+1)]=color(c)
def line(x,y,u,v,p,c):
    clip(x,y,u,v,0,W,0,H,p,c)
def clip(x,y,u,v,l,r,t,b,p,c):
    x,y,u,v=map(int,(x,y,u,v))
    dx,dy=u-x,v-y
    a,z=0,1
    for start,d,lo,hi in [(x,dx,l,r),(y,dy,t,b)]:
        if d==0:
            if start<lo or start>hi:return
        else:
            aa=(lo-start)/d;bb=(hi-start)/d
            a=max(a,min(aa,bb));z=min(z,max(aa,bb))
    if a>z:return
    x,y,u,v=int(x+dx*a),int(y+dy*a),int(x+dx*z),int(y+dy*z)
    m,n=abs(u-x),abs(v-y)
    k=max(1,m,n)
    sx=1 if x<u else -1
    sy=1 if y<v else -1
    for i in range(max(m,n)+1):
        a=x+sx*((i*m+k//2)//k)
        h=y+sy*((i*n+k//2)//k)
        if l<=a<r and t<=h<b and 0<=a<W and 0<=h<H:screen[h,a]=color(c)
@functools.lru_cache(None)
def maskdata(s):
    w,h=struct.unpack('<HH',s[:4])
    return np.frombuffer(s,np.uint8,offset=4).reshape(h,w,1).astype(np.int32)
def mask(s,x,y,c):
    a=maskdata(s);x,y=int(x),int(y)
    ax,ay,bx,by=max(0,x),max(0,y),min(W,x+a.shape[1]),min(H,y+a.shape[0])
    if ax>=bx or ay>=by:return
    bg=screen[ay:by,ax:bx]
    alpha=a[ay-y:by-y,ax-x:bx-x]>>4
    bg[:]=(color(c)*alpha+bg*(15-alpha))//15
def getimg(name):
    return assets.get(name)
def bitmapSize(name):
    a=getimg(name)
    if a is not None:return a.shape[1],a.shape[0]
    return None,None
def bitmap(obj,x,y,scale=None):
    if scale is not None:
        assert scale==178 and x==0 and y==0
        a=getimg(obj[b"path"])
        assert a.shape==(136,180,3)
        screen[:]=a[(np.arange(H)*100//scale)[:,None],(np.arange(W)*100//scale)[None,:]]
        return
    a=getimg(obj[b'path'])
    x,y=int(x),int(y)
    ax,ay,bx,by=max(0,x),max(0,y),min(W,x+a.shape[1]),min(H,y+a.shape[0])
    if ax>=bx or ay>=by:return
    screen[ay:by,ax:bx]=a[ay-y:by-y,ax-x:bx-x]
