-- Run from COPY/, Lua 5.3 or 5.4. Only the EdgeTX API is mocked.
local root="WIDGETS/GlowFly/"
PLAY_BACKGROUND,PLAY_NOW=32,16
local sim,tones,stops,hz=false,0,0
function getVersion() return "2.12.6",sim and "v12-simu" or "v12" end
function flushAudio() error("never flush radio-wide audio") end
function playFile() error("unexpected SD audio read") end
function playTone(f,len,pause,flags,incr,volume)
  assert(f%1==0 and f>=330 and f<1500)
  assert(flags==PLAY_BACKGROUND+PLAY_NOW and incr==0 and volume==1)
  if len==0 then
    assert(pause==0)
    stops=stops+1
  else
    assert(pause==1 and (sim and len>=9 and len<=79 or not sim and len==169))
    tones=tones+1 hz=f
  end
end
local function total() return tones+stops end
local function sound() return dofile(root.."motor.lua") end
local E=dofile(root.."physics.lua")
for _,who in ipairs({false,true}) do
  for _,lite in ipairs({false,true}) do
    local p={classic=who}
    E.reset(p,0,0,50,0)
    local w={p=p,arm=1,lite=lite}
    local low,span=who and 452 or 338,who and 930 or 740
    if lite then low,span=who and 395 or 330,who and 610 or 485 end
    local driver=sound()
    local now=0
    local function frame(t)
      local before=tones
      E.integrate(p,.01,t,0,0,0,5)
      driver.run(w,now)
      driver.run(w,now)
      assert(tones==before+1,"a duplicate frame created another tone")
      now=now+5
    end
    frame(0) assert(hz==low)
    frame(1) assert((hz-low)/span>.93)
    frame(0) assert((hz-low)/span<.05)
    for i=0,200 do
      local t=i<=100 and i*.01 or (200-i)*.01
      frame(t)
      assert(math.abs(hz-low-span*t)<1.8,"nonlinear pitch")
    end
    for j=1,12 do frame(.5) end
    local hold=hz
    for i=1,300 do
      frame(.5+(i%2==0 and .0002 or -.0002))
      assert(hz==hold,"flutter with steady throttle")
    end
    w.arm,w.drive=2,.86
    driver.run(w,now)
    assert(math.abs(hz-low-span*.86)<1)
    local before=stops
    w.drive=0
    driver.run(w,now+5) driver.stop()
    assert(stops==before+1)
  end
end
sim=true
local m=sound()
local n=tones
local w={arm=1,p={motor=.45}}
for _,t in ipairs({0,1,6,11,23,28,35,43}) do m.run(w,t) end
assert(tones==n+8)
m.stop()

-- The actual widget owns the mute, arm, RF and pause gates.
sim=false
SMLSIZE,SWITCH,BOOL=0,4,2
local time,sw,thr,linked=0,{},-1024,0
model={getInfo=function()return {name="ARCADE"}end,
       getModule=function()return {Type=0}end}
function getTime()return time end
function getValue(k)return k=="thr" and thr or 0 end
function getSwitchValue(id)return sw[id] or false end
function getRSSI()return linked end
function loadScript(k)return loadfile("."..k)end
lcd=setmetatable({RGB=math.abs},{__index=function()return function()end end})
local W=dofile(root.."main.lua")
local function start(mute,lite)
  sw={} thr=-1024 linked=0
  local state=W.create({w=320,h=240},{Pause=30,Arm=4,CrashFlip=9,Angle=8,Mute=mute,LiteSnd=lite,NoLED=1})
  local function step(count)
    for i=1,count do time=time+5 W.refresh(state,nil) end
  end
  local before=total()
  step(18)
  assert(total()==before and state.arm==0,"disarmed sound")
  sw[4]=true step(2)
  thr=-382 step(6)
  assert(state.arm==1 and state.state==2)
  return state,step
end
local before=total()
start(1,0)
assert(total()==before,"muted playback")
local nt=tones
local state,step=start(0,1)
assert(tones>nt,"LiteSnd missing")
local count=stops
sw[4]=false step(1)
assert(stops==count+1)
before=total()
step(3) assert(total()==before)
nt=tones
state,step=start(false,false)
assert(tones>nt)
local craft=state.p
craft.z,craft.vz=.28,-16
local prior=stops
nt=tones
step(1)
assert(state.hit==time and state.arm==1 and tones==nt+1 and stops==prior,"motor cut on hit")
sw[30]=true step(1)
assert(state.paused)
before=total()
sw[30]=false step(10)
assert(total()==before,"pause leaked motor audio")
sw[30]=true step(1)
assert(not state.paused and total()>before)
count=stops
linked=40 step(1)
assert(stops==count+1)
before=total() step(5)
assert(total()==before,"live link leaked motor audio")
state,step=start(0,0)
count=stops
W.background(state)
assert(stops==count+1)
before=total() step(5)
assert(total()==before,"held switch on resume")
print("linear sweep, jitter, both profiles, impact, turtle, cadence, mute, pause, background and link guard")
print("PASS")
