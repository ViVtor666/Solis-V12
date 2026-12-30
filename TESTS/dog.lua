-- Lua 5.3 / 5.4. Test with the exact game factory, scene renderer and frame step.
-- Test every operation with library functions but no colon methods on strings.
local originalStrings=debug.getmetatable("")
debug.setmetatable("",nil)
local root="COPY/WIDGETS/GlowArc/"
local draws,peak,frames=0,0,0
local function paint(...)
 for j=1,select("#",...) do
  local n=select(j,...)
  assert(math.type(n)=="integer","non-integer native drawing argument "..tostring(n))
 end
 draws=draws+1
end
SMLSIZE=0
lcd={RGB=function(r,g,b)return r*65536+g*256+b end,drawFilledRectangle=paint,drawText=function(x,y,text,c) assert(type(text)=="string") paint(x,y,c) end,drawFilledTriangle=paint,drawLineWithClipping=paint,drawFilledCircle=paint,drawBitmap=function(_,x,y,z) paint(x,y,z or 100) end}
Bitmap={open=function(file)
 local f=assert(io.open(file,"rb"))
 assert(f:read(8)=="\137PNG\13\10\26\10")
 f:close() return file
end}
local a=dofile(root.."api.lua")(root,function(hz,ms)assert(hz>0 and ms>0)end)
local scene=dofile(root.."world.lua")(a)
local renderCount=0
a.world=function(s)
 assert(not s.brief,"briefings should not call the 3D scene")
 renderCount=renderCount+1 scene(s)
end
local g=dofile(root.."dog.lua")(a)
a.opload=function(n)return dofile(root..string.format("ops/op%02d.lua",n))end
local function step(s,t,extra)
 local u={r=0,p=0}
 for k,v in pairs(extra or {}) do u[k]=v end
 for i=1,t do
  g.step(s,u,.05)
  frames=frames+1
  if s.done then break end
  draws=0 g.draw(s) peak=math.max(peak,draws)
 end
 return s
end
local function create(op,craft,kit,mode)
 local s=g.new(123,mode or 1,craft or 1,op,kit)
 assert(s.brief)
 local count=renderCount
 step(s,2,{p=-.99,A=true})
 assert(s.brief and renderCount==count)
 step(s,1,{A=true})
 assert(not s.brief)
 return s
end
for mode=1,3 do
 for spec=1,3 do
  for op=1,(mode==1 and 15 or 1) do
   local s=create(op,spec,1,mode)
   step(s,3,{cx=1,cy=-.65})
  end
 end
end
print("PASS 51 dispatch screens, off-centre interlock, isolated briefing, strict integer LCD")
local s=create(1)
step(s,34,{fast=true})
assert(s.v>300 and s.z==780)
step(s,40,{slow=true})
assert(s.v<121)
local a1,a2=create(1),create(1)
for i=1,160 do
 local t={r=math.sin(i/19),p=.24*math.cos(i/25),b=true,fast=i<45}
 step(a1,1,t)
 t.cx=i<40 and 1 or math.sin(i/15) t.cy=math.sin(i/9)
 step(a2,1,t)
 for _,k in ipairs({"fx","fy","fz","rx","ry","rz","ux","uy","uz","x","y","z","score","kills","hp","lock","v","elapsed"}) do
  assert(a1[k]==a2[k],"look changed "..k)
 end
 if i==15 then assert(a2.lookX>3.12) end
end
step(a2,8)
assert(not a2.looking)
s=create(1) step(s,16,{r=.9})
assert(s.rz<-.9) step(s,5,{p=-.95,slow=true}) assert(s.high) step(s,11,{p=-.95,slow=true})
assert(s.fx>.76)
step(s,35,{level=true}) assert(s.uz>.98 and math.abs(s.fz)<.05)
s=create(1) step(s,18,{y=1})
assert(s.fx>.48 and s.uz==1 and s.rudder==1)
local l=create(1) step(l,18,{y=-1})
assert(math.abs(l.fx+s.fx)<.0001 and l.uz==1 and l.rudder==-1)
s=create(1) local target=s.target step(s,1,{next=true}) step(s,1)
assert(s.target~=target and s.rudder==0)
print("PASS thrust, brake, high-G, recovery, yaw, target, camera invariance during flight and combat")
-- White-box probability check calls the very function used at missile launch.
local function inner(fn,name)
 for i=1,120 do local n,v=debug.getupvalue(fn,i) if n==name then return v end end
 error("no "..name)
