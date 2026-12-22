-- Run with "texlua ../AfterGlow/TESTS/freestyle.lua ." at the extracted COPY/.
-- Optional second directory is a reference 1.11 COPY folder.
-- No radio, RF calls, timers or display required. All values are synthetic.
local function engine(dir)
  return assert(loadfile(dir.."/WIDGETS/GlowFly/physics.lua"))()
end
local E=engine(arg[1] or ".")
local previous=arg[2] and engine(arg[2])
local checks=0
local function check(value,label)
  checks=checks+1
  assert(value,label)
end
local function close(x,y,tol,label)
  check(math.abs(x-y)<=tol,label.." got "..x..", expected "..y)
end
local function fresh(e,micro,speed)
  local p={classic=micro}
  e.reset(p,0,0,50,0)
  p.fall=160
  p.motor=p.hoverRPM
  e.step(p,.01,p.hover,0,0,0)
  p.vy=speed or 0
  return p
end
-- Time to reach the apex and height gained from a short throttle pop.
local function pop(e,micro)
  local p=fresh(e,micro)
  e.integrate(p,.01,.65,0,0,0,15)
  local z=p.z
  for i=1,200 do
    e.step(p,.01,0,0,0,0)
    if p.vz<=0 then return i*.01,p.z-z end
  end
  error("no apex")
end
local function sample(e,micro,t,n,speed)
  local p=fresh(e,micro,speed)
  e.integrate(p,.01,t,0,0,0,n)
  return p
end
local function measures(e,micro)
  local h=micro and .32 or .24
  local drop=50-sample(e,micro,0,100).z
  local fast=50-sample(e,micro,0,100,15).z
  local mid=sample(e,micro,.5,10).vz
  local punch=sample(e,micro,1,5).vz
  local air,rise=pop(e,micro)
  local m={h=h,drop=drop,fast=fast,mid=mid,punch=punch,air=air,rise=rise}
  print(("  hover %.0f%% | 1s cut drop from 0 / 15 m/s %.3f / %.3f m"):format(h*100,drop,fast))
  print(("  100ms 50%% / 50ms full climb rate %.3f / %.3f m/s"):format(mid,punch))
  print(("  150ms 65%% pop | after cut %.2f s to apex, %.3f m more climb"):format(air,rise))
  print("  Level, trim throttle: start m/s | 1 s travel m | final m/s")
  for _,v in ipairs({1,3,5,10,15,25}) do
    local p=sample(e,micro,h,100,v)
    m[v]=p
    print(("  %4d | %6.3f | %6.3f"):format(v,p.y,p.vy))
  end
  return m
end
for _,micro in ipairs({false,true}) do
  print(micro and "Whoop" or "Sport")
  if previous then print("  1.11") end
  local old=previous and measures(previous,micro)
  print("  1.12")
  local m=measures(E,micro)
  if old then
    check(m.air<old.air and m.rise<old.rise,"shorter climb after cut")
    close(m.drop,old.drop,1e-7,"matched FALL drop")
    close(m.fast,old.fast,1e-7,"matched FALL moving drop")
    close(m.mid,old.mid,1e-7,"50% response")
    close(m.punch,old.punch,1e-7,"100% response")
    for _,v in ipairs({1,3,5,10,15,25}) do
      close(m[v].y,old[v].y,1e-7,"trim glide")
    end
  end
end

-- Same state for each replay. Above trim, 1.12 must be exactly 1.11.
local function runDrop(e,micro,fall,horiz,t,duration,step)
  local p=fresh(e,micro,horiz)
  p.fall=fall
  local elapsed=0
  for j=1,math.floor(duration/step+.5) do
    e.step(p,step,t,0,0,0)
    elapsed=elapsed+step
  end
  return 50-p.z,p.y,-p.vz,p
end
local function dropTime(e,micro,fall,v,meters)
  local p=fresh(e,micro,v)
  p.fall=fall
  for i=1,500 do
    local z=p.z
    e.step(p,.01,0,0,0,0)
    if p.z<=50-meters then return .01*(i-1+(z-50+meters)/(z-p.z)) end
  end
  error("no crossing")
