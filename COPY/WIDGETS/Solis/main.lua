-- SOLIS / 2.4.4   EdgeTX 320 x 240   Betaflight + ExpressLRS 3.x
-- Derived from V12FlightTest 1.1 by Lucas Weakley (MIT). See LICENSE.txt.
-- Rendered at native resolution. No changes to model, outputs or radio settings.
local NAME = "Solis"
local options = {
  { "LQWarn", VALUE, 70, 0, 100 },
  { "LQCrit", VALUE, 40, 0, 100 },
  { "VWarn",  VALUE, 350, 280, 420 }, -- centivolts/cell
  { "VCrit",  VALUE, 330, 280, 420 },
  { "Cells",  VALUE, 0, 0, 8 },       -- 0 = auto detect
  { "BatAlarm", BOOL, 1 },              -- battery audio warnings on/off
  { "LampTest", SOURCE, 0 },              -- switch/logical switch; active above center
  { "Still", BOOL, 0 },              -- 1 freezes decorative motion only
  { "CamTilt", VALUE, 0, 0, 60 },     -- degrees above airframe forward
  { "NoChime", BOOL, 0 },             -- quiet arm/link FX, leaves BatAlarm alone
  { "LinkSnd", BOOL, 0 },             -- opt in if not using system voice prompts
  { "SoundSet", VALUE, 1, 1, 5 },    -- paired ARM + DISARM
  { "NoLED", BOOL, 0 },              -- disable auto lights when using a separate driver
  { "RawPitch", BOOL, 0 },          -- only for sensors reporting nose-up positive
  { "ArmCH", VALUE, 0, -1, 16 },        -- 0 = CH5, -1 = no local stick hint, otherwise channel number
}


local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local fmt, byte = string.format, string.byte
local function clamp(x,a,b) return max(a,min(b,x)) end
local function round(x) return floor(x+0.5) end
local function opt(w,k,default)
  if w.options and w.options[k]~=nil then return w.options[k] end
  return default
end
local rgb,rect,mask,tri = lcd.RGB,lcd.drawFilledRectangle,lcd.drawBitmapPattern,lcd.drawFilledTriangle
local C = {
  base=rgb(9,13,24), head=rgb(15,21,36), panel=rgb(20,28,45),
  text=rgb(246,246,238), muted=rgb(175,191,212), dim=rgb(125,145,175),
  rail=rgb(46,58,80), green=rgb(101,239,191), red=rgb(255,89,86),
  amber=rgb(255,195,84), gold=rgb(255,170,97), pale=rgb(255,237,166),
  sea=rgb(98,214,255), purple=rgb(188,173,255),
  ice=rgb(193,222,250), cyanBg=rgb(17,46,65), greenBg=rgb(12,49,49),
  indigo=rgb(40,38,68), redBg=rgb(68,20,32), amberBg=rgb(65,40,22),
  black=rgb(7,10,20), shadow=rgb(41,37,63), eclipse=rgb(255,214,115)
}
local mint = {rgb(9,175,167),rgb(15,190,169),rgb(26,206,173),rgb(55,224,177),
              rgb(84,235,179),rgb(111,244,181),rgb(148,251,186),rgb(181,255,190)}
local RF_RATE = {[0]=4,25,50,100,100,150,200,250,333,500,250,500,500,1000,50,200,500,1000,1000,1000}
for i=0,19 do local rate=RF_RATE[i] if rate>19 then RF_RATE[rate]=rate end end
local RF_SENSITIVITY = {
  [1]=-123,[2]=-115,[3]=-117,[4]=-112,[5]=-112,[6]=-112,[7]=-108,
  [8]=-105,[9]=-105,[10]=-104,[11]=-104,[12]=-104,[13]=-104,
  [14]=-112,[16]=-101,[17]=-101,[19]=-101
}
local FLRC_MODE = {[10]=true,[11]=true,[12]=true,[13]=true}
local function lqSignalColor(value)
  if value == nil then return C.dim end
  if value < 60 then return C.red end
  if value < 90 then return C.amber end
  return C.green
end

local function snrSignalColor(value, rate, rfmd)
  if value == nil then return C.dim end
  -- ELRS FLRC modes report SNR as 0, so it cannot be meaningfully graded.
  if rfmd and FLRC_MODE[rfmd] then return C.dim end
  local bad, good = 0, 8.5
  if rate == 500 or rate == 333 then bad, good = 5, 9.5
  elseif rate == 250 then bad, good = 3, 8.5
  elseif rate == 150 or rate == 100 then bad, good = 0, 8.5
  elseif rate == 50 then bad, good = -1, 6.5
  elseif rate == 200 then bad, good = 1, 3
  elseif rate == 25 then bad, good = -3, 0.5 end
  if value < bad then return C.red end
  if value < good then return C.amber end
  return C.green
end

local function rssiSignalColor(value, rfmd, rate)
  if value == nil then return C.dim end
  local limit = rfmd and RF_SENSITIVITY[rfmd] or nil
  if not limit then
    if rate == 500 or rate == 333 then limit = -105
    elseif rate == 250 then limit = -108
    elseif rate == 200 or rate == 150 or rate == 100 then limit = -112
    elseif rate == 50 then limit = -115
    elseif rate == 25 then limit = -123
    else limit = -108 end
  end
  -- Red inside 5 dB of the sensitivity limit; amber from 5-10 dB margin.
  if value <= limit + 5 then return C.red end
  if value < limit + 10 then return C.amber end
  return C.green
end



local TX_LION_CURVE = {
  {4.20,100},{4.10,90},{4.00,80},{3.90,70},{3.80,60},{3.70,50},
  {3.65,40},{3.60,30},{3.50,20},{3.40,10},{3.30,5},{3.20,0},
}

local function txBatteryPercent(v)
  if not v or v <= 0 then return nil end
  if v > 20 then v = v / 10 end
  local cells = 2 -- HelloRadio V12 uses a 2-cell Li-Ion pack.
  local cv = v / cells
  if cv >= TX_LION_CURVE[1][1] then return 100 end
  for i = 1, #TX_LION_CURVE - 1 do
    local a, b = TX_LION_CURVE[i], TX_LION_CURVE[i+1]
    if cv >= b[1] then
      local f = (cv - b[1]) / (a[1] - b[1])
      return clamp(math.floor(b[2] + f * (a[2] - b[2]) + 0.5), 0, 100)
    end
  end
  return 0
end

-- Resolve accessory WAVs when the widget is created/edited, not at the edge.
-- EdgeTX playFile's second argument is volume. Leave the system queue intact.
local function wav(name)
  if not playFile then return nil end
  local path="/SOUNDS/SOLIS/"..name..".wav"
  if fstat then
    local ok,entry=pcall(fstat,path)
    if ok and entry then return path end
  elseif name~="slow" then return path end
end
local function prepare(w)
  local n=clamp(round(opt(w,"SoundSet",1)),1,5)
  local ending=n>1 and tostring(n) or ""
  local a,b=wav("sarm"..ending),wav("sdis"..ending)
  if n>1 and (not a or not b) then a,b=wav("sarm"),wav("sdis") end
  w.fx={sarm=a,sdis=b,slink=wav("slink"),slost=wav("slost"),
        ssim=wav("ssim"),smodel=wav("smodel"),slow=wav("slow")}
end
local function chime(w,name)
  local path=w.fx and w.fx[name]
  if path and playFile then return pcall(playFile,path) end
  return false
end
-- Announce the first visible Solis page once per model, not RF/HID changes.
-- Filename is stable across rename, distinct even for duplicated display names.
local shownModel
local function entry(w,d,sim)
  if not w.modelKey or w.modelKey==shownModel then return end
  shownModel=w.modelKey
  local quiet=opt(w,"NoChime",0)
  if quiet==true or quiet==1 or d.test or d.fs or d.blocked or d.thrHigh or d.armed or d.low>0 or d.batt>0 then return end
  if sim then chime(w,"ssim")
  elseif d.name~="SIM" then chime(w,"smodel") end
end
local function tones(w,d,now,dt)
  -- Don't announce an arm on initial connection, after an unknown state,
  -- during a test, or on returning to the page. Link chimes are optional.
  local quiet=opt(w,"NoChime",0)
  if d.test or quiet==1 or quiet==true or dt<0 or dt>50 then
    w.audioLink=nil
    w.audioArm=nil
    w.soundSince=nil
    return
  end
  local up=not d.lost
  if w.sampleLink~=up or not w.soundSince then
    w.sampleLink=up
    w.soundSince=now
  end
  if w.audioLink~=up and now-w.soundSince >= (up and 5 or 10) then
    local linkFx=opt(w,"LinkSnd",0)
    if w.audioLink~=nil and (linkFx==1 or linkFx==true) and not d.fs then
      chime(w,up and "slink" or "slost")
    end
    w.audioLink=up
  end
  if not up or d.fs or d.armed==nil then
    w.audioArm=nil
  else
    if not d.fmFresh then return end
    if w.audioArm~=nil and w.audioArm~=d.armed then
      chime(w,d.armed and "sarm" or "sdis")
    end
    w.audioArm=d.armed
  end
end

-- Rotate gravity into a fixed, upward-tilted FPV camera. Gravity in body
-- FRD axes is (-sin(p), sin(r)*cos(p), cos(r)*cos(p)). Keep body P/R.
local function camera(w,d,p,r)
  if not p or not r then d.camP,d.camR=nil,nil return end
  local tilt=clamp(opt(w,"CamTilt",0),0,60)
  if d.camTilt~=tilt then
    d.camTilt=tilt
    d.sa,d.ca=math.sin(math.rad(tilt)),math.cos(math.rad(tilt))
    d.camText="+"..tostring(tilt).."~"
  end
  if tilt==0 then d.camP,d.camR,d.saveTilt=d.p,d.r,nil return end
  if d.camP and d.saveP==p and d.saveR==r and d.saveTilt==tilt then return end
  d.saveP,d.saveR,d.saveTilt=p,r,tilt
  local sp,cp=math.sin(p),math.cos(p)
  local y,z=math.sin(r)*cp,math.cos(r)*cp
  local zc=z*d.ca-sp*d.sa
  local x=sp*d.ca+z*d.sa
  d.camP=math.deg(math.asin(clamp(x,-1,1)))
  if y*y+zc*zc<0.000001 then
    d.camR=0  -- optical axis vertical, bank is undefined
  else
    d.camR=math.deg(math.atan(y,zc))
  end
end

-- Mean pack voltage per cell, strictly below 3.40 for over 2 s.
-- VWarn / VCrit are deliberately visual thresholds, even on older models.
local function resetTiming(w) w.dipAt=nil end
local function updateBatteryAudio(w,cellV,fresh,now,enabled)
  local last=w.batAudioLast
  w.batAudioLast=now
  if not last or now<last or now-last>50 then
    resetTiming(w)
    w.batMissingSince=nil
  end
  if not enabled then
    resetTiming(w)
    w.batMissingSince=nil
    return
  end
  if not cellV then
    resetTiming(w)
    w.batMissingSince=w.batMissingSince or now
    if now-w.batMissingSince>=500 then w.voltSent=false end
    return
  end
  w.batMissingSince=nil
  if fresh==false or w.voltSent or cellV>=3.40-0.000001 then
    resetTiming(w)
    return
  end
  w.dipAt=w.dipAt or now
  if now-w.dipAt>200 then
    w.voltSent=true
    if not chime(w,"slow") and type(playTone)=="function" then
      for i=1,3 do pcall(playTone,1047,105,65,0) end
    end
  end
end

-- Auto-discovery uses the standard CRSF names. A configured zero is data.
local sensors={
  volts={"RxBt","VFAS","Batt","Bat"}, amps={"Curr","Current"}, mah={"Capa"},
  lq={"RQly","LQ"}, r1={"1RSS","RSSI"}, r2={"2RSS"}, snr={"RSNR","SNR"},
  rf={"RFMD"}, power={"TPWR"}, fm={"FM","Mode","FltMode","FlMd"},
  pitch={"Ptch","Pitch","PITCH"}, roll={"Roll","ROLL"}, yaw={"Yaw","YAW"},
  tx={"tx-voltage","TxBt","TX Voltage"}
}
local function resolve(w,now)
  for key,names in pairs(sensors) do
    w.ids[key]=nil
    for i=1,#names do
      local f=getFieldInfo(names[i])
      if f and f.id and f.id>0 then w.ids[key]=f.id break end
    end
  end
  -- Local controls only supplement an explicitly disarmed flight mode.
  local ch=opt(w,"ArmCH",0)
  w.ids.armOut,w.ids.throttle=nil,nil
  if ch>=0 and ch<=16 then
    local a=getFieldInfo("ch"..(ch==0 and 5 or ch))
    local h=getFieldInfo("thr")
    if a and a.id and a.id>0 and h and h.id and h.id>0 then
      w.ids.armOut,w.ids.throttle=a.id,h.id
    end
  end
  w.resolved=now
end
local function read(w,key)
  local id=w.ids[key]
  if id then
    if getSourceValue then
      local v,current,fresh=getSourceValue(id)
      if current==false then return nil end
      return v,fresh
    end
    return getValue(id),true
  end
end
local function num(w,key)
  local v,fresh=read(w,key)
  if type(v)=="number" then return v,fresh end
end
-- Keep one unambiguous initial estimate for this session. An ambiguous first
-- reading stays unresolved rather than silently switching cell count under sag.
local function countCells(v,set,last)
  if set>0 then return set end
  if not v or v<2.5 or last~=0 then return last end
  if v>=2.5 and v<=4.36 then return 1 end
  local n=0
  for i=2,8 do
    if v/i>=3.15 and v/i<=4.36 then
      if n>0 then return -1 end
      n=i
    end
  end
  return n>0 and n or -1
end
local modes={ANGL="ANGLE",STAB="ANGLE",HOR="HORIZON",HRZN="HORIZON",AIR="AIR MODE",
  RTH="RTH",ALTH="ALT HOLD",POSH="POS HOLD",ACRO="ACRO",WAIT="WAIT",
  MANU="MANU",PASS="PASS",CHIR="CHIR",PHFL="PHFL"}
local function decodeFM(fm)
  if type(fm)~="string" then return nil end
  local raw=string.upper(string.match(fm,"^%s*(.-)%s*$"))
  -- The exclamation marks inside !FS! are part of the name. Optional
  -- disarm markers can follow it when the FAILSAFE switch is active.
  if string.match(raw,"^!FS![*!?]?$") or string.match(raw,"^FS[*!?]?$")
      or string.match(raw,"^FAILSAFE[*!?]?$") then return "FS" end
  local name,suffix=string.match(raw,"^([A-Z]+)([*!?]?)$")
  if name and modes[name] then return name,suffix end
end
local function flight(fm)
  local name,suffix=decodeFM(fm)
  if name=="FS" then return "FAILSAFE",nil,true,false,false end
  if not name then return "--",nil,false,false,false end
  return modes[name],name~="WAIT" and suffix=="",false,suffix=="!",suffix=="?"
end

-- A stick position is not a Betaflight arming-disable reason. Treat it only
-- as an advisory. Never infer ARM, failsafe or an FC threshold from a mix.
local function stickHint(w,d,now)
  local previous=d.thrHigh
  d.thrHigh=false
  if d.test or d.lost or d.armed~=false or not w.ids.armOut
      or (d.lastTime and (now<d.lastTime or now-d.lastTime>50)) then
    w.armHigh,w.highAt=nil,nil
    return
  end
  local arm=getValue(w.ids.armOut)
  local thr=getValue(w.ids.throttle)
  if type(arm)~="number" or type(thr)~="number" then
    w.armHigh,w.highAt=nil,nil
    return
  end
  local high=arm>0
  if not high or thr<=-922 then
    w.highAt=nil
  else
    if w.armHigh==false then w.highAt=now end
    -- Older firmware sends * even when blocked. Require an observed
    -- low-to-high request with elevated throttle and a settling interval.
    if d.fmFresh then
      d.thrHigh=d.blocked or (not d.noRescue and w.highAt~=nil and now-w.highAt>=30)
    elseif previous then d.thrHigh=true end
  end
  w.armHigh=high
end
-- Auto drive only when no existing enabled per-model solis/locate row owns it.
-- No modification of model, RF, switch settings or mixing.
local function ledsOff(w)
  if w.driver and w.driver.background then pcall(w.driver.background) end
  w.driver=nil
  w.tried=nil
end
local function ledInit(w)
  if not loadScript or not applyRGBLedColors then return end
  local disabled=opt(w,"NoLED",0)
  if disabled==1 or disabled==true then return end
  if model.getCustomFunction then
    for i=0,63 do
      local f=model.getCustomFunction(i)
      if f and f.name and (f.active==1 or f.active==true) and f.switch~=0 then
        local name=string.lower(f.name)
        if name=="solis" or name=="locate" then return end
      end
    end
  end
  local chunk=loadScript("/SCRIPTS/RGBLED/solis.lua","t")
  if not chunk then return end
  local lib=chunk()
  if lib and lib.run then
    if lib.init then lib.init() end
    w.driver=lib
  end
end
local function leds(w)
  if not w.tried then
    w.tried=true
    if not pcall(ledInit,w) then w.driver=nil end
  end
  if w.driver and not pcall(w.driver.frame or w.driver.run,w.d) then
    if w.driver.background then pcall(w.driver.background) end
    w.driver=nil
  end
end

local function create(zone,options)
  local w={zone=zone,options=options,ids={},d={},cells=0}
  prepare(w)
  return w
end
local function update(w,options)
  ledsOff(w)
  w.options=options
  w.resolved=nil
  w.armHigh,w.highAt,w.d.thrHigh=nil,nil,false
  w.cells,w.noPack=0,nil
  resetTiming(w)
  prepare(w)
end
local function poll(w,now)
  if not w.resolved or now-w.resolved>250 or now<w.resolved then resolve(w,now) end
  local d=w.d
  -- Read the clock and model identity only once per second.
  if not w.headerAt or now-w.headerAt>=100 or now<w.headerAt then
    local info=model.getInfo()
    local name=string.upper(info and info.name or "MODEL")
    w.modelName=name~="" and name or "MODEL"
    local id=info and info.filename
    w.modelKey=(id and id~="" and id) or w.modelName
    local date=getDateTime()
    d.date=fmt("%02d/%02d",date.mon,date.day)
    d.time=fmt("%02d:%02d",date.hour,date.min)
    w.headerAt=now
  end
  d.name=w.modelName
  local tx=num(w,"tx")
  if tx~=d.txV or not d.txText then
    d.txV=tx
    d.tx=txBatteryPercent(tx)
    d.txText=d.tx and ("TX "..d.tx.."%") or "TX --%"
  end
  local src=opt(w,"LampTest",0)
  local sel=src~=0 and getValue(src)
  d.test=sel==true or (type(sel)=="number" and sel>0)
  d.now=now
  local still=opt(w,"Still",0)
  d.motion=still==0 or still==false
  local lq=num(w,"lq")
  local up=lq~=nil and lq>0 and (not getRSSI or getRSSI()>0)
  d.lost=not up
  if not up then
    w.goodP,w.goodR,w.yTime,w.yaw,w.yr=nil,nil,nil,nil,nil
    if not w.lostTime then w.lostTime=now end
    if now-w.lostTime>300 then w.cells=0 end
  else w.lostTime=nil end
  d.lq=up and lq or (lq==0 and 0 or nil)
  d.snr=up and num(w,"snr") or nil
  local r1,r2
  if up then r1,r2=num(w,"r1"),num(w,"r2") end
  if not r1 or r1>=0 then r1=nil end
  if not r2 or r2>=0 then r2=nil end
  d.rssi=up and (r1 and r2 and max(r1,r2) or r1 or r2) or nil
  d.rf=up and num(w,"rf") or nil
  d.rate=RF_RATE[d.rf]
  d.pwr=up and num(w,"power") or nil
  local fm,ff
  if up then fm,ff=read(w,"fm") end
  -- Do not show or animate a new ARM transition on a stale text sample.
  -- A missing value or lost link immediately clears the previous state.
  d.fmFresh=fm~=nil and ff~=false
  if d.fmFresh then
    w.fmAt=now
  elseif fm and w.fmAt and now>=w.fmAt and now-w.fmAt<=90 then
    fm=w.lastFM
  else
    fm,w.fmAt=nil,nil
  end
  if fm~=w.lastFM or not w.mode then
    w.mode,w.armed,w.fs,w.blocked,w.noRescue=flight(fm)
    w.lastFM=fm
  end
  d.mode,d.armed,d.fs=w.mode,w.armed,w.fs
  d.blocked,d.noRescue=w.blocked,w.noRescue
  stickHint(w,d,now)
  local p,pf,r,rf,y,fresh,v,vfresh
  if up then
    p,pf=num(w,"pitch")
    r,rf=num(w,"roll")
    y,fresh=num(w,"yaw")
    v,vfresh=num(w,"volts")
  end
  d.vFresh=vfresh~=false
  -- Betaflight CRSF Ptch is positive nose-down. Convert to nose-up
  -- before the camera transform, leaving bank and CamTilt unchanged.
  local raw=opt(w,"RawPitch",0)
  if p and raw~=1 and raw~=true then p=-p end
  if up and p and pf~=false then w.goodP=now end
  if up and r and rf~=false then w.goodR=now end
  local valid=up and p and r and w.goodP and w.goodR and now-w.goodP<=90 and now-w.goodR<=90
  d.p=valid and math.deg(p) or nil
  d.r=valid and math.deg(r) or nil
  camera(w,d,valid and p,valid and r)
  -- CRSF holds yaw between packets. Differentiate heading changes, not
  -- redraws. Let the rate settle at rest and never bridge a dropout.
  if up and y and fresh~=false then
    y=math.deg(y)
    local elapsed=w.yTime and now-w.yTime
    if not elapsed or elapsed<0 or not w.ySeen or now-w.ySeen>90 then
      w.yaw,w.yTime,w.yr,w.yWait=y,now,nil,30
    elseif elapsed>0 and y~=w.yaw then
      local dy=(y-w.yaw+180)%360-180
      if w.yr==0 then elapsed=min(elapsed,20) end
      local speed=clamp(dy*100/elapsed,-999,999)
      w.yr=(w.yr or speed)*.65+speed*.35
      w.yWait=clamp(elapsed*2,30,85)
      w.yaw,w.yTime=y,now
    elseif elapsed>=w.yWait then
      w.yr=0
    end
    w.ySeen=now
  elseif not y or not w.ySeen or now-w.ySeen>90 then w.yTime,w.yr=nil,nil end
  d.yr=w.yr
  d.v=up and v and v>0 and v or nil
  d.amps=up and num(w,"amps") or nil
  if d.amps and abs(d.amps)>9999 then d.amps=nil end
  d.mah=up and num(w,"mah") or nil
  if d.mah and (d.mah<0 or d.mah>999999) then d.mah=nil end
  -- USB can keep the FC and link alive between packs. Do not reuse the
  -- previous automatic count after five seconds without pack voltage.
  local series=opt(w,"Cells",0)
  if series==0 and (not d.v or d.v<.5) then
    if not w.noPack or now<w.noPack then w.noPack=now end
    if now-w.noPack>=500 then w.cells=0 end
  else w.noPack=nil end
  w.cells=countCells(vfresh~=false and d.v or nil,series,w.cells)
  d.cells=w.cells
  d.cv=d.v and w.cells>0 and d.v/w.cells<=4.50 and d.v/w.cells or nil
  local warn,crit=opt(w,"VWarn",350)/100,opt(w,"VCrit",330)/100
  d.batt=d.cv and (d.cv<=crit+.000001 and 2 or d.cv<=warn+.000001 and 1) or 0
  d.low=up and (lq<=opt(w,"LQCrit",40) and 2 or lq<=opt(w,"LQWarn",70) and 1) or 0
  local alarm = opt(w,"BatAlarm",1)
  updateBatteryAudio(w,d.v and d.v>=.5 and d.cv or nil,vfresh,now,not d.test and alarm~=0 and alarm~=false)
  if d.test then
    d.cv=max(2.8,crit-0.1)
    d.cells=w.cells>0 and w.cells or 4
    d.v,d.mah=d.cv*d.cells,9999
    d.lq,d.snr,d.rssi,d.batt,d.low=0,-20,-130,2,2
    d.mode,d.fs,d.armed,d.lost="FAILSAFE",true,nil,true
    d.blocked,d.noRescue=false,false
    d.name="LAMP TEST"
  end
  -- Animate only a confirmed, recent DISARMED -> ARMED transition.
  local dt=now-(d.lastTime or now)
  if not d.motion or d.test or not d.armed or not d.fmFresh or dt<0 or dt>50 then
    d.ignition=nil
  elseif d.wasArmed==false then d.ignition=now end
  if d.ignition and now-d.ignition>85 then d.ignition=nil end
  d.wasArmed=d.armed
  if d.test then d.wasArmed=nil end
  tones(w,d,now,dt)
  d.lastTime=now
  d.phase=d.motion and now or 0
  return d
