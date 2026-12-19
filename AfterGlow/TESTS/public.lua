-- Public setup and safety checks. Simulate position IDs, not a saved model.
SMLSIZE,SWITCH,BOOL=0,4,2
local now,sw,read,caption=0,{},{},{}
local missing
local name,modules,signal="ARCADE",{[0]={Type=0},[1]={Type=0}},0
model={
  getInfo=function()return {name=name} end,
  getModule=function(i)return modules[i] end
}
function getRSSI()return signal end
function getTime()return now end
function getValue(k)return k=="thr" and -1024 or 0 end
function getSwitchValue(id)
  assert(type(id)=="number" and id~=0,"unbound switch polled")
  read[id]=true
  if id==missing then return nil end
  return sw[id] or false
end
function loadScript(path)return assert(loadfile("."..path))end
local function noop()end
lcd=setmetatable({
  RGB=math.abs,
  drawText=function(x,y,s)caption[#caption+1]=tostring(s)end
},{__index=function()return noop end})
local W=dofile("WIDGETS/GlowFly/main.lua")

-- The position and type of each option matter for upgrades. A new widget
-- starts completely unassigned, with all optional toggles off.
local order={"Reset","Next","FPS","Pause","Prev","Tune","Whoop","NoSticks",
             "FreeOnly","Arm","CrashFlip","Mute","LiteSnd","NoLED","Angle"}
local defaults={}
assert(#W.options==#order)
for i,k in ipairs(order) do
  local option=W.options[i]
  local isSwitch=i<=6 or i==10 or i==11 or i==15
  assert(option[1]==k and option[2]==(isSwitch and SWITCH or BOOL),k.." slot changed")
  assert(option[3]==0,k.." should default to zero")
  defaults[k]=option[3]
end
local w=W.create({w=320,h=240},defaults)
local function run(n)
  for _=1,n or 1 do
    caption={}
    now=now+5
    W.refresh(w,nil)
  end
  return table.concat(caption," "):lower()
end
local function configure(opts)
  read={}
  W.update(w,opts)
  return run(18)
end
local function blocked(hint)
  assert(w.last<0 and (w.arm or 0)==0,hint)
end
local function bindArm(id)
  sw[id]=false run(5)
  sw[id]=true run()
  assert(w.arm==1 and w.state==1,"expected a fresh ARM edge")
end
sw[4],sw[8],sw[9]=true,true,true
local launch=run(18)
assert(launch:find("arm",1,true),"setup should explain the Arm field")
assert(launch:find("1.02",1,true),"incorrect setup version")
blocked("defaults")
assert(w.armId==0 and w.angleId==0 and w.flipId==0)
configure({}) blocked("empty options")
configure({Arm=0,Angle=8,CrashFlip=9}) blocked("cleared Arm")
assert(configure({Arm=6,NoSticks=1}):find("reset",1,true),"missing Reset hint")
blocked("NoSticks without Reset")
configure({Arm=6,NoSticks=true,Reset=12})
assert(not w.conflict and w.last>=0)

-- An unavailable assignment is different from an inactive switch. The
-- editor should identify the field, including optional controls and FPS.
local full={Arm=6,Angle=8,CrashFlip=9,FPS=3,Reset=12,Next=15,Prev=18,
            Pause=21,Tune=24}
for field,id in pairs(full) do
  missing=id
  local hint=configure(full)
  assert(hint:find("unavailable",1,true) and hint:find(field:lower(),1,true),field)
  blocked("missing "..field)
end
missing=nil
sw[6]=true run(18)
assert(w.last>=0 and w.arm==0,"restoring a binding must not arm")
sw[6]=false run()
W.background(w)
missing=full.Next
assert(run():find("next",1,true),"validate on return to widget")
blocked("missing Next after background")
missing=nil

-- One assignment suffices. Former factory positions have no effect.
configure({Arm=6})
assert(w.state==1 and w.arm==0 and not w.selected and not w.p.angle)
assert(read[6])
for id in pairs(read) do assert(id==6,"unexpected switch "..id) end
bindArm(6)
sw[6]=false run()
sw[8],sw[9]=false,false
configure({Arm=6,Angle=8,CrashFlip=9})
sw[8]=true run() assert(w.p.angle)
sw[8]=false run() assert(not w.p.angle)
sw[9]=true run() assert(w.selected)
configure({Arm=6,Angle=0,CrashFlip=0})
assert(not w.p.angle and not w.selected and not read[8] and not read[9])
bindArm(6)

-- Reassign while the old and new switches are held. Neither can restart
-- the simulator until the new binding has been released and pressed.
sw[18]=true
configure({Arm=18,Next=12,Prev=10})
assert(not w.conflict and w.arm==0 and w.hint=="ARM OFF")
sw[6]=false run() sw[6]=true run() assert(w.arm==0)
bindArm(18)
sw={}
configure({Arm=18,Next=12,Prev=10})
sw[12]=true run() assert(w.pad==2)
sw[12]=false run() sw[10]=true run() assert(w.pad==1)
sw={}

-- Reject aliases including opposite polarity, a duplicated FPS position,
-- overlapping inverted positions and sharing an ARM or mode control.
for i,b in ipairs({
  {Next=12,Prev=12},{Next=12,FPS=12},{Reset=12,Pause=-12},
  {Next=12,Prev=-10},{Angle=8,CrashFlip=8},{Angle=-8,CrashFlip=9},
  {Angle=8,Tune=7},{CrashFlip=9,FPS=7},{Reset=17},{Angle=16},
  {Pause=42,Tune=42},{FPS=42,Next=-42}
}) do
  b.Arm=18
  local hint=configure(b)
  assert(w.conflict,"missed conflict "..i)
  assert(hint:find("conflict",1,true),"missing conflict hint "..i)
  sw[18]=true run()
  blocked("conflict "..i)
  sw[18]=false
end
configure({Arm=18,Angle=8,CrashFlip=9,Reset=42,Next=43})
assert(not w.conflict and w.last>=0)
bindArm(18)

-- Change each guard independently mid-session. A held ARM must never
-- become a launch command when the player returns to ARCADE.
local function guard(change,restore)
  change() run(2)
  assert(w.last<0)
  restore() run(18)
  assert(w.last>=0 and w.arm==0 and w.hint=="ARM OFF")
  bindArm(18)
end
guard(function()name="SIM" end,function()name="ARCADE" end)
for i=0,1 do
  guard(function()modules[i].Type=1 end,function()modules[i].Type=0 end)
  guard(function()modules[i]=nil end,function()modules[i]={Type=0} end)
end
guard(function()signal=40 end,function()signal=0 end)
local rssi=getRSSI
guard(function()getRSSI=nil end,function()getRSSI=rssi end)
local switches=getSwitchValue
guard(function()getSwitchValue=nil end,function()getSwitchValue=switches end)
print("PASS - public defaults, remapping, missing and disabled fields, conflicts, model and RF guards")
