-- Scoring invariants are independent of the pilot flying the lap.
-- TESTS/flights.lua exercises the same gates with real stick input.
local c=dofile('WIDGETS/GlowFly/course.lua')
local city=dofile('WIDGETS/GlowFly/city.lua')
local w={pad=1,p={}}
local p=w.p
local time=0
local function pass(g,dir,dt,x,y,z)
  p.x,p.y,p.z=-56,y or 66,z or 4
  c.move(w,x or -58,p.y,p.z,p,g,g and .5,dir,time,dt)
  time=time+dt
end
c.reset(w)
pass(1,-1,5)
pass(2,1,5)
assert(not w.racing)
w.free=true c.reset(w) pass(1,1,5)
assert(not w.to and not w.racing)
w.free=false c.reset(w)
pass(1,1,5)
assert(w.start==time-2.5)
pass(2,-1,5)
assert(w.alert and w.cp==2)
pass(6,-1,5)
assert(w.cp==2)
pass(2,1,5) pass(6,-1,5) pass(5,-1,5) pass(17,-1,5)
local function goal(n) assert(c.path[w.cp][7]==n) end
goal(6)
pass(18,-1,5,-56,44,3)
goal(6)
for _,a in ipairs({{55,6},{79,5},{66,30}}) do
 pass(nil,nil,5,-58,a[1],a[2]) goal(6)
end
pass(nil,nil,5,-58,66,5) goal(7)
pass(18,-1,5,-56,44,3) goal(8)
c.reset(w)
-- Three successive laps; keep splits from one coherent personal best.
local function lap(dt)
  if not w.racing then pass(1,1,dt) end
  for n=2,25 do
    goal(n)
    local v=c.path[w.cp]
    if v[4]==28 then pass(nil,nil,dt) else pass(v[4],v[5],dt) end
    if n==2 and w.best.time then assert(w.notice and w.alert==(w.splits[2]>w.best[2])) end
  end
  goal(1)
  pass(1,1,dt)
  assert(w.racing and w.lastTime)
  return w.lastTime
end
local first=lap(10)
local split=w.best[10]
assert(first==250 and w.best.time==first and split==90)
assert(lap(15)>first and w.best.time==first and w.best[10]==split)
local fast=lap(8)
assert(fast<first and w.best.time==fast and w.best[10]<split)
w.p.classic=true c.reset(w) assert(not w.best.time)
w.p.classic=false c.reset(w) assert(w.best.time==fast)
-- The paired gates share the same ground footprint. Test both apertures.
for _,z in ipairs({3,7.17,10.84,14.5}) do
  p.x,p.y,p.z=62,-8,z
  local g=city.pass(62,-10,z,p)
  local hit=city.sweep(62,-10,z,62,-8,z,false)
  if z==3 then assert(g==25 and not hit)
  elseif z==14.5 then assert(g==26 and not hit)
  else assert(hit and not g) end
end
print('Directional gates, free mode, orbit guard, lap timing, records, stacked geometry: PASS')
