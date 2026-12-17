-- Run "lua tests/sim-led.lua" from the repository root with Lua 5.3+.
-- Model and LED APIs are mocked. These checks cannot measure physical brightness.
local now, name, rf, rssi, sticks = 0, 'SIM', 0, 0, {}
model = {
  getInfo = function() return {name=name} end,
  getModule = function() return {Type=rf} end
}
function getTime() return now end
function getRSSI() return rssi end
function getValue(key) return sticks[key] end
function getFieldInfo() end
LED_STRIP_LENGTH = 7

local function test(raw)
  local led, commits, writes = {}, 0, 0
  local function save(i, r, g, b)
    assert(i >= 0 and i <= 6)
    for _,v in ipairs({r,g,b}) do assert(v >= 0 and v <= 255 and v%1 == 0) end
    led[i] = (r*256 + g)*256 + b
    writes = writes + 1
    return true
  end
  function setRGBLedColor(i, ...)
    if i == 0 or raw then return save(i, ...) end
  end
  function setCFSLedColor(key, ...)
    assert(not raw, 'unnecessary CFS fallback')
    return save(tonumber(key:match('^SW([1-6])$')), ...)
  end
  function applyRGBLedColors()
    assert(writes == 7, 'incomplete LED frame')
    writes, commits = 0, commits + 1
  end

  local driver = dofile('COPY/SCRIPTS/RGBLED/solis.lua')
  local function tick(dt)
    now = now + dt
    driver.run()
  end
  local function symmetric()
    assert(led[1] == led[6] and led[2] == led[5] and led[3] == led[4])
  end

  -- A long splash must not consume the first sweep. Delay stick availability.
  name, rf, rssi, sticks = 'SIM', 0, 0, {}
  driver.init()
  tick(555)
  assert(commits == 0)
  sticks = {rud=0, thr=0, ail=0, ele=0}
  tick(5)
  local inner = led[3]
  tick(25)
  assert(led[3] > inner and led[3] > led[1] and led[4] > led[6])
  tick(30)
  assert(led[1] > led[3] and led[6] > led[4])
  tick(70)
  assert(led[2] > led[1] and led[5] > led[6])
  local previous = commits
  tick(5)
  assert(commits == previous, 'idle refresh too soon')
  tick(5)
  assert(commits == previous+1, 'idle refresh missing')
  sticks.ail = 1024
  tick(5)
  assert(commits == previous+2 and led[6] > led[5], 'slow movement response')

  local samples = 0
  local function frame(yaw, throttle, roll, pitch)
    sticks.rud, sticks.thr, sticks.ail, sticks.ele = yaw, throttle, roll, pitch
    led = {}
    tick(170) -- Compare at the same point in the breathing cycle.
    for i=0,6 do assert(led[i], 'missing LED slot') end
    samples = samples + 1
    return led
  end

  for h=-1024,1024,256 do
    for y=0,1024,64 do
      for r=-1024,1024,256 do
        local previousBlue = -1
        for p=0,1024,128 do
          local a = frame(y,h,r,p)
          local b = frame(-y,h,-r,p)
          local c = frame(y,h,r,-p)
          for k=0,2 do
            assert(a[1+k] == b[3-k], 'asymmetric yaw')
            assert(a[4+k] == b[6-k], 'asymmetric roll')
            assert(a[4+k] == c[4+k], 'asymmetric pitch')
          end
          if y == 0 then assert(a[1] == a[3] and a[2] > a[1]) end
          if y == 1024 then assert(a[3] > a[2] and a[2] == a[1]) end
          if r == 0 then assert(a[4] == a[6] and a[5] > a[4]) end
          if r == 1024 then assert(a[6] > a[5] and a[5] == a[4]) end
          local blue = a[5] % 256
          assert(blue > previousBlue, 'pitch did not raise brightness')
          previousBlue = blue
        end
      end
    end
  end
  local low, high = frame(0,-1024,0,0), frame(0,1024,0,0)
  for i=1,3 do assert(high[i] > low[i], 'throttle did not lift SW'..i) end

  -- A non-SIM name, an active RF module or a link must leave stick mode.
  name = 'Air65'
  tick(110)
  symmetric()
  name, rf = 'SIM', 1
  tick(110)
  symmetric()
  rf, rssi = 0, 50
  tick(110)
  symmetric()
  name, rssi = 'Air65', 0
  driver.init()
  for age=0,350,5 do
    tick(age == 0 and 300 or 5)
    symmetric()
  end
  -- A live failsafe during the opening sequence must take priority.
  driver.init()
  tick(5)
  now = now + 5
  driver.frame({now=now, name=name, lost=false, fs=true, low=0})
  for i=1,6 do assert(math.floor(led[i]/65536) == 173, 'missing failsafe red') end
  print('PASS', raw and 'RAW' or 'CFS', samples, 'SIM samples plus startup and status checks')
end

test(true)
test(false)
