-- Desktop only. Run from the COPY/ with Lua 5.3/5.4:
--   texlua ../AfterGlow/TESTS/widget.lua .
--   texlua ../AfterGlow/TESTS/widget.lua . --profile
-- The optional VM counts are relative comparisons, not radio timings.
local base=(arg[1] or "."):gsub("/+$","").."/WIDGETS/GlowFly/"
local card="/WIDGETS/GlowFly/"
local now,modelName,internal,external,signal,tones,leds,sound,draws,checks,frames,loaded
local axis,sw,seen
local function check(ok,why)
  if not ok then error("frame "..frames.." / "..why,2) end
  checks=checks+1
end
local function safe()
  return modelName=="ARCADE" and internal==0 and external==0 and signal==0
end
local function primitive(...)
  draws=draws+1
  for i=1,select("#",...) do
    local n=select(i,...)
    assert(type(n)=="number" and n==n and math.abs(n)<1e12,"invalid LCD argument")
  end
end
local lamp={}
local names={"thr","ail","ele","rud"}
local env=setmetatable({
  SMLSIZE=0,VALUE=1,BOOL=2,SWITCH=3,SOURCE=4,LED_STRIP_LENGTH=7,BLING_LED_STRIP_LENGTH=1,
  model={
    getInfo=function() return {name=modelName} end,
    getModule=function(i)
      assert(i==0 or i==1)
      local t=external
      if i==0 then t=internal end
      if t~=nil then return {Type=t} end
    end
  },
  getFieldInfo=function(key)
    for i,name in ipairs(names) do if key==name then return {id=i} end end
  end,
  getValue=function(k) return axis[names[k] or k] end,
  getSwitchValue=function(k) return sw[k] or false end,
  getRSSI=function() return signal end,
  getTime=function() return now end,
  getVersion=function() return "2.12","V12 MAX" end,
  playTone=function(hz,len)
    sound=len>0
    if sound then
      assert(safe() and hz>0,"unexpected motor sound")
      tones=tones+1
    end
  end,
  setRGBLedColor=function(i,r,g,b)
    assert(i>=0 and i<=6 and math.min(r,g,b)>=0 and math.max(r,g,b)<=255)
    lamp[i]=r+g+b
    return true
  end,
  applyRGBLedColors=function() leds=leds+1 end,
  lcd={
    RGB=function(r,g,b) return r*65536+g*256+b end,
    drawFilledTriangle=primitive,drawFilledRectangle=primitive,
    drawLineWithClipping=primitive,drawFilledCircle=primitive,
    drawText=function(x,y,s,c) primitive(x,y,c) seen[s]=true end
  }
},{__index=_G})
env._G=env
env.loadScript=function(path,mode)
  assert(safe() and path:sub(1,#card)==card,"load outside ARCADE")
  loaded=loaded+1
  return assert(loadfile(base..path:sub(#card+1),mode or "t",env))
end
local widget=assert(loadfile(base.."main.lua","t",env))()
-- Synthetic logical controls. The shipping widget has no switch presets.
local mock={Arm=41,Angle=42,CrashFlip=43,Pause=44,Next=45,Prev=46,Tune=47,FPS=48,Reset=49}
local function defaults()
  local opts={}
  for _,s in ipairs(widget.options) do
    assert(s[3]==0,"unexpected community default "..s[1])
    opts[s[1]]=mock[s[1]] or s[3]
  end
  return opts
end
assert(widget.name=="GlowFly")
now,frames,checks,tones,leds,draws,loaded=0,0,0,0,0,0,0
local w
local function create(opts)
  modelName,internal,external,signal="ARCADE",0,0,0
  axis,sw,seen={thr=-1024,ail=0,ele=0,rud=0},{},{}
  w=widget.create({x=0,y=0,w=320,h=240},opts or defaults())
end
local function step(dt)
  local old=draws
  now=now+(dt or 5)
  frames=frames+1
  seen={}
  widget.refresh(w,0)
  check(draws>old,"blank display")
  if w.p.z then
    local p=w.p
    local q=p.qw^2+p.qx^2+p.qy^2+p.qz^2
    check(math.abs(q-1)<.0001 and p.z>=.1499 and math.abs(p.x)+math.abs(p.y)+p.z<1e6,"bad pose")
  end
end
local function wait(n) for i=1,n do step() end end
local function boot()
  for i=1,24 do step() if w.p.z then return end end
  error("widget did not start")
end
local function tap(key) sw[key]=true step() sw[key]=false step() end
local function arm()
  sw[mock.Arm]=false axis.thr=-1024 axis.ail=0 axis.ele=0
  wait(4)
  sw[mock.Arm]=true step()
  check(w.arm==1,"ARM rejected")
end
local function fly()
  arm()
  axis.thr=320 wait(3)
  check(w.state==2 and w.p.z>.18 and w.p.vz>0,"did not launch")
end
local function blocked()
  local before=loaded
  step()
  check(w.last<0 and not sound and loaded==before,"guard did not stop simulation")
  for i,v in pairs(lamp) do check(v==0,"lit key on blocked model") end
end
create()
modelName="OTHER" blocked()
modelName="ARCADE" internal=1 blocked()
internal=0 external=1 blocked()
external=0 signal=42 blocked()
signal=0 external=nil blocked()
external=0 internal=nil blocked()
check(loaded==0,"assets loaded before eligibility")
internal=0
sw[mock.Arm],sw[mock.Next]=true,true
boot() wait(6)
check(w.arm==0 and w.pad==1,"held ARM or NEXT acted during boot")
sw[mock.Next]=false
fly()
check(sound and tones>0 and leds>0,"no motor or LEDs")
for _,mode in ipairs({"model","internal","external","link","background","delay","missing"}) do
  if mode=="background" then
    widget.background(w)
    check(w.last<0 and not sound,"background did not stop audio")
  elseif mode=="delay" then
    step(25)
  elseif mode=="missing" then
    axis.rud=nil step()
    check(w.last<0 and not sound,"missing stick still active")
    axis.rud=0
  else
    if mode=="model" then modelName="SIM"
    elseif mode=="internal" then internal=1
    elseif mode=="external" then external=1
    else signal=91 end
    blocked()
    internal,external,signal,modelName=0,0,0,"ARCADE"
  end
  axis.thr=-1024 wait(6)
  check(w.arm==0 and not sound and w.state<2,"held ARM resumed after "..mode)
  fly()
end
print("PASS ARCADE, RF, link, cold start, focus, time and stick guards")
create() boot()
sw[mock.Arm]=true step()
check(w.arm==0 and w.blocked=="WAIT","low dwell bypassed")
sw[mock.Arm]=false axis.thr=0 step() sw[mock.Arm]=true step()
check(w.arm==0 and w.blocked=="THR HIGH","throttle bypass")
axis.thr=-1024 wait(5)
check(w.arm==0,"automatic ARM after lowering throttle")
sw[mock.Arm]=false axis.ail=700 step() sw[mock.Arm]=true step()
check(w.arm==0 and w.blocked=="STICKS","stick guard bypass")
fly()
tap(mock.Reset)
check(w.arm==0 and w.resetReady and not sound,"manual reset")
axis.thr=-1024 step(14)
check(w.arm==0,"manual reset settled before 150 ms")
axis.ele=-320 step()
check(w.arm==0,"manual reset ignored pitch")
axis.ele=0 step()
check(w.arm==1,"manual reset did not resume")
axis.thr=280 step()
check(seen.AIR and w.state==2,"missing AIR")
sw[mock.Angle]=true step()
check(w.p.angle and seen.ANGLE,"missing ANGLE")
sw[mock.Angle]=false sw[mock.CrashFlip]=true step()
check(w.arm==1 and w.p.angle and seen["FLIP LOCKED"],"flight selected turtle")
sw[mock.CrashFlip]=false step()
check(not w.p.angle and w.arm==1,"AIR return")
tap(mock.Pause)
local z,elapsed=w.p.z,w.elapsed
check(w.paused and seen.PAUSED and not sound,"pause")
sw[mock.Arm]=false step() sw[mock.Arm]=true step()
check(w.p.z==z and w.elapsed==elapsed,"paused movement")
tap(mock.Pause)
check(not w.paused and w.arm==0 and not sound,"pause change bypass")
local opts=defaults()
opts.Mute,opts.NoLED=1,1
widget.update(w,opts)
local count,sent=tones,leds
step() fly()
check(tones==count and leds==sent,"Mute or NoLED ignored")
tap(mock.Tune)
check(w.p.classic and w.arm==0,"tune change")
fly()
check(seen.WHOOP and tones==count,"Whoop mute or HUD")
sw[mock.FPS]=true wait(22)
check(w.meter and w.rate=="20 FPS","FPS counter")
opts.Arm=mock.Reset widget.update(w,opts) step()
check(w.conflict and w.last<0,"shared lever was accepted")
print("PASS throttle interlocks, reset, AIR/ANGLE, pause, options, lights, sound")
local profile=arg[2]=="--profile"
local amount=0
local function countVM()
  local path=debug.getinfo(2,"S").source
  if path:sub(1,#base+1)=="@"..base then amount=amount+1 end
end
local function measure(dt)
  if not profile then step(dt) return 0 end
  amount=0
  debug.sethook(countVM,"",1)
  step(dt)
  debug.sethook()
  return amount
end
create()
if profile then
  -- Include executed chunk initializers, exclude file parsing, mocks and native calls.
  for i=1,24 do
    local cost=measure()
    print("load frame",i,cost)
    if w.p.z then break end
  end
else boot() end
local pads=w.city.pads
for i=1,#pads do
  local a=pads[i]
  check(w.pad==i and w.arm==0 and w.p.x==a[1] and w.p.y==a[2] and w.p.z==a[3],"pad mismatch")
  check(not w.city.contact(w.p.x,w.p.y,w.p.z,w.p),"spawn overlaps obstacle")
  wait(3)
  local idle=measure()
  arm() axis.thr=80
  local normal=measure()
  check(w.state==2,"launch on "..a[5])
  local slow=measure(24)
  if profile then
    print(string.format("pad %-10s   idle %d   launch 50ms %d   240ms %d",a[5],idle,normal,slow))
  end
  -- Move the camera through each compass quadrant at two heights. The elevated
  -- pose pitches down steeply enough to expose hidden roof and ground faces.
  local worst,bearing,high=0
  for _,height in ipairs({3,17}) do
    for deg=0,315,45 do
      local p=w.p
      local yaw,pitch=math.rad(deg),math.rad(height==3 and 30 or 78)
      w.engine.reset(p,a[1],a[2],height,yaw)
      p.motor=p.hoverRPM
      axis.thr=math.floor(2048*p.hover-1024+.5)
      local c,s=math.cos(pitch*.5),-math.sin(pitch*.5)
      local qw,qz=p.qw,p.qz
      p.qw,p.qx,p.qy,p.qz=c*qw,s*qw,s*qz,c*qz
      c,s=math.cos(pitch),math.sin(pitch)
      p.ux,p.uy,p.uz=s*p.fx,s*p.fy,c
      p.fx,p.fy,p.fz=c*p.fx,c*p.fy,-s
      local vm=measure()
      check(w.arm==1 and w.state==2,"unplanned reset during view sweep")
      if vm>worst then worst,bearing,high=vm,deg,height end
    end
  end
  if profile then print("view sweep, max / heading deg / height m",worst,bearing,high) end
  tap(mock.Next)
  sw[mock.Arm]=false axis.thr=-1024 step()
end
check(w.pad==1,"NEXT wrap")
tap(mock.Prev)
check(w.pad==#pads,"PREV wrap")
tap(mock.Next)
check(w.pad==1,"return to first pad")
print("PASS all "..#pads.." launch pads and switch wrap")
-- Start a normal run, then seed repeatable poses for scoring and collisions.
for _,micro in ipairs({0,1}) do
  local o=defaults()
  o.Whoop=micro
  create(o) boot() fly()
  local p=w.p
  local function pose(x,y,z,vx,vy,vz)
    w.engine.reset(p,x,y,z,0)
    p.vx,p.vy,p.vz,p.motor=vx,vy,vz,p.hoverRPM
    axis.thr=math.floor(2048*p.hover-1024+.5)
  end
  pose(0,-10.35,2.5,0,15,0)
  local gate=measure()
  check(w.lastGate==1 and w.score==1 and w.racing,"Meridian start")
  pose(2,4.65,2.5,0,15,0) step()
  check(w.lastGate==2 and w.score==2 and w.course.path[w.cp][4]==6,"gate 2")
  pose(0,29,8.5,0,0,-15)
  local dive=measure()
  check(w.lastGate==6 and w.score==3 and w.course.path[w.cp][4]==5,"roof dive")
  pose(3.75,-10.7,2.5,0,35,0)
  local hit=measure()
  check(w.hit==now and w.arm==1 and p.y< -10 and w.score==3,"post strike or false gate")
  pose(8,29,8.9,0,0,-18) step()
  check(w.hit==now and p.z>8.4 and w.arm==1 and w.score==3,"solid roof strike")
  pose(0,-21,.75,0,0,-20) step()
  check(w.hit==now and w.arm==1 and w.state==2,"hard ground strike")
  if profile then print("gate / dive / post, Whoop "..micro,gate,dive,hit) end
  -- Seed an inverted landing with a unit roll quaternion.
  pose(0,-21,.15,0,0,0)
  p.qw,p.qx,p.fy,p.uz=0,1,-1,-1
  sw[mock.Arm]=false axis.thr=-1024
  wait(12)
  check(w.arm==0 and w.settled and w.state==3 and p.uz<0,"inverted rest")
  sw[mock.Arm]=true step()
  check(w.arm==0 and w.blocked=="INVERTED","inverted AIR launch")
  sw[mock.Arm]=false step() sw[mock.CrashFlip]=true step() sw[mock.Arm]=true step()
  check(w.arm==2 and seen.TURTLE,"turtle activation")
  axis.ail=1024 step()
  check(not w.settled and p.z>.15,"turtle push")
  axis.ail=0 wait(48)
  check(w.settled and p.uz>.99,"turtle did not recover")
  sw[mock.Arm]=false step() sw[mock.CrashFlip]=false step()
  check(w.arm==0 and not sound,"turtle release")
end
print("PASS both hulls, Meridian gates, roof dive, post/roof/floor collisions and turtle")
-- Replay all Meridian targets geometrically using opening planes and directions.
local function lap()
  local p=w.p
  local seq=w.course.path
  local x,y,z=0,-24,2.6
  w.course.reset(w)
  local t=0
  for i=1,#seq+1 do
    local node=seq[(i-1)%#seq+1]
    local ax,ay,az=x,y,z
    for j=1,40 do
      p.x=ax+(node[1]-ax)*j/40
      p.y=ay+(node[2]-ay)*j/40
      p.z=az+(node[3]-az)*j/40
      check(not w.city.sweep(x,y,z,p.x,p.y,p.z,p.classic),"blocked route "..i)
      local g,f,dir=w.city.pass(x,y,z,p)
      w.course.move(w,x,y,z,p,g,f,dir,t,5)
      x,y,z,t=p.x,p.y,p.z,t+5
    end
  end
  check(w.lap==2 and w.lastTime and w.course.total==25,"Meridian loop")
end
create() boot() lap()
print("PASS Meridian 25 checkpoints (geometry replay)")
-- At the launch pad, tune without touching any model data or arming.
create() boot() wait(4)
tap(mock.Prev)
check(w.pad==9 and w.p.power==100 and w.p.grip==100 and w.p.boost==10
  and w.p.maxRate==680 and not w.p.camCos and w.p.fall==160 and w.p.cut==100,"initial trim")
tap(mock.Pause)
check(w.tuning==1 and seen.POWER and w.arm==0 and not sound,"trim screen")
tap(mock.Next) check(w.p.power==105,"power increase")
tap(mock.Reset) check(w.p.power==100,"power reset")
tap(mock.Tune)
for j=1,12 do tap(mock.Prev) end
check(w.p.grip==0 and w.pad==9 and not w.p.classic,"grip limit")
tap(mock.Tune) tap(mock.Prev) check(w.p.boost==9,"boost")
tap(mock.Tune) tap(mock.Next) check(w.p.maxRate==700,"rate")
tap(mock.Tune) tap(mock.Next)
check(w.p.cam==35 and math.abs(w.p.camSin-math.sin(math.rad(35)))<1e-6,"camera")
tap(mock.Reset) check(not w.p.camCos and w.p.cam==0,"camera reset")
tap(mock.Tune) check(w.tuning==6 and seen.FALL and w.p.fall==160,"fall row")
tap(mock.Next) check(w.p.fall==160 and not w.p.camCos,"fall upper limit")
for j=1,17 do tap(mock.Prev) end
check(w.p.fall==0 and w.p.cut==100,"fall lower limit")
tap(mock.Reset) check(w.p.fall==160 and w.p.boost==9,"fall reset in isolation")
tap(mock.Prev) check(w.p.fall==150,"fall decrease")
tap(mock.Tune) check(w.tuning==7 and seen.CUT and w.p.cut==100,"cut row")
tap(mock.Next) check(w.p.cut==110 and w.p.fall==150,"cut increase")
for j=1,6 do tap(mock.Next) end
check(w.p.cut==160,"cut upper limit")
for j=1,17 do tap(mock.Prev) end
check(w.p.cut==0,"cut lower limit")
tap(mock.Reset) check(w.p.cut==100 and w.p.fall==150,"cut reset in isolation")
tap(mock.Prev) check(w.p.cut==90,"cut decrease")
tap(mock.Tune) check(w.tuning==1,"row wrap")
tap(mock.Pause) check(not w.tuning and w.arm==0,"tuning exit")
tap(mock.Reset) check(w.p.grip==0 and w.p.maxRate==700 and w.p.fall==150 and w.p.cut==90,"trim retained")
tap(mock.Tune) check(w.p.classic and w.p.fall==150 and w.p.cut==90,"Whoop uses shared trims")
tap(mock.Pause)
for j=1,5 do tap(mock.Tune) end
tap(mock.Next) check(w.p.fall==160 and w.p.cut==90 and w.p.classic,"Whoop fall adjustment")
tap(mock.Tune) tap(mock.Next) check(w.p.fall==160 and w.p.cut==100,"Whoop cut adjustment")
sw[mock.CrashFlip]=true step()
check(not w.tuning and w.arm==0 and w.p.fall==160 and w.p.cut==100,"no Flip from tuning")
sw[mock.CrashFlip]=false step()
tap(mock.Tune) check(not w.p.classic and w.p.fall==160 and w.p.cut==100,"Sport uses shared trims")
tap(mock.Pause)
for j=1,6 do tap(mock.Tune) end
sw[mock.Arm]=true wait(8)
check(not w.tuning and w.arm==0,"ARM must not queue")
sw[mock.Arm]=false step()
fly()
tap(mock.Pause)
check(w.paused and not w.tuning,"normal pause after tuning")
create() boot() fly()
local p=w.p
w.engine.reset(p,0,-175.2,3,0)
p.vy,p.motor=14,p.hoverRPM
axis.thr=-532
step()
check(w.lastGate==33 and w.score==1 and seen["DOOR +1"],"ATRIUM door score")
w.engine.reset(p,0,-164,10,0)
p.vz,p.motor=15,p.hoverRPM
step()
check(w.lastGate==43 and w.score==2 and seen["ROOF +1"],"ATRIUM roof score")
print("PASS launch tuning, ARM interlock, flight pause and South Works scoring")
-- Feed the same pilot programs through main.lua with whole ADC counts.
-- Check real arm state, input mapping, collisions and HUD scoring in addition
-- to the floating-point reference physics/sweep tests in lines.lua.
local function startAir(name,p)
  create() boot() tap(mock.Prev) fly()
  local v=w.p
  w.engine.reset(v,p.x,p.y,p.z,0)
  for k,val in pairs(p) do v[k]=val end
  w.score,w.lastGate,w.tag,w.hit=0,0,0,0
end
local function count(x)
  if x==0 then return 0 end
  return (x<0 and -18 or 18)+math.floor(1006*x+.5)
end
local function flyFrame(name,t,e,a,r)
  axis.thr=math.floor(2048*t+.5)-1024
  axis.rud,axis.ail,axis.ele=count(r),count(a),count(e)
  step()
  check(w.arm==1 and w.state==2 and w.hit==0 and w.p.z>.15,name.." ADC replay hit")
end
local function finishAir(name,score,last)
  check(w.score==score and w.lastGate==last,name.." ADC replay score")
end
local harness=setmetatable({arg={arg[1]},print=function() end,
  pilot={start=startAir,move=flyFrame,finish=finishAir}},{__index=_G})
assert(loadfile((arg[1] or ".").."/../AfterGlow/TESTS/lines.lua","t",harness))()
print("PASS 7 stick programs through the widget at integer gimbal resolution")
print("PASS "..frames.." frames, "..checks.." checks")
