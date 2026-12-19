-- Exercise all six switch lights and AUX from the active widget's own driver.
-- Draw selected frames through the same RGB565 emulator as the flight tests.
local theme=...
EVT_VIRTUAL_ENTER,EVT_TOUCH_TAP=20481,20482
for _,k in ipairs({'GPS','Sats','GAlt','GSpd','Hdg'}) do keys[#keys+1]=k;ids[k]=#keys end
local staleFM,staleV=false,false
function getSourceValue(k)
  local key=keys[k] or k
  local v=samples[key]
  local aged=(key=='FM' and staleFM) or (key=='RxBt' and staleV)
  return v,v~=nil,not aged
end

local labels={}
for _,font in ipairs({uiA,tinyA}) do
  for k,v in pairs(font) do labels[v]=string.char(k) end
end
for k,v in pairs(wordsA) do labels[v]=k end
local rows,reported
local draw,show=lcd.drawBitmapPattern,lcd.drawBitmap
lcd.drawBitmapPattern=function(b,x,y,c)
  if drawing then
    if labels[b] then rows[y]=(rows[y] or '')..labels[b] end
    draw(b,x,y,c)
  end
end
lcd.drawBitmap=function(b,x,y,scale)
  if drawing then
    local name=string.match(b.path,'([^/]+)$')
    if string.match(name,'^rest%d+%.png$') then
      assert(name=='rest'..(skins[theme])..'.png','unexpected standby theme '..name)
      assert(x==0 and y==0 and b.w==320 and b.h==240,'incorrect standby dimensions')
    end
    reported[name]=true
    if scale then show(b,x,y,scale) else show(b,x,y) end
  end
end
local function label(word)
  for _,row in pairs(rows) do if string.find(row,word,1,true) then return true end end
  return false
end

local frames,app,w=0
local function boot()
  now,rssi,lights,applied=0,90,{},0
  staleFM,staleV=false,false
  samples={FM='AIR*',RQly=99,RxBt=14.72,Curr=.5,Capa=0,['1RSS']=-65,RSNR=10,RFMD=8,
      TPWR=100,Ptch=0,Roll=0,Yaw=0,TxBt=7.84,thr=-1024,ail=0,ele=0,rud=0,ch5=-1024,
      GPS={lat=24.5,lon=121.25},Sats=12,GAlt=100,GSpd=0,Hdg=90}
  app=dofile('/WIDGETS/Solis3/main.lua')
  w=app.create({x=0,y=0,w=320,h=240},{Theme=theme,Cells=4},"/WIDGETS/Solis3/")
  assert(w.nav,'navigation not loaded')
end
local function same(a,b,why,tolerance)
  for i=1,21 do
    assert(math.abs(a[i]-b[i])<=(tolerance or 0),
      string.format('%s at %d channel %d expected %.2f, got %d',why,now,i,b[i],a[i]))
  end
end
local function red(a)
  for i=0,6 do
    local r,g,b=table.unpack(a,i*3+1,i*3+3)
    if not (r>2*g and r>2*b) then return false end
  end
  return true
end
local function warm(a)
  if theme~=3 then return end
  for i=0,6 do
    local r,g,b=table.unpack(a,i*3+1,i*3+3)
    assert(r>0 and r>=g and g>=b and r>b,'Eclipse hue changed at tick '..now..' slot '..i)
  end
end
local function step(t,mode,tag,event)
  assert(t>=now and (applied==0 or t-now>=5))
  now=t
  local connected=mode~=nil
  samples.FM=mode
  samples.ch5=mode=='AIR' and 1024 or -1024
  rssi=connected and 90 or 0
  samples.RQly=connected and 99 or nil
  local old=applied
  lights={}
  drawing=tag~=nil
  rows,reported={},{}
  app.refresh(w,event or 0)
  assert(w.driver and applied>old,'missing LED output at '..t)
  assert(w.d.theme==skins[theme] and w.d.lost==not connected,'link or theme mismatch')
  local a={}
  for i=0,6 do
    assert(lights[i],'slot missing '..i)
    for c=1,3 do
      local v=lights[i][c]
      assert(type(v)=='number' and v>=0 and v<=255 and v==math.floor(v),'invalid lamp command')
      a[#a+1]=v
    end
  end
  if tag then
    local full=reported['rest'..(skins[theme])..'.png']
    if tag=='cold-start' or tag=='standby-offline' then
      assert(full and label('STANDBY'),'missing full-screen standby art or caption on '..tag)
    elseif tag=='airborne-loss' or tag=='ground-loss' or tag=='fade' or tag=='dismissed-offline' then
      assert(full and not w.nav.summary and not w.nav.map and not w.nav.stats,'disconnect must return home on '..tag)
      assert(not reported['rep'..(skins[theme])..'.png'] and not reported['nav'..(skins[theme])..'.png'],'unexpected replay on '..tag)
    elseif tag=='summary-offline' then
      assert(not full and w.nav.summary,'explicit offline review missing')
    end
    assert(not label('LINK HOLD'),'retired prompt still appears on '..tag)
    capture(tag,theme)
    record(tag,theme,t,a)
    if not connected then assert(label(w.d.beforeLink and 'NO LINK' or 'TELEM LOST'),'missing link status on '..tag) end
  end
  drawing=false
  frames=frames+1
  return a
end

-- Independent cold boot establishes the theme and animation phase expected
-- after the 3-second red hold and 1-second crossfade.
boot()
local cold=step(0,nil,'cold-start')
assert(not w.nav.summary and not w.nav.active)
local idle={}
for t=5,675,5 do
  local a=step(t,nil,t==375 and 'standby-offline' or nil)
  if t>=275 then
    idle[t-275]=a
    assert(not red(a),'cold start stayed red')
    warm(a)
  end
end
idle[5700]=step(5975,nil)
assert(not red(idle[5700]))

-- Lose FM, then voltage, while link telemetry still arrives. An intermittent
-- update may not turn an armed lamp blue or drive a dim voltage gauge to full.
boot()
for t=0,195,5 do step(t,'AIR*') end
local armed
for t=200,640,5 do
  staleFM=t>=315 and t<=610
  staleV=t>=320 and t<=615
  local a=step(t,'AIR',t==305 and 'arm' or nil)
  warm(a)
  if t==200 or t==305 then armed=a end
  if theme==3 or t>=305 then same(a,armed,'unexpected ARM flash') end
end
staleFM,staleV=false,false
assert(red(step(645,'!FS!')),'missing failsafe indication')
step(650,'AIR')
assert(w.nav.active and not w.nav.summary)

-- A separate flight disconnects without a prior failsafe latch.
boot()
for t=0,95,5 do step(t,'AIR*') end
for t=100,650,5 do step(t,'AIR') end
assert(w.d.armed and not w.d.fs and w.nav.active)
local emergency={}
local inFlight=w.nav.run
for age=0,600,5 do
  emergency[age]=step(655+age,nil,age==600 and 'airborne-loss' or nil)
  assert(red(emergency[age]) and w.nav.active and w.nav.hazard and not w.nav.summary,'in-flight warning released')
  assert(w.nav.run==inFlight and not w.nav.finished and not inFlight.endAt,'loss finalized a live flight')
end
emergency[6000]=step(6655,nil)
assert(red(emergency[6000]),'unresolved in-flight loss timed out')

-- Healthy flight, Enter to map, disarm into summary, then review the frozen
-- track. A delayed fall in RQly after FM expires must still permit recovery.
boot()
for t=0,95,5 do step(t,'AIR*') end
for t=100,495,5 do
  samples.GPS={lat=24.5+.000002*(t-100),lon=121.25+.000001*(t-100)}
  samples.GAlt=100+(t-100)*.1
  samples.GSpd=24
  samples.Capa=(t-100)//2
  samples.Curr=6.1
  local a=step(t,'AIR',t==220 and 'live-map' or nil,t==220 and EVT_VIRTUAL_ENTER or nil)
  if t>=200 then same(a,armed,'map altered flight lights') end
  if t==220 then
    assert(w.nav.map and w.nav.active and label('GPS NAV'),'missing live map')
    assert(reported['nav'..(skins[theme])..'.png'],'wrong navigation background')
  end
end
for t=500,700,5 do
  staleFM=t>=600
  local tag=t==500 and 'landed' or t==525 and 'flight-map' or nil
  local a=step(t,'AIR*',tag,(t==525 or t==560) and EVT_TOUCH_TAP or nil)
  assert(w.nav.summary and not w.nav.active and not red(a),'summary lost or false alert')
  if t==500 then
    assert(label('DISARMED') and reported['rep'..(skins[theme])..'.png'],'missing landing report')
  elseif t==525 then
    assert(w.nav.map and label('FLIGHT MAP'),'missing frozen map')
  end
end
staleFM=false
local function verifyLoss(age)
  local tag=age==0 and 'ground-loss' or age==350 and 'fade' or age==400 and 'summary-offline' or nil
  local a=step(705+age,nil,tag,age==400 and EVT_VIRTUAL_ENTER or nil)
  assert(w.nav.finished and w.nav.run and w.nav.run.endAt,'postflight record disappeared')
  assert((not not w.nav.summary)==(age>=400) and not w.nav.map,'offline report must only open on request')
  if age==400 then assert(reported['rep'..(skins[theme])..'.png'],'wrong recalled report') end
  if age<=300 then
    same(a,emergency[age],'lost hold')
  elseif age<400 then
    local q=(age-300)/100
    q=q*q*(3-2*q)
    local expected={}
    for i=1,21 do expected[i]=emergency[age][i]*(1-q)+idle[age-300][i]*q end
    same(a,expected,'crossfade',1)
  else
    same(a,idle[age-300],'idle theme recovery')
  end
end
for age=0,600,5 do verifyLoss(age) end
verifyLoss(6000)
samples.ele=1024
step(6710,nil,'dismissed-offline')
assert(not w.nav.map and not w.nav.summary,'could not dismiss offline report')
return frames
