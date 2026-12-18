-- From COPY/: lua ../AfterGlow/TESTS/recovery.lua
-- Simulate EdgeTX I/O only. All flight state comes from the real widget.
local t,w,s,sw=0,nil,{},{}
local ARM,FLIP,PAUSE=4,9,30
SMLSIZE,SWITCH,BOOL=0,4,2
model={getInfo=function() return {name="ARCADE"} end,
       getModule=function() return {Type=0} end}
function getTime() return t end
function getRSSI() return 0 end
function getValue(k) return s[k] end
function getSwitchValue(k) return sw[k] or false end
function loadScript(path) return loadfile("."..path) end
local function noop() end
lcd=setmetatable({RGB=math.abs},{__index=function() return noop end})
local W=dofile("WIDGETS/GlowFly/main.lua")
local sticks=dofile("../AfterGlow/TESTS/sticks.lua")
local function pose(thr,roll,pitch,yaw)
 s.thr,s.ail,s.ele,s.rud=thr or -1024,roll or 0,pitch or 0,yaw or 0
end
local function tick(n,dt)
 for _=1,n or 1 do
  t=t+(dt or 5)
  W.refresh(w,nil)
 end
end
local function switch(k,on)
 sw[k]=on
 tick()
end
local function start(who,held)
 sw={[ARM]=held}
 pose()
 w=W.create({w=320,h=240},{Arm=ARM,CrashFlip=FLIP,Pause=PAUSE,Whoop=who,Mute=1,NoLED=1})
 tick(20)
 assert(w.state==1 and w.arm==0 and w.p.classic==who)
