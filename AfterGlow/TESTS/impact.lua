-- From COPY/: lua ../AfterGlow/TESTS/impact.lua
local E=dofile('WIDGETS/GlowFly/physics.lua')
local I=dofile('WIDGETS/GlowFly/impact.lua')
local abs,max,min,sqrt=math.abs,math.max,math.min,math.sqrt
local function fresh(x,y,z,who)
 local p={classic=who}
 E.reset(p,x,y,z,0)
 return p
end
local function kinetic(p)
 local r=p.classic and .056 or .14
 return p.vx*p.vx+p.vy*p.vy+p.vz*p.vz+(p.wx*p.wx+p.wy*p.wy+1.7*p.wz*p.wz)*r*r/3
end
local function valid(p)
 local q=p.qw*p.qw+p.qx*p.qx+p.qy*p.qy+p.qz*p.qz
 assert(abs(q-1)<.00001,'quaternion drift')
 assert(abs(p.rx*p.fy-p.ry*p.fx-p.uz)<.00001,'attitude mismatch')
 assert(p.z>=.149 and p.z<180,'outside test altitude')
 assert(abs(p.vx)+abs(p.vy)+abs(p.vz)<155,'velocity divergence')
end
local free={sweep=function()end}
-- Horizontal platform with an edge at X=1.2
local roof={-2,-2,3.7,1.2,2,4}
local platform={sweep=function(x,y,z,u,v,w)
 if z>=4 and w<4 then
  local t=(z-4)/(z-w)
  local a,b=x+(u-x)*t,y+(v-y)*t
  if a>=-2 and a<=1.2 and b>=-2 and b<=2 then return t,0,0,1,roof end
 end
end}
local wall={-1,0,0,1,1,30}
local function settle(p,world,h)
 p.motor=0 -- the pilot releases ARM before unpowered dynamics take over
 local sawFlip,ground,apex=false,false,p.z
 for j=1,400 do
  local stop=I.advance(p,h or .05,world or free)
  valid(p)
  sawFlip=sawFlip or p.uz<-.5
  ground=ground or p.z<.17
  apex=max(apex,p.z)
  if stop then
   assert(abs(p.uz)>.99999 and p.vz==0 and p.wx==0 and p.vx==0 and p.vy==0)
   return j,sawFlip,ground,apex
  end
 end
 error('did not settle')
end
for _,who in ipairs({false,true}) do
 local p=fresh(0,0,6,who)
 p.vx=12 p.vy=.68
 assert(not I.strike(p,0,0,6,0,-1,0,wall))
 assert(p.vx>11 and p.vy<=0 and p.y<0 and p.motor>0,'glance')
 p=fresh(0,0,7,who)
 p.vy=15
 assert(I.strike(p,0,0,7,0,-1,0,wall))
 assert(p.vy< -1 and p.wx>0 and p.motor>0,'bounce response')
 local n,flip,ground,apex=settle(p)
 assert(flip and ground and n>18 and apex<7.1,'tumbling')
 local function yaw(x)
  p=fresh(x,0,4,who) p.vy=10
  I.strike(p,x,0,4,0,-1,0,wall)
  return p.wz
 end
 assert(yaw(.995)>0 and yaw(-.995)<0,'opposite sides')
 p=fresh(0,0,.15,who) p.vz=-10
 I.strike(p,0,0,.15,0,0,1,nil)
 assert(p.vz>0 and p.vz<4)
 local _,_,_,high=settle(p)
 assert(high<1 and high>.25 and p.uz>.999)
 p=fresh(0,0,.15,who)
 p.qw,p.qx,p.fy,p.uz=0,1,-1,-1
 p.vz=-2
 assert(I.strike(p,0,0,.15,0,0,1,nil))
 settle(p)
 assert(p.uz<-.999,'upside down rest')
 p=fresh(0,0,4,who) p.vz=-6
 I.strike(p,0,0,4,0,0,1,roof)
 settle(p,platform)
 assert(abs(p.z-4)<.003,'roof landing')
 p=fresh(0,0,4,who) p.vz=-4 p.vx=11
 I.strike(p,0,0,4,0,0,1,roof)
 settle(p,platform)
 assert(p.z<.16 and p.x>1.2,'slide off roof')
 p=fresh(0,0,6,who) p.vz=12 p.vy=4
 I.strike(p,0,0,6,0,0,-1,{-1,-1,6,1,1,8})
 assert(p.vz<=0 and p.z<6,'ceiling')
 settle(p,free,.24)
end
-- Randomized impact poses and velocities. All must converge to rest.
math.randomseed(1578)
local longest,up,down=0,0,0
for i=1,240 do
 local p=fresh(0,0,4,i%2==0)
 local function r() return math.random()*2-1 end
 E.integrate(p,.01,.31,r(),r(),r(),8)
 p.vx=14*r() p.vy=5+15*math.random() p.vz=10*r()
 local before=kinetic(p)
 assert(I.strike(p,.98*r(),0,1+14*math.random(),0,-1,0,wall))
 assert(kinetic(p)<=before*1.00001,'impact added energy')
 local n=settle(p,free,({.03,.05,.08,.12,.24})[i%5+1])
 longest=max(longest,n)
 if p.uz<0 then down=down+1 else up=up+1 end
end
assert(up>0 and down>0)
print('Random impact settles, upright / inverted / max frames',up,down,longest)
print('PASS')
