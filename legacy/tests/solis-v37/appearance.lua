-- Continuation of the read-only desktop fixture, instrument actual LCD calls.
EVT_VIRTUAL_ENTER,EVT_TOUCH_TAP=401,402
local originalRGB=lcd.RGB
if compact then
  -- Simulate 565 quantization on both calls without changing the desktop display.
  function lcd.RGB(r,g,b)
    local col=originalRGB(r,g,b)
    return col & 0xf8fcf8
  end
end
local current=0
local reads=0
COLOR_THEME_FOCUS,COLOR_THEME_PRIMARY2=117,182
function lcd.getColor(key)
  reads=reads+1
  local color=schemes[current]
  if key==COLOR_THEME_FOCUS then return lcd.RGB(color[1]) end
  if key==COLOR_THEME_PRIMARY2 then return lcd.RGB(color[2]) end
  return 0
end
local bitmapDraw=lcd.drawBitmap
local rest,rep,nav,night,coast,scope
function lcd.drawBitmap(b,x,y,scale)
  local name=string.match(b.path,'/([^/]+)%.png$')
  if string.match(name,'^rest%d$') then
    assert(x==0 and y==0 and b.w==320 and b.h==240,'wrong standby size or origin')
    rest=name
  elseif string.match(name,'^rep%d$') then rep=name
  elseif string.match(name,'^nav%d$') then nav=name
  elseif name=='night' or string.match(name,'^n%d$') then night=name
  elseif name=='coast' or string.match(name,'^c%d$') then coast=name
  elseif name=='scope' or string.match(name,'^s%d$') then scope=name end
  if scale then return bitmapDraw(b,x,y,scale) end
  return bitmapDraw(b,x,y)
end
local glyphs,rows={},{}
for _,font in ipairs({uiA,tinyA}) do
  for k,v in pairs(font) do glyphs[v]=string.char(k) end
end
for k,v in pairs(wordsA) do glyphs[v]=k end
local maskDraw=lcd.drawBitmapPattern
function lcd.drawBitmapPattern(b,x,y,c)
  if drawing and glyphs[b] then
    rows[y]=(rows[y] or '')..glyphs[b]
    if rest and y==220 and x>=30 and x<=110 then
      assert(c==lcd.RGB(255,195,84),'standby link caption was not yellow')
    end
  end
  maskDraw(b,x,y,c)
end
local function expectText(word)
  for _,row in pairs(rows) do if string.find(row,word,1,true) then return end end
  error('missing visible caption '..word)
