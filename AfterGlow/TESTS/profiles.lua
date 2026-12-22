-- From COPY/: lua ../AfterGlow/TESTS/profiles.lua
-- For a reference comparison set V03_PATH to v0.3's physics.lua.
local engine=dofile('WIDGETS/GlowFly/physics.lua')
local function test(e,whoop,name)
  local function hover()
    local p={classic=whoop}
    e.reset(p,0,0,10,0)
    p.motor=p.hoverRPM
    assert(p.hover==(whoop and .32 or .24))
    for _=1,100 do e.integrate(p,.01,p.hover,0,0,0,5) end
    assert(math.abs(p.z-10)<1e-5 and math.abs(p.vz)<1e-5)
    return p
  end
  local p=hover()
  local function climb(command)
    local a=hover()
    e.integrate(a,.01,command,0,0,0,5)
    return a.vz
  end
  local burst=climb(1)
  local mid=climb(p.hover+.12)
  e.integrate(p,.01,.5,1,0,0,5)
  local roll=-math.deg(math.asin(p.rz))
  p=hover()
  p.vy=12
  for _=1,20 do e.integrate(p,.01,p.hover,0,0,0,5) end
  local glide=p.vy
  p=hover()
  for _=1,200 do e.integrate(p,.01,1,0,0,0,5) end
  local up=p.vz
  -- Find the full-throttle steady *horizontal* solution of this model.
  -- Trim pitch to balance both gravity and drag. Verify using time steps.
  local function steady(theta)
    local q=hover()
    local s,c=math.sin(theta),math.cos(theta)
    q.qw,q.qx=math.cos(.5*theta),-math.sin(.5*theta)
    q.fy,q.fz,q.uy,q.uz=c,-s,s,c
    q.motor=1
    for _=1,500 do e.integrate(q,.01,1,0,0,0,5) end
    return q
  end
  local a,b=0,.5*math.pi
  for _=1,22 do
    local angle=(a+b)*.5
    if steady(angle).vz>0 then a=angle else b=angle end
  end
  local steadyPlane=steady((a+b)*.5)
  local speed=steadyPlane.vy
  assert(math.abs(steadyPlane.vz)<.001)
  e.integrate(steadyPlane,.01,1,0,0,0,5)
  assert(math.abs(steadyPlane.vy-speed)<.0005)
  -- Ground contact API must hand pre-impact velocity to the crash solver.
  p=hover()
  p.z=.17
  p.vz=-5
  assert(e.integrate(p,.01,.4,0,0,0,5,1)==1)
  assert(p.z==.15 and p.vz< -4)
  p=hover()
  p.z=.15
  assert(e.integrate(p,.01,0,0,0,0,5,2)==2 and p.z==.15)
  local count=0
  local function tick() count=count+1 end
  debug.sethook(tick,'',1)
  for _=1,100 do e.integrate(p,.01,.4,.2,.2,.2,5) end
  debug.sethook()
  print(name,'thrust:weight',1+(whoop and 1.33 or 1.29)*(1/p.hoverRPM^2-1),'50ms roll deg',roll,
    '50ms +12pp m/s',mid,'50ms full m/s',burst,'glide after 1s m/s',glide,
    'vertical max m/s',up,'level max km/h',3.6*speed,'VM per 50ms',count/100)
  return {roll=roll,mid=mid,burst=burst,glide=glide,up=up,speed=speed}
end
local sport=test(engine,false,'Sport')
local whoop=test(engine,true,'Whoop')
assert(sport.speed>whoop.speed*1.5)
assert(sport.up>whoop.up*1.5)
assert(whoop.glide<sport.glide*.8)
assert(whoop.roll>sport.roll*1.05)
assert(sport.roll>24 and sport.roll<25)
assert(sport.burst>1.9)
local ref=os.getenv('V03_PATH')
if ref then
  local old=test(dofile(ref),false,'v0.3 Sport')
  assert(math.abs(old.roll-sport.roll)<.001)
  assert(sport.burst>old.burst*1.3 and sport.mid>old.mid*1.15)
end
print('PASS')