end
for _,micro in ipairs({false,true}) do
  local tag=micro and "Whoop" or "Sport"
  local trim=micro and .32 or .24
  local base=previous or E
  print(tag.." | FALL 0 / 100 | throttle cut | fall m after 0.5 s and 1 s, travel m after 1 s, time to drop 10 m")
  local lastGain=math.huge
  for _,v in ipairs({0,3,7,15,25}) do
    local old,oy=runDrop(base,micro,0,v,0,1,.01)
    local now,ny=runDrop(E,micro,100,v,0,1,.01)
    local a,b=runDrop(base,micro,0,v,0,.5,.01),runDrop(E,micro,100,v,0,.5,.01)
    local t0,t1=dropTime(base,micro,0,v,10),dropTime(E,micro,100,v,10)
    print((" %2d m/s | %.3f / %.3f | %.3f / %.3f | %.3f / %.3f | %.3f / %.3f"):format(v,a,b,old,now,oy,ny,t0,t1))
    check(now>old and now-old<lastGain and t1<t0,"speed-dependent descent")
    lastGain=now-old
    if v==0 then check(now/old>1.5 and b/a>1.5,"prompt response") end
    if v>=15 then check(ny>oy*.985 and now<old*1.35,"carry through a cut") end
    for _,t in ipairs({0,.05,.10,trim*.75,trim,trim+.05,.65}) do
      local ref,rx=runDrop(base,micro,0,v,t,1,.01)
      local d0,x0=runDrop(E,micro,0,v,t,1,.01)
      close(d0,ref,1e-7,"legacy drop")
      close(x0,rx,1e-7,"legacy travel")
      local prior=d0
      for f=10,160,10 do
        local d,x=runDrop(E,micro,f,v,t,1,.01)
        if t<trim then check(d>prior,"trim monotonic")
        else close(d,ref,1e-7,"no extra pull above trim") close(x,rx,1e-7,"powered carry") end
        prior=d
      end
    end
    for _,f in ipairs({0,100,160}) do
      local df=runDrop(E,micro,f,v,0,.8,.01)
      for _,h in ipairs({.02,.08/3}) do
        local d=runDrop(E,micro,f,v,0,.8,h)
        close(d,df,.05,"descent step sizes")
      end
      local _,_,_,falling=runDrop(E,micro,f,v,0,1,.01)
      local recovered={}
      for k,val in pairs(falling) do recovered[k]=val end
      recovered.fall=0
      E.integrate(falling,.01,.85,0,0,0,60)
      E.integrate(recovered,.01,.85,0,0,0,60)
      close(falling.vz,recovered.vz,1e-7,"cancel on recovery")
      check(falling.vz>0,"recover from sink")
    end
  end
  print(tag.." | FALL | drop after 1 s from level hover at 0%, 10% and trim")
  for _,f in ipairs({0,60,80,100,120,160}) do
    local a,b,c=runDrop(E,micro,f,0,0,1,.01),runDrop(E,micro,f,0,.1,1,.01),runDrop(E,micro,f,0,trim,1,.01)
    print((" %3d | %.3f / %.3f / %.3f"):format(f,a,b,c))
    check(a>b and b>c and math.abs(c)<1e-6,"throttle release curve")
  end
end

-- 10 ms resolution, first nonpositive climb sample. Keep the profile
-- unchanged across versions, including FALL 160 in both.
local function punchTest(e,micro,cut,t,n,v,release)
  local p=fresh(e,micro,v)
  p.fall,p.cut=160,cut
  e.integrate(p,.01,t,0,0,0,n)
  local start,dist,velocity=p.z,p.y,p.vz
  local apex,rise,travel
  for i=1,400 do
    e.step(p,.01,release or 0,0,0,0)
    if not apex and p.vz<=0 then apex,rise=i*.01,p.z-start end
    if i==100 then travel=p.y-dist end
    if i>=100 and apex then return apex,rise,travel,velocity end
  end
  error("missing apex")
