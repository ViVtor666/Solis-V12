-- Toggle once per deliberate yaw hold. A roll or yaw in flight must
-- never change the display mode. Use the real HUD and simulated ticks.
local now,arm=0,false
function getSwitchValue(id) return id==4 and arm end
local values={thr=-1024,rud=0,ele=0,ail=0}
SMLSIZE,SWITCH,BOOL=0,4,2
model={getInfo=function() return {name="ARCADE"} end,getModule=function() return {Type=0} end}
function getTime() return now end
function getRSSI() return 0 end
function getValue(k) return values[k] end
function loadScript(k) return loadfile('.'..k) end
lcd=setmetatable({RGB=math.abs},{__index=function() return function() end end})
local widget=dofile('WIDGETS/GlowFly/main.lua')
local w=widget.create({w=320,h=240},{Arm=4})
local function run(n,dt,y)
 values.rud=y
 for i=1,n do now=now+dt widget.refresh(w,nil) end
end
run(20,5,0)
assert(w.state==1 and not w.meter)
run(15,5,1024)
assert(not w.meter)
run(30,5,1024)
assert(w.meter and w.rate=='20 FPS')
run(18,10,0)
assert(w.rate=='10 FPS')
run(25,5,1024)
assert(not w.meter)
arm=true
run(3,5,0)
assert(w.arm==1 and w.state==1)
-- Climb enough to complete a full yaw hold before touching down.
values.thr=0
run(18,5,0)
assert(w.state==2)
values.thr=-1024
run(28,5,1024)
assert(w.arm==1 and w.state==2 and w.p.z>2 and not w.meter)
print('PASS')
