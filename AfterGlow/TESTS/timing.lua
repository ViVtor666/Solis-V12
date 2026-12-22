-- From COPY/: lua ../AfterGlow/TESTS/timing.lua
local now,arm=0,false
function getSwitchValue(id) return id==4 and arm end
local s={thr=-1024,ail=0,rud=0,ele=0}
SMLSIZE,SWITCH,BOOL=0,4,2
model={getInfo=function() return {name="ARCADE"} end,getModule=function() return {Type=0} end}
function getTime() return now end
function getValue(k) return s[k] end
function getRSSI() return 0 end
local function empty() end
function loadScript(k)
 if k:match('draw.lua') then return function() return empty end end
 return assert(loadfile('.'..k))
end
lcd={RGB=math.abs,drawText=empty,drawFilledRectangle=empty}
local W=dofile('WIDGETS/GlowFly/main.lua')
local function setup(who)
 arm=false
 local w=W.create({w=320,h=240},{Arm=4,Whoop=who})
 s.thr,s.ail,s.ele,s.rud=-1024,0,0,0
 local function frame(dt) now=now+dt W.refresh(w,nil) end
 for j=1,14 do frame(5) end
 assert(w.state==1 and w.arm==0)
 arm=true frame(5)
 assert(w.arm==1 and w.state==1)
 return w,frame
end
-- Real-time catchup. Simulate variable input intervals directly. The
-- reference pilot holds exactly the same samples using 10 ms time steps.
local maxPosition,maxAngle=0,0
for dt=1,24 do
 local w,frame=setup()
 w.state=2
 w.p.z=5
 local ref={}
 w.engine.reset(ref,w.p.x,w.p.y,5,0)
 for i=1,12 do
   if i==1 or i==7 then s.thr,s.ele,s.ail,s.rud=-160,320,20,63
   elseif i==2 or i==8 then s.thr,s.ele,s.ail,s.rud=-462,-320,-20,-63
   else s.thr,s.ele,s.ail,s.rud=-513,0,0,0 end
   local function norm(n) return n==0 and 0 or (n-(n>0 and 18 or -18))/1006 end
   for j=1,dt do w.engine.step(ref,.01,(s.thr+1024)/2048,norm(s.ail),norm(s.ele),norm(s.rud)) end
   frame(dt)
   local p=w.p
   local d=math.sqrt((p.x-ref.x)^2+(p.y-ref.y)^2+(p.z-ref.z)^2)
   local u=math.deg(math.acos(math.min(1,math.max(-1,p.ux*ref.ux+p.uy*ref.uy+p.uz*ref.uz))))
   assert(w.state==2 and w.elapsed==dt*i)
   maxPosition,maxAngle=math.max(maxPosition,d),math.max(maxAngle,u)
 end
end
print('Mixed-axis test vs 10 ms reference, max position m and up-axis deg', maxPosition,maxAngle)
-- With CUT and BOOST active, require less than 4 cm across all 24 frame intervals.
assert(maxPosition<.04 and maxAngle<.06)
-- Confirm a time spike still hits a thin gate post even if both frame
-- endpoints sit well outside the thickness of the gate.
for _,dt in ipairs({5,9,11,14,16,20,24}) do
 local w,frame=setup()
 w.state=2
 local p=w.p
 p.x,p.y,p.z=3.72,-10.4,2
 p.vy,p.motor=24,p.hoverRPM
 s.thr=-532
 frame(dt)
 assert(w.hit==now and p.y< -10 and p.vy<=0,'missed post after '..dt..' ticks')
 assert(w.arm==1 and w.state==2 and p.motor>0 and w.elapsed==dt)
end
-- Hard strikes must deflect the body without cutting motors. Use the east
-- face of the launch corridor and the open ground at the GATES pad.
for _,who in ipairs({false,true}) do
 for _,wall in ipairs({true,false}) do
  local w,frame=setup(who)
  local p=w.p
  w.state=2
  if wall then p.x,p.vx,p.z=9.5,23,4 else p.z,p.vz=.33,-14 end
  frame(5)
  assert(w.hit==now and w.state==2 and w.arm==1 and p.motor>0)
  if wall then assert(p.x<10 and p.vx<0 and math.abs(p.wy)>1)
  else assert(p.z>=.15 and p.vz>0) end
  local rpm,z=p.motor,p.z
  s.thr,s.rud=1024,760
  frame(5)
  assert(w.arm==1 and w.state==2 and p.motor>rpm and p.wz< -1,
         'motor or yaw did not follow on the first post-impact frame')
  if not wall then assert(p.z>z) end
  arm=false
  frame(5)
  assert(w.manual and w.state==3 and w.arm==0 and p.motor==0)
  for j=1,160 do
   if w.settled then break end
   frame(5)
  end
  assert(w.settled and p.support and w.arm==0)
 end
 -- The old yaw-left reset gesture must be harmless both before takeoff
 -- and during a full yaw hold after contact with the ground.
 local w,frame=setup(who)
 s.rud=-1024
 for j=1,25 do frame(5) assert(w.arm==1 and w.state==1) end
 s.rud,s.thr=0,0
 for j=1,8 do frame(5) end
 s.rud,s.thr=-1024,-1024
 for j=1,60 do frame(5) assert(w.arm==1 and w.state==2) end
 assert(w.p.z<.17 and w.p.motor>0)
 s.rud,s.thr=0,1024
 for j=1,5 do frame(5) end
 assert(w.arm==1 and w.state==2 and w.p.z>.5)
 print(who and 'Whoop' or 'Sport','armed wall and floor response, yaw hold and relaunch passed')
end
-- No extra motion on duplicate clock reads, no resuming after long pauses.
local w,frame=setup()
w.state=2
w.p.z=2
s.thr=-498
local t=0
for _,k in ipairs({3,13,5,6,7,0,10,22,24,9,12,5}) do
 frame(k)
 t=t+k
 assert(w.elapsed==t and w.state==2)
end
frame(25)
assert(w.state==0 and w.arm==0 and w.elapsed==0)
frame(5)
assert(w.arm==0 and w.state==0,'Held arm must not restart after a pause')
print('PASS')
