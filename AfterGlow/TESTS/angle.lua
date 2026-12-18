-- From COPY/: lua ../AfterGlow/TESTS/angle.lua
local E=dofile("WIDGETS/GlowFly/physics.lua")
local abs,sqrt,cos,sin,rad=math.abs,math.sqrt,math.cos,math.sin,math.rad
local function init(who,h)
  local p={angle=true,classic=who}
  E.reset(p,0,0,100,h)
  p.motor=p.hoverRPM
  return p
end
local function near(a,b,tol)
  assert(abs(a-b)<tol,("got %.9f, expected %.9f"):format(a,b))
end
local function run(p,t,r,e,y,dt,n)
  for i=1,n do E.integrate(p,dt,t,r,e,y,5) end
end
local function target(r,e)
  local n=sqrt(r*r+e*e)
  if n==0 then return 0,0,1 end
  local a=math.min(n,1)*rad(45)
  return -r*sin(a)/n,-e*sin(a)/n,cos(a)
end
local function check(p)
  near(p.qw*p.qw+p.qx*p.qx+p.qy*p.qy+p.qz*p.qz,1,1e-5)
  near(p.rz*p.rz+p.fz*p.fz+p.uz*p.uz,1,1e-5)
  near(p.rz,2*(p.qx*p.qz-p.qw*p.qy),1e-5)
  near(p.fz,2*(p.qy*p.qz+p.qw*p.qx),1e-5)
  assert(abs(p.vx)+abs(p.vy)+abs(p.vz)<140)
end
local function settle(p,dt)
  for i=1,math.ceil(1/dt) do
    E.step(p,dt,p.hover,0,0,0)
    if p.uz>cos(rad(1)) then return dt*i end
  end
  error("ANGLE did not level")
end
math.randomseed(7208)
for _,who in ipairs{false,true} do
  local p=init(who)
  run(p,p.hover,0,0,0,.01,100)
  near(p.z,100,.001)
  run(p,0,0,0,0,.01,10)
  assert(p.z<99.5 and p.vz< -2,"unexpected altitude hold")
  -- The tilt command is independent of heading. Yaw rotates the bank
  -- with the aircraft and full diagonal input is limited to one cone.
  for _,a in ipairs{{1,0},{-1,0},{0,1},{0,-1},{.5,0},{-.3,.4},{1,1},{-1,-1}} do
    local r,e=a[1],a[2]
    local x,y,z=target(r,e)
    p=init(who,1.36)
    local rx,ry,fx,fy=p.rx,p.ry,p.fx,p.fy
    run(p,p.hover,r,e,0,.01,20)
    near(p.rz,x,.0001) near(p.fz,y,.0001) near(p.uz,z,.0001)
    assert(p.vx*(rx*r+fx*e)+p.vy*(ry*r+fy*e)>0)
    assert(p.z<100,"tilt must not auto-compensate thrust")
    run(p,p.hover,r,e,.8,.01,15)
    near(p.rz,x,.0001) near(p.fz,y,.0001) near(p.uz,z,.0001)
    assert(p.wz< -3)
    check(p)
  end
  -- Mid-air mode changes retain momentum, motor speed and attitude.
  p=init(who)
  run(p,p.hover,0,1,0,.01,20)
  local vx=p.vy
  local from45=settle(p,.01)
  assert(from45<.30 and p.vy>vx*.70,"no hidden brakes")
  p=init(who)
  run(p,p.hover,.6,0,0,.01,20)
  local bank=p.rz
  p.angle=false
  run(p,p.hover,0,0,0,.01,20)
  near(p.rz,bank,.0001)
  p.angle=true
  run(p,p.hover,0,0,0,.01,20)
  near(p.uz,1,.0001)
  -- Exact antipode with zero initial rates cannot become a dead spot.
  p=init(who)
  p.qw,p.qx,p.fy,p.uz=0,1,-1,-1
  local inverted=settle(p,.01)
  assert(inverted<.75)
  -- Roll, pitch and yaw simultaneously in Acro, then throw the switch.
  -- Include the game's longest catch-up frame, 3 sweeps of 3 substeps.
  local worst=1
  local function axis() return 2*math.random()-1 end
  for j=1,240 do
    p=init(who)
    p.angle=false
    E.integrate(p,.01,.3,axis(),axis(),axis(),math.random(1,145))
    p.angle=true
    local r,e,y=axis(),axis(),axis()
    if j%3==0 then y=1 end
    if j%5==0 then r,e=0,0 end
    local tx,ty,tz=target(r,e)
    local dt=(j%2==0 and .24/9 or .01)
    for i=1,math.ceil(1.2/(3*dt)) do
      E.integrate(p,dt,p.hover,r,e,y,3)
      check(p)
    end
    local dot=tx*p.rz+ty*p.fz+tz*p.uz
    worst=math.min(worst,dot)
    assert(dot>cos(rad(.1)),"ANGLE failed to acquire target from Acro")
  end
  print(who and "Whoop" or "Sport","45deg to 1deg",from45,
        "inverted to 1deg",inverted,"worst alignment cosine",worst)
end
print("PASS")
