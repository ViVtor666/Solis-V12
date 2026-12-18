-- Afterglow 1.00 / Gravity. Start each experiment with stable motor speed
-- and horizontal attitude. All values come from the released integrator.
local E=dofile('WIDGETS/GlowFly/physics.lua')
local abs=math.abs
local function init(who,forward,angle)
  local p={classic=who,angle=angle}
  E.reset(p,0,0,50,0)
  p.vy=forward
  p.motor=p.hoverRPM
  return p
end
local function drop(who,forward,ratio,angle)
  local p=init(who,forward,angle)
  for _=1,20 do E.integrate(p,.01,p.hover*ratio,0,0,0,5) end
  return 50-p.z,-p.vz,p
end
local function near(a,b,eps) assert(abs(a-b)<eps,string.format("%.5f / %.5f",a,b)) end
for _,angle in ipairs({false,true}) do
  local previousSport,previousWhoop=99,99
  for _,speed in ipairs({0,2,4,8,12,15,18}) do
    local sport,vs=drop(false,speed,0,angle)
    local whoop,vw=drop(true,speed,0,angle)
    assert(sport<previousSport and whoop<=previousWhoop)
    previousSport,previousWhoop=sport,whoop
    if speed==0 then near(sport,5.295,.01) near(whoop,6.311,.01) end
    if speed==15 then near(sport,4.044,.01) near(whoop,5.974,.01) end
    local lastS,lastW=99,99
    -- Response below hover must be smooth and strictly monotonic,
    -- even at a partial cut or with little altitude to spare.
    for i=0,99 do
      local s,sv=drop(false,speed,i*.01,angle)
      local w,wv=drop(true,speed,i*.01,angle)
      assert(s>0 and w>s and wv>sv and s<lastS and w<lastW)
      if i>0 then assert(lastS-s<.13 and lastW-w<.14) end
      lastS,lastW=s,w
    end
    for _,who in ipairs({false,true}) do
      local z,v,p=drop(who,speed,1,angle)
      near(z,0,.0005) near(v,0,.0005)
      -- A drop followed by a recovery retains downward momentum.
      z,v,p=drop(who,speed,0,angle)
      local mark=p.z
      E.integrate(p,.01,1,0,0,0,5)
      assert(p.z<mark and p.vz<0 and p.vz> -v)
      local frames=1
      while p.vz<0 and frames<11 do
        E.integrate(p,.01,1,0,0,0,5)
        frames=frames+1
      end
      assert(p.vz>=0 and frames<=8)
      -- Compare a 10ms reference to the slowest adaptive substep.
      local a,b=init(who,speed,angle),init(who,speed,angle)
      for i=1,4 do
        E.integrate(a,.01,0,0,0,0,24)
        E.integrate(b,.24/9,0,0,0,0,9)
      end
      near(a.z,b.z,.055)
      near(a.vz,b.vz,.07)
      if speed==0 or speed==15 then
        print(who and 'Whoop' or 'Sport',angle and 'ANGLE' or 'AIR',speed,'m/s entry, 1s loss',z,'sink',v,'catch frames',frames)
      end
    end
  end
end
-- Compare the two craft at a shared absolute throttle as well.
for i=0,24 do
 local s=drop(false,0,i/24)
 local w=drop(true,0,i/32)
 assert(w>s)
end
-- Terminal rate must remain bounded and not generate forward movement.
for _,who in ipairs({false,true}) do
 local p=init(who,0,false)
 for i=1,300 do E.integrate(p,.01,0,0,0,0,5) end
 near(-p.vz,who and 20.03 or 17.54,.03)
 assert(p.vx==0 and p.vy==0)
end
print('PASS')
