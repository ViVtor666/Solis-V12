-- From COPY/: lua ../AfterGlow/TESTS/flights.lua
-- Desktop Lua 5.3 or 5.4. Only the EdgeTX I/O is simulated. No changes to
-- position, velocity, attitude, checkpoint or collision state are made.
local t,s,armAt=0,{},100
-- Latch the simulated Arm switch after choosing the pad, before takeoff.
function getSwitchValue(id) return id==4 and t>=armAt end
SMLSIZE,SWITCH,BOOL=0,4,2
model={
  getInfo=function() return {name="ARCADE"} end,
  getModule=function() return {Type=0} end
}
function getTime() return t end
function getRSSI() return 0 end
function getValue(k) return s[k] end
function loadScript(n) return loadfile("."..n) end
local function ignore() end
lcd=setmetatable({RGB=math.abs},{__index=function() return ignore end})
local widget=dofile("WIDGETS/GlowFly/main.lua")
local sticks=dofile("../AfterGlow/TESTS/sticks.lua")
local function check(key)
  t=0
  armAt=key=="rush" and 175 or 100
  local w=widget.create({w=320,h=240},{Arm=4,Whoop=key=="whoop" and 1 or 0})
  local high,low,peak=0,1e6,0
  local roof,roll,dive,bridge=false,false,false,false
  local flown=0
  for _,a in ipairs(sticks[key]) do
    s.thr,s.ele,s.ail,s.rud=a[2],a[3],a[4] or 0,a[5] or 0
    assert(a[1]>0 and a[1]%5==0)
    for i=2,#a do assert(math.abs(a[i])<=1024) end
    for j=5,a[1],5 do
      local previous=w.score or 0
      t=t+5
      widget.refresh(w,nil)
      if w.state==3 or (w.hit and w.hit>0) then error(key.." impact at "..t.." ticks") end
      if w.state==2 then
        local p=w.p
        flown=flown+1
        peak=math.max(peak,p.z)
        if w.score>previous then
          high=math.max(high,p.vy)
          low=math.min(low,p.vy)
        end
        if w.lastGate==2 and p.uz<-.98 and p.z>10 then roof=true end
        if w.lastGate==26 then
          if p.uz<-.98 then roll=true end
          if roll and p.fz<-.95 and p.vz<0 then dive=true end
        end
        if p.x>106 and p.x<118 and p.y>12 and p.y<20 and p.z<8 then bridge=true end
      end
    end
  end
  assert(w.state==2 and w.arm==1 and flown>0)
  if key=="meridian" then
    assert(w.pad==1 and not w.p.classic and w.racing and w.lap==2)
    assert(w.lastGate==1 and w.lastTime and w.lastTime>9010 and w.lastTime<9025)
    assert(w.best.time==w.lastTime and #w.course.path>0 and w.course.total==25)
    local last=0
    for n=2,w.course.total do
      assert(w.best[n]>last and w.best[n]<w.lastTime)
      last=w.best[n]
    end
    assert(roof and roll and dive and bridge and peak>14 and peak<16)
    print("Sport   Meridian   "..w.best.label.."   "..w.course.total.." checkpoints")
  elseif key=="whoop" then
    assert(w.p.classic and w.pad==1 and w.score==2 and w.lastGate==2)
    assert(w.racing and w.lap==1 and w.p.y>=42 and peak<3 and low>=5)
    print("Whoop   GATES      Two gates and hangar fly-through")
  else
    assert(w.pad==4 and not w.p.classic and w.score==6 and w.lastGate==12)
    assert(not w.racing and w.p.y>=74 and peak<3 and low>=15 and high>=18)
    print("Sport   RUSH       All six gates at low altitude")
  end
end
check("meridian")
check("whoop")
check("rush")
print("PASS")

-- Clip the first crossbar from above. Release Arm only after the contact,
-- then let the free body tumble and finish on the canopy.
local function fall()
  t=0
  armAt=100
  local w=widget.create({w=320,h=240},{Arm=4})
  local hits,turns,prior=0,0,1
  local function send(n,h,e,a,y)
    s.thr,s.ele,s.ail,s.rud=h,e,a,y
    for j=5,n,5 do
      t=t+5
      widget.refresh(w,nil)
      if w.state==3 then
        hits=hits+1
        local p=w.p
        assert(not w.racing and w.arm==0 and p.motor==0 and p.z>=.15)
        assert(w.manual)
        if prior*p.uz<0 then turns=turns+1 end
        prior=p.uz
      end
    end
  end
  send(110,-1024,0,0,0)
  send(30,369,365,26,0)
  send(90,-633,216,0,0)
  send(75,-495,-212,0,0)
  send(65,-654,0,0,0)
  assert(w.hit==t and w.state==2 and w.arm==1 and w.p.motor>0)
  assert(w.p.z>5.84 and w.p.z<5.88 and w.p.vz>0)
  armAt=math.huge
  send(25,-654,0,0,0)
  send(560,-1024,0,0,0)
  assert(hits>90 and turns>=3 and w.settled and w.state==3 and w.p.uz<-.99)
  send(120,770,0,0,0)
  assert(w.state==3 and w.p.z==.15)
  send(100,-1024,0,0,-1024)
  assert(w.state==0 and w.p.y==-24)
  print("Powered rail strike, manual cut, tumble, inverted rest and reset: PASS")
end
fall()

-- Practice a manual save with the new sink tune. Same first impact as
-- fall(), but keep Arm on, counter the pitch kick and fly the next opening.
local function saveFlight()
  t,armAt=0,100
  local w=widget.create({w=320,h=240},{Arm=4})
  local function fly(untilTick,thr,pitch,roll)
    s.thr,s.ele,s.ail,s.rud=thr,pitch or 0,roll or 0,0
    repeat
      t=t+5
      widget.refresh(w,nil)
      if t>=100 then
        assert(w.arm==1 and w.p.motor>0 and not w.p.angle)
        if t>=370 then assert(w.hit==370 and w.p.z>2 and w.state==2) end
      end
    until t==untilTick
  end
  fly(110,-1024)
  fly(140,369,365,26)
  fly(230,-633,216)
  fly(305,-495,-212)
  fly(370,-654)
  fly(380,-720)
  assert(w.p.uz<0,"crossbar impact should pitch the craft over")
  fly(400,-720,-865)
  fly(415,-720)
  assert(w.p.uz>.94)
  fly(455,-445)
  fly(465,-441,324,78)
  fly(540,-436)
  fly(580,-480)
  fly(630,-508)
  assert(w.lastGate==2 and w.score==1)
  fly(780,-482)
  fly(1040,-480)
  assert(w.p.y>45 and w.p.z<3)
  print("AIR: powered crossbar strike, stick recovery, next gate, clear of hangar: PASS")
end
saveFlight()
