-- Neon Drift test laps. Run from the package root with texlua TESTS/drift.lua.
-- The driver uses only sticks and buttons. No warps, timed state edits or skipped gates.
local root="COPY/WIDGETS/GlowArc/"
local calls,peak,tones,loads=0,0,0,0
local function count() calls=calls+1 end
local function asset(name)
 local file=assert(io.open(root..name,"rb"))
 local bytes=file:read(24)
 file:close()
 assert(bytes:sub(1,4)=="\137PNG" and bytes:sub(17,24)=="\0\0\1\64\0\0\0\240",name)
 loads=loads+1
 return name
end
local function label(x,y,t)
 assert(t and #t>0 and x>=0 and x<320 and y>=0 and y<240)
 count()
end
local mock={rect=count,line=count,text=label,rgb=function()return 0 end,bitmap=asset,blit=count,tone=function() tones=tones+1 end}
local make=dofile(root.."drift.lua")
local g=make(mock)
local function input()
 return {r=0,t=0,p=0,y=0,A=false,B=false,C=false,a=false,b=false,c=false}
end
local function tick(s,u,dt)
 local score=s.score
 g.step(s,u,dt)
 assert(s.score>=score and s.charge>=0 and s.charge<=100)
 assert(s.x>0 and s.x<320 and s.y>=20 and s.y<219)
 assert(#s.trail<=14 and #s.ghost<=511 and #s.record<=511)
 assert(s.rank>=1 and s.rank<=3 and s.chain>=0 and s.chain<=6)
 calls=0
 g.draw(s)
 peak=math.max(peak,calls)
 assert(calls>0 and calls<260)
end
local function pilot(s,u,power)
 local i=(s.i+4)%100*2
 local turn=(math.atan(s.path[i+2]-s.y,s.path[i+1]-s.x)-s.h+math.pi)%(2*math.pi)-math.pi
 u.r=math.floor(math.min(1,math.max(-1,turn*1.35))*1024+.5)/1024
 u.a=math.abs(turn)>.31 and s.v>55
 u.b=math.abs(turn)<.07 and s.v>49 and s.charge>18
 u.t=power or .9
end
local function event(mode,spec,dt,stage,rev,throttle,skip)
 g=make(mock) -- fresh menu launch
 local s,u=g.new(123,mode,spec),input()
 if mode==3 then
  -- The clock is held until launch. Direction toggles must not reload the bitmap.
  tick(s,u,dt)
  assert(s.choose and s.lapt==0 and s.elapsed==0)
  u.A=true
  tick(s,u,dt)
  assert(s.stage==6)
  u.A,u.B=false,true
  for _=1,stage do tick(s,u,dt) end
  local before=loads
  u.B,u.C=false,rev
  tick(s,u,dt)
  assert(s.choose and s.stage==stage and s.rev==rev and loads==before)
  u.C=false
 end
 local steps,carved,boosted,drafted,lap,exit,wall=0,0,0,0,0,0,0
 local last,record,split=0,nil,false
 while not s.done do
  steps=steps+1
  pilot(s,u,throttle)
  u.C=steps==4 or steps==8 or (skip and s.linger>0)
  tick(s,u,dt)
  if steps==4 then assert(not s.show) elseif steps==8 then assert(s.show) end
  if s.slide then carved=carved+1 end
  if s.boost then boosted=boosted+1 end
  if s.draft then drafted=drafted+1 end
  if s.exit>0 then exit=exit+1 end
  if s.cool>0 then wall=wall+1 end
  if s.split then split=true end
  if last~=s.round then last,record=s.round,nil end
  if s.fast then
   assert(s.ghost[3] and #s.reference==3 and s.fast>0)
   assert(not record or s.fast<=record)
   record=s.fast
  end
  if s.laps~=lap then
   assert(s.laps==lap+1)
   lap=s.laps
   if mode==1 and lap%3==0 then assert(s.cup+s.rc+s.cc==9*s.stage) end
  end
  assert(steps*dt<420,"event did not terminate")
 end
 assert(carved>1 and boosted>1 and split)
 if mode==1 then
  assert(lap==18 and s.stage==6 and s.gate==325)
  assert(exit>0)
  if throttle then assert(not s.win and drafted>0) else assert(s.win and s.done=="CHAMPION") end
 elseif mode==2 then
  assert(s.done=="TIME UP" and s.drifts>0 and s.peak>0 and lap>=4)
  if dt==.05 then assert(s.round>=7 and s.rev and s.peak==6) end
 else
  assert(s.win and lap==4 and s.gate==425 and s.score>10000)
  assert(s.stage==stage and s.rev==rev and s.fast<18 and s.detail)
  -- A retry remembers the route and a single reference ghost, with a fresh run.
  local retry=g.new(145,mode,spec)
  assert(retry.stage==stage and retry.rev==rev and retry.pb==s.fast and retry.ghost[1])
  assert(retry.score==0 and not retry.fast and retry.choose)
  local hot=input()
  hot.t=.7
  for _=1,8 do tick(retry,hot,dt) end
  assert(retry.pb==s.fast and not retry.fast and retry.reference[2])
 end
 local result,final=s.done,s.score
 tick(s,u,dt)
 assert(s.score==final and s.done==result)
 return s,wall
end
for spec=1,3 do
 local tour,wall=event(1,spec,.05)
 local rush=event(2,spec,.05)
 print("PASS TOUR + RUSH",spec,tour.cup.." pts",wall.." wall frames",rush.laps.." laps",rush.drifts.." zones")
end
event(1,1,.075,nil,nil,.65,true)
event(1,1,.01,nil,nil,nil,true)
event(2,3,.03)
for stage=1,6 do
 for spec=1,3 do
  event(3,spec,.05,stage,false)
  event(3,spec,.05,stage,true)
 end
end
local default=g.new(123)
assert(default.mode==1 and default.spec==1 and default.total==3)
local parked=input()
for _=1,1200 do if default.done then break end tick(default,parked,.05) end
assert(default.done=="TIME UP" and default.score==0)
local test=g.new(123,1,1)
local u=input()
u.t=1
for _=1,12 do tick(test,u,.05) end
local speed=test.v
u.b,u.p=true,-1
for _=1,12 do tick(test,u,.05) end
assert(test.v<speed and not test.boost)
mock.bitmap=function() return nil end
local missing=make(mock).new(123,1,1)
assert(missing.done=="NO TRACK" and missing.detail)
assert(tones>100)
print("PASS 36 ATTACK runs, both directions, all specs. Peak primitives",peak)