end
-- Native 8-bit masks, baked to fit the pixel grid. Index by ASCII code.
local ui,big,tiny,icon,words,steps
local function width(t,f)
  if f==tiny then return #t*6 end
  if f==big then
    if t=="--" then return 24 end
    local lead=byte(t)
    if lead==43 or lead==45 then return #t*15-3 end
    return #t*15
  end
  local w=0
  for i=1,#t do w=w+byte(f[byte(t,i)] or f[63]) end
  return w
end
-- One tiny layout per fixed label. Only glyph references, no frame buffer.
local runs={}
local function text(x,y,t,c,f,slot)
  if slot then
    local run=runs[slot]
    if not run then run={} runs[slot]=run end
    if run.s==t then
      for i=1,run.n,2 do mask(run[i],x+run[i+1],y,c) end
      return x+run.w
    end
    local w=0
    for i=1,#t do
      local glyph=f[byte(t,i)] or f[63]
      run[i*2-1],run[i*2]=glyph,w
      mask(glyph,x+w,y,c)
      w=w+byte(glyph)
    end
    run.s,run.w,run.n=t,w,#t*2
    return x+w
  end
  for i=1,#t do
    local glyph=f[byte(t,i)] or f[63]
    mask(glyph,x,y,c)
    x=x+byte(glyph)
  end
  return x
end
local function center(x,y,t,c,f)
  return text(x-floor(width(t,f)/2),y,t,c,f)
