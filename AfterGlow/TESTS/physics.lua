local engine=assert(loadfile('WIDGETS/GlowFly/physics.lua'))()
local step=engine.step
local pi,abs,sqrt=math.pi,math.abs,math.sqrt
local function near(x,y,e,label)
 assert(abs(x-y)<e, (label or '') .. ' expected '..y..' got '..x)
end
local function start(a)
 local p={}
 engine.reset(p,0,0,5,a or 0)
 return p
end
local function run(p,seconds,t,r,f,y,dt)
 dt=dt or 0.01
 for i=1,math.floor(0.5+seconds/dt) do step(p,dt,t,r or 0,f or 0,y or 0) end
end
local function body(p)
 local a,b,c,d=p.qw,p.qx,p.qy,p.qz
 local e=1e-5
 near(a*a+b*b+c*c+d*d,1,e)
 near(p.rx*p.rx+p.ry*p.ry+p.rz*p.rz,1,e)
 near(p.fx*p.fx+p.fy*p.fy+p.fz*p.fz,1,e)
 near(p.ux*p.ux+p.uy*p.uy+p.uz*p.uz,1,e)
 near(p.ry*p.fz-p.rz*p.fy,p.ux,e)
 near(p.rz*p.fx-p.rx*p.fz,p.uy,e)
 near(p.rx*p.fy-p.ry*p.fx,p.uz,e)
 assert(abs(p.vx)+abs(p.vy)+abs(p.vz)<140)
 assert(p.motor>=.0899 and p.motor<=1.001)
end
local p=start()
print(_VERSION, 'hover RPM',p.hoverRPM,'full T:W',1.05/(p.hoverRPM*p.hoverRPM)-.05)
near(p.hover,.24,.0001)
p.motor=p.hoverRPM
run(p,10,p.hover)
near(p.z,5,.001,'trimmed hover')
near(p.vz,0,.001)
run(p,.01,1)
assert(p.motor>.63 and p.motor<.69)
run(p,.8,1)
assert(p.vz>20 and p.vz<40)
print('punch up m/s',p.vz)
run(p,15,0)
assert(p.vz < -13 and p.vz > -20)
print('terminal fall m/s',p.vz)
for _,sgn in ipairs({-1,1}) do
 for _,heading in ipairs({0,math.pi/2}) do
  p=start(heading)
  near(p.fx,math.sin(heading),.0001)
  near(p.fy,math.cos(heading),.0001)
  local rightX,rightY=p.rx,p.ry
  local frontX,frontY=p.fx,p.fy
  run(p,.08,.24,sgn)
  assert(sgn*p.rz<-.5 and sgn*p.wx==0)
  assert(sgn*(rightX*p.vx+rightY*p.vy)>0)
  body(p)
  p=start(heading)
  run(p,.08,.24,0,sgn)
  assert(sgn*p.fz<-.48)
  assert(sgn*(frontX*p.vx+frontY*p.vy)>0)
  body(p)
  p=start(heading)
  run(p,.08,.24,0,0,sgn)
  assert(sgn*(rightX*p.fx+rightY*p.fy)>.25)
  near(p.vx,0,.0001)
  near(p.vy,0,.0001)
  body(p)
 end
end
-- Release at 68 degrees. In Acro the craft remains tilted.
p=start()
run(p,.1,0,1)
run(p,.5,0)
near(p.rz,-math.sin(math.rad(68)),.001)
local tilt=p.rz
run(p,5,0)
near(tilt,p.rz,.0001)
assert(p.x>0)
-- A half pitch flip tilts thrust down even at zero initial throttle.
p=start()
run(p,.26,0,0,-1)
run(p,.3,0)
assert(p.uz<-.99)
local before=p.vz
run(p,.2,1)
assert(p.vz < before-6)
-- Closed-loop inertia differs for roll / pitch / yaw.
p=start()
step(p,.01,.4,1,1,1)
assert(p.wy > -p.wx and -p.wx > -p.wz)
run(p,.75,.4,1,1,1)
near(math.deg(p.wy),680,.1)
near(math.deg(p.wx),-680,.1)
near(math.deg(p.wz),-540,.1)
p=start()
run(p,1,.4,.5)
near(math.deg(p.wy),70+540*.25*(.7+.3*.0625),.1)
-- No forced speed reset. Frontal coasting beats sideslip.
local f,s=start(),start()
f.vy,s.vx=15,15
run(f,1,0)
run(s,1,0)
assert(f.vy>s.vx and s.vx>8 and f.vy<15)
-- A fixed command sequence tracks a 200 Hz reference at 100 Hz.
local function flight(dt)
 local a=start()
 a.motor=a.hoverRPM
 run(a,.2,.29,.12,.5,.06,dt)
 run(a,.9,.49,-.12,.0,.12,dt)
 run(a,.18,.42,0,-.8,0,dt)
 run(a,.35,.14,.42,.19,-.8,dt)
 run(a,.34,.27,0,.0,.0,dt)
 return a
end
local a,b=flight(.01),flight(.005)
local err=sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
print('100/200 Hz position error, m',err)
assert(err<.08)
-- 1000 s of randomized aerobatics, checking a true right-handed frame.
math.randomseed(1776)
p=start()
for i=1,10000 do
 run(p,.1,math.random(),2*math.random()-1,2*math.random()-1,2*math.random()-1)
 body(p)
end
local i=0
local function count() i=i+1 end
debug.sethook(count,'',1)
for j=1,100 do step(p,.01,.31,.46,-.54,.15) end
debug.sethook()
print('approximate Lua VM instructions per step',i/100)
assert(i<50000)
collectgarbage('collect')
collectgarbage('stop')
step(p,.01,.36,.29,-.24,.16) -- grow the VM stack once after full collection
local k=collectgarbage('count')
for j=1,10000 do step(p,.01,.36,.29,-.24,.16) end
local growth=collectgarbage('count')-k
collectgarbage('restart')
print('KiB net allocation / 10000 loops',growth)
assert(growth<.01)
print('PASS')