end
for _,micro in ipairs({false,true}) do
  local ref=previous or E
  print((micro and "Whoop" or "Sport").." | FALL 160 | CUT 0 vs 100 | seconds to apex, rise m, 1 s horizontal travel m")
  for _,v in ipairs({0,15}) do
    for _,t in ipairs({.50,.65,1}) do
      local a,b,c,d=punchTest(ref,micro,0,t,15,v)
      local x,y,z,w=punchTest(E,micro,100,t,15,v)
      print((" %2d m/s  %3d%% 150 ms | %.2f / %.2f | %.3f / %.3f | %.3f / %.3f"):format(v,t*100,a,x,b,y,c,z))
      close(w,d,1e-7,"same speed on release")
      check(x<a and y<b and y>0,"less overshoot")
      if v>0 then check(z>c*.97 and z<c*1.03,"horizontal travel") end
      if t==.65 and v==0 and not micro then check(x<.32 and y<.85,"prompt Sport turnover") end
      for _,off in ipairs({0,.1}) do
        local time,height=punchTest(ref,micro,0,t,15,v,off)
        for k=0,160,10 do
          local at,h=punchTest(E,micro,k,t,15,v,off)
          if k==0 then
            close(at,time,1e-7,"legacy apex")
            close(h,height,1e-7,"legacy rise")
          else check(at<=time and h<height,"CUT ordering") end
          time,height=at,h
        end
      end
    end
  end
  for _,k in ipairs({0,60,80,100,120,160}) do
    local at,h=punchTest(E,micro,k,.65,15,0)
    print((" CUT %3d 65%% 150 ms | %.2f s | %.3f m"):format(k,at,h))
  end
  for _,speed in ipairs({0,15}) do
    for _,fall in ipairs({0,100,160}) do
      local a,b,c=runDrop(ref,micro,fall,speed,0,1,.01)
      local x,y,z=runDrop(E,micro,fall,speed,0,1,.01)
      close(a,x,1e-7,"same drop at matched FALL")
      close(b,y,1e-7,"same coast at matched FALL")
      close(c,z,1e-7,"same descent speed")
    end
    for _,start in ipairs({-6,0,4,16}) do
      local p=fresh(E,micro,speed)
      p.vz=start
      local q={}
      for k,v in pairs(p) do q[k]=v end
      p.cut,q.cut=0,160
      E.integrate(p,.01,0,0,0,0,10)
      E.integrate(q,.01,0,0,0,0,10)
      if start<=0 then close(p.vz,q.vz,1e-7,"no CUT below apex")
      else check(p.vz>q.vz,"rise braking") end
      for k,v in pairs(q) do p[k]=v end
      p.cut=0
      for _,t in ipairs({p.hover,.6,1}) do
        E.integrate(p,.01,t,0,0,0,10)
        E.integrate(q,.01,t,0,0,0,10)
        close(p.vz,q.vz,1e-7,"no CUT on catch")
        close(p.motor,q.motor,1e-7,"same RPM on catch")
      end
    end
  end
end

local function checkBasis(p)
  local function norm(x,y,z) return x*x+y*y+z*z end
  close(norm(p.qx,p.qy,p.qz)+p.qw*p.qw,1,1e-6,"rotation")
  close(norm(p.rx,p.ry,p.rz),1,1e-6,"right")
  close(norm(p.fx,p.fy,p.fz),1,1e-6,"forward")
  close(norm(p.ux,p.uy,p.uz),1,1e-6,"up")
  close(p.rx*p.fx+p.ry*p.fy+p.rz*p.fz,0,1e-6,"orthogonal")
  check(p.motor>=.09-1e-8 and p.motor<=1+1e-8,"rotor bounds")
  check(math.abs(p.vz)<150 and math.abs(p.vx)<150 and math.abs(p.vy)<150,"bounded speed")
