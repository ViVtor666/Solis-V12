-- Loaded as a continuation of the 320x240 frame fixture. No widget internals patched.
EVT_VIRTUAL_ENTER,EVT_TOUCH_TAP,EVT_VIRTUAL_EXIT=20481,20482,20483
local ENTER,TAP=EVT_VIRTUAL_ENTER,EVT_TOUCH_TAP
local touch={x=147,y=69,startX=147,startY=69}
local gpsKeys={"GPS","Sats","GAlt","GSpd","Hdg"}
for _,key in ipairs(gpsKeys) do keys[#keys+1]=key ids[key]=#keys end
for _,key in ipairs({"2RSS","lamp"}) do keys[#keys+1]=key ids[key]=#keys end
local stale,invalid={},{}
function getSourceValue(k)
  local key=keys[k] or k
  local v=samples[key]
  return v,v~=nil and not invalid[key],not stale[key]
end
local modelFile='seeker.yml'
function model.getInfo() return {name=modelName,filename=modelFile} end
local w,app,options
local function near(got,want,tol,label)
  assert(type(got)=='number' and math.abs(got-want)<=(tol or .00001),
    string.format('t=%d %s expected %s got %s',now,label or 'value',tostring(want),tostring(got)))
end
local function step(dt,event,touchState,picture,background)
  now=now+(dt or 5)
  drawing=picture~=nil
  if background then app.background(w)
  else app.refresh(w,event or 0,touchState) end
  if drawing then capture(picture,options.Theme) end
  drawing=false
  assert(w.driver and applied>0,'RGB driver dropped')
  return w.nav
end
local function hold(ticks,background)
  for t=5,ticks,5 do step(5,nil,nil,nil,background) end
  if ticks%5>0 then step(ticks%5,nil,nil,nil,background) end
end
local function init(theme,nogps,extras,pack)
  samples={FM='AIR*',RQly=98,RxBt=16.1,Curr=0.6,Capa=7,['1RSS']=-63,RSNR=10,
    RFMD=8,TPWR=100,Ptch=0,Roll=0,Yaw=0,TxBt=7.84,thr=-1024,ail=0,ele=0,rud=0,
    ch5=-1024,lamp=0}
  if pack then samples.RxBt=pack end
  if not nogps then
    samples.GPS={lat=24.5,lon=121.25}
    samples.GAlt,samples.GSpd,samples.Hdg,samples.Sats=137,0,320,6
  end
  options={Theme=theme or 1,Cells=4,LampTest=ids.lamp}
  if extras then for k,v in pairs(extras) do options[k]=v end end
  app=dofile(root..'/WIDGETS/Solis3/main.lua')
  w=app.create({x=0,y=0,w=320,h=240},options,"/WIDGETS/Solis3/")
  step(0)
  hold(55)
  assert(w.d.fmDisarmed and not w.nav.active and not w.nav.summary,'idle boot')
end
local function arm()
  samples.FM,samples.ch5='AIR',1024
  step()
  assert(w.d.armed and w.nav.active and not w.nav.summary,'arm edge')
  near(w.nav.run.t0,now,0,'arm tick')
  return w.nav.run
end
local function land(suffix)
  samples.FM,samples.ch5=suffix or 'AIR*',-1024
  step()
  assert(w.d.fmDisarmed and not w.nav.active and w.nav.summary,'first fresh disarm should show summary')
  return w.nav.run
end
local function dismiss()
  samples.ele=0 hold(25)
  assert(w.nav.summary,'should stay in summary at center')
  samples.ele=1024 hold(25)
  assert(not w.nav.summary and not w.nav.map,'center then up should leave summary and map')
  samples.ele=0
end
local function move()
  samples.GPS={lat=24.501,lon=121.25}
  samples.GAlt,samples.GSpd,samples.Hdg,samples.Sats=160,61.3,0,12
  samples.RxBt,samples.Curr,samples.Capa=14.4,37.2,491
  samples.RQly,samples['1RSS']=64,-95
end
local function metrics(r)
  near(r.minV,14.4,.01,'pack minimum')
  near(r.minCV,3.6,.01,'per-cell minimum')
  near(r.peak,37.2,.01,'peak current')
  near(r.minLQ,64,0,'link minimum')
  near(r.minRSSI,-95,0,'RSSI minimum')
  near(r.maxSpeed,61.3,.01,'max km/h')
  near(r.maxAlt,23,.2,'max height relative to takeoff')
  near(r.maxDist,111.2,1,'max distance metres')
  near(r.homeLat,24.5,.000001,'home latitude')
  near(r.homeLon,121.25,.000001,'home longitude')
end
local cases={}
function cases.themes()
  for theme=1,themeCount do
    init(theme)
    arm()
    move() hold(150)
    assert(w.d.theme==skins[theme])
    step(5,0,nil,'flight')
    assert(step(5,ENTER,nil,'map').map,'Enter to map')
    assert(not step(5,TAP,touch).map,'tap to return to flight')
    assert(step(5,TAP).map,'tap without touchState')
    hold(180)
    land()
    assert(not w.nav.map,'summary has priority over live map')
    step(5,0,nil,'summary')
    assert(step(5,TAP,touch,'frozen').map,'frozen map')
    assert(not step(5,ENTER).map and w.nav.summary,'return to summary')
    if theme%2==0 then assert(step(5,ENTER).map) end
    dismiss()
    step(5,0,nil,'idle')
  end
end
function cases.nominal()
  init()
  local r=arm()
  hold(150)
  move() hold(220)
  samples.RQly,samples['1RSS']=99,-69
  samples.GPS={lat=24.50025,lon=121.25}
  samples.GAlt,samples.GSpd=139,12
  samples.RxBt,samples.Curr=15.8,1.5
  hold(225)
  assert(land()==r,'session changed on landing')
  near(r.seconds,6,0,'duration')
  metrics(r)
  near(r.lat,24.50025,.000001,'last latitude')
  near(r.lon,121.25,.000001,'last longitude')
  assert(not r.gap,'unexpected telemetry gap')
  samples.GPS={lat=24.52,lon=121.22}
  samples.GAlt,samples.GSpd,samples.RxBt,samples.Curr=1000,190,10.6,183
  samples.RQly,samples['1RSS']=24,-121
  hold(220)
  metrics(r)
  near(r.lat,24.50025,.000001,'frozen latitude')
  near(r.seconds,6,0,'frozen duration')
end
function cases.no_gps()
  for _,k in ipairs(gpsKeys) do ids[k]=nil end
  init(4,true)
  assert(step(5,TAP,touch,'no-gps-standby').map)
  assert(not step(5,TAP).map)
  arm()
  hold(240)
  assert(step(5,ENTER,nil,'no-gps-live').map)
  local r=land()
  step(5,nil,nil,'no-gps-summary')
  for _,key in ipairs({'homeLat','homeLon','lat','lon','maxSpeed','maxAlt','maxDist'}) do
    assert(r[key]==nil,'fabricated '..key)
  end
  near(r.minV,16.1,.01,'non-GPS pack minimum')
  assert(step(5,ENTER,nil,'no-gps-frozen').map)
  dismiss()
end
function cases.late_lock()
  init()
  samples.Sats=5
  hold(100)
  local r=arm()
  assert(not r.homeLat and not r.homeLon,'five satellites must not lock home')
  move()
  hold(180)
  near(r.lat,24.501,.000001,'late valid position')
  assert(not r.homeLat and not r.homeLon and not r.maxDist,'late lock must not invent home')
  land()
end
function cases.loss_and_recovery()
  init()
  local r=arm()
  move() hold(180)
  rssi,samples.FM,samples.ch5=0,'AIR*',-1024
  samples.GPS={lat=-48,lon=-1}
  samples.GAlt,samples.GSpd,samples.RxBt,samples.Curr=1200,173,5,185
  hold(450)
  assert(w.d.lost and not w.nav.summary,'loss caused disarm')
  assert(w.nav.run==r,'session dropped on loss')
  metrics(r)
  rssi,samples.FM,samples.ch5=91,'AIR',1024
  move() hold(105)
  assert(w.nav.active and w.nav.run==r and r.gap,'resume after gap')
  land()
  metrics(r)
  assert(r.gap,'gap should survive landing')
  rssi=0
  hold(710)
  assert(not w.nav.summary and not w.nav.map and w.nav.run==r and w.nav.finished,'postflight loss must return home and retain the flight')
  assert(step(5,ENTER).summary and w.nav.run==r,'offline report did not reopen')
  metrics(r)
  dismiss()
end
function cases.rearm()
  init(2)
  local first=arm()
  move() hold(180)
  land()
  step(5,ENTER)
  hold(40)
  samples.RxBt,samples.Curr,samples.Capa=16.5,.5,0
  samples.RQly,samples['1RSS']=100,-58
  samples.GAlt,samples.GSpd=174,0
  samples.GPS={lat=24.502,lon=121.248}
  hold(150)
  local nextRun=arm()
  assert(not w.nav.summary and not w.nav.map,'rearm should clear frozen pages')
  hold(95)
  land()
  near(nextRun.seconds,1,0,'new duration')
  near(nextRun.homeLat,24.502,.000001,'new home')
  near(nextRun.peak,.5,.01,'new peak')
  near(nextRun.minV,16.5,.01,'new minimum')
  near(nextRun.minLQ,100,0,'new LQ')
  near(nextRun.minRSSI,-58,0,'new RSSI')
  assert(not nextRun.gap,'inherited gap')
end
function cases.stick_interlock()
  init()
  arm()
  samples.ele=1024 hold(115)
  land()
  hold(300)
  assert(w.nav.summary,'stick held before disarm')
  samples.ele=-1024 hold(30)
  samples.ele=1024 hold(35)
  assert(w.nav.summary,'crossing center without a centered sample')
  samples.ele=0 hold(30)
  samples.ele=-1024 hold(35)
  assert(w.nav.summary,'wrong direction')
  samples.ele=0 hold(30)
  samples.ele=690 hold(25)
  assert(w.nav.summary,'below threshold')
  dismiss()
end
function cases.ambiguous_fm()
  init()
  local r=arm()
  hold(100)
  stale.FM,samples.FM,samples.ch5=true,'ANGL*',-1024
  hold(175)
  assert(not w.nav.summary,'stale disarm')
  stale.FM=false
  for _,fm in ipairs({'WAIT','!FS!','FAILSAFE','BOGUS','',0}) do
    samples.FM=fm hold(45)
    assert(not w.nav.summary,'invalid disarm '..tostring(fm))
  end
  samples.FM=nil hold(120)
  assert(not w.nav.summary,'missing mode')
  samples.FM='AIR'
  hold(20)
  assert(w.nav.run==r and w.nav.active,'lost run after ambiguous samples')
  land('ANGL*')
end
function cases.stale_sensors()
  init()
  local r=arm()
  move() hold(200)
  for _,k in ipairs({'GPS','GAlt','GSpd','Sats','RxBt','Curr','RQly','1RSS','Capa'}) do stale[k]=true end
  samples.GPS={lat=24.508,lon=121.249}
  samples.GAlt,samples.GSpd,samples.RxBt,samples.Curr=1000,151,12.4,168
  samples.RQly,samples['1RSS'],samples.Capa=20,-119,920
  hold(175)
  near(r.lat,24.501,.000001,'stale latitude')
  metrics(r)
  stale={}
  move()
  hold(25)
  land()
  metrics(r)
end
function cases.invalid_sensors()
  init()
  local r=arm()
  move() hold(200)
  for _,k in ipairs({'GPS','GAlt','GSpd','Sats','RxBt','Curr','1RSS'}) do invalid[k]=true end
  samples.GPS={lat=24.508,lon=121.249}
  samples.GAlt,samples.GSpd,samples.RxBt,samples.Curr=1000,151,12.4,168
  samples['1RSS']=-119
  hold(100)
  near(r.lat,24.501,.000001,'invalid latitude')
  metrics(r)
  invalid={}
  move() hold(30)
  land()
end
function cases.background()
  init()
  samples.FM,samples.ch5='AIR',1024
  hold(50,true)
  assert(w.nav.active,'missed background arm')
  move()
  hold(200,true)
  samples.FM,samples.ch5='AIR*',-1024
  hold(60,true)
  step()
  assert(w.nav.summary,'missing background flight')
  local r=w.nav.run
  metrics(r)
  assert(step(5,ENTER).map,'background test failed to open flight map')
  rssi=0
  hold(55,true)
  step()
  assert(w.d.lost and not w.nav.summary and not w.nav.map,'map persisted after background disconnect')
  assert(w.nav.run==r and w.nav.finished,'background loss lost flight')
  assert(step(5,TAP,touch).summary,'cannot reopen flight after background loss')
  metrics(w.nav.run)
end
function cases.retheme()
  init()
  local r=arm()
  move()
  for theme=2,themeCount do
    options.Theme=theme
    app.update(w,options)
    hold(45)
    assert(w.d.theme==skins[theme] and w.nav.active and w.nav.run==r,'settings update reset flight')
  end
  land()
  metrics(r)
  options.Theme=1
  app.update(w,options)
  hold(20)
  assert(w.nav.summary and w.nav.run==r,'theme changed frozen record')
end
function cases.model_switch()
  init()
  arm()
  move() hold(150)
  land()
  modelName,modelFile='New Model','other.yml'
  hold(125)
  assert(w.d.modelKey==modelFile)
  assert(not w.nav.active and not w.nav.summary and not w.nav.map,'model switch leaked previous summary')
end
function cases.legacy()
  getSourceValue=nil
  init()
  arm()
  move()
  hold(180)
  metrics(land())
end
function cases.time()
  init()
  for _,ticks in ipairs({5,95,100,105,205,6050}) do
    local r=arm()
    hold(ticks-5)
    land()
    near(r.seconds,math.floor(ticks/100),0,'elapsed seconds '..ticks)
  end
end
function cases.antimeridian()
  init()
  samples.GPS={lat=-30,lon=179.9995}
  samples.GAlt=-8
  hold(120)
  local r=arm()
  samples.GPS={lat=-30,lon=-179.9995}
  samples.GAlt=4
  hold(130)
  step(5,TAP,nil,'dateline-map')
  near(r.maxDist,96.3,1,'antimeridian eastward distance')
  near(r.maxAlt,12,.2,'height from below sea level')
  land()
end
function cases.no_new_fix()
  init()
  local r=arm()
  move() hold(120)
  samples.Sats=5
  samples.GPS={lat=24.516,lon=121.254}
  samples.GAlt,samples.GSpd=900,198
  hold(225)
  near(r.lat,24.501,.000001,'lost fix last coordinate')
  metrics(r)
  land()
  metrics(r)
end
function cases.invalid_fixes()
  init()
  local r=arm()
  move() hold(100)
  for _,bad in ipairs({0,{}, {lat=24.5}, {lat=0,lon=0}, {lat=91,lon=121},
                        {lat=55,lon=181}, {lat=0/0,lon=121}, {lat=45,lon='bad'}}) do
    samples.GPS=bad
    hold(45)
    near(r.lat,24.501,.000001,'invalid fix latitude')
    near(r.lon,121.25,.000001,'invalid fix longitude')
    near(r.maxDist,111.2,1,'invalid fix distance')
  end
end
function cases.stale_at_arm()
  init()
  stale.GPS=true
  hold(180)
  local r=arm()
  assert(r.homeLat==nil and r.homeLon==nil,'stale GPS home')
  stale.GPS=nil
  move() hold(80)
  assert(r.homeLat==nil and r.homeLon==nil,'home captured after late GPS')
end
function cases.safe_controls()
  init()
  arm()
  assert(step(5,ENTER).map)
  samples.ele=1024 hold(90)
  assert(w.nav.active and w.nav.map and not w.nav.summary,'stick up closed live map')
  samples.ele=0
  hold(30)
  samples.ch5=-1024
  hold(30)
  assert(w.nav.active and not w.nav.summary,'local switch alone triggered disarm')
  samples.lamp=1024
  samples.FM='AIR*'
  hold(90)
  assert(not w.nav.summary,'lamp test fabricated end of flight')
end
function cases.nil_events()
  EVT_TOUCH_TAP,EVT_VIRTUAL_ENTER=nil,nil
  init()
  for i=1,50 do
    now=now+5
    app.refresh(w,nil)
    assert(not w.nav.map,'undefined nil event toggled map')
  end
end
function cases.loss_disarm()
  init()
  local r=arm()
  move() hold(95)
  samples.RQly,samples.FM,samples.ch5=0,'AIR*',-1024
  hold(175)
  assert(w.d.lost and not w.nav.summary,'RQly=0 triggered a landing')
  samples.RQly=92
  stale.FM=true
  hold(30)
  assert(not w.nav.summary,'stale FM triggered a landing')
  stale.FM=nil
  step()
  assert(w.nav.summary and w.nav.run==r and r.gap,'fresh disarm after reconnection')
  metrics(r)
end
function cases.auto_cells()
  init(2,false,{Cells=0},15.3)
  arm()
  move()
  hold(180)
  metrics(land())
end
function cases.ambiguous_cells()
  -- 16.1 V is ambiguous between a full 4S and a low 5S pack.
  init(1,false,{Cells=0})
  arm()
  move() hold(200)
  local r=land()
  near(r.minV,14.4,.01,'ambiguous pack minimum')
  assert(r.minCV==nil,'ambiguous cell count invented a per-cell figure')
end
function cases.preflight_required()
  init(1,true)
  move() -- first-ever fix arrives on the arm edge
  local r=arm()
  hold(65)
  assert(r.lat and not r.homeLat and not r.maxDist,'captured home without prior disarmed fix')
end
function cases.independent_freshness()
  init()
  local r=arm()
  samples['2RSS']=-74
  move()
  hold(65)
  near(r.minRSSI,-74,0,'strongest antenna')
  stale['2RSS']=true
  stale.GSpd,stale.GAlt=true,true
  samples.GAlt,samples.GSpd,samples.Hdg=850,168,281
  samples.GPS={lat=24.5005,lon=121.25}
  hold(45)
  near(r.lat,24.5005,.000001,'GPS remains valid without fresh speed or height')
  assert(not r.course and not r.speed,'stale speed must not imply a heading')
  metrics(r)
  stale={}
  samples.GSpd,samples.GAlt,samples.Hdg=2,140,110
  hold(20)
  assert(not r.course,'course shown below minimum speed')
  samples.GSpd,samples.Hdg=10,360
  hold(20)
  near(r.course,0,.001,'north')
  land()
end
function cases.clock_reset()
  init()
  arm() move() hold(400)
  land()
  assert(w.nav.summary)
  now=1
  step(0)
  assert(not w.nav.active and not w.nav.summary and not w.nav.map,'clock reset retained stale navigation')
end
function cases.track_storage()
  init()
  local r=arm()
  for i=1,190 do
    samples.GPS={lat=24.5+i*.00003,lon=121.25}
    samples.RxBt=i==12 and 13.6 or 15.9
    step(55)
  end
  assert(r.count<=56 and #r.xs<=56 and #r.ys<=56,'unbounded track')
  assert(r.vc<=80 and #r.volt<=80,'unbounded voltage')
  near(r.minV,13.6,.01,'sag survived downsampling')
  near(r.maxDist,633.8,2,'max distance survived trail rollover')
  near(r.lat,24.5057,.000001,'most recent fix survived rollover')
  step(5,ENTER,nil,'long-trail')
  samples.Sats=2
  hold(220)
  samples.GPS={lat=24.503,lon=121.25}
  samples.Sats=9
  hold(40)
  assert(r.gpsGap and not r.joins[r.tail],'false line across GPS outage')
  land()
  step(5,nil,nil,'long-flight')
end
function cases.empty_telemetry()
  init(1,true)
  samples.Capa,samples.RxBt,samples.Curr,samples['1RSS']=nil,nil,nil,nil
  samples.Ptch,samples.Roll,samples.Yaw=nil,nil,nil
  arm()
  hold(240)
  local r=land()
  assert(not r.minV and not r.minCV and not r.peak and not r.minRSSI,'fabricated values')
  step(5,nil,nil,'missing-values')
  dismiss()
end
function cases.units()
  UNIT_MPH,UNIT_KTS,UNIT_METERS_PER_SECOND,UNIT_FEET_PER_SECOND=123,124,125,126
  UNIT_FEET,UNIT_METERS,UNIT_KMH=127,128,129
  for _,pair in ipairs({{UNIT_MPH,1.609344},{UNIT_KTS,1.852},{UNIT_METERS_PER_SECOND,3.6},
                        {UNIT_FEET_PER_SECOND,1.09728},{UNIT_KMH,1}}) do
    local units={GSpd=pair[1],GAlt=UNIT_FEET}
    getFieldInfo=function(k) if ids[k] then return {id=ids[k],unit=units[k]} end end
    init()
    local r=arm()
    samples.GSpd,samples.GAlt=15,237
    hold(120)
    land()
    near(r.maxSpeed,15*pair[2],.01,'convert speed')
    near(r.maxAlt,30.48,.01,'convert feet')
  end
end
function cases.missing_navigation_module()
  local load=loadScript
  function loadScript(path,...)
    if string.match(path,'nav.lua$') then return nil end
    return load(path,...)
  end
  samples={RQly=99,TxBt=7.2,Roll=0,Ptch=0,FM='AIR',RxBt=16,ch5=1024,thr=-1024}
  options={Theme=1}
  app=dofile(root..'/WIDGETS/Solis3/main.lua')
  w=app.create({x=0,y=0,w=320,h=240},options,"/WIDGETS/Solis3/")
  step(5,ENTER,nil,'fallback')
  assert(w.d.armed and not w.nav,'HUD fallback missing')
end
return cases
