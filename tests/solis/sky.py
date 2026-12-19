"""Render one full bird cycle and a meteor cycle on the RGB565 display."""
from pathlib import Path
from collections import Counter
import argparse
import numpy as np
from PIL import Image
import run
import lcd565 as lcd

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('release',type=Path)
parser.add_argument('--frames',type=Path)
args=parser.parse_args()
if args.frames: args.frames.mkdir(parents=True,exist_ok=True)
_,modules=run.load_release(args.release)
session=run.Session(modules)
vm=session.setup()
counts=Counter()
wing=set()
heads=[]
for name in [b'c1',b'c3']:
    bmp=lcd.assets[run.PREFIX+name+b'.png']
    if name==b'c1':
        y=[16,16,15,15,14,14,13,13,13,12,12,11,11,11,10,10,9]
        assert bmp[y,range(98,115),1].max()<15,'baked meteor'
    else:
        for x0,y0 in [(99,10),(114,6),(128,12)]:
            assert bmp[y0:y0+5,x0:x0+8,0].max()<=1,'baked bird'
def capture(theme,t,still,dx):
    src=lcd.assets[run.PREFIX+{2:b'c1.png',3:b'c2.png',4:b'c3.png'}[theme]]
    assert (lcd.screen>=0).all()
    visible=lcd.screen[24:68]
    shift=36-dx
    change=np.any(visible!=src[:44,shift:shift+320],axis=2)
    if still or theme==3:
        assert not change.any(),('unexpected overlay',theme,t)
        counts['clean']+=1
    elif theme==4:
        lead=t%2200//5-80+dx
        allowed=np.zeros_like(change)
        for k in range(3):
            x=lead+15*k
            if 3<=x<317:
                shape=change[:22,x-3:x+4]
                assert shape.sum()>=6,('missing bird',t,x)
                wing.add(shape.tobytes())
            if -3<=x<323:
                allowed[:21,max(x-3,0):x+4]=True
        assert not (change&~allowed).any(),('residual bird trace',t)
        counts['flock']+=1
    else:
        f=(t+90)%477
        band=change[:,145:264]
        if f<106:
            x=273-f+dx
            y=6+f//4
            assert change[y,x:x+2].any() and change[y-3,x+12]
            heads.append(x)
        else:
            assert not band.any()
        counts['sky']+=1
    if args.frames and not still and theme in (2,4) and 375<=t<875 and t%5==0 and dx==0:
        Image.fromarray((lcd.screen*255//lcd.maximum).astype(np.uint8)).save(args.frames/f'{theme}-{(t-375)//5:03d}.png')
vm.globals()[b'capture']=capture
vm.globals()[b'clearScreen']=lambda:lcd.screen.fill(-1)
vm.execute(session.driver+b"""
modelName='SIM'
rssi=0
samples={TxBt=7.6,thr=-512,ail=0,rud=0,ele=0}
for _,theme in ipairs({2,3,4}) do
  now=10
  local app=dofile('/WIDGETS/Solis3/main.lua')
  local opt={Theme=theme,NoKeys=1}
  local w=app.create({x=0,y=0,w=320,h=240},opt,'/WIDGETS/Solis3/')
  local function shot(t,still,dir)
    now=t
    samples.ail,samples.rud=-1024*dir,-1024*dir
    clearScreen() drawing=true app.refresh(w,nil,nil) drawing=false
    assert(w.sim and w.d.motion~=still)
    capture(theme,t,still,still and 0 or 34*dir)
  end
  for t=375,(theme==4 and 2574 or 851) do shot(t,false,0) end
  if theme==4 then
    for _,dir in ipairs({-1,1}) do
      for _,t in ipairs({2610,2731,3170,3900,4160}) do shot(t,false,dir) end
    end
  end
  opt.Still=1 app.update(w,opt)
  for j=1,15 do shot(5010+7*j,true,j%3-1) end
end
""",name='@sim-sky')
assert len(wing)>=12 and len(heads)==106 and all(a-b==1 for a,b in zip(heads,heads[1:]))
assert counts=={'clean':522,'sky':477,'flock':2210}
print('PASS Daybreak scroll + wing animation, Aurora 106 moving ticks and 371 gaps, Eclipse and Still',dict(counts))
