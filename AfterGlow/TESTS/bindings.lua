-- The switch IDs are arbitrary, as in a remapped model.
local t,sw,rssi,rf,thr,roll,yaw=0,{},0,0,-1024,0,0
SMLSIZE,SWITCH,BOOL=0,4,2
model={getInfo=function()return {name="ARCADE"}end,
       getModule=function(i)return {Type=i==1 and rf or 0}end}
function getRSSI()return rssi end
function getTime()return t end
function getValue(k)
 if k=='thr' then return thr elseif k=='ail' then return roll
 elseif k=='rud' then return yaw end
 return 0
end
function loadScript(p)return loadfile('.'..p)end
function getSwitchValue(id)assert(id and id~=0) return sw[id] or false end
lcd=setmetatable({RGB=math.abs},{__index=function()return function()end end})
local W=dofile('WIDGETS/GlowFly/main.lua')
local b={Arm=4,CrashFlip=9,Angle=8,Reset=-18,Next=21,Prev=15,Tune=24,FPS=27,Pause=30,Whoop=0,NoSticks=0}
local w=W.create({w=320,h=240},b)
local function run(n)
 for i=1,n do t=t+5 W.refresh(w,nil) end
end
local function press(id)
 sw[id]=true run(3)
 sw[id]=false run(2)
end
sw[21]=true run(14)
assert(w.pad==1 and w.state==1 and not w.p.classic)
sw[21]=false run(2)
press(21) assert(w.pad==2)
press(15) press(15) assert(w.pad==5)
press(21) assert(w.pad==1)
sw[27]=true run(3) assert(w.meter)
press(24) assert(w.p.classic)
run(12)
assert(w.armId==4 and w.flipId==9 and w.arm==0)
sw[4]=true run(2) assert(w.arm==1 and w.state==1)
thr=-287 run(10) assert(w.state==2)
press(30) assert(w.paused)
local z=w.p.z
run(40) assert(w.p.z==z)
press(30) assert(not w.paused and w.p.z>z)
press(-18) run(15) assert(w.arm==0 and w.state==0 and w.p.z==.18)
thr=-1024 run(2) assert(w.arm==0) run(8) assert(w.state==1 and w.arm==1)
thr=-287 run(5) assert(w.state==2 and w.arm==1)
sw[4]=false thr=-1024 run(5)
-- RF or background changes cannot cause an automatic launch or toggle.
rf=1 run(2) sw[24]=true rf=0 run(2)
assert(w.p.classic and w.state==0)
sw[24]=false run(1) press(24) assert(not w.p.classic)
W.background(w) sw[21]=true run(6) assert(w.pad==1)
sw[21]=false run(5)
W.update(w,{Reset=24,Next=12,Prev=10,NoSticks=1,Whoop=1,Arm=6,CrashFlip=7})
roll=1024 yaw=1024 run(26)
assert(w.pad==1 and w.p.classic and not w.meter)
roll=0 yaw=0 press(12) assert(w.pad==2)
press(21) assert(w.pad==2)
-- The explicit custom binding 7 must still select Flip. An ARM request with the switch
-- selected while upright must not accidentally start normal flight.
sw[7]=true run(2)
sw[6]=true run(2) assert(w.arm==0 and w.blocked=="UPRIGHT")
sw[7],sw[6]=false,false run(4)
sw[3]=true run(4) assert(w.arm==0)
sw[6]=true run(1) assert(w.arm==1)
sw[3],sw[6]=false,false run(2) assert(w.arm==0)
W.update(w,{Arm=6,CrashFlip=0,Angle=0}) run(14)
assert(w.armId==6 and w.flipId==0 and w.angleId==0)
press(12) assert(w.pad==2 and not w.p.classic)
-- A conflicting selection should block even an otherwise valid arm edge.
W.update(w,{Arm=3,CrashFlip=1})
run(14) sw[3]=true run(2)
assert(w.conflict and w.arm==0 and w.last<0)
W.update(w,{Arm=3,CrashFlip=9,Next=-3})
run(14)
assert(w.conflict and w.arm==0 and w.last<0)
W.update(w,{Arm=3,CrashFlip=9,Reset=1})
run(14)
assert(w.conflict and w.last<0,"releasing SA must not reset the crash site")
W.update(w,{Arm=3,CrashFlip=9,Tune=-8})
run(14)
assert(w.conflict and w.last<0,"SC mid cannot double as Tune")
-- A model cannot launch if either the switch API or the safety check
-- becomes unavailable. The pilot must arm again after returning.
local switches=getSwitchValue
W.update(w,{Arm=4})
getSwitchValue=nil
run(8) assert(w.last<0)
getSwitchValue=switches
run(12) assert(w.arm==0 and w.state==1)
sw[4]=false run(4) sw[4]=true run(1)
assert(w.arm==1)
rssi=64 run(1) assert(w.last<0)
rssi=0 run(10) assert(w.arm==0 and w.state==1)
print('Switch edges, reassignment, pause, low-throttle restart and RF lock')
print('PASS')