end
local fight=inner(g.step,"fight")
local shot=inner(fight,"incomingShot")
local wave=inner(fight,"wave")
local function odds(k,ground,ordinary,phase,expected)
 local p={phase=phase,rng=123,fired=0,evaded=0}
 local f={ordinary=ordinary,ground=ground,k=k}
 local flares,breaks=0,0
 for i=1,65536 do
  f.flare=0 f.evade=0
  if shot(p,f) then
   assert((f.flare>0)~=(f.evade>0))
   if f.flare>0 then flares=flares+1 else breaks=breaks+1 end
  end
 end
 assert(p.rng==123 and p.fired==(ground and 0 or 65536) and p.evaded==expected)
 assert(flares+breaks==expected)
 if ordinary then assert(flares>3100 and breaks>3100) end
 print(string.format("PASS %s phase %d, %d evade decisions per 65536 trials (%d flare, %d break)",k,phase,p.evaded,flares,breaks))
end
odds("F",false,true,0,6554) odds("B",false,true,0,6554)
odds("E",false,false,0,15729) odds("S",true,false,0,0)
odds("X",false,false,1,16384) odds("X",false,false,2,22938) odds("X",false,false,3,10486)
s=create(1) step(s,10,{b=true}) assert(s.fired==1)
step(s,26,{b=true}) assert(s.fired==1)
for _,op in ipairs({6,13}) do
 s=create(op)
 step(s,250,{fast=true})
 assert(s.done=="CANYON WALL")
 s=create(op)
 step(s,56,{p=-1,slow=true})
 step(s,66,{slow=true})
 assert(s.done=="RADAR DETECTED",s.done or "radar")
 s=create(op) s.run=.03 step(s,1) assert(s.done=="WINDOW CLOSED")
end
-- Drive selected transitions with synthetic initial conditions, including fail paths.
local function encounter(op,leg)
 local s=create(op)
 s.leg=leg-1 s.canyon=false wave(s)
 return s
end
s=encounter(3,1) s.foes[1].run=.02 step(s,1) assert(s.done=="BOMBER THROUGH")
s=encounter(4,1) step(s,115)
assert(s.incoming>0) step(s,1,{C=true}) assert(s.incoming==0 and s.flare>7)
s=encounter(4,3) step(s,1) assert(s.foes[1].shield and s.foes[3].shield)
s.dishes=0 step(s,1) assert(not s.foes[1].shield and not s.foes[3].shield)
s=encounter(5,1) s.foes[1].x=0 s.foes[1].y=660 s.exposure=1.64 s.waveTime=3
step(s,1) assert(s.flak>0 and s.damageTaken==9)
s=encounter(7,3) s.window=.02 step(s,1) assert(s.done=="TUG LOST")
s=encounter(8,3) step(s,1) assert(s.foes[1].shield)
s=encounter(9,3) s.window=.02 step(s,1) assert(s.done=="ORDER SENT")
s=encounter(11,3) local hit=inner(fight,"damage") local dish=s.foes[1]
s.z=421 hit(s,dish,200) assert(dish.hp==dish.max)
s.z=420 hit(s,dish,200) assert(dish.hp<=0)
-- The jump to wave four leaves the opening call on the air. Wait for
-- Pip to finish his request, then hold the jammer alive for another second.
s=encounter(13,4)
local heard=false
for i=1,150 do
 step(s,1)
 assert(not s.done and s.dishes==1 and s.cursor<2)
 if s.cursor==1 and s.say then
  assert(s.speaker=="PIP" and s.speaker.."|"..s.say==s.script.beats[4][1])
  heard=true
 elseif heard then break end
end
assert(heard and not s.say and s.cursor==1)
step(s,20) assert(not s.say and s.cursor==1 and s.dishes==1)
hit(s,s.foes[2],120) step(s,1)
assert(s.dishes==0 and s.cursor==2 and s.speaker=="FERRY" and s.speaker.."|"..s.say==s.script.beats[4][2])
s=encounter(14,4) step(s,90) assert(s.foes[1].shield) step(s,50) assert(not s.foes[1].shield)
s=encounter(15,3) local ace=s.foes[1]
hit(s,ace,900) assert(ace.hp==536 and ace.ready and s.phase==1)
step(s,236,{level=true}) assert(s.phase==2 and s.foes[1]==ace)
print("PASS 2 canyon fail sets, BOMBER, SAM/flare, shield, AA, escort, uplink, 420 m, jammer, tower, boss phase")
local drive=dofile("TESTS/pilot.lua")
local wins=0
for spec=1,3 do
 for mode=2,3 do
  local z=g.new(123,mode,spec)
  local u={}
  for i=1,(mode==2 and 3000 or 4600) do
   drive(z,u,i) g.step(z,u,.05)
   if i%11==0 then g.draw(z) end
   if z.done then break end
  end
  if mode==2 then assert(z.leg>=6 and z.kills>12)
  else assert(z.win and z.passed>=24) end
 end
 local free=g.new(123,3,spec) step(free,1,{B=true})
 step(free,100,{r=1,p=-.5,cx=-.66,cy=.8}) step(free,1,{C=true})
 assert(free.free and free.z==890)
end
print("PASS Skyway, Onslaught and Free on all 3 aircraft")
debug.setmetatable("",originalStrings)
