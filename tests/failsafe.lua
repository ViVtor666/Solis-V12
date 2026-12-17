-- Run from the repository root with Lua 5.3 or 5.4.
-- Inject CRSF FM text and local controls into the actual widget and LED driver.
-- No transmitter, receiver, propeller or live failsafe procedure is involved.
local now, rssi, valid, fresh = 0, 90, true, true
local ids = {FM=1, RQly=2, RxBt=3, thr=4, ch5=5, ch7=7}
local values = {[2]=99, [3]=15.4, [4]=-1024, [5]=-1024, [7]=-1024, [99]=0}
local lights, heard, frames = {}, {}, 0
model = {getInfo=function() return {name='Seeker 3', filename='seeker.yml'} end}
function getTime() return now end
function getDateTime() return {mon=1, day=1, hour=0, min=0} end
function getRSSI() return rssi end
function getFieldInfo(key) if ids[key] then return {id=ids[key]} end end
function getValue(key) return values[ids[key] or key] end
function getSourceValue(key)
  if key==1 then return values[1], valid, fresh end
  return values[key], values[key]~=nil, true
end
function loadScript(path) return assert(loadfile('COPY'..path)) end
function fstat() return {} end
function playFile(path) heard[#heard+1] = path:match('([^/]+)%.wav$') end
local function silent()
  assert(#heard==0, 'unexpected cue '..table.concat(heard, ','))
end
local function noop() end
-- The lower-left tile may pulse red only for FAILSAFE or LampTest.
local tile, center
lcd = setmetatable({}, {__index=function() return noop end})
function lcd.RGB(r,g,b) return g and (r*256+g)*256+b or r end
function lcd.drawFilledRectangle(x,y,w,h,col)
  if w~=100 or h~=23 then return end
  if x==5 and y==196 then tile=col end
  if x==110 and y==170 then center=col end
end
VALUE, BOOL, SOURCE, SOLID, SMLSIZE, LED_STRIP_LENGTH = 0, 1, 2, 0, 0, 7
function setRGBLedColor(i,r,g,b) lights[i]={r,g,b} return true end
function applyRGBLedColors() frames=frames+1 end
local function red(label)
  for i=1,6 do
    local c=assert(lights[i], 'missing LED '..i)
    assert(c[1]==173 and c[2]<=20 and c[3]<=51, label..' missing FS red on '..i)
  end
end
local function amber(label)
  for i=3,4 do
    local c=assert(lights[i])
    assert(c[1]>c[2] and c[2]>c[3] and c[2]>20, label..' missing amber on '..i)
  end
end

local ui=dofile('COPY/WIDGETS/Solis/main.lua')
local zone={w=320,h=240}
local w=ui.create(zone,{Cells=4,LampTest=99})
local function step(fm,dt)
  now=now+(dt or 5)
  values[1]=fm
  lights,tile,center={},nil,nil
  local before=frames
  ui.refresh(w,0)
  assert(frames==before+1, 'expected one widget LED frame for '..tostring(fm))
  local redTile=tile and (tile >> 16) >= 200 and (tile >> 8 & 255)<125
  assert((not not redTile)==w.d.fs, 'incorrect FAILSAFE tile for '..tostring(fm))
  if w.d.blocked then assert(center==lcd.RGB(65,40,22), 'missing ARM BLOCK background') end
  if w.d.thrHigh then assert(tile and (tile >> 8 & 255)>=136, 'missing THR HIGH background') end
  return w.d
end
local function checkFS(fm)
  local d=step(fm)
  assert(d.fs and not d.lost and d.armed==nil and not d.blocked and not d.thrHigh, fm)
  red(fm)
end

-- Betaflight can append one suffix to the complete !FS! token.
local fsModes={'!FS!', '!FS!*', '!FS!!', '!FS!?', 'FS', 'FAILSAFE'}
for _,fm in ipairs(fsModes) do
  checkFS(fm)
  assert(step('AIR*').armed==false)
end
values[2],values[3]=20,13
checkFS('!FS!')
assert(w.d.low==2 and w.d.batt==2)
values[2],values[3]=99,15.4
assert(step('RTH').armed and not w.d.fs)
assert(step('MANU').armed and not w.d.fs)
assert(step('WAIT*').armed==false and not w.d.fs)
assert(table.concat(heard,',')=='sdis')
heard={}
for _,fm in ipairs({'AIR!', 'ANGL!', 'ACRO!', 'RTH!'}) do
  local d=step(fm)
  assert(d.blocked and not d.fs and d.armed==false and not d.thrHigh, fm)
  amber(fm)
end
local gps=step('ANGL?')
assert(gps.noRescue and not gps.blocked and not gps.fs and gps.armed==false)
assert(not step('ANGL*').noRescue)
silent()

-- Modern arming inhibition is FC information. THR HIGH is only local evidence.
values[4],values[5]=-922,1024
assert(not step('ANGL!').thrHigh)
values[4],values[5]=-921,0
assert(not step('ANGL!').thrHigh)
values[4],values[5]=0,-1024
assert(not step('ANGL!').thrHigh)
values[5]=1024
assert(step('ANGL!').thrHigh and w.d.blocked and not w.d.fs)
fresh=false
assert(step('AIR',10).thrHigh and w.d.blocked)
amber('briefly aged inhibition')
fresh=true
values[4]=-1024
assert(not step('ANGL!').thrHigh and w.d.blocked)
values[5]=-1024
assert(not step('ANGL*').blocked)
values[4]=0
step('STAB*')
values[5]=1024
assert(not step('STAB*').thrHigh)
assert(not step('STAB*',25).thrHigh)
assert(step('STAB*',5).thrHigh and not w.d.blocked and not w.d.fs)
values[5]=-1024
assert(not step('STAB*').thrHigh)
-- An eventual high stick after a low-throttle switch edge is not a rejected arm.
values[4],values[5]=-1024,1024
step('AIR*')
values[4]=0
assert(not step('AIR*',35).thrHigh)
ui.update(w,{Cells=4,ArmCH=7})
values[5]=1024
assert(not step('AIR!').thrHigh)
values[7]=1024
assert(step('AIR!').thrHigh)
ui.update(w,{Cells=4,ArmCH=-1})
assert(not step('AIR!').thrHigh and w.d.blocked)
values[4],values[5],values[7]=-1024,-1024,-1024
ui.update(w,{Cells=4,LampTest=99})
silent()

-- A malformed token cannot manufacture an ARM cue or confirm a failsafe.
for _,bad in ipairs({'A!IR', 'A*IR', 'F?S', '!FS!X', 'AAAA', '--', '', 123}) do
  step('AIR*')
  local d=step(bad)
  assert(d.armed==nil and not d.blocked and not d.fs, tostring(bad))
  assert(step('AIR').armed)
  checkFS('!FS!')
end
silent()

-- Stale FM may briefly hold the last indication but cannot create a new one.
step('AIR*')
fresh=false
assert(not step('!FS!').fs)
assert(not step('AIR').armed)
fresh=true
checkFS('!FS!')
fresh=false
assert(step('AIR',90).fs)
assert(not step('AIR',5).fs and w.d.armed==nil)
fresh=true
checkFS('!FS!')
valid=false
assert(not step('!FS!').fs and w.d.armed==nil)
valid=true
assert(not step(nil).fs and w.d.armed==nil)
values[2]=25
assert(step('AIR').low==2 and not w.d.lost and not w.d.fs)
for _,quality in ipairs({0,99}) do
  values[2],rssi=quality,quality==0 and 90 or 0
  assert(step('!FS!').lost and not w.d.fs and w.d.armed==nil)
  rssi,values[2]=90,99
  assert(step('AIR').armed)
end
silent()

-- Replay the part of a flight sequence visible over CRSF. No attempt to
-- deduce landing, drop, kill or the origin of RTH from an identical packet.
for _,event in ipairs({'drop','land','kill','failsafe switch','rescue','return switch','total loss'}) do
  w=ui.create(zone,{Cells=4})
  values[2],rssi=99,90
  step('AIR')
  values[2]=33
  assert(step('AIR').low==2 and not w.d.fs)
  if event=='total loss' then
    rssi=0
    assert(step('!FS!').lost and not w.d.fs)
    rssi=90
  elseif event=='rescue' or event=='return switch' then
    assert(step('RTH').mode=='RTH' and not w.d.fs)
  else
    checkFS(event=='failsafe switch' and '!FS!!' or '!FS!')
  end
  values[2]=99
  assert(step('AIR').armed and not w.d.fs and not w.d.lost)
  silent()
end
-- A new FM without the disarm marker is necessary for the ARM cue.
w=ui.create(zone,{Cells=4})
step('ANGL*')
values[4],values[5]=0,1024
assert(step('ANGL!').thrHigh)
values[5]=-1024
assert(not step('ANGL!').thrHigh)
values[4]=-1024
step('ANGL*')
values[5]=1024
step('ANGL*')
silent()
assert(step('ANGL').armed)
assert(step('ANGL').armed)
values[5]=-1024
step('ANGL*')
assert(table.concat(heard,',')=='sarm,sdis')
heard={}
-- LampTest exercises the red warning even when started offline.
w=ui.create(zone,{Cells=4,LampTest=99})
rssi,values[99]=0,1024
assert(step(nil).test and w.d.fs)
red('LampTest')
rssi,values[99]=90,0
assert(not step('AIR*').fs)
silent()

-- Run the standalone Special Function independently of widget dispatch.
local driver=dofile('COPY/SCRIPTS/RGBLED/solis.lua')
driver.init()
local function standalone(fm,dt)
  now,values[1],lights=now+(dt or 5),fm,{}
  local before=frames
  driver.run()
  assert(frames==before+1, 'missing standalone frame for '..fm)
end
for _,fm in ipairs(fsModes) do
  standalone(fm)
  red('standalone '..fm)
end
standalone('ANGL!')
amber('standalone ANGL!')
fresh=false
standalone('!FS!',90)
amber('standalone briefly aged FM')
fresh=true
standalone('!FS!!')
fresh=false
standalone('AIR',90)
red('standalone briefly aged failsafe')
standalone('!FS!',5)
assert(lights[3][1]~=173, 'expired failsafe')
fresh=true
standalone('!FS!')
valid=false
standalone('!FS!')
assert(lights[3][1]~=173, 'invalid failsafe')
valid=true
standalone('!FS!')
rssi=0
standalone('!FS!')
rssi,fresh=90,false
standalone('!FS!')
assert(lights[3][1]~=173, 'stale failsafe after reconnect')
fresh=true
standalone('AIR?')
assert(lights[1][1]>lights[3][1] and lights[6][1]>lights[4][1], 'rescue advisory')
standalone('A!IR')
assert(lights[3][1]~=173, 'malformed mode')
silent()
print('PASS failsafe, arming inhibition, throttle hints, GPS, stale and missing telemetry, cues and both LED paths')
