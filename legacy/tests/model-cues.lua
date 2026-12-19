-- Run "lua tests/model-cues.lua" from the repository root with Lua 5.3+.
-- Verify playback requests with real packaged file paths and a mock EdgeTX API.
local now, name, id, rssi, rf, data = 0, 'SIM', 'sim.yml', 0, 0, {}
local axes = {thr=0, rud=0, ail=0, ele=0}
local heard = {}
model = {
  getInfo = function() return {name=name, filename=id} end,
  getModule = function() return {Type=rf} end
}
function getTime() return now end
function getRSSI() return rssi end
function getFieldInfo(k) return {id=({FM=1, RQly=2, RxBt=3})[k] or 0} end
function getSourceValue(k) return data[k], data[k]~=nil, true end
function getValue(k) return k==99 and 1024 or axes[k] or 0 end
function getDateTime() return {mon=12, day=17, hour=12, min=0} end
local function noop() end
lcd = setmetatable({RGB=function() return 0 end}, {__index=function() return noop end})
VALUE, BOOL, SOURCE, SOLID, SMLSIZE = 0, 1, 2, 0, 0
RIGHT, CENTER, BOLD = 0, 0, 0
function fstat(path)
  local file = io.open('COPY'..path, 'rb')
  if not file then return nil end
  local size = file:seek('end')
  file:close()
  return {size=size}
end
function playFile(path)
  assert(fstat(path), path)
  heard[#heard+1] = assert(path:match('^/SOUNDS/SOLIS/([^/]+)%.wav$'))
end

local ui = dofile('COPY/WIDGETS/Solis/main.lua')
local w
local function selectModel(label, filename, opts)
  name, id = label, filename
  w = ui.create({w=320, h=240}, opts or {})
end
local function step(dt)
  now = now + (dt or 5)
  ui.refresh(w, 0)
end
local function expect(sequence)
  local got = table.concat(heard, ',')
  assert(got == sequence, 'expected ['..sequence..'] got ['..got..']')
  heard = {}
end

-- Refreshes, menu changes, RF toggles and widget recreation are not new models.
selectModel('SIM','sim.yml')
ui.background(w)
expect('')
for i=1,50 do step() end
ui.update(w, {})
step()
rf=1
step()
rf=0
step()
rssi=66
step()
rssi=0
step()
selectModel('SIM','sim.yml')
step()
expect('ssim')

-- Distinct model files with the same name still get separate entry cues.
selectModel('Air65','air.yml')
step()
step()
selectModel('Seeker 3','seek.yml')
step()
selectModel('Seeker 3','duplicate.yml')
step()
expect('smodel,smodel,smodel')
selectModel('SIM','sim.yml',{NoChime=1})
step()
selectModel('Air65','air.yml',{LampTest=99})
step()
expect('')

-- Suppress new-model sounds while alerts or an armed state take priority.
rssi, data = 80, {'ANGL*', 30, 15.4}
selectModel('Seeker 3','weak.yml',{Cells=4})
step()
data = {'ANGL*', 99, 13.6}
selectModel('Seeker 3','low.yml',{Cells=4})
step()
data = {'AIR', 99, 15.4}
selectModel('Seeker 3','seek.yml',{Cells=4})
step()
expect('')
data[1]='ANGL*'
step()
data[1]='AIR'
step()
data[3]=13.56
step()
for i=1,40 do step() end
expect('sdis,sarm') -- precisely 2.00 s at low voltage
step(1)
for i=1,100 do step() end
expect('slow') -- 2.01 s, no repeats
data[1]='!FS!'
selectModel('Air65','air.yml')
step()
expect('')

-- SoliFX slot 08 previews the pair in order and blocks playback on a live link.
EVT_VIRTUAL_NEXT, EVT_VIRTUAL_ENTER = 1, 2
local tool = dofile('COPY/SCRIPTS/TOOLS/SoliFX.lua')
for i=1,7 do tool.run(EVT_VIRTUAL_NEXT) end
tool.run(EVT_VIRTUAL_ENTER)
expect('')
rssi=0
tool.run(EVT_VIRTUAL_ENTER)
tool.run(EVT_VIRTUAL_ENTER)
expect('ssim')
local bytes = fstat('/SOUNDS/SOLIS/ssim.wav').size - 44
now = now + math.ceil(bytes / 640) + 29
tool.run(0)
expect('')
now = now + 1
tool.run(0)
expect('smodel')
print('PASS model cues, repeated refresh, NoChime, LampTest, alerts, ARM, battery timing and SoliFX 08')
