-- Run from the repository root with Lua 5.3. No hardware required.
local t,rf,name,led,s = 0,0,'SIM',{},{}
model={getInfo=function() return {name=name} end,
       getModule=function() return {Type=rf} end}
function getTime() return t end
function getValue(key) return s[key] end
function getRSSI() return 0 end
function getFieldInfo() end
function applyRGBLedColors() end
LED_STRIP_LENGTH=7
local function save(i,r,g,b)
  for _,x in ipairs({r,g,b}) do assert(x>=0 and x<=255) end
  led[i]=r*65536+g*256+b
  return true
end
local samples=0
for _,direct in ipairs({true,false}) do
  setRGBLedColor=function(i,...) if i==0 or direct then return save(i,...) end end
  setCFSLedColor=function(key,...) return save(tonumber(key:sub(-1)),...) end
  local drv=dofile('COPY/SCRIPTS/RGBLED/solis.lua')
  name='SIM'
  drv.init()
  local function frame(y,h,a,e)
    t=t+170 -- hold the original breathing phase constant
    s.rud,s.thr,s.ail,s.ele=y,h,a,e
    drv.run()
    -- v2.3 right-hand RGB values, including the original phase offsets.
    local function byte(v) return math.floor(.5+v*.68) end
    for k=0,2 do
      local w=.5-.5*math.cos(((t-18*k)%170)*6.2831853/170)
      local q=math.min(1,.12+.09*w+.68*math.max(0,1-math.abs(a/1024+1-k))+.24*math.abs(e/1024))
      local exp=byte((80-23*k)*q)*65536+byte((139+34*k+44*e/1024)*q)*256+byte(255*q)
      assert(led[4+k]==exp,'right-hand output changed')
    end
    samples=samples+1
    return led[1],led[2],led[3]
  end
  for h=-1024,1024,256 do
    for y=0,1024,64 do
      for r=-1024,1024,512 do
        for p=-1024,1024,512 do
          local a,b,c=frame(y,h,r,p)
          local x,u,z=frame(-y,h,r,p)
          assert(a==z and b==u and c==x,'asymmetric yaw')
          if y==0 then assert(b>a and a==c) end
          if y==1024 then assert(c>b and b==a and x>u) end
        end
      end
    end
  end
  local l,m,r=frame(0,-1024,0,0)
  local x,y,z=frame(0,1024,0,0)
  assert(x>l and y>m and z>r)
  name='AIR65'
  t=t+110
  drv.run()
  assert(led[1]==led[6] and led[2]==led[5])
  name='SIM'
  rf=1
  t=t+110
  drv.run()
  assert(led[1]==led[6] and led[2]==led[5])
  rf=0
end
print('SIM LED frames passed',samples)
