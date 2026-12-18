-- From COPY/: lua ../AfterGlow/TESTS/flip.lua
local I=dofile("WIDGETS/GlowFly/impact.lua")
local E=dofile("WIDGETS/GlowFly/physics.lua")
local C=dofile("WIDGETS/GlowFly/city.lua")
local abs,max,min=math.abs,math.max,math.min
local function pose(who,heading,x,y,roof)
 local p={classic=who}
 E.reset(p,x or 0,y or 0,.15,0)
 local s,c=math.sin(.5*heading),math.cos(.5*heading)
 p.qw,p.qx,p.qy,p.qz=0,c,s,0
 p.rx,p.ry,p.fx,p.fy,p.uz=c*c-s*s,2*c*s,2*c*s,s*s-c*c,-1
 p.support=true p.motor=0
 if roof then
  local _,_,_,nz,box=C.sweep(x,y,20,x,y,0,who)
  assert(nz==1,'roof not found')
  p.support=box p.z=box[6]+.001
 end
 assert(not C.contact(p.x,p.y,p.z,p),'invalid spawn')
 return p
end
local function check(p,settled)
 assert(p.z>=.14999 and not C.contact(p.x,p.y,p.z,p),'penetration')
 local q=p.qw^2+p.qx^2+p.qy^2+p.qz^2
 assert(abs(q-1)<.00001 and abs(p.rx*p.fy-p.ry*p.fx-p.uz)<.00001)
 assert(p.motor==0,'flight controller reactivated')
 if settled then
  assert(p.support and abs(p.uz)>.99999)
  assert(p.vx==0 and p.vy==0 and p.vz==0 and p.wx==0 and p.wy==0 and p.wz==0)
 end
end
local function run(p,r,e,h,held)
 local t,high,power=0,p.z,1
 for j=1,300 do
  local dt=h or math.random(1,8)*.01
  local done,d=I.flip(p,dt,C,r,e)
  assert(d>=0 and d<=power,'motor pulse restarted')
  t=t+dt high=max(high,p.z) power=d
  check(p,done)
  if j==1 then
   assert(not done and d>0,'did not launch')
  elseif done then
   assert(d==0)
   return t,high
  end
  if not held then r,e=0,0 end
 end
 error('flip did not settle')
end
local function release(p)
 local done,d=I.flip(p,.05,C,0,0)
 assert(done and d==0 and not p.kick)
end
for _,who in ipairs({false,true}) do
 local p=pose(who,0)
 local done,d=I.flip(p,.05,C,.34,-.34)
 assert(done and d==0 and not p.kick and p.uz==-1)
 local speed,dx=0,0
 for _,input in ipairs({{.36,0},{-.8,.4},{.5,.7},{0,-1},{-1,1}}) do
  local r,e=input[1],input[2]
  p=pose(who,0)
  I.flip(p,.05,C,r,e)
  if abs(r)>=abs(e) then
   assert(p.wy*r>0 and p.wx==0 and p.vx*r<0 and p.vy==0)
  else
   assert(p.wx*e<0 and p.wy==0 and p.vy*e>0 and p.vx==0)
  end
  p=pose(who,0)
  local t,high=run(p,r,e,.05)
  assert(t>=.35 and t<=.701 and p.uz>.999 and p.z==.15)
  assert(high>.18 and high<.30)
  speed=t dx=math.sqrt(p.x*p.x+p.y*p.y)
  assert(dx>.01 and dx<.2)
  release(p)
  done,d=I.flip(p,.05,C,1,0)
  assert(done and d==0 and p.uz==1,'upright relaunch')
 end
 print(who and 'Whoop' or 'Sport',speed,dx)
 -- Disarm at the apex without deleting momentum or snapping to level.
 p=pose(who,.74)
 I.flip(p,.05,C,-.8,.6)
 I.flip(p,.05,C,0,0)
 local z,wy,q=p.z,p.wy,p.qx
 I.cancel(p)
 assert(not p.kick and p.z==z and p.wy==wy and p.qx==q)
 for j=1,100 do
  if I.advance(p,.05,C) then break end
 end
 check(p,true)
 -- The actual hangar roof and an edge above open air.
 p=pose(who,0,0,21,true)
 local z=p.z
 run(p,-1,0,.05,true)
 assert(abs(p.z-z)<.0001 and p.uz>.999)
 p=pose(who,0,0,21,true)
 p.x=p.support[4]-.003
 run(p,-1,0,.05,true)
 assert(p.z==.15 and p.x>12,'edge recovery should fall')
 -- Hit real wall, ensure held stick does not launch a second attempt.
 p=pose(who,0,11-(who and .056 or .14)-.002,0)
 run(p,-1,0,.05,true)
 done,d=I.flip(p,.05,C,-1,0)
 assert(done and d==0 and p.support)
 release(p)
 -- A low ceiling can physically defeat the flip. Holding the input after
 -- a failed flip must never spend a second pulse without first centring.
 local box={-5,-5,.16,5,5,.8}
 local B={sweep=function(x,y,z,a,b,c)
  if c>=box[3] and z<box[3] then return (box[3]-z)/(c-z),0,0,-1,box end
 end}
 p=pose(who,0)
 for j=1,80 do
  done,d=I.flip(p,.05,B,1,0)
  if done then break end
 end
 assert(done and p.uz<-.99 and p.support)
 for j=1,10 do
  done,d=I.flip(p,.05,B,1,0)
  assert(done and d==0 and p.z==.15 and p.uz<0)
 end
 release(p)
 run(p,1,0,.05)
 assert(p.uz>.99)
end
math.randomseed(4798)
local least,most=5,0
for j=1,900 do
 local roof=j%3==0
 local p=pose(j%2==0,6.28*math.random(),0,roof and 21 or 0,roof)
 local r,e=math.random()*2-1,math.random()*2-1
 if max(abs(r),abs(e))<.35 then r=-.41 end
 local h=(j%5==4 and .24) or (j%5==2 and .01) or (j%5==1 and .05) or nil
 local t=run(p,r,e,h,j%7==0)
 assert(p.uz>.999,'failed on flat surface')
 least=min(least,t) most=max(most,t)
end
print('Flat flips / min s / max s',900,least,most)
print('PASS')
