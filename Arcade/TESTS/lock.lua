-- Independent 2.3 effective cosine limits after target-class modifiers.
-- Test both sides of each expanded half-angle through live acquisition.
local old={F={.931,.931,.84},E={.954,.983,.854},G={.918,.918,.84}}
local root="COPY/WIDGETS/GlowArc/"
lcd={RGB=function()return 0 end}
local a=dofile(root.."api.lua")(root,function()end)
a.bitmap=function()end
a.opload=function(n)return dofile(root..string.format("ops/op%02d.lua",n))end
local game=dofile(root.."dog.lua")(a)
local dt,n=.05,0
local function start(kit)
 local s=game.new(123,1,1,1,kit)
 game.step(s,{r=0,p=0,A=true},dt)
 s.top=(s.v-85)/.47 -- Keep aircraft speed fixed during the test.
 s.count=1
 return s
end
local function step(s,k,theta,d,view)
 local e=s.foes[1]
 e.k,e.ground,e.ace,e.ordinary=k,k=="G" or k=="V",k=="E",k=="F"
 e.phase,e.speed,e.h,e.vx,e.vy,e.vz=-dt,0,0,0,0,0
 local lateral=d*math.sin(theta)
 -- Place air contacts either side of the nose and ground contacts below.
 e.x=s.x+(e.ground and 0 or lateral)
 e.y=s.y+s.v*dt+d*math.cos(theta)
 e.z=s.z-(e.ground and math.abs(lateral) or 0)
 game.step(s,{r=0,p=0,cx=view==1 and 1 or 0,trackCam=view==2},dt)
 assert(s.target==e and math.abs(e.aim-math.cos(theta))<1e-7)
 if view>0 then assert(s.looking) end
 n=n+1
 return s.lock
end
for _,k in ipairs({"F","E","G"}) do
 for kit=1,3 do
  local edge=1.18*math.acos(old[k][kit])
  for view=0,2 do
   for sign=-1,1,2 do
    local s=start(kit)
    local a0=step(s,k,sign*(edge-.0001),600,view)
    assert(math.abs(a0-dt/s.lockSec)<1e-7,"could not acquire "..k.." / "..s.weapon)
    assert(step(s,k,sign*(edge+.0001),600,view)==0,"lock persisted beyond edge")
   end
  end
 end
end
local s=start(3)
for i=1,6 do step(s,"F",math.acos(.84)*1.1,600,2) end
assert(s.lock==1)
assert(step(s,"F",math.pi,600,2)==0)
assert(step(s,"F",0,41,2)==0 and step(s,"F",0,s.range+1,2)==0)
assert(step(s,"V",0,600,2)==0 and s.foes[1].shield)
print("PASS",n,"lock ticks, 1.18x half-angles, 3 kits, air/ace/ground, 3 views, reset, range and shield")