end
-- Timing choices match the shortest to longest steps used in GlowFly.
local periods={.01,.02,.08/3}
for _,micro in ipairs({false,true}) do
  local trim=micro and .32 or .24
  local q=fresh(E,micro)
  close(q.hover,trim,1e-9,"trim")
  local m=sample(E,micro,trim,1000)
  close(m.z,50,1e-6,"hover height")
  close(m.vz,0,1e-6,"hover speed")
  local last=-math.huge
  for i=0,100 do
    local a=sample(E,micro,i/100,10).vz
    check(a>last,"monotonic collective")
    last=a
  end
  -- Check the lower and upper slopes meet around hover.
  for _,t in ipairs({trim-.0001,trim+.0001}) do
    local a=sample(E,micro,t,5).vz
    local b=sample(E,micro,2*trim-t,5).vz
    check(math.abs(a+b)<.01*math.abs(a),"throttle knee")
  end
  -- Check deceleration is monotonic without exceeding normal drift at high speed.
  local prior=0
  for i=1,160 do
    local v=i/5
    local a=sample(E,micro,trim,1,v)
    local brake=v-a.vy
    check(brake>prior and a.vy>0,"coasting curve")
    prior=brake
    close(a.vz,0,1e-6,"coasting altitude")
  end
  local low,high=sample(E,micro,trim,100,3),sample(E,micro,trim,100,15)
  check(low.y<2 and low.vy>0 and low.vy<1.1,"slow glide")
  check(high.y>(micro and 9 or 12) and high.vy/15>low.vy/3,"fast glide")
  local backwards=sample(E,micro,trim,100,-3)
  close(backwards.y,-low.y,1e-6,"backward glide")
  local cut=sample(E,micro,0,100)
  check(cut.z>41 and cut.z<42,"drop at idle from trim")
  check(cut.vz< -12 and cut.vz> -18,"FALL 160 sink")
  local air,rise=pop(E,micro)
  check(air>(micro and .14 or .25) and rise>(micro and .19 or .65),"rise retained")
  check(sample(E,micro,1,5).vz>(micro and 1.4 or 2.7),"punch")
  for _,dt in ipairs(periods) do
    for _,angle in ipairs({false,true}) do
      local p={classic=micro,angle=angle}
      E.reset(p,0,0,.15,0)
      check(not E.integrate(p,dt,0,0,0,0,20,1),"idle strike")
      close(p.z,.15,1e-8,"on floor")
      check(E.integrate(p,dt,0,0,0,0,1,2)==2,"floor code")
      E.integrate(p,dt,trim+.15,0,0,0,math.floor(.4/dt+.5),1)
      check(p.z>.48 and p.vz>1,"launch")
      local rest=fresh(E,micro)
      rest.z,rest.vz=.154,-5
      check(E.integrate(rest,dt,0,0,0,0,1,1)==1,"hard strike")
      -- Compare batched and per-step results, including inversions and a
      -- second launch. ANGLE must recover after releasing the sticks.
      local batch=fresh(E,micro)
      local single=fresh(E,micro)
      batch.angle,single.angle=angle,angle
      local old
      if previous then old=fresh(previous,micro) old.angle=angle end
      for _,leg in ipairs({
        {.32,.65,0,0,0},{.27,0,0,1,0},{.12,.08,0,0,0},
        {.27,0,0,1,0},{.16,.75,0,0,0},{.16,.18,-1,0,.6},
        {.19,.3,.1,0,1},{.17,.1,1,0,0},{.32,trim,0,0,0}
      }) do
        local n=math.floor(leg[1]/dt+.5)
        E.integrate(batch,dt,leg[2],leg[3],leg[4],leg[5],n)
        for j=1,n do E.step(single,dt,leg[2],leg[3],leg[4],leg[5]) end
        if old then
          previous.integrate(old,dt,leg[2],leg[3],leg[4],leg[5],n)
          for _,k in ipairs({"qw","qx","qy","qz","wx","wy","wz"}) do
            close(batch[k],old[k],1e-6,"unchanged rates "..k)
          end
        end
        checkBasis(batch)
        for _,k in ipairs({"x","y","z","vx","vy","vz","ux","uy","uz","motor"}) do
          close(batch[k],single[k],1e-6,"batched state "..k)
        end
        if not angle and leg[1]==.12 then check(batch.uz<-.95,"AIR inversion") end
      end
      if angle then check(batch.uz>.99,"ANGLE level") end
      -- Repeat a zero-to-full square wave with off-axis rates. Includes
      -- mixed-axis saturation, repeated power cuts and shock recovery.
      batch.shock=.2
      for j=1,400 do
        E.step(batch,dt,j%16<8 and 0 or 1,math.sin(j*.03),math.cos(j*.07),math.sin(j*.13))
        checkBasis(batch)
      end
      check(not batch.shock,"shock recovery")
    end
  end
end

local function response(micro,t,boost,dt,n,power)
  local p=fresh(E,micro)
  p.boost,p.power=boost,power
  E.integrate(p,dt or .01,t,0,0,0,n or 10)
  return p