end
local function right(x,y,t,c,f)
  return text(x-(t=="TX --%" and 42 or #t*8),y,t,c,f,6)
end
local function bounded(str,px)
  local w=0
  for i=1,#str do
    w=w+byte(ui[byte(str,i)] or ui[63])
    if w>px then return string.sub(str,1,i-1) end
  end
  return str
end
local function corners(x,y,w,h,col)
  mask(icon.corner,x,y,col)
  mask(icon.r0,x,y+h-6,col)
  mask(icon.r1,x+w-6,y+h-6,col)
  mask(icon.r2,x+w-6,y,col)
end
local function header(d)
  rect(0,0,320,25,C.head)
  rect(0,24,320,1,C.rail)
  mask(icon.dawn,6,4,C.gold)
  mask(icon.ridge,6,4,C.pale)
  if d.shown~=d.name then d.short=bounded(d.name,81) d.shown=d.name end
  text(32,8,d.short,d.test and C.red or C.text,ui,1)
  text(120,8,d.date,C.muted,ui,2)
  rect(161,8,1,9,C.rail)
  text(168,8,d.time,C.text,ui,3)
  local c=not d.tx and C.dim or d.tx<=20 and C.red or d.tx<=45 and C.amber or C.green
  right(288,8,d.txText,c,ui)
  mask(icon.tx,294,7,c)
  if d.tx and d.tx>0 then rect(297,10,max(1,round(d.tx*0.11)),4,c) end
end
-- Blend only the segments whose fill actually changed. Voltage, colour and
-- alarms respond immediately, even during the short (0.36 s) bar animation.
local function battery(d)
  local c=not d.cv and C.dim or d.batt==2 and C.red or d.batt==1 and C.amber or C.green
  mask(icon.case,16,31,d.cv and C.muted or C.rail)
  local bars=d.cv and clamp(round((d.cv-3.2)*8),1,8) or 0
  if d.bars~=bars then
    d.from=d.level or 0
    d.changed=d.now
    d.bars=bars
  end
  local age=d.now-d.changed
  local level=bars
  if bars>0 and age>=0 and age<36 and d.motion and not d.test then
    level=bars+(d.from-bars)*(1-age/36)^2
  end
  d.level=level
  for j=1,8 do
    local ink=d.batt>0 and c or mint[j]
    if j>=level+1 then ink=C.rail
    elseif j>level then
      local a=level+1-j
      if d.batt==2 then ink=rgb(46+floor(209*a),58+floor(31*a),80+floor(6*a))
      elseif d.batt==1 then ink=rgb(46+floor(209*a),58+floor(137*a),80+floor(4*a))
      else ink=rgb(46+floor((j*18-45)*a),58+floor((110+j*11)*a),80+floor((82+j*3)*a)) end
    end
    mask(icon.lit,20,87-6*j,ink)
  end

  if d.cachedV~=d.v or d.cachedCV~=d.cv then
    d.cachedV,d.cachedCV=d.v,d.cv
    d.packV=d.v and d.v<99.95 and fmt("%.1f",d.v) or nil
    d.cellV=d.cv and fmt("%.2f/c",d.cv) or nil
  end
  local v=d.packV or "--"
  local span=v=="--" and 24 or #v*15-8
  local rightEdge=text(34-(span+11)//2,95,v,d.v and C.text or C.dim,big)
  text(rightEdge+2,104,"V",C.muted,ui)
  if d.cv then
    local vpc=d.cellV
    local start=34-(#vpc*8+9)//2
    text(start,120,d.cells.."S",C.muted,ui,5)
    text(start+18,120,vpc,c,ui,4)
  else center(34,120,"--/c",c,ui) end
  local used=d.mah and (d.mah<10000 and round(d.mah).." mAh" or fmt("%.1f Ah",d.mah/1000)) or "-- mAh"
  center(34,136,used,C.text,ui)
  center(34,151,d.amps and fmt("%.1f A",d.amps) or "-- A",C.muted,ui)
end
local function metric(y,key,val,unit,col)
  mask(words[key],258,y,C.muted)
  local u=words[unit] or ui[37]
  mask(u,314-byte(u),y,C.dim)
  center(286,y+15,val,col,big)
end
local function link(d)
  metric(32,"LQ",d.lq and tostring(round(d.lq)) or "--","%",lqSignalColor(d.lq))
  rect(258,72,56,1,C.rail)
  metric(79,"SNR",d.snr and fmt("%+d",round(d.snr)) or "--","dB",snrSignalColor(d.snr,d.rate,d.rf))
  rect(258,119,56,1,C.rail)
  metric(126,"RSSI",d.rssi and tostring(round(d.rssi)) or "--","dBm",rssiSignalColor(d.rssi,d.rf,d.rate))
end

-- Parallel colour bands perpendicular to gravity. Each clipped strip is just
-- two native triangles. Split at the rectangle's corner projections as well,
-- keeping the fill exact for inverted and knife-edge attitudes.
local horizonBands={
  {-90,0x162450},{-72,0x192F64},{-61,0x213B80},{-53,0x274997},
  {-46,0x3056AE},{-40,0x3963BE},{-35,0x4571CD},{-31,0x557DD6},
  {-27,0x6B89E0},{-24,0x8394E8},{-21,0x9C9EEA},{-19,0xAEA4E7},
  {-17,0xC3A7E2},{-15,0xD7A8D7},{-13,0xECA8C2},{-11,0xFCA6AE},
  {-9,0xFFAC95},{-7,0xFFB57C},{-5,0xFFC678},{-3,0xFFD48A},
  {0,0xFFE5AC},{2,0x8D454D},{5,0x9D5360},{8,0x8C4660},
  {12,0x773F5E},{17,0x673856},{23,0x563152},{30,0x472D4F},
  {38,0x39284C},{47,0x2B2446},{58,0x24203F},{72,0x211E3C},
  {90,0x191C35},{260,0x15192D}
}
for i=1,#horizonBands do horizonBands[i][2]=rgb(horizonBands[i][2]) end
-- Retain the most recent strip endpoints, not a framebuffer. When radio
-- refresh outpaces telemetry the native primitives can reuse their geometry.
local function paint(d,sr,cr,offset,hx,hy)
  local sx,sy=(hx+cr*57-sr*4+0.5)//1,(hy-sr*57-cr*4+0.5)//1
  local disc=sx>=49 and sx<=270 and sy>=30 and sy<=184
  local cache=d.strips
  if not cache then cache={} d.strips=cache end
  local ax,ay=abs(sr),abs(cr)
  local x,y,xs,ys=70,51,1,1
  if sr<0 then x,xs=249,-1 end
  if cr<0 then y,ys=163,-1 end
  local a,b,c,e=x,y,x,y
  -- A level or vertical horizon starts on a full edge, not at one point.
  if ax<0.00001 then ax=0 a=319-x end
  if ay<0.00001 then ay=0 e=214-y end
  if d.lastR==d.camR and d.lastP==d.camP then
    for i=1,d.ns,5 do
      local u,v,k,l,col=cache[i],cache[i+1],cache[i+2],cache[i+3],cache[i+4]
      tri(a,b,c,e,u,v,col)
      tri(u,v,c,e,k,l,col)
      a,b,c,e=u,v,k,l
      if i==d.sun then
        mask(icon.halo,sx-22,sy-22,C.eclipse)
        mask(icon.sun,sx-11,sy-11,C.pale)
      end
    end
    return
  end
  local ix,iy=1/max(ax,0.00001),1/max(ay,0.00001)
  local xw,yh=179*ax,112*ay
  local total=xw+yh
  local t,n=0,1
  local mid=total*0.5+offset
  d.sun=nil
  for i=1,#horizonBands do
    local band=horizonBands[i]
    local stop=mid+band[1]
    if stop>total then stop=total end
    while t<stop do
      local q=stop
      if t<xw and xw<q then q=xw end
      if t<yh and yh<q then q=yh end
      local u,v,k,l
      if q>=xw then u,v=249-(x-70),y+ys*(((q-xw)*iy+0.5)//1)
      else u,v=x+xs*((q*ix+0.5)//1),y end
      if q>=yh then k,l=x+xs*(((q-yh)*ix+0.5)//1),163-(y-51)
      else k,l=x,y+ys*((q*iy+0.5)//1) end
      if ax<0.00001 then k=x end
      if ay<0.00001 then v=y end
      local col=band[2]
      tri(a,b,c,e,u,v,col)
      tri(u,v,c,e,k,l,col)
      cache[n],cache[n+1],cache[n+2],cache[n+3],cache[n+4]=u,v,k,l,col
      n=n+5
      a,b,c,e,t=u,v,k,l,q
    end
    if band[1]==0 and disc then
      d.sun=n-5
      mask(icon.halo,sx-22,sy-22,C.eclipse)
      mask(icon.sun,sx-11,sy-11,C.pale)
    end
    if t>=total then break end
  end
  d.lastR,d.lastP,d.ns=d.camR,d.camP,n-1
end

local clip=lcd.drawLineWithClipping
local function rung(x,y,x2,y2,c)
  clip((x+0.5)//1,(y+0.5)//1,(x2+0.5)//1,(y2+0.5)//1,70,250,51,164,SOLID,c)
end
local function bank(roll)
  mask(icon.scale,75,32,C.muted)
  mask(icon.tip,155+round(clamp(roll,-60,60)*1.30),26,C.gold)
end
local function signed(v) return v and fmt("%+d",round(v)).."~" or "--" end
-- Alpine night. No attitude indications when the link is absent.
-- Each scan band is painted once. The silhouette layers share one baseline.
local sky={0x0E1536,0x111940,0x141F4E,0x18265C,0x1E2F6E,0x26377D,
  0x32408A,0x3B4896,0x4A50A2,0x5D56AB,0x785EB2,0x9061B3,0xA967B0,
  0xC971A7,0xDD7F9E,0xEE9395,0xFEAA8C,0xFFC488,0xFFDF9F}
local lake={0xCA7898,0x9B6399,0x705593,0x53468D,0x403F80,0x323470,0x282B60,0x222654,0x1D2047}
local starColors={0x4D5D95,0x6272A9,0x8397C9,0xAAC0F1,0xF7EDDC,0xF5FAFF,0xD1EAFF,0xA1BDE8,0x788CCC,0x6574BD}
for _,p in ipairs({sky,lake,starColors}) do for i=1,#p do p[i]=rgb(p[i]) end end
local stars={79,44,88,73,106,52,110,63,125,36,131,46,141,71,162,45,
  181,66,192,34,202,47,228,66,241,39,91,86,119,78,178,86,200,69,236,84,
  100,40,86,59,148,55,186,51,203,78,231,47,166,80,157,33,116,45,146,87}
local dusk,deep,close,shore=rgb(0xA06094),rgb(0x5C4989),rgb(0x2D3066),rgb(0x121B3B)
local lit,snow,fir,glow=rgb(0xDB86A1),rgb(0xA378B2),rgb(0x080F23),rgb(0xFFD098)
local peaksA={70,104,91,98,99,102,123,92,138,103,144,101,152,107,159,105,168,111,175,108,188,115,211,95,249,105}
local peaksB={70,108,87,97,98,104,115,90,120,94,126,91,145,109,157,111,175,121,187,112,195,113,217,90,223,95,230,91,249,103}
local peaksC={70,103,87,112,98,110,118,119,127,117,142,122,166,126,191,120,203,112,213,113,237,97,249,101}
local peaksD={70,110,94,124,112,125,118,129,145,131,151,132,195,129,207,125,225,120,249,108}
local function ridge(pts,color)
  for i=1,#pts-3,2 do
    local x,y,u,v=pts[i],pts[i+1],pts[i+2],pts[i+3]
    tri(x,y,u,v,u,132,color)
    tri(x,y,x,132,u,132,color)
  end
end
local attColor=rgb(255,152,131)
local function tail(x,y,p,q,col)
  clip(x+p,y-(p*49)//84,x+q,y-(q*49)//84,70,249,28,163,SOLID,col)
end
-- Optional single 180x136 image, loaded once. Keep a procedural fallback.
local landscape
local function loadScene()
  local skin=Bitmap.open("/WIDGETS/Solis/night.png")
  local fw,fh=Bitmap.getSize(skin)
  if fw==180 and fh==136 then return skin end
end
local function night(d)
  if landscape==nil then
    landscape=false
    if Bitmap and Bitmap.open and Bitmap.getSize and lcd.drawBitmap then
      local ok,skin=pcall(loadScene)
      if ok and skin then landscape=skin end
    end
  end
  local t=d.phase
  if landscape then lcd.drawBitmap(landscape,70,28) else
  for j=1,19 do rect(70,28+(j-1)*5,180,5,sky[j]) end
  mask(icon.halo,194,35,sky[9])
  mask(icon.moon,207,48,C.pale)
  end
  local tick=t//15
  for i=1,#stars,2 do
    local ink=starColors[(tick*(1+(i//2)%2)+(i*i)//3+i)%10+1]
    rect(stars[i],stars[i+1],1,1,ink)
  end
  mask(icon.star,93,47,starColors[tick%10+1])
  mask(icon.star,166,59,starColors[(tick+6)%10+1])
  mask(icon.star,229,72,starColors[(tick+2)%10+1])
  mask(icon.star,116,65,starColors[(tick+4)%10+1])
  local f=t%1260-200
  if f>=0 and f<120 then
    -- A tapered streak in three luminance steps, clear of the moon.
    local a=(f*84)//120
    local x,y=192-a,38+(a*49)//84
    local len=min(30,a,(120-f)*2)
    tail(x,y,len//2,len,starColors[2])
    tail(x,y,len//5,len//2,starColors[3])
    tail(x,y,0,len//5,C.ice)
    if len>7 then mask(icon.star,x-2,y-2,C.pale) end
    rect(x,y,2,1,C.text)
  end
  if landscape then
    local phase=(t%310)*0.02026834
    for i=1,7 do
      local a=math.sin(phase+2.1*i)
      local x=(164+(i%3-1)*3+4*a)//1
      local w=(12-i*1.3+2*a)//1
      rect(x-w,136+2*i,w*2+1,1,lake[2+i])
    end
    rect(195,140,3,1,starColors[(tick+5)%10+1])
    rect(97,132,1,1,starColors[tick%10+1])
    rect(215,132,2,1,glow)
  else
  ridge(peaksA,dusk)
  ridge(peaksB,deep)
  tri(115,90,107,103,113,99,snow)
  tri(115,90,123,102,118,98,lit)
  tri(126,91,135,103,129,99,lit)
  tri(217,90,191,119,210,104,snow)
  tri(217,90,212,103,209,101,lit)
  tri(217,90,227,105,219,99,sky[11])
  tri(230,91,227,99,223,96,snow)
  ridge(peaksC,close)
  ridge(peaksD,shore)
  for j=1,9 do rect(70,133+(j-1)*3,180,3,lake[j]) end
  rect(70,160,180,4,lake[9])
  local phase=(t%290)*0.02166615
  for i=1,9 do
    local a=math.sin(phase+i*1.8)
    local x=163+((i%3-1)*3+a*5)//1
    local span=(18-1.55*i+a*3)//1
    rect(x-span,131+i*3,span*2+1,1,sky[19-i])
  end
  rect(129,140,16,1,lake[2])
  rect(199,136,24,1,deep)
  rect(174,146,9,1,lake[3])
  rect(118,149,11,1,lake[5])
  rect(184,153,15,1,lake[5])
  -- Low light from the cabin on the far shore.
  rect(199,123,7,6,shore)
  tri(197,124,202,120,207,124,shore)
  rect(200,125,2,2,glow)
  rect(204,125,1,2,glow)
  rect(201,134,3,1,lit)
  tri(70,130,70,163,180,163,fir)
  tri(70,127,70,143,130,150,fir)
  tri(249,131,249,163,164,163,fir)
  tri(205,150,249,126,249,152,fir)
  mask(icon.fir1,73,108,fir)
  mask(icon.fir2,86,117,fir)
  mask(icon.fir3,94,126,fir)
  mask(icon.fir2,100,125,fir)
  mask(icon.fir3,113,136,fir)
  mask(icon.fir3,218,133,fir)
  mask(icon.fir2,224,118,fir)
  mask(icon.fir1,230,103,fir)
  mask(icon.fir2,239,112,fir)
  end
  corners(70,28,180,136,C.base)
  if not d.lost then
    rect(107,31,106,20,C.redBg)
    corners(107,31,106,20,sky[2])
    mask(icon.alert,118,34,C.red)
    mask(words['ATT LOST'],139,36,attColor)
  end
end

local shade={rgb(0xFFCE86),rgb(0xFFAE81),rgb(0xF69987),rgb(0xEC8C83),rgb(0xC67483),rgb(0xA25A74)}
local haze1,haze2,haze3=rgb(0xA4B8F0),rgb(0xFBD0BF),rgb(0xE8DAF6)
local function wisp(x,y,c,s,w,color)
  if x<50 or x>269 or y<31 or y>183 then return end
  rung(x-c*w,y+s*w,x+c*w,y-s*w,color)
  rung(x-c*w*0.65-s*2,y+s*w*0.65-c*2,x+c*w*0.32-s*2,y-s*w*0.32-c*2,color)
  rung(x-c*w*0.39-s*4,y+s*w*0.39-c*4,x-c*w*0.1-s*4,y+s*w*0.1-c*4,color)
  rung(x+c*(w+3),y-s*(w+3),x+c*(w+7),y-s*(w+7),color)
end
local function glimmer(d,hx,hy,sr,cr)
  local t=d.phase
  -- Thin cloud bands in horizon coordinates, on the ground only.
  if d.armed==false and not d.test then
    local a=(t%6000)*0.04-111
    wisp(hx+cr*a-sr*30,hy-sr*a-cr*30,cr,sr,15,haze3)
    a=((t+4080)%7100)*(246/7100)-117
    wisp(hx+cr*a-sr*35,hy-sr*a-cr*35,cr,sr,12,haze1)
    a=((t+2100)%4950)*(243/4950)-121
    wisp(hx+cr*a-sr*14,hy-sr*a-cr*14,cr,sr,9,haze2)
  end
  local tx=(hx-63*cr-47*sr+0.5)//1
  local ty=(hy+63*sr-47*cr+0.5)//1
  if tx>74 and tx<245 and ty>55 and ty<160 then
    mask(icon.star,tx-2,ty-2,(t//65)%3==0 and C.ice or C.muted)
  end
  local x,y=hx+57*cr,hy-57*sr
  if x<40 or x>278 or y<24 or y>193 then return end
  local phase=(t%240)*0.02617994
  for i=1,6 do
    local k=2*i+1
    local drift=math.sin(phase+i*2.25)
    local width=10.6-i*1.28+drift*1.9
    local slide=drift*(d.armed and 1.7 or 3.1)
    local u=x+sr*k+cr*slide
    local v=y+cr*k-sr*slide
    rung(u-cr*width,v+sr*width,u+cr*width,v-sr*width,shade[i])
  end
end

local function attitude(d)
  local p,r=d.camP,d.camR
  if not p or not r then
    rect(0,25,320,3,C.base)
    rect(0,28,70,136,C.base)
    rect(250,28,70,136,C.base)
    rect(0,164,320,57,C.base)
    night(d)
    return
  end
  if d.rollKey~=r then
    local rad=math.rad(r)
    d.sr,d.cr,d.rollKey=math.sin(rad),math.cos(rad),r
  end
  local sr,cr=d.sr,d.cr
  local off=p*1.12  -- nose up moves horizon down
  local hx,hy=159.5+sr*off,107+cr*off
  paint(d,sr,cr,off,hx,hy)
  glimmer(d,hx,hy,sr,cr)
  -- Clear the mask overscan outside the viewport before painting side data.
  rect(0,25,320,26,C.base)
  rect(0,164,320,57,C.base)
  rect(0,51,70,113,C.base)
  rect(250,51,70,113,C.base)
  local u,v=cr*111,-sr*111
  rung(hx-u,hy-v,hx+u,hy+v,C.text)
  for deg=-60,60,10 do
    if deg~=0 then
      local dist=deg*1.12
      local x,y=hx+sr*dist,hy+cr*dist
      local major=deg%20==0
      if x>33 and x<286 and y>16 and y<199 then
        if major then
          local n=steps[abs(deg)]
          for side=-1,1,2 do
            local dx,dy=cr*side,-sr*side
            rung(x+dx*6,y+dy*6,x+dx*20,y+dy*20,C.shadow)
            rung(x+dx*6,y+dy*6-1,x+dx*20,y+dy*20-1,C.text)
            local lx,ly=round(x+dx*30)-6,round(y+dy*30)-4
            if lx>=72 and lx<=235 and ly>=52 and ly<=153 and not (ly>138 and (d.camTilt>0 or lx<112 or lx>192)) and (ly<94 or ly>113 or lx<117 or lx>191) then
              mask(n,lx,ly+1,C.shadow)
              mask(n,lx,ly,C.text)
            end
          end
        else
          rung(x-cr*10,y+sr*10+1,x+cr*10,y-sr*10+1,C.shadow)
          rung(x-cr*10,y+sr*10,x+cr*10,y-sr*10,C.ice)
        end
      end
    end
  end
  rect(70,164,181,1,C.base)
  rect(250,51,1,113,C.base)
  mask(icon.wingS,129,100,C.black)
  mask(icon.wing,129,100,C.pale)
  bank(d.r)
end
-- Bright, legible backgrounds throughout the pulse. No dark/off interval.
local heat,warm,azure={},{},{}
for i=0,15 do
  heat[i]=rgb(207+i*3,53+i*4,58+i*3)
  warm[i]=rgb(210+i*3,136+i*5,43+i*3)
  azure[i]=rgb(14+2*i,44+4*i,67+5*i)
end
local function status(x,y,label,symbol,ink,bg)
  if bg then
    rect(x,y,100,23,bg)
    corners(x,y,100,23,C.base)
  end
  local word=words[label]
  local span=word and byte(word) or width(label,ui)
  local px=x+(100-span)//2
  if symbol and span<=78 then
    mask(icon[symbol],px-9,y+4,ink)
    px=px+9
  end
  if word then mask(word,px,y+7,ink) else text(px,y+7,label,ink,ui) end
end
local function alert(d,x,y,label,symbol,level)
  if level==0 then status(x,y,label,symbol,C.dim) return end
  local speed=level==2 and 115 or 175
  if d.lost and not d.test then speed=230 end
  local n=d.motion and (7.99+7.5*math.cos((d.phase%speed)*6.283185/speed))//1 or 15
  status(x,y,label,symbol,C.black,level==2 and heat[n] or warm[n])
end
local function armLamp(d)
  if not d.ignition then
    status(110,170,"ARMED","unlock",C.sea,C.cyanBg)
    return
  end
  local t=(d.now-d.ignition)/85
  local q=1-t
  status(110,170,"ARMED","unlock",C.text,azure[(15*q*q)//1])
  local half=(44*(1-q*q))//1
  local n=min(9,half)
  local col=t<0.62 and C.ice or C.sea
  rect(159-half,171,n+1,1,col)
  rect(160+half-n,171,n+1,1,col)
  rect(159-half,191,n+1,1,col)
  rect(160+half-n,191,n+1,1,col)
end

local function lamps(d)
  if d.v and not d.cv then
    status(5,170,"SET CELLS","alert",C.amber,C.amberBg)
  elseif d.batt>0 then
    alert(d,5,170,d.batt==2 and "CRITICAL BAT" or "LOW BAT","bolt",d.batt)
  else status(5,170,"BATTERY","bolt",d.cv and C.green or C.dim,d.cv and C.greenBg or C.panel) end
  if d.test then status(110,170,"TEST",nil,C.amber,C.amberBg)
  elseif d.armed then armLamp(d)
  elseif d.blocked then status(110,170,"ARM BLOCK","lock",C.amber,C.amberBg)
  elseif d.armed==nil then status(110,170,"ARM --",nil,C.muted,C.panel)
  else status(110,170,"DISARMED","lock",C.text,C.panel) end
  if d.fs then status(215,170,"FAILSAFE","alert",C.red,C.redBg)
  elseif d.mode=="--" then status(215,170,"MODE --","flight",C.dim,C.panel)
  else status(215,170,words[d.mode] and d.mode or bounded(d.mode,94),"flight",C.purple,C.indigo) end
  if d.fs then alert(d,5,196,"FAILSAFE","shield",2)
  elseif d.thrHigh then alert(d,5,196,"THR HIGH","alert",1)
  elseif d.noRescue then status(5,196,"NO RESCUE","alert",C.amber,C.amberBg)
  else status(5,196,"FAILSAFE","shield",C.dim) end
  alert(d,110,196,"LOW LINK","signal",d.low)
  alert(d,215,196,"TELEM LOST","radio",d.lost and 2 or 0)
end
local function footer(d)
  rect(0,221,320,19,C.head)
  rect(0,221,320,1,C.rail)
  mask(words.RF,8,226,C.dim)
  local x=text(8+byte(words.RF)+5,226,d.rate and tostring(d.rate) or "--",C.text,ui)
  mask(words.Hz,x+2,226,C.muted)
  local t=d.yr and fmt("%+d",round(d.yr)) or "--"
  x=160-(width(t,ui)+45)//2
  mask(words.YAW,x,226,C.dim)
  x=text(x+byte(words.YAW)+4,226,t,C.text,ui)
  mask(tiny[126],x+1,226,C.muted)
  mask(words["/s"],x+6,226,C.muted)
  local val=d.pwr and tostring(round(d.pwr)) or "--"
  x=312-width(val,ui)-byte(words.mW)-2
  mask(words.PWR,x-5-byte(words.PWR),226,C.dim)
  x=text(x,226,val,C.text,ui)
  mask(words.mW,x+2,226,C.muted)
end
local function readouts(d)
  if d.p and d.r then
    local p,r=signed(d.p),signed(d.r)
    local a,b=#p*6+18,#r*6+18
    rect(70,149,a,15,C.head)
    rect(250-b,149,b,15,C.head)
    mask(ui[80],74,152,C.muted)
    text(84,153,p,C.text,tiny)
    mask(ui[82],254-b,152,C.muted)
    text(264-b,153,r,C.text,tiny)
    if d.camTilt>0 then
      rect(137,149,46,15,C.head)
      mask(ui[67],141,152,C.gold)
      text(153,153,d.camText,C.pale,tiny)
    end
    corners(70,51,180,113,C.base)
  end
end
-- AFTERGLOW. All controls are read-only, normalized stick positions.
-- SIM is a deliberate model choice. Neither loss of link nor USB power is a trigger.
local simulator
do
  local function bitmap(name,w,h)
    local b=Bitmap.open("/WIDGETS/Solis/"..name..".png")
    local bw,bh=Bitmap.getSize(b)
    if bw==w and bh==h then return b end
  end
  local function load(name,w,h)
    if Bitmap and Bitmap.open and Bitmap.getSize and lcd.drawBitmap then
      local ok,img=pcall(bitmap,name,w,h)
      if ok then return img end
    end
  end
  local amber,rose,hot,blue,aqua=rgb(255,157,109),rgb(255,109,164),rgb(255,64,138),rgb(94,150,255),rgb(92,233,255)
  local lake,track,side,stripe,edge=rgb(39,24,68),rgb(36,27,68),rgb(83,41,96),rgb(106,62,130),rgb(123,83,173)
  local leftTrail={rgb(75,40,64),rgb(114,51,73),rgb(148,61,85),rgb(190,68,92),hot,rose,amber,C.pale}
  local rightTrail={rgb(29,52,91),rgb(37,72,120),rgb(38,93,145),rgb(42,131,170),blue,C.sea,aqua,C.text}
  local led={aqua,C.sea,blue,C.purple,rose,hot,amber,C.pale}
  local line=lcd.drawLine
  local glow="\019\000\019\000\001\002\003\005\007\009\011\013\014\015\014\013\011\009\007\005\003\002\001\002\004\006\008\012\015\019\022\024\025\024\022\019\015\012\008\006\004\002\003\006\009\013\018\024\030\034\037\039\037\034\030\024\018\013\009\006\003\005\008\013\019\027\035\044\050\055\057\055\050\044\035\027\019\013\008\005\007\012\018\027\037\049\060\070\077\079\077\070\060\049\037\027\018\012\007\009\015\024\035\049\064\079\091\100\103\100\091\079\064\049\035\024\015\009\011\019\030\044\060\079\097\113\123\127\123\113\097\079\060\044\030\019\011\013\022\034\050\070\091\113\131\143\147\143\131\113\091\070\050\034\022\013\014\024\037\055\077\100\123\143\156\161\156\143\123\100\077\055\037\024\014\015\025\039\057\079\103\127\147\161\166\161\147\127\103\079\057\039\025\015\014\024\037\055\077\100\123\143\156\161\156\143\123\100\077\055\037\024\014\013\022\034\050\070\091\113\131\143\147\143\131\113\091\070\050\034\022\013\011\019\030\044\060\079\097\113\123\127\123\113\097\079\060\044\030\019\011\009\015\024\035\049\064\079\091\100\103\100\091\079\064\049\035\024\015\009\007\012\018\027\037\049\060\070\077\079\077\070\060\049\037\027\018\012\007\005\008\013\019\027\035\044\050\055\057\055\050\044\035\027\019\013\008\005\003\006\009\013\018\024\030\034\037\039\037\034\030\024\018\013\009\006\003\002\004\006\008\012\015\019\022\024\025\024\022\019\015\012\008\006\004\002\001\002\003\005\007\009\011\013\014\015\014\013\011\009\007\005\003\002\001"
  local dot="\009\000\009\000\000\000\000\032\064\032\000\000\000\000\002\164\255\255\255\164\002\000\000\164\255\255\255\255\255\164\000\032\255\255\255\255\255\255\255\032\064\255\255\255\255\255\255\255\064\032\255\255\255\255\255\255\255\032\000\164\255\255\255\255\255\164\000\000\002\164\255\255\255\164\002\000\000\000\000\032\064\032\000\000\000"
  local dial="\128\203\121\206\128\202\121\205\125\201\120\202\125\200\120\201\124\197\119\198\124\196\119\197\124\194\119\194\124\193\119\193\124\190\119\190\124\189\119\189\126\187\119\186\126\186\119\185\124\183\120\182\124\182\120\181\125\180\121\178\125\179\121\177\127\177\122\175\127\176\122\174\128\174\124\171\128\173\124\170\132\172\126\168\132\171\126\167\132\168\128\165\132\167\128\164\134\166\131\162\134\165\131\161\137\163\134\159\138\163\135\159\140\161\137\157\141\161\138\157\144\161\141\155\145\161\142\155\146\158\144\153\147\158\145\153\149\157\148\152\150\157\149\152\153\156\152\151\154\156\153\151\156\156\156\151\157\156\157\151\160\158\160\150\161\158\161\150\163\156\163\151\164\156\164\151\166\156\167\151\167\156\168\151\170\157\171\152\171\157\172\152\173\158\175\153\174\158\176\153\175\161\178\155\176\161\179\155\179\161\182\157\180\161\183\157\182\163\185\159\183\163\186\159\185\166\188\162\185\167\188\163\187\168\191\165\187\169\191\166\187\172\193\168\187\173\193\169\191\174\195\171\191\175\195\172\192\177\197\175\192\178\197\176\194\180\198\178\194\181\198\179\195\183\199\182\195\184\199\183\193\187\200\186\193\188\200\187\195\190\200\190\195\191\200\191\195\194\200\194\195\195\200\195\195\197\200\198\195\198\200\199\194\201\199\202\194\202\199\203"
  local function stroke(x,y,u,v,c) line(x,y,u,v,SOLID,c) end
  local function pad(s,c,colors,moving)
    local pos=s.pos
    local px,py=s[pos],s[pos+9]
    if moving then
      local i=pos%9+1
      for j=1,8 do
        local k=i%9+1
        if s[i] and s[k] then stroke(s[i],s[i+9],s[k],s[k+9],colors[j]) end
        i=k
      end
    end
    mask(glow,px-9,py-9,c)
    mask(dot,px-4,py-4,c)
    rect(px-1,py-1,3,3,C.text)
  end
  local function stick(s,x,y)
    local pos=s.pos%9+1
    s.pos=pos
    s[pos]=x
    s[pos+9]=y
  end
  local function quad(x,y,r,t,speed)
    local b=round(7*r)
    local half,k=round(b*.5),t//3%4+2
    local bank=round(b*k/14)
    local n=3+round(6*speed)+t//7%2
    for i=-1,1,2 do
      local u,v=x+14*i,y+b*i
      local ink=i<0 and rose or aqua
      stroke(x,y+1,u,v+1,track)
      stroke(x,y,u,v,C.black)
      stroke(x,y-1,u,v-1,C.purple)
      mask(glow,u-9,v-8,ink)
      rect(u-3,v-1,7,4,C.black)
      rect(u-2,v,5,1,ink)
      stroke(u-8,v-2-half,u+8,v-2+half,C.black)
      stroke(u-7,v-3-half,u+7,v-3+half,ink)
      rect(u-k,v-3-bank,3,1,C.text)
      stroke(u,v+3,u+2*i,v+3+n,i<0 and hot or blue)
      rect(u-1,v+3,3,2,ink)
    end
    rect(x-5,y-4,11,9,C.black)
    rect(x-3,y-6,7,2,C.black)
    rect(x-2,y-5,5,1,C.muted)
    rect(x-3,y-1,7,3,hot)
    rect(x-2,y,5,1,C.pale)
  end
  local function scene(s,t,h,a,e,r)
    local dx=round(-r*24-a*10)
    local x=160+dx
    if s.coast then lcd.drawBitmap(s.coast,dx-36,24)
    else rect(0,24,320,80,C.indigo) rect(x-13,59,27,25,C.gold) end
    local f=(t+90)%477
    if f<106 then
      local u,v=273-f+dx,30+f//4
      stroke(u,v,u+12,v-3,edge)
      stroke(u,v,u+5,v-1,C.purple)
      rect(u,v,2,1,C.text)
    end
    if t%165<60 then mask(icon.star,62+dx,35,C.pale) end
    if t%244>125 then mask(icon.star,309+dx-40,39,aqua) end
    -- The skyline reflects in the water outside the runway.
    rect(0,104,320,40,lake)
    for i=1,18 do
      local k=(i+3)*31
      local u=(k*7+dx)%286
      local y=104+((i*9+t//8)%39)
      rect(u,y,3+((y+i)%16),1,i%4==0 and stripe or side)
    end
    local u=160+round(24*a)
    local z=103
    local lft,rgt=u-131,u+131
    tri(x,z,lft,143,rgt,143,track)
    tri(x,z,lft,143,lft+22,143,side)
    tri(x,z,rgt-22,143,rgt,143,side)
    for i=0,6 do
      local v=((i+s.phase)%7)/7
      local d=v*v
      local y=z+round(40*d)
      local mid=x+round((u-x)*d)
      local w=round(d*131)
      rect(mid-w,y,2*w+1,1,v<.5 and side or stripe)
    end
    for i=-1,1,2 do
      stroke(x,z,u+74*i,143,stripe)
      stroke(x,z,u+106*i,143,edge)
      stroke(x,z,u+115*i,143,i==-1 and rose or aqua)
      stroke(x,z,u+131*i,143,i==-1 and hot or blue)
      stroke(x,z,u+153*i-i*21,139,edge)
    end
    for i=0,4 do
      local v=((i+s.phase)%5)/5
      local d=v*v
      local y=z+round(40*d)
      local mid=x+round((u-x)*d)
      local hgt=round(14*d)+1
      local w=round(d*131)
      rect(mid-w,y-hgt,2,hgt,rose)
      rect(mid+w,y-hgt,2,hgt,aqua)
      rect(mid-w,y-hgt,2,1,C.text)
      rect(mid+w,y-hgt,2,1,C.text)
      local y2=min(143,y+round(5*d))
      stroke(mid,y,x+round((u-x)*(y2-z)/40),y2,C.pale)
    end
    -- Edge marker streaks project as the square of travel.
    if h>.19 then
      for i=0,5 do
        local v=((s.phase+i)%6)/6
        local d=v*v
        local k=i%2*2-1
        local m=k<0 and 6-x or 313-x
        local q=math.min(1,v+(.055+h*.10))
        local y=round(37*d)
        local b=round(37*q*q)
        local x1=round(x+d*m)
        local x2=round(x+q*q*m)
        stroke(x1,103+y,x2,103+b,k<0 and rose or aqua)
        rect(x2,103+b,1,1,C.pale)
      end
    end
    quad(160+round(a*41+r*15),102-round(15*e+h*9)+round(math.sin(t*.052)),a,t,h)
  end
  local function stickId(k)
    local item=getFieldInfo(k)
    return item and item.id or k
  end
  local function axis(k)
    return clamp((getValue(k) or 0)/1024,-1,1)
  end
  local function label(cx,k,v,c)
    local b=fmt("%+d",round(100*v))
    local x=cx-((k=="YAW" and 29 or k=="PITCH" and 35 or 28)+6+#b*8-(byte(b)==45 and 3 or 0))//2
    text(text(x,224,k,C.muted,ui)+6,224,b,c,ui)
  end
  local function dashboard(s,d,h,a,e,r)
    local v=round(h*100)
    if s.scope then lcd.drawBitmap(s.scope,0,144)
    else
      rect(0,144,320,96,C.base)
      for x=53,267,214 do rect(x-27,182,55,1,C.rail) rect(x,155,1,55,C.rail) end
    end
    local l,q=s.left,s.right
    stick(l,53+round(r*26),182-round(h*52-26))
    stick(q,267+round(a*26),182-round(e*26))
    pad(l,amber,leftTrail,d.motion)
    pad(q,aqua,rightTrail,d.motion)
    for i=1,round(h*40)*8,8 do
      local x,y,u,z,x2,y2,u2,z2=byte(dial,i,i+7)
      local c=led[(i-1)//40+1]
      line(x,y,u,z,SOLID,c)
      line(x2,y2,u2,z2,SOLID,c)
    end
    local st=tostring(v)
    local x=160-(15*#st+13)//2
    text(text(x,176,st,C.text,big)+1,185,"%",amber,ui)
    text(160-(8+9+7+9+8+8+6+7)//2,205,"THROTTLE",C.muted,ui,9)
    label(53,"YAW",r,amber)
    label(160,"PITCH",e,aqua)
    label(267,"ROLL",a,aqua)
  end
  function simulator(w,d)
    if not model.getModule or not d.lost or d.test or (getRSSI and getRSSI()>0) then return false end
    local m0,m1=model.getModule(0),model.getModule(1)
    if not m0 or not m1 or m0.Type~=0 or m1.Type~=0 then return false end
    local now=d.now
    entry(w,d,true)
    local s=w.sim
    if not s then
      s={start=now,tm=now,left={pos=0},right={pos=0},phase=0}
      w.sim=s
      s.thr,s.ail,s.ele,s.rud=stickId("thr"),stickId("ail"),stickId("ele"),stickId("rud")
      s.coast=load("coast",392,86)
      s.scope=load("scope",320,96)
    end
    local h=(axis(s.thr)+1)*.5
    local a,e,r=axis(s.ail),axis(s.ele),axis(s.rud)
    local dt=now-s.tm
    if dt<0 then s.start=now end
    if d.motion then s.phase=(s.phase+clamp(dt,0,12)*(.003+.047*h))%210 end
    s.tm=now
    if d.motion then scene(s,now,h,a,e,r) else scene(s,0,0,0,0,0) end
    dashboard(s,d,h,a,e,r)
    rect(0,0,320,24,C.head)
    mask(icon.dawn,6,4,amber)
    mask(icon.ridge,6,4,C.pale)
    text(32,7,"SOLIS",C.text,ui,7)
    rect(72,4,34,16,rose)
    text(79,7,"SIM",C.base,ui,8)
    local sec=(now-s.start)//100
    if sec~=s.sec then
      s.clock=fmt("%02d:%02d",sec//60,sec%60)
      s.sec=sec
    end
    text(160-(#s.clock*4-2),7,s.clock,C.text,ui,10)
    local c=not d.tx and C.dim or d.tx<=20 and C.red or d.tx<=45 and C.amber or C.green
    right(288,7,d.txText,c,ui)
    mask(icon.tx,294,7,c)
    if d.tx and d.tx>0 then rect(297,10,max(1,round(d.tx*.11)),4,c) end
    return true
  end
end

local function background(w)
  if not w.live then return end
  local now=getTime()
  if w.d.lastTime and now-w.d.lastTime>=5 then
    poll(w,now)
    leds(w)
  end
end

local function refresh(w,event)
  if not mask or not tri or not clip then
    lcd.drawText(4,4,"Solis / EdgeTX 2.12",SMLSIZE+C.text)
    return
  end
  local z=w.zone
  if event==nil and (z.w<320 or z.h<240) then
    rect(0,0,z.w,z.h,C.base)
    lcd.drawText(4,4,"Solis / Full screen",SMLSIZE+C.text)
    return
  end
  w.live=true
  local d=poll(w,getTime())
  leds(w)
  if d.name=="SIM" and simulator(w,d) then return end
  entry(w,d,false)
  if w.sim then w.sim=nil end
  attitude(d)
  readouts(d)
  header(d)
  battery(d)
  link(d)
  lamps(d)
  footer(d)
end

-- Data only. Each string is a width, height and width*height alpha samples.
-- Same A8 layout as Bitmap.toMask on the V12. No runtime SD card I/O.
ui = {
  [65]="\009\000\011\000\000\000\000\150\208\136\000\000\000\000\000\025\255\255\255\015\000\000\000\000\106\255\174\255\089\000\000\000\000\201\255\058\255\185\000\000\000\019\255\205\000\224\255\014\000\000\092\255\200\111\210\255\085\000\000\183\255\255\255\255\255\177\000\019\255\243\020\016\022\250\255\018\088\255\141\000\000\000\146\255\087\012\018\000\000\000\000\000\018\012\000\000\000\000\000\000\000\000\000",
  [66]="\008\000\011\000\053\189\198\205\188\107\000\000\080\255\254\224\255\255\127\000\072\255\103\000\000\255\227\000\074\255\146\046\097\255\124\000\078\255\255\255\255\231\024\000\074\255\147\048\076\255\219\000\072\255\100\000\000\189\255\022\077\255\206\147\175\255\231\000\074\255\255\255\255\216\053\000\000\019\015\013\012\000\000\000\000\000\000\000\000\000\000\000",
  [67]="\008\000\011\000\000\013\155\252\255\183\036\000\000\201\255\238\224\255\238\024\108\255\160\000\000\112\255\155\200\255\025\000\000\000\074\055\231\255\010\000\000\000\000\000\213\255\015\000\000\000\023\020\138\255\109\000\000\066\255\157\024\249\255\169\154\255\255\052\000\048\213\255\255\235\074\000\000\000\000\030\033\000\000\000\000\000\000\000\000\000\000\000",
  [68]="\008\000\011\000\120\223\233\237\193\077\000\000\156\255\230\221\255\255\107\000\148\255\042\000\024\232\255\024\150\255\056\000\000\106\255\094\150\255\054\000\000\075\255\122\150\255\057\000\000\090\255\105\148\255\036\000\000\194\255\041\153\255\170\148\218\255\160\000\141\255\255\255\250\136\000\000\010\019\014\013\000\000\000\000\000\000\000\000\000\000\000\000",
  [69]="\007\000\011\000\090\223\231\239\239\239\054\117\255\241\221\222\221\050\108\255\072\000\000\000\000\110\255\118\043\047\038\000\113\255\255\255\255\255\013\110\255\142\077\082\070\000\108\255\064\000\000\000\000\113\255\190\148\151\148\033\107\255\255\255\255\255\064\000\019\015\014\014\014\000\000\000\000\000\000\000\000",
  [70]="\007\000\011\000\063\223\231\239\238\239\067\079\255\250\220\220\220\062\072\255\117\000\000\000\000\073\255\117\000\000\000\000\077\255\251\226\230\191\000\076\255\229\189\191\160\000\072\255\111\000\000\000\000\074\255\129\000\000\000\000\068\255\117\000\000\000\000\000\019\000\000\000\000\000\000\000\000\000\000\000\000",
  [71]="\009\000\011\000\000\000\092\221\255\224\099\000\000\000\102\255\255\219\255\255\109\000\019\255\245\032\000\037\255\255\012\081\255\125\000\000\000\000\023\000\110\255\090\000\070\194\176\165\034\094\255\111\000\090\229\255\255\059\034\255\212\000\000\000\191\255\024\000\157\255\218\146\204\255\170\000\000\000\155\255\255\255\170\012\000\000\000\000\014\037\019\000\000\000\000\000\000\000\000\000\000\000\000",
  [72]="\009\000\011\000\013\218\156\000\000\000\156\218\013\018\255\205\000\010\000\205\255\018\016\255\191\000\000\000\191\255\016\018\255\218\069\075\069\218\255\018\020\255\255\255\255\255\255\255\020\018\255\218\069\075\069\218\255\018\016\255\191\000\000\000\191\255\016\016\255\201\000\010\000\201\255\016\015\255\185\000\000\000\185\255\015\000\018\013\000\000\000\013\018\000\000\000\000\000\000\000\000\000\000",
  [73]="\003\000\011\000\088\241\068\110\255\086\109\255\085\110\255\086\110\255\086\110\255\086\110\255\085\110\255\086\103\255\080\000\020\000\000\000\000",
  [74]="\007\000\011\000\000\000\000\000\092\207\053\000\000\000\000\131\255\076\000\000\000\000\124\255\072\000\000\000\000\125\255\073\000\000\000\000\125\255\073\016\043\019\000\127\255\073\109\255\089\000\125\255\073\058\255\210\084\235\255\032\000\131\255\255\255\107\000\000\000\018\038\013\000\000\000\000\000\000\000\000\000",
  [75]="\008\000\011\000\152\223\023\000\000\189\222\045\197\255\032\000\166\255\134\000\189\255\000\110\255\169\000\000\194\255\086\255\204\000\000\000\191\255\255\255\176\000\000\000\185\255\226\185\255\087\000\000\187\255\045\000\255\250\014\000\194\255\029\000\107\255\167\000\178\255\028\000\000\198\255\066\012\019\000\000\000\000\019\016\000\000\000\000\000\000\000\000",
  [76]="\006\000\011\000\184\208\000\000\000\000\239\255\000\000\000\000\229\255\000\000\000\000\231\255\000\000\000\000\231\255\000\000\000\000\231\255\013\000\000\000\231\255\000\000\000\000\231\255\148\143\145\088\209\255\255\255\255\172\015\019\014\014\014\000\000\000\000\000\000\000",
  [77]="\011\000\011\000\036\216\222\142\000\000\000\157\223\202\015\048\255\255\253\012\000\022\255\255\255\021\045\255\246\255\082\000\101\255\243\255\019\043\255\183\255\179\000\200\251\197\255\016\042\255\146\201\255\018\255\175\178\255\016\042\255\139\106\255\108\255\079\180\255\016\042\255\148\019\255\235\255\000\191\255\016\043\255\164\000\212\255\189\000\205\255\016\040\255\153\000\111\255\091\000\189\255\015\000\019\011\000\000\019\000\000\013\018\000\000\000\000\000\000\000\000\000\000\000\000",
  [78]="\009\000\011\000\048\223\196\000\000\000\148\223\020\065\255\255\125\000\000\194\255\025\063\255\255\255\034\000\188\255\024\061\255\174\255\195\000\190\255\024\057\255\131\133\255\051\172\255\024\057\255\148\000\255\211\179\255\025\057\255\157\000\113\255\255\255\028\058\255\156\000\000\212\255\255\030\054\255\143\000\000\053\255\246\026\000\019\010\000\000\000\015\019\000\000\000\000\000\000\000\000\000\000",
  [79]="\009\000\011\000\000\000\097\223\255\223\097\000\000\000\107\255\255\218\255\255\108\000\020\255\244\030\000\029\244\255\020\082\255\125\000\011\000\125\255\082\110\255\088\000\000\000\088\255\110\094\255\107\000\013\000\107\255\094\035\255\211\000\000\000\211\255\035\000\158\255\216\146\216\255\158\000\000\000\155\255\255\255\156\000\000\000\000\000\015\037\015\000\000\000\000\000\000\000\000\000\000\000\000",
  [80]="\007\000\011\000\150\223\234\237\187\052\000\196\255\222\223\255\253\033\190\255\016\000\105\255\129\191\255\016\000\045\255\147\190\255\092\081\212\255\070\188\255\255\255\255\130\000\190\255\062\040\019\000\000\195\255\016\000\000\000\000\179\255\025\000\000\000\000\013\019\000\000\000\000\000\000\000\000\000\000\000\000",
  [81]="\009\000\011\000\000\000\097\223\255\223\097\000\000\000\107\255\255\218\255\255\108\000\020\255\244\030\000\029\244\255\020\082\255\125\000\012\000\125\255\082\110\255\088\000\000\000\089\255\110\094\255\107\000\045\000\103\255\094\035\255\212\000\156\209\208\255\035\000\158\255\209\160\255\255\145\000\000\000\155\255\255\254\255\117\000\000\000\000\015\041\018\122\196\018\000\000\000\000\000\000\000\000\000",
  [82]="\007\000\011\000\177\224\237\235\180\044\000\233\255\219\227\255\243\023\230\255\000\000\123\255\101\232\255\000\000\089\255\110\227\255\153\153\252\255\036\224\255\255\255\255\077\000\230\255\000\110\255\100\000\235\255\000\000\252\255\014\217\242\010\000\103\255\117\015\018\000\000\000\018\019\000\000\000\000\000\000\000",
  [83]="\007\000\011\000\000\076\220\255\235\099\000\056\255\255\189\248\255\099\153\255\051\000\019\206\140\114\255\197\078\015\000\000\011\168\255\255\255\160\011\000\000\035\103\207\255\155\163\184\000\000\000\255\234\162\255\193\116\183\255\162\000\164\255\255\255\180\016\000\000\018\038\021\000\000\000\000\000\000\000\000\000",
  [84]="\008\000\011\000\097\239\237\227\224\237\239\097\089\220\217\255\255\217\219\089\000\000\000\224\249\000\000\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\000\000\000\228\251\000\000\000\000\000\000\233\255\000\000\000\000\000\000\215\237\000\000\000\000\000\000\015\016\000\000\000\000\000\000\000\000\000\000\000",
  [85]="\008\000\011\000\119\223\042\000\000\087\223\067\155\255\055\000\000\113\255\088\148\255\053\000\000\108\255\084\150\255\053\000\000\109\255\085\150\255\054\000\000\110\255\085\151\255\048\000\000\103\255\086\134\255\098\000\000\157\255\072\046\255\255\156\173\255\240\013\000\084\239\255\255\217\048\000\000\000\000\034\030\000\000\000\000\000\000\000\000\000\000\000",
  [86]="\009\000\011\000\109\223\089\000\000\000\124\226\072\061\255\198\000\000\000\240\255\026\000\228\255\022\000\046\255\186\000\000\135\255\096\000\129\255\096\000\000\048\255\185\000\219\255\022\000\000\000\240\255\030\255\206\000\000\000\000\144\255\136\255\110\000\000\000\000\053\255\255\255\030\000\000\000\000\000\211\255\188\000\000\000\000\000\000\000\018\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [87]="\012\000\011\000\148\223\048\000\023\220\190\000\000\084\222\105\124\255\116\000\078\255\255\038\000\167\255\074\043\255\185\000\146\255\255\095\000\237\255\011\000\248\249\000\216\229\254\160\000\255\198\000\000\177\255\041\255\146\197\222\061\255\125\000\000\107\255\128\255\069\128\255\141\255\059\000\000\044\255\224\255\015\065\255\231\255\011\000\000\000\239\255\224\000\018\255\255\197\000\000\000\000\160\255\145\000\000\188\255\114\000\000\000\000\000\019\000\000\000\000\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [88]="\008\000\011\000\109\229\109\000\000\113\229\096\024\252\255\019\023\255\241\016\000\072\255\158\167\255\057\000\000\000\178\255\255\162\000\000\000\000\037\255\255\032\000\000\000\000\176\255\255\175\000\000\000\081\255\152\172\255\073\000\024\255\255\000\026\255\246\018\172\255\088\000\000\118\255\153\026\016\000\000\000\000\018\024\000\000\000\000\000\000\000\000",
  [89]="\008\000\011\000\184\221\043\000\000\069\223\151\094\255\184\000\000\215\255\061\000\194\255\035\062\255\160\000\000\044\255\185\204\255\024\000\000\000\165\255\255\136\000\000\000\000\022\255\251\011\000\000\000\000\000\250\224\000\000\000\000\000\000\255\233\000\000\000\000\000\000\237\215\000\000\000\000\000\000\016\015\000\000\000\000\000\000\000\000\000\000\000",
  [90]="\008\000\011\000\040\234\239\239\239\223\222\040\036\215\220\220\216\255\255\026\000\000\000\000\117\255\092\000\000\000\000\054\255\193\000\000\000\000\000\229\255\023\000\000\000\000\144\255\098\000\000\000\000\053\255\161\000\000\000\000\014\232\255\156\146\146\142\024\045\255\255\255\255\255\255\046\000\016\019\015\014\014\013\000\000\000\000\000\000\000\000\000",
  [48]="\008\000\011\000\000\000\156\255\255\135\000\000\000\160\255\206\219\255\124\000\032\255\200\000\000\232\255\011\088\255\106\000\000\145\255\054\109\255\086\000\000\121\255\073\098\255\096\000\000\133\255\063\048\255\167\000\000\205\255\022\000\208\255\133\150\255\174\000\000\033\213\255\255\195\019\000\000\000\000\032\029\000\000\000\000\000\000\000\000\000\000\000",
  [49]="\008\000\011\000\000\000\000\114\224\172\000\000\000\000\163\255\255\228\000\000\000\000\212\087\240\229\000\000\000\000\000\000\253\229\000\000\000\000\000\000\252\229\000\000\000\000\000\000\252\229\000\000\000\000\000\000\251\228\000\000\000\000\000\000\255\233\000\000\000\000\000\000\237\215\000\000\000\000\000\000\016\015\000\000\000\000\000\000\000\000\000\000",
  [50]="\008\000\011\000\000\000\130\232\228\123\000\000\000\157\255\209\219\255\138\000\000\246\210\000\000\241\254\000\000\016\010\000\000\254\228\000\000\000\000\000\176\255\082\000\000\000\000\172\255\136\000\000\000\000\170\255\110\000\000\000\000\169\255\244\136\148\133\010\000\230\255\255\255\255\255\020\000\013\019\018\014\014\013\000\000\000\000\000\000\000\000\000",
  [51]="\008\000\011\000\000\000\131\232\228\118\000\000\000\183\255\209\223\255\121\000\000\194\153\000\000\255\233\000\000\000\000\040\096\255\153\000\000\000\015\255\255\226\018\000\000\000\000\069\110\255\201\000\019\128\070\000\000\190\255\021\015\255\255\128\138\255\226\000\000\057\230\255\255\219\045\000\000\000\000\033\031\000\000\000\000\000\000\000\000\000\000\000",
  [52]="\008\000\011\000\000\000\000\015\175\188\057\000\000\000\000\148\255\255\091\000\000\000\050\255\233\255\086\000\000\000\222\241\102\255\085\000\000\099\255\061\076\255\079\000\023\254\207\000\109\255\092\000\103\255\255\255\255\255\255\097\047\139\146\145\193\255\186\050\000\000\000\000\079\255\065\000\000\000\000\000\013\032\012\000\000\000\000\000\000\000\000\000",
  [53]="\008\000\011\000\000\099\223\234\235\239\124\000\000\152\255\222\219\223\114\000\000\177\255\000\000\000\000\000\000\207\249\156\220\140\000\000\000\204\255\207\224\255\153\000\000\000\026\000\000\229\255\000\000\108\067\000\000\201\255\012\000\243\255\098\116\255\186\000\000\042\220\255\255\202\025\000\000\000\000\033\030\000\000\000\000\000\000\000\000\000\000\000",
  [54]="\008\000\011\000\000\000\090\213\228\125\000\000\000\089\255\254\237\255\167\000\000\245\241\000\000\143\186\000\044\255\143\129\222\140\000\000\076\255\251\222\215\255\193\000\070\255\218\000\000\198\255\031\032\255\179\000\000\166\255\035\000\195\255\111\105\255\218\000\000\025\204\255\255\218\038\000\000\000\000\030\033\000\000\000\000\000\000\000\000\000\000\000",
  [55]="\008\000\011\000\016\220\239\239\238\223\185\000\015\201\220\219\218\255\243\000\000\000\000\000\062\255\138\000\000\000\000\000\223\255\019\000\000\000\000\069\255\148\000\000\000\000\000\215\255\024\000\000\000\000\063\255\156\000\000\000\000\000\215\255\028\000\000\000\000\047\255\150\000\000\000\000\000\000\010\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [56]="\008\000\011\000\000\016\168\255\255\150\000\000\000\176\255\177\193\255\142\000\000\255\228\000\000\255\234\000\000\178\255\069\088\255\141\000\000\041\255\255\255\233\015\000\014\233\242\089\109\255\201\000\070\255\119\000\000\187\255\038\034\255\248\092\111\255\249\015\000\082\243\255\255\227\059\000\000\000\000\035\032\000\000\000\000\000\000\000\000\000\000\000",
  [57]="\008\000\011\000\000\021\177\255\251\122\000\000\000\204\255\166\201\255\109\000\055\255\152\000\000\235\249\000\070\255\135\000\000\227\255\033\020\255\255\131\179\255\255\046\000\050\221\255\177\178\255\028\020\113\070\000\000\234\242\000\013\255\255\117\178\255\116\000\000\050\231\255\255\156\000\000\000\000\000\035\022\000\000\000\000\000\000\000\000\000\000\000",
  [37]="\012\000\011\000\000\045\237\255\080\000\000\019\208\040\000\000\000\196\199\154\245\000\000\184\189\000\000\000\000\237\105\034\255\000\076\255\013\000\000\000\000\147\255\243\198\000\255\091\000\000\000\000\000\000\120\141\000\164\196\000\068\054\000\000\000\000\000\000\062\255\013\147\255\255\106\000\000\000\000\000\243\103\000\255\069\132\229\000\000\000\000\156\212\000\000\255\095\153\221\000\000\000\043\240\033\000\000\125\255\255\084\000\000\000\012\010\000\000\000\000\034\025\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [43]="\008\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\109\109\000\000\000\000\000\000\230\230\000\000\000\000\036\041\222\222\041\036\000\000\243\255\255\255\255\243\000\000\062\073\229\229\073\062\000\000\000\000\229\229\000\000\000\000\000\000\110\110\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [58]="\004\000\011\000\000\000\000\000\000\000\000\000\000\041\033\000\000\255\226\000\000\163\140\000\000\000\000\000\000\000\000\000\000\196\169\000\000\250\218\000\000\020\016\000\000\000\000\000",
  [63]="\006\000\011\000\000\119\230\226\113\000\145\255\219\229\255\113\161\186\000\000\255\209\000\000\000\142\255\135\000\000\170\255\155\000\000\024\255\188\000\000\000\000\087\031\000\000\000\040\209\123\000\000\000\063\255\177\000\000\000\000\030\000\000\000\000\000\000\000\000\000",
  [46]="\004\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\196\169\000\000\250\218\000\000\020\016\000\000\000\000\000",
  [33]="\004\000\011\000\000\198\179\000\000\249\226\000\000\246\223\000\000\249\226\000\000\246\223\000\000\249\227\000\000\056\051\000\000\179\180\000\000\248\246\000\000\020\020\000\000\000\000\000",
  [47]="\004\000\011\000\000\000\170\255\000\000\237\189\000\028\255\107\000\087\255\038\000\162\245\000\000\232\178\000\026\255\102\000\090\255\038\000\169\250\000\000\252\183\000\000\081\038\000\000",
  [32]="\004\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [98]="\007\000\011\000\119\223\042\000\000\000\000\155\255\047\000\000\000\000\150\255\068\145\138\020\000\152\255\238\253\255\217\000\146\255\132\000\157\255\078\151\255\041\000\072\255\121\147\255\058\000\092\255\110\151\255\212\088\232\255\043\144\255\169\255\255\127\000\010\019\000\028\028\000\000\000\000\000\000\000\000\000",
  [99]="\007\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\107\164\120\012\000\000\195\255\249\255\234\021\085\255\150\000\107\232\057\146\255\057\000\000\000\000\136\255\070\000\014\052\013\054\255\210\051\176\255\064\000\124\255\255\255\153\000\000\000\031\069\038\000\000\000\000\000\000\000\000\000",
  [109]="\010\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\078\140\036\143\121\000\082\154\081\000\165\255\229\255\255\182\255\255\255\075\144\255\109\020\255\255\026\090\255\148\150\255\044\000\240\237\000\046\255\150\148\255\054\000\242\241\000\054\255\148\152\255\054\000\246\246\000\054\255\152\140\255\050\000\227\227\000\050\255\140\010\019\000\000\016\016\000\000\019\010\000\000\000\000\000\000\000\000\000\000",
  [100]="\007\000\011\000\000\000\000\000\042\223\119\000\000\000\000\047\255\155\000\024\140\147\073\255\151\014\230\255\252\246\255\152\100\255\136\000\129\255\146\148\255\051\000\037\255\151\136\255\069\000\054\255\147\061\255\219\086\212\255\151\000\139\255\255\169\255\145\000\000\029\028\000\019\010\000\000\000\000\000\000\000",
  [104]="\007\000\011\000\074\188\056\000\000\000\000\116\255\085\000\000\000\000\109\255\082\116\152\050\000\113\255\234\255\255\255\033\109\255\170\013\151\255\102\109\255\085\000\087\255\110\109\255\095\000\095\255\108\110\255\095\000\095\255\110\106\255\091\000\091\255\106\012\032\010\000\010\032\012\000\000\000\000\000\000\000",
  [115]="\006\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\072\163\163\066\000\103\255\232\233\255\109\199\255\053\000\080\046\085\255\255\252\147\021\000\042\094\173\255\213\175\248\055\048\255\221\061\231\255\255\219\047\000\000\035\035\000\000\000\000\000\000\000\000",
  [121]="\007\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\114\138\010\000\022\140\089\157\255\074\000\114\255\105\032\255\164\000\216\255\000\000\218\246\023\255\165\000\000\113\255\145\255\063\000\000\028\255\255\237\000\000\000\000\179\255\136\000\000\000\000\168\255\040\000\000\037\230\255\189\000\000\000",
  [122]="\007\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\011\139\151\151\141\130\012\020\239\255\253\255\255\016\000\000\000\131\255\096\000\000\000\073\255\183\000\000\000\024\255\222\000\000\000\010\207\255\163\109\112\019\044\255\255\255\255\255\046\000\016\019\016\014\014\000\000\000\000\000\000\000\000",
  [45]="\005\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\070\070\070\070\070\255\255\255\255\255\070\070\070\070\070\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [95]="\005\000\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\015\015\015\015\015\255\255\255\255\255\118\118\118\118\118",
}
big = {
  [48]="\015\000\020\000\000\000\000\000\076\172\220\232\213\155\054\000\000\000\000\000\000\010\177\255\255\255\255\255\255\255\140\000\000\000\000\000\193\255\255\255\255\255\255\255\255\255\138\000\000\000\084\255\255\255\145\041\023\054\182\255\255\255\036\000\000\186\255\255\153\000\000\000\000\000\206\255\255\128\000\000\235\255\255\037\000\000\000\000\000\089\255\255\184\000\018\252\255\252\013\000\000\000\000\000\055\255\255\208\000\020\255\255\249\010\000\000\000\000\000\053\255\255\211\000\020\255\255\249\010\000\000\000\000\000\053\255\255\211\000\020\255\255\249\010\000\000\000\000\000\053\255\255\211\000\020\255\255\249\010\000\000\000\000\000\053\255\255\211\000\020\255\255\248\010\000\000\000\000\000\053\255\255\211\000\013\248\255\255\020\000\000\000\000\000\064\255\255\201\000\000\221\255\255\063\000\000\000\000\000\125\255\255\167\000\000\156\255\255\208\010\000\000\000\035\250\255\255\096\000\000\044\255\255\255\233\144\124\158\255\255\255\246\012\000\000\000\112\255\255\255\255\255\255\255\255\255\066\000\000\000\000\000\082\223\255\255\255\255\255\201\052\000\000\000\000\000\000\000\000\050\090\102\085\040\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [49]="\015\000\020\000\000\000\000\000\000\000\099\151\147\148\151\116\000\000\000\000\000\000\000\000\019\255\255\255\255\255\228\000\000\000\000\000\000\000\000\116\255\255\255\255\255\212\000\000\000\000\000\000\000\000\228\255\255\109\255\255\215\000\000\000\000\000\000\000\073\255\255\202\040\255\255\215\000\000\000\000\000\000\000\190\255\255\095\032\255\255\215\000\000\000\000\000\000\033\255\255\255\010\046\255\255\215\000\000\000\000\000\000\164\255\255\169\000\055\255\255\215\000\000\000\000\000\000\096\117\117\036\000\052\255\255\215\000\000\000\000\000\000\000\000\000\000\000\051\255\255\215\000\000\000\000\000\000\000\000\000\000\000\051\255\255\215\000\000\000\000\000\000\000\000\000\000\000\051\255\255\215\000\000\000\000\000\000\000\000\000\000\000\051\255\255\215\000\000\000\000\000\000\000\000\000\000\000\051\255\255\215\000\000\000\000\000\000\000\000\000\000\000\051\255\255\215\000\000\000\000\000\000\000\000\000\000\000\051\255\255\213\000\000\000\000\000\000\000\000\000\000\000\052\255\255\218\000\000\000\000\000\000\000\000\000\000\000\047\255\255\201\000\000\000\000\000\000\000\000\000\000\000\000\019\019\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [50]="\015\000\020\000\000\000\000\000\053\156\216\231\213\151\045\000\000\000\000\000\000\000\136\255\255\255\255\255\255\255\123\000\000\000\000\000\128\255\255\255\255\255\255\255\255\255\111\000\000\000\026\255\255\255\173\047\024\050\178\255\255\255\018\000\000\098\255\255\210\000\000\000\000\000\226\255\255\080\000\000\151\255\255\138\000\000\000\000\000\156\255\255\111\000\000\075\143\143\062\000\000\000\000\000\175\255\255\108\000\000\000\000\000\000\000\000\000\000\032\255\255\255\070\000\000\000\000\000\000\000\000\000\080\239\255\255\249\011\000\000\000\000\000\000\057\148\231\255\255\255\255\090\000\000\000\000\000\043\196\255\255\255\255\255\255\103\000\000\000\000\000\056\255\255\255\255\255\248\155\034\000\000\000\000\000\000\237\255\255\255\176\084\014\000\000\000\000\000\000\000\084\255\255\252\055\000\000\000\000\000\000\000\000\000\000\146\255\255\141\000\000\000\000\000\000\000\000\000\000\000\169\255\255\253\239\237\237\237\237\237\234\237\062\000\000\176\255\255\255\255\255\255\255\255\255\255\255\078\000\000\162\255\255\255\255\255\255\255\255\255\255\255\068\000\000\011\019\019\019\019\019\019\019\019\019\019\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [51]="\015\000\020\000\000\057\130\127\129\129\129\129\129\129\129\128\129\035\000\000\129\255\255\255\255\255\255\255\255\255\255\255\081\000\000\131\255\255\255\255\255\255\255\255\255\255\255\076\000\000\046\106\103\106\106\109\106\089\132\255\255\255\079\000\000\000\000\000\000\000\000\000\097\227\255\255\255\065\000\000\000\000\000\000\000\091\230\255\255\255\209\068\000\000\000\000\000\000\045\200\255\255\255\227\096\000\000\000\000\000\000\000\000\136\255\255\255\157\023\000\000\000\000\000\000\000\000\000\127\255\255\255\249\249\221\116\000\000\000\000\000\000\000\134\255\255\255\255\255\255\255\184\000\000\000\000\000\000\033\073\072\074\084\158\255\255\255\098\000\000\000\000\000\000\000\000\000\000\000\138\255\255\186\000\000\200\243\237\033\000\000\000\000\000\061\255\255\205\000\000\227\255\255\074\000\000\000\000\000\087\255\255\195\000\000\161\255\255\220\020\000\000\000\015\220\255\255\143\000\000\048\255\255\255\245\153\123\150\241\255\255\255\040\000\000\000\114\255\255\255\255\255\255\255\255\255\110\000\000\000\000\000\080\219\255\255\255\255\255\220\080\000\000\000\000\000\000\000\000\046\087\102\088\047\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [52]="\015\000\020\000\000\000\000\000\000\000\100\112\110\111\113\064\000\000\000\000\000\000\000\000\084\255\255\255\255\255\166\000\000\000\000\000\000\000\000\234\255\255\226\255\255\156\000\000\000\000\000\000\000\116\255\255\173\088\255\255\158\000\000\000\000\000\000\019\255\255\255\030\098\255\255\158\000\000\000\000\000\000\148\255\255\166\000\112\255\255\158\000\000\000\000\000\035\255\255\255\026\000\109\255\255\158\000\000\000\000\000\182\255\255\127\000\000\108\255\255\158\000\000\000\000\058\255\255\240\000\000\000\108\255\255\158\000\000\000\000\205\255\255\096\000\012\000\110\255\255\160\000\000\000\094\255\255\197\000\000\000\000\098\255\255\151\000\000\000\157\255\255\153\085\089\089\085\161\255\255\196\084\089\030\146\255\255\255\255\255\255\255\255\255\255\255\255\255\099\162\255\255\255\255\255\255\255\255\255\255\255\255\255\101\075\140\139\140\140\140\142\140\194\255\255\219\139\142\047\000\000\000\000\000\000\000\000\095\255\255\148\000\000\000\000\000\000\000\000\000\000\000\112\255\255\162\000\000\000\000\000\000\000\000\000\000\000\105\255\255\154\000\000\000\000\000\000\000\000\000\000\000\012\031\031\018\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [53]="\015\000\020\000\000\029\151\150\151\151\151\151\151\151\150\151\141\011\000\000\057\255\255\255\255\255\255\255\255\255\255\255\022\000\000\053\255\255\255\255\255\255\255\255\255\255\255\022\000\000\054\255\255\240\106\106\106\106\106\105\106\099\000\000\000\054\255\255\210\000\000\000\000\000\000\000\000\000\000\000\054\255\255\217\000\000\000\000\000\000\000\000\000\000\000\054\255\255\210\000\078\153\173\142\065\000\000\000\000\000\054\255\255\221\155\255\255\255\255\255\180\010\000\000\000\053\255\255\255\255\255\255\255\255\255\255\179\000\000\000\057\255\255\255\255\091\024\040\158\255\255\255\058\000\000\023\109\107\107\057\000\000\000\000\191\255\255\141\000\000\000\000\000\000\000\000\000\000\000\098\255\255\175\000\000\139\194\194\063\000\000\000\000\000\089\255\255\179\000\000\202\255\255\131\000\000\000\000\000\136\255\255\160\000\000\129\255\255\245\031\000\000\000\040\253\255\255\097\000\000\032\255\255\255\251\152\124\158\255\255\255\251\014\000\000\000\102\255\255\255\255\255\255\255\255\255\075\000\000\000\000\000\078\220\255\255\255\255\255\211\063\000\000\000\000\000\000\000\000\048\088\102\087\044\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [54]="\015\000\020\000\000\000\000\000\063\160\216\232\221\176\086\000\000\000\000\000\000\000\161\255\255\255\255\255\255\255\194\019\000\000\000\000\164\255\255\255\255\255\255\255\255\255\201\000\000\000\053\255\255\255\160\046\023\038\142\255\255\255\070\000\000\144\255\255\183\000\000\000\000\000\199\255\255\161\000\000\190\255\255\082\000\000\000\000\000\077\180\178\110\000\000\205\255\255\059\000\030\064\070\042\000\000\000\000\000\000\205\255\255\073\146\255\255\255\255\219\078\000\000\000\000\205\255\255\255\255\255\255\255\255\255\255\092\000\000\000\205\255\255\255\211\103\076\111\226\255\255\255\025\000\000\205\255\255\207\000\000\000\000\010\227\255\255\117\000\000\205\255\255\086\000\000\000\000\000\112\255\255\169\000\000\205\255\255\064\000\000\000\000\000\087\255\255\180\000\000\188\255\255\100\000\000\000\000\000\127\255\255\164\000\000\124\255\255\231\023\000\000\000\035\248\255\255\100\000\000\025\255\255\255\246\152\124\158\255\255\255\249\014\000\000\000\090\255\255\255\255\255\255\255\255\255\067\000\000\000\000\000\070\217\255\255\255\255\255\200\052\000\000\000\000\000\000\000\000\047\089\102\085\040\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [55]="\015\000\020\000\000\063\130\127\129\129\129\129\129\129\129\127\129\047\000\000\143\255\255\255\255\255\255\255\255\255\255\255\109\000\000\145\255\255\255\255\255\255\255\255\255\255\255\101\000\000\052\106\103\106\106\106\106\107\102\227\255\255\108\000\000\000\000\000\000\000\000\000\000\014\255\255\255\073\000\000\000\000\000\000\000\000\000\000\177\255\255\209\000\000\000\000\000\000\000\000\000\000\050\255\255\255\063\000\000\000\000\000\000\000\000\000\000\195\255\255\193\000\000\000\000\000\000\000\000\000\000\066\255\255\255\047\000\000\000\000\000\000\000\000\000\000\216\255\255\173\000\000\000\000\000\000\000\000\000\000\087\255\255\255\035\000\000\000\000\000\000\000\000\000\000\232\255\255\155\000\000\000\000\000\000\000\000\000\000\109\255\255\255\023\000\000\000\000\000\000\000\000\000\013\249\255\255\134\000\000\000\000\000\000\000\000\000\000\128\255\255\251\015\000\000\000\000\000\000\000\000\000\000\228\255\255\118\000\000\000\000\000\000\000\000\000\000\020\255\255\255\023\000\000\000\000\000\000\000\000\000\000\023\246\255\229\000\000\000\000\000\000\000\000\000\000\000\000\018\019\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [56]="\015\000\020\000\000\000\000\000\094\178\221\233\221\178\094\000\000\000\000\000\000\041\215\255\255\255\255\255\255\255\215\041\000\000\000\019\245\255\255\255\255\255\255\255\255\255\245\019\000\000\120\255\255\255\117\037\022\037\117\255\255\255\120\000\000\174\255\255\128\000\000\000\000\000\128\255\255\174\000\000\173\255\255\078\000\010\000\010\000\078\255\255\173\000\000\123\255\255\180\000\000\000\000\000\180\255\255\120\000\000\022\250\255\255\210\129\108\129\210\255\255\243\019\000\000\000\026\204\255\255\255\255\255\255\255\185\021\000\000\000\000\062\219\255\255\255\255\255\255\255\205\053\000\000\000\054\255\255\255\219\143\122\142\217\255\255\255\048\000\000\183\255\255\163\000\000\000\000\000\162\255\255\179\000\000\228\255\255\034\000\000\000\000\000\034\255\255\228\000\000\231\255\255\034\000\000\000\000\000\035\255\255\232\000\000\205\255\255\164\000\000\000\000\000\164\255\255\205\000\000\101\255\255\255\219\143\122\143\219\255\255\255\101\000\000\000\178\255\255\255\255\255\255\255\255\255\178\000\000\000\000\000\120\238\255\255\255\255\255\238\120\000\000\000\000\000\000\000\000\053\090\102\090\053\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [57]="\015\000\020\000\000\000\000\000\067\165\218\232\217\163\062\000\000\000\000\000\000\000\167\255\255\255\255\255\255\255\154\000\000\000\000\000\182\255\255\255\255\255\255\255\255\255\154\000\000\000\070\255\255\255\147\042\023\047\163\255\255\255\045\000\000\164\255\255\166\000\000\000\000\000\190\255\255\133\000\000\200\255\255\072\000\000\000\000\000\097\255\255\174\000\000\204\255\255\066\000\000\000\000\000\090\255\255\179\000\000\178\255\255\133\000\000\000\000\000\160\255\255\179\000\000\097\255\255\255\088\000\000\000\101\255\255\255\179\000\000\000\219\255\255\255\232\206\235\255\255\255\255\179\000\000\000\029\216\255\255\255\255\255\243\172\255\255\179\000\000\000\000\000\091\176\204\193\143\023\074\255\255\179\000\000\025\044\042\000\000\000\000\000\000\095\255\255\177\000\000\166\255\255\142\000\011\000\013\000\140\255\255\151\000\000\122\255\255\242\021\000\000\000\042\255\255\255\085\000\000\032\255\255\255\241\145\124\161\255\255\255\239\000\000\000\000\112\255\255\255\255\255\255\255\255\255\059\000\000\000\000\000\090\229\255\255\255\255\255\199\051\000\000\000\000\000\000\000\000\053\091\102\084\037\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [43]="\012\000\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\019\019\000\000\000\000\000\000\000\000\000\125\255\255\094\000\000\000\000\000\000\000\000\138\255\255\103\000\000\000\000\000\000\000\000\129\255\255\094\000\000\000\000\000\040\047\043\156\255\255\128\043\047\036\000\020\253\255\255\255\255\255\255\255\255\230\000\021\255\255\255\255\255\255\255\255\255\249\000\013\173\190\186\232\255\255\221\185\190\156\000\000\000\000\000\125\255\255\090\000\000\000\000\000\000\000\000\134\255\255\101\000\000\000\000\000\000\000\000\144\255\255\108\000\000\000\000\000\000\000\000\067\140\140\050\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [45]="\012\000\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\062\067\067\067\067\067\067\066\068\053\000\020\255\255\255\255\255\255\255\255\255\227\000\021\255\255\255\255\255\255\255\255\255\235\000\012\161\175\174\175\175\175\175\174\175\139\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [46]="\007\000\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\046\109\048\000\000\000\076\255\255\255\078\000\000\190\255\255\255\191\000\000\191\255\255\255\191\000\000\076\255\255\255\078\000\000\000\045\107\047\000\000\000\000\000\000\000\000\000",
}
tiny = {
  [48]="\006\000\009\000\021\235\255\255\234\020\141\255\036\036\255\141\229\208\000\000\208\229\242\189\000\000\189\242\216\221\000\000\221\216\110\255\086\087\255\111\000\169\255\255\170\000\000\000\031\031\000\000\000\000\000\000\000\000",
  [49]="\006\000\009\000\000\045\245\255\133\000\000\127\165\252\145\000\000\011\000\255\146\000\000\000\000\255\145\000\000\000\000\255\144\000\000\000\000\255\147\000\000\000\000\244\136\000\000\000\000\018\010\000\000\000\000\000\000\000",
  [50]="\006\000\009\000\033\245\252\255\200\000\127\255\024\070\255\069\013\019\000\075\255\051\000\000\037\255\169\000\000\032\249\182\000\000\037\248\255\078\078\033\112\255\255\255\255\111\000\016\019\016\016\000\000\000\000\000\000\000",
  [51]="\006\000\009\000\045\255\255\255\207\000\110\215\000\056\255\075\000\000\058\152\237\033\000\000\201\255\175\000\020\013\000\022\255\132\158\255\062\076\255\129\032\215\255\255\185\012\000\000\035\030\000\000\000\000\000\000\000\000",
  [52]="\006\000\009\000\000\000\099\255\240\000\000\014\244\251\242\000\000\166\232\139\255\000\047\255\029\114\255\000\218\255\147\219\255\117\169\211\229\254\255\169\000\000\000\131\253\000\000\000\000\016\029\000\000\000\000\000\000\000",
  [53]="\006\000\009\000\040\255\255\255\255\040\059\255\038\000\010\000\095\255\175\217\103\000\063\207\150\176\255\076\000\000\000\000\255\161\120\255\054\073\255\102\020\200\255\255\169\000\000\000\036\032\000\000\000\000\000\000\000\000",
  [54]="\006\000\009\000\000\175\255\255\252\037\078\255\064\025\201\106\178\238\121\218\122\000\188\255\173\156\255\114\180\255\000\000\232\205\092\255\080\055\255\141\000\158\255\255\193\013\000\000\030\036\000\000\000\000\000\000\000\000",
  [55]="\006\000\009\000\140\255\255\254\255\118\012\028\023\120\255\050\000\000\000\242\189\000\000\000\094\255\046\000\000\000\240\204\000\000\000\086\255\054\000\000\000\210\198\000\000\000\000\023\000\000\000\000\000\000\000\000\000\000",
  [56]="\006\000\009\000\025\232\255\255\229\024\118\255\023\024\255\114\054\250\117\119\250\052\010\209\255\255\209\000\168\255\000\000\255\167\180\255\041\041\255\179\029\209\255\255\209\028\000\000\036\036\000\000\000\000\000\000\000\000",
  [57]="\006\000\009\000\031\241\254\255\202\000\164\255\025\047\255\106\201\244\000\000\255\180\077\255\231\211\255\188\012\084\134\053\243\166\122\255\045\105\255\059\015\197\255\255\131\000\000\000\035\024\000\000\000\000\000\000\000\000",
  [126]="\006\000\009\000\000\118\222\222\118\000\000\196\109\109\196\000\000\069\249\249\069\000\000\000\029\029\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [43]="\006\000\009\000\000\000\000\000\000\000\000\000\070\070\000\000\000\000\194\194\000\000\066\158\235\235\158\066\082\199\249\249\199\082\000\000\194\194\000\000\000\000\119\119\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [45]="\006\000\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\063\155\153\153\155\063\092\229\227\227\229\092\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
}
icon = {
  dawn="\021\000\016\000\000\000\000\000\000\000\000\000\000\000\025\064\067\029\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\029\163\236\255\255\239\177\044\000\000\000\000\000\000\000\000\000\000\000\000\041\229\255\255\255\254\255\255\243\063\000\000\000\000\000\000\000\000\000\000\024\222\255\250\254\255\255\254\249\255\238\029\000\000\000\000\000\000\000\000\000\060\253\255\252\255\255\255\251\255\255\255\147\000\000\000\000\000\000\000\000\000\000\056\224\255\251\252\255\255\227\084\148\236\000\000\000\000\000\000\000\000\000\000\000\024\187\255\255\251\142\019\000\009\192\029\000\000\000\000\000\000\000\000\000\000\000\000\150\193\051\000\000\000\000\027\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ridge="\021\000\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\057\103\000\000\000\000\000\000\000\000\018\000\000\000\000\000\000\000\000\000\016\219\255\130\000\000\000\000\000\000\126\226\028\000\000\000\000\000\000\000\000\173\255\247\255\162\000\000\000\008\161\255\255\199\000\000\000\000\000\000\000\119\255\254\255\255\255\209\009\027\199\255\255\255\255\149\000\000\000\000\000\068\254\254\218\067\195\251\127\069\225\255\255\175\173\255\255\092\000\000\000\027\234\254\251\057\000\008\032\085\246\255\255\146\000\018\233\253\247\044\000\000\191\255\255\112\000\000\000\136\255\255\247\100\000\000\000\078\255\255\214\015\153\255\254\170\000\000\025\183\255\251\220\058\000\000\000\000\000\157\255\255\184\045\037\039\000\000\000\020\049\034\039\013\000\000\000\000\000\000\000\039\037\046\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  tx="\019\000\011\000\082\237\255\255\255\255\255\255\255\255\255\255\255\255\255\249\100\000\000\237\219\102\100\099\098\098\098\098\098\098\098\099\100\099\201\246\019\000\255\096\000\000\000\000\000\000\000\000\000\000\000\000\000\061\255\035\000\254\098\000\008\000\000\000\000\000\000\000\000\000\000\000\069\253\082\203\255\098\000\000\000\000\000\000\000\000\000\000\000\000\000\069\252\108\255\255\098\000\000\000\000\000\000\000\000\000\000\000\000\000\069\252\107\255\254\099\000\000\000\000\000\000\000\000\000\000\000\000\000\070\253\089\227\255\091\000\000\000\000\000\000\000\000\000\000\000\000\000\057\255\037\010\251\203\070\069\067\067\067\067\067\067\067\067\067\069\068\180\255\023\000\098\240\255\255\255\255\255\255\255\255\255\255\255\255\255\249\117\000\000\000\019\040\039\040\040\040\040\040\040\040\040\040\039\040\025\000\000\000",
  case="\036\000\057\000\000\000\000\000\000\000\000\000\000\000\000\185\251\249\251\251\251\251\251\251\251\251\249\251\209\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\016\254\255\255\255\255\255\255\255\255\255\255\255\255\255\038\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\089\154\152\154\154\154\154\154\154\154\154\153\154\107\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\009\013\013\013\013\013\013\000\000\000\000\000\000\000\000\000\000\000\000\000\000\012\013\013\013\013\013\011\000\000\000\000\000\000\075\188\248\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\251\199\091\000\000\000\125\255\243\157\133\133\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\133\133\150\231\255\151\000\075\255\188\018\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\162\255\107\208\236\013\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\214\238\255\152\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\118\255\254\127\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\096\254\255\131\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\099\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\130\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\098\255\255\131\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\099\255\254\128\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\096\254\255\145\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\111\255\220\226\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\201\245\093\255\164\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\136\255\128\000\148\255\214\122\100\099\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\098\099\100\116\200\255\173\000\000\000\110\235\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\245\130\000\000",
  lit="\028\000\004\000\201\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\255\222\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\222\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\255\238",
  bolt="\014\000\014\000\000\000\000\000\000\000\000\162\203\106\000\000\000\000\000\000\000\000\000\000\113\255\255\068\000\000\000\000\000\000\000\000\000\044\249\254\216\000\000\000\000\000\000\000\000\000\000\206\255\255\137\000\008\000\000\000\000\000\000\000\134\255\251\251\034\000\000\000\000\000\000\000\000\061\254\251\255\246\162\158\159\153\015\000\000\000\012\222\255\253\255\255\255\255\255\103\000\000\000\000\157\255\251\255\252\254\247\255\109\000\000\000\000\000\043\038\040\038\202\253\255\140\000\000\000\000\000\000\000\000\000\014\236\255\166\000\000\000\000\000\000\000\000\000\000\078\255\188\000\000\000\000\000\000\000\000\000\000\000\163\225\013\000\000\000\000\000\000\000\000\000\000\013\195\041\000\000\000\000\000\000\000\000\000\000\000\042\058\000\000\000\000\000\000\000\000",
  alert="\014\000\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\157\187\000\000\000\000\000\000\000\000\000\000\000\023\249\255\044\000\000\000\000\000\000\000\000\000\000\164\208\184\196\000\000\000\000\000\000\000\000\000\044\255\044\011\255\074\000\000\000\000\000\000\000\000\202\172\076\093\138\229\000\000\000\000\000\000\000\074\255\019\154\217\000\253\109\000\000\000\000\000\000\228\155\000\152\220\000\116\249\015\000\000\000\000\109\252\018\000\128\157\000\000\232\146\000\000\000\015\252\117\000\000\075\091\000\000\082\255\034\000\000\148\216\000\000\000\181\216\000\000\000\187\183\000\051\254\139\066\071\067\093\100\067\070\068\113\255\076\187\255\252\255\255\255\255\253\255\255\255\254\253\219\035\053\041\040\040\040\041\042\040\040\040\041\051\043",
  shield="\014\000\014\000\000\000\000\000\000\023\143\159\033\000\000\000\000\000\000\000\000\046\152\249\255\255\255\166\058\000\000\000\000\079\191\255\255\160\047\037\146\247\255\205\095\000\012\242\242\120\025\000\000\000\000\018\106\229\255\033\000\234\156\000\000\000\164\194\000\000\000\118\252\020\000\219\180\000\009\000\174\239\000\000\000\145\245\009\000\199\203\000\000\000\181\242\000\000\000\168\229\000\000\184\224\000\000\000\143\170\000\000\000\192\216\000\000\120\255\037\000\000\125\150\000\000\015\249\155\000\000\008\230\183\000\000\150\177\000\000\150\247\022\000\000\000\094\255\181\025\000\000\013\160\255\128\000\000\000\000\000\101\255\240\070\051\224\255\121\000\000\000\000\000\000\000\041\203\255\255\222\057\000\000\000\000\000\000\000\000\000\000\163\184\017\000\000\000\000\000",
  flight="\014\000\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\100\080\000\000\000\000\000\000\000\000\000\000\000\012\239\222\000\000\000\000\000\000\000\000\000\000\000\136\255\255\117\000\000\000\000\000\000\000\000\000\036\247\253\253\243\029\000\000\000\000\000\000\000\000\174\255\252\252\255\169\000\000\000\000\000\000\000\064\255\252\255\255\252\255\064\000\000\000\000\000\000\208\255\250\252\253\250\254\208\000\000\000\000\000\104\255\248\255\255\255\255\248\255\111\000\000\000\016\231\255\255\214\092\079\201\255\255\238\023\000\000\145\255\221\113\010\000\000\000\098\210\255\166\000\064\234\113\013\000\000\000\000\000\000\000\097\227\086\068\028\000\000\000\000\000\000\000\000\000\000\018\075\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  lock="\014\000\014\000\000\000\000\000\000\010\060\064\016\000\000\000\000\000\000\000\000\000\072\226\255\255\237\094\000\000\000\000\000\000\000\037\249\224\102\097\206\255\060\000\000\000\000\000\000\140\255\040\000\000\017\245\176\000\000\000\000\000\000\163\254\000\000\000\000\225\198\000\000\000\000\000\000\182\254\103\047\042\092\238\209\013\000\000\000\008\186\255\253\255\255\255\255\255\255\210\018\000\000\039\255\255\254\253\255\254\254\254\253\255\066\000\000\039\253\255\253\249\066\043\239\254\252\253\065\000\000\039\255\255\254\248\042\018\235\254\252\255\065\000\000\039\253\255\253\255\244\238\255\254\253\253\065\000\000\039\255\254\253\254\255\255\253\254\252\255\066\000\000\008\183\255\255\255\255\255\255\255\255\206\018\000\000\000\000\066\070\070\071\071\070\070\069\014\000\000",
  unlock="\014\000\014\000\000\000\000\000\000\010\060\064\016\000\000\000\000\000\000\000\000\000\072\228\255\255\239\098\000\000\000\000\000\000\000\038\249\215\102\097\200\243\054\000\000\000\000\000\000\144\255\016\000\000\000\019\017\000\000\000\000\000\000\162\254\000\000\000\000\000\000\000\000\000\000\000\000\167\254\076\045\042\066\066\064\013\000\000\000\008\186\255\253\255\255\255\255\255\255\210\019\000\000\039\255\255\254\254\255\254\255\252\251\255\066\000\000\039\253\255\253\249\066\043\239\254\252\253\065\000\000\039\255\255\254\248\042\018\235\254\252\255\065\000\000\039\253\255\253\255\244\238\255\254\253\253\065\000\000\039\255\254\253\254\255\255\253\254\252\255\066\000\000\008\183\255\255\255\255\255\255\255\255\206\018\000\000\000\000\066\070\070\071\071\070\070\069\014\000\000",
  signal="\014\000\014\000\000\000\000\000\000\000\000\000\000\000\000\011\018\000\000\000\000\000\000\000\000\000\000\000\000\188\234\083\000\000\000\000\000\000\000\000\000\000\000\219\255\104\000\000\000\000\000\000\000\000\018\010\000\212\254\099\000\000\000\000\000\000\000\079\238\190\000\213\255\100\000\000\000\000\000\000\000\097\255\216\000\212\255\100\000\000\000\000\010\021\000\093\254\210\000\212\255\100\000\000\000\000\191\238\063\078\255\211\000\212\255\100\000\000\000\000\217\255\079\075\255\211\000\212\255\100\000\017\010\000\211\254\075\076\255\211\000\212\255\100\084\237\190\000\211\254\076\076\254\210\000\211\254\100\106\255\220\000\213\255\078\078\255\214\000\215\255\102\091\249\202\000\202\250\069\069\250\202\000\203\250\091\008\042\029\000\029\042\000\000\042\029\000\029\042\008",
  radio="\014\000\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\026\000\000\000\000\000\000\000\000\031\000\000\000\070\245\051\000\000\000\000\000\000\025\248\102\000\000\215\210\049\093\000\000\000\000\097\057\179\238\010\049\255\080\156\255\010\095\108\000\235\197\053\255\082\101\254\048\245\135\076\255\255\107\096\255\046\245\141\104\254\048\250\122\087\255\255\121\083\255\047\244\144\058\255\072\173\250\013\125\139\011\225\212\048\255\092\000\228\191\054\123\000\000\000\000\127\070\156\246\016\000\088\255\053\000\000\000\000\000\000\026\255\122\000\000\000\048\000\000\000\000\000\000\000\000\055\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  tip="\010\000\006\000\160\255\251\255\255\255\255\252\255\189\000\182\255\251\255\255\252\255\205\017\000\010\208\255\252\253\255\229\026\000\000\000\030\231\255\253\245\051\000\000\000\000\000\050\243\255\074\000\000\000\000\000\000\000\094\117\000\000\000\000",
  wingS="\062\000\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\051\057\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\154\255\255\178\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\106\255\252\251\255\136\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\013\148\214\192\189\189\189\189\189\189\189\189\189\189\189\189\189\189\190\213\166\021\000\000\000\000\000\088\253\251\254\254\250\255\114\000\000\000\000\000\009\150\213\214\216\216\216\216\216\216\216\216\216\216\216\216\216\216\215\215\163\025\162\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\197\000\000\000\000\066\253\254\254\254\254\254\252\255\092\000\000\000\000\171\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\195\240\249\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\253\249\255\170\000\000\058\244\253\253\255\255\255\255\254\251\254\083\000\000\141\255\249\253\252\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\252\249\255\180\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\253\255\251\255\159\049\234\255\253\254\254\250\246\255\254\254\254\247\058\126\255\251\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\212\026\177\236\236\238\238\238\238\238\238\238\238\238\238\238\238\238\238\246\255\253\255\253\255\249\255\254\255\251\255\091\065\255\252\254\254\255\252\255\253\255\253\255\241\216\217\216\216\216\216\216\216\216\216\216\216\216\216\216\235\192\041\000\000\016\017\017\017\017\017\017\017\017\017\017\017\017\017\018\019\036\212\255\252\255\254\255\254\255\251\255\115\000\000\089\255\252\254\254\255\255\255\253\255\230\044\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\025\216\255\250\253\254\255\251\255\140\000\000\000\000\112\255\250\254\254\253\251\252\236\043\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\043\251\255\255\252\249\255\155\000\000\000\000\000\000\126\255\250\252\255\255\255\071\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\074\199\223\255\255\203\010\000\000\000\000\000\000\000\181\255\255\228\205\095\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\077\085\008\000\000\000\000\000\000\000\000\000\078\084\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  wing="\062\000\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\016\203\219\032\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\180\255\255\205\010\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\060\180\158\156\156\156\156\156\156\156\156\156\156\156\156\156\156\155\182\082\000\000\000\000\000\000\000\167\255\255\255\255\191\000\000\000\000\000\000\000\059\182\157\156\156\156\156\156\156\156\156\156\156\156\156\156\156\155\180\081\000\000\197\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\248\054\000\000\000\000\000\143\255\255\156\135\255\255\170\000\000\000\000\000\033\234\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\226\000\000\081\207\186\185\185\185\185\185\185\185\185\185\185\185\185\185\186\185\242\255\230\042\000\000\000\131\255\255\183\000\000\157\255\255\160\000\000\000\025\213\255\249\187\186\186\185\185\185\185\185\185\185\185\185\185\185\185\184\207\105\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\080\254\255\230\031\000\116\255\255\193\011\000\000\000\168\255\255\142\000\012\210\255\255\107\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\088\253\255\198\109\255\255\212\018\000\000\000\000\000\191\255\255\122\175\255\255\114\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\113\255\255\255\255\222\025\000\000\000\000\000\000\010\201\255\255\255\255\142\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\117\145\216\239\050\000\000\000\000\000\000\000\000\029\227\232\144\131\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\019\025\000\000\000\000\000\000\000\000\000\000\018\025\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  halo="\044\000\044\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\009\010\011\012\012\012\012\011\010\009\008\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\009\011\013\015\016\018\019\019\019\019\018\017\015\013\011\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\009\011\014\017\020\022\024\025\026\027\027\026\025\024\022\020\018\015\012\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\010\014\017\021\024\027\030\032\034\036\036\036\036\034\033\030\028\024\021\018\014\011\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\012\016\020\024\028\033\036\040\042\044\046\047\047\046\044\043\040\037\033\029\025\021\016\012\008\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\012\017\022\027\031\037\041\045\049\052\055\057\058\058\057\055\053\050\046\042\037\032\027\022\018\013\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\012\017\023\028\034\040\045\051\056\060\064\067\069\071\071\069\067\064\061\056\051\046\040\034\029\023\018\013\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\012\017\023\029\035\042\048\055\061\067\072\077\081\083\084\084\083\081\077\073\068\062\056\049\043\036\029\023\018\012\008\000\000\000\000\000\000\000\000\000\000\000\000\010\016\022\028\035\043\049\057\065\072\079\085\090\094\097\098\098\097\094\091\086\080\073\066\058\051\043\036\029\023\017\011\000\000\000\000\000\000\000\000\000\000\000\008\014\020\027\034\042\050\058\066\075\084\091\098\104\109\112\114\114\112\110\105\098\092\085\077\068\059\051\043\035\028\021\015\009\000\000\000\000\000\000\000\000\000\000\011\017\024\032\040\048\057\067\076\086\095\104\112\117\118\119\119\119\119\118\117\113\105\096\087\078\068\058\049\041\033\025\018\012\000\000\000\000\000\000\000\000\000\009\014\021\028\037\045\055\065\075\086\096\107\116\119\118\118\118\118\118\118\118\118\119\116\108\097\088\077\066\056\047\038\029\022\015\009\000\000\000\000\000\000\000\000\011\017\024\032\041\051\061\072\084\095\107\117\118\118\118\118\118\118\118\118\118\118\118\118\117\108\096\085\074\063\052\043\034\025\018\012\000\000\000\000\000\000\000\000\013\020\027\036\046\056\067\079\091\104\116\118\118\118\118\118\118\118\118\118\118\118\118\118\118\117\105\093\081\068\057\047\037\028\021\014\008\000\000\000\000\000\000\009\015\022\030\039\049\060\072\085\098\112\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\113\099\087\074\062\051\041\031\023\015\009\000\000\000\000\000\000\010\016\024\033\042\052\064\077\090\104\117\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\117\106\092\079\066\054\043\034\025\017\010\000\000\000\000\000\000\011\017\025\034\044\055\067\080\094\109\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\111\096\082\069\056\045\035\026\018\012\000\000\000\000\000\000\012\018\026\035\046\057\069\083\097\112\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\114\098\084\071\058\047\037\027\019\013\000\000\000\000\000\000\012\019\027\036\047\058\071\084\098\114\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\115\100\086\072\059\048\038\028\020\013\000\000\000\000\000\000\012\019\027\036\047\058\071\084\098\114\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\115\100\086\072\059\048\038\028\020\013\000\000\000\000\000\000\012\019\027\036\046\057\070\083\097\112\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\114\099\085\071\058\047\037\028\020\013\000\000\000\000\000\000\011\018\025\034\044\055\067\081\094\110\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\112\096\083\069\057\046\035\026\019\012\000\000\000\000\000\000\010\016\024\033\043\053\065\077\091\105\117\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\107\092\079\066\054\044\034\025\017\011\000\000\000\000\000\000\009\015\022\030\040\050\061\073\086\098\113\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\114\100\087\075\062\051\041\032\023\016\010\000\000\000\000\000\000\000\013\020\027\036\046\056\067\080\092\105\116\118\118\118\118\118\118\118\118\118\118\118\118\118\118\117\107\094\081\069\058\047\038\029\021\014\008\000\000\000\000\000\000\000\011\017\025\033\042\051\062\073\085\096\108\117\118\118\118\118\118\118\118\118\118\118\118\118\118\109\097\086\075\063\053\043\034\026\018\012\000\000\000\000\000\000\000\000\009\015\022\029\037\046\056\065\076\087\097\108\117\119\118\118\118\118\118\118\118\118\119\117\110\099\089\078\067\057\047\038\030\022\015\010\000\000\000\000\000\000\000\000\000\012\018\025\032\041\049\058\068\078\087\096\105\113\117\119\119\118\118\119\119\118\114\106\097\089\079\069\059\050\042\033\026\019\012\000\000\000\000\000\000\000\000\000\000\009\014\021\027\035\043\051\059\068\077\085\093\099\106\111\114\115\115\114\111\107\100\093\086\078\069\060\052\044\036\028\021\015\010\000\000\000\000\000\000\000\000\000\000\000\011\016\022\029\036\043\051\059\066\074\081\087\092\096\099\100\100\099\096\092\087\082\074\067\059\052\044\037\030\023\017\011\000\000\000\000\000\000\000\000\000\000\000\000\000\012\018\023\029\036\043\049\056\062\068\074\079\082\085\086\086\085\083\079\074\069\063\057\050\043\037\030\024\018\013\008\000\000\000\000\000\000\000\000\000\000\000\000\000\008\013\018\023\029\035\041\046\052\057\062\066\069\071\072\072\071\069\066\062\058\053\047\041\035\030\024\019\014\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\009\013\018\023\027\033\038\043\047\051\054\056\058\059\059\058\057\054\051\047\043\038\033\028\023\018\014\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\012\017\021\025\029\034\037\041\043\045\047\048\048\047\046\044\041\038\034\030\026\021\017\013\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\011\015\018\022\025\028\031\034\036\037\038\038\037\036\034\032\029\025\022\019\015\012\008\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\009\012\015\018\021\023\025\026\027\028\028\028\026\025\023\021\018\015\012\009\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\009\012\014\016\017\019\019\020\020\020\019\017\016\014\012\010\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\008\009\011\012\012\013\013\012\012\011\009\008\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  sun="\022\000\022\000\000\000\000\000\000\000\000\076\153\204\230\231\209\162\088\010\000\000\000\000\000\000\000\000\000\000\000\088\207\255\255\255\255\255\255\255\255\216\105\000\000\000\000\000\000\000\000\011\164\255\255\254\252\253\254\254\253\252\253\255\255\184\023\000\000\000\000\000\010\191\255\251\253\255\255\255\255\255\255\255\255\253\250\255\212\023\000\000\000\000\166\255\249\255\255\255\255\255\255\255\255\255\255\255\255\250\255\194\000\000\000\084\255\250\255\255\255\255\255\255\255\255\255\255\255\255\255\255\250\255\115\000\000\213\254\253\255\255\255\255\255\255\255\255\255\255\255\255\255\255\253\253\234\019\075\255\253\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\252\255\108\157\255\252\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\252\254\190\207\255\253\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\255\235\230\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\232\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\212\255\253\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\255\238\165\254\252\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\253\254\197\086\255\253\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\252\255\120\010\223\253\253\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\253\242\027\000\102\255\250\255\255\255\255\255\255\255\255\255\255\255\255\255\255\250\255\134\000\000\000\188\255\250\255\255\255\255\255\255\255\255\255\255\255\255\251\255\212\010\000\000\000\021\212\255\250\254\255\255\255\255\255\255\255\255\254\250\255\230\039\000\000\000\000\000\025\191\255\255\253\253\254\255\255\254\253\252\255\255\209\041\000\000\000\000\000\000\000\000\117\228\255\255\255\255\255\255\255\255\236\134\011\000\000\000\000\000\000\000\000\000\000\021\108\186\232\254\254\237\195\120\030\000\000\000\000\000\000",
  moon="\017\000\017\000\000\000\000\000\000\061\076\000\000\000\000\000\000\000\000\000\000\000\000\000\025\166\236\046\000\000\000\000\000\000\000\000\000\000\000\000\043\224\255\112\000\000\000\000\000\000\000\000\000\000\000\000\025\228\255\243\026\000\000\000\000\000\000\000\000\000\000\000\000\169\255\253\207\000\000\000\000\000\000\000\000\000\000\000\000\048\252\251\255\185\000\000\000\000\000\000\000\000\000\000\000\000\131\255\249\255\202\000\000\000\000\000\000\000\000\000\000\000\000\188\255\252\255\243\020\000\000\000\000\000\000\000\000\000\000\000\206\255\253\252\255\098\000\000\000\000\000\000\000\000\000\000\000\193\255\253\253\254\226\016\000\000\000\000\000\000\000\000\000\000\139\255\252\255\252\255\180\000\000\000\000\000\000\000\000\000\000\058\254\253\255\255\252\255\197\048\000\000\000\000\000\000\074\055\000\186\255\251\255\255\252\255\250\173\106\068\071\112\187\219\016\000\038\243\255\251\255\255\253\255\255\255\255\255\255\255\060\000\000\000\064\244\255\253\252\254\253\250\249\250\255\251\086\000\000\000\000\000\046\194\255\255\255\255\255\255\255\206\064\000\000\000\000\000\000\000\000\080\162\216\230\219\170\092\000\000\000\000\000",
  star="\005\000\005\000\000\000\078\000\000\000\000\188\025\000\069\175\255\191\083\000\024\201\044\000\000\000\092\000\000",
  corner="\006\000\006\000\253\255\250\140\047\008\255\231\062\000\000\000\248\058\000\000\000\000\141\000\000\000\000\000\042\000\000\000\000\000\000\000\000\000\000\000",
  r0="\006\000\006\000\000\000\000\000\000\000\042\000\000\000\000\000\141\000\000\000\000\000\248\058\000\000\000\000\255\231\062\000\000\000\253\255\250\140\047\008",
  r1="\006\000\006\000\000\000\000\000\000\000\000\000\000\000\000\042\000\000\000\000\000\141\000\000\000\000\058\248\000\000\000\062\231\255\008\047\140\250\255\253",
  r2="\006\000\006\000\008\047\140\250\255\253\000\000\000\062\231\255\000\000\000\000\058\248\000\000\000\000\000\141\000\000\000\000\000\042\000\000\000\000\000\000",
}


words = {
  ["TELEM LOST"]="\073\000\011\000\097\239\237\227\224\237\239\097\090\223\231\239\239\239\054\184\208\000\000\000\000\090\223\231\239\239\239\054\036\216\222\142\000\000\000\157\223\202\015\000\000\000\000\184\208\000\000\000\000\000\000\097\223\255\223\097\000\000\000\076\220\255\235\099\000\097\239\237\227\224\237\239\097\089\220\217\255\255\217\219\089\117\255\241\221\222\221\050\239\255\000\000\000\000\117\255\241\221\222\221\050\048\255\255\253\012\000\022\255\255\255\021\000\000\000\000\239\255\000\000\000\000\000\107\255\255\218\255\255\108\000\056\255\255\189\248\255\099\089\220\217\255\255\217\219\089\000\000\000\224\249\000\000\000\108\255\072\000\000\000\000\229\255\000\000\000\000\108\255\072\000\000\000\000\045\255\246\255\082\000\101\255\243\255\019\000\000\000\000\229\255\000\000\000\000\020\255\244\030\000\029\244\255\020\153\255\051\000\019\206\140\000\000\000\224\249\000\000\000\000\000\000\229\252\000\000\000\110\255\118\043\047\038\000\231\255\000\000\000\000\110\255\118\043\047\038\000\043\255\183\255\179\000\200\251\197\255\016\000\000\000\000\231\255\000\000\000\000\082\255\125\000\011\000\125\255\082\114\255\197\078\015\000\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\113\255\255\255\255\255\013\231\255\000\000\000\000\113\255\255\255\255\255\013\042\255\146\201\255\018\255\175\178\255\016\000\000\000\000\231\255\000\000\000\000\110\255\088\000\000\000\088\255\110\011\168\255\255\255\160\011\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\110\255\142\077\082\070\000\231\255\013\000\000\000\110\255\142\077\082\070\000\042\255\139\106\255\108\255\079\180\255\016\000\000\000\000\231\255\013\000\000\000\094\255\107\000\013\000\107\255\094\000\000\035\103\207\255\155\000\000\000\229\252\000\000\000\000\000\000\228\251\000\000\000\108\255\064\000\000\000\000\231\255\000\000\000\000\108\255\064\000\000\000\000\042\255\148\019\255\235\255\000\191\255\016\000\000\000\000\231\255\000\000\000\000\035\255\211\000\000\000\211\255\035\163\184\000\000\000\255\234\000\000\000\228\251\000\000\000\000\000\000\233\255\000\000\000\113\255\190\148\151\148\033\231\255\148\143\145\088\113\255\190\148\151\148\033\043\255\164\000\212\255\189\000\205\255\016\000\000\000\000\231\255\148\143\145\088\000\158\255\216\146\216\255\158\000\162\255\193\116\183\255\162\000\000\000\233\255\000\000\000\000\000\000\215\237\000\000\000\107\255\255\255\255\255\064\209\255\255\255\255\172\107\255\255\255\255\255\064\040\255\153\000\111\255\091\000\189\255\015\000\000\000\000\209\255\255\255\255\172\000\000\155\255\255\255\156\000\000\000\164\255\255\255\180\016\000\000\000\215\237\000\000\000\000\000\000\015\016\000\000\000\000\019\015\014\014\014\000\015\019\014\014\014\000\000\019\015\014\014\014\000\000\019\011\000\000\019\000\000\013\018\000\000\000\000\000\015\019\014\014\014\000\000\000\000\015\037\015\000\000\000\000\000\018\038\021\000\000\000\000\000\015\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["FAILSAFE"]="\055\000\011\000\063\223\231\239\238\239\067\000\000\000\150\208\136\000\000\000\088\241\068\184\208\000\000\000\000\000\076\220\255\235\099\000\000\000\000\150\208\136\000\000\000\063\223\231\239\238\239\067\090\223\231\239\239\239\054\079\255\250\220\220\220\062\000\000\025\255\255\255\015\000\000\110\255\086\239\255\000\000\000\000\056\255\255\189\248\255\099\000\000\025\255\255\255\015\000\000\079\255\250\220\220\220\062\117\255\241\221\222\221\050\072\255\117\000\000\000\000\000\000\106\255\174\255\089\000\000\109\255\085\229\255\000\000\000\000\153\255\051\000\019\206\140\000\000\106\255\174\255\089\000\000\072\255\117\000\000\000\000\108\255\072\000\000\000\000\073\255\117\000\000\000\000\000\000\201\255\058\255\185\000\000\110\255\086\231\255\000\000\000\000\114\255\197\078\015\000\000\000\000\201\255\058\255\185\000\000\073\255\117\000\000\000\000\110\255\118\043\047\038\000\077\255\251\226\230\191\000\000\019\255\205\000\224\255\014\000\110\255\086\231\255\000\000\000\000\011\168\255\255\255\160\011\000\019\255\205\000\224\255\014\000\077\255\251\226\230\191\000\113\255\255\255\255\255\013\076\255\229\189\191\160\000\000\092\255\200\111\210\255\085\000\110\255\086\231\255\013\000\000\000\000\000\035\103\207\255\155\000\092\255\200\111\210\255\085\000\076\255\229\189\191\160\000\110\255\142\077\082\070\000\072\255\111\000\000\000\000\000\183\255\255\255\255\255\177\000\110\255\085\231\255\000\000\000\000\163\184\000\000\000\255\234\000\183\255\255\255\255\255\177\000\072\255\111\000\000\000\000\108\255\064\000\000\000\000\074\255\129\000\000\000\000\019\255\243\020\016\022\250\255\018\110\255\086\231\255\148\143\145\088\162\255\193\116\183\255\162\019\255\243\020\016\022\250\255\018\074\255\129\000\000\000\000\113\255\190\148\151\148\033\068\255\117\000\000\000\000\088\255\141\000\000\000\146\255\087\103\255\080\209\255\255\255\255\172\000\164\255\255\255\180\016\088\255\141\000\000\000\146\255\087\068\255\117\000\000\000\000\107\255\255\255\255\255\064\000\019\000\000\000\000\000\012\018\000\000\000\000\000\018\012\000\020\000\015\019\014\014\014\000\000\000\018\038\021\000\000\012\018\000\000\000\000\000\018\012\000\019\000\000\000\000\000\000\019\015\014\014\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["LOW LINK"]="\057\000\011\000\184\208\000\000\000\000\000\000\097\223\255\223\097\000\000\148\223\048\000\023\220\190\000\000\084\222\105\000\000\000\000\184\208\000\000\000\000\088\241\068\048\223\196\000\000\000\148\223\020\152\223\023\000\000\189\222\045\239\255\000\000\000\000\000\107\255\255\218\255\255\108\000\124\255\116\000\078\255\255\038\000\167\255\074\000\000\000\000\239\255\000\000\000\000\110\255\086\065\255\255\125\000\000\194\255\025\197\255\032\000\166\255\134\000\229\255\000\000\000\000\020\255\244\030\000\029\244\255\020\043\255\185\000\146\255\255\095\000\237\255\011\000\000\000\000\229\255\000\000\000\000\109\255\085\063\255\255\255\034\000\188\255\024\189\255\000\110\255\169\000\000\231\255\000\000\000\000\082\255\125\000\011\000\125\255\082\000\248\249\000\216\229\254\160\000\255\198\000\000\000\000\000\231\255\000\000\000\000\110\255\086\061\255\174\255\195\000\190\255\024\194\255\086\255\204\000\000\000\231\255\000\000\000\000\110\255\088\000\000\000\088\255\110\000\177\255\041\255\146\197\222\061\255\125\000\000\000\000\000\231\255\000\000\000\000\110\255\086\057\255\131\133\255\051\172\255\024\191\255\255\255\176\000\000\000\231\255\013\000\000\000\094\255\107\000\013\000\107\255\094\000\107\255\128\255\069\128\255\141\255\059\000\000\000\000\000\231\255\013\000\000\000\110\255\086\057\255\148\000\255\211\179\255\025\185\255\226\185\255\087\000\000\231\255\000\000\000\000\035\255\211\000\000\000\211\255\035\000\044\255\224\255\015\065\255\231\255\011\000\000\000\000\000\231\255\000\000\000\000\110\255\085\057\255\157\000\113\255\255\255\028\187\255\045\000\255\250\014\000\231\255\148\143\145\088\000\158\255\216\146\216\255\158\000\000\000\239\255\224\000\018\255\255\197\000\000\000\000\000\000\231\255\148\143\145\088\110\255\086\058\255\156\000\000\212\255\255\030\194\255\029\000\107\255\167\000\209\255\255\255\255\172\000\000\155\255\255\255\156\000\000\000\000\160\255\145\000\000\188\255\114\000\000\000\000\000\000\209\255\255\255\255\172\103\255\080\054\255\143\000\000\053\255\246\026\178\255\028\000\000\198\255\066\015\019\014\014\014\000\000\000\000\015\037\015\000\000\000\000\000\000\019\000\000\000\000\019\000\000\000\000\000\000\000\015\019\014\014\014\000\000\020\000\000\019\010\000\000\000\015\019\000\012\019\000\000\000\000\019\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["SET CELLS"]="\060\000\011\000\000\076\220\255\235\099\000\090\223\231\239\239\239\054\097\239\237\227\224\237\239\097\000\000\000\000\000\013\155\252\255\183\036\000\090\223\231\239\239\239\054\184\208\000\000\000\000\184\208\000\000\000\000\000\076\220\255\235\099\000\056\255\255\189\248\255\099\117\255\241\221\222\221\050\089\220\217\255\255\217\219\089\000\000\000\000\000\201\255\238\224\255\238\024\117\255\241\221\222\221\050\239\255\000\000\000\000\239\255\000\000\000\000\056\255\255\189\248\255\099\153\255\051\000\019\206\140\108\255\072\000\000\000\000\000\000\000\224\249\000\000\000\000\000\000\000\108\255\160\000\000\112\255\155\108\255\072\000\000\000\000\229\255\000\000\000\000\229\255\000\000\000\000\153\255\051\000\019\206\140\114\255\197\078\015\000\000\110\255\118\043\047\038\000\000\000\000\229\252\000\000\000\000\000\000\000\200\255\025\000\000\000\074\055\110\255\118\043\047\038\000\231\255\000\000\000\000\231\255\000\000\000\000\114\255\197\078\015\000\000\011\168\255\255\255\160\011\113\255\255\255\255\255\013\000\000\000\229\252\000\000\000\000\000\000\000\231\255\010\000\000\000\000\000\113\255\255\255\255\255\013\231\255\000\000\000\000\231\255\000\000\000\000\011\168\255\255\255\160\011\000\000\035\103\207\255\155\110\255\142\077\082\070\000\000\000\000\229\252\000\000\000\000\000\000\000\213\255\015\000\000\000\023\020\110\255\142\077\082\070\000\231\255\013\000\000\000\231\255\013\000\000\000\000\000\035\103\207\255\155\163\184\000\000\000\255\234\108\255\064\000\000\000\000\000\000\000\228\251\000\000\000\000\000\000\000\138\255\109\000\000\066\255\157\108\255\064\000\000\000\000\231\255\000\000\000\000\231\255\000\000\000\000\163\184\000\000\000\255\234\162\255\193\116\183\255\162\113\255\190\148\151\148\033\000\000\000\233\255\000\000\000\000\000\000\000\024\249\255\169\154\255\255\052\113\255\190\148\151\148\033\231\255\148\143\145\088\231\255\148\143\145\088\162\255\193\116\183\255\162\000\164\255\255\255\180\016\107\255\255\255\255\255\064\000\000\000\215\237\000\000\000\000\000\000\000\000\048\213\255\255\235\074\000\107\255\255\255\255\255\064\209\255\255\255\255\172\209\255\255\255\255\172\000\164\255\255\255\180\016\000\000\018\038\021\000\000\000\019\015\014\014\014\000\000\000\000\015\016\000\000\000\000\000\000\000\000\000\000\030\033\000\000\000\000\019\015\014\014\014\000\015\019\014\014\014\000\015\019\014\014\014\000\000\000\018\038\021\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["BATTERY"]="\055\000\011\000\053\189\198\205\188\107\000\000\000\000\000\150\208\136\000\000\000\097\239\237\227\224\237\239\097\097\239\237\227\224\237\239\097\090\223\231\239\239\239\054\177\224\237\235\180\044\000\184\221\043\000\000\069\223\151\080\255\254\224\255\255\127\000\000\000\025\255\255\255\015\000\000\089\220\217\255\255\217\219\089\089\220\217\255\255\217\219\089\117\255\241\221\222\221\050\233\255\219\227\255\243\023\094\255\184\000\000\215\255\061\072\255\103\000\000\255\227\000\000\000\106\255\174\255\089\000\000\000\000\000\224\249\000\000\000\000\000\000\224\249\000\000\000\108\255\072\000\000\000\000\230\255\000\000\123\255\101\000\194\255\035\062\255\160\000\074\255\146\046\097\255\124\000\000\000\201\255\058\255\185\000\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\110\255\118\043\047\038\000\232\255\000\000\089\255\110\000\044\255\185\204\255\024\000\078\255\255\255\255\231\024\000\000\019\255\205\000\224\255\014\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\113\255\255\255\255\255\013\227\255\153\153\252\255\036\000\000\165\255\255\136\000\000\074\255\147\048\076\255\219\000\000\092\255\200\111\210\255\085\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\110\255\142\077\082\070\000\224\255\255\255\255\077\000\000\000\022\255\251\011\000\000\072\255\100\000\000\189\255\022\000\183\255\255\255\255\255\177\000\000\000\000\228\251\000\000\000\000\000\000\228\251\000\000\000\108\255\064\000\000\000\000\230\255\000\110\255\100\000\000\000\000\250\224\000\000\000\077\255\206\147\175\255\231\000\019\255\243\020\016\022\250\255\018\000\000\000\233\255\000\000\000\000\000\000\233\255\000\000\000\113\255\190\148\151\148\033\235\255\000\000\252\255\014\000\000\000\255\233\000\000\000\074\255\255\255\255\216\053\000\088\255\141\000\000\000\146\255\087\000\000\000\215\237\000\000\000\000\000\000\215\237\000\000\000\107\255\255\255\255\255\064\217\242\010\000\103\255\117\000\000\000\237\215\000\000\000\000\019\015\013\012\000\000\000\012\018\000\000\000\000\000\018\012\000\000\000\015\016\000\000\000\000\000\000\015\016\000\000\000\000\019\015\014\014\014\000\015\018\000\000\000\018\019\000\000\000\016\015\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["CRITICAL BAT"]="\081\000\011\000\000\013\155\252\255\183\036\000\177\224\237\235\180\044\000\088\241\068\097\239\237\227\224\237\239\097\088\241\068\000\013\155\252\255\183\036\000\000\000\000\150\208\136\000\000\000\184\208\000\000\000\000\000\000\000\000\053\189\198\205\188\107\000\000\000\000\000\150\208\136\000\000\000\097\239\237\227\224\237\239\097\000\201\255\238\224\255\238\024\233\255\219\227\255\243\023\110\255\086\089\220\217\255\255\217\219\089\110\255\086\000\201\255\238\224\255\238\024\000\000\025\255\255\255\015\000\000\239\255\000\000\000\000\000\000\000\000\080\255\254\224\255\255\127\000\000\000\025\255\255\255\015\000\000\089\220\217\255\255\217\219\089\108\255\160\000\000\112\255\155\230\255\000\000\123\255\101\109\255\085\000\000\000\224\249\000\000\000\109\255\085\108\255\160\000\000\112\255\155\000\000\106\255\174\255\089\000\000\229\255\000\000\000\000\000\000\000\000\072\255\103\000\000\255\227\000\000\000\106\255\174\255\089\000\000\000\000\000\224\249\000\000\000\200\255\025\000\000\000\074\055\232\255\000\000\089\255\110\110\255\086\000\000\000\229\252\000\000\000\110\255\086\200\255\025\000\000\000\074\055\000\000\201\255\058\255\185\000\000\231\255\000\000\000\000\000\000\000\000\074\255\146\046\097\255\124\000\000\000\201\255\058\255\185\000\000\000\000\000\229\252\000\000\000\231\255\010\000\000\000\000\000\227\255\153\153\252\255\036\110\255\086\000\000\000\229\252\000\000\000\110\255\086\231\255\010\000\000\000\000\000\000\019\255\205\000\224\255\014\000\231\255\000\000\000\000\000\000\000\000\078\255\255\255\255\231\024\000\000\019\255\205\000\224\255\014\000\000\000\000\229\252\000\000\000\213\255\015\000\000\000\023\020\224\255\255\255\255\077\000\110\255\086\000\000\000\229\252\000\000\000\110\255\086\213\255\015\000\000\000\023\020\000\092\255\200\111\210\255\085\000\231\255\013\000\000\000\000\000\000\000\074\255\147\048\076\255\219\000\000\092\255\200\111\210\255\085\000\000\000\000\229\252\000\000\000\138\255\109\000\000\066\255\157\230\255\000\110\255\100\000\110\255\085\000\000\000\228\251\000\000\000\110\255\085\138\255\109\000\000\066\255\157\000\183\255\255\255\255\255\177\000\231\255\000\000\000\000\000\000\000\000\072\255\100\000\000\189\255\022\000\183\255\255\255\255\255\177\000\000\000\000\228\251\000\000\000\024\249\255\169\154\255\255\052\235\255\000\000\252\255\014\110\255\086\000\000\000\233\255\000\000\000\110\255\086\024\249\255\169\154\255\255\052\019\255\243\020\016\022\250\255\018\231\255\148\143\145\088\000\000\000\000\077\255\206\147\175\255\231\000\019\255\243\020\016\022\250\255\018\000\000\000\233\255\000\000\000\000\048\213\255\255\235\074\000\217\242\010\000\103\255\117\103\255\080\000\000\000\215\237\000\000\000\103\255\080\000\048\213\255\255\235\074\000\088\255\141\000\000\000\146\255\087\209\255\255\255\255\172\000\000\000\000\074\255\255\255\255\216\053\000\088\255\141\000\000\000\146\255\087\000\000\000\215\237\000\000\000\000\000\000\030\033\000\000\000\015\018\000\000\000\018\019\000\020\000\000\000\000\015\016\000\000\000\000\020\000\000\000\000\030\033\000\000\000\012\018\000\000\000\000\000\018\012\015\019\014\014\014\000\000\000\000\000\000\019\015\013\012\000\000\000\012\018\000\000\000\000\000\018\012\000\000\000\015\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["LOW BAT"]="\056\000\011\000\184\208\000\000\000\000\000\000\097\223\255\223\097\000\000\148\223\048\000\023\220\190\000\000\084\222\105\000\000\000\000\053\189\198\205\188\107\000\000\000\000\000\150\208\136\000\000\000\097\239\237\227\224\237\239\097\239\255\000\000\000\000\000\107\255\255\218\255\255\108\000\124\255\116\000\078\255\255\038\000\167\255\074\000\000\000\000\080\255\254\224\255\255\127\000\000\000\025\255\255\255\015\000\000\089\220\217\255\255\217\219\089\229\255\000\000\000\000\020\255\244\030\000\029\244\255\020\043\255\185\000\146\255\255\095\000\237\255\011\000\000\000\000\072\255\103\000\000\255\227\000\000\000\106\255\174\255\089\000\000\000\000\000\224\249\000\000\000\231\255\000\000\000\000\082\255\125\000\011\000\125\255\082\000\248\249\000\216\229\254\160\000\255\198\000\000\000\000\000\074\255\146\046\097\255\124\000\000\000\201\255\058\255\185\000\000\000\000\000\229\252\000\000\000\231\255\000\000\000\000\110\255\088\000\000\000\088\255\110\000\177\255\041\255\146\197\222\061\255\125\000\000\000\000\000\078\255\255\255\255\231\024\000\000\019\255\205\000\224\255\014\000\000\000\000\229\252\000\000\000\231\255\013\000\000\000\094\255\107\000\013\000\107\255\094\000\107\255\128\255\069\128\255\141\255\059\000\000\000\000\000\074\255\147\048\076\255\219\000\000\092\255\200\111\210\255\085\000\000\000\000\229\252\000\000\000\231\255\000\000\000\000\035\255\211\000\000\000\211\255\035\000\044\255\224\255\015\065\255\231\255\011\000\000\000\000\000\072\255\100\000\000\189\255\022\000\183\255\255\255\255\255\177\000\000\000\000\228\251\000\000\000\231\255\148\143\145\088\000\158\255\216\146\216\255\158\000\000\000\239\255\224\000\018\255\255\197\000\000\000\000\000\000\077\255\206\147\175\255\231\000\019\255\243\020\016\022\250\255\018\000\000\000\233\255\000\000\000\209\255\255\255\255\172\000\000\155\255\255\255\156\000\000\000\000\160\255\145\000\000\188\255\114\000\000\000\000\000\000\074\255\255\255\255\216\053\000\088\255\141\000\000\000\146\255\087\000\000\000\215\237\000\000\000\015\019\014\014\014\000\000\000\000\015\037\015\000\000\000\000\000\000\019\000\000\000\000\019\000\000\000\000\000\000\000\000\019\015\013\012\000\000\000\012\018\000\000\000\000\000\018\012\000\000\000\015\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["DISARMED"]="\060\000\011\000\120\223\233\237\193\077\000\000\088\241\068\000\076\220\255\235\099\000\000\000\000\150\208\136\000\000\000\177\224\237\235\180\044\000\036\216\222\142\000\000\000\157\223\202\015\090\223\231\239\239\239\054\120\223\233\237\193\077\000\000\156\255\230\221\255\255\107\000\110\255\086\056\255\255\189\248\255\099\000\000\025\255\255\255\015\000\000\233\255\219\227\255\243\023\048\255\255\253\012\000\022\255\255\255\021\117\255\241\221\222\221\050\156\255\230\221\255\255\107\000\148\255\042\000\024\232\255\024\109\255\085\153\255\051\000\019\206\140\000\000\106\255\174\255\089\000\000\230\255\000\000\123\255\101\045\255\246\255\082\000\101\255\243\255\019\108\255\072\000\000\000\000\148\255\042\000\024\232\255\024\150\255\056\000\000\106\255\094\110\255\086\114\255\197\078\015\000\000\000\000\201\255\058\255\185\000\000\232\255\000\000\089\255\110\043\255\183\255\179\000\200\251\197\255\016\110\255\118\043\047\038\000\150\255\056\000\000\106\255\094\150\255\054\000\000\075\255\122\110\255\086\011\168\255\255\255\160\011\000\019\255\205\000\224\255\014\000\227\255\153\153\252\255\036\042\255\146\201\255\018\255\175\178\255\016\113\255\255\255\255\255\013\150\255\054\000\000\075\255\122\150\255\057\000\000\090\255\105\110\255\086\000\000\035\103\207\255\155\000\092\255\200\111\210\255\085\000\224\255\255\255\255\077\000\042\255\139\106\255\108\255\079\180\255\016\110\255\142\077\082\070\000\150\255\057\000\000\090\255\105\148\255\036\000\000\194\255\041\110\255\085\163\184\000\000\000\255\234\000\183\255\255\255\255\255\177\000\230\255\000\110\255\100\000\042\255\148\019\255\235\255\000\191\255\016\108\255\064\000\000\000\000\148\255\036\000\000\194\255\041\153\255\170\148\218\255\160\000\110\255\086\162\255\193\116\183\255\162\019\255\243\020\016\022\250\255\018\235\255\000\000\252\255\014\043\255\164\000\212\255\189\000\205\255\016\113\255\190\148\151\148\033\153\255\170\148\218\255\160\000\141\255\255\255\250\136\000\000\103\255\080\000\164\255\255\255\180\016\088\255\141\000\000\000\146\255\087\217\242\010\000\103\255\117\040\255\153\000\111\255\091\000\189\255\015\107\255\255\255\255\255\064\141\255\255\255\250\136\000\000\010\019\014\013\000\000\000\000\000\020\000\000\000\018\038\021\000\000\012\018\000\000\000\000\000\018\012\015\018\000\000\000\018\019\000\019\011\000\000\019\000\000\013\018\000\000\019\015\014\014\014\000\010\019\014\013\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["ARMED"]="\042\000\011\000\000\000\000\150\208\136\000\000\000\177\224\237\235\180\044\000\036\216\222\142\000\000\000\157\223\202\015\090\223\231\239\239\239\054\120\223\233\237\193\077\000\000\000\000\025\255\255\255\015\000\000\233\255\219\227\255\243\023\048\255\255\253\012\000\022\255\255\255\021\117\255\241\221\222\221\050\156\255\230\221\255\255\107\000\000\000\106\255\174\255\089\000\000\230\255\000\000\123\255\101\045\255\246\255\082\000\101\255\243\255\019\108\255\072\000\000\000\000\148\255\042\000\024\232\255\024\000\000\201\255\058\255\185\000\000\232\255\000\000\089\255\110\043\255\183\255\179\000\200\251\197\255\016\110\255\118\043\047\038\000\150\255\056\000\000\106\255\094\000\019\255\205\000\224\255\014\000\227\255\153\153\252\255\036\042\255\146\201\255\018\255\175\178\255\016\113\255\255\255\255\255\013\150\255\054\000\000\075\255\122\000\092\255\200\111\210\255\085\000\224\255\255\255\255\077\000\042\255\139\106\255\108\255\079\180\255\016\110\255\142\077\082\070\000\150\255\057\000\000\090\255\105\000\183\255\255\255\255\255\177\000\230\255\000\110\255\100\000\042\255\148\019\255\235\255\000\191\255\016\108\255\064\000\000\000\000\148\255\036\000\000\194\255\041\019\255\243\020\016\022\250\255\018\235\255\000\000\252\255\014\043\255\164\000\212\255\189\000\205\255\016\113\255\190\148\151\148\033\153\255\170\148\218\255\160\000\088\255\141\000\000\000\146\255\087\217\242\010\000\103\255\117\040\255\153\000\111\255\091\000\189\255\015\107\255\255\255\255\255\064\141\255\255\255\250\136\000\000\012\018\000\000\000\000\000\018\012\015\018\000\000\000\018\019\000\019\011\000\000\019\000\000\013\018\000\000\019\015\014\014\014\000\010\019\014\013\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["ARM --"]="\041\000\011\000\000\000\000\150\208\136\000\000\000\177\224\237\235\180\044\000\036\216\222\142\000\000\000\157\223\202\015\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\025\255\255\255\015\000\000\233\255\219\227\255\243\023\048\255\255\253\012\000\022\255\255\255\021\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\106\255\174\255\089\000\000\230\255\000\000\123\255\101\045\255\246\255\082\000\101\255\243\255\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\201\255\058\255\185\000\000\232\255\000\000\089\255\110\043\255\183\255\179\000\200\251\197\255\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\019\255\205\000\224\255\014\000\227\255\153\153\252\255\036\042\255\146\201\255\018\255\175\178\255\016\000\000\000\000\070\070\070\070\070\070\070\070\070\070\000\092\255\200\111\210\255\085\000\224\255\255\255\255\077\000\042\255\139\106\255\108\255\079\180\255\016\000\000\000\000\255\255\255\255\255\255\255\255\255\255\000\183\255\255\255\255\255\177\000\230\255\000\110\255\100\000\042\255\148\019\255\235\255\000\191\255\016\000\000\000\000\070\070\070\070\070\070\070\070\070\070\019\255\243\020\016\022\250\255\018\235\255\000\000\252\255\014\043\255\164\000\212\255\189\000\205\255\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\088\255\141\000\000\000\146\255\087\217\242\010\000\103\255\117\040\255\153\000\111\255\091\000\189\255\015\000\000\000\000\000\000\000\000\000\000\000\000\000\000\012\018\000\000\000\000\000\018\012\015\018\000\000\000\018\019\000\019\011\000\000\019\000\000\013\018\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["MODE --"]="\049\000\011\000\036\216\222\142\000\000\000\157\223\202\015\000\000\097\223\255\223\097\000\000\120\223\233\237\193\077\000\000\090\223\231\239\239\239\054\000\000\000\000\000\000\000\000\000\000\000\000\000\000\048\255\255\253\012\000\022\255\255\255\021\000\107\255\255\218\255\255\108\000\156\255\230\221\255\255\107\000\117\255\241\221\222\221\050\000\000\000\000\000\000\000\000\000\000\000\000\000\000\045\255\246\255\082\000\101\255\243\255\019\020\255\244\030\000\029\244\255\020\148\255\042\000\024\232\255\024\108\255\072\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\043\255\183\255\179\000\200\251\197\255\016\082\255\125\000\011\000\125\255\082\150\255\056\000\000\106\255\094\110\255\118\043\047\038\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\042\255\146\201\255\018\255\175\178\255\016\110\255\088\000\000\000\088\255\110\150\255\054\000\000\075\255\122\113\255\255\255\255\255\013\000\000\000\000\070\070\070\070\070\070\070\070\070\070\042\255\139\106\255\108\255\079\180\255\016\094\255\107\000\013\000\107\255\094\150\255\057\000\000\090\255\105\110\255\142\077\082\070\000\000\000\000\000\255\255\255\255\255\255\255\255\255\255\042\255\148\019\255\235\255\000\191\255\016\035\255\211\000\000\000\211\255\035\148\255\036\000\000\194\255\041\108\255\064\000\000\000\000\000\000\000\000\070\070\070\070\070\070\070\070\070\070\043\255\164\000\212\255\189\000\205\255\016\000\158\255\216\146\216\255\158\000\153\255\170\148\218\255\160\000\113\255\190\148\151\148\033\000\000\000\000\000\000\000\000\000\000\000\000\000\000\040\255\153\000\111\255\091\000\189\255\015\000\000\155\255\255\255\156\000\000\141\255\255\255\250\136\000\000\107\255\255\255\255\255\064\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\019\011\000\000\019\000\000\013\018\000\000\000\000\015\037\015\000\000\000\010\019\014\013\000\000\000\000\000\019\015\014\014\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["AIR MODE"]="\058\000\011\000\000\000\000\150\208\136\000\000\000\088\241\068\177\224\237\235\180\044\000\000\000\000\000\036\216\222\142\000\000\000\157\223\202\015\000\000\097\223\255\223\097\000\000\120\223\233\237\193\077\000\000\090\223\231\239\239\239\054\000\000\025\255\255\255\015\000\000\110\255\086\233\255\219\227\255\243\023\000\000\000\000\048\255\255\253\012\000\022\255\255\255\021\000\107\255\255\218\255\255\108\000\156\255\230\221\255\255\107\000\117\255\241\221\222\221\050\000\000\106\255\174\255\089\000\000\109\255\085\230\255\000\000\123\255\101\000\000\000\000\045\255\246\255\082\000\101\255\243\255\019\020\255\244\030\000\029\244\255\020\148\255\042\000\024\232\255\024\108\255\072\000\000\000\000\000\000\201\255\058\255\185\000\000\110\255\086\232\255\000\000\089\255\110\000\000\000\000\043\255\183\255\179\000\200\251\197\255\016\082\255\125\000\011\000\125\255\082\150\255\056\000\000\106\255\094\110\255\118\043\047\038\000\000\019\255\205\000\224\255\014\000\110\255\086\227\255\153\153\252\255\036\000\000\000\000\042\255\146\201\255\018\255\175\178\255\016\110\255\088\000\000\000\088\255\110\150\255\054\000\000\075\255\122\113\255\255\255\255\255\013\000\092\255\200\111\210\255\085\000\110\255\086\224\255\255\255\255\077\000\000\000\000\000\042\255\139\106\255\108\255\079\180\255\016\094\255\107\000\013\000\107\255\094\150\255\057\000\000\090\255\105\110\255\142\077\082\070\000\000\183\255\255\255\255\255\177\000\110\255\085\230\255\000\110\255\100\000\000\000\000\000\042\255\148\019\255\235\255\000\191\255\016\035\255\211\000\000\000\211\255\035\148\255\036\000\000\194\255\041\108\255\064\000\000\000\000\019\255\243\020\016\022\250\255\018\110\255\086\235\255\000\000\252\255\014\000\000\000\000\043\255\164\000\212\255\189\000\205\255\016\000\158\255\216\146\216\255\158\000\153\255\170\148\218\255\160\000\113\255\190\148\151\148\033\088\255\141\000\000\000\146\255\087\103\255\080\217\242\010\000\103\255\117\000\000\000\000\040\255\153\000\111\255\091\000\189\255\015\000\000\155\255\255\255\156\000\000\141\255\255\255\250\136\000\000\107\255\255\255\255\255\064\012\018\000\000\000\000\000\018\012\000\020\000\015\018\000\000\000\018\019\000\000\000\000\000\019\011\000\000\019\000\000\013\018\000\000\000\000\015\037\015\000\000\000\010\019\014\013\000\000\000\000\000\019\015\014\014\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["ANGLE"]="\040\000\011\000\000\000\000\150\208\136\000\000\000\048\223\196\000\000\000\148\223\020\000\000\092\221\255\224\099\000\000\184\208\000\000\000\000\090\223\231\239\239\239\054\000\000\025\255\255\255\015\000\000\065\255\255\125\000\000\194\255\025\000\102\255\255\219\255\255\109\000\239\255\000\000\000\000\117\255\241\221\222\221\050\000\000\106\255\174\255\089\000\000\063\255\255\255\034\000\188\255\024\019\255\245\032\000\037\255\255\012\229\255\000\000\000\000\108\255\072\000\000\000\000\000\000\201\255\058\255\185\000\000\061\255\174\255\195\000\190\255\024\081\255\125\000\000\000\000\023\000\231\255\000\000\000\000\110\255\118\043\047\038\000\000\019\255\205\000\224\255\014\000\057\255\131\133\255\051\172\255\024\110\255\090\000\070\194\176\165\034\231\255\000\000\000\000\113\255\255\255\255\255\013\000\092\255\200\111\210\255\085\000\057\255\148\000\255\211\179\255\025\094\255\111\000\090\229\255\255\059\231\255\013\000\000\000\110\255\142\077\082\070\000\000\183\255\255\255\255\255\177\000\057\255\157\000\113\255\255\255\028\034\255\212\000\000\000\191\255\024\231\255\000\000\000\000\108\255\064\000\000\000\000\019\255\243\020\016\022\250\255\018\058\255\156\000\000\212\255\255\030\000\157\255\218\146\204\255\170\000\231\255\148\143\145\088\113\255\190\148\151\148\033\088\255\141\000\000\000\146\255\087\054\255\143\000\000\053\255\246\026\000\000\155\255\255\255\170\012\000\209\255\255\255\255\172\107\255\255\255\255\255\064\012\018\000\000\000\000\000\018\012\000\019\010\000\000\000\015\019\000\000\000\000\014\037\019\000\000\000\015\019\014\014\014\000\000\019\015\014\014\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["ACRO"]="\033\000\011\000\000\000\000\150\208\136\000\000\000\000\013\155\252\255\183\036\000\177\224\237\235\180\044\000\000\000\097\223\255\223\097\000\000\000\000\025\255\255\255\015\000\000\000\201\255\238\224\255\238\024\233\255\219\227\255\243\023\000\107\255\255\218\255\255\108\000\000\000\106\255\174\255\089\000\000\108\255\160\000\000\112\255\155\230\255\000\000\123\255\101\020\255\244\030\000\029\244\255\020\000\000\201\255\058\255\185\000\000\200\255\025\000\000\000\074\055\232\255\000\000\089\255\110\082\255\125\000\011\000\125\255\082\000\019\255\205\000\224\255\014\000\231\255\010\000\000\000\000\000\227\255\153\153\252\255\036\110\255\088\000\000\000\088\255\110\000\092\255\200\111\210\255\085\000\213\255\015\000\000\000\023\020\224\255\255\255\255\077\000\094\255\107\000\013\000\107\255\094\000\183\255\255\255\255\255\177\000\138\255\109\000\000\066\255\157\230\255\000\110\255\100\000\035\255\211\000\000\000\211\255\035\019\255\243\020\016\022\250\255\018\024\249\255\169\154\255\255\052\235\255\000\000\252\255\014\000\158\255\216\146\216\255\158\000\088\255\141\000\000\000\146\255\087\000\048\213\255\255\235\074\000\217\242\010\000\103\255\117\000\000\155\255\255\255\156\000\000\012\018\000\000\000\000\000\018\012\000\000\000\030\033\000\000\000\015\018\000\000\000\018\019\000\000\000\015\037\015\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["HORIZON"]="\054\000\011\000\013\218\156\000\000\000\156\218\013\000\000\097\223\255\223\097\000\000\177\224\237\235\180\044\000\088\241\068\040\234\239\239\239\223\222\040\000\000\097\223\255\223\097\000\000\048\223\196\000\000\000\148\223\020\018\255\205\000\010\000\205\255\018\000\107\255\255\218\255\255\108\000\233\255\219\227\255\243\023\110\255\086\036\215\220\220\216\255\255\026\000\107\255\255\218\255\255\108\000\065\255\255\125\000\000\194\255\025\016\255\191\000\000\000\191\255\016\020\255\244\030\000\029\244\255\020\230\255\000\000\123\255\101\109\255\085\000\000\000\000\117\255\092\000\020\255\244\030\000\029\244\255\020\063\255\255\255\034\000\188\255\024\018\255\218\069\075\069\218\255\018\082\255\125\000\011\000\125\255\082\232\255\000\000\089\255\110\110\255\086\000\000\000\054\255\193\000\000\082\255\125\000\011\000\125\255\082\061\255\174\255\195\000\190\255\024\020\255\255\255\255\255\255\255\020\110\255\088\000\000\000\088\255\110\227\255\153\153\252\255\036\110\255\086\000\000\000\229\255\023\000\000\110\255\088\000\000\000\088\255\110\057\255\131\133\255\051\172\255\024\018\255\218\069\075\069\218\255\018\094\255\107\000\013\000\107\255\094\224\255\255\255\255\077\000\110\255\086\000\000\144\255\098\000\000\000\094\255\107\000\013\000\107\255\094\057\255\148\000\255\211\179\255\025\016\255\191\000\000\000\191\255\016\035\255\211\000\000\000\211\255\035\230\255\000\110\255\100\000\110\255\085\000\053\255\161\000\000\000\000\035\255\211\000\000\000\211\255\035\057\255\157\000\113\255\255\255\028\016\255\201\000\010\000\201\255\016\000\158\255\216\146\216\255\158\000\235\255\000\000\252\255\014\110\255\086\014\232\255\156\146\146\142\024\000\158\255\216\146\216\255\158\000\058\255\156\000\000\212\255\255\030\015\255\185\000\000\000\185\255\015\000\000\155\255\255\255\156\000\000\217\242\010\000\103\255\117\103\255\080\045\255\255\255\255\255\255\046\000\000\155\255\255\255\156\000\000\054\255\143\000\000\053\255\246\026\000\018\013\000\000\000\013\018\000\000\000\000\015\037\015\000\000\000\015\018\000\000\000\018\019\000\020\000\000\016\019\015\014\014\013\000\000\000\000\015\037\015\000\000\000\000\019\010\000\000\000\015\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["RTH"]="\024\000\011\000\177\224\237\235\180\044\000\097\239\237\227\224\237\239\097\013\218\156\000\000\000\156\218\013\233\255\219\227\255\243\023\089\220\217\255\255\217\219\089\018\255\205\000\010\000\205\255\018\230\255\000\000\123\255\101\000\000\000\224\249\000\000\000\016\255\191\000\000\000\191\255\016\232\255\000\000\089\255\110\000\000\000\229\252\000\000\000\018\255\218\069\075\069\218\255\018\227\255\153\153\252\255\036\000\000\000\229\252\000\000\000\020\255\255\255\255\255\255\255\020\224\255\255\255\255\077\000\000\000\000\229\252\000\000\000\018\255\218\069\075\069\218\255\018\230\255\000\110\255\100\000\000\000\000\228\251\000\000\000\016\255\191\000\000\000\191\255\016\235\255\000\000\252\255\014\000\000\000\233\255\000\000\000\016\255\201\000\010\000\201\255\016\217\242\010\000\103\255\117\000\000\000\215\237\000\000\000\015\255\185\000\000\000\185\255\015\015\018\000\000\000\018\019\000\000\000\015\016\000\000\000\000\018\013\000\000\000\013\018\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["ATT LOST"]="\059\000\011\000\000\000\000\150\208\136\000\000\000\097\239\237\227\224\237\239\097\097\239\237\227\224\237\239\097\000\000\000\000\184\208\000\000\000\000\000\000\097\223\255\223\097\000\000\000\076\220\255\235\099\000\097\239\237\227\224\237\239\097\000\000\025\255\255\255\015\000\000\089\220\217\255\255\217\219\089\089\220\217\255\255\217\219\089\000\000\000\000\239\255\000\000\000\000\000\107\255\255\218\255\255\108\000\056\255\255\189\248\255\099\089\220\217\255\255\217\219\089\000\000\106\255\174\255\089\000\000\000\000\000\224\249\000\000\000\000\000\000\224\249\000\000\000\000\000\000\000\229\255\000\000\000\000\020\255\244\030\000\029\244\255\020\153\255\051\000\019\206\140\000\000\000\224\249\000\000\000\000\000\201\255\058\255\185\000\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\000\000\000\000\231\255\000\000\000\000\082\255\125\000\011\000\125\255\082\114\255\197\078\015\000\000\000\000\000\229\252\000\000\000\000\019\255\205\000\224\255\014\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\000\000\000\000\231\255\000\000\000\000\110\255\088\000\000\000\088\255\110\011\168\255\255\255\160\011\000\000\000\229\252\000\000\000\000\092\255\200\111\210\255\085\000\000\000\000\229\252\000\000\000\000\000\000\229\252\000\000\000\000\000\000\000\231\255\013\000\000\000\094\255\107\000\013\000\107\255\094\000\000\035\103\207\255\155\000\000\000\229\252\000\000\000\000\183\255\255\255\255\255\177\000\000\000\000\228\251\000\000\000\000\000\000\228\251\000\000\000\000\000\000\000\231\255\000\000\000\000\035\255\211\000\000\000\211\255\035\163\184\000\000\000\255\234\000\000\000\228\251\000\000\000\019\255\243\020\016\022\250\255\018\000\000\000\233\255\000\000\000\000\000\000\233\255\000\000\000\000\000\000\000\231\255\148\143\145\088\000\158\255\216\146\216\255\158\000\162\255\193\116\183\255\162\000\000\000\233\255\000\000\000\088\255\141\000\000\000\146\255\087\000\000\000\215\237\000\000\000\000\000\000\215\237\000\000\000\000\000\000\000\209\255\255\255\255\172\000\000\155\255\255\255\156\000\000\000\164\255\255\255\180\016\000\000\000\215\237\000\000\000\012\018\000\000\000\000\000\018\012\000\000\000\015\016\000\000\000\000\000\000\015\016\000\000\000\000\000\000\000\015\019\014\014\014\000\000\000\000\015\037\015\000\000\000\000\000\018\038\021\000\000\000\000\000\015\016\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["LQ"]="\015\000\011\000\184\208\000\000\000\000\000\000\097\223\255\223\097\000\000\239\255\000\000\000\000\000\107\255\255\218\255\255\108\000\229\255\000\000\000\000\020\255\244\030\000\029\244\255\020\231\255\000\000\000\000\082\255\125\000\012\000\125\255\082\231\255\000\000\000\000\110\255\088\000\000\000\089\255\110\231\255\013\000\000\000\094\255\107\000\045\000\103\255\094\231\255\000\000\000\000\035\255\212\000\156\209\208\255\035\231\255\148\143\145\088\000\158\255\209\160\255\255\145\000\209\255\255\255\255\172\000\000\155\255\255\254\255\117\000\015\019\014\014\014\000\000\000\000\015\041\018\122\196\018\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["SNR"]="\023\000\011\000\000\076\220\255\235\099\000\048\223\196\000\000\000\148\223\020\177\224\237\235\180\044\000\056\255\255\189\248\255\099\065\255\255\125\000\000\194\255\025\233\255\219\227\255\243\023\153\255\051\000\019\206\140\063\255\255\255\034\000\188\255\024\230\255\000\000\123\255\101\114\255\197\078\015\000\000\061\255\174\255\195\000\190\255\024\232\255\000\000\089\255\110\011\168\255\255\255\160\011\057\255\131\133\255\051\172\255\024\227\255\153\153\252\255\036\000\000\035\103\207\255\155\057\255\148\000\255\211\179\255\025\224\255\255\255\255\077\000\163\184\000\000\000\255\234\057\255\157\000\113\255\255\255\028\230\255\000\110\255\100\000\162\255\193\116\183\255\162\058\255\156\000\000\212\255\255\030\235\255\000\000\252\255\014\000\164\255\255\255\180\016\054\255\143\000\000\053\255\246\026\217\242\010\000\103\255\117\000\000\018\038\021\000\000\000\019\010\000\000\000\015\019\000\015\018\000\000\000\018\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["RSSI"]="\024\000\011\000\177\224\237\235\180\044\000\000\076\220\255\235\099\000\000\076\220\255\235\099\000\088\241\068\233\255\219\227\255\243\023\056\255\255\189\248\255\099\056\255\255\189\248\255\099\110\255\086\230\255\000\000\123\255\101\153\255\051\000\019\206\140\153\255\051\000\019\206\140\109\255\085\232\255\000\000\089\255\110\114\255\197\078\015\000\000\114\255\197\078\015\000\000\110\255\086\227\255\153\153\252\255\036\011\168\255\255\255\160\011\011\168\255\255\255\160\011\110\255\086\224\255\255\255\255\077\000\000\000\035\103\207\255\155\000\000\035\103\207\255\155\110\255\086\230\255\000\110\255\100\000\163\184\000\000\000\255\234\163\184\000\000\000\255\234\110\255\085\235\255\000\000\252\255\014\162\255\193\116\183\255\162\162\255\193\116\183\255\162\110\255\086\217\242\010\000\103\255\117\000\164\255\255\255\180\016\000\164\255\255\255\180\016\103\255\080\015\018\000\000\000\018\019\000\000\018\038\021\000\000\000\000\018\038\021\000\000\000\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["dBm"]="\025\000\011\000\000\000\000\000\042\223\119\053\189\198\205\188\107\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\047\255\155\080\255\254\224\255\255\127\000\000\000\000\000\000\000\000\000\000\000\000\024\140\147\073\255\151\072\255\103\000\000\255\227\000\078\140\036\143\121\000\082\154\081\000\014\230\255\252\246\255\152\074\255\146\046\097\255\124\000\165\255\229\255\255\182\255\255\255\075\100\255\136\000\129\255\146\078\255\255\255\255\231\024\000\144\255\109\020\255\255\026\090\255\148\148\255\051\000\037\255\151\074\255\147\048\076\255\219\000\150\255\044\000\240\237\000\046\255\150\136\255\069\000\054\255\147\072\255\100\000\000\189\255\022\148\255\054\000\242\241\000\054\255\148\061\255\219\086\212\255\151\077\255\206\147\175\255\231\000\152\255\054\000\246\246\000\054\255\152\000\139\255\255\169\255\145\074\255\255\255\255\216\053\000\140\255\050\000\227\227\000\050\255\140\000\000\029\028\000\019\010\000\019\015\013\012\000\000\000\010\019\000\000\016\016\000\000\019\010\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["dB"]="\015\000\011\000\000\000\000\000\042\223\119\053\189\198\205\188\107\000\000\000\000\000\000\047\255\155\080\255\254\224\255\255\127\000\000\024\140\147\073\255\151\072\255\103\000\000\255\227\000\014\230\255\252\246\255\152\074\255\146\046\097\255\124\000\100\255\136\000\129\255\146\078\255\255\255\255\231\024\000\148\255\051\000\037\255\151\074\255\147\048\076\255\219\000\136\255\069\000\054\255\147\072\255\100\000\000\189\255\022\061\255\219\086\212\255\151\077\255\206\147\175\255\231\000\000\139\255\255\169\255\145\074\255\255\255\255\216\053\000\000\000\029\028\000\019\010\000\019\015\013\012\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["YAW"]="\029\000\011\000\184\221\043\000\000\069\223\151\000\000\000\150\208\136\000\000\000\148\223\048\000\023\220\190\000\000\084\222\105\094\255\184\000\000\215\255\061\000\000\025\255\255\255\015\000\000\124\255\116\000\078\255\255\038\000\167\255\074\000\194\255\035\062\255\160\000\000\000\106\255\174\255\089\000\000\043\255\185\000\146\255\255\095\000\237\255\011\000\044\255\185\204\255\024\000\000\000\201\255\058\255\185\000\000\000\248\249\000\216\229\254\160\000\255\198\000\000\000\165\255\255\136\000\000\000\019\255\205\000\224\255\014\000\000\177\255\041\255\146\197\222\061\255\125\000\000\000\022\255\251\011\000\000\000\092\255\200\111\210\255\085\000\000\107\255\128\255\069\128\255\141\255\059\000\000\000\000\250\224\000\000\000\000\183\255\255\255\255\255\177\000\000\044\255\224\255\015\065\255\231\255\011\000\000\000\000\255\233\000\000\000\019\255\243\020\016\022\250\255\018\000\000\239\255\224\000\018\255\255\197\000\000\000\000\000\237\215\000\000\000\088\255\141\000\000\000\146\255\087\000\000\160\255\145\000\000\188\255\114\000\000\000\000\000\016\015\000\000\000\012\018\000\000\000\000\000\018\012\000\000\000\019\000\000\000\000\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["PWR"]="\026\000\011\000\150\223\234\237\187\052\000\148\223\048\000\023\220\190\000\000\084\222\105\177\224\237\235\180\044\000\196\255\222\223\255\253\033\124\255\116\000\078\255\255\038\000\167\255\074\233\255\219\227\255\243\023\190\255\016\000\105\255\129\043\255\185\000\146\255\255\095\000\237\255\011\230\255\000\000\123\255\101\191\255\016\000\045\255\147\000\248\249\000\216\229\254\160\000\255\198\000\232\255\000\000\089\255\110\190\255\092\081\212\255\070\000\177\255\041\255\146\197\222\061\255\125\000\227\255\153\153\252\255\036\188\255\255\255\255\130\000\000\107\255\128\255\069\128\255\141\255\059\000\224\255\255\255\255\077\000\190\255\062\040\019\000\000\000\044\255\224\255\015\065\255\231\255\011\000\230\255\000\110\255\100\000\195\255\016\000\000\000\000\000\000\239\255\224\000\018\255\255\197\000\000\235\255\000\000\252\255\014\179\255\025\000\000\000\000\000\000\160\255\145\000\000\188\255\114\000\000\217\242\010\000\103\255\117\013\019\000\000\000\000\000\000\000\000\019\000\000\000\000\019\000\000\000\015\018\000\000\000\018\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["RF"]="\014\000\011\000\177\224\237\235\180\044\000\063\223\231\239\238\239\067\233\255\219\227\255\243\023\079\255\250\220\220\220\062\230\255\000\000\123\255\101\072\255\117\000\000\000\000\232\255\000\000\089\255\110\073\255\117\000\000\000\000\227\255\153\153\252\255\036\077\255\251\226\230\191\000\224\255\255\255\255\077\000\076\255\229\189\191\160\000\230\255\000\110\255\100\000\072\255\111\000\000\000\000\235\255\000\000\252\255\014\074\255\129\000\000\000\000\217\242\010\000\103\255\117\068\255\117\000\000\000\000\015\018\000\000\000\018\019\000\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["Hz"]="\016\000\011\000\013\218\156\000\000\000\156\218\013\000\000\000\000\000\000\000\018\255\205\000\010\000\205\255\018\000\000\000\000\000\000\000\016\255\191\000\000\000\191\255\016\011\139\151\151\141\130\012\018\255\218\069\075\069\218\255\018\020\239\255\253\255\255\016\020\255\255\255\255\255\255\255\020\000\000\000\131\255\096\000\018\255\218\069\075\069\218\255\018\000\000\073\255\183\000\000\016\255\191\000\000\000\191\255\016\000\024\255\222\000\000\000\016\255\201\000\010\000\201\255\016\010\207\255\163\109\112\019\015\255\185\000\000\000\185\255\015\044\255\255\255\255\255\046\000\018\013\000\000\000\013\018\000\000\016\019\016\014\014\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["mW"]="\022\000\011\000\000\000\000\000\000\000\000\000\000\000\148\223\048\000\023\220\190\000\000\084\222\105\000\000\000\000\000\000\000\000\000\000\124\255\116\000\078\255\255\038\000\167\255\074\078\140\036\143\121\000\082\154\081\000\043\255\185\000\146\255\255\095\000\237\255\011\165\255\229\255\255\182\255\255\255\075\000\248\249\000\216\229\254\160\000\255\198\000\144\255\109\020\255\255\026\090\255\148\000\177\255\041\255\146\197\222\061\255\125\000\150\255\044\000\240\237\000\046\255\150\000\107\255\128\255\069\128\255\141\255\059\000\148\255\054\000\242\241\000\054\255\148\000\044\255\224\255\015\065\255\231\255\011\000\152\255\054\000\246\246\000\054\255\152\000\000\239\255\224\000\018\255\255\197\000\000\140\255\050\000\227\227\000\050\255\140\000\000\160\255\145\000\000\188\255\114\000\000\010\019\000\000\016\016\000\000\019\010\000\000\000\019\000\000\000\000\019\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  ["/s"]="\010\000\011\000\000\000\170\255\000\000\000\000\000\000\000\000\237\189\000\000\000\000\000\000\000\028\255\107\000\072\163\163\066\000\000\087\255\038\103\255\232\233\255\109\000\162\245\000\199\255\053\000\080\046\000\232\178\000\085\255\255\252\147\021\026\255\102\000\000\042\094\173\255\213\090\255\038\000\175\248\055\048\255\221\169\250\000\000\061\231\255\255\219\047\252\183\000\000\000\000\035\035\000\000\081\038\000\000\000\000\000\000\000\000",
}
steps = {
  [20]="\012\000\009\000\033\245\252\255\200\000\021\235\255\255\234\020\127\255\024\070\255\069\141\255\036\036\255\141\013\019\000\075\255\051\229\208\000\000\208\229\000\000\037\255\169\000\242\189\000\000\189\242\000\032\249\182\000\000\216\221\000\000\221\216\037\248\255\078\078\033\110\255\086\087\255\111\112\255\255\255\255\111\000\169\255\255\170\000\000\016\019\016\016\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [40]="\012\000\009\000\000\000\099\255\240\000\021\235\255\255\234\020\000\014\244\251\242\000\141\255\036\036\255\141\000\166\232\139\255\000\229\208\000\000\208\229\047\255\029\114\255\000\242\189\000\000\189\242\218\255\147\219\255\117\216\221\000\000\221\216\169\211\229\254\255\169\110\255\086\087\255\111\000\000\000\131\253\000\000\169\255\255\170\000\000\000\000\016\029\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
  [60]="\012\000\009\000\000\175\255\255\252\037\021\235\255\255\234\020\078\255\064\025\201\106\141\255\036\036\255\141\178\238\121\218\122\000\229\208\000\000\208\229\188\255\173\156\255\114\242\189\000\000\189\242\180\255\000\000\232\205\216\221\000\000\221\216\092\255\080\055\255\141\110\255\086\087\255\111\000\158\255\255\193\013\000\169\255\255\170\000\000\000\030\036\000\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000",
}
icon.scale="\170\000\016\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\145\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\220\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\175\255\255\252\037\021\235\255\255\234\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\045\255\255\255\207\000\021\235\255\255\234\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\021\235\255\255\234\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\045\255\255\255\207\000\021\235\255\255\234\020\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\175\255\255\252\037\021\235\255\255\234\020\000\000\078\255\064\025\201\106\141\255\036\036\255\141\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\110\215\000\056\255\075\141\255\036\036\255\141\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\141\255\036\036\255\141\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\110\215\000\056\255\075\141\255\036\036\255\141\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\078\255\064\025\201\106\141\255\036\036\255\141\000\000\178\238\121\218\122\000\229\208\000\000\208\229\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\058\152\237\033\229\208\000\000\208\229\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\229\208\000\000\208\229\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\058\152\237\033\229\208\000\000\208\229\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\178\238\121\218\122\000\229\208\000\000\208\229\000\000\188\255\173\156\255\114\242\189\000\000\189\242\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\201\255\175\000\242\189\000\000\189\242\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\242\189\000\000\189\242\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\201\255\175\000\242\189\000\000\189\242\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\188\255\173\156\255\114\242\189\000\000\189\242\000\000\180\255\000\000\232\205\216\221\000\000\221\216\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\020\013\000\022\255\132\216\221\000\000\221\216\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\216\221\000\000\221\216\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\020\013\000\022\255\132\216\221\000\000\221\216\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\180\255\000\000\232\205\216\221\000\000\221\216\000\000\092\255\080\055\255\141\110\255\086\087\255\111\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\158\255\062\076\255\129\110\255\086\087\255\111\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\110\255\086\087\255\111\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\158\255\062\076\255\129\110\255\086\087\255\111\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\092\255\080\055\255\141\110\255\086\087\255\111\000\000\000\158\255\255\193\013\000\169\255\255\170\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\032\215\255\255\185\012\000\169\255\255\170\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\169\255\255\170\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\032\215\255\255\185\012\000\169\255\255\170\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\158\255\255\193\013\000\169\255\255\170\000\000\000\000\000\030\036\000\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\035\030\000\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\035\030\000\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\030\036\000\000\000\000\031\031\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000"
icon.fir1="\013\000\028\000\000\000\000\000\000\000\255\000\000\000\000\000\000\000\000\000\000\000\000\255\000\000\000\000\000\000\000\000\000\000\000\000\255\000\000\000\000\000\000\000\000\000\000\000\000\255\000\000\000\000\000\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\000\000\000\255\255\255\255\255\000\000\000\000\000\000\000\000\255\255\255\255\255\000\000\000\000\000\000\000\000\255\255\255\255\255\000\000\000\000\000\000\000\255\255\255\255\255\255\255\000\000\000\000\000\000\255\255\255\255\255\255\255\000\000\000\000\000\000\000\255\255\255\255\255\000\000\000\000\000\000\000\255\255\255\255\255\255\255\000\000\000\000\000\000\255\255\255\255\255\255\255\000\000\000\000\000\255\255\255\255\255\255\255\255\255\000\000\000\000\255\255\255\255\255\255\255\255\255\000\000\000\000\255\255\255\255\255\255\255\255\255\000\000\000\255\000\255\255\255\255\255\255\255\000\255\000\000\000\255\255\255\255\255\255\255\255\255\000\000\000\000\255\255\255\255\255\255\255\255\255\000\000\000\255\255\255\000\000\255\000\000\255\255\255\000\255\000\000\000\000\000\255\000\000\000\000\000\255\000\000\000\000\000\000\255\000\000\000\000\000\000\000\000\000\000\000\000\255\000\000\000\000\000\000"
icon.fir2="\009\000\019\000\000\000\000\000\255\000\000\000\000\000\000\000\000\255\000\000\000\000\000\000\000\000\255\000\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\255\255\255\000\000\000\000\000\000\255\255\255\000\000\000\000\000\255\255\255\255\255\000\000\000\000\255\255\255\255\255\000\000\000\000\255\255\255\255\255\000\000\000\255\255\255\255\255\255\255\000\000\000\255\255\255\255\255\000\000\000\255\255\255\255\255\255\255\000\000\000\255\255\255\255\255\000\000\000\255\255\255\255\255\255\255\000\255\000\000\000\255\000\000\000\255\000\000\000\000\255\000\000\000\000\000\000\000\000\255\000\000\000\000"
icon.fir3="\007\000\012\000\000\000\000\255\000\000\000\000\000\000\255\000\000\000\000\000\255\255\255\000\000\000\000\255\255\255\000\000\000\000\255\255\255\000\000\000\255\255\255\255\255\000\000\000\255\255\255\000\000\000\255\255\255\255\255\000\255\255\255\255\255\255\255\000\255\255\255\255\255\000\255\255\255\255\255\255\255\000\000\000\255\000\000\000"

return { name=NAME, options=options, create=create, update=update, refresh=refresh, background=background }
