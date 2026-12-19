-- Exercise a fully populated saved layout without installing a model file.
SMLSIZE,SWITCH,BOOL=0,4,2
local tick,sa,sb,sc,sd,rssi,h,r,e,tog=0,1,0,-1,-1,0,-1024,0,0,{}
local function pos(id,n) return id==(n+2) end
function getSwitchValue(id)
 if id<=3 then return pos(id,sa) end
 if id<=6 then return pos(id-3,sb) end
 if id<=9 then return pos(id-6,sc) end
 if id<=12 then return pos(id-9,sd) end
 return tog[id] or false
end
function getRSSI() return rssi end
function getTime()return tick end
model={getInfo=function()return{name="ARCADE"}end,getModule=function()return {Type=0}end}
local axes={thr=1,rud=2,ail=3,ele=4}
local lookups=0
function getFieldInfo(k)lookups=lookups+1 return {id=assert(axes[k])}end
function getValue(k)assert(type(k)=="number")return k==1 and h or k==3 and r or k==4 and e or 0 end
function loadScript(name)return assert(loadfile('.'..name))end
local function empty()end
local craft
local function capture(x,y,text)
 if text=="SPORT" or text=="WHOOP" then craft=text end
end
lcd=setmetatable({RGB=math.abs,drawText=capture},{__index=function()return empty end})
local W=dofile("WIDGETS/GlowFly/main.lua")
local opts={Arm=4,CrashFlip=9,Angle=8,Reset=12,FPS=3,Next=21,Prev=15,Tune=24,Pause=30}
local w=W.create({w=320,h=240},opts)
local function run(n,dt)
 for _=1,n or 1 do tick=tick+(dt or 5) W.refresh(w,nil) end
end
run(28)
assert(w.state==1 and w.arm==0 and w.meter and w.worst=="50 ms" and w.rate=="20 FPS")
-- V12 SB and SC use the first position ID for physical down.
-- SW4 (Tune) changes airframe on the press edge and resets at the current pad.
assert(craft=="SPORT" and not w.p.classic and not w.selected and not w.p.angle)
tog[24]=true run(1)
assert(craft=="WHOOP" and w.p.classic and w.arm==0 and w.state==0 and w.pad==1)
run(16) assert(w.p.classic and w.arm==0 and w.state==1)
tog[24]=false run(3) assert(w.p.classic)
tog[24]=true run(1) assert(craft=="SPORT" and not w.p.classic and w.arm==0)
tog[24]=false run(12)
sa=-1 sb=1 run(5) assert(not w.meter and w.arm==0)
sb=0 run(3) assert(w.arm==0 and not w.p.angle)
sa=1 sb=-1 run(1) assert(w.meter and w.arm==1)
h=-150 run(10)
assert(w.arm==1 and w.state==2)
r=400 run(2)
r=0 h=-493 run(4)
assert(w.p.uz<.99)
local z=w.p.z
sc=0 run(9)
assert(w.p.angle and w.p.uz>.999 and w.arm==1 and w.state==2 and w.p.z>=z-.1)
sc=1 run(2)
assert(w.selected and w.p.angle and w.arm==1 and not w.p.kick)
sc=-1 run(3)
assert(not w.selected and not w.p.angle and w.arm==1)
sd=1 run(1)
assert(w.state==0 and w.arm==0 and w.meter and w.hint=="HOLD THR LOW")
h=-1024 run(9)
assert(w.state==1 and w.arm==1)
sd=-1 sb=0 sc=0 run(2)
assert(w.p.angle and w.hint=="ARM ANGLE")
sb=-1 run()
assert(w.arm==1)
h=-255 run(9)
assert(w.state==2 and w.p.angle)
sb=0 run()
assert(w.arm==0 and w.state==3)
sd=1 run()
sd=-1 run(4)
sa=-1 run()
sa=1 run()
run(18,5) run(1,10)
assert(w.showSlow and w.worst=="100 ms" and w.rate=="19 FPS")
rssi=78 run() assert(w.last<0)
sb=-1 rssi=0 run(25) assert(w.arm==0 and w.hint=="ARM OFF")
assert(lookups==4,"cached stick IDs should be resolved once per widget")
print("Saved layout, SA level, SB 3 positions, SC live mode changes, SW4 aircraft change, SD edge, FPS, RF interlock passed")
