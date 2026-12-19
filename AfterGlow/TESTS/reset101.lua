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

sw[4]=true run(25) assert(w.arm==0)
local function ready()
 sw[9]=false sw[4]=true thr=400 roll=0
 press(-18) run(20)
 assert(w.state==0 and w.resetReady and w.arm==0)
end
ready()
thr=-1024 run(2) assert(w.arm==0)
thr=300 run(4) assert(w.arm==0)
roll=800 thr=-1024 run(5) assert(w.arm==0)
roll=0 run(2) assert(w.arm==1)
thr=100 run(5) assert(w.state==2)
for n=1,8 do
 ready()
 if n==1 then W.background(w)
 elseif n==2 then rf=1 run(2) rf=0
 elseif n==3 then rssi=54 run(3) rssi=0
 elseif n==4 then press(24)
 elseif n==5 then press(21)
 elseif n==6 then sw[9]=true run(2) sw[9]=false
 elseif n==7 then t=t+50
 elseif n==8 then W.update(w,b) end
 thr=-1024 run(12) assert(w.arm==0,n)
end
print("Reset guards passed")