end
local file='tracker-01.yml'
function model.getInfo() return {name=modelName,filename=file} end
for _,key in ipairs({'GPS','Sats','GAlt','GSpd','Hdg','ch9','lamp'}) do
  keys[#keys+1]=key ids[key]=#keys
end
local stale=false
function getSourceValue(key)
  local v=getValue(key)
  local name=keys[key] or key
  return v,v~=nil,not (name=='FM' and stale)
end
local widget,w,options
local function new(theme,arm,channel)
  stale,modelName,file=false,'Seeker 3','tracker-01.yml'
  now,rssi=0,0
  samples={TxBt=7.96,ele=0,rud=0,ail=0,thr=-1024,ch5=-1024,ch9=-1024,lamp=0}
  samples['ch'..(channel or 5)]=arm and 1024 or -1024
  options={Theme=theme,Cells=4,ArmCH=channel or 0,LampTest=ids.lamp}
  widget=dofile(root..'/WIDGETS/Solis3/main.lua')
  w=widget.create({w=320,h=240,x=0,y=0},options,"/WIDGETS/Solis3/")
end
local function connect(fm)
  rssi=87
  samples.FM,samples.RQly,samples.RxBt,samples.Curr,samples.Capa=fm,99,16.2,3.8,157
  samples.RSNR,samples['1RSS'],samples.TPWR,samples.RFMD=11,-67,100,8
  samples.Ptch,samples.Roll,samples.Yaw=0,0,0
  samples.Sats,samples.GPS,samples.GAlt,samples.GSpd=10,{lat=24.5,lon=121.25},113,12
end
local function unplug()
  rssi=0
  for _,k in ipairs({'FM','RQly','RxBt','Curr','Capa','GPS','Sats','1RSS','Roll','Ptch'}) do samples[k]=nil end
end
local function step(ticks,expect,page,theme,event)
  now=now+ticks
  drawing=page~=nil
  if drawing then rows={} clearScreen() end
  rest,rep,nav,night,coast,scope=nil,nil,nil,nil,nil,nil
  widget.refresh(w,event or 0,event and {x=150,y=115} or nil)
  assert(reads==0,'Solis read the system palette')
  assert(w.driver and applied>0,'missing LED driver')
  if expect~=nil then
    assert((rest~=nil)==expect,string.format('t=%d expected standby=%s observed %s',now,tostring(expect),tostring(rest)))
  end
  if page then
    local id=skins[theme]
    assert(w.d.theme==id,string.format('t=%d expected theme=%d got=%d',now,theme,w.d.theme+1))
    for _,row in pairs(rows) do
      assert(not string.find(row,'LINK HOLD',1,true),'removed LINK HOLD legend returned')
      if w.d.lost and not w.d.test and not w.sim then
        assert(not string.find(row,'FAILSAFE',1,true) or w.d.fs,'dashboard indicator on offline page')
      end
    end
    if rest or page=='legacy' then
      for _,y in ipairs({220,221}) do
        local row=rows[y] or ''
        assert(not string.find(row,'ARM HIGH',1,true),'cold-start ARM HIGH on standby')
        assert(not string.find(row,'KEYS',1,true),'SW6 hint remained on standby')
      end
    end
    if page=='rest' or page=='hazard' then
      assert(rest=='rest'..id and w.d.lost and not night and not rep and not nav,'wrong standby asset')
      assert(not w.nav.summary and not w.nav.map and not w.nav.partial and not w.nav.stats,'page covered standby')
      expectText(w.d.beforeLink and 'NO LINK' or 'TELEM LOST')
      if page=='hazard' then
        assert(w.nav.hazard and not w.nav.restOK,'standby cleared unresolved link loss')
      else
        assert(not w.nav.active,'airborne connection marked safe')
        expectText(w.nav.finished and w.nav.run and 'LAST' or 'STANDBY')
      end
    elseif page=='rep' then
      assert(rep=='rep'..id and w.nav.summary,'wrong summary asset')
    elseif page=='live' then
      local n=w.nav
      assert(rep=='rep'..id and not w.d.lost and n.active and n.stats,'missing live stats')
      assert(not n.finished and not n.run.endAt and not n.summary and not n.map and not n.partial,'live stats finalized a flight')
      expectText('FLIGHT DATA')
      expectText('LIVE')
    elseif page=='nav' then
      assert(nav=='nav'..id and w.nav.map,'wrong map asset')
    elseif page=='hud' then
      assert(not w.d.lost and not rest and not nav and not rep and not w.nav.map and not w.nav.summary,'dashboard without link')
    elseif page=='legacy' then
      assert(night==(id==0 and 'night' or 'n'..id),'wrong inset for theme '..theme)
      expectText('SD ART')
      expectText(w.d.beforeLink and 'NO LINK' or 'TELEM LOST')
    elseif page=='sim' then
      assert(coast==(id==0 and 'coast' or 'c'..id),'wrong SIM background for theme '..theme)
      assert(scope==(id==0 and 'scope' or 's'..id),'wrong SIM scope for theme '..theme)
    end
    checkPage(page,id)
  end
  drawing=false
end
local function hold(duration,expect)
  for t=5,duration,5 do step(5,expect) end
end
local function takeoff()
  connect('AIR*')
  step(5,false)
  hold(110,false)
  samples.FM,samples.ch5='AIR',1024
  hold(155,false)
  assert(w.nav.active and w.d.armed)
end
local function landed()
  samples.FM,samples.ch5='ANGL*',-1024
  hold(130,false)
  assert(w.nav.summary and not w.nav.active)
end
local function close()
  samples.ele=0
  hold(30,false)
  samples.ele=1024
  hold(20,nil)
  assert(not w.nav.summary and not w.nav.map,'did not dismiss')
  samples.ele=0
end
local function late(theme)
  hold(650)
  step(5,true,'rest',theme)
end
local tests={}
function tests.startup(theme)
  current=theme%themeCount+1
  new(theme)
  step(0,true,'rest',theme)
  hold(275,true)
  step(5,true,'rest',theme)
  connect('ANGL*')
  step(5,false,'hud',theme)
  assert(not w.d.lost and w.d.fmDisarmed,'no immediate connection')
  unplug()
  late(theme)
end
function tests.normal(theme)
  new(theme)
  takeoff()
  landed()
  local record=w.nav.run
  unplug()
  step(5,true,'rest',theme)
  hold(730,true)
  assert(record==w.nav.run and w.nav.finished,'power removal dropped the report')
  step(5,false,'rep',theme,EVT_VIRTUAL_ENTER)
  close()
  late(theme)
  connect('AIR')
  step(5,false,'hud',theme)
  assert(w.nav.active,'armed reconnect')
end
function tests.hazards(theme)
  for _,fm in ipairs({'AIR','!FS!','WAIT','BADMODE','',0,'stale','absent'}) do
    new(theme)
    connect('AIR*')
    hold(100,false)
    samples.FM=fm
    if fm=='stale' then samples.FM='AIR*' stale=true end
    if fm=='absent' then samples.FM=nil end
    hold(360,false)
    unplug()
    step(5,true,'hazard',theme)
    hold(920,true)
    assert(not w.nav.summary,'false landing')
    step(5,true,'hazard',theme)
  end
end
function tests.arm_high(theme)
  for _,channel in ipairs({5,9}) do
    new(theme,true,channel)
    step(0,true,'rest',theme)
    assert(w.d.beforeLink and w.d.txArmOn)
    hold(450,true)
    connect('ANGL*')
    hold(145,false)
    -- A constant high output accompanying confirmed FC disarm is a
    -- valid parked level. A subsequent change must still veto recovery.
    unplug()
    hold(640,true)
    step(5,true,'rest',theme)
    assert(w.d.txArmOn and w.nav.offLevel==true and w.nav.restOK)
    for _,row in pairs(rows) do assert(not string.find(row,'ARM HIGH',1,true)) end
    samples['ch'..channel]=-1024
    step(5,true,'hazard',theme)
    samples['ch'..channel]=1024
    hold(120,true)
    assert(w.nav.hazard and not w.nav.restOK,'local channel released loss alarm')
    connect('ANGL*')
    hold(110,false)
    samples['ch'..channel]=-1024
    hold(20,false)
    unplug()
    hold(640,true)
    step(5,true,'hazard',theme)
  end
  new(theme)
  step(0,true)
  samples.ch5=1024
  step(5,true,'rest',theme)
  hold(100,true)
end
function tests.armed_unplug(theme)
  new(theme)
  takeoff()
  local r=w.nav.run
  step(5,false,'nav',theme,EVT_VIRTUAL_ENTER)
  unplug()
  step(5,true,'hazard',theme)
  samples.ch5=-1024
  hold(1500,true)
  step(5,true,'hazard',theme)
  assert(w.nav.run==r and not r.endAt and r.gap,'standby invented a completed flight')
  assert(w.nav.active and not w.nav.summary,'local switch disarmed on loss')
  connect('AIR')
  step(5,false)
  hold(60,false)
  landed()
  close()
  unplug()
  late(theme)
end
function tests.model_change(theme)
  new(theme)
  takeoff()
  landed()
  unplug()
  hold(450,true)
  local old=w.nav.run
  file='different-file-same-name.yml'
  hold(125)
  assert(w.d.modelKey==file and w.nav.run~=old and not w.nav.summary,'different model inherited summary')
  late(theme)
  takeoff()
  unplug()
  samples.ch5=-1024
  hold(370,true)
  local abandoned=w.nav.run
  file='third.yml'
  hold(120)
  assert(w.d.modelKey==file and not w.nav.active and w.nav.run~=abandoned,'different model inherited armed flight')
  late(theme)
end
function tests.test_and_sim(theme)
  new(theme)
  samples.lamp=1024
  hold(140,false)
  samples.lamp=0
  modelName,file='SIM','sim.yml'
  hold(110)
  step(5,false,'sim',theme)
  assert(w.sim,'SIM page missing')
  options.Theme=theme%themeCount+1
  widget.update(w,options)
  samples.ail,samples.rud,samples.thr=580,-950,430
  step(10,false,'sim',options.Theme)
  options.Theme=theme
  widget.update(w,options)
  step(10,false,'sim',theme)
  connect('AIR*')
  step(5,false,'hud',theme)
  assert(not w.sim and not w.d.lost,'SIM obscured a live connection')
end
local function cycle(page,manual)
  for _,i in ipairs({1,2,3,4,5,6,1,-1,-2,-3,-4,0}) do
    current=i
    hold(110,page=='rest')
    step(5,page=='rest',page,manual)
  end
end
function tests.independent(theme)
  current=3
  new(theme)
  -- An old options table must have no effect, even when the old flag was set.
  options.SysSync=1
  widget.update(w,options)
  step(0,true,'rest',theme)
  hold(110,true)
  step(5,true,'rest',theme)
  cycle('rest',theme)
  takeoff()
  local active=w.nav.run
  step(5,false,'nav',theme,EVT_TOUCH_TAP)
  cycle('nav',theme)
  assert(w.nav.run==active and w.nav.active,'map palette change lost active flight')
  step(5,false,nil,nil,EVT_TOUCH_TAP)
  landed()
  cycle('rep',theme)
  assert(w.nav.run==active and w.nav.summary,'palette change lost frozen record')
  step(5,false,'nav',theme,EVT_TOUCH_TAP)
  cycle('nav',theme)
  step(5,false,'rep',theme,EVT_TOUCH_TAP)
  unplug()
  step(5,true,'rest',theme)
  cycle('rest',theme)
end
function tests.fallback(theme)
  current=theme%themeCount+1
  new(theme)
  step(0,true,'rest',theme)
  lcd.getColor=nil
  new(theme)
  step(0,true,'rest',theme)
  COLOR_THEME_FOCUS,COLOR_THEME_PRIMARY2=nil,nil
  new(theme)
  step(0,true,'rest',theme)
end
function tests.vista(theme)
  -- Preserve both the old named preference and slot 19 on upgraded models.
  keys[#keys+1]='SW6'
  ids.SW6=#keys
  function getVersion() return '2.12','HRS-V12' end
  new(theme)
  samples.SW6=-1024
  local hint=widget.options[19]
  assert(hint[1]=='KeyHint' and hint[2]==BOOL and hint[3]==1,'unexpected legacy option slot')
  assert(widget.options[20][1]=='NoKeys','shifted six-key opt-out')
  local function set(enabled)
    options.Vista,options.KeyHint=enabled,enabled
    widget.update(w,options)
    step(5,true,'rest',theme)
  end
  set(0)
  hold(105,true)
  samples.SW6=1024
  step(5,true,'help',theme)
  expectText('QUICK KEYS')
  samples.SW6=-1024
  step(5,true)
  set(true)
  set(false)
  set(1)
  takeoff()
  options.Vista=0
  widget.update(w,options)
  landed()
  local recorded=w.nav.run
  step(5,false,'nav',theme,EVT_TOUCH_TAP)
  assert(w.nav.summary and w.nav.map,'missing flight map before unplug')
  unplug()
  step(5,true,'rest',theme)
  hold(410,true)
  assert(w.nav.run==recorded and w.nav.finished,'lost flight when closing offline map')
  set(0)
  set(false)
  set(1)
  for _,name in ipairs({'SW1','SW2','SW3'}) do
    keys[#keys+1]=name ids[name]=#keys samples[name]=-1024
  end
  for _,enabled in ipairs({true,false,0,1}) do
    set(enabled)
    local function press(key,page)
      samples[key]=1024
      step(5,page=='rest',page,theme)
      samples[key]=-1024
      step(5,page=='rest',page,theme)
    end
    for _,key in ipairs({'SW2','SW3'}) do
      local page=key=='SW2' and 'nav' or 'rep'
      press(key,page)
      press('SW6',page)
      expectText('QUICK KEYS')
      if enabled==true or enabled==1 then expectText('PRESS 6 TO CLOSE')
      else assert(not rows[85] or not string.find(rows[85],'PRESS 6 TO CLOSE',1,true),'disabled close hint') end
      press('SW6',page)
      assert(not w.d.helpUntil,'help toggle')
      press('SW1','rest')
    end
  end
end
function tests.recall(theme)
  SWITCH=19
  local down=false
  function getSwitchValue(k) assert(k==37) return down end
  new(theme)
  options.MapKey=37
  widget.update(w,options)
  step(0,true,'rest',theme)
  takeoff()
  landed()
  local record=w.nav.run
  unplug()
  step(5,true,'rest',theme)
  for _,tap in ipairs({EVT_TOUCH_TAP,EVT_VIRTUAL_ENTER}) do
    step(5,false,'rep',theme,tap)
    assert(w.nav.run==record and not w.nav.map,'report recall replaced previous flight')
    step(5,false,'nav',theme,tap)
    step(5,false,'rep',theme,tap)
    close()
    step(5,true,'rest',theme)
  end
  down=true
  step(5,false,'nav',theme)
  hold(60,false)
  assert(w.nav.map and not w.nav.summary,'switch opened summary instead of map')
  down=false
  hold(40,false)
  down=true
  step(5,true,'rest',theme)
  assert(w.nav.run==record,'map discarded last flight')
  down=false
  file='same-name-no-old-flight.yml'
  hold(130)
  assert(w.nav.run==nil and w.nav.summary~=true,'old session crossed models')
  step(5,true,'rest',theme,EVT_VIRTUAL_ENTER)
  assert(not w.nav.map and w.nav.summary~=true,'old summary recalled in new model')
end
function tests.last_packet(theme)
  for _,fm in ipairs({'AIR*','WAIT','!FS!','OTHER',0}) do
    new(theme)
    connect('ANGL*')
    hold(105,false)
    samples.FM=fm
    stale=fm=='AIR*'
    step(5,false)
    unplug()
    hold(500,true)
    step(5,true,'hazard',theme)
  end
end
function tests.live_data(theme)
  keys[#keys+1]='SW3'
  ids.SW3=#keys
  function getVersion() return '2.12','HRS-V12' end
  new(theme)
  samples.SW3=-1024
  takeoff()
  local r=w.nav.run
  local function live(caption)
    step(5,false,'live',theme)
    assert(w.nav.run==r,'view replaced active flight')
    assert(rows[224] and string.find(rows[224],caption,1,true),
           'expected '..caption..' in live footer, got '..tostring(rows[224]))
    return rows[224]
  end
  samples.SW3=1024
  local stable=live('ARMED')
  samples.SW3=-1024
  -- Changing only FM availability every 50 ms should not make LIVE blink.
  for i=1,12 do
    if i%2==0 then samples.FM='AIR' else samples.FM=nil end
    assert(live('ARMED')==stable,'missing FM caused footer flicker')
  end
  stale=true
  live('ARMED')
  samples.ch5=-1024
  live('ARM --')
  samples.ch5=1024
  live('ARM --')
  stale=false
  live('ARMED')
  samples.FM=nil
  hold(85,false)
  live('ARMED')
  live('ARM --')
  samples.FM='AIR'
  live('ARMED')
  samples.RxBt=12.4
  live('CRITICAL BAT')
  samples.RxBt=16.2
  samples.RQly=23
  live('LOW LINK')
  samples.RQly=98
  unplug()
  step(5,true,'hazard',theme)
  assert(w.nav.run==r and w.nav.active and r.gap and not r.endAt,'offline transition altered live data')
  connect('AIR')
  step(5,false,'hud',theme)
  assert(w.nav.run==r and w.nav.active,'resumed flight lost record')
  samples.SW3=1024
  live('LINK GAP')
  landed()
  step(5,false,'rep',theme)
  assert(w.nav.run==r and r.endAt and not w.nav.stats,'live data blocked landing report')
end
function tests.fail_safe_recheck(theme)
  new(theme)
  connect('!FS!')
  hold(50,false)
  connect('AIR*')
  hold(10,false)
  unplug()
  hold(120,true)
  step(5,true,'hazard',theme)
  connect('AIR*')
  hold(55,false)
  unplug()
  late(theme)
end
function tests.partial_install(theme)
  new(theme)
  local open=Bitmap.open
  function Bitmap.open(path)
    if string.match(path,'/rest%d%.png$') then return nil end
    return open(path)
  end
  step(0,false,'legacy',theme)
  hold(120,false)
  connect('AIR*')
  step(5,false,'hud',theme)
  hold(110,false)
  unplug()
  step(5,false,'legacy',theme)
end
function tests.motion(theme)
  for _,still in ipairs({0,1,true}) do
    new(theme)
    options.Still=still
    widget.update(w,options)
    for _,time in ipairs({0,61,159,160,215,274,275,378,379,642,643,1119,1120,1317,1689,1690}) do
      step(time-now,true,'rest',theme)
      motionCheck(theme,now,still==0)
    end
  end
end
function tests.map_controls(theme)
  new(theme)
  options.MapKey=ids.ch9
  samples.ch9=1024
  widget.update(w,options)
  step(0,true,'rest',theme)
  hold(45,true)
  samples.ch9=-1024
  hold(30,true)
  samples.ch9=1024
  step(5,true,'rest',theme)
  hold(35,true)
  samples.ch9=-1024
  hold(35,true)
  samples.ch9=1024
  step(5,true,'rest',theme)
  step(5,true,'rest',theme,EVT_VIRTUAL_ENTER)
  assert(not w.nav.map and w.d.beforeLink)
  step(5,true,'rest',theme,EVT_TOUCH_TAP)
  assert(not w.nav.summary,'key recalled non-existent summary')
  samples.ch9=-1024
  hold(25,true)
  takeoff()
  samples.ch9=1024
  step(5,false,'nav',theme)
  hold(30,false)
  samples.ch9=-1024
  hold(30,false)
  samples.ch9=1024
  step(5,false,'hud',theme)
  assert(w.nav.active and not w.nav.map and not w.nav.summary)
end
function tests.attitude(theme)
  new(theme)
  takeoff()
  local function pose(p,r,page)
    samples.Ptch,samples.Roll=math.rad(-p),math.rad(r)
    step(5,false,page,theme)
    assert(math.abs(w.d.camP-p)<.001 and math.abs(w.d.camR-r)<.001,'camera rotation')
    assert(w.d.armed and w.nav.active,'lost flight on attitude change')
  end
  pose(72,0,'pitch-up')
  pose(89,90,'vertical')
  pose(-72,0,'pitch-down')
  pose(0,180,'inverted')
  pose(0,-90,'knife-edge')
  pose(0,0,'level')
  assert(w.d.hasHorizon,'no horizon at level attitude')
  samples.Ptch=-math.rad(15)
  options.CamTilt=30
  widget.update(w,options)
  step(5,false,'camera',theme)
  assert(math.abs(w.d.camP-45)<.001,'camera tilt not applied')
end
-- Exercise real SW4/SW5 edges and EdgeTX's in-place option updates.
function tests.default_theme(theme)
  local other=theme%themeCount+1
  local back=(theme-2)%themeCount+1
  local third=other%themeCount+1
  for _,name in ipairs({'SW4','SW5'}) do
    keys[#keys+1]=name
    ids[name]=#keys
  end
  function getVersion() return '2.12','HRS-V12' end
  current=third
  new(theme)
  local zone={w=320,h=240,x=0,y=0}
  local function show(page,expect)
    step(5,page=='rest',page,expect)
  end
  local function key(name,page,expect)
    local saved=options.Theme
    samples[name]=1024
    show(page,expect)
    samples[name]=-1024
    step(5)
    assert(options.Theme==saved,'key altered the stored theme')
  end
  local function enter(name,path,settings,page)
    modelName,file,options=name,path,settings
    w=widget.create(zone,options,'/WIDGETS/Solis3/')
    assert(w.d.theme==skins[options.Theme],'model inherited a different palette')
    samples.SW4,samples.SW5=-1024,-1024
    show(page,options.Theme)
  end
  -- No palette takeover at power-up, including a latched key at startup.
  samples.SW4,samples.SW5=-1024,1024
  show('rest',theme)
  samples.SW5=-1024
  hold(210,true)
  show('rest',theme)
  key('SW4','rest',back)
  options.Still=1
  widget.update(w,options)
  hold(125,true)
  show('rest',back)
  -- An in-place edit takes priority over SW4.
  options.Theme=other
  widget.update(w,options)
  assert(w.d.theme==skins[other],'model default ignored in same options table')
  hold(205,true)
  show('rest',other)
  key('SW5','rest',third)
  hold(155,true)
  show('rest',third)
  -- Even a reused instance with an identical display name must reset.
  file='model-copy.yml'
  hold(110,true)
  show('rest',other)
  local flight=options
  local simulator={Theme=theme,SysSync=1,Cells=4}
  key('SW4','rest',theme)
  enter('SIM','sim.yml',simulator,'sim')
  key('SW5','sim',other)
  hold(145,false)
  show('sim',other)
  options.Theme=back
  widget.update(w,options)
  show('sim',back)
  key('SW4','sim',(back-2)%themeCount+1)
  enter('Seeker 3','model-copy.yml',flight,'rest')
  key('SW4','rest',theme)
  enter('SIM','sim.yml',simulator,'sim')
  -- A menu theme change must leave the SIM default and its preview alone.
  current=other
  hold(105,false)
  show('sim',back)
  key('SW5','sim',theme)
  current=third
  hold(105,false)
  show('sim',theme)
  enter('Seeker 3','model-copy.yml',flight,'rest')
  options.SysSync=0
  widget.update(w,options)
  step(5,true)
  current=third
  key('SW5','rest',third)
  hold(110,true)
  show('rest',third)
  enter('Seeker 3','model-copy.yml',flight,'rest')
  assert(flight.Theme==other and simulator.Theme==back)
end

function tests.key_slots(theme)
  keys[#keys+1]='SW5'
  ids.SW5=#keys
  function getVersion() return '2.12','HRS-V12' end
  new(theme)
  for _,off in ipairs({0,1}) do
    for _,hint in ipairs({0,1}) do
      for _,sec in ipairs({0,1,5}) do
        options.NoKeys,options.KeyHint,options.TipSec=off,hint,sec
        samples.SW5=-1024
        w=widget.create({w=320,h=240,x=0,y=0},options,'/WIDGETS/Solis3/')
        step(5,true)
        assert(w.d.keyHint==(hint==1))
        samples.SW5=1024
        step(5,true)
        if off==1 then
          assert(w.d.theme==skins[theme] and not w.d.noteUntil)
        else
          assert(w.d.theme==skins[theme%themeCount+1])
          assert(w.d.noteUntil-now==(sec==0 and 140 or sec*100))
        end
      end
    end
  end
end

function tests.options(theme)
  new(theme)
  local item=widget.options[16]
  assert(item[2]==VALUE and widget.translate(item[1],'EN')=='Default Theme','missing default setting')
  assert(widget.translate('Solis3','EN')==nil and widget.options[18][1]=='TipSec','settings compatibility')
  for _,v in ipairs(widget.options) do assert(v[1]~='SysSync','retired switch present') end
  assert(widget.options[18][2]==VALUE and widget.options[18][3]==0,'slot 18 must reset')
  assert(widget.options[19][1]=='KeyHint' and widget.options[20][1]=='NoKeys')
  assert(item[1]=='Theme' and item[3]==1 and item[4]==1 and item[5]==themeCount,'theme range or position')
  step(0,true,'rest',theme)
  for _,value in ipairs({0,themeCount+2,-1,1.5,false,'2'}) do
    options.Theme=value
    widget.update(w,options)
    step(5,true,'rest',1)
  end
  options.Theme=7
  widget.update(w,options)
  step(5,true)
  assert(w.d.theme==0 or w.d.theme==6,'legacy slot 7 did not map safely')
  step(5,true,'rest',w.d.theme==0 and 1 or 6)
  options.Theme=nil
  widget.update(w,options)
  step(5,true,'rest',1)
end
function tests.retheme_cache(theme)
  new(theme)
  options.Still=1
  widget.update(w,options)
  takeoff()
  samples.Ptch,samples.Roll=math.rad(-13),math.rad(-29)
  local flight=w.nav.run
  for _,target in ipairs({theme,theme%themeCount+1,theme}) do
    options.Theme=target
    widget.update(w,options)
    step(5,false,'cache',target)
    assert(w.nav.active and w.nav.run==flight,'switching colors abandoned active flight')
  end
end
function tests.missing_bitmaps(theme)
  Bitmap.open=function() return nil end
  new(theme)
  step(0,false,'fallback',theme)
  expectText('SD ART')
  expectText('NO LINK')
  takeoff()
  step(5,false,'fallback',theme,EVT_VIRTUAL_ENTER)
  assert(w.nav.active and w.nav.map,'no fallback map')
  landed()
  step(5,false,'fallback',theme)
  assert(w.nav.summary and not w.nav.map,'no fallback summary')
  expectText('DISARMED')
  close()
  unplug()
  step(5,false,'fallback',theme)
  expectText('TELEM LOST')
  expectText('LAST')
end
return tests