end
for _,micro in ipairs({false,true}) do
  print((micro and "Whoop" or "Sport").." trim to step, 100 ms, vertical m/s | 1.11 | Boost 0 / 10 / 20 | 10 at 20 ms")
  for _,t in ipairs({.35,.40,.50,.65,1}) do
    local off=response(micro,t,0)
    local normal=response(micro,t)
    local high=response(micro,t,20)
    local half=response(micro,t,10,.02,5)
    local was=previous and ("%.3f"):format(sample(previous,micro,t,10).vz) or "n/a"
    print(("  %.0f%% | %s | %.3f / %.3f / %.3f | %.3f"):format(t*100,was,off.vz,normal.vz,high.vz,half.vz))
    if t==1 or (micro and t==.35) then
      close(high.vz,off.vz,1e-7,"trim band or saturation")
    else check(off.vz<normal.vz and normal.vz<high.vz,"boost order") end
    close(half.vz,normal.vz,.007*normal.vz,"20ms response")
    local slow=response(micro,t,10,.08/3,6)
    local fine=response(micro,t,10,.01,16)
    close(slow.vz,fine.vz,.01*fine.vz,"slow frame response")
    close(slow.boostGap,fine.boostGap,1e-5,"high-pass timing")
  end
  for _,power in ipairs({70,100,130}) do
    local steady=fresh(E,micro)
    steady.power=power
    E.integrate(steady,.01,steady.hover,0,0,0,100)
    close(steady.vz,0,1e-8,"power trim")
    local full,base=fresh(E,micro),fresh(E,micro)
    full.motor,base.motor,full.power=1,1,power
    E.step(full,.01,1,0,0,0)
    E.step(base,.01,1,0,0,0)
    close(full.vz/base.vz,power*.01,1e-7,"full excess power")
    local last=-math.huge
    for i=0,100 do
      local p=response(micro,i*.01,20,.01,10,power)
      check(p.vz>last,"monotonic step with boost")
      checkBasis(p)
      last=p.vz
    end
  end
  local g0,g1,g2=fresh(E,micro,3),fresh(E,micro,3),fresh(E,micro,3)
  g0.grip,g2.grip=0,160
  for _,p in ipairs({g0,g1,g2}) do E.integrate(p,.01,p.hover,0,0,0,100) end
  check(g0.y>g1.y and g1.y>g2.y,"grip")
  if previous then
    local ref=fresh(previous,micro,3)
    ref.grip=0
    previous.integrate(ref,.01,ref.hover,0,0,0,100)
    close(g0.y,ref.y,1e-6,"zero grip")
  end
  for _,value in ipairs({400,680,1000}) do
    local p=fresh(E,micro)
    p.maxRate=value
    E.integrate(p,.01,p.hover,1,1,1,60)
    close(p.wy,math.rad(value),1e-6,"roll limit")
    close(p.wx,-math.rad(value),1e-6,"pitch limit")
    close(p.wz,-math.rad(540),1e-6,"yaw limit")
    checkBasis(p)
    p=fresh(E,micro)
    p.maxRate=value
    E.integrate(p,.01,p.hover,.00001,.00001,.00001,60)
    close(p.wy/.00001,math.rad(140),.0002,"center")
    close(-p.wz/.00001,math.rad(120),.0002,"yaw center")
  end

  -- First sample, reset, rearm, fine corrections, steady hold, release.
  local a,b={classic=micro,boost=0},{classic=micro,boost=20}
  for _,p in ipairs({a,b}) do
    E.reset(p,0,0,.15)
    E.integrate(p,.01,.60,0,0,0,8,1)
  end
  close(a.motor,b.motor,1e-8,"first-sample spike")
  for _,p in ipairs({a,b}) do
    E.integrate(p,.01,.60,0,0,0,100)
    E.integrate(p,.01,.61,0,0,0,5)
  end
  close(a.motor,b.motor,1e-8,"fine adjustment")
  E.step(b,.01,.85,0,0,0)
  check(b.boostGap>0,"rapid throttle rise")
  E.reset(b,0,0,.15)
  check(b.boostCmd==nil and b.boostGap==0,"clear filter on reset")
  E.integrate(b,.01,0,0,0,0,10,1)
  E.integrate(b,.01,b.hover+.01,0,0,0,12,1)
  check(b.boostGap==0,"crossing trim")
  E.integrate(b,.01,.65,0,0,0,120)
  check(b.boostGap==0,"steady command")
  for _,t in ipairs({0,.50}) do
    local p=response(micro,.65,20,.01,4)
    local control={}
    for k,v in pairs(p) do control[k]=v end
    control.boost=0
    E.integrate(p,.01,t,0,0,0,3)
    E.integrate(control,.01,t,0,0,0,3)
    close(p.motor,control.motor,1e-8,"release rotor response")
    close(p.vz,control.vz,1e-8,"release impulse")
    check(p.boostGap==0,"clear on decrease")
  end
  local p=response(micro,.65,20,.01,4)
  p.boostCmd,p.motor=nil,.09
  E.integrate(p,.01,.85,0,0,0,3)
  check(p.boostGap==0,"rearm")
end
print(("PASS %d assertions. Sport and Whoop, AIR and ANGLE, tuning, transients, slow frames, floor and recovery."):format(checks))
