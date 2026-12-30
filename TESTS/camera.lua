local root="COPY/WIDGETS/GlowArc/"
local frames,peak,scale,heavy=0,0,100,""
local function paint(...)end
SMLSIZE=0
lcd={RGB=function(r,g,b)return r*65536+g*256+b end,drawFilledRectangle=paint,drawText=paint,drawFilledTriangle=paint,drawLineWithClipping=paint,drawFilledCircle=paint,drawBitmap=function(_,x,y,n)scale=n or 100 end}
Bitmap={open=function(file)return file end}
local a=dofile(root.."api.lua")(root,function()end)
a.world=dofile(root.."world.lua")(a)
local g=dofile(root.."dog.lua")(a)
a.opload=function(n)return dofile(root..string.format("ops/op%02d.lua",n))end
local function tick(s,u,dt)
 local n=0
 debug.sethook(function()n=n+100 end,"",100)
 g.step(s,u,dt or .05)
 g.draw(s)
 debug.sethook()
 frames=frames+1
 if n>peak then peak=n heavy=string.format("op %d wave %d time %.2f",s.op,s.leg,s.elapsed) end
end
local function start(n)
 local s=g.new(123,1,1,n or 1)
 tick(s,{r=0,p=0,A=true})
 assert(not s.brief)
 return s
end
local function advance(s,n,u)
 u.p,u.r=u.p or 0,u.r or 0
 for i=1,n do tick(s,u) end
end
local function centered(s)
 local e=s.target
 assert(s.focus==e and e and e.hp>0 and s.looking)
 local v=s.cam
 local x,y,z=e.x-s.x,e.y-s.y,e.z-s.z
 local dot=(x*v.fx+y*v.fy+z*v.fz)/e.d
 -- Beyond 30 degrees the lens is on the target. At close angles,
 -- the bore is steady and the contact is at most 10 degrees off centre.
 if e.aim<.866025 then assert(dot>.99995,string.format("op %d alignment %.6f",s.op,dot))
 else
  assert(dot>math.cos(math.rad(10.4)),dot)
  if e.aim>math.cos(math.rad(5.9)) and e.up>=0 then
   assert(math.abs(s.lookX)+math.abs(s.lookY)<.0001)
  end
 end
end
local s=start()
assert(s.focal==185)
advance(s,1,{fast=true})
assert(s.focal<185 and s.focal>169 and scale>91)
advance(s,25,{fast=true}) assert(s.focal==169 and scale==91)
advance(s,25,{slow=true}) assert(s.focal==198 and scale==107)
advance(s,25,{}) assert(s.focal==185 and scale==100)
print("PASS progressive field of view and sprite scale, boost 91%, brake 107%, cruise 100%")
s=start()
local old=s.target
advance(s,10,{trackCam=true,cx=1,cy=1}) centered(s)
advance(s,1,{trackCam=true,next=true})
assert(s.target~=old and s.lock<1)
local selected=s.target
local rear=0
for i=1,200 do
 tick(s,{p=0,r=0,y=i>30 and i<121 and 1 or 0,trackCam=true,cy=-1,cx=-1})
 assert(s.target==selected and selected.hp>0)
 if i>=8 and math.abs(selected.up/selected.d)<.998 then centered(s) end
 if selected.front<0 then
  assert(s.lock==0)
  rear=rear+1
 end
end
assert(rear>15)
advance(s,12,{}) assert(not s.looking and not s.focus)
advance(s,11,{cx=-1}) assert(s.lookX< -3.10)
print("PASS SB / 6, 10s pin, rear follow without weapon lock, release and free look",rear)
s=start()
advance(s,8,{trackCam=true})
local kill=s.target
kill.hp=1
-- This test varies seed for a guaranteed hit, keeping the real missile simulation.
s.rng=3
advance(s,35,{trackCam=true,b=true})
assert(kill.hp<=0 and s.target~=kill)
centered(s)
print("PASS auto retarget after kill")
s=start(6) advance(s,16,{trackCam=true,cx=.5,fast=true}) assert(not s.focus and s.looking)
local q=start(1)
local z=start(1)
for i=1,96 do
 local u={r=math.sin(.1*i),p=.31*math.cos(i*.07),y=math.sin(.5*i),fast=i<48,slow=i>=48}
 tick(q,u) u.trackCam=true tick(z,u)
 for _,k in ipairs({"x","y","z","fx","fy","fz","rx","ry","rz","ux","uy","uz","v","focal","elapsed"}) do
  assert(q[k]==z[k],"tracking changed "..k)
 end
end
print("PASS simultaneous pitch, roll, yaw, boost, braking. Camera has no flight authority.")
-- Exercise every background and enemy type under camera and target changes.
local pilot=dofile("TESTS/pilot.lua")
for op=1,15 do
 local z=g.new(123,1,1,op,1)
 local u={}
 for i=1,6500 do
  pilot(z,u,i)
  u.trackCam=(i%180<68 or i%180>120)
  u.next=false
  tick(z,u)
  if z.done or z.result then break end
 end
 assert(z.result and z.medal,"Tracking replay failed "..op)
 print(op,z.medal or z.done or "-",math.floor(z.elapsed),peak)
end
print("Peak",peak,heavy,"ticks",frames)