end
local function race(who)
 start(who,false)
 switch(ARM,true)
 assert(w.arm==1)
 for _,a in ipairs(who and sticks.whoop or sticks.meridian) do
  pose(a[2],a[4],a[3],a[5])
  tick(a[1]//5)
  if w.racing then break end
 end
 assert(w.racing and w.lap==1 and w.cp==2 and w.score==1)
end
local function blocked(reason)
 assert(w.arm==0 and w.blocked==reason,
  string.format("expected %s, got %s, arm %d",reason,tostring(w.blocked),w.arm))
end
local function settle()
 for j=1,160 do
  if w.settled then break end
  tick()
 end
 assert(w.state==3 and w.settled and w.p.motor==0 and w.p.support)
end
-- Fly into the ground on the first timed leg. Observe the impact and
-- live race clock before the pilot releases ARM on the following frame.
local function crash(flipHeld)
 pose()
 if flipHeld then sw[FLIP]=true end
 for j=1,60 do
  tick()
  assert(w.state==2 and w.arm==1 and w.p.motor>0 and w.racing)
  if w.hit==t then break end
 end
 assert(w.hit==t and w.p.z<.18 and not w.resume)
 switch(ARM,false)
 assert(w.manual and w.state==3 and w.arm==0 and not w.settled and w.resume and not w.racing)
end
local function pause()
 switch(PAUSE,true)
 switch(PAUSE,false)
end
local function checkPause()
 local p=w.p
 local x,y,z,qx,qy,qw,v,clock,k=p.x,p.y,p.z,p.qx,p.qy,p.qw,p.vz,w.elapsed,p.kick
 local before=t
 pause()
 assert(w.paused)
 tick(15)
 assert(p.x==x and p.y==y and p.z==z and p.qx==qx and p.qy==qy and p.qw==qw)
 assert(w.elapsed==clock and p.vz==v and p.kick==k)
 switch(PAUSE,true)
 assert(not w.paused and w.elapsed==clock)
 switch(PAUSE,false)
 return t-before-5
end
-- Holding ARM at load and simply lowering the throttle must never arm.
start(false,true)
pose(0) tick(6)
assert(w.arm==0 and w.state<2)
switch(ARM,false)
switch(ARM,true)
blocked("THR HIGH")
pose() tick(10)
assert(w.arm==0)
switch(ARM,false)
pose(-1024,435)
switch(ARM,true)
blocked("STICKS")
pose()
switch(ARM,false)
switch(FLIP,true)
switch(ARM,true)
blocked("UPRIGHT")
switch(ARM,false)
switch(FLIP,false)
switch(ARM,true)
assert(w.state==1 and w.arm==1)
pose(300) tick(8)
assert(w.state==2 and w.p.z>.2)
-- A live AIR flight never switches into reverse thrust.
switch(FLIP,true)
assert(w.state==2 and w.arm==1 and not w.p.kick)
pose()
switch(ARM,false)
assert(w.manual and w.state==3 and w.arm==0 and w.p.motor==0)
switch(ARM,true)
blocked("MOVING")
settle()
assert(w.arm==0)
print("ARM load, high throttle, stick lock, live mode change, airborne disarm passed")
for _,who in ipairs({false,true}) do
 race(who)
 local wall,clock,cp,startTime=t,w.elapsed,w.cp,w.start
 -- Select FLIP before the hit. It must not engage while flying, and
 -- holding it through disarm cannot count as a fresh mode change.
 crash(true)
 switch(ARM,true)
 blocked("MOVING")
 settle()
 assert(w.p.uz<-.99 and w.resume and w.arm==0)
 local x,y,z=w.p.x,w.p.y,w.p.z
 switch(ARM,false)
 switch(ARM,true)
 blocked("MODE")
 switch(ARM,false)
 switch(FLIP,false)
 switch(ARM,true)
 blocked("INVERTED")
 switch(ARM,false)
 sw[FLIP]=true
 switch(ARM,true)
 blocked("MODE")
 switch(ARM,false)
 switch(FLIP,false)
 switch(FLIP,true)
 pose(0)
 switch(ARM,true)
 blocked("THR HIGH")
 pose() tick(6)
 assert(w.arm==0 and not w.p.kick)
 switch(ARM,false)
 switch(ARM,true)
 assert(w.arm==2 and w.settled and w.p.uz<0)
 pose(-1024,180,-150) tick(4)
 assert(w.p.x==x and w.p.y==y and w.p.z==z and w.drive==0 and not w.p.kick)
 if who then pose(-1024,0,-920) else pose(-1024,860,0) end
 tick()
 assert(not w.settled and w.p.z>z and w.drive>0)
 if who then assert(w.p.wx>0) else assert(w.p.wy>0) end
 pose()
 local paused=checkPause()
 settle()
 assert(w.arm==2 and w.drive==0 and w.p.uz>.999)
 assert(math.abs(w.p.x-x)+math.abs(w.p.y-y)<.3 and w.p.z==z)
 switch(ARM,false)
 sw[FLIP]=false
 switch(ARM,true)
 blocked("MODE")
 switch(ARM,false)
 switch(ARM,true)
 assert(w.arm==1 and w.localPad and w.resume and not w.racing)
 assert(w.p.z==z and w.cp==cp and w.start==startTime)
 pose(300)
 tick(1,8)
 assert(w.state==2 and w.racing and not w.resume)
 assert(w.p.z>z and w.cp==cp and w.start==startTime and w.lap==1)
 assert(w.elapsed-clock==t-wall-paused,"lost or counted recovery time twice")
 print(who and "Whoop" or "Sport","inverted impact, sequence locks, flip, pause, local AIR and race resume passed")
end
-- Disarming during a flip leaves momentum, then passive physics takes over.
race(false)
crash()
settle()
switch(ARM,false)
switch(FLIP,true)
switch(ARM,true)
pose(-1024,1024)
tick()
pose()
switch(ARM,false)
assert(w.arm==0 and not w.p.kick and not w.settled and w.p.z>.15 and w.drive==0)
settle()
-- Returning the FLIP selector to AIR with ARM still held must cut the
-- reversing motors rather than launch AIR or trigger an automatic retry.
race(true)
crash()
settle()
switch(ARM,false)
switch(FLIP,true)
switch(ARM,true)
pose(-1024,0,-900)
tick()
switch(FLIP,false)
assert(w.arm==0 and not w.p.kick and w.drive==0 and sw[ARM])
pose()
settle()
assert(w.arm==0 and w.state==3 and w.resume)
-- Releasing ARM on the unpause edge cannot be missed or queued.
race(false)
pause()
assert(w.paused)
sw[ARM]=false
switch(PAUSE,true)
sw[ARM]=true
switch(PAUSE,false)
assert(not w.paused and w.arm==0 and w.state==3,"ARM change at unpause was lost")
print("Interrupted reverse thrust and switch change at pause boundary passed")
print("PASS")
