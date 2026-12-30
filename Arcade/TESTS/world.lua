-- Desktop smoke and regression tests for the 320 x 240 Lua scenery.
-- From the release directory run: lua TESTS/world.lua
local root="COPY/WIDGETS/GlowArc/"
local lcdBefore=lcd
local fingerprint,calls,peak,frames=0,0,0,0
local function paint(...)
 calls=calls+1
 for i=1,select("#",...) do
  local v=select(i,...)
  assert(math.type(v)=="integer","non-integer LCD parameter")
  fingerprint=((fingerprint*31)+v)%2147483647
 end
end
local function box(x,y,w,h,c)
 assert(w>0 and h>0 and x>=0 and y>=0 and x+w<=320 and y+h<=240,"rectangle clipping")
 paint(x,y,w,h,c)
end
local function colour(r,g,b)
 assert(r>=0 and r<256 and g>=0 and g<256 and b>=0 and b<256)
 return r*65536+g*256+b
end
local sunX,sunY,sunR
local function disc(x,y,r,c)
 if not sunX then sunX,sunY,sunR=x,y,r end
 paint(x,y,r,c)
end
lcd={drawLineWithClipping=paint,drawFilledTriangle=paint,drawFilledRectangle=box,
     drawFilledCircle=disc,RGB=colour}
local api=dofile(root.."api.lua")(root,function()end)
local factory=dofile(root.."world.lua")
local render=factory(api)
local function frame(op,mode,scene,h,p,r,x,y,z,canyon,focal)
 local sin,cos=math.sin,math.cos
 local ch,sh,cp,sp,cr,sr=cos(h),sin(h),cos(p),sin(p),cos(r),sin(r)
 local s={mode=mode,op=op,scene=scene,x=x,y=y,z=z,canyon=canyon,focal=focal}
 s.fx,s.fy,s.fz=sh*cp,ch*cp,sp
 s.rx,s.ry,s.rz=ch*cr+sr*sh*sp,-sh*cr+sr*ch*sp,-cp*sr
 s.ux,s.uy,s.uz=ch*sr-cr*sh*sp,-sh*sr-cr*ch*sp,cp*cr
 calls,fingerprint=0,0
 sunX=nil
 render(s)
 assert(calls>0 and calls<230,"render call count "..calls)
 assert(s.x==x and s.y==y and s.z==z and s.op==op and s.scene==scene and s.focal==focal)
 peak=math.max(calls,peak)
 frames=frames+1
 return fingerprint
end
local seen={}
for op=1,15 do
 local canyon=op==6 or op==13
 local z=canyon and 150 or 680
 local id=frame(op,1,1,0,0,0,0,0,z,canyon)
 assert(not seen[id],"repeated campaign map")
 seen[id]=true
 assert(id==frame(op,1,1,0,0,0,0,0,z,canyon,185),"default lens changed")
 local wide=frame(op,1,1,0,0,0,0,0,z,canyon,165)
 local tight=frame(op,1,1,0,0,0,0,0,z,canyon,202)
 assert(wide~=tight and id~=wide and id~=tight,"lens ignored")
 assert(id~=frame(op,1,1,0,0,0,265,690,z,canyon),"stationary terrain")
 assert(id~=frame(op,1,1,0,0,math.pi,0,0,z,canyon),"roll ignored")
 for i=1,96 do
  local y=canyon and i*101 or i*1003
  local x=canyon and (op==6 and 1 or 1.2)*(310*(1-math.cos(y*.00123))+175*math.sin(y*.00215)) or -333*i
  local alt=canyon and 80+(i*21)%250 or 1+(i*409)%3500
  local pitch=i%12==0 and math.pi/2 or i%11==0 and -math.pi/2 or 1.55*math.sin(i*.213)
  local inside=canyon and y<=(op==6 and 8800 or 11000)
  frame(op,1,1,i*.49,pitch,i*.39,x,y,alt,inside)
  frame(op,1,1,i*.49,pitch,i*.39,x,y,alt,inside,165)
  frame(op,1,1,i*.49,pitch,i*.39,x,y,alt,inside,202)
  local nearPole=(i%2==0 and 1 or -1)*(math.pi*.5-i*.000002)
  frame(op,1,1,i*.49,nearPole,i*.39,x,y,alt,inside,165+i*37/96)
 end
 assert(id==frame(op,1,1,0,0,0,0,0,z,canyon),"changed after camera sweep")
end
-- A fixed sun must move radially from the optical centre under zoom.
for i=0,74 do
 local f=165+i*.5
 frame(1,1,1,0,0,0,0,0,780,false,f)
 assert(sunX==math.floor(160-.39*f) and sunY==math.floor(113-.23*f),"lens projection")
 assert(sunR==math.floor(21*(f/185)+.5),"sun scaling")
end
local function classic()
 local unique={}
 for scene=1,4 do
  local id=frame(1,2,scene,0,0,0,0,0,850,false)
  assert(not unique[id],"repeated free flight scene")
  assert(id==frame(1,3,scene,0,0,0,0,0,850,false),"skyway and endless disagree")
  unique[id]=true
  assert(frame(1,2,scene,0,0,0,0,0,850,false,165)~=frame(1,3,scene,0,0,0,0,0,850,false,202))
 end
end
classic()
-- Radios without a native filled circle use the polygonal fallback.
lcd.drawFilledCircle=nil
render=factory(api)
classic()
lcd=lcdBefore
print("PASS 15 missions, 4 free-flight scenes, camera sweeps, zoom and clipping,",frames,"frames, peak primitives",peak)
