-- SOLIS / 3.7.0 HF4 · Model defaults   EdgeTX 320 x 240   Betaflight + ExpressLRS 3.x
-- Derived from V12FlightTest 1.1 by Lucas Weakley (MIT). See LICENSE.txt.
-- Rendered at native resolution. No changes to model, outputs or radio settings.
local NAME = "Solis3"
local folder="/WIDGETS/Solis3/"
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
  {"Theme",VALUE,1,1,6}, -- Orbit / Aurora / Eclipse / Daybreak / Apex / Canopy
  {"MapKey",SWITCH or SOURCE,0}, -- edge toggles, zero = no assignment
  {"SysSync",BOOL,0}, -- follow changes made in this model session
  {"KeyHint",BOOL,1}, -- show the close hint inside the open GPS / data guide
  {"NoKeys",BOOL,0}, -- disable automatic six-button shortcuts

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
  head=rgb(0x020a12), base=rgb(0x01050b), text=rgb(0xf6f9ff),
  red=rgb(255,89,86), amber=rgb(255,195,84),
  redBg=rgb(68,20,32), amberBg=rgb(65,40,22),
  black=rgb(7,10,20)
}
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
  return C.good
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
  return C.good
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
  return C.good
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
local function mayDrive(w)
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
  return true
end
local function ledInit(w)
  if not mayDrive(w) then return end
  local chunk=loadScript(folder.."rgb.lua","t")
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

-- Theme is the 16th setting, never renumber an existing option.
-- Only the render call selects the active palette. Background polling reads
-- shared alarm colors only. Per-model caches are invalidated on change.
local common = C
local looks={}
-- Cache native color keys. Keep S35 Original working as the slot-1 alias.
local scheme={
  {rgb(0x68D7FF),rgb(0x020A12)}, {rgb(0x47F5CE),rgb(0x03191B)},
  {rgb(0xFFD15E),rgb(0x130D06)}, {rgb(0xFF993D),rgb(0x071C37)},
  {rgb(0xD3A2FF),rgb(0x110D28)}, {rgb(0xFF947E),rgb(0x0C090E)},
  {rgb(0xD8ED8A),rgb(0x050E0A)}
}
-- EdgeTX saves option 16 by slot. Relabel it without changing its Lua key.
local function translate(key)
  if key=="Theme" then return "Default Theme" end
end
local function systemLook(w)
  local sync=opt(w,"SysSync",0)
  if sync~=1 and sync~=true then return nil end
  if lcd.getColor and COLOR_THEME_FOCUS and COLOR_THEME_PRIMARY2 then
    local a,b=lcd.getColor(COLOR_THEME_FOCUS),lcd.getColor(COLOR_THEME_PRIMARY2)
    if a==rgb(0xFFAD64) and b==rgb(0x080D21) then return 1 end
    for i=1,#scheme do
      if i~=5 and a==scheme[i][1] and b==scheme[i][2] then return i end
    end
  end
  return 0
end
local function setLook(w,restart,preview)
  -- Saved slots 1..6 map to artwork 1..4,6,7. Accept old Canopy slot 7.
  local id=opt(w,"Theme",1)
  if type(id)~="number" or id<1 or id>7 or id%1~=0 then id=1 end
  if id==5 or id==6 then id=id+1 end
  -- The firmware can reuse the same options table on update. Keep the
  -- previous value separately. The palette at entry is only a baseline.
  local system=systemLook(w)
  if restart or w.savedLook~=id then
    w.preview=nil
  elseif preview then
    w.preview=preview
  elseif system~=w.lastSystem then
    w.preview=system and system>0 and system or nil
  end
  w.savedLook,w.lastSystem=id,system
  id=w.preview or id
  local d=w.d
  if d.theme~=id-1 then
    d.theme=floor(id)-1
    d.lastR,d.lastP,d.scene,d.vista=nil,nil,nil,nil
    if w.sim then w.sim.style,w.sim.coast,w.sim.scope=nil,nil,nil end
    if w.nav then
      local n=w.nav
      n.skin,n.rep,n.nav=nil,nil,nil
    end
  end
end
local function style(i,custom,bands,sim)
  for k,v in pairs(common) do if custom[k]==nil then custom[k]=v end end
  custom.bands,custom.sim=bands,sim
  looks[i]=custom
end
-- Aurora
style(1,{edge=rgb(0x26605a),accent=rgb(0x42e8c6),
    base=rgb(0x00070b),
    head=rgb(0x030d10),
    panel=rgb(0x0a1a20),
    muted=rgb(0xbbd8dc),
    dim=rgb(0x8faeb6),
    rail=rgb(0x19343c),
    gold=rgb(0x37efbd),
    pale=rgb(0xc9fff0),
    purple=rgb(0x78e9ed),
    indigo=rgb(0x0b252f),
    sea=rgb(0x95ffde),
    cyanBg=rgb(0x073b31),
    ice=rgb(0x91fbf6),
    shadow=rgb(0x020812),
    text=rgb(0xeffbff),
    good=rgb(0x4bf7ca),
    batteryBg=rgb(0x092523),
    volts=rgb(0xacffea),
    charge={[0]=0x19343c,0x008e87,0x00a996,0x06bfa1,0x10d9ae,0x2cecbf,0x5df4d1,0x85ffdf,0xafffeb,0xffc354,0xff5956},
    litBars={rgb(0x008e87),rgb(0x00a996),rgb(0x06bfa1),rgb(0x10d9ae),rgb(0x2cecbf),rgb(0x5df4d1),rgb(0x85ffdf),rgb(0xafffeb)},
    ignition={[0]=rgb(0x073B31),rgb(0x073D33),rgb(0x084035),rgb(0x084338),rgb(0x09463A),rgb(0x0A493C),rgb(0x0A4B3F),rgb(0x0B4E41),rgb(0x0B5143),rgb(0x0C5446),rgb(0x0D5748),rgb(0x0D594A),rgb(0x0E5C4D),rgb(0x0E5F4F),rgb(0x0F6251),rgb(0x106554)}},
  {rgb(0x010C1B),rgb(0x041325),rgb(0x04152A),rgb(0x04152E),rgb(0x051A34),rgb(0x051832),rgb(0x061732),rgb(0x081834),rgb(0x091835),rgb(0x0A1A38),rgb(0x0A2243),rgb(0x0A284B),rgb(0x0A2D51),rgb(0x0A3656),rgb(0x0A475F),rgb(0x0C5666),rgb(0x0E626C),rgb(0x127C77),rgb(0x14887D),rgb(0x35B298),rgb(0x54D6B1),rgb(0x73E0BD),rgb(0x93EACA),rgb(0xB2F4D6),rgb(0xD2FFE3),rgb(0x0D4E66),rgb(0x115A70),rgb(0x135B72),rgb(0x0F4B66),rgb(0x0C3F5C),rgb(0x0A3553),rgb(0x0A2F4B),rgb(0x0A2942),rgb(0x092338),rgb(0x081E32),rgb(0x051222),rgb(0x030F1D),rgb(0x031321),rgb(0x031C2A),rgb(0x05222F),rgb(0x072835),rgb(0x061E33),rgb(0x05142D),rgb(0x01091E)},
  {rgb(0x43ffbf),rgb(0x68ffde),rgb(0x05af8e),rgb(0x0dabba),rgb(0x77efff),rgb(0x011116),rgb(0x051116),rgb(0x0b2a32),rgb(0x155251),rgb(0x1a837b),
    {rgb(0x0E3B30),rgb(0x134E3F),rgb(0x18604B),rgb(0x1E795D),rgb(0x269673),rgb(0x2EB489),rgb(0x39DCA5),rgb(0x43FFBF)},
    {rgb(0x18373E),rgb(0x224A51),rgb(0x2A5A62),rgb(0x36717B),rgb(0x458D98),rgb(0x53A9B5),rgb(0x66CEDC),rgb(0x77EFFF)},
    {rgb(0x77EFFF),rgb(0x6FF1F5),rgb(0x68F3EC),rgb(0x60F5E3),rgb(0x59F8DA),rgb(0x51FAD1),rgb(0x4AFCC8),rgb(0x43FFBF)}})
-- Eclipse
style(2,{edge=rgb(0x74522e),accent=rgb(0xffb54a),
    base=rgb(0x000000),
    head=rgb(0x000000),
    panel=rgb(0x101116),
    muted=rgb(0xd7d8db),
    dim=rgb(0x9fa3ac),
    rail=rgb(0x2a2b30),
    gold=rgb(0xffb23c),
    pale=rgb(0xfff1cf),
    purple=rgb(0xffd18b),
    indigo=rgb(0x191717),
    sea=rgb(0xffe1a9),
    cyanBg=rgb(0x312415),
    ice=rgb(0xffeaca),
    shadow=rgb(0x060608),
    text=rgb(0xfffaf4),
    good=rgb(0xffc265),
    batteryBg=rgb(0x191715),
    volts=rgb(0xffdf9d),
    charge={[0]=0x2a2b30,0xcb7514,0xe5881d,0xf69c24,0xffad35,0xffbf50,0xffd076,0xffe1a1,0xfff1c9,0xffc354,0xff5956},
    litBars={rgb(0xcb7514),rgb(0xe5881d),rgb(0xf69c24),rgb(0xffad35),rgb(0xffbf50),rgb(0xffd076),rgb(0xffe1a1),rgb(0xfff1c9)},
    ignition={[0]=rgb(0x312415),rgb(0x352615),rgb(0x392916),rgb(0x3E2C17),rgb(0x422F18),rgb(0x473219),rgb(0x4B351A),rgb(0x4F381B),rgb(0x543B1C),rgb(0x583E1D),rgb(0x5D411E),rgb(0x61441F),rgb(0x654720),rgb(0x6A4A21),rgb(0x6E4D22),rgb(0x735023)}},
  {rgb(0x04040C),rgb(0x080913),rgb(0x0C0D17),rgb(0x101018),rgb(0x131119),rgb(0x0E0D16),rgb(0x080811),rgb(0x060710),rgb(0x05070F),rgb(0x05070E),rgb(0x08090F),rgb(0x0C0B10),rgb(0x0E0C11),rgb(0x110E12),rgb(0x1C1315),rgb(0x261717),rgb(0x301E19),rgb(0x4F321D),rgb(0x5F3C1F),rgb(0x925A1F),rgb(0xBE741F),rgb(0xDE922B),rgb(0xFFB138),rgb(0xFFD078),rgb(0xFFF0B8),rgb(0x7C471B),rgb(0xAD6F21),rgb(0x82511E),rgb(0x3C221A),rgb(0x281A1A),rgb(0x1F1618),rgb(0x191316),rgb(0x130F14),rgb(0x0F0D12),rgb(0x0D0C11),rgb(0x08090E),rgb(0x07080E),rgb(0x08080E),rgb(0x0F0C11),rgb(0x1B1415),rgb(0x161113),rgb(0x0F0C11),rgb(0x08070C),rgb(0x010208)},
  {rgb(0xffac32),rgb(0xffc351),rgb(0xde7411),rgb(0xd99028),rgb(0xffeab0),rgb(0x030406),rgb(0x090a0d),rgb(0x292123),rgb(0x74522d),rgb(0xbf823c),
    {rgb(0x35240A),rgb(0x49310E),rgb(0x5B3D12),rgb(0x754F17),rgb(0x93631C),rgb(0xB27823),rgb(0xDB932B),rgb(0xFFAC32)},
    {rgb(0x353124),rgb(0x494333),rgb(0x5B543F),rgb(0x756B50),rgb(0x938766),rgb(0xB2A37B),rgb(0xDBC997),rgb(0xFFEAB0)},
    {rgb(0xFFEAB0),rgb(0xFFE19E),rgb(0xFFD88C),rgb(0xFFCF7A),rgb(0xFFC668),rgb(0xFFBD56),rgb(0xFFB444),rgb(0xFFAC32)}})
-- Daybreak
style(3,{edge=rgb(0x1e507b),accent=rgb(0x68caff),
    base=rgb(0x020812),
    head=rgb(0x060f1d),
    panel=rgb(0x0b1829),
    muted=rgb(0xc0d5ee),
    dim=rgb(0x92abc8),
    rail=rgb(0x1d334a),
    gold=rgb(0xff8934),
    pale=rgb(0xffefd4),
    purple=rgb(0xffac6c),
    indigo=rgb(0x261716),
    sea=rgb(0x8ae3ff),
    cyanBg=rgb(0x093055),
    ice=rgb(0xd8ebff),
    shadow=rgb(0x020819),
    text=rgb(0xf6fbff),
    good=rgb(0x68caff),
    batteryBg=rgb(0x251914),
    volts=rgb(0xffa358),
    cellInk=rgb(0xffa04c),
    charge={[0]=0x1d334a,0xe85b1e,0xf4681d,0xff7822,0xff872b,0xff983c,0xffaa56,0xffbd74,0xffd8a8,0xffc354,0xff5956},
    litBars={rgb(0xe85b1e),rgb(0xf4681d),rgb(0xff7822),rgb(0xff872b),rgb(0xff983c),rgb(0xffaa56),rgb(0xffbd74),rgb(0xffd8a8)},
    ignition={[0]=rgb(0x093055),rgb(0x093258),rgb(0x09345B),rgb(0x09375F),rgb(0x093962),rgb(0x0A3C66),rgb(0x0A3E69),rgb(0x0A416C),rgb(0x0A4370),rgb(0x0A4673),rgb(0x0B4877),rgb(0x0B4B7A),rgb(0x0B4D7D),rgb(0x0B5081),rgb(0x0B5284),rgb(0x0C5588)}},
  {rgb(0x061329),rgb(0x05142F),rgb(0x041A3B),rgb(0x042048),rgb(0x042350),rgb(0x042655),rgb(0x052D62),rgb(0x0A3570),rgb(0x0D3C7B),rgb(0x104285),rgb(0x154D93),rgb(0x1B59A0),rgb(0x1E62AA),rgb(0x226BB4),rgb(0x4788C7),rgb(0x709FD0),rgb(0x8CABD2),rgb(0xD6A098),rgb(0xFF9571),rgb(0xFFA560),rgb(0xFFB056),rgb(0xFFC071),rgb(0xFFD18C),rgb(0xFFE1A7),rgb(0xFFF2C2),rgb(0xC64B16),rgb(0xFB842D),rgb(0xE7712C),rgb(0xBF512E),rgb(0xA2423A),rgb(0x853446),rgb(0x6E2D47),rgb(0x572648),rgb(0x3E224C),rgb(0x252353),rgb(0x17244F),rgb(0x11244C),rgb(0x10234C),rgb(0x0C2349),rgb(0x0A2347),rgb(0x071F3D),rgb(0x05182D),rgb(0x031222),rgb(0x020A16)},
  {rgb(0xff9437),rgb(0xffac52),rgb(0xf15d22),rgb(0x1c87df),rgb(0x67d4ff),rgb(0x081933),rgb(0x071225),rgb(0x392635),rgb(0x914644),rgb(0xe07841),
    {rgb(0x372519),rgb(0x4B301C),rgb(0x5D3A1F),rgb(0x764823),rgb(0x945927),rgb(0xB36A2B),rgb(0xDB8031),rgb(0xFF9437)},
    {rgb(0x173243),rgb(0x1F4356),rgb(0x265167),rgb(0x30657F),rgb(0x3C7E9B),rgb(0x4896B7),rgb(0x58B7DD),rgb(0x67D4FF)},
    {rgb(0x67D4FF),rgb(0x7CCAE2),rgb(0x92C1C5),rgb(0xA8B8A9),rgb(0xBDAF8C),rgb(0xD3A670),rgb(0xE99D53),rgb(0xFF9437)}})
-- Midnight
style(4,{edge=rgb(0x483874),accent=rgb(0xb79aff),
    base=rgb(0x040410),
    head=rgb(0x09091a),
    panel=rgb(0x121228),
    muted=rgb(0xcdc9e9),
    dim=rgb(0xa7a3c6),
    rail=rgb(0x2b2946),
    gold=rgb(0xb78bff),
    pale=rgb(0xf1eaff),
    purple=rgb(0xb5b6ff),
    indigo=rgb(0x1b1b3b),
    sea=rgb(0xebdcff),
    cyanBg=rgb(0x2b214d),
    ice=rgb(0xd1d0ff),
    shadow=rgb(0x020418),
    text=rgb(0xf7f6ff),
    good=rgb(0xc5a1ff),
    batteryBg=rgb(0x211830),
    volts=rgb(0xe5d7ff),
    charge={[0]=0x2b2946,0x6b54d4,0x7a61ee,0x8b75fc,0x9f88ff,0xb29aff,0xc5adff,0xd6c5ff,0xece0ff,0xffc354,0xff5956},
    litBars={rgb(0x6b54d4),rgb(0x7a61ee),rgb(0x8b75fc),rgb(0x9f88ff),rgb(0xb29aff),rgb(0xc5adff),rgb(0xd6c5ff),rgb(0xece0ff)},
    ignition={[0]=rgb(0x2B214D),rgb(0x2D2251),rgb(0x302455),rgb(0x322559),rgb(0x35275D),rgb(0x372961),rgb(0x3A2A65),rgb(0x3C2C69),rgb(0x3F2D6D),rgb(0x412F71),rgb(0x443175),rgb(0x463279),rgb(0x49347D),rgb(0x4B3581),rgb(0x4E3785),rgb(0x513989)}},
  {rgb(0x070721),rgb(0x0A0B2C),rgb(0x0C0D34),rgb(0x0C0D2F),rgb(0x0C0D2C),rgb(0x090B26),rgb(0x090B29),rgb(0x0C0E32),rgb(0x0F103A),rgb(0x121341),rgb(0x1B1850),rgb(0x221C5C),rgb(0x281F65),rgb(0x2E226C),rgb(0x402674),rgb(0x4F2A7D),rgb(0x5B2D89),rgb(0x74339F),rgb(0x8136AB),rgb(0xA64AC1),rgb(0xC261C7),rgb(0xD171C5),rgb(0xE082C4),rgb(0xEF92C2),rgb(0xFFA3C1),rgb(0x281B58),rgb(0x462378),rgb(0x4F2680),rgb(0x341E60),rgb(0x2A1A52),rgb(0x24194A),rgb(0x1C1740),rgb(0x161538),rgb(0x141233),rgb(0x110F2D),rgb(0x0B0B24),rgb(0x090A23),rgb(0x070821),rgb(0x0E0F2D),rgb(0x131234),rgb(0x17143C),rgb(0x161339),rgb(0x0D0C28),rgb(0x040617)},
  {rgb(0xba82ff),rgb(0xd3a5ff),rgb(0x9639f6),rgb(0x7663e8),rgb(0xe2d5ff),rgb(0x0b0b25),rgb(0x0b0a1b),rgb(0x241b43),rgb(0x493885),rgb(0x8272dc),
    {rgb(0x2A1E42),rgb(0x382855),rgb(0x453166),rgb(0x573D7D),rgb(0x6D4D9A),rgb(0x835CB7),rgb(0xA070DD),rgb(0xBA82FF)},
    {rgb(0x322F42),rgb(0x444055),rgb(0x534F66),rgb(0x6A647D),rgb(0x847D9A),rgb(0x9F96B7),rgb(0xC2B7DD),rgb(0xE2D5FF)},
    {rgb(0xE2D5FF),rgb(0xDCC9FF),rgb(0xD6BDFF),rgb(0xD0B1FF),rgb(0xCBA5FF),rgb(0xC599FF),rgb(0xBF8DFF),rgb(0xBA82FF)}})
-- Orbit
style(0,{
  base=rgb(0x01050b), head=rgb(0x020a12), panel=rgb(0x071522), rail=rgb(0x142c44),
  edge=rgb(0x27609a), accent=rgb(0x68d7ff), gold=rgb(0x68d7ff), muted=rgb(0xb7cfe4),
  dim=rgb(0x889eb9), good=rgb(0x97f1ff), text=rgb(0xf6fbff), volts=rgb(0xc6f5ff),
  purple=rgb(0x8ac4ff), sea=rgb(0x93ecff), ice=rgb(0xd4faff), pale=rgb(0xeefaff),
  cyanBg=rgb(0x063253), indigo=rgb(0x0a213b), shadow=rgb(0x020612), batteryBg=rgb(0x082137),
  charge={[0]=0x142c44,0x1264b5,0x1981dd,0x2298f3,0x2aafff,0x40c5ff,0x71e2ff,0x90f1ff,0xc6fbff,0xffc354,0xff5956},
  litBars={rgb(0x1264b5),rgb(0x1981dd),rgb(0x2298f3),rgb(0x2aafff),rgb(0x40c5ff),rgb(0x71e2ff),rgb(0x90f1ff),rgb(0xc6fbff)},
  ignition={[0]=rgb(0x063253),rgb(0x073557),rgb(0x08395c),rgb(0x093c60),rgb(0x0a4064),rgb(0x0b4369),rgb(0x0c466d),rgb(0x0d4a71),rgb(0x0d4d76),rgb(0x0e517a),rgb(0x0f547e),rgb(0x105783),rgb(0x115b87),rgb(0x125e8b),rgb(0x136290),rgb(0x146594)}},
  nil, {rgb(0x50a5ff),rgb(0x72c9ff),rgb(0x267aff),rgb(0x2ab3ff),rgb(0x9defff),rgb(0x020916),rgb(0x041123),rgb(0x0c284f),rgb(0x195a92),rgb(0x2b93df),
    {rgb(0x0e223b),rgb(0x152e4e),rgb(0x1c3c63),rgb(0x244c7a),rgb(0x2c5d94),rgb(0x3773b4),rgb(0x448edc),rgb(0x50a5ff)},
    {rgb(0x1b2e3b),rgb(0x27404e),rgb(0x355563),rgb(0x456c7a),rgb(0x568594),rgb(0x6ba5b4),rgb(0x86ccdc),rgb(0x9defff)},
    {rgb(0x9defff),rgb(0x92e4ff),rgb(0x87daff),rgb(0x7ccfff),rgb(0x71c5ff),rgb(0x66baff),rgb(0x5bb0ff),rgb(0x50a5ff)}})
-- Apex
style(5,{
  base=rgb(0x060406), head=rgb(0x0c090e), panel=rgb(0x1a1117), rail=rgb(0x312732),
  edge=rgb(0x77565a), accent=rgb(0xff947e), gold=rgb(0xff947e), muted=rgb(0xdcc6c5),
  dim=rgb(0xb6a2a5), good=rgb(0xffd4bb), text=rgb(0xfff9f5), volts=rgb(0xffe1d1),
  purple=rgb(0xffad91), sea=rgb(0xffceb9), ice=rgb(0xffe5d5), pale=rgb(0xfff3e4),
  cyanBg=rgb(0x422127), indigo=rgb(0x301a23), shadow=rgb(0x10050c), batteryBg=rgb(0x2c191d),
  charge={[0]=0x312732,0xb75846,0xd56857,0xed745c,0xf9876b,0xff9f7d,0xffb695,0xffcead,0xffeaca,0xffc354,0xff5956},
  litBars={rgb(0xb75846),rgb(0xd56857),rgb(0xed745c),rgb(0xf9876b),rgb(0xff9f7d),rgb(0xffb695),rgb(0xffcead),rgb(0xffeaca)},
  ignition={[0]=rgb(0x422127),rgb(0x462328),rgb(0x4b2429),rgb(0x4f262a),rgb(0x53272a),rgb(0x57292b),rgb(0x5c2a2c),rgb(0x602c2d),rgb(0x642d2e),rgb(0x682f2f),rgb(0x6d3030),rgb(0x713231),rgb(0x753331),rgb(0x793532),rgb(0x7e3633),rgb(0x823834)}},
  nil, {rgb(0xff7951),rgb(0xffab81),rgb(0xed644a),rgb(0xffa670),rgb(0xffdab3),rgb(0x090611),rgb(0x150d17),rgb(0x341d28),rgb(0x70333d),rgb(0xb15b48),
    {rgb(0x30181b),rgb(0x442220),rgb(0x5a2c26),rgb(0x73372d),rgb(0x8e4434),rgb(0xb0543d),rgb(0xda6847),rgb(0xff7951)},
    {rgb(0x30282b),rgb(0x443938),rgb(0x5a4c46),rgb(0x736157),rgb(0x8e7868),rgb(0xb0967f),rgb(0xdaba9b),rgb(0xffdab3)},
    {rgb(0xffdab3),rgb(0xffcca5),rgb(0xffbe97),rgb(0xffb089),rgb(0xffa37b),rgb(0xff956d),rgb(0xff875f),rgb(0xff7951)}})
-- Canopy
style(6,{
  base=rgb(0x010602), head=rgb(0x050e0a), panel=rgb(0x0c1911), rail=rgb(0x1c3221),
  edge=rgb(0x496231), accent=rgb(0xd8ed8a), gold=rgb(0xd8ed8a), muted=rgb(0xc3cead),
  dim=rgb(0x98b093), good=rgb(0xedffc7), text=rgb(0xf9fff3), volts=rgb(0xf4ffcf),
  purple=rgb(0xccdf84), sea=rgb(0xdbf8a3), ice=rgb(0xfffac8), pale=rgb(0xfff9dd),
  cyanBg=rgb(0x233f1b), indigo=rgb(0x1c2d15), shadow=rgb(0x030907), batteryBg=rgb(0x192910),
  charge={[0]=0x1c3221,0x5b9428,0x71aa38,0x85c145,0x9cd34c,0xb5e35e,0xd7ec74,0xe9f498,0xfcfbc2,0xffc354,0xff5956},
  litBars={rgb(0x5b9428),rgb(0x71aa38),rgb(0x85c145),rgb(0x9cd34c),rgb(0xb5e35e),rgb(0xd7ec74),rgb(0xe9f498),rgb(0xfcfbc2)},
  ignition={[0]=rgb(0x233f1b),rgb(0x26411b),rgb(0x28441c),rgb(0x2b461c),rgb(0x2e491c),rgb(0x314b1d),rgb(0x334d1d),rgb(0x36501d),rgb(0x39521e),rgb(0x3c551e),rgb(0x3e571e),rgb(0x41591f),rgb(0x445c1f),rgb(0x475e1f),rgb(0x496120),rgb(0x4c6320)}},
  nil, {rgb(0xb0e660),rgb(0xd4f96c),rgb(0x7bb437),rgb(0xd9e675),rgb(0xfff3ad),rgb(0x031007),rgb(0x08140b),rgb(0x223916),rgb(0x486025),rgb(0x8ca541),
    {rgb(0x1f3215),rgb(0x2d431c),rgb(0x3c5724),rgb(0x4d6c2d),rgb(0x608437),rgb(0x79a244),rgb(0x96c653),rgb(0xb0e660)},
    {rgb(0x2b3422),rgb(0x3f462f),rgb(0x565b3e),rgb(0x6f724e),rgb(0x8b8b61),rgb(0xaeaa78),rgb(0xd9d194),rgb(0xfff3ad)},
    {rgb(0xfff3ad),rgb(0xf4f1a2),rgb(0xe8ef97),rgb(0xdded8c),rgb(0xd2ec81),rgb(0xc7ea76),rgb(0xbbe86b),rgb(0xb0e660)}})
-- Optional navigation module. Keep the original HUD available on a partial install.
-- Auto-bind the six V12 custom keys. These are mixer sources, not LED IDs.
-- Read only. A legacy MapKey must not also consume one of the six keys.
-- Leave an explicitly assigned lamp diagnostic switch alone.
local function bindPad(w)
  w.pad,w.padMapBound=nil,nil
  local off=opt(w,"NoKeys",0)
  if off==1 or off==true then return end
  local map=opt(w,"MapKey",0)
  local lamp=opt(w,"LampTest",0)
  local v12=false
  if getVersion then
    local _,radio=getVersion()
    v12=type(radio)=="string" and string.find(string.upper(radio),"V12",1,true)~=nil
  end
  local keys={}
  for i=1,6 do
    local name="SW"..i
    local f=getFieldInfo(name) or getFieldInfo("sw"..i)
    local id=f and f.id
    if not id and getSourceIndex then id=getSourceIndex(name) end
    if not id and v12 then
      local old=getFieldInfo(string.char(115,100+i))
      id=old and old.id
    end
    if type(id)=="number" and id>0 then
      local meta=getSwitchInfo and getSwitchInfo(id)
      local valid=(meta and meta.isCustomisableSwitch and meta.type~=0) or (not getSwitchInfo and v12)
      if valid then
        local reserved=id==lamp
        if map~=0 then
          if SWITCH and getSwitchValue then
            local index=abs(map)
            local label=getSwitchName and getSwitchName(index)
            if (v12 and (index-1)//3==3+i) or
                (type(label)=="string" and string.sub(label,1,3)==name) then w.padMapBound=true end
          elseif map==id then w.padMapBound=true end
        end
        -- Observe reserved keys too so a group release cannot run another action.
        keys[#keys+1]={id=id,key=i,latched=meta and meta.type==2,skip=reserved}
      end
    end
  end
  if #keys>0 then w.pad={keys=keys} end
end
local function scanPad(w,d)
  local p=w.pad
  if not p then return end
  local t=d.now
  local old=p.t
  local accept=old and t>=old and t-old<125 and p.model==d.modelKey
  p.t,p.model=t,d.modelKey
  local press,release,changes=nil,nil,0
  for j=1,#p.keys do
    local b=p.keys[j]
    local v=getValue(b.id)
    local was=b.on
    if type(v)=="number" or type(v)=="boolean" then
      local on=v==true or (type(v)=="number" and v>0)
      b.on=on
      if was~=nil and was~=on then
        changes=changes+1
        if on then press=b elseif b.latched then release=b end
      end
    else b.on=nil end
  end
  -- A group switch changes two sources in the same frame. Only the new
  -- selection counts. Independent 2POS keys may also toggle back to off.
  local chosen=press or (changes==1 and release)
  if not accept or not chosen or chosen.skip or d.test or d.fs then return end
  return chosen.key
end
local titles={"ORBIT","AURORA","ECLIPSE","DAYBREAK",false,"APEX","CANOPY"}
local function isStickPage(d)
  if d.name~="SIM" or not model.getModule or not d.lost or d.test or
      (getRSSI and (getRSSI() or 0)>0) then return false end
  local a,b=model.getModule(0),model.getModule(1)
  return a and b and a.Type==0 and b.Type==0
end
local function controls(w,d,sim)
  local k=scanPad(w,d)
  local n=w.nav
  if d.test or d.fs or d.homeLost~=d.lost or (n and (n.finished==d.now or
      (n.active and n.run.t0==d.now))) then d.helpUntil,d.noteUntil=nil,nil end
  d.homeLost=d.lost
  if not k then return end
  -- SIM keeps its original stick/LED behavior. Only palette actions pass.
  if d.name=="SIM" and (not sim or (k~=4 and k~=5)) then return end
  local close=d.helpUntil and d.now<d.helpUntil
  if not sim then d.keyFlash,d.keyAt=k,d.now end
  d.helpUntil,d.noteUntil=nil,nil
  if k==6 then
    if not close then d.helpUntil=d.now+600 end
  elseif k==4 or k==5 then
    local step=k==4 and -1 or 1
    local choice=(d.theme+step)%7+1
    if choice==5 then choice=5+step end
    setLook(w,false,choice)
    if not sim and not (n and n.active) then d.note,d.noteUntil=titles[d.theme+1],d.now+140 end
  elseif (k==2 or k==3) and not n then
    d.note,d.noteUntil="NAV ERR",d.now+140
  elseif k==3 and not n.run then
    d.note,d.noteUntil="NO FLIGHT",d.now+140
  else return k end
end

local navlib,startNav
local function create(zone,options,path)
  -- EdgeTX supplies the factory directory. Keep the default on older radios.
  if type(path)=="string" and string.match(path,"^/WIDGETS/[^/]+/?$") then
    folder=string.sub(path,-1)=="/" and path or path.."/"
  end
  local w={zone=zone,options=options,ids={},d={},cells=0}
  setLook(w)
  prepare(w)
  resolve(w,getTime())
  pcall(bindPad,w)
  if loadScript then pcall(startNav,w) end
  if not w.nav then w.retryNav=getTime()+75 end
  return w
end
local function update(w,options)
  w.options=options
  w.d.helpUntil,w.d.noteUntil,w.d.keyFlash=nil,nil,nil
  pcall(bindPad,w)
  -- Retain the loss latch and clock across changes of appearance.
  if not w.driver then w.tried=nil
  else
    local ok,enabled=pcall(mayDrive,w)
    if not ok or not enabled then ledsOff(w) end
  end
  w.resolved=nil
  w.armHigh,w.highAt,w.d.thrHigh=nil,nil,false
  w.cells,w.noPack=0,nil
  resetTiming(w)
  w.d.labelArmAt=nil
  setLook(w)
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
    local modelKey=(id and id~="" and id) or w.modelName
    local entering=w.modelKey~=modelKey
    if w.modelKey and entering then
      w.seenLink,w.noNavLink=nil,nil
      d.labelArmAt=nil
      d.vista,d.helpUntil,d.noteUntil,d.keyFlash=nil,nil,nil,nil
      pcall(bindPad,w)
    end
    w.modelKey=modelKey
    local date=getDateTime()
    d.date=fmt("%02d/%02d",date.mon,date.day)
    d.time=fmt("%02d:%02d",date.hour,date.min)
    w.headerAt=now
    setLook(w,entering)
  end
  d.name=w.modelName
  d.modelKey=w.modelKey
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
  local hint=opt(w,"KeyHint",1)
  d.keyHint=hint~=0 and hint~=false
  local lq,lqFresh=num(w,"lq")
  d.lqFresh=lqFresh
  local rf=getRSSI and getRSSI()
  local up=lq~=nil and lq>0 and ((getRSSI and (rf or 0)>0) or (not getRSSI and lqFresh~=false))
  -- Latch real RX traffic even if RQly hasn't been discovered yet. A local
  -- ARM switch, a restored option or a stale RQly must never count as a link.
  if (rf and rf>0) or (not getRSSI and up and lqFresh~=false) then w.seenLink=true end
  d.beforeLink=not w.seenLink
  d.lost=not up
  if not up then
    w.goodP,w.goodR,w.yTime,w.yaw,w.yr=nil,nil,nil,nil,nil
    if not w.lostTime then w.lostTime=now end
    if now-w.lostTime>300 then w.cells=0 end
  else w.lostTime=nil end
  d.lq=up and lq or (lq==0 and 0 or nil)
  d.snr=up and num(w,"snr") or nil
  local r1,r2,f1,f2
  if up then r1,f1=num(w,"r1") r2,f2=num(w,"r2") end
  if not r1 or r1>=0 then r1=nil end
  if not r2 or r2>=0 then r2=nil end
  d.rssi=up and (r1 and r2 and max(r1,r2) or r1 or r2) or nil
  d.rxFresh=(r1 and f1~=false and (not r2 or f2==false or r1>=r2) and r1) or (r2 and f2~=false and r2) or nil
  d.rf=up and num(w,"rf") or nil
  d.rate=RF_RATE[d.rf]
  d.pwr=up and num(w,"power") or nil
  local fm,ff
  if up then fm,ff=read(w,"fm") end
  -- Do not show or animate a new ARM transition on a stale text sample.
  -- A missing value or lost link immediately clears the previous state.
  d.fmFresh=fm~=nil and ff~=false
  d.fmQuiet=not d.fmFresh and (fm==nil or fm==w.lastFM)
  -- FM may expire several radio cycles before RQly. A local arm
  -- request can veto a delayed recovery, never authorize one.
  d.fmGap=not d.fmFresh or fm==0 or fm==''
  local txArm=w.ids.armOut and getValue(w.ids.armOut)
  d.armReadable=type(txArm)=='number' and txArm==txArm
  d.txArmOn=d.armReadable and txArm>0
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
  -- Only an explicit fresh disarm flag may release a loss indication.
  d.fmDisarmed=d.fmFresh and d.armed==false and not d.fs
      and (d.mode~="WAIT" or string.match(fm,"[*!?]%s*$")~=nil)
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
  d.amps,d.ampsFresh=nil,nil
  if up then d.amps,d.ampsFresh=num(w,"amps") end
  if d.amps and abs(d.amps)>9999 then d.amps=nil end
  d.mah,d.mahFresh=nil,nil
  if up then d.mah,d.mahFresh=num(w,"mah") end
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
  -- One read-only ARM legend for the HUD, GPS and live data. A gap can
  -- retain but never create or extend a fresh FC label. Do not feed this
  -- value back into flight tracking, alert logic, sounds or the LED driver.
  if d.lost or d.fs or d.test then
    d.labelArmAt=nil
  elseif d.fmDisarmed or (d.fmFresh and d.armed==true) then
    d.labelArmAt,d.displayArm=now,d.armed
    d.labelTx,d.labelSource,d.labelReadable=d.txArmOn,w.ids.armOut,d.armReadable
  elseif not d.fmQuiet or not d.labelArmAt or now<d.labelArmAt or now-d.labelArmAt>90
      or d.labelTx~=d.txArmOn or d.labelSource~=w.ids.armOut or d.labelReadable~=d.armReadable then
    d.labelArmAt=nil
  end
  if not d.labelArmAt then d.displayArm=nil end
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
  if not w.nav then
    -- Never synthesize a fresh start after a link was observed without NAV.
    -- Retry only on a quiet cold start, never on a live or armed model.
    if w.seenLink or d.armed or d.fs then w.noNavLink=true end
    if not w.noNavLink and not d.txArmOn and w.retryNav and now>=w.retryNav and loadScript then
      w.navTry=(w.navTry or 0)+1
      w.retryNav=w.navTry<2 and now+275 or nil
      pcall(startNav,w)
    end
  end
  if w.nav then navlib.poll(w,d) end
  if not d.lost then d.vista=nil end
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
startNav=function(w)
  if not navlib then
    local module=loadScript(folder.."nav.lua","t")
    if not module then return end
    local lib=module(text,width,ui,bounded,folder)
    if not lib or not lib.init or not lib.poll or not lib.paint or not lib.breathe or not lib.timer then return end
    navlib=lib
  end
  w.nav=navlib.init(w)
end
local function header(d)
  rect(0,0,320,25,C.head)
  rect(0,24,320,1,C.rail)
  if C.edge then
    rect(0,24,64,1,C.edge)
    rect(256,24,64,1,C.edge)
    rect(0,24,24,1,C.gold)
    rect(296,24,24,1,C.accent)
  end
  mask(icon.dawn,6,4,C.gold)
  mask(icon.ridge,6,4,C.pale)
  if d.shown~=d.name then d.short=bounded(d.name,81) d.shown=d.name end
  text(32,8,d.short,d.test and C.red or C.text,ui,1)
  text(120,8,d.date,C.muted,ui,2)
  rect(161,8,1,9,C.rail)
  text(168,8,d.time,C.text,ui,3)
  local c=not d.tx and C.dim or d.tx<=20 and C.red or d.tx<=45 and C.amber or C.good
  if C.charge and d.tx and d.tx<=45 then rect(293,19,20,2,c) end
  right(288,8,d.txText,c,ui)
  mask(icon.tx,294,7,c)
  if d.tx and d.tx>0 then rect(297,10,max(1,round(d.tx*0.11)),4,c) end
end
-- Blend only the segments whose fill actually changed. Voltage, colour and
-- alarms respond immediately, even during the short (0.36 s) bar animation.
local function fadeBar(rail,ink,t)
  local r,g,b=rail//65536,(rail//256)%256,rail%256
  return rgb(r+floor(((ink//65536)-r)*t),g+floor((((ink//256)%256)-g)*t),b+floor(((ink%256)-b)*t))
end
local function battery(d)
  local c=not d.cv and C.dim or d.batt==2 and C.red or d.batt==1 and C.amber or (C.cellInk or C.good)
  mask(icon.case,16,31,d.cv and C.muted or C.edge or C.rail)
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
    local ink=d.batt>0 and c or C.litBars[j]
    if j>=level+1 then ink=(C.edge and not d.cv) and C.panel or C.rail
    elseif j>level then
      local a=level+1-j
      local target=d.batt>0 and 8+d.batt or j
      ink=fadeBar(C.charge[0],C.charge[target],a)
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
  local rightEdge=text(34-(span+11)//2,95,v,d.v and (C.volts or C.text) or C.dim,big)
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
  -- Only a graded signal earns a warning stripe. Missing values stay dim.
  if C.charge and (col==C.amber or col==C.red) then
    rect(274,y+36,24,2,col)
  end
end
local function link(d)
  metric(32,"LQ",d.lq and tostring(round(d.lq)) or "--","%",lqSignalColor(d.lq))
  rect(258,72,56,1,C.rail)
  metric(79,"SNR",d.snr and fmt("%+d",round(d.snr)) or "--","dB",snrSignalColor(d.snr,d.rate,d.rf))
  rect(258,119,56,1,C.rail)
  if C.edge then
    rect(258,72,7,1,C.accent)
    rect(258,119,7,1,C.accent)
  end
  metric(126,"RSSI",d.rssi and tostring(round(d.rssi)) or "--","dBm",rssiSignalColor(d.rssi,d.rf,d.rate))
end

-- Parallel colour bands perpendicular to gravity. Each clipped strip is just
-- two native triangles. Split at the rectangle's corner projections as well,
-- keeping the fill exact for inverted and knife-edge attitudes.
local depth={-184,-157,-132,-111,-94,-80,-60,-53,-47,-42,-37,-33,-30,-27,-21,-17,-15,-11,-9,-6,-4,-3,-2,-1,0,2,4,6,10,13,16,20,24,29,35,50,60,72,101,119,140,164,187,222}
local haze="\53\0\53\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\1\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\2\3\3\3\3\3\3\3\3\2\2\2\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\3\4\5\6\6\7\7\7\7\6\6\5\4\4\3\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\6\6\8\8\9\10\11\11\11\11\10\10\9\9\8\7\5\4\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\6\7\9\10\12\12\13\14\15\16\15\16\14\15\14\13\11\11\8\7\5\4\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\4\5\8\9\11\12\15\17\18\18\20\21\20\20\22\21\19\18\18\17\15\13\11\10\7\5\4\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\5\7\9\10\13\16\18\21\21\22\25\25\25\25\25\27\26\27\24\24\22\20\18\15\13\11\9\7\5\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\3\5\8\10\13\14\17\21\22\26\28\31\30\31\31\33\33\32\34\32\29\27\28\24\22\21\17\16\13\10\7\5\3\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\3\5\8\11\14\15\20\23\27\28\32\33\36\38\39\42\42\41\39\39\41\39\36\35\32\30\25\23\21\17\14\11\8\5\3\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\5\8\11\14\18\21\26\27\33\33\38\38\44\45\45\51\51\51\50\49\45\45\45\41\40\33\33\27\25\20\18\14\12\8\6\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\5\8\11\15\17\22\26\28\32\38\40\46\48\51\54\58\54\60\58\55\54\56\50\52\49\46\39\36\35\28\27\22\17\14\11\8\5\3\1\0\0\0\0\0\0\0\0\0\0\0\1\2\4\8\11\14\18\23\27\31\33\41\44\46\51\53\60\62\67\67\62\65\67\61\60\58\57\55\50\46\44\37\36\29\25\23\19\14\10\8\4\2\1\0\0\0\0\0\0\0\0\0\0\2\4\7\10\14\18\22\26\30\34\38\47\48\56\57\61\65\68\75\73\73\77\76\77\68\67\69\59\55\55\48\47\39\35\31\27\22\17\13\10\6\4\2\0\0\0\0\0\0\0\0\0\1\3\5\9\12\17\21\25\31\35\41\46\51\60\61\67\75\78\81\78\84\88\82\85\87\78\77\71\74\66\59\54\52\44\42\34\32\26\22\17\12\9\5\3\1\0\0\0\0\0\0\0\0\2\4\7\11\15\19\23\31\33\43\47\50\61\66\72\79\76\88\92\90\90\92\93\93\98\86\84\80\84\78\73\61\57\51\45\40\33\31\25\20\15\11\7\4\2\0\0\0\0\0\0\0\1\3\6\9\14\17\21\30\32\41\46\50\56\68\75\72\87\88\89\97\95\106\106\101\100\97\104\94\94\89\80\72\69\62\55\52\46\40\35\28\22\18\13\9\6\3\1\0\0\0\0\0\0\2\4\7\11\14\21\24\33\38\42\53\54\63\66\77\86\89\95\106\107\112\117\119\118\113\118\112\103\104\93\91\82\75\74\66\54\50\46\39\30\26\21\15\11\7\4\2\0\0\0\0\0\1\2\5\8\12\19\24\29\34\43\50\53\64\69\76\84\86\98\104\116\118\119\132\125\132\127\130\118\117\112\112\98\94\86\77\69\62\53\47\39\35\30\23\18\12\8\5\2\1\0\0\0\0\1\3\6\10\14\19\25\31\36\43\54\61\65\76\79\90\99\111\111\126\126\132\134\141\131\133\138\126\124\121\110\106\99\91\85\70\70\61\53\47\38\29\26\19\15\10\7\3\1\0\0\0\0\2\4\7\12\15\21\26\33\40\45\53\66\67\83\92\95\110\107\116\124\133\149\147\147\158\144\148\144\141\122\123\108\99\102\84\81\68\60\53\47\39\32\27\20\16\11\7\4\2\0\0\0\0\2\5\9\13\18\22\30\36\44\50\57\68\74\82\98\105\119\120\136\141\146\159\152\170\165\161\169\159\154\144\137\124\110\105\90\86\77\67\59\48\43\35\28\22\18\12\8\4\2\0\0\0\1\2\5\9\13\18\23\30\38\44\54\57\68\75\86\94\101\113\126\131\145\161\159\172\184\185\182\182\159\160\156\131\135\122\113\99\90\75\73\57\50\46\35\32\25\20\14\9\5\3\1\0\0\1\3\6\10\14\21\26\34\39\47\53\59\76\83\88\96\112\128\134\143\148\159\177\190\201\189\193\190\168\154\147\145\133\117\105\107\96\82\74\65\52\44\40\31\26\20\15\10\6\3\1\0\0\1\3\6\10\15\21\28\33\42\47\52\62\73\80\88\99\113\131\135\154\154\181\177\197\198\216\196\186\185\179\167\153\140\120\119\102\93\85\75\68\55\47\42\33\27\21\16\10\6\3\1\0\0\1\3\7\11\16\21\28\33\42\51\59\61\72\82\97\109\115\123\143\160\166\174\188\190\211\217\219\211\192\174\165\142\134\122\119\106\89\80\78\69\58\48\39\32\28\20\16\11\7\3\1\0\0\1\4\7\11\15\21\26\33\40\46\55\68\70\86\89\104\117\135\142\157\164\175\200\208\226\250\224\217\189\178\156\151\141\124\114\99\91\86\77\69\56\51\43\33\27\21\15\11\7\3\1\0\0\1\4\7\10\15\20\27\33\42\47\55\69\74\85\97\105\120\128\132\146\166\175\188\210\200\211\205\192\185\175\169\142\134\120\110\101\96\85\75\62\57\50\43\35\28\20\15\11\7\3\1\0\0\1\3\6\11\15\21\27\33\41\45\58\65\72\88\93\97\107\132\132\140\167\169\192\190\196\209\212\195\186\172\157\144\141\132\121\107\97\83\73\60\52\46\38\34\28\20\16\11\6\3\1\0\0\1\3\6\9\14\20\26\30\39\46\57\62\75\76\89\104\113\123\124\151\152\173\186\188\178\181\183\188\176\167\159\138\139\129\106\102\87\82\75\64\56\45\41\33\24\18\15\10\6\3\1\0\0\1\3\5\10\13\19\25\30\37\45\53\59\65\73\92\102\112\114\132\140\140\154\160\172\183\181\172\167\170\153\157\135\125\110\107\96\83\74\65\61\50\46\39\30\24\19\14\10\6\3\1\0\0\0\2\5\9\12\18\23\30\35\43\52\55\65\78\80\96\97\106\119\124\144\155\150\153\159\165\156\170\164\138\141\130\114\116\99\91\86\75\68\60\50\42\33\30\22\18\13\8\5\2\0\0\0\0\2\4\7\12\16\22\29\34\39\50\56\64\67\77\89\103\105\118\127\129\134\137\140\141\157\145\150\148\141\137\124\108\107\96\89\81\68\66\56\49\38\35\27\21\16\11\8\4\2\0\0\0\0\1\3\6\10\14\18\24\30\39\47\52\63\66\77\81\95\99\108\116\117\128\137\130\140\147\132\141\132\123\116\114\100\103\87\80\75\64\60\48\42\40\31\24\21\15\10\6\3\1\0\0\0\0\1\2\5\9\13\16\24\28\32\40\47\57\60\65\76\83\92\98\103\110\124\120\124\135\124\129\127\116\110\118\111\104\93\82\75\65\63\52\50\39\35\28\22\18\12\9\5\3\1\0\0\0\0\0\2\4\7\10\15\20\26\33\37\42\53\55\61\69\78\88\94\99\103\107\109\115\119\114\109\119\111\110\107\96\87\80\73\72\62\54\49\44\35\30\27\21\16\11\8\4\2\0\0\0\0\0\0\1\3\6\9\14\18\21\27\32\39\43\52\58\64\74\78\79\85\94\96\97\98\111\105\109\97\104\102\96\88\82\81\72\65\61\53\46\37\34\27\23\18\12\9\6\3\1\0\0\0\0\0\0\0\2\4\7\12\16\19\25\28\35\39\47\50\54\63\67\75\84\81\88\91\87\97\96\94\89\89\90\85\82\70\71\61\55\52\48\40\35\31\25\18\16\11\7\4\2\0\0\0\0\0\0\0\0\1\3\6\8\13\17\21\26\32\38\41\47\53\54\61\70\75\79\79\85\82\79\89\80\79\82\77\70\69\68\59\56\52\49\43\36\31\25\21\17\12\8\5\3\1\0\0\0\0\0\0\0\0\0\2\4\6\10\14\18\22\28\31\37\42\42\49\56\57\60\70\67\67\73\78\78\75\77\70\69\68\67\62\51\52\48\40\37\31\25\22\17\14\10\7\4\2\0\0\0\0\0\0\0\0\0\0\1\2\5\8\11\14\18\21\27\32\34\37\46\49\54\55\61\59\60\68\68\69\65\62\63\64\58\57\51\49\43\41\37\30\28\21\18\15\11\8\5\2\1\0\0\0\0\0\0\0\0\0\0\0\1\3\5\8\11\15\19\22\26\28\34\38\42\43\49\51\52\57\58\59\53\54\59\52\54\47\49\47\42\39\35\31\26\21\18\15\11\8\5\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\5\8\11\15\16\20\24\28\31\36\36\38\44\47\45\50\48\49\51\49\49\44\45\40\38\35\33\29\23\21\18\14\12\8\6\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\3\5\8\10\14\17\20\22\25\27\30\31\33\38\38\39\38\43\40\41\40\39\37\32\33\28\26\22\18\16\13\11\7\6\3\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\5\8\9\13\16\19\20\23\25\28\29\29\31\32\32\32\32\33\33\29\29\25\25\24\20\19\15\12\10\7\5\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\5\7\8\11\13\15\17\19\21\23\26\27\26\25\26\27\25\27\25\22\21\19\17\15\14\10\8\6\4\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\4\6\8\9\11\12\15\15\17\20\20\21\20\20\21\20\20\18\17\15\15\13\12\9\7\5\4\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\6\7\9\10\11\12\13\15\14\15\16\15\15\14\13\12\12\10\9\7\6\5\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\6\6\8\9\10\10\10\10\11\11\11\10\9\9\8\7\5\4\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\3\4\5\6\6\7\6\7\6\7\6\6\5\4\3\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\2\3\3\3\3\3\3\3\3\2\2\2\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\1\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local corona="\53\0\53\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\3\3\4\1\3\2\3\0\2\1\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\3\5\8\6\4\1\7\5\7\1\3\3\3\1\1\2\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\9\9\2\3\5\7\4\1\11\8\11\1\4\7\5\2\1\4\3\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\6\3\5\5\12\2\8\6\14\5\2\13\12\15\4\11\23\15\16\6\14\5\5\0\3\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\4\3\2\2\8\15\12\11\10\32\9\3\15\17\20\15\36\64\25\18\16\24\21\13\7\3\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\11\17\29\11\27\23\33\20\37\73\24\7\17\23\30\39\38\40\7\4\20\14\16\2\11\9\22\4\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\1\5\8\5\13\9\6\4\15\31\8\14\46\73\23\18\31\48\49\25\26\13\13\55\44\27\24\21\16\4\1\3\5\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\11\4\5\12\40\42\40\23\78\78\32\30\27\56\86\22\42\76\45\35\32\84\43\31\33\5\18\16\13\7\20\7\9\3\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\2\16\28\6\13\7\42\23\16\12\33\72\71\32\53\129\31\56\97\55\57\96\17\59\38\39\61\67\89\32\24\6\17\10\9\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\7\3\5\22\53\15\15\15\36\34\44\112\61\28\108\106\71\56\76\93\57\213\35\29\146\58\13\28\35\15\14\8\21\22\18\3\1\5\0\0\0\0\0\0\0\0\0\0\0\0\0\5\4\9\16\4\9\27\64\53\55\105\99\49\34\101\82\69\249\70\121\107\80\78\153\73\102\70\52\119\60\38\11\11\29\45\30\4\2\23\4\3\0\0\0\0\0\0\0\0\0\0\0\1\6\16\8\29\16\6\14\33\45\35\29\101\57\88\94\165\114\138\114\207\153\98\232\123\148\161\178\40\63\193\77\49\64\80\45\7\4\31\13\6\14\0\0\0\0\0\0\0\0\0\0\1\5\1\16\13\15\64\11\9\22\47\41\57\52\145\159\106\240\125\163\255\225\226\155\222\255\119\197\110\186\96\57\119\117\121\65\14\8\26\45\13\8\2\1\1\0\0\0\0\0\0\0\0\2\3\7\3\12\31\52\48\16\15\37\77\61\83\255\144\195\209\241\255\255\175\240\168\229\183\255\255\125\255\125\79\84\149\93\35\17\27\33\55\5\15\6\7\1\0\0\0\0\0\0\0\1\13\5\12\7\25\6\45\65\40\37\29\62\138\107\226\255\255\255\255\231\255\167\240\181\255\255\255\243\255\255\124\100\173\136\84\68\41\33\43\14\6\28\5\16\6\1\0\0\0\0\0\0\1\10\7\43\13\41\23\28\36\70\65\101\61\112\255\255\186\255\243\255\250\255\174\240\255\255\170\235\167\255\249\180\255\206\150\211\143\79\19\20\34\11\33\21\13\4\1\0\0\0\0\0\0\3\8\3\31\16\85\24\68\46\26\106\185\255\152\199\255\199\255\255\255\241\213\255\240\253\226\255\255\232\232\255\255\255\182\199\132\173\67\42\25\46\42\36\8\5\10\1\0\0\0\0\0\1\7\2\2\41\8\40\29\147\46\57\141\121\200\255\255\199\255\206\249\243\253\255\236\240\212\183\255\167\247\201\255\255\176\231\177\87\53\105\59\76\80\15\29\13\2\11\1\1\0\0\0\0\2\16\14\7\32\5\17\35\33\58\245\98\136\155\255\233\238\199\255\190\212\234\226\202\240\255\255\255\221\255\255\255\173\255\255\255\224\100\136\144\28\74\11\35\6\8\32\6\2\0\0\0\0\5\13\9\13\49\46\21\70\20\164\62\147\255\229\234\228\255\183\199\199\255\243\241\255\240\229\255\167\232\237\255\186\255\183\225\209\255\203\71\68\38\21\22\89\19\14\26\6\2\0\0\0\0\5\8\10\19\33\47\33\64\118\62\119\102\182\255\255\255\228\255\255\199\255\255\255\255\240\255\235\255\180\255\255\255\204\199\255\229\255\100\92\64\154\44\65\38\16\22\30\5\1\0\0\0\2\8\5\2\3\7\48\31\65\99\105\124\255\208\182\255\255\255\212\228\255\199\206\243\255\240\183\167\201\255\231\183\255\255\200\233\255\211\241\127\160\57\83\70\9\5\6\18\5\2\1\0\0\4\11\10\7\12\24\43\75\28\29\56\182\219\255\237\255\208\169\185\255\234\255\199\255\241\240\255\232\255\255\225\255\199\206\211\244\255\225\255\97\49\59\60\20\30\25\27\28\12\4\1\0\0\8\16\17\16\17\22\29\41\95\146\92\126\234\255\168\179\224\255\239\208\255\255\228\199\243\240\167\255\183\255\233\211\243\225\255\169\255\191\227\194\166\66\46\36\32\40\48\36\20\10\4\0\0\4\7\9\10\11\14\20\29\44\70\122\249\255\255\255\237\242\255\216\255\179\255\208\255\199\240\255\255\211\225\169\191\255\226\230\255\255\255\255\198\117\74\62\64\64\53\36\21\10\4\1\0\0\4\8\14\21\29\39\51\66\86\112\150\204\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\204\150\112\86\66\51\39\29\21\14\8\4\0\0\1\4\10\21\36\53\64\64\62\74\117\198\255\255\255\255\230\226\255\191\169\225\211\255\255\240\199\255\208\255\179\255\216\255\242\237\255\255\255\249\122\70\44\29\20\14\11\10\9\7\4\0\0\4\10\20\36\48\40\32\36\46\66\166\194\227\191\255\169\255\225\243\211\233\255\183\255\167\240\243\199\228\255\255\208\239\255\224\179\168\255\234\126\92\146\95\41\29\22\17\16\17\16\8\0\0\1\4\12\28\27\25\30\20\60\59\49\97\255\225\255\244\211\206\199\255\225\255\255\232\255\240\241\255\199\255\234\255\185\169\208\255\237\255\219\182\56\29\28\75\43\24\12\7\10\11\4\0\0\1\2\5\18\6\5\9\70\83\57\160\127\241\211\255\233\200\255\255\183\231\255\201\167\183\240\255\243\206\199\255\228\212\255\255\255\182\208\255\124\105\99\65\31\48\7\3\2\5\8\2\0\0\0\1\5\30\22\16\38\65\44\154\64\92\100\255\229\255\199\204\255\255\255\180\255\235\255\240\255\255\255\255\199\255\255\228\255\255\255\182\102\119\62\118\64\33\47\33\19\10\8\5\0\0\0\0\2\6\26\14\19\89\22\21\38\68\71\203\255\209\225\183\255\186\255\237\232\167\255\229\240\255\241\243\255\199\199\183\255\228\234\229\255\147\62\164\20\70\21\46\49\13\9\13\5\0\0\0\0\2\6\32\8\6\35\11\74\28\144\136\100\224\255\255\255\173\255\255\255\221\255\255\255\240\202\226\234\212\190\255\199\238\233\255\155\136\98\245\58\33\35\17\5\32\7\14\16\2\0\0\0\0\1\1\11\2\13\29\15\80\76\59\105\53\87\177\231\176\255\255\201\247\167\255\183\212\240\236\255\253\243\249\206\255\199\255\255\200\121\141\57\46\147\29\40\8\41\2\2\7\1\0\0\0\0\0\1\10\5\8\36\42\46\25\42\67\173\132\199\182\255\255\255\232\232\255\255\226\253\240\255\213\241\255\255\255\199\255\199\152\255\185\106\26\46\68\24\85\16\31\3\8\3\0\0\0\0\0\0\1\4\13\21\33\11\34\20\19\79\143\211\150\206\255\180\249\255\167\235\170\255\255\240\174\255\250\255\243\255\186\255\255\112\61\101\65\70\36\28\23\41\13\43\7\10\1\0\0\0\0\0\0\1\6\16\5\28\6\14\43\33\41\68\84\136\173\100\124\255\255\243\255\255\255\181\240\167\255\231\255\255\255\255\226\107\138\62\29\37\40\65\45\6\25\7\12\5\13\1\0\0\0\0\0\0\0\1\7\6\15\5\55\33\27\17\35\93\149\84\79\125\255\125\255\255\183\229\168\240\175\255\255\241\209\195\144\255\83\61\77\37\15\16\48\52\31\12\3\7\3\2\0\0\0\0\0\0\0\0\1\1\2\8\13\45\26\8\14\65\121\117\119\57\96\186\110\197\119\255\222\155\226\225\255\163\125\240\106\159\145\52\57\41\47\22\9\11\64\15\13\16\1\5\1\0\0\0\0\0\0\0\0\0\0\14\6\13\31\4\7\45\80\64\49\77\193\63\40\178\161\148\123\232\98\153\207\114\138\114\165\94\88\57\101\29\35\45\33\14\6\16\29\8\16\6\1\0\0\0\0\0\0\0\0\0\0\0\3\4\23\2\4\30\45\29\11\11\38\60\119\52\70\102\73\153\78\80\107\121\70\249\69\82\101\34\49\99\105\55\53\64\27\9\4\16\9\4\5\0\0\0\0\0\0\0\0\0\0\0\0\0\5\1\3\18\22\21\8\14\15\35\28\13\58\146\29\35\213\57\93\76\56\71\106\108\28\61\112\44\34\36\15\15\15\53\22\5\3\7\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\9\10\17\6\24\32\89\67\61\39\38\59\17\96\57\55\97\56\31\129\53\32\71\72\33\12\16\23\42\7\13\6\28\16\2\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\3\9\7\20\7\13\16\18\5\33\31\43\84\32\35\45\76\42\22\86\56\27\30\32\78\78\23\40\42\40\12\5\4\11\7\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\5\3\1\4\16\21\24\27\44\55\13\13\26\25\49\48\31\18\23\73\46\14\8\31\15\4\6\9\13\5\8\5\1\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\4\22\9\11\2\16\14\20\4\7\40\38\39\30\23\17\7\24\73\37\20\33\23\27\11\29\17\11\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\3\7\13\21\24\16\18\25\64\36\15\20\17\15\3\9\32\10\11\12\15\8\2\2\3\4\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\3\0\5\5\14\6\16\15\23\11\4\15\12\13\2\5\14\6\8\2\12\5\5\3\6\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\3\3\4\1\2\5\7\4\1\11\8\11\1\4\7\5\3\2\9\9\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\2\1\1\3\3\3\1\7\5\7\1\4\6\8\5\3\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\1\2\0\3\2\3\1\4\3\3\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local brightRim="\29\0\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\38\104\152\181\191\181\152\104\38\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\85\191\255\255\255\255\255\255\255\255\255\191\85\0\0\0\0\0\0\0\0\0\0\0\0\0\0\38\181\255\255\255\255\255\255\255\255\255\255\255\255\255\181\38\0\0\0\0\0\0\0\0\0\0\0\76\241\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\241\76\0\0\0\0\0\0\0\0\0\76\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\76\0\0\0\0\0\0\0\38\241\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\241\38\0\0\0\0\0\0\181\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\181\0\0\0\0\0\85\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\85\0\0\0\0\191\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\191\0\0\0\38\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\38\0\0\104\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\104\0\0\152\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\152\0\0\181\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\181\0\0\191\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\191\0\0\181\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\181\0\0\152\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\152\0\0\104\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\104\0\0\38\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\38\0\0\0\191\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\191\0\0\0\0\85\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\85\0\0\0\0\0\181\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\181\0\0\0\0\0\0\38\241\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\241\38\0\0\0\0\0\0\0\76\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\76\0\0\0\0\0\0\0\0\0\76\241\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\241\76\0\0\0\0\0\0\0\0\0\0\0\38\181\255\255\255\255\255\255\255\255\255\255\255\255\255\181\38\0\0\0\0\0\0\0\0\0\0\0\0\0\0\85\191\255\255\255\255\255\255\255\255\255\191\85\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\38\104\152\181\191\181\152\104\38\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local newMoon="\29\0\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\66\118\150\161\150\118\66\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\26\139\236\255\255\255\255\255\255\255\236\139\26\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\108\247\255\255\255\255\255\255\255\255\255\255\255\247\108\0\0\0\0\0\0\0\0\0\0\0\0\0\150\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\150\0\0\0\0\0\0\0\0\0\0\0\150\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\150\0\0\0\0\0\0\0\0\0\108\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\108\0\0\0\0\0\0\0\26\247\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\247\26\0\0\0\0\0\0\139\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\139\0\0\0\0\0\0\236\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\236\0\0\0\0\0\66\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\66\0\0\0\0\118\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\118\0\0\0\0\150\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\150\0\0\0\0\161\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\161\0\0\0\0\150\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\150\0\0\0\0\118\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\118\0\0\0\0\66\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\66\0\0\0\0\0\236\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\236\0\0\0\0\0\0\139\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\139\0\0\0\0\0\0\26\247\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\247\26\0\0\0\0\0\0\0\108\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\108\0\0\0\0\0\0\0\0\0\150\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\150\0\0\0\0\0\0\0\0\0\0\0\150\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\150\0\0\0\0\0\0\0\0\0\0\0\0\0\108\247\255\255\255\255\255\255\255\255\255\255\255\247\108\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\26\139\236\255\255\255\255\255\255\255\236\139\26\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\66\118\150\161\150\118\66\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local flare="\29\0\29\0\2\2\2\3\3\4\4\5\5\6\6\7\7\8\24\8\7\7\6\6\5\5\4\4\3\3\2\2\2\2\2\3\3\4\5\5\6\7\7\8\8\9\10\43\10\9\8\8\7\7\6\5\5\4\3\3\2\2\2\3\3\4\5\6\6\7\8\9\10\11\11\14\63\14\11\11\10\9\8\7\6\6\5\4\3\3\2\3\3\4\5\6\7\8\9\10\11\13\14\14\18\83\18\14\14\13\11\10\9\8\7\6\5\4\3\3\3\4\5\6\7\8\10\11\13\14\16\17\18\22\104\22\18\17\16\14\13\11\10\8\7\6\5\4\3\4\5\6\7\8\10\12\14\16\18\20\22\24\29\127\29\24\22\20\18\16\14\12\10\8\7\6\5\4\4\5\6\8\10\12\14\16\19\22\25\28\30\36\151\36\30\28\25\22\19\16\14\12\10\8\6\5\4\5\6\7\9\11\14\16\20\23\27\31\35\38\46\177\46\38\35\31\27\23\20\16\14\11\9\7\6\5\5\7\8\10\13\16\19\23\28\33\39\44\49\57\205\57\49\44\39\33\28\23\19\16\13\10\8\7\5\6\7\9\11\14\18\22\27\33\40\47\55\61\72\237\72\61\55\47\40\33\27\22\18\14\11\9\7\6\6\8\10\13\16\20\25\31\39\47\57\67\77\91\255\91\77\67\57\47\39\31\25\20\16\13\10\8\6\7\8\11\14\17\22\28\35\44\55\67\81\96\115\255\115\96\81\67\55\44\35\28\22\17\14\11\8\7\7\9\11\14\18\24\30\38\49\61\77\96\116\143\255\143\116\96\77\61\49\38\30\24\18\14\11\9\7\8\10\14\18\22\29\36\46\57\72\91\115\143\174\255\174\143\115\91\72\57\46\36\29\22\18\14\10\8\24\43\63\83\104\127\151\177\205\237\255\255\255\255\255\255\255\255\255\237\205\177\151\127\104\83\63\43\24\8\10\14\18\22\29\36\46\57\72\91\115\143\174\255\174\143\115\91\72\57\46\36\29\22\18\14\10\8\7\9\11\14\18\24\30\38\49\61\77\96\116\143\255\143\116\96\77\61\49\38\30\24\18\14\11\9\7\7\8\11\14\17\22\28\35\44\55\67\81\96\115\255\115\96\81\67\55\44\35\28\22\17\14\11\8\7\6\8\10\13\16\20\25\31\39\47\57\67\77\91\255\91\77\67\57\47\39\31\25\20\16\13\10\8\6\6\7\9\11\14\18\22\27\33\40\47\55\61\72\237\72\61\55\47\40\33\27\22\18\14\11\9\7\6\5\7\8\10\13\16\19\23\28\33\39\44\49\57\205\57\49\44\39\33\28\23\19\16\13\10\8\7\5\5\6\7\9\11\14\16\20\23\27\31\35\38\46\177\46\38\35\31\27\23\20\16\14\11\9\7\6\5\4\5\6\8\10\12\14\16\19\22\25\28\30\36\151\36\30\28\25\22\19\16\14\12\10\8\6\5\4\4\5\6\7\8\10\12\14\16\18\20\22\24\29\127\29\24\22\20\18\16\14\12\10\8\7\6\5\4\3\4\5\6\7\8\10\11\13\14\16\17\18\22\104\22\18\17\16\14\13\11\10\8\7\6\5\4\3\3\3\4\5\6\7\8\9\10\11\13\14\14\18\83\18\14\14\13\11\10\9\8\7\6\5\4\3\3\2\3\3\4\5\6\6\7\8\9\10\11\11\14\63\14\11\11\10\9\8\7\6\6\5\4\3\3\2\2\2\3\3\4\5\5\6\7\7\8\8\9\10\43\10\9\8\8\7\7\6\5\5\4\3\3\2\2\2\2\2\3\3\4\4\5\5\6\6\7\7\8\24\8\7\7\6\6\5\5\4\4\3\3\2\2\2"
local sol="\29\0\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\69\120\151\161\151\120\69\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\49\160\254\255\255\255\255\255\255\255\254\160\49\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\149\255\255\255\255\255\255\255\255\255\255\255\255\255\149\0\0\0\0\0\0\0\0\0\0\0\0\39\209\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\209\39\0\0\0\0\0\0\0\0\0\38\229\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\229\38\0\0\0\0\0\0\0\0\207\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\207\0\0\0\0\0\0\0\145\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\145\0\0\0\0\0\47\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\47\0\0\0\0\153\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\153\0\0\0\0\241\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\254\241\0\0\0\65\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\252\65\0\0\112\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\112\0\0\140\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\249\140\0\0\148\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\247\148\0\0\138\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\246\138\0\0\109\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\244\109\0\0\63\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\242\63\0\0\0\229\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\241\229\0\0\0\0\143\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\239\143\0\0\0\0\44\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\238\44\0\0\0\0\0\132\236\236\236\236\236\236\236\236\236\236\236\236\236\236\236\236\236\236\236\236\236\132\0\0\0\0\0\0\0\186\234\234\234\234\234\234\234\234\234\234\234\234\234\234\234\234\234\234\234\186\0\0\0\0\0\0\0\0\34\203\233\233\233\233\233\233\233\233\233\233\233\233\233\233\233\233\233\203\34\0\0\0\0\0\0\0\0\0\34\183\231\231\231\231\231\231\231\231\231\231\231\231\231\231\231\183\34\0\0\0\0\0\0\0\0\0\0\0\0\129\229\229\229\229\229\229\229\229\229\229\229\229\229\129\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\42\137\216\228\228\228\228\228\228\228\216\137\42\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\58\101\127\136\127\101\58\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local luna="\23\0\23\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\102\70\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\128\247\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\102\255\202\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\27\246\255\180\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\141\255\255\183\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\233\255\255\209\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\52\255\255\255\255\12\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\89\255\255\255\255\90\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\102\255\255\255\255\190\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\89\255\255\255\255\255\92\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\52\255\255\255\255\255\240\42\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\233\255\255\255\255\255\216\42\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\141\255\255\255\255\255\255\240\92\0\0\0\0\0\0\0\0\0\0\0\0\0\0\27\246\255\255\255\255\255\255\255\190\90\12\0\0\0\0\0\70\18\0\0\0\0\0\102\255\255\255\255\255\255\255\255\255\255\209\183\180\202\247\102\0\0\0\0\0\0\0\128\255\255\255\255\255\255\255\255\255\255\255\255\255\128\0\0\0\0\0\0\0\0\0\102\246\255\255\255\255\255\255\255\255\255\246\102\0\0\0\0\0\0\0\0\0\0\0\27\141\233\255\255\255\255\255\233\141\27\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\52\89\102\89\52\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local guideStar="\9\0\9\0\0\0\0\0\26\0\0\0\0\0\0\0\4\57\4\0\0\0\0\0\0\22\107\22\0\0\0\0\4\22\61\197\61\22\4\0\26\57\107\197\255\197\107\57\26\0\4\22\61\197\61\22\4\0\0\0\0\22\107\22\0\0\0\0\0\0\4\57\4\0\0\0\0\0\0\0\26\0\0\0\0"
local pin={"\7\0\7\0\0\1\1\2\1\1\0\1\2\3\4\3\2\1\1\3\7\24\7\3\1\2\4\24\158\24\4\2\1\3\7\24\7\3\1\1\2\3\4\3\2\1\0\1\1\2\1\1\0","\7\0\7\0\0\1\2\2\2\1\0\1\2\4\5\4\2\1\2\4\10\34\10\4\2\2\5\34\190\34\5\2\2\4\10\34\10\4\2\1\2\4\5\4\2\1\0\1\2\2\2\1\0","\7\0\7\0\1\1\2\2\2\1\1\1\3\5\6\5\3\1\2\5\17\54\17\5\2\2\6\54\230\54\6\2\2\5\17\54\17\5\2\1\3\5\6\5\3\1\1\1\2\2\2\1\1","\7\0\7\0\1\1\2\8\2\1\1\1\3\6\20\6\3\1\2\6\34\108\34\6\2\8\20\108\255\108\20\8\2\6\34\108\34\6\2\1\3\6\20\6\3\1\1\1\2\8\2\1\1","\7\0\7\0\1\1\2\20\2\1\1\1\4\9\50\9\4\1\2\9\56\174\56\9\2\20\50\174\255\174\50\20\2\9\56\174\56\9\2\1\4\9\50\9\4\1\1\1\2\20\2\1\1","\7\0\7\0\1\1\3\36\3\1\1\1\4\14\89\14\4\1\3\14\73\240\73\14\3\36\89\240\255\240\89\36\3\14\73\240\73\14\3\1\4\14\89\14\4\1\1\1\3\36\3\1\1"}
local mist="\31\0\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\2\2\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\2\2\3\3\5\5\3\2\2\2\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\4\4\8\5\6\12\10\8\7\7\6\6\5\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\5\9\15\14\19\22\25\16\19\16\11\6\7\2\1\1\0\0\0\0\0\0\0\0\0\0\0\1\4\6\11\8\11\16\16\29\23\16\21\19\11\12\8\6\7\5\4\1\0\0\0\0\0\0\0\0\0\1\3\6\13\17\16\16\19\18\29\22\15\19\24\25\13\15\16\13\8\7\7\2\0\0\0\0\0\0\0\1\4\4\8\10\11\14\21\18\18\21\27\19\22\29\28\23\29\21\27\11\9\9\4\1\0\0\0\0\0\0\3\3\7\9\14\10\12\14\12\23\16\24\24\31\24\37\33\32\38\32\14\12\8\6\3\0\0\0\0\0\1\5\8\10\11\19\16\21\19\13\21\14\16\19\17\32\35\27\43\40\27\33\21\14\8\5\2\0\0\0\0\3\7\13\18\23\13\28\21\17\20\15\19\18\22\20\26\23\35\35\29\28\37\27\15\11\9\3\0\0\0\1\5\11\18\22\30\38\39\25\33\24\25\13\19\12\23\24\19\35\39\24\44\21\32\24\15\6\4\1\0\0\1\4\10\18\16\30\33\33\30\47\37\51\27\26\23\20\21\23\23\28\28\34\32\22\27\11\10\7\1\0\0\1\5\7\13\25\20\44\35\47\68\54\35\46\27\31\24\14\18\24\14\21\34\34\21\19\14\13\9\2\0\0\1\5\8\8\28\23\33\35\57\56\80\76\41\43\42\37\15\25\10\11\21\14\25\15\21\22\11\8\3\0\0\2\3\7\11\22\27\37\60\55\60\73\63\48\47\31\36\27\23\21\27\15\25\20\16\20\9\8\4\2\0\0\2\4\8\15\25\37\24\47\64\58\40\66\43\70\36\58\39\44\28\39\26\21\26\23\20\13\7\3\1\0\0\2\5\9\13\21\21\33\47\34\42\57\32\45\66\70\78\60\81\61\66\35\48\27\17\20\9\6\3\1\0\0\1\6\5\13\16\17\29\25\38\35\44\53\56\48\99\58\81\62\42\67\52\38\17\12\8\6\6\2\1\0\0\1\1\4\6\8\11\14\32\42\54\48\65\46\50\53\86\74\47\46\41\38\18\24\10\8\11\6\4\1\0\0\0\1\3\5\10\9\23\30\23\35\45\45\41\57\51\42\25\40\40\32\29\29\24\22\20\11\7\3\0\0\0\0\1\4\5\10\14\20\14\14\16\21\25\18\20\36\25\39\28\22\47\38\34\29\12\10\10\4\1\0\0\0\0\0\3\7\9\13\11\11\9\12\12\7\9\20\21\21\40\46\49\37\36\19\24\12\7\6\2\0\0\0\0\0\0\1\3\5\9\7\7\6\8\7\9\9\19\19\20\22\29\41\23\28\18\20\11\4\3\1\0\0\0\0\0\0\0\2\4\4\9\7\8\8\6\6\7\8\14\18\17\28\22\26\20\15\15\7\3\1\0\0\0\0\0\0\0\0\0\2\4\7\5\6\6\8\5\7\8\13\14\10\14\9\16\8\10\7\3\1\0\0\0\0\0\0\0\0\0\0\0\2\2\4\6\4\7\4\6\4\6\9\10\11\6\6\6\7\2\2\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\4\4\4\3\4\5\4\4\5\6\3\5\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\2\2\2\2\2\3\3\3\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\2\2\2\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local curtain="\13\0\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\13\21\24\21\13\2\0\0\0\0\0\6\24\42\55\60\55\42\24\6\0\0\0\2\24\50\76\95\102\95\76\50\24\2\0\0\13\42\76\110\138\149\138\110\76\42\13\0\0\21\55\95\138\179\200\179\138\95\55\21\0\0\24\60\102\149\200\255\200\149\102\60\24\0\0\21\55\95\138\179\200\179\138\95\55\21\0\0\13\42\76\110\138\149\138\110\76\42\13\0\0\2\24\50\76\95\102\95\76\50\24\2\0\0\0\6\24\42\55\60\55\42\24\6\0\0\0\0\0\2\13\21\24\21\13\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local beams={"\21\0\21\0\0\0\0\0\0\0\4\10\24\16\27\24\15\13\5\0\0\0\0\0\0\0\0\0\0\1\13\19\24\50\31\51\47\32\33\21\9\2\0\0\0\0\0\0\0\3\7\27\33\38\75\46\74\68\48\51\36\18\12\2\0\0\0\0\0\0\7\12\40\45\51\99\60\97\90\63\69\50\27\20\6\0\0\0\0\0\0\11\16\52\57\63\123\74\119\110\78\86\63\35\27\9\0\0\0\0\0\0\15\20\63\69\75\146\87\141\131\93\102\75\42\34\12\0\0\0\0\0\0\18\24\73\79\87\167\101\162\151\106\118\86\49\40\15\0\0\0\0\0\0\20\27\81\88\97\188\114\184\170\120\131\96\55\45\17\0\0\0\0\0\0\22\29\88\95\105\206\126\205\189\131\143\104\59\48\18\0\0\0\0\0\0\23\30\92\100\111\220\137\226\205\140\151\109\62\51\19\0\0\0\0\0\0\24\31\93\102\113\226\143\247\214\144\154\111\63\52\19\0\0\0\0\0\0\23\30\92\100\111\220\137\226\205\140\151\109\62\51\19\0\0\0\0\0\0\22\29\88\95\105\206\126\205\189\131\143\104\59\48\18\0\0\0\0\0\0\20\27\81\88\97\188\114\184\170\120\131\96\55\45\17\0\0\0\0\0\0\18\24\73\79\87\167\101\162\151\106\118\86\49\40\15\0\0\0\0\0\0\15\20\63\69\75\146\87\141\131\93\102\75\42\34\12\0\0\0\0\0\0\11\16\52\57\63\123\74\119\110\78\86\63\35\27\9\0\0\0\0\0\0\7\12\40\45\51\99\60\97\90\63\69\50\27\20\6\0\0\0\0\0\0\3\7\27\33\38\75\46\74\68\48\51\36\18\12\2\0\0\0\0\0\0\0\1\13\19\24\50\31\51\47\32\33\21\9\2\0\0\0\0\0\0\0\0\0\0\4\10\24\16\27\24\15\13\5\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\4\17\20\17\23\17\10\7\2\0\0\0\0\0\0\0\0\0\0\3\21\19\38\44\37\37\43\18\20\9\1\0\0\0\0\0\0\0\0\7\16\39\44\46\72\61\46\70\31\31\19\6\0\0\0\0\0\0\0\5\19\28\46\77\49\97\86\63\85\57\37\32\13\1\0\0\0\0\0\1\9\31\39\49\102\65\109\113\89\86\95\41\46\23\4\0\0\0\0\0\5\10\39\49\58\107\102\102\145\118\87\128\54\56\35\11\0\0\0\0\0\5\11\38\59\69\98\148\92\173\146\103\137\87\58\48\20\1\0\0\0\0\4\15\30\69\77\90\175\106\178\177\134\127\132\56\61\30\5\0\0\0\0\1\17\22\72\83\92\169\153\157\214\167\118\164\66\68\40\12\0\0\0\0\0\14\21\63\89\100\142\208\133\245\194\128\165\96\64\50\20\1\0\0\0\0\7\24\45\94\102\119\229\138\247\216\150\139\134\56\59\28\4\0\0\0\0\1\23\30\90\100\110\201\173\181\226\166\115\153\59\60\34\9\0\0\0\0\0\17\24\72\98\106\151\205\127\217\167\108\140\77\52\38\14\0\0\0\0\0\9\25\48\94\99\111\202\111\183\162\114\108\99\41\41\17\2\0\0\0\0\2\23\29\83\88\92\163\127\131\157\116\81\105\38\37\18\4\0\0\0\0\0\16\21\61\78\82\113\142\87\143\108\69\88\44\28\17\4\0\0\0\0\0\7\19\37\69\70\77\133\70\114\97\66\61\50\18\13\2\0\0\0\0\0\1\15\19\55\56\58\100\72\75\85\59\39\43\12\5\0\0\0\0\0\0\0\8\11\35\43\45\62\72\44\66\46\25\25\6\0\0\0\0\0\0\0\0\2\7\16\30\31\34\55\27\40\28\14\4\0\0\0\0\0\0\0\0\0\0\2\4\14\16\16\26\16\13\7\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\4\15\11\12\12\7\2\0\0\0\0\0\0\0\0\0\0\0\0\6\17\21\30\41\20\26\20\10\2\0\0\0\0\0\0\0\0\0\0\6\24\42\45\39\60\55\29\37\25\10\1\0\0\0\0\0\0\0\0\10\29\27\62\71\66\57\91\58\41\44\26\8\0\0\0\0\0\0\0\3\17\48\53\52\99\95\82\81\113\55\53\46\24\5\0\0\0\0\0\0\12\25\41\87\65\89\131\117\91\113\119\53\63\43\19\2\0\0\0\0\2\20\32\44\75\119\75\135\154\134\101\146\108\57\64\38\14\0\0\0\0\3\19\41\52\63\118\135\95\181\172\143\116\165\86\63\58\30\8\0\0\0\5\11\40\58\70\85\164\135\133\217\186\141\136\159\66\65\48\22\4\0\0\3\12\21\62\74\86\116\202\129\188\238\189\128\152\130\55\60\36\13\1\0\0\10\17\38\80\88\99\159\216\132\247\225\169\114\153\92\49\48\24\7\0\0\1\17\21\60\92\101\111\202\197\143\234\188\136\106\134\59\44\33\14\2\0\0\6\23\28\81\97\107\125\221\151\152\202\153\103\101\100\37\34\19\5\0\0\0\13\25\40\93\98\105\139\204\110\156\162\120\77\91\63\24\20\6\0\0\0\0\19\24\55\95\95\97\149\161\89\146\123\88\58\69\31\13\3\0\0\0\0\4\23\25\67\87\87\88\145\112\82\119\87\57\42\38\9\0\0\0\0\0\0\9\23\28\71\74\74\81\125\70\75\83\55\30\21\5\0\0\0\0\0\0\0\13\19\33\64\60\58\74\90\43\58\46\24\7\0\0\0\0\0\0\0\0\1\14\15\35\49\45\42\59\50\24\28\10\0\0\0\0\0\0\0\0\0\0\3\11\12\30\32\29\25\33\15\4\0\0\0\0\0\0\0\0\0\0\0\0\3\6\8\17\14\10\5\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\3\6\5\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\5\9\13\20\19\14\7\1\0\0\0\0\0\0\0\0\0\0\0\0\7\21\38\31\24\34\33\24\13\4\0\0\0\0\0\0\0\0\0\0\10\24\30\42\69\63\37\44\48\36\22\8\0\0\0\0\0\0\0\0\4\28\46\55\57\58\91\100\59\49\60\48\30\14\2\0\0\0\0\0\0\15\24\58\83\87\88\77\101\134\92\55\65\58\38\19\5\0\0\0\0\5\33\50\43\75\119\123\120\103\106\153\130\66\63\64\43\24\8\1\0\0\10\25\59\90\70\82\146\162\153\136\114\152\159\86\57\63\46\26\10\2\0\14\29\42\74\125\112\89\156\202\188\169\128\136\165\108\53\53\44\25\10\2\17\32\45\58\81\145\161\110\152\234\225\189\141\116\146\119\55\41\37\20\7\8\30\49\60\74\88\149\204\151\143\247\238\186\143\101\113\113\58\29\26\12\6\12\35\64\74\87\97\139\221\197\132\188\217\172\134\91\81\91\55\20\12\3\11\15\33\71\87\95\105\125\202\216\129\133\181\154\117\82\57\60\41\11\0\3\14\19\28\67\95\98\107\111\159\202\135\95\135\131\95\66\39\30\15\0\0\1\13\23\25\55\93\97\101\99\116\164\135\75\89\99\71\45\21\4\0\0\0\0\9\23\24\40\81\92\88\86\85\118\119\65\52\62\42\17\0\0\0\0\0\0\4\19\25\28\60\80\74\70\63\75\87\53\27\24\6\0\0\0\0\0\0\0\0\13\23\21\38\62\58\52\44\41\48\29\6\0\0\0\0\0\0\0\0\0\0\6\17\17\21\40\41\32\25\17\10\0\0\0\0\0\0\0\0\0\0\0\0\1\10\12\11\19\20\12\3\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\3\5\3\2\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\4\4\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\5\13\17\18\17\14\9\4\1\0\0\0\0\0\0\0\0\0\0\0\6\12\18\28\37\41\38\34\28\20\12\5\1\0\0\0\0\0\0\0\4\25\43\50\44\38\41\52\60\59\50\40\30\20\11\4\1\0\0\0\0\14\25\39\61\88\105\99\77\59\56\64\68\61\48\35\23\13\6\1\0\7\28\46\59\66\69\81\108\140\153\134\96\66\56\58\56\46\32\19\9\2\13\40\66\85\97\108\116\114\108\115\139\165\164\132\87\54\41\37\31\20\7\16\27\44\75\114\143\157\162\167\166\150\128\118\127\137\128\95\57\31\18\10\26\55\72\72\70\87\131\183\217\226\216\194\167\134\103\87\86\85\70\43\17\16\34\62\100\133\142\127\111\127\181\247\245\214\177\146\118\89\63\46\37\23\16\31\45\58\77\113\163\202\205\173\138\133\157\178\173\145\113\86\61\37\17\14\30\43\56\70\82\92\111\151\201\229\208\153\106\92\102\109\97\72\44\20\4\16\35\55\69\78\88\99\106\110\119\142\169\175\148\102\65\49\46\38\17\2\7\11\19\37\61\83\94\98\100\102\100\92\90\98\107\102\77\44\19\4\0\2\8\15\19\21\29\48\72\90\94\89\83\77\69\58\49\46\39\21\0\0\0\0\1\7\16\23\25\24\30\45\63\72\69\59\49\39\28\16\3\0\0\0\0\0\0\0\2\9\17\23\24\21\22\30\38\39\31\19\7\0\0\0\0\0\0\0\0\0\0\0\1\7\14\17\15\11\10\9\5\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\4\5\5\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\6\9\12\15\17\18\19\19\19\18\17\15\12\9\6\2\0\0\0\2\12\20\27\34\40\45\48\51\52\51\48\45\40\34\27\20\12\2\0\0\9\18\27\35\42\49\55\59\62\63\62\59\55\49\42\35\27\18\9\0\5\21\36\50\63\75\86\96\104\109\111\109\104\96\86\75\63\50\36\21\5\13\33\51\69\86\102\118\131\143\151\154\151\143\131\118\102\86\69\51\33\13\15\32\48\63\78\93\106\120\131\140\144\140\131\120\106\93\78\63\48\32\15\24\47\68\90\110\131\151\170\189\205\214\205\189\170\151\131\110\90\68\47\24\27\51\74\97\119\141\162\184\205\226\247\226\205\184\162\141\119\97\74\51\27\16\31\46\60\74\87\101\114\126\137\143\137\126\114\101\87\74\60\46\31\16\24\50\75\99\123\146\167\188\206\220\226\220\206\188\167\146\123\99\75\50\24\10\24\38\51\63\75\87\97\105\111\113\111\105\97\87\75\63\51\38\24\10\4\19\33\45\57\69\79\88\95\100\102\100\95\88\79\69\57\45\33\19\4\0\13\27\40\52\63\73\81\88\92\93\92\88\81\73\63\52\40\27\13\0\0\1\7\12\16\20\24\27\29\30\31\30\29\27\24\20\16\12\7\1\0\0\0\3\7\11\15\18\20\22\23\24\23\22\20\18\15\11\7\3\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\4\4\2\0\0\0\0\0\0\0\0\0\0\0\0\0\1\4\9\14\17\18\17\13\5\0\0\0\0\0\0\0\0\0\1\5\12\20\28\34\38\41\37\28\18\12\6\0\0\0\0\0\1\4\11\20\30\40\50\59\60\52\41\38\44\50\43\25\4\0\0\1\6\13\23\35\48\61\68\64\56\59\77\99\105\88\61\39\25\14\0\2\9\19\32\46\56\58\56\66\96\134\153\140\108\81\69\66\59\46\28\7\7\20\31\37\41\54\87\132\164\165\139\115\108\114\116\108\97\85\66\40\13\10\18\31\57\95\128\137\127\118\128\150\166\167\162\157\143\114\75\44\27\16\17\43\70\85\86\87\103\134\167\194\216\226\217\183\131\87\70\72\72\55\26\23\37\46\63\89\118\146\177\214\245\247\181\127\111\127\142\133\100\62\34\16\17\37\61\86\113\145\173\178\157\133\138\173\205\202\163\113\77\58\45\31\16\20\44\72\97\109\102\92\106\153\208\229\201\151\111\92\82\70\56\43\30\14\17\38\46\49\65\102\148\175\169\142\119\110\106\99\88\78\69\55\35\16\4\4\19\44\77\102\107\98\90\92\100\102\100\98\94\83\61\37\19\11\7\2\0\21\39\46\49\58\69\77\83\89\94\90\72\48\29\21\19\15\8\2\0\0\3\16\28\39\49\59\69\72\63\45\30\24\25\23\16\7\1\0\0\0\0\0\7\19\31\39\38\30\22\21\24\23\17\9\2\0\0\0\0\0\0\0\0\0\5\9\10\11\15\17\14\7\1\0\0\0\0\0\0\0\0\0\0\0\0\0\1\5\5\4\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\2\5\6\3\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\7\14\19\20\13\9\5\0\0\0\0\0\0\0\0\0\0\0\0\4\13\24\33\34\24\31\38\21\7\0\0\0\0\0\0\0\0\0\0\8\22\36\48\44\37\63\69\42\30\24\10\0\0\0\0\0\0\0\2\14\30\48\60\49\59\100\91\58\57\55\46\28\4\0\0\0\0\0\5\19\38\58\65\55\92\134\101\77\88\87\83\58\24\15\0\0\0\1\8\24\43\64\63\66\130\153\106\103\120\123\119\75\43\50\33\5\0\2\10\26\46\63\57\86\159\152\114\136\153\162\146\82\70\90\59\25\10\2\10\25\44\53\53\108\165\136\128\169\188\202\156\89\112\125\74\42\29\14\7\20\37\41\55\119\146\116\141\189\225\234\152\110\161\145\81\58\45\32\17\12\26\29\58\113\113\101\143\186\238\247\143\151\204\149\88\74\60\49\30\8\12\20\55\91\81\91\134\172\217\188\132\197\221\139\97\87\74\64\35\12\6\11\41\60\57\82\117\154\181\133\129\216\202\125\105\95\87\71\33\15\11\3\15\30\39\66\95\131\135\95\135\202\159\111\107\98\95\67\28\19\14\3\0\4\21\45\71\99\89\75\135\164\116\99\101\97\93\55\25\23\13\1\0\0\0\17\42\62\52\65\119\118\85\86\88\92\81\40\24\23\9\0\0\0\0\0\6\24\27\53\87\75\63\70\74\80\60\28\25\19\4\0\0\0\0\0\0\0\6\29\48\41\44\52\58\62\38\21\23\13\0\0\0\0\0\0\0\0\0\0\10\17\25\32\41\40\21\17\17\6\0\0\0\0\0\0\0\0\0\0\0\0\3\12\20\19\11\12\10\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\3\5\3\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\2\7\12\12\11\15\4\0\0\0\0\0\0\0\0\0\0\0\0\0\2\10\20\26\20\41\30\21\17\6\0\0\0\0\0\0\0\0\0\0\1\10\25\37\29\55\60\39\45\42\24\6\0\0\0\0\0\0\0\0\0\8\26\44\41\58\91\57\66\71\62\27\29\10\0\0\0\0\0\0\0\5\24\46\53\55\113\81\82\95\99\52\53\48\17\3\0\0\0\0\0\2\19\43\63\53\119\113\91\117\131\89\65\87\41\25\12\0\0\0\0\0\14\38\64\57\108\146\101\134\154\135\75\119\75\44\32\20\2\0\0\0\8\30\58\63\86\165\116\143\172\181\95\135\118\63\52\41\19\3\0\0\4\22\48\65\66\159\136\141\186\217\133\135\164\85\70\58\40\11\5\0\1\13\36\60\55\130\152\128\189\238\188\129\202\116\86\74\62\21\12\3\0\7\24\48\49\92\153\114\169\225\247\132\216\159\99\88\80\38\17\10\0\2\14\33\44\59\134\106\136\188\234\143\197\202\111\101\92\60\21\17\1\0\5\19\34\37\100\101\103\153\202\152\151\221\125\107\97\81\28\23\6\0\0\6\20\24\63\91\77\120\162\156\110\204\139\105\98\93\40\25\13\0\0\0\3\13\31\69\58\88\123\146\89\161\149\97\95\95\55\24\19\0\0\0\0\0\9\38\42\57\87\119\82\112\145\88\87\87\67\25\23\4\0\0\0\0\0\5\21\30\55\83\75\70\125\81\74\74\71\28\23\9\0\0\0\0\0\0\0\7\24\46\58\43\90\74\58\60\64\33\19\13\0\0\0\0\0\0\0\0\0\10\28\24\50\59\42\45\49\35\15\14\1\0\0\0\0\0\0\0\0\0\0\4\15\33\25\29\32\30\12\11\3\0\0\0\0\0\0\0\0\0\0\0\0\0\5\10\14\17\8\6\3\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\2\7\10\17\23\17\20\17\4\0\0\0\0\0\0\0\0\0\0\0\1\9\20\18\43\37\37\44\38\19\21\3\0\0\0\0\0\0\0\0\0\6\19\31\31\70\46\61\72\46\44\39\16\7\0\0\0\0\0\0\0\1\13\32\37\57\85\63\86\97\49\77\46\28\19\5\0\0\0\0\0\0\4\23\46\41\95\86\89\113\109\65\102\49\39\31\9\1\0\0\0\0\0\11\35\56\54\128\87\118\145\102\102\107\58\49\39\10\5\0\0\0\0\1\20\48\58\87\137\103\146\173\92\148\98\69\59\38\11\5\0\0\0\0\5\30\61\56\132\127\134\177\178\106\175\90\77\69\30\15\4\0\0\0\0\12\40\68\66\164\118\167\214\157\153\169\92\83\72\22\17\1\0\0\0\1\20\50\64\96\165\128\194\245\133\208\142\100\89\63\21\14\0\0\0\0\4\28\59\56\134\139\150\216\247\138\229\119\102\94\45\24\7\0\0\0\0\9\34\60\59\153\115\166\226\181\173\201\110\100\90\30\23\1\0\0\0\0\14\38\52\77\140\108\167\217\127\205\151\106\98\72\24\17\0\0\0\0\2\17\41\41\99\108\114\162\183\111\202\111\99\94\48\25\9\0\0\0\0\4\18\37\38\105\81\116\157\131\127\163\92\88\83\29\23\2\0\0\0\0\4\17\28\44\88\69\108\143\87\142\113\82\78\61\21\16\0\0\0\0\0\2\13\18\50\61\66\97\114\70\133\77\70\69\37\19\7\0\0\0\0\0\0\5\12\43\39\59\85\75\72\100\58\56\55\19\15\1\0\0\0\0\0\0\0\6\25\25\46\66\44\72\62\45\43\35\11\8\0\0\0\0\0\0\0\0\0\4\14\28\40\27\55\34\31\30\16\7\2\0\0\0\0\0\0\0\0\0\0\0\7\13\16\26\16\16\14\4\2\0\0\0\0\0\0"}
local ripples={"\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\61\61\61\61\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\84\84\84\84\84\84\84\84\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\161\161\161\161\161\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\224\224\224\224\224\224\224\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\150\150\150\150\150\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\153\153\153\153\153\0\0\0\125\125\125\125\125\125\125\125\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\84\84\84\84\84\0\0\0\0\0\0\0\178\178\178\178\178\178\178\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\150\150\150\150\150\150\0\0\0\0\0\0\0\0\0\0\0\107\107\107\107\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\64\64\64\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\10\28\47\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\25\55\36\17\3\29\55\0\0\0\0\0\0\0\0\0\0\0\0\0\0\6\5\31\57\83\59\97\146\47\0\0\0\0\0\0\0\0\0\0\0\33\59\83\57\101\150\121\72\22\0\0\0\0\0\0\0\0\0\0\0\0\45\29\3\0\54\18\0\0\0\18\65\111\9\0\0\0\0\0\0\0\0\0\0\0\49\119\5\0\69\115\139\93\46\0\0\0\0\0\0\0\0\0\55\124\193\186\117\47\0\86\43\6\85\0\0\0\0\0\0\0\0\129\199\181\111\42\0\0\0\12\91\170\249\182\0\0\4\0\0\0\0\0\88\37\0\0\0\19\97\176\255\176\97\19\29\68\107\43\33\0\0\0\0\0\0\0\104\182\249\170\91\12\32\71\110\102\63\68\75\49\0\0\0\0\0\0\0\160\85\6\0\54\113\99\60\21\73\47\21\0\0\0\0\0\0\0\0\0\47\94\0\0\15\18\29\4\0\0\0\0\2\0\0\0\0\4\51\98\145\113\66\14\33\88\144\158\60\0\6\53\99\87\0\0\0\0\0\110\62\15\38\93\148\154\99\44\10\56\103\149\105\59\12\0\0\0\0\0\0\0\0\70\95\39\0\0\0\15\102\55\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\37\70\104\28\0\0\13\0\0\0\0\0\0\0\0\0\0\0\0\0\67\75\42\9\14\34\54\46\0\0\0\0\0\0\0\0\0\0\0\0\0\6\0\0\0\8\33\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\24\60\19\14\58\54\12\0\0\0\0\0\0\0\0\0\0\0\0\2\38\49\13\32\82\90\137\43\0\0\36\0\0\0\0\0\0\0\0\0\17\35\1\51\68\125\102\7\0\20\108\104\2\0\0\0\0\0\0\0\0\0\20\69\49\148\66\0\0\53\141\71\0\0\0\0\0\0\0\0\0\0\39\80\31\0\31\0\0\86\126\38\86\0\0\12\0\0\0\0\0\0\0\43\12\0\7\139\99\0\26\5\142\218\68\40\114\42\30\0\0\0\0\0\0\0\57\188\128\0\0\49\199\162\12\68\109\60\58\9\0\0\0\0\0\0\106\211\79\0\0\105\255\105\22\95\81\79\40\0\0\0\0\0\0\24\156\161\29\0\12\162\199\49\50\123\53\55\21\0\0\17\0\0\0\0\79\111\0\0\68\218\142\2\77\99\26\0\3\0\22\110\102\0\0\0\0\0\0\0\49\236\86\0\0\30\3\108\60\0\55\143\69\0\0\0\0\0\0\0\0\0\29\72\0\0\42\147\105\0\88\124\36\0\0\0\0\0\0\0\0\0\16\106\110\20\82\170\66\0\73\91\2\0\10\0\0\0\0\0\0\0\50\140\76\16\121\131\26\0\3\66\31\0\24\55\3\0\0\0\0\0\34\132\42\0\82\91\0\0\27\90\61\1\38\52\14\0\0\0\0\0\0\0\8\0\0\0\0\0\32\101\38\0\0\22\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\43\0\0\0\24\0\0\0\0\0\0\0\0\0\0\0\0\38\5\20\77\137\54\0\42\137\15\0\0\0\0\0\0\0\0\0\0\24\49\1\69\102\89\0\9\131\48\0\0\2\0\0\0\0\0\0\0\11\60\13\51\66\125\0\0\98\82\68\0\0\87\42\55\0\0\0\0\0\44\26\32\68\161\31\0\64\115\12\218\86\59\90\77\8\0\0\0\0\0\0\14\82\19\43\33\0\5\26\162\142\31\117\73\27\0\0\0\0\0\0\0\63\37\0\40\214\46\0\105\199\4\105\55\46\0\11\74\0\0\0\0\25\56\0\0\171\96\0\49\255\49\77\72\30\0\0\100\79\0\0\0\0\0\6\0\122\145\0\0\199\105\50\99\3\0\0\66\113\0\0\0\0\0\0\0\72\195\14\0\142\162\22\121\26\108\48\33\146\24\0\0\0\0\0\0\22\204\63\0\86\218\12\0\20\68\145\0\122\58\0\15\9\0\0\0\0\146\113\0\29\236\68\0\0\29\173\40\17\91\0\1\52\23\0\0\0\0\0\0\0\0\49\49\97\7\134\79\0\19\105\22\38\38\0\0\0\0\0\0\0\0\0\15\139\43\94\119\0\0\82\46\0\17\0\0\0\0\0\0\0\0\0\0\105\77\55\158\14\0\58\70\0\0\0\0\0\0\0\0\0\0\0\0\71\111\0\0\53\0\0\31\7\0\0\0\0\0\0\0\0\0\0\0\0\56\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\52\5\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\55\35\0\29\128\0\0\0\7\63\12\0\0\0\0\0\0\0\0\0\59\105\64\0\76\82\0\0\38\93\66\0\0\0\0\0\0\0\10\22\5\83\154\14\0\122\36\182\85\77\54\40\0\5\0\0\0\0\0\28\36\31\57\117\0\26\132\19\249\6\116\74\14\0\110\48\0\0\0\0\47\17\57\101\68\0\43\86\97\170\35\96\68\0\13\145\1\0\0\0\8\56\3\83\65\18\0\0\0\176\91\74\57\16\0\60\98\0\0\0\0\13\32\29\59\0\44\191\0\12\255\12\113\18\0\0\106\52\0\14\0\0\0\0\55\33\0\113\122\0\91\176\32\99\29\128\10\148\5\0\55\12\0\0\1\79\7\0\183\53\0\170\97\51\60\84\103\56\102\0\14\52\0\0\0\0\0\0\39\197\0\6\249\19\0\0\139\48\0\68\45\34\33\0\0\0\0\0\0\108\127\0\85\182\0\0\25\163\0\0\101\11\0\0\0\0\0\0\0\0\177\58\0\160\104\83\68\80\107\0\32\80\0\0\0\0\0\0\0\0\33\168\0\0\0\0\131\30\135\52\0\65\47\0\0\0\0\0\0\0\0\0\0\0\0\0\32\128\20\167\0\0\0\14\0\0\0\0\0\0\0\0\0\0\0\0\0\80\81\0\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\127\33\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\28\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\84\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\150\0\0\0\125\84\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\150\0\0\0\125\84\0\0\150\0\0\0\0\0\0\0\0\0\161\0\0\150\0\255\0\125\84\0\0\150\0\0\0\0\0\0\0\0\84\161\0\0\150\0\255\0\125\84\0\0\150\0\0\0\0\0\0\0\0\84\161\0\0\150\0\255\0\125\0\0\0\150\0\0\64\0\0\0\61\0\84\161\0\0\0\0\255\0\125\0\0\0\150\0\0\64\0\0\0\61\0\84\161\0\0\0\0\255\0\125\0\178\0\150\0\0\64\0\0\0\61\0\84\0\0\224\0\0\255\0\125\0\178\0\0\107\0\0\0\0\0\61\0\84\0\0\224\0\0\255\0\0\0\178\0\0\107\0\0\0\0\0\0\0\84\0\0\224\0\0\255\0\0\0\178\0\0\107\0\0\0\0\0\0\0\84\0\0\224\0\0\255\0\0\0\178\0\0\107\0\0\0\0\0\0\0\0\0\0\224\0\0\255\0\153\0\178\0\0\0\0\0\0\0\0\0\0\0\0\0\224\0\0\0\0\153\0\178\0\0\0\0\0\0\0\0\0\0\0\0\0\224\0\0\0\0\153\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\153\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\153\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\33\49\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\43\75\0\2\87\12\0\0\0\0\0\0\0\0\0\0\0\9\0\0\0\107\68\21\0\99\59\0\0\0\0\0\0\0\0\0\0\0\111\46\0\0\68\63\47\0\53\105\0\13\46\0\0\0\0\0\0\0\0\65\93\85\182\29\102\73\0\6\149\9\0\54\13\0\0\0\0\0\47\0\18\139\6\249\19\110\21\0\0\103\55\0\34\33\0\0\0\0\0\146\22\0\115\43\170\97\71\60\4\60\56\102\28\14\8\0\0\0\0\55\97\72\0\69\86\91\176\32\99\29\158\10\15\104\9\0\0\0\0\0\29\59\121\0\0\0\12\255\12\113\18\144\44\0\70\42\0\0\0\8\29\3\83\150\18\5\47\0\176\91\54\15\88\99\0\37\75\0\0\0\0\47\17\57\101\54\119\117\0\97\170\0\0\33\154\0\4\67\6\0\0\0\28\36\31\57\0\49\186\0\19\249\6\0\14\148\39\0\0\0\0\0\0\10\55\5\83\3\0\193\42\0\182\85\94\66\93\95\0\0\0\0\0\0\0\25\6\59\29\0\124\111\0\104\160\47\113\38\70\0\0\0\0\0\0\0\0\0\33\45\0\55\181\0\0\0\0\145\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\199\37\0\0\0\98\62\0\0\0\0\0\0\0\0\0\0\0\0\0\0\129\88\0\0\0\51\110\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\30\9\0\17\102\0\0\0\3\0\0\0\0\0\0\0\0\0\0\0\0\42\58\0\0\110\69\0\10\55\14\0\0\0\0\0\0\0\0\0\0\12\114\60\40\0\22\143\36\0\24\52\0\0\0\0\0\0\0\0\2\0\0\40\109\79\21\0\55\124\2\0\38\22\0\0\0\0\0\0\36\104\0\0\68\68\81\55\3\0\88\91\31\1\0\0\0\0\0\0\0\0\108\71\86\218\12\95\53\0\60\0\73\66\61\0\0\0\0\0\0\0\0\20\141\38\142\162\22\123\26\108\105\0\3\90\38\0\0\0\0\0\12\43\0\53\126\5\199\105\50\99\3\147\66\0\27\101\14\0\0\0\0\54\137\7\0\86\26\49\255\49\77\30\42\170\26\0\32\0\0\0\0\0\58\90\102\0\0\0\0\105\199\2\0\0\82\131\0\0\0\0\0\0\0\14\82\125\66\0\99\0\0\162\142\0\0\20\121\91\0\0\0\0\0\0\19\32\68\148\31\139\128\0\12\218\86\72\110\16\82\0\0\0\0\0\11\60\13\51\49\0\7\188\79\0\68\236\29\106\76\0\0\0\0\0\0\0\24\49\1\69\31\0\57\211\29\0\49\0\16\140\42\0\0\0\0\0\0\0\38\35\20\80\12\0\106\161\0\0\0\0\50\132\8\0\0\0\0\0\0\2\17\0\39\43\0\0\156\111\0\0\0\0\34\0\0\0\0\0\0\0\0\0\0\0\0\0\0\24\79\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\23\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\79\0\0\15\52\38\0\0\0\0\0\0\0\0\0\0\0\55\8\0\11\100\113\24\0\1\38\17\0\0\0\0\0\0\0\0\0\0\42\77\27\0\0\66\146\58\0\22\0\0\0\0\0\0\0\0\0\0\2\87\90\73\46\0\0\33\122\91\105\46\0\0\0\0\0\0\0\0\0\0\0\59\117\55\30\0\48\0\17\19\82\70\7\0\0\0\0\0\0\15\0\0\86\31\105\72\3\108\145\40\0\0\58\31\0\0\0\0\0\24\137\48\68\218\142\4\77\99\26\68\173\79\0\0\0\0\0\0\0\0\0\42\131\82\12\162\199\49\50\121\20\29\134\119\14\0\0\0\0\0\0\0\0\9\98\115\26\105\255\105\22\0\0\7\94\158\53\0\0\0\0\0\0\54\0\0\64\5\0\49\199\162\12\0\97\43\55\0\0\0\0\0\0\43\137\89\0\0\0\46\0\0\142\218\68\49\139\77\0\0\0\0\0\0\8\77\102\125\31\33\214\96\0\0\86\236\49\15\105\111\21\0\0\0\0\0\20\69\66\161\43\40\171\145\14\0\29\0\0\0\71\56\0\0\0\0\0\5\1\51\68\19\0\0\122\195\63\0\0\0\0\0\0\0\0\0\0\0\38\49\13\32\82\37\0\0\72\204\113\0\0\0\0\0\0\0\0\0\0\0\24\60\26\14\63\56\6\0\22\146\0\0\0\0\0\0\0\0\0\0\0\0\11\44\0\0\25\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\21\0\21\0\0\0\0\0\0\0\0\0\0\0\0\12\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\14\55\52\33\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\1\0\0\0\14\34\0\0\0\0\0\0\0\0\0\0\0\0\0\5\110\145\98\52\5\0\45\11\0\0\0\0\0\0\0\0\0\0\12\0\0\0\13\60\106\148\102\68\101\80\47\14\0\0\0\0\0\0\0\63\66\40\14\0\0\0\10\56\0\0\32\65\0\0\0\0\0\0\0\0\7\93\54\74\68\16\0\128\103\48\0\0\0\0\0\0\0\0\0\0\0\0\38\77\116\96\57\18\29\84\139\163\107\52\0\0\0\0\0\0\0\0\0\0\85\6\35\74\113\99\60\0\25\80\135\167\2\0\0\0\0\0\5\0\0\182\249\170\91\12\32\51\0\0\68\30\20\0\0\0\0\0\0\52\128\82\36\19\97\176\255\176\97\19\0\83\131\128\81\33\0\0\0\0\0\29\76\122\132\86\0\12\91\170\249\182\104\0\32\80\127\28\0\0\0\0\0\0\0\26\43\0\0\0\0\6\85\160\0\0\0\0\0\0\0\0\0\35\64\14\0\0\0\191\122\53\0\0\0\0\0\0\0\0\0\0\0\0\55\105\154\117\68\18\44\113\183\197\127\58\0\0\0\0\0\0\0\0\0\0\59\83\57\101\65\0\0\0\39\108\177\168\0\0\0\0\0\0\0\0\0\0\5\31\57\83\59\33\7\0\0\0\33\0\0\0\0\0\0\0\0\0\0\22\36\17\3\29\55\79\0\0\0\0\0\0\0\0\0\0\0\0\0\0\10\28\47\56\32\0\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"}
local classicPin={"\5\0\5\0\0\1\1\1\0\1\3\6\3\1\1\6\53\6\1\1\3\6\3\1\0\1\1\1\0","\5\0\5\0\1\1\2\1\1\1\4\10\4\1\2\10\84\10\2\1\4\10\4\1\1\1\2\1\1","\5\0\5\0\1\2\3\2\1\2\8\23\8\2\3\23\129\23\3\2\8\23\8\2\1\2\3\2\1","\5\0\5\0\1\4\5\4\1\4\16\47\16\4\5\47\210\47\5\4\16\47\16\4\1\4\5\4\1"}
local classicChart={
  "\226\180\1\96\172\3\147\185\2\124\173\3\96\198\3\33\199\2\73\175\3\204\192\1\54\188\2\188\201\4\125\193\1\25\175\2\196\178\2\71\193\1",
  "\46\162\5\104\155\4\149\152\1\220\140\3\27\154\1\170\168\4\211\168\1\187\156\3\51\148\2\121\153\1\75\154\1\138\166\2",
  "\94\138\2\46\129\1\125\122\2\164\135\5\178\122\2\84\111\4\192\132\3\42\111\4\139\139\3\149\119\3\183\108\2\162\111\4\29\131\1\124\137\4\210\125\1\81\128\2",
  "\187\85\3\41\76\1\137\82\2\29\97\1\210\82\4\152\96\1\76\93\1\117\85\2\116\103\4\225\106\5\53\97\2\97\100\2\230\81\3\201\100\3",
  "\33\44\5\158\67\2\80\62\2\181\68\4\116\66\4\229\54\3\98\67\3\35\59\1\77\44\3\162\52\4\210\62\1\59\74\1\135\54\2\49\52\1\197\54\1",
  "\149\33\2\214\27\4\180\37\5\124\43\4\48\29\4\126\23\2\65\23\3\197\28\4\170\25\1\62\38\1\232\26\2\92\40\2"
}
local starChart={
  "\19\4\13\4\202\186\4\57\192\5\155\189\3\88\195\4\23\187\2",
  "\25\7\16\7\77\171\6\169\166\4\136\170\3\211\170\3\44\177\4\106\168\3\233\159\4",
  "\16\7\13\7\162\139\3\122\135\2\38\136\6\196\139\3",
  "\16\4\13\4\84\110\4\168\112\3\197\111\2\113\111\5",
  "\16\7\13\7\228\86\5\57\87\3\23\89\6\125\87\3",
  "\16\4\13\4\22\63\3\170\63\4\132\68\5\75\62\5",
  "\13\7\10\7\221\42\3\27\40\3\95\39\6",
  "\10\4\10\4\231\19\3\81\19\3"
}
-- Retain the most recent strip endpoints, not a framebuffer. When radio
-- refresh outpaces telemetry the native primitives can reuse their geometry.
local function paint(d,sr,cr,offset,hx,hy)
  local palette=C.bands
  -- Explicit undercoat protects against one-pixel triangle seams.
  rect(70,51,180,113,offset>=0 and palette[7] or palette[36])
  local cache=d.strips
  if not cache then cache={} d.strips=cache end
  local ax,ay=abs(sr),abs(cr)
  local x,y,xs,ys=70,51,1,1
  if sr<0 then x,xs=249,-1 end
  if cr<0 then y,ys=163,-1 end
  local a,b,c,e=x,y,x,y
  -- A level or vertical horizon starts on a full edge, not at one point.
  if ax<0.0001 then ax=0 a=319-x end
  if ay<0.0001 then ay=0 e=214-y end
  if d.lastR==d.camR and d.lastP==d.camP then
    for i=1,d.ns,5 do
      local u,v,k,l,col=cache[i],cache[i+1],cache[i+2],cache[i+3],cache[i+4]
      tri(a,b,c,e,u,v,col)
      tri(u,v,c,e,k,l,col)
      a,b,c,e=u,v,k,l
    end
    return
  end
  local ix,iy=1/max(ax,0.00001),1/max(ay,0.00001)
  local xw,yh=179*ax,112*ay
  local total=xw+yh
  local t,n=0,1
  local mid=total*0.5+offset
  d.hasHorizon=mid>0 and mid<total
  for i=1,#depth do
    local stop=mid+depth[i]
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
      local col=palette[i]
      tri(a,b,c,e,u,v,col)
      tri(u,v,c,e,k,l,col)
      cache[n],cache[n+1],cache[n+2],cache[n+3],cache[n+4]=u,v,k,l,col
      n=n+5
      a,b,c,e,t=u,v,k,l,q
    end
    if depth[i]==0 and d.hasHorizon then d.ax,d.ay,d.bx,d.by=a,b,c,e end
    if t>=total then break end
  end
  d.lastR,d.lastP,d.ns=d.camR,d.camP,n-1
end

local clip=lcd.drawLineWithClipping
local function rung(x,y,x2,y2,c)
  -- Short decorative strokes, at most 28px long.
  if x<40 or x>280 or y<21 or y>194 or y2<0 then return end
  clip((x+0.5)//1,(y+0.5)//1,(x2+0.5)//1,(y2+0.5)//1,70,250,51,164,SOLID,c)
end
local function mark(x,y,u,v,col)
  if y<21 or y>194 or v<0 then return end
  x,y,u,v=(x+.5)//1,(y+.5)//1,(u+.5)//1,(v+.5)//1
  clip(x,y+1,u,v+1,70,250,51,164,SOLID,C.shadow)
  clip(x,y,u,v,70,250,51,164,SOLID,col)
end

local function bank(roll)
  mask(icon.scale,75,32,C.muted)
  mask(icon.tip,155+round(clamp(roll,-60,60)*1.30),26,C.gold)
end
local function signed(v) return v and fmt("%+d",round(v)).."~" or "--" end
-- Inset art for missing attitude. Never simulate a horizon.
local attColor=rgb(255,152,131)
local glints={
  [0]={92,89,168,53,190,106,184,103,148,137,176,144,124,128,136,101,205,121},
  [5]={150,58,125,63,133,74,166,56,119,71,142,52,212,58},
  [6]={128,109,202,116,116,125,193,120,139,126,174,132}
}
-- Optional single 180x136 image, loaded once. Keep a procedural fallback.
local function loadScene(id)
  local path=id==0 and "night" or "n"..id
  local skin=Bitmap.open(folder..path..".png")
  local fw,fh=Bitmap.getSize(skin)
  if fw==180 and fh==136 then return skin end
end
local function readVista(id)
  local img=Bitmap.open(folder.."rest"..id..".png")
  if img then
    local x,y=Bitmap.getSize(img)
    if x==320 and y==240 then return img end
  end
end
-- Vista only. The background is an uncropped 320 x 240 bitmap.
-- Reuse the HUD's glyph runs for both passes. No offscreen buffer or per-pixel Lua.
local function floating(x,y,s,ink,slot)
  text(x+1,y+1,s,C.black,ui,slot)
  text(x,y,s,ink,ui,slot)
end
local function corner(s,ink)
  floating(310-width(s,ui),220,s,ink,13)
end
local function vistaTop(d)
  -- The rotor centres are transparent. Keep the sky visible between the arms.
  local line=lcd.drawLine
  line(13,9,23,19,SOLID,C.muted)
  line(13,19,23,9,SOLID,C.muted)
  for i=0,3 do
    local x,y=9+11*(i%2),6+11*(i//2)
    local ink=i<2 and C.accent or C.muted
    rect(x+1,y,4,1,ink) rect(x+1,y+5,4,1,ink)
    rect(x,y+1,1,4,ink) rect(x+5,y+1,1,4,ink)
  end
  rect(15,11,5,7,C.text)
  rect(16,11,3,2,C.accent)
  if d.shown~=d.name then d.short=bounded(d.name,81) d.shown=d.name end
  floating(33,9,d.short,d.test and C.red or C.text,1)
  floating(155-width(d.date,ui),9,d.date,C.muted,2)
  rect(159,13,2,2,C.accent)
  floating(165,9,d.time,C.text,3)
  local ink=not d.tx and C.dim or d.tx<=20 and C.red or d.tx<=45 and C.amber or C.good
  floating(286-width(d.txText,ui),9,d.txText,ink,6)
  mask(icon.tx,293,9,C.black)
  mask(icon.tx,292,8,ink)
  if d.tx and d.tx>0 then rect(295,11,max(1,round(d.tx*.11)),4,ink) end
end
local labels={"HOME","GPS","FLIGHT","THEME -","THEME +","HELP"}
local function keyGuide(d,compact,page)
  if d.helpUntil and d.now<d.helpUntil then
    if compact then
      -- Keep the battery, link quality, arm status and warning lamps visible.
      rect(70,51,180,114,C.base)
      rect(70,51,180,1,C.rail)
      text(76,59,"QUICK KEYS",C.accent,ui)
      text(244-width("3.7.0",ui),59,"3.7.0",C.muted,ui)
      for i=1,6 do
        local x=i<4 and 75 or 162
        local y=77+((i-1)%3)*26
        local ink=i<4 and C.accent or C.gold
        rect(x,y,83,22,C.panel)
        rect(x+3,y+3,15,16,ink)
        center(x+11,y+6,tostring(i),C.base,ui)
        text(x+22,y+6,labels[i],C.text,ui)
      end
      rect(75,157,max(1,(d.helpUntil-d.now)*170//600),1,C.edge)
      return
    end
    -- Do not leave half a reading visible behind the guide.
    if page then
      local top=page.map and 24 or 74
      rect(0,top,320,216-top,C.base)
      if d.keyHint then center(160,85,"PRESS 6 TO CLOSE",C.muted,ui) end
    end
    -- Two rows of three correspond to the two banks around the speaker.
    rect(9,108,302,97,C.base)
    rect(9,108,302,1,C.rail)
    rect(9,108,44,2,C.accent)
    rect(267,108,44,2,C.gold)
    text(18,117,"QUICK KEYS",C.accent,ui)
    center(160,117,"3.7.0",C.dim,ui)
    local name=titles[d.theme+1]
    text(302-width(name,ui),117,name,C.muted,ui)
    for i=1,6 do
      local x=17+(i-1)%3*97
      local y=i<4 and 135 or 166
      local ink=i<4 and C.accent or C.gold
      rect(x,y,92,26,C.panel)
      rect(x+4,y+4,17,18,ink)
      center(x+13,y+8,tostring(i),C.base,ui)
      text(x+26,y+8,labels[i],C.text,ui)
    end
    rect(17,198,max(1,(d.helpUntil-d.now)*286//600),1,C.edge)
  elseif d.noteUntil and d.now<d.noteUntil then
    local span=width(d.note,ui)//2+14
    local y=compact and 124 or 179
    rect(160-span,y,span*2,25,C.head)
    rect(160-span,y,2,25,C.accent)
    center(160,y+7,d.note,C.text,ui)
  end
end
local function basicVista(d)
  -- Last fallback for a missing SD image or an unavailable bitmap decoder.
  rect(0,0,320,240,C.base)
  for j=0,14 do rect((23+47*j)%320,40+(17*j)%73,1,1,C.muted) end
  for j=0,39 do
    local dy=(j-20)*(j-20)//8
    rect(j*8,137+dy,8,78-dy,C.panel)
    rect(j*8,137+dy,8,1,C.accent)
  end
  mask(icon.dawn,149,94,C.gold)
  mask(icon.ridge,149,94,C.pale)
end

local function standby(n,d)
  local v=d.vista
  if not v then
    v={tries=0,next=d.now}
    d.vista=v
  end
  if lcd.drawBitmap and v.next and d.now>=v.next then
    local ok,img=pcall(readVista,d.theme)
    v.tries=v.tries+1
    if ok and img then
      v.img,v.next,v.small=img,nil,nil
      d.scene=nil
    else
      -- Bitmap.open may return a valid handle with zero dimensions.
      -- Bounded back-off. Use the existing inset to cover the screen.
      v.next=v.tries<3 and d.now+(v.tries==1 and 100 or 300) or nil
      if not v.small then
        local good,small=pcall(loadScene,d.theme)
        if good then v.small=small end
      end
    end
  end
  if v.img and lcd.drawBitmap then
    lcd.drawBitmap(v.img,0,0)
    if d.motion and n then navlib.breathe(d,C) end
  elseif v.small and lcd.drawBitmap then
    rect(0,0,320,240,C.base)
    lcd.drawBitmap(v.small,0,0,178)
  else basicVista(d) end
  keyGuide(d)
  vistaTop(d)
  local line=lcd.drawLine
  -- Keep the centre clear. The standby legend and icon share one colour.
  line(10,222,10,229,SOLID,C.amber)
  line(13,220,13,231,SOLID,C.amber)
  line(16,225,16,227,SOLID,C.amber)
  line(19,220,19,231,SOLID,C.amber)
  line(22,222,22,229,SOLID,C.amber)
  line(9,233,24,218,SOLID,C.black)
  line(9,232,24,217,SOLID,C.amber)
  floating(30,220,d.beforeLink and "NO LINK" or "TELEM LOST",C.amber,11)
  if not n then
    corner("NAV ERR",C.amber)
  elseif n.finished and n.run then
    local s="LAST  "..navlib.timer(n.run.seconds)
    floating(299-width(s,ui),220,s,C.accent,13)
    tri(305,222,305,230,310,226,C.black)
    tri(304,221,304,229,309,225,C.accent)
  elseif not v.img then
    corner("SD ART",C.amber)
  else
    corner("STANDBY",C.muted)
  end
  return true
end

-- Aurora's standby canvas is clean. Each refresh adds only the current
-- head and a tapered, translucent tail. Absolute ticks survive skipped frames.
local polarArc={
  {4,"\8\0\7\0\0\0\0\0\0\0\0\0\1\2\2\2\2\1\0\0\3\6\9\8\6\6\4\0\6\19\40\36\29\16\4\0\9\39\63\59\17\5\1\0\8\24\41\20\7\2\1\0\4\8\9\7\3\1\0\0"},
  {5,"\11\0\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\1\1\1\0\1\2\4\4\3\3\4\6\7\4\0\4\9\14\13\12\18\25\21\9\2\0\9\28\61\60\59\41\17\5\2\1\0\13\59\95\94\30\10\4\2\1\0\0\12\37\63\30\12\4\1\0\0\0\0\7\13\14\10\5\2\0\0\0\0\0"},
  {7,"\14\0\10\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\1\0\0\1\1\1\1\1\2\3\3\5\8\9\4\0\1\3\5\5\5\5\7\14\24\26\15\5\1\0\5\12\19\18\19\30\48\46\25\9\3\1\0\0\12\38\83\83\88\66\30\11\4\2\1\0\0\0\18\79\127\127\43\15\6\3\1\1\0\0\0\0\16\49\84\41\16\6\2\1\0\0\0\0\0\0\9\17\19\13\6\2\1\0\0\0\0\0\0\0"},
  {8,"\18\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\0\0\0\0\0\0\0\0\0\0\0\1\1\1\2\2\3\4\3\0\0\0\0\0\0\0\1\1\2\3\4\6\10\16\14\6\1\0\0\1\1\1\1\2\3\5\7\12\24\34\28\13\4\1\0\0\2\4\6\7\7\8\12\23\45\56\39\16\6\2\1\0\0\0\6\16\23\23\25\44\74\77\45\17\7\3\2\1\0\0\0\0\15\47\104\108\118\94\46\17\8\4\2\1\0\0\0\0\0\0\23\99\159\159\57\21\9\5\2\1\0\0\0\0\0\0\0\0\20\61\105\52\21\8\3\1\0\0\0\0\0\0\0\0\0\0\11\21\24\17\8\3\1\0\0\0\0\0\0\0\0\0\0\0"},
  {10,"\21\0\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\2\3\6\6\3\0\0\0\0\0\0\0\0\0\0\1\2\2\4\5\9\16\19\12\4\1\0\0\0\0\0\0\0\1\2\3\4\6\10\19\34\35\20\7\2\1\0\0\0\1\1\1\2\3\4\6\10\18\37\57\50\25\9\4\2\1\0\0\0\2\5\8\8\8\10\16\32\63\82\59\26\10\5\2\1\0\0\0\0\0\8\19\28\28\32\56\97\103\62\25\10\5\3\1\1\0\0\0\0\0\0\18\57\125\131\147\119\59\23\10\6\3\1\1\0\0\0\0\0\0\0\0\27\120\191\191\70\26\12\6\3\1\1\0\0\0\0\0\0\0\0\0\0\24\74\126\62\25\10\4\1\1\0\0\0\0\0\0\0\0\0\0\0\0\13\26\29\20\10\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0"},
  {11,"\24\0\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\2\3\6\9\7\3\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\3\5\8\15\22\19\8\2\1\0\0\0\0\0\0\0\0\0\1\1\2\4\5\8\15\30\40\29\13\4\2\1\0\0\0\0\0\0\0\0\1\2\4\6\8\14\29\53\59\36\14\5\2\1\1\0\0\0\0\1\2\2\2\3\5\8\13\24\51\80\73\38\15\6\3\2\1\0\0\0\0\0\3\6\9\10\10\13\19\40\82\108\81\36\14\7\4\2\1\0\0\0\0\0\0\0\9\22\33\34\38\69\120\129\79\32\14\7\4\2\1\0\0\0\0\0\0\0\0\0\21\66\146\155\176\144\72\28\13\7\4\2\1\0\0\0\0\0\0\0\0\0\0\0\32\140\223\223\83\31\14\8\4\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\28\86\147\73\29\12\5\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\16\30\34\23\11\4\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"},
  {12,"\27\0\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\2\2\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\2\3\5\9\11\7\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\3\4\6\13\22\24\14\5\1\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\5\7\12\25\41\38\20\7\3\1\0\0\0\0\0\0\0\0\0\0\0\1\2\3\5\7\11\22\45\62\49\22\8\4\2\1\0\0\0\0\0\0\0\0\0\1\1\2\4\7\11\18\39\73\83\54\22\9\4\2\1\0\0\0\0\0\0\1\1\2\2\2\4\6\10\16\29\65\104\97\52\20\9\5\3\1\1\0\0\0\0\0\0\0\3\7\10\11\12\15\23\48\100\134\102\47\18\9\5\3\1\1\0\0\0\0\0\0\0\0\0\10\25\38\39\44\81\143\156\97\40\17\9\5\3\1\1\0\0\0\0\0\0\0\0\0\0\0\24\76\167\178\205\170\86\34\16\9\5\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\36\160\255\255\96\36\17\9\5\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\32\99\168\83\34\14\5\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\18\34\39\27\13\5\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"}
}
local polarIce=rgb(0xcafff9)
local function polarMeteor(t)
  local f=t%1120-160
  if f<0 or f>=115 then return end
  local a=(f*74+57)//114
  local arc=polarArc[1+min(6,f//3,(114-f)//4)]
  mask(arc[2],158-a,34+(a*31+37)//74-arc[1],polarIce)
end
local function night(d)
  local landscape=d.scene
  if landscape==nil then
    landscape=false
    if Bitmap and Bitmap.open and Bitmap.getSize and lcd.drawBitmap then
      local ok,skin=pcall(loadScene,d.theme)
      if ok and skin then landscape=skin end
    end
    d.scene=landscape
  end
  local t=d.phase
  local points=glints[d.theme]
  if not landscape then
    rect(70,28,180,136,C.panel)
    mask(icon.dawn,150,86,C.gold)
    mask(icon.ridge,150,86,C.pale)
    center(160,110,"SOLIS",C.muted,ui)
  elseif points then
    lcd.drawBitmap(landscape,70,28)
    if d.motion then
      for j=1,#points,2 do
        local phase=(t+71*j)%(264+3*j)
        if phase<76 then
          local x,y=points[j],points[j+1]
          if d.theme==6 then x=x+phase//24 y=y-phase//13 end
          rect(x,y,1,1,phase>21 and phase<55 and C.pale or C.accent)
        end
      end
    end
  else
    lcd.drawBitmap(landscape,70,28)
    -- Disconnected and attitude-loss scenes carry no bank/pitch cues.
    if d.motion then
      if d.theme==1 then polarMeteor(t) end
      if d.theme~=3 then
        mask(icon.star,97,51,(t//22)%5<2 and C.pale or C.dim)
        mask(icon.star,218,60,(t//26)%5<2 and C.dim or C.good)
      end
      local u=(d.theme==1 and 191 or d.theme==2 and 167 or d.theme==3 and 186 or 197)
      for j=1,5 do
        local a=math.sin(t*.017+j*1.82)
        rect(u+round(a*4)-4,129+4*j,5+round(2*a),1,j%2==0 and C.gold or C.pale)
      end
    end
  end
  corners(70,28,180,136,C.base)
  if not d.lost then
    rect(107,31,106,20,C.redBg)
    corners(107,31,106,20,points and C.shadow or rgb(0x111940))
    mask(icon.alert,118,34,C.red)
    mask(words['ATT LOST'],139,36,attColor)
  end
end

local veil={rgb(0x28edbd),rgb(0x78ffda),rgb(0x239ffa)}
local void=rgb(0x010105)
local terrain={}
-- Packed meshes share skyline's transformed vertex buffer. Angles,
-- thresholds and true horizon remain independent of decorative geometry.
looks[0].bands={rgb(0x02040e),rgb(0x020410),rgb(0x020512),rgb(0x020614),rgb(0x020615),rgb(0x010714),rgb(0x000811),rgb(0x000813),rgb(0x000916),rgb(0x010919),rgb(0x010a1b),rgb(0x020c22),rgb(0x020e28),rgb(0x03102d),rgb(0x05173d),rgb(0x051d4a),rgb(0x062051),rgb(0x023779),rgb(0x004591),rgb(0x0779d8),rgb(0x25aff4),rgb(0x42d5fa),rgb(0x5efaff),rgb(0x75fcff),rgb(0x8cffff),rgb(0x4ac0e5),rgb(0x0882cb),rgb(0x0c6eae),rgb(0x0f4f85),rgb(0x0b4173),rgb(0x093564),rgb(0x0a2d56),rgb(0x0a2548),rgb(0x092040),rgb(0x071937),rgb(0x08162c),rgb(0x061223),rgb(0x030c1b),rgb(0x011229),rgb(0x010f24),rgb(0x010d1e),rgb(0x020b1a),rgb(0x020a17),rgb(0x030812)}
looks[5].bands={rgb(0x010717),rgb(0x010717),rgb(0x020617),rgb(0x020616),rgb(0x020616),rgb(0x030819),rgb(0x060c20),rgb(0x0e1126),rgb(0x17172d),rgb(0x221a32),rgb(0x301d37),rgb(0x422039),rgb(0x50223c),rgb(0x5e243e),rgb(0x842c44),rgb(0xa03249),rgb(0xaf354c),rgb(0xd35052),rgb(0xe76256),rgb(0xfc825d),rgb(0xff9f66),rgb(0xffad72),rgb(0xffba7d),rgb(0xffc888),rgb(0xffd694),rgb(0xd27f66),rgb(0xb24e4d),rgb(0x9c454a),rgb(0x763545),rgb(0x622e45),rgb(0x4c273f),rgb(0x361f38),rgb(0x301d34),rgb(0x2a1a30),rgb(0x1f162b),rgb(0x090d20),rgb(0x0a0d1e),rgb(0x0d0e1c),rgb(0x181121),rgb(0x221326),rgb(0x231427),rgb(0x191123),rgb(0x0f0e20),rgb(0x010a1a)}
looks[6].bands={rgb(0x02110d),rgb(0x03130f),rgb(0x041511),rgb(0x041612),rgb(0x051814),rgb(0x081d18),rgb(0x102b21),rgb(0x153125),rgb(0x203b2c),rgb(0x284432),rgb(0x314c38),rgb(0x39543c),rgb(0x425d40),rgb(0x4c6743),rgb(0x677c4d),rgb(0x7e8c56),rgb(0x8b965b),rgb(0xa5ac65),rgb(0xb2b66a),rgb(0xc8c77a),rgb(0xd6d286),rgb(0xded88d),rgb(0xe5dd93),rgb(0xede29a),rgb(0xf4e8a0),rgb(0xc2c076),rgb(0x91984b),rgb(0x78843f),rgb(0x4f612d),rgb(0x42562b),rgb(0x354b28),rgb(0x2d4325),rgb(0x263a22),rgb(0x1c301f),rgb(0x14281b),rgb(0x071b13),rgb(0x051811),rgb(0x03140f),rgb(0x071611),rgb(0x0a1913),rgb(0x0b1913),rgb(0x091711),rgb(0x06160e),rgb(0x03130b)}
do
  local boroughs="\19\0\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\0\0\0\0\0\0\0\58\0\0\0\0\0\0\0\0\0\0\0\0\0\69\0\57\0\0\0\0\193\54\66\224\0\0\0\0\0\0\0\0\0\0\0\0\0\58\0\0\0\58\0\0\219\0\0\0\0\240\59\0\42\243\209\0\57\0\148\0\0\0\0\0\0\0\0\0\0\0\185\41\51\42\52\53\0\183\62\48\55\48\0\0\0\0\229\172\0\0\0\235\0\0\67\0\144\0\234\70\0\0\0\0\0\0\0\42\47\0\0\0\0\66\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\65\0\0\0\0\0\0\0\236\0\60\0\46\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\60\0\0\65\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\155\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
  local core="\11\0\11\0\0\0\0\0\51\0\0\0\0\0\0\44\0\0\69\0\0\0\0\0\0\0\44\0\0\0\0\0\0\0\0\0\0\60\0\0\0\0\70\0\50\0\230\0\0\0\0\0\241\48\0\0\205\64\0\0\0\55\59\204\61\52\40\226\0\44\67\0\0\67\42\0\0\238\48\0\0\239\0\0\176\40\60\0\68\43\0\0\0\0\0\0\0\0\0\0\43\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
  local town="\19\0\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\167\0\0\0\0\0\0\0\0\0\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\44\0\46\0\0\0\63\63\0\0\0\0\0\0\150\0\212\0\0\0\0\0\0\59\0\68\0\60\53\0\0\0\0\0\0\70\0\0\44\64\0\61\0\0\0\0\0\0\47\0\0\0\0\0\0\62\130\64\54\0\0\0\0\226\0\143\0\0\0\0\0\0\164\0\57\0\45\57\170\210\71\0\0\61\0\0\0\0\0\0\70\0\0\0\0\169\0\0\43\44\0\44\57\0\180\59\0\0\0\0\0\0\0\0\153\199\175\69\0\0\42\0\234\0\0\0\0\0\0\0\46\0\0\0\0\0\210\239\0\42\0\0\0\0\0\0\0\0\0\0\0\0\196\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
  local leaves="\15\0\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\0\0\0\0\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\255\0\255\0\255\255\255\0\0\0\0\255\0\255\255\255\255\255\255\255\255\0\0\255\0\0\0\0\255\0\255\255\255\255\255\255\255\255\0\0\0\255\0\0\255\255\255\255\255\255\255\255\255\255\255\0\0\0\255\255\255\255\255\255\255\255\255\255\255\0\0\255\255\255\0\255\255\255\255\255\255\255\255\255\0\0\0\0\255\255\255\255\255\255\255\255\255\0\255\255\255\0\255\255\255\255\255\255\255\255\255\255\255\0\255\0\0\0\0\0\255\255\0\255\0\255\255\0\0\0\0\0\0\0\0\0\0\255\255\0\255\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
terrain[0]={
  "\20\131\56\127\56\129\20\133\56\131\20\135\56\134\20\138\56\137\20\141\92\125\92\127\92\129\92\132\92\135\128\124\128\126\128\128\128\131\128\134\164\125\164\127\164\129\164\132\164\135\200\127\200\129\200\131\200\134\200\137\236\131\236\133\236\135\236\138\236\141\41\139\55\137\69\138\88\140\95\138\102\139\116\138\136\136\156\137\183\141\202\139\221\140\163\146\177\144\191\145\109\158\124\156\139\157\53\181\74\179\95\180\150\183\160\181\170\182\68\149\82\141\75\145\78\148\92\154\85\151\91\153\101\161\96\157\96\161\110\171\103\166\137\172\153\166\145\169\132\181\144\171\138\176\162\163\180\153\171\158\178\154\190\152\184\153\192\153\216\155\204\154\56\178\76\174\66\176\45\166\59\174\52\170\182\193\198\201\190\197\99\160\172\158\64\175\203\154\77\145\56\193\177\190\92\210\181\128\181\127\128\128",
  {rgb(0xdc863c),rgb(0xeea94d),rgb(0xf6c973),rgb(0xfce7a6),rgb(0xfffaca),rgb(0xfce7a6),rgb(0xf6c973),rgb(0xeea94d),rgb(0x086ddd),rgb(0x25d4ff),rgb(0x069fea),rgb(0x0462ba),rgb(0x5798d0),rgb(0x7bc8e2),rgb(0x48a1db),rgb(0x5cb5df),rgb(0x3e86b8),rgb(0x235282),rgb(0x14355c),rgb(0x193e64),rgb(0x284979),rgb(0xed8d35),rgb(0xffdc89),rgb(0xffa13e),rgb(0xb85b23),rgb(0xdda367),rgb(0x00bfff),rgb(0x9cefff),rgb(0xeaffff),rgb(0xfaffff)},
  function(v,t,roll,s,c,phase)
    local fill,line,pt,b=tri,clip,rect,SOLID
    fill(v[1],v[2],v[3],v[4],v[5],v[6],t[9])
    fill(v[1],v[2],v[5],v[6],v[7],v[8],t[9])
    fill(v[7],v[8],v[5],v[6],v[9],v[10],t[10])
    fill(v[7],v[8],v[9],v[10],v[11],v[12],t[10])
    fill(v[11],v[12],v[9],v[10],v[13],v[14],t[11])
    fill(v[11],v[12],v[13],v[14],v[15],v[16],t[11])
    fill(v[15],v[16],v[13],v[14],v[17],v[18],t[12])
    fill(v[15],v[16],v[17],v[18],v[19],v[20],t[12])
    fill(v[3],v[4],v[21],v[22],v[23],v[24],t[9])
    fill(v[3],v[4],v[23],v[24],v[5],v[6],t[9])
    fill(v[5],v[6],v[23],v[24],v[25],v[26],t[10])
    fill(v[5],v[6],v[25],v[26],v[9],v[10],t[10])
    fill(v[9],v[10],v[25],v[26],v[27],v[28],t[11])
    fill(v[9],v[10],v[27],v[28],v[13],v[14],t[11])
    fill(v[13],v[14],v[27],v[28],v[29],v[30],t[12])
    fill(v[13],v[14],v[29],v[30],v[17],v[18],t[12])
    fill(v[21],v[22],v[31],v[32],v[33],v[34],t[9])
    fill(v[21],v[22],v[33],v[34],v[23],v[24],t[9])
    fill(v[23],v[24],v[33],v[34],v[35],v[36],t[10])
    fill(v[23],v[24],v[35],v[36],v[25],v[26],t[10])
    fill(v[25],v[26],v[35],v[36],v[37],v[38],t[11])
    fill(v[25],v[26],v[37],v[38],v[27],v[28],t[11])
    fill(v[27],v[28],v[37],v[38],v[39],v[40],t[12])
    fill(v[27],v[28],v[39],v[40],v[29],v[30],t[12])
    fill(v[31],v[32],v[41],v[42],v[43],v[44],t[9])
    fill(v[31],v[32],v[43],v[44],v[33],v[34],t[9])
    fill(v[33],v[34],v[43],v[44],v[45],v[46],t[10])
    fill(v[33],v[34],v[45],v[46],v[35],v[36],t[10])
    fill(v[35],v[36],v[45],v[46],v[47],v[48],t[11])
    fill(v[35],v[36],v[47],v[48],v[37],v[38],t[11])
    fill(v[37],v[38],v[47],v[48],v[49],v[50],t[12])
    fill(v[37],v[38],v[49],v[50],v[39],v[40],t[12])
    fill(v[41],v[42],v[51],v[52],v[53],v[54],t[9])
    fill(v[41],v[42],v[53],v[54],v[43],v[44],t[9])
    fill(v[43],v[44],v[53],v[54],v[55],v[56],t[10])
    fill(v[43],v[44],v[55],v[56],v[45],v[46],t[10])
    fill(v[45],v[46],v[55],v[56],v[57],v[58],t[11])
    fill(v[45],v[46],v[57],v[58],v[47],v[48],t[11])
    fill(v[47],v[48],v[57],v[58],v[59],v[60],t[12])
    fill(v[47],v[48],v[59],v[60],v[49],v[50],t[12])
    fill(v[51],v[52],v[61],v[62],v[63],v[64],t[9])
    fill(v[51],v[52],v[63],v[64],v[53],v[54],t[9])
    fill(v[53],v[54],v[63],v[64],v[65],v[66],t[10])
    fill(v[53],v[54],v[65],v[66],v[55],v[56],t[10])
    fill(v[55],v[56],v[65],v[66],v[67],v[68],t[11])
    fill(v[55],v[56],v[67],v[68],v[57],v[58],t[11])
    fill(v[57],v[58],v[67],v[68],v[69],v[70],t[12])
    fill(v[57],v[58],v[69],v[70],v[59],v[60],t[12])
    fill(v[71],v[72],v[73],v[74],v[75],v[76],t[13])
    fill(v[77],v[78],v[79],v[80],v[81],v[82],t[14])
    fill(v[83],v[84],v[85],v[86],v[87],v[88],t[15])
    fill(v[89],v[90],v[91],v[92],v[93],v[94],t[16])
    fill(v[95],v[96],v[97],v[98],v[99],v[100],t[17])
    fill(v[101],v[102],v[103],v[104],v[105],v[106],t[18])
    fill(v[107],v[108],v[109],v[110],v[111],v[112],t[19])
    fill(v[113],v[114],v[115],v[116],v[117],v[118],t[20])
    line(v[119],v[120],v[121],v[122],70,250,51,164,b,t[21])
    if v[123]>54 and v[123]<265 and v[124]>35 and v[124]<179 then mask(mist,v[123]-15,v[124]-15,t[22]) end
    if v[123]>60 and v[123]<259 and v[124]>41 and v[124]<173 then mask(boroughs,v[123]-9,v[124]-9,t[23]) end
    line(v[125],v[126],v[127],v[128],70,250,51,164,b,t[21])
    if v[129]>54 and v[129]<265 and v[130]>35 and v[130]<179 then mask(mist,v[129]-15,v[130]-15,t[22]) end
    if v[129]>60 and v[129]<259 and v[130]>41 and v[130]<173 then mask(boroughs,v[129]-9,v[130]-9,t[23]) end
    line(v[131],v[132],v[133],v[134],70,250,51,164,b,t[21])
    if v[135]>54 and v[135]<265 and v[136]>35 and v[136]<179 then mask(mist,v[135]-15,v[136]-15,t[22]) end
    if v[135]>60 and v[135]<259 and v[136]>41 and v[136]<173 then mask(boroughs,v[135]-9,v[136]-9,t[23]) end
    line(v[137],v[138],v[139],v[140],70,250,51,164,b,t[21])
    if v[141]>54 and v[141]<265 and v[142]>35 and v[142]<179 then mask(mist,v[141]-15,v[142]-15,t[22]) end
    if v[141]>60 and v[141]<259 and v[142]>41 and v[142]<173 then mask(boroughs,v[141]-9,v[142]-9,t[23]) end
    line(v[143],v[144],v[145],v[146],70,250,51,164,b,t[21])
    if v[147]>54 and v[147]<265 and v[148]>35 and v[148]<179 then mask(mist,v[147]-15,v[148]-15,t[22]) end
    if v[147]>60 and v[147]<259 and v[148]>41 and v[148]<173 then mask(boroughs,v[147]-9,v[148]-9,t[23]) end
    line(v[149],v[150],v[151],v[152],70,250,51,164,b,t[21])
    if v[153]>54 and v[153]<265 and v[154]>35 and v[154]<179 then mask(mist,v[153]-15,v[154]-15,t[22]) end
    if v[153]>60 and v[153]<259 and v[154]>41 and v[154]<173 then mask(boroughs,v[153]-9,v[154]-9,t[23]) end
    line(v[155],v[156],v[157],v[158],70,250,51,164,b,t[21])
    if v[159]>54 and v[159]<265 and v[160]>35 and v[160]<179 then mask(mist,v[159]-15,v[160]-15,t[22]) end
    if v[159]>60 and v[159]<259 and v[160]>41 and v[160]<173 then mask(boroughs,v[159]-9,v[160]-9,t[23]) end
    line(v[161],v[162],v[163],v[164],70,250,51,164,b,t[21])
    if v[165]>54 and v[165]<265 and v[166]>35 and v[166]<179 then mask(mist,v[165]-15,v[166]-15,t[22]) end
    if v[165]>60 and v[165]<259 and v[166]>41 and v[166]<173 then mask(boroughs,v[165]-9,v[166]-9,t[23]) end
    line(v[167],v[168],v[169],v[170],70,250,51,164,b,t[21])
    if v[171]>54 and v[171]<265 and v[172]>35 and v[172]<179 then mask(mist,v[171]-15,v[172]-15,t[22]) end
    if v[171]>60 and v[171]<259 and v[172]>41 and v[172]<173 then mask(boroughs,v[171]-9,v[172]-9,t[23]) end
    line(v[173],v[174],v[175],v[176],70,250,51,164,b,t[21])
    if v[177]>54 and v[177]<265 and v[178]>35 and v[178]<179 then mask(mist,v[177]-15,v[178]-15,t[22]) end
    if v[177]>60 and v[177]<259 and v[178]>41 and v[178]<173 then mask(boroughs,v[177]-9,v[178]-9,t[23]) end
    line(v[179],v[180],v[181],v[182],70,250,51,164,b,t[21])
    if v[183]>54 and v[183]<265 and v[184]>35 and v[184]<179 then mask(mist,v[183]-15,v[184]-15,t[22]) end
    if v[183]>60 and v[183]<259 and v[184]>41 and v[184]<173 then mask(boroughs,v[183]-9,v[184]-9,t[23]) end
    line(v[185],v[186],v[187],v[188],70,250,51,164,b,t[21])
    if v[189]>54 and v[189]<265 and v[190]>35 and v[190]<179 then mask(mist,v[189]-15,v[190]-15,t[22]) end
    if v[189]>60 and v[189]<259 and v[190]>41 and v[190]<173 then mask(boroughs,v[189]-9,v[190]-9,t[23]) end
    if v[191]>63 and v[191]<256 and v[192]>44 and v[192]<170 then mask(curtain,v[191]-6,v[192]-6,t[24]) end
    if v[191]>64 and v[191]<255 and v[192]>45 and v[192]<169 then mask(core,v[191]-5,v[192]-5,t[phase]) end
    if v[193]>63 and v[193]<256 and v[194]>44 and v[194]<170 then mask(curtain,v[193]-6,v[194]-6,t[24]) end
    if v[193]>64 and v[193]<255 and v[194]>45 and v[194]<169 then mask(core,v[193]-5,v[194]-5,t[phase]) end
    if v[195]>63 and v[195]<256 and v[196]>44 and v[196]<170 then mask(curtain,v[195]-6,v[196]-6,t[24]) end
    if v[195]>64 and v[195]<255 and v[196]>45 and v[196]<169 then mask(core,v[195]-5,v[196]-5,t[phase]) end
    if v[153]>63 and v[153]<256 and v[154]>44 and v[154]<170 then mask(curtain,v[153]-6,v[154]-6,t[24]) end
    if v[153]>64 and v[153]<255 and v[154]>45 and v[154]<169 then mask(core,v[153]-5,v[154]-5,t[phase]) end
    if v[197]>63 and v[197]<256 and v[198]>44 and v[198]<170 then mask(curtain,v[197]-6,v[198]-6,t[24]) end
    if v[197]>64 and v[197]<255 and v[198]>45 and v[198]<169 then mask(core,v[197]-5,v[198]-5,t[phase]) end
    if v[199]>63 and v[199]<256 and v[200]>44 and v[200]<170 then mask(curtain,v[199]-6,v[200]-6,t[24]) end
    if v[199]>64 and v[199]<255 and v[200]>45 and v[200]<169 then mask(core,v[199]-5,v[200]-5,t[phase]) end
    if v[201]>54 and v[201]<265 and v[202]>35 and v[202]<179 then mask(mist,v[201]-15,v[202]-15,t[25]) end
    if v[201]>60 and v[201]<259 and v[202]>41 and v[202]<173 then mask(town,v[201]-9,v[202]-9,t[26]) end
    if v[203]>54 and v[203]<265 and v[204]>35 and v[204]<179 then mask(mist,v[203]-15,v[204]-15,t[25]) end
    if v[203]>60 and v[203]<259 and v[204]>41 and v[204]<173 then mask(town,v[203]-9,v[204]-9,t[26]) end
    if v[205]>54 and v[205]<265 and v[206]>35 and v[206]<179 then mask(mist,v[205]-15,v[206]-15,t[25]) end
    if v[205]>60 and v[205]<259 and v[206]>41 and v[206]<173 then mask(town,v[205]-9,v[206]-9,t[26]) end
    if v[207]>43 and v[207]<276 and v[208]>25 and v[208]<190 then mask(haze,v[207]-26,v[208]-26,t[27]) end
    if v[207]>54 and v[207]<265 and v[208]>35 and v[208]<179 then mask(mist,v[207]-15,v[208]-15,t[28]) end
    if v[207]>55 and v[207]<264 and v[208]>36 and v[208]<178 then mask(flare,v[207]-14,v[208]-14,t[29]) end
    if v[209]>65 and v[209]<254 and v[210]>46 and v[210]<168 then mask(guideStar,v[209]-4,v[210]-4,t[30]) end
  end,108,82}
terrain[5]={
  "\20\105\73\111\73\130\20\130\88\109\88\130\112\122\112\130\122\119\122\130\133\124\133\130\236\109\236\130\18\98\36\112\36\130\18\130\60\104\60\130\79\119\79\130\90\116\90\130\95\122\95\130\113\130\135\130\176\84\176\130\183\91\183\130\187\95\187\130\195\105\195\130\202\100\202\130\213\118\213\130\238\110\238\130\164\101\161\114\146\127\170\113\163\126\178\103\172\117\182\91\185\105\181\98\194\114\186\102\204\112\196\108\72\114\70\120\63\116\66\122\99\126\167\99\170\93\174\95\171\104\179\89\156\110\158\109\184\100\184\103\199\104\65\110\66\112\175\89\167\115\172\93\166\102\166\99\161\107\155\111\146\117\159\109\158\114\184\99\191\101\197\114\201\105\55\108\59\106\64\115\78\115\28\115\77\122\77\133\28\133\113\133\156\126\156\133\183\121\183\133\200\112\200\133\237\115\237\133\173\88\57\133\84\135\162\134\179\137\196\139\66\134\73\144\89\148\147\141\32\135\114\148\79\146\225\133\138\144\194\141\29\143\107\173\21\173\225\140\151\165\234\178",
  {rgb(0x713a44),rgb(0x8b4242),rgb(0xa44848),rgb(0xc15c4d),rgb(0xfa8968),rgb(0xc15c4d),rgb(0xa44848),rgb(0x8b4242),rgb(0x7c3e53),rgb(0x4e2c48),rgb(0x582b42),rgb(0x1c1c37),rgb(0x12162b),rgb(0x35243e),rgb(0xa55360),rgb(0xffba91),rgb(0xfff3dc),rgb(0xff906b),rgb(0x111328),rgb(0x15192d),rgb(0x101328),rgb(0xffd0b8),rgb(0xfa6520),rgb(0xc56855),rgb(0x1b1529),rgb(0x22172e),rgb(0x100e1f),rgb(0x0c1021)},
  function(v,t,roll,s,c,phase)
    local fill,line,pt,b=tri,clip,rect,SOLID
    fill(v[1],v[2],v[3],v[4],v[5],v[6],t[9])
    fill(v[1],v[2],v[5],v[6],v[7],v[8],t[9])
    fill(v[3],v[4],v[9],v[10],v[11],v[12],t[10])
    fill(v[3],v[4],v[11],v[12],v[5],v[6],t[10])
    fill(v[9],v[10],v[13],v[14],v[15],v[16],t[11])
    fill(v[9],v[10],v[15],v[16],v[11],v[12],t[11])
    fill(v[13],v[14],v[17],v[18],v[19],v[20],t[9])
    fill(v[13],v[14],v[19],v[20],v[15],v[16],t[9])
    fill(v[17],v[18],v[21],v[22],v[23],v[24],t[10])
    fill(v[17],v[18],v[23],v[24],v[19],v[20],t[10])
    fill(v[21],v[22],v[25],v[26],v[27],v[28],t[11])
    fill(v[21],v[22],v[27],v[28],v[23],v[24],t[11])
    fill(v[29],v[30],v[31],v[32],v[33],v[34],t[12])
    fill(v[29],v[30],v[33],v[34],v[35],v[36],t[12])
    fill(v[31],v[32],v[37],v[38],v[39],v[40],t[13])
    fill(v[31],v[32],v[39],v[40],v[33],v[34],t[13])
    fill(v[37],v[38],v[41],v[42],v[43],v[44],t[14])
    fill(v[37],v[38],v[43],v[44],v[39],v[40],t[14])
    fill(v[41],v[42],v[45],v[46],v[47],v[48],t[12])
    fill(v[41],v[42],v[47],v[48],v[43],v[44],t[12])
    fill(v[45],v[46],v[49],v[50],v[51],v[52],t[13])
    fill(v[45],v[46],v[51],v[52],v[47],v[48],t[13])
    fill(v[49],v[50],v[53],v[54],v[53],v[54],t[14])
    fill(v[49],v[50],v[53],v[54],v[51],v[52],t[14])
    fill(v[53],v[54],v[55],v[56],v[55],v[56],t[12])
    fill(v[53],v[54],v[55],v[56],v[53],v[54],t[12])
    fill(v[55],v[56],v[57],v[58],v[59],v[60],t[13])
    fill(v[55],v[56],v[59],v[60],v[55],v[56],t[13])
    fill(v[57],v[58],v[61],v[62],v[63],v[64],t[14])
    fill(v[57],v[58],v[63],v[64],v[59],v[60],t[14])
    fill(v[61],v[62],v[65],v[66],v[67],v[68],t[12])
    fill(v[61],v[62],v[67],v[68],v[63],v[64],t[12])
    fill(v[65],v[66],v[69],v[70],v[71],v[72],t[13])
    fill(v[65],v[66],v[71],v[72],v[67],v[68],t[13])
    fill(v[69],v[70],v[73],v[74],v[75],v[76],t[14])
    fill(v[69],v[70],v[75],v[76],v[71],v[72],t[14])
    fill(v[73],v[74],v[77],v[78],v[79],v[80],t[12])
    fill(v[73],v[74],v[79],v[80],v[75],v[76],t[12])
    fill(v[77],v[78],v[81],v[82],v[83],v[84],t[13])
    fill(v[77],v[78],v[83],v[84],v[79],v[80],t[13])
    fill(v[57],v[58],v[85],v[86],v[55],v[56],t[15])
    line(v[57],v[58],v[85],v[86],70,250,51,164,b,t[16])
    fill(v[85],v[86],v[87],v[88],v[89],v[90],t[15])
    line(v[85],v[86],v[87],v[88],70,250,51,164,b,t[16])
    fill(v[57],v[58],v[91],v[92],v[93],v[94],t[15])
    line(v[57],v[58],v[91],v[92],70,250,51,164,b,t[16])
    fill(v[57],v[58],v[95],v[96],v[97],v[98],t[15])
    line(v[57],v[58],v[95],v[96],70,250,51,164,b,t[16])
    fill(v[99],v[100],v[101],v[102],v[103],v[104],t[15])
    line(v[99],v[100],v[101],v[102],70,250,51,164,b,t[16])
    fill(v[65],v[66],v[105],v[106],v[107],v[108],t[15])
    line(v[65],v[66],v[105],v[106],70,250,51,164,b,t[16])
    fill(v[73],v[74],v[109],v[110],v[111],v[112],t[15])
    line(v[73],v[74],v[109],v[110],70,250,51,164,b,t[16])
    fill(v[37],v[38],v[113],v[114],v[115],v[116],t[15])
    line(v[37],v[38],v[113],v[114],70,250,51,164,b,t[16])
    fill(v[37],v[38],v[117],v[118],v[119],v[120],t[15])
    line(v[37],v[38],v[117],v[118],70,250,51,164,b,t[16])
    fill(v[45],v[46],v[49],v[50],v[121],v[122],t[15])
    line(v[45],v[46],v[49],v[50],70,250,51,164,b,t[16])
    fill(v[57],v[58],v[123],v[124],v[125],v[126],t[17])
    fill(v[57],v[58],v[127],v[128],v[129],v[130],t[17])
    fill(v[57],v[58],v[61],v[62],v[131],v[132],t[17])
    fill(v[85],v[86],v[133],v[134],v[135],v[136],t[17])
    fill(v[65],v[66],v[137],v[138],v[139],v[140],t[17])
    fill(v[73],v[74],v[69],v[70],v[141],v[142],t[17])
    fill(v[37],v[38],v[143],v[144],v[145],v[146],t[17])
    line(v[147],v[148],v[149],v[150],70,250,51,164,b,t[18])
    line(v[151],v[152],v[153],v[154],70,250,51,164,b,t[18])
    line(v[155],v[156],v[157],v[158],70,250,51,164,b,t[18])
    line(v[159],v[160],v[161],v[162],70,250,51,164,b,t[18])
    line(v[163],v[164],v[165],v[166],70,250,51,164,b,t[18])
    line(v[61],v[62],v[167],v[168],70,250,51,164,b,t[18])
    line(v[169],v[170],v[171],v[172],70,250,51,164,b,t[18])
    line(v[73],v[74],v[173],v[174],70,250,51,164,b,t[18])
    line(v[37],v[38],v[175],v[176],70,250,51,164,b,t[18])
    line(v[177],v[178],v[179],v[180],70,250,51,164,b,t[18])
    line(v[3],v[4],v[181],v[182],70,250,51,164,b,t[18])
    fill(v[183],v[184],v[185],v[186],v[187],v[188],t[19])
    fill(v[183],v[184],v[187],v[188],v[189],v[190],t[19])
    fill(v[185],v[186],v[191],v[192],v[191],v[192],t[20])
    fill(v[185],v[186],v[191],v[192],v[187],v[188],t[20])
    fill(v[191],v[192],v[193],v[194],v[195],v[196],t[21])
    fill(v[191],v[192],v[195],v[196],v[191],v[192],t[21])
    fill(v[193],v[194],v[197],v[198],v[199],v[200],t[19])
    fill(v[193],v[194],v[199],v[200],v[195],v[196],t[19])
    fill(v[197],v[198],v[201],v[202],v[203],v[204],t[20])
    fill(v[197],v[198],v[203],v[204],v[199],v[200],t[20])
    fill(v[201],v[202],v[205],v[206],v[207],v[208],t[21])
    fill(v[201],v[202],v[207],v[208],v[203],v[204],t[21])
    if v[57]>65 and v[57]<254 and v[58]>46 and v[58]<168 then mask(guideStar,v[57]-4,v[58]-4,t[22]) end
    if v[209]>54 and v[209]<265 and v[210]>35 and v[210]<179 then mask(mist,v[209]-15,v[210]-15,t[23]) end
    if v[211]>54 and v[211]<265 and v[212]>35 and v[212]<179 then mask(mist,v[211]-15,v[212]-15,t[phase]) end
    if v[213]>54 and v[213]<265 and v[214]>35 and v[214]<179 then mask(mist,v[213]-15,v[214]-15,t[phase]) end
    if v[215]>54 and v[215]<265 and v[216]>35 and v[216]<179 then mask(mist,v[215]-15,v[216]-15,t[phase]) end
    if v[217]>54 and v[217]<265 and v[218]>35 and v[218]<179 then mask(mist,v[217]-15,v[218]-15,t[phase]) end
    if v[219]>54 and v[219]<265 and v[220]>35 and v[220]<179 then mask(mist,v[219]-15,v[220]-15,t[phase]) end
    local wind=ripples[((roll/18+.5)//1)%10+1]
    if v[211]>59 and v[211]<260 and v[212]>40 and v[212]<174 then mask(wind,v[211]-10,v[212]-10,t[24]) end
    if v[221]>59 and v[221]<260 and v[222]>40 and v[222]<174 then mask(wind,v[221]-10,v[222]-10,t[24]) end
    if v[213]>59 and v[213]<260 and v[214]>40 and v[214]<174 then mask(wind,v[213]-10,v[214]-10,t[24]) end
    if v[223]>59 and v[223]<260 and v[224]>40 and v[224]<174 then mask(wind,v[223]-10,v[224]-10,t[24]) end
    if v[225]>59 and v[225]<260 and v[226]>40 and v[226]<174 then mask(wind,v[225]-10,v[226]-10,t[24]) end
    if v[217]>59 and v[217]<260 and v[218]>40 and v[218]<174 then mask(wind,v[217]-10,v[218]-10,t[24]) end
    if v[215]>59 and v[215]<260 and v[216]>40 and v[216]<174 then mask(wind,v[215]-10,v[216]-10,t[24]) end
    if v[219]>59 and v[219]<260 and v[220]>40 and v[220]<174 then mask(wind,v[219]-10,v[220]-10,t[24]) end
    if v[227]>59 and v[227]<260 and v[228]>40 and v[228]<174 then mask(wind,v[227]-10,v[228]-10,t[24]) end
    fill(v[229],v[230],v[231],v[232],v[233],v[234],t[25])
    fill(v[235],v[236],v[237],v[238],v[239],v[240],t[26])
    fill(v[241],v[242],v[243],v[244],v[245],v[246],t[27])
    fill(v[247],v[248],v[249],v[250],v[251],v[252],t[28])
  end,110,50}
terrain[6]={
  "\171\90\161\108\164\102\159\93\136\128\142\128\173\87\150\128\156\128\149\98\126\128\132\128\104\105\98\128\110\128\115\115\109\128\121\128\132\118\138\128\144\110\158\116\152\128\164\128\20\115\106\124\106\132\20\132\120\128\120\132\142\132\166\124\166\132\236\116\236\132\54\81\34\131\74\131\34\112\74\112\64\104\54\101\79\96\63\131\95\131\63\117\95\117\87\112\79\109\96\110\86\131\106\131\86\122\106\122\101\119\96\116\168\112\158\131\178\131\158\122\178\122\163\120\168\117\188\98\174\131\202\131\174\118\202\118\181\113\188\110\210\83\186\131\234\131\186\113\234\113\198\105\210\102\43\133\55\133\50\27\48\27\49\94\49\88\64\78\56\82\49\71\73\133\79\133\77\52\75\52\76\94\76\88\91\78\83\82\76\71\182\133\186\133\185\45\183\45\184\94\184\88\169\78\176\82\184\71\199\133\209\133\205\29\203\29\204\94\204\88\189\78\196\82\204\71\30\128\116\134\26\162\224\128\146\134\232\172\46\137\118\163\20\194\212\144\148\164\238\202\141\128\118\142\127\142\145\151\132\151\69\183\104\183\140\129\121\144\72\139\85\137\100\134\167\136\180\140\197\144\74\133\62\138\82\121\169\134\201\146\188\125\139\129\141\129\131\132\137\132\127\137\131\137\117\142\128\146\134\146\131\150\143\150\126\153\140\153\115\160\127\160\115\163\119\163\128\128",
  {rgb(0x97813a),rgb(0xb59a44),rgb(0xd3b962),rgb(0xeacb70),rgb(0xf1db8b),rgb(0xeacb70),rgb(0xd3b962),rgb(0xb59a44),rgb(0xffeb89),rgb(0xffef89),rgb(0xffffde),rgb(0xadba74),rgb(0x546d48),rgb(0x253f30),rgb(0x385036),rgb(0x0e241a),rgb(0x6f9a46),rgb(0x193524),rgb(0x041710),rgb(0x081d17),rgb(0x10261b),rgb(0x0a1a17),rgb(0x081916),rgb(0x8a994f),rgb(0x4d632e),rgb(0x283e25),rgb(0xfffa8a),rgb(0xe0ed74),rgb(0x789431),rgb(0xc1cc70),rgb(0x576837)},
  function(v,t,roll,s,c,phase)
    local fill,line,pt,b=tri,clip,rect,SOLID
    if v[1]>43 and v[1]<276 and v[2]>25 and v[2]<190 then mask(haze,v[1]-26,v[2]-26,t[9]) end
    if v[3]>43 and v[3]<276 and v[4]>25 and v[4]<190 then mask(haze,v[3]-26,v[4]-26,t[10]) end
    if v[5]>54 and v[5]<265 and v[6]>35 and v[6]<179 then mask(mist,v[5]-15,v[6]-15,t[11]) end
    fill(v[7],v[8],v[9],v[10],v[11],v[12],t[12])
    fill(v[13],v[14],v[15],v[16],v[17],v[18],t[12])
    fill(v[19],v[20],v[21],v[22],v[23],v[24],t[12])
    fill(v[25],v[26],v[27],v[28],v[29],v[30],t[13])
    fill(v[31],v[32],v[33],v[34],v[35],v[36],t[13])
    fill(v[37],v[38],v[21],v[22],v[39],v[40],t[13])
    fill(v[41],v[42],v[39],v[40],v[15],v[16],t[13])
    fill(v[43],v[44],v[45],v[46],v[47],v[48],t[13])
    fill(v[49],v[50],v[51],v[52],v[53],v[54],t[14])
    fill(v[49],v[50],v[53],v[54],v[55],v[56],t[14])
    fill(v[51],v[52],v[57],v[58],v[59],v[60],t[15])
    fill(v[51],v[52],v[59],v[60],v[53],v[54],t[15])
    fill(v[57],v[58],v[11],v[12],v[61],v[62],t[14])
    fill(v[57],v[58],v[61],v[62],v[59],v[60],t[14])
    fill(v[11],v[12],v[63],v[64],v[65],v[66],t[15])
    fill(v[11],v[12],v[65],v[66],v[61],v[62],t[15])
    fill(v[63],v[64],v[67],v[68],v[69],v[70],t[14])
    fill(v[63],v[64],v[69],v[70],v[65],v[66],t[14])
    fill(v[71],v[72],v[73],v[74],v[75],v[76],t[16])
    fill(v[71],v[72],v[77],v[78],v[79],v[80],t[16])
    line(v[71],v[72],v[81],v[82],70,250,51,164,b,t[17])
    if v[83]>62 and v[83]<257 and v[84]>43 and v[84]<171 then mask(leaves,v[83]-7,v[84]-7,t[16]) end
    if v[71]>62 and v[71]<257 and v[72]>43 and v[72]<171 then mask(leaves,v[71]-7,v[72]-7,t[16]) end
    fill(v[85],v[86],v[87],v[88],v[89],v[90],t[16])
    fill(v[85],v[86],v[91],v[92],v[93],v[94],t[16])
    line(v[85],v[86],v[95],v[96],70,250,51,164,b,t[17])
    if v[97]>62 and v[97]<257 and v[98]>43 and v[98]<171 then mask(leaves,v[97]-7,v[98]-7,t[16]) end
    if v[85]>62 and v[85]<257 and v[86]>43 and v[86]<171 then mask(leaves,v[85]-7,v[86]-7,t[16]) end
    fill(v[99],v[100],v[101],v[102],v[103],v[104],t[18])
    fill(v[99],v[100],v[105],v[106],v[107],v[108],t[18])
    line(v[99],v[100],v[109],v[110],70,250,51,164,b,t[17])
    if v[111]>62 and v[111]<257 and v[112]>43 and v[112]<171 then mask(leaves,v[111]-7,v[112]-7,t[18]) end
    if v[99]>62 and v[99]<257 and v[100]>43 and v[100]<171 then mask(leaves,v[99]-7,v[100]-7,t[18]) end
    fill(v[113],v[114],v[115],v[116],v[117],v[118],t[18])
    fill(v[113],v[114],v[119],v[120],v[121],v[122],t[18])
    line(v[113],v[114],v[123],v[124],70,250,51,164,b,t[17])
    if v[125]>62 and v[125]<257 and v[126]>43 and v[126]<171 then mask(leaves,v[125]-7,v[126]-7,t[18]) end
    if v[113]>62 and v[113]<257 and v[114]>43 and v[114]<171 then mask(leaves,v[113]-7,v[114]-7,t[18]) end
    fill(v[127],v[128],v[129],v[130],v[131],v[132],t[16])
    fill(v[127],v[128],v[133],v[134],v[135],v[136],t[16])
    line(v[127],v[128],v[137],v[138],70,250,51,164,b,t[17])
    if v[139]>62 and v[139]<257 and v[140]>43 and v[140]<171 then mask(leaves,v[139]-7,v[140]-7,t[16]) end
    if v[127]>62 and v[127]<257 and v[128]>43 and v[128]<171 then mask(leaves,v[127]-7,v[128]-7,t[16]) end
    fill(v[141],v[142],v[143],v[144],v[145],v[146],t[16])
    fill(v[141],v[142],v[147],v[148],v[149],v[150],t[16])
    line(v[141],v[142],v[151],v[152],70,250,51,164,b,t[17])
    if v[153]>62 and v[153]<257 and v[154]>43 and v[154]<171 then mask(leaves,v[153]-7,v[154]-7,t[16]) end
    if v[141]>62 and v[141]<257 and v[142]>43 and v[142]<171 then mask(leaves,v[141]-7,v[142]-7,t[16]) end
    fill(v[155],v[156],v[157],v[158],v[159],v[160],t[19])
    fill(v[155],v[156],v[159],v[160],v[161],v[162],t[19])
    fill(v[163],v[164],v[165],v[166],v[167],v[168],t[19])
    if v[167]>62 and v[167]<257 and v[168]>43 and v[168]<171 then mask(leaves,v[167]-7,v[168]-7,t[19]) end
    if v[169]>62 and v[169]<257 and v[170]>43 and v[170]<171 then mask(leaves,v[169]-7,v[170]-7,t[19]) end
    if v[165]>62 and v[165]<257 and v[166]>43 and v[166]<171 then mask(leaves,v[165]-7,v[166]-7,t[19]) end
    if v[171]>62 and v[171]<257 and v[172]>43 and v[172]<171 then mask(leaves,v[171]-7,v[172]-7,t[19]) end
    fill(v[173],v[174],v[175],v[176],v[177],v[178],t[19])
    fill(v[173],v[174],v[177],v[178],v[179],v[180],t[19])
    fill(v[181],v[182],v[183],v[184],v[185],v[186],t[19])
    if v[185]>62 and v[185]<257 and v[186]>43 and v[186]<171 then mask(leaves,v[185]-7,v[186]-7,t[19]) end
    if v[187]>62 and v[187]<257 and v[188]>43 and v[188]<171 then mask(leaves,v[187]-7,v[188]-7,t[19]) end
    if v[183]>62 and v[183]<257 and v[184]>43 and v[184]<171 then mask(leaves,v[183]-7,v[184]-7,t[19]) end
    if v[189]>62 and v[189]<257 and v[190]>43 and v[190]<171 then mask(leaves,v[189]-7,v[190]-7,t[19]) end
    fill(v[191],v[192],v[193],v[194],v[195],v[196],t[19])
    fill(v[191],v[192],v[195],v[196],v[197],v[198],t[19])
    fill(v[199],v[200],v[201],v[202],v[203],v[204],t[19])
    if v[203]>62 and v[203]<257 and v[204]>43 and v[204]<171 then mask(leaves,v[203]-7,v[204]-7,t[19]) end
    if v[205]>62 and v[205]<257 and v[206]>43 and v[206]<171 then mask(leaves,v[205]-7,v[206]-7,t[19]) end
    if v[201]>62 and v[201]<257 and v[202]>43 and v[202]<171 then mask(leaves,v[201]-7,v[202]-7,t[19]) end
    if v[207]>62 and v[207]<257 and v[208]>43 and v[208]<171 then mask(leaves,v[207]-7,v[208]-7,t[19]) end
    fill(v[209],v[210],v[211],v[212],v[213],v[214],t[19])
    fill(v[209],v[210],v[213],v[214],v[215],v[216],t[19])
    fill(v[217],v[218],v[219],v[220],v[221],v[222],t[19])
    if v[221]>62 and v[221]<257 and v[222]>43 and v[222]<171 then mask(leaves,v[221]-7,v[222]-7,t[19]) end
    if v[223]>62 and v[223]<257 and v[224]>43 and v[224]<171 then mask(leaves,v[223]-7,v[224]-7,t[19]) end
    if v[219]>62 and v[219]<257 and v[220]>43 and v[220]<171 then mask(leaves,v[219]-7,v[220]-7,t[19]) end
    if v[225]>62 and v[225]<257 and v[226]>43 and v[226]<171 then mask(leaves,v[225]-7,v[226]-7,t[19]) end
    fill(v[227],v[228],v[229],v[230],v[231],v[232],t[20])
    fill(v[233],v[234],v[235],v[236],v[237],v[238],t[21])
    fill(v[239],v[240],v[241],v[242],v[243],v[244],t[22])
    fill(v[245],v[246],v[247],v[248],v[249],v[250],t[23])
    fill(v[251],v[252],v[253],v[254],v[255],v[256],t[24])
    fill(v[251],v[252],v[9],v[10],v[253],v[254],t[24])
    fill(v[253],v[254],v[255],v[256],v[257],v[258],t[25])
    fill(v[253],v[254],v[257],v[258],v[259],v[260],t[25])
    fill(v[257],v[258],v[259],v[260],v[261],v[262],t[26])
    fill(v[257],v[258],v[261],v[262],v[263],v[264],t[26])
    if v[265]>54 and v[265]<265 and v[266]>35 and v[266]<179 then mask(mist,v[265]-15,v[266]-15,t[27]) end
    if v[267]>43 and v[267]<276 and v[268]>25 and v[268]<190 then mask(haze,v[267]-26,v[268]-26,t[28]) end
    if v[269]>60 and v[269]<259 and v[270]>41 and v[270]<173 then mask(boroughs,v[269]-9,v[270]-9,t[29]) end
    if v[271]>60 and v[271]<259 and v[272]>41 and v[272]<173 then mask(boroughs,v[271]-9,v[272]-9,t[29]) end
    if v[273]>60 and v[273]<259 and v[274]>41 and v[274]<173 then mask(boroughs,v[273]-9,v[274]-9,t[29]) end
    if v[275]>60 and v[275]<259 and v[276]>41 and v[276]<173 then mask(boroughs,v[275]-9,v[276]-9,t[29]) end
    if v[277]>60 and v[277]<259 and v[278]>41 and v[278]<173 then mask(boroughs,v[277]-9,v[278]-9,t[29]) end
    if v[279]>60 and v[279]<259 and v[280]>41 and v[280]<173 then mask(boroughs,v[279]-9,v[280]-9,t[29]) end
    if v[281]>65 and v[281]<254 and v[282]>46 and v[282]<168 then mask(guideStar,v[281]-4,v[282]-4,t[phase]) end
    if v[283]>65 and v[283]<254 and v[284]>46 and v[284]<168 then mask(guideStar,v[283]-4,v[284]-4,t[phase]) end
    if v[285]>65 and v[285]<254 and v[286]>46 and v[286]<168 then mask(guideStar,v[285]-4,v[286]-4,t[phase]) end
    if v[287]>65 and v[287]<254 and v[288]>46 and v[288]<168 then mask(guideStar,v[287]-4,v[288]-4,t[phase]) end
    if v[289]>65 and v[289]<254 and v[290]>46 and v[290]<168 then mask(guideStar,v[289]-4,v[290]-4,t[phase]) end
    if v[291]>65 and v[291]<254 and v[292]>46 and v[292]<168 then mask(guideStar,v[291]-4,v[292]-4,t[phase]) end
    line(v[293],v[294],v[295],v[296],70,250,51,164,b,t[30])
    line(v[297],v[298],v[299],v[300],70,250,51,164,b,t[30])
    line(v[301],v[302],v[303],v[304],70,250,51,164,b,t[30])
    line(v[305],v[306],v[255],v[256],70,250,51,164,b,t[30])
    line(v[307],v[308],v[309],v[310],70,250,51,164,b,t[30])
    line(v[311],v[312],v[313],v[314],70,250,51,164,b,t[31])
    line(v[315],v[316],v[317],v[318],70,250,51,164,b,t[31])
    line(v[319],v[320],v[321],v[322],70,250,51,164,b,t[31])
    line(v[323],v[324],v[325],v[326],70,250,51,164,b,t[31])
  end,110,101}
end
terrain[1]={
  "\23\94\30\87\36\82\42\80\46\82\52\88\59\95\64\97\71\96\76\95\82\95\88\98\96\103\100\103\106\99\112\93\120\86\126\84\131\83\138\85\144\88\149\91\156\95\161\97\168\97\174\97\179\97\185\99\190\101\197\101\203\97\210\88\214\83\220\80\228\84\232\88\16\117\16\128\39\128\39\108\48\128\48\121\42\112\41\109\56\128\56\116\62\128\62\119\59\120\58\117\70\128\70\112\76\128\76\119\73\116\72\113\81\128\81\118\93\128\157\128\172\121\172\128\177\128\177\123\190\128\190\117\187\121\188\118\193\128\193\119\206\128\206\112\203\116\204\113\215\128\215\121\231\128\231\114\228\118\229\115",
  {rgb(0x08172c),rgb(0x235577),rgb(0x9bdcef),rgb(0x1c405d),rgb(0x07132c),rgb(0xb1f3f4)},
  function(v,t,roll,s,c)
    local fill,line,pt,b=tri,clip,rect,SOLID
    local tex=beams[((roll/18+.5)//1)%10+1]
    local dx,dy=(-s*6+.5)//1-10,(-c*6+.5)//1-10
    local tail,edge,tint=veil[1],veil[2],veil[3]
    local a,b
    for i=1,71,2 do
      local x,y=v[i],v[i+1]
      if x>51 and x<269 and y>33 and y<182 then
        mask(tex,x+dx,y+dy,(i<27 or i>54) and tail or tint)
        if i%8==1 then mask(mist,x-15,y-15,tail) end
        mask(curtain,x-6,y-6,edge)
      end
      if a then line(a,b,x,y,70,250,51,164,SOLID,edge) end
      a,b=x,y
    end
    fill(v[73],v[74],v[75],v[76],v[77],v[78],t[1])
    fill(v[73],v[74],v[79],v[80],v[77],v[78],t[1])
    fill(v[79],v[80],v[77],v[78],v[81],v[82],t[2])
    fill(v[79],v[80],v[83],v[84],v[81],v[82],t[2])
    fill(v[79],v[80],v[85],v[86],v[87],v[88],t[3])
    fill(v[83],v[84],v[81],v[82],v[89],v[90],t[1])
    fill(v[83],v[84],v[91],v[92],v[89],v[90],t[1])
    fill(v[91],v[92],v[89],v[90],v[93],v[94],t[2])
    fill(v[91],v[92],v[95],v[96],v[93],v[94],t[2])
    fill(v[91],v[92],v[97],v[98],v[99],v[100],t[3])
    fill(v[95],v[96],v[93],v[94],v[101],v[102],t[1])
    fill(v[95],v[96],v[103],v[104],v[101],v[102],t[1])
    fill(v[103],v[104],v[101],v[102],v[105],v[106],t[2])
    fill(v[103],v[104],v[107],v[108],v[105],v[106],t[2])
    fill(v[103],v[104],v[109],v[110],v[111],v[112],t[3])
    fill(v[107],v[108],v[105],v[106],v[113],v[114],t[1])
    fill(v[107],v[108],v[115],v[116],v[113],v[114],t[1])
    fill(v[115],v[116],v[113],v[114],v[117],v[118],t[2])
    fill(v[119],v[120],v[121],v[122],v[123],v[124],t[4])
    fill(v[121],v[122],v[123],v[124],v[125],v[126],t[5])
    fill(v[121],v[122],v[127],v[128],v[125],v[126],t[5])
    fill(v[127],v[128],v[125],v[126],v[129],v[130],t[4])
    fill(v[127],v[128],v[131],v[132],v[129],v[130],t[4])
    fill(v[131],v[132],v[133],v[134],v[135],v[136],t[6])
    fill(v[131],v[132],v[129],v[130],v[137],v[138],t[5])
    fill(v[131],v[132],v[139],v[140],v[137],v[138],t[5])
    fill(v[139],v[140],v[137],v[138],v[141],v[142],t[4])
    fill(v[139],v[140],v[143],v[144],v[141],v[142],t[4])
    fill(v[143],v[144],v[145],v[146],v[147],v[148],t[6])
    fill(v[143],v[144],v[141],v[142],v[149],v[150],t[5])
    fill(v[143],v[144],v[151],v[152],v[149],v[150],t[5])
    fill(v[151],v[152],v[149],v[150],v[153],v[154],t[4])
    fill(v[151],v[152],v[155],v[156],v[153],v[154],t[4])
    fill(v[155],v[156],v[157],v[158],v[159],v[160],t[6])
  end,112,48}
terrain[2]={
  "\19\103\19\128\42\128\42\108\45\128\45\106\49\128\49\112\55\128\55\117\71\128\71\114\83\128\83\121\91\128\91\120\107\128\155\128\169\123\169\128\181\128\181\125\199\128\199\118\205\128\205\123\221\128\221\115\240\128\240\118\43\114\38\128\48\128\45\116\42\115\48\124\57\103\51\128\63\128\60\105\55\104\63\121\64\117\61\128\67\128\65\119\63\118\67\125\82\121\80\128\84\128\83\123\81\122\84\126\208\115\211\128\207\117\209\116\205\124\216\106\214\108\217\107\211\122\226\102\232\128\220\128\223\104\228\103\220\121\41\128\50\128\58\128\62\128\69\128\79\128\45\110\37\114\55\116\58\117\72\115\72\120\82\122\85\126\211\118\207\116\213\112\220\114\128\128",
  {rgb(0x583721),rgb(0x211718),rgb(0x080810),rgb(0x32201b),rgb(0x100f16),rgb(0xa87130),rgb(0xcd8936),rgb(0x55301a),rgb(0xf9b446)},
  function(v,t,roll,s,c)
    local fill,line,pt,b=tri,clip,rect,SOLID
    fill(v[1],v[2],v[3],v[4],v[5],v[6],t[1])
    fill(v[1],v[2],v[7],v[8],v[5],v[6],t[1])
    fill(v[7],v[8],v[5],v[6],v[9],v[10],t[2])
    fill(v[7],v[8],v[11],v[12],v[9],v[10],t[2])
    fill(v[11],v[12],v[9],v[10],v[13],v[14],t[1])
    fill(v[11],v[12],v[15],v[16],v[13],v[14],t[1])
    fill(v[15],v[16],v[13],v[14],v[17],v[18],t[1])
    fill(v[15],v[16],v[19],v[20],v[17],v[18],t[1])
    fill(v[19],v[20],v[17],v[18],v[21],v[22],t[2])
    fill(v[19],v[20],v[23],v[24],v[21],v[22],t[2])
    fill(v[23],v[24],v[21],v[22],v[25],v[26],t[1])
    fill(v[23],v[24],v[27],v[28],v[25],v[26],t[1])
    fill(v[27],v[28],v[25],v[26],v[29],v[30],t[2])
    fill(v[27],v[28],v[31],v[32],v[29],v[30],t[2])
    fill(v[31],v[32],v[29],v[30],v[33],v[34],t[1])
    fill(v[35],v[36],v[37],v[38],v[39],v[40],t[1])
    fill(v[37],v[38],v[39],v[40],v[41],v[42],t[2])
    fill(v[37],v[38],v[43],v[44],v[41],v[42],t[2])
    fill(v[43],v[44],v[41],v[42],v[45],v[46],t[1])
    fill(v[43],v[44],v[47],v[48],v[45],v[46],t[1])
    fill(v[47],v[48],v[45],v[46],v[49],v[50],t[2])
    fill(v[47],v[48],v[51],v[52],v[49],v[50],t[2])
    fill(v[51],v[52],v[49],v[50],v[53],v[54],t[1])
    fill(v[51],v[52],v[55],v[56],v[53],v[54],t[1])
    fill(v[55],v[56],v[53],v[54],v[57],v[58],t[2])
    fill(v[55],v[56],v[59],v[60],v[57],v[58],t[2])
    fill(v[61],v[62],v[63],v[64],v[65],v[66],t[3])
    fill(v[61],v[62],v[67],v[68],v[65],v[66],t[4])
    fill(v[61],v[62],v[69],v[70],v[63],v[64],t[5])
    fill(v[73],v[74],v[75],v[76],v[77],v[78],t[3])
    fill(v[73],v[74],v[79],v[80],v[77],v[78],t[4])
    fill(v[73],v[74],v[81],v[82],v[75],v[76],t[5])
    fill(v[85],v[86],v[87],v[88],v[89],v[90],t[3])
    fill(v[85],v[86],v[91],v[92],v[89],v[90],t[4])
    fill(v[85],v[86],v[93],v[94],v[87],v[88],t[5])
    fill(v[97],v[98],v[99],v[100],v[101],v[102],t[3])
    fill(v[97],v[98],v[103],v[104],v[101],v[102],t[4])
    fill(v[97],v[98],v[105],v[106],v[99],v[100],t[5])
    fill(v[109],v[110],v[111],v[112],v[49],v[50],t[3])
    fill(v[109],v[110],v[113],v[114],v[49],v[50],t[4])
    fill(v[109],v[110],v[115],v[116],v[111],v[112],t[5])
    fill(v[119],v[120],v[53],v[54],v[111],v[112],t[3])
    fill(v[119],v[120],v[121],v[122],v[111],v[112],t[4])
    fill(v[119],v[120],v[123],v[124],v[53],v[54],t[5])
    fill(v[127],v[128],v[129],v[130],v[131],v[132],t[3])
    fill(v[127],v[128],v[133],v[134],v[131],v[132],t[4])
    fill(v[127],v[128],v[135],v[136],v[129],v[130],t[5])
    line(v[1],v[2],v[7],v[8],70,250,51,164,b,t[6])
    line(v[11],v[12],v[15],v[16],70,250,51,164,b,t[6])
    line(v[15],v[16],v[19],v[20],70,250,51,164,b,t[6])
    line(v[23],v[24],v[27],v[28],70,250,51,164,b,t[6])
    line(v[31],v[32],v[33],v[34],70,250,51,164,b,t[6])
    line(v[35],v[36],v[37],v[38],70,250,51,164,b,t[6])
    line(v[43],v[44],v[47],v[48],70,250,51,164,b,t[6])
    line(v[51],v[52],v[55],v[56],70,250,51,164,b,t[6])
    line(v[67],v[68],v[71],v[72],70,250,51,164,b,t[7])
    line(v[79],v[80],v[83],v[84],70,250,51,164,b,t[7])
    line(v[91],v[92],v[95],v[96],70,250,51,164,b,t[7])
    line(v[103],v[104],v[107],v[108],70,250,51,164,b,t[7])
    line(v[113],v[114],v[117],v[118],70,250,51,164,b,t[7])
    line(v[121],v[122],v[125],v[126],70,250,51,164,b,t[7])
    line(v[133],v[134],v[137],v[138],70,250,51,164,b,t[7])
    line(v[151],v[152],v[153],v[154],70,250,51,164,b,t[8])
    line(v[155],v[156],v[157],v[158],70,250,51,164,b,t[8])
    line(v[159],v[160],v[161],v[162],70,250,51,164,b,t[8])
    line(v[163],v[164],v[165],v[166],70,250,51,164,b,t[8])
    line(v[167],v[168],v[169],v[170],70,250,51,164,b,t[8])
    line(v[171],v[172],v[173],v[174],70,250,51,164,b,t[8])
    pt(v[139],v[140],1,1,t[9])
    pt(v[141],v[142],1,1,t[9])
    pt(v[143],v[144],1,1,t[9])
    pt(v[145],v[146],1,1,t[9])
    pt(v[147],v[148],1,1,t[9])
    pt(v[149],v[150],1,1,t[9])
  end,112,26}
terrain[3]={
  "\91\128\101\125\101\128\110\128\110\122\114\128\114\118\117\128\117\118\121\128\121\122\132\128\132\126\141\128\120\121\18\115\18\128\37\128\37\108\45\128\45\114\50\128\50\112\61\128\61\118\69\128\69\116\87\128\87\124\98\128\18\112\40\128\40\120\50\117\59\128\59\121\64\128\64\119\74\128\74\124\82\128\82\123\94\128\19\119\19\128\41\128\41\122\49\128\49\124\57\128\57\123\67\128\153\128\166\123\166\128\177\128\177\126\184\128\185\128\197\123\197\128\202\128\202\124\214\128\214\117\224\128\224\119\234\128\234\111\30\100\45\97\58\100\26\101\58\101\42\103\60\103\52\94\65\91\76\94\48\95\76\95\62\97\78\97\72\104\82\101\90\104\68\105\90\105\79\107\92\107\158\92\175\89\190\92\154\93\190\93\172\95\192\95\200\102\216\99\230\102\196\103\230\103\213\105\232\105\61\87\64\89\67\87\69\82\72\84\75\82\78\86\81\88\84\86\128\128",
  {rgb(0xce6d59),rgb(0xf19b65),rgb(0xffddaa),rgb(0x8a3f55),rgb(0xb25250),rgb(0x34346d),rgb(0x132051),rgb(0x21244b),rgb(0x0f1539),rgb(0xbd4d38),rgb(0x9e4544),rgb(0x7e3741),rgb(0x381b40),rgb(0x8cb3e6),rgb(0xffce87),rgb(0xff9269),rgb(0x814777),rgb(0xf27142),rgb(0xff9362),rgb(0xffdfb7),rgb(0xffae7f),rgb(0x0f2a4b)},
  function(v,t,roll,s,c)
    local fill,line,pt,b=tri,clip,rect,SOLID
    fill(v[1],v[2],v[3],v[4],v[5],v[6],t[1])
    fill(v[3],v[4],v[5],v[6],v[7],v[8],t[1])
    fill(v[3],v[4],v[9],v[10],v[7],v[8],t[1])
    fill(v[9],v[10],v[7],v[8],v[11],v[12],t[1])
    fill(v[9],v[10],v[13],v[14],v[11],v[12],t[1])
    fill(v[13],v[14],v[11],v[12],v[15],v[16],t[2])
    fill(v[13],v[14],v[17],v[18],v[15],v[16],t[2])
    fill(v[17],v[18],v[15],v[16],v[19],v[20],t[2])
    fill(v[17],v[18],v[21],v[22],v[19],v[20],t[2])
    fill(v[21],v[22],v[19],v[20],v[23],v[24],t[1])
    fill(v[21],v[22],v[25],v[26],v[23],v[24],t[1])
    fill(v[25],v[26],v[23],v[24],v[27],v[28],t[1])
    fill(v[13],v[14],v[17],v[18],v[29],v[30],t[3])
    fill(v[31],v[32],v[33],v[34],v[35],v[36],t[4])
    fill(v[31],v[32],v[37],v[38],v[35],v[36],t[4])
    fill(v[37],v[38],v[35],v[36],v[39],v[40],t[5])
    fill(v[37],v[38],v[41],v[42],v[39],v[40],t[5])
    fill(v[41],v[42],v[39],v[40],v[43],v[44],t[4])
    fill(v[41],v[42],v[45],v[46],v[43],v[44],t[4])
    fill(v[45],v[46],v[43],v[44],v[47],v[48],t[5])
    fill(v[45],v[46],v[49],v[50],v[47],v[48],t[5])
    fill(v[49],v[50],v[47],v[48],v[51],v[52],t[4])
    fill(v[49],v[50],v[53],v[54],v[51],v[52],t[4])
    fill(v[53],v[54],v[51],v[52],v[55],v[56],t[5])
    fill(v[53],v[54],v[57],v[58],v[55],v[56],t[5])
    fill(v[57],v[58],v[55],v[56],v[59],v[60],t[5])
    fill(v[61],v[62],v[33],v[34],v[63],v[64],t[6])
    fill(v[61],v[62],v[65],v[66],v[63],v[64],t[6])
    fill(v[65],v[66],v[63],v[64],v[43],v[44],t[7])
    fill(v[65],v[66],v[67],v[68],v[43],v[44],t[7])
    fill(v[67],v[68],v[43],v[44],v[69],v[70],t[6])
    fill(v[67],v[68],v[71],v[72],v[69],v[70],t[6])
    fill(v[71],v[72],v[69],v[70],v[73],v[74],t[7])
    fill(v[71],v[72],v[75],v[76],v[73],v[74],t[7])
    fill(v[75],v[76],v[73],v[74],v[77],v[78],t[6])
    fill(v[75],v[76],v[79],v[80],v[77],v[78],t[6])
    fill(v[79],v[80],v[77],v[78],v[81],v[82],t[7])
    fill(v[79],v[80],v[83],v[84],v[81],v[82],t[7])
    fill(v[83],v[84],v[81],v[82],v[85],v[86],t[6])
    fill(v[87],v[88],v[89],v[90],v[91],v[92],t[8])
    fill(v[87],v[88],v[93],v[94],v[91],v[92],t[8])
    fill(v[93],v[94],v[91],v[92],v[95],v[96],t[8])
    fill(v[93],v[94],v[97],v[98],v[95],v[96],t[8])
    fill(v[97],v[98],v[95],v[96],v[99],v[100],t[9])
    fill(v[97],v[98],v[101],v[102],v[99],v[100],t[9])
    fill(v[101],v[102],v[99],v[100],v[103],v[104],t[8])
    fill(v[105],v[106],v[107],v[108],v[109],v[110],t[10])
    fill(v[107],v[108],v[109],v[110],v[111],v[112],t[11])
    fill(v[107],v[108],v[113],v[114],v[111],v[112],t[11])
    fill(v[113],v[114],v[111],v[112],v[115],v[116],t[11])
    fill(v[117],v[118],v[119],v[120],v[121],v[122],t[12])
    fill(v[119],v[120],v[121],v[122],v[123],v[124],t[13])
    fill(v[119],v[120],v[125],v[126],v[123],v[124],t[13])
    fill(v[125],v[126],v[123],v[124],v[127],v[128],t[12])
    fill(v[125],v[126],v[129],v[130],v[127],v[128],t[12])
    fill(v[129],v[130],v[127],v[128],v[131],v[132],t[13])
    fill(v[129],v[130],v[133],v[134],v[131],v[132],t[13])
    fill(v[133],v[134],v[131],v[132],v[135],v[136],t[12])
    fill(v[133],v[134],v[137],v[138],v[135],v[136],t[12])
    fill(v[139],v[140],v[141],v[142],v[143],v[144],t[14])
    fill(v[153],v[154],v[155],v[156],v[157],v[158],t[14])
    fill(v[167],v[168],v[169],v[170],v[171],v[172],t[14])
    fill(v[181],v[182],v[183],v[184],v[185],v[186],t[14])
    fill(v[195],v[196],v[197],v[198],v[199],v[200],t[14])
    line(v[17],v[18],v[21],v[22],70,250,51,164,b,t[15])
    line(v[37],v[38],v[41],v[42],70,250,51,164,b,t[16])
    line(v[45],v[46],v[49],v[50],70,250,51,164,b,t[16])
    line(v[53],v[54],v[57],v[58],70,250,51,164,b,t[16])
    line(v[57],v[58],v[59],v[60],70,250,51,164,b,t[16])
    line(v[61],v[62],v[65],v[66],70,250,51,164,b,t[17])
    line(v[67],v[68],v[71],v[72],70,250,51,164,b,t[17])
    line(v[75],v[76],v[79],v[80],70,250,51,164,b,t[17])
    line(v[83],v[84],v[85],v[86],70,250,51,164,b,t[17])
    line(v[105],v[106],v[107],v[108],70,250,51,164,b,t[18])
    line(v[117],v[118],v[119],v[120],70,250,51,164,b,t[19])
    line(v[125],v[126],v[129],v[130],70,250,51,164,b,t[19])
    line(v[133],v[134],v[137],v[138],70,250,51,164,b,t[19])
    line(v[145],v[146],v[147],v[148],70,250,51,164,b,t[20])
    line(v[149],v[150],v[151],v[152],70,250,51,164,b,t[21])
    line(v[159],v[160],v[161],v[162],70,250,51,164,b,t[20])
    line(v[163],v[164],v[165],v[166],70,250,51,164,b,t[21])
    line(v[173],v[174],v[175],v[176],70,250,51,164,b,t[20])
    line(v[177],v[178],v[179],v[180],70,250,51,164,b,t[21])
    line(v[187],v[188],v[189],v[190],70,250,51,164,b,t[20])
    line(v[191],v[192],v[193],v[194],70,250,51,164,b,t[21])
    line(v[201],v[202],v[203],v[204],70,250,51,164,b,t[20])
    line(v[205],v[206],v[207],v[208],70,250,51,164,b,t[21])
    line(v[209],v[210],v[211],v[212],70,250,51,164,b,t[22])
    line(v[211],v[212],v[213],v[214],70,250,51,164,b,t[22])
    line(v[215],v[216],v[217],v[218],70,250,51,164,b,t[22])
    line(v[217],v[218],v[219],v[220],70,250,51,164,b,t[22])
    line(v[221],v[222],v[223],v[224],70,250,51,164,b,t[22])
    line(v[223],v[224],v[225],v[226],70,250,51,164,b,t[22])
  end,110,46}
terrain[4]={
  "\19\113\39\113\19\128\39\128\22\115\28\121\34\127\39\118\48\118\48\128\43\120\42\126\49\111\56\111\49\128\56\128\51\111\51\107\54\113\50\119\51\125\59\98\69\98\59\128\69\128\65\100\63\106\61\112\67\118\65\124\67\117\73\117\67\128\73\128\70\119\68\125\75\113\84\113\75\128\84\128\76\115\82\121\81\127\85\121\98\121\85\128\98\128\94\123\164\123\178\123\164\128\178\128\174\125\178\120\187\120\187\128\182\122\188\118\197\118\188\128\197\128\193\120\192\126\198\121\204\121\198\128\204\128\199\123\204\113\212\113\212\128\206\115\206\121\206\127\213\105\223\105\213\128\223\128\215\105\215\101\220\107\218\113\216\119\214\125\223\119\234\119\234\128\230\121\227\127\60\103\67\103\60\108\67\108\60\113\67\113\60\118\64\100\64\91\54\128\74\128\76\128\87\128\89\128\168\128\170\128\182\128\184\128\200\128\202\128\128\128",
  {rgb(0x0e1236),rgb(0x181342),rgb(0x080a20),rgb(0xea74bf),rgb(0x5d4ab4),rgb(0x9470f7),rgb(0x9c8cff),rgb(0xb499ff),rgb(0xff71b7),rgb(0xac83e9),rgb(0x6aceff),rgb(0xfe89ad),rgb(0xb876ed),rgb(0x7e93ff)},
  function(v,t,roll,s,c)
    local fill,line,pt,b=tri,clip,rect,SOLID
    fill(v[1],v[2],v[3],v[4],v[5],v[6],t[1])
    fill(v[7],v[8],v[3],v[4],v[5],v[6],t[1])
    fill(v[15],v[16],v[17],v[18],v[7],v[8],t[2])
    fill(v[19],v[20],v[17],v[18],v[7],v[8],t[2])
    fill(v[25],v[26],v[27],v[28],v[29],v[30],t[3])
    fill(v[31],v[32],v[27],v[28],v[29],v[30],t[3])
    fill(v[43],v[44],v[45],v[46],v[47],v[48],t[1])
    fill(v[49],v[50],v[45],v[46],v[47],v[48],t[1])
    fill(v[61],v[62],v[63],v[64],v[65],v[66],t[2])
    fill(v[67],v[68],v[63],v[64],v[65],v[66],t[2])
    fill(v[73],v[74],v[75],v[76],v[77],v[78],t[3])
    fill(v[79],v[80],v[75],v[76],v[77],v[78],t[3])
    fill(v[87],v[88],v[89],v[90],v[91],v[92],t[1])
    fill(v[93],v[94],v[89],v[90],v[91],v[92],t[1])
    fill(v[97],v[98],v[99],v[100],v[101],v[102],t[2])
    fill(v[103],v[104],v[99],v[100],v[101],v[102],t[2])
    fill(v[107],v[108],v[109],v[110],v[103],v[104],t[3])
    fill(v[111],v[112],v[109],v[110],v[103],v[104],t[3])
    fill(v[115],v[116],v[117],v[118],v[119],v[120],t[1])
    fill(v[121],v[122],v[117],v[118],v[119],v[120],t[1])
    fill(v[127],v[128],v[129],v[130],v[131],v[132],t[2])
    fill(v[133],v[134],v[129],v[130],v[131],v[132],t[2])
    fill(v[137],v[138],v[139],v[140],v[133],v[134],t[3])
    fill(v[141],v[142],v[139],v[140],v[133],v[134],t[3])
    fill(v[149],v[150],v[151],v[152],v[153],v[154],t[1])
    fill(v[155],v[156],v[151],v[152],v[153],v[154],t[1])
    fill(v[169],v[170],v[171],v[172],v[155],v[156],t[2])
    fill(v[173],v[174],v[171],v[172],v[155],v[156],t[2])
    line(v[1],v[2],v[3],v[4],70,250,51,164,b,t[4])
    line(v[3],v[4],v[7],v[8],70,250,51,164,b,t[5])
    line(v[15],v[16],v[17],v[18],70,250,51,164,b,t[6])
    line(v[25],v[26],v[27],v[28],70,250,51,164,b,t[6])
    line(v[27],v[28],v[31],v[32],70,250,51,164,b,t[5])
    line(v[33],v[34],v[35],v[36],70,250,51,164,b,t[7])
    line(v[43],v[44],v[45],v[46],70,250,51,164,b,t[4])
    line(v[45],v[46],v[49],v[50],70,250,51,164,b,t[5])
    line(v[61],v[62],v[63],v[64],70,250,51,164,b,t[6])
    line(v[63],v[64],v[67],v[68],70,250,51,164,b,t[5])
    line(v[73],v[74],v[75],v[76],70,250,51,164,b,t[6])
    line(v[75],v[76],v[79],v[80],70,250,51,164,b,t[5])
    line(v[87],v[88],v[89],v[90],70,250,51,164,b,t[4])
    line(v[97],v[98],v[99],v[100],70,250,51,164,b,t[6])
    line(v[107],v[108],v[109],v[110],70,250,51,164,b,t[6])
    line(v[115],v[116],v[117],v[118],70,250,51,164,b,t[4])
    line(v[127],v[128],v[129],v[130],70,250,51,164,b,t[6])
    line(v[137],v[138],v[139],v[140],70,250,51,164,b,t[6])
    line(v[139],v[140],v[141],v[142],70,250,51,164,b,t[5])
    line(v[149],v[150],v[151],v[152],70,250,51,164,b,t[4])
    line(v[151],v[152],v[155],v[156],70,250,51,164,b,t[5])
    line(v[157],v[158],v[159],v[160],70,250,51,164,b,t[7])
    line(v[169],v[170],v[171],v[172],70,250,51,164,b,t[6])
    line(v[179],v[180],v[181],v[182],70,250,51,164,b,t[8])
    line(v[183],v[184],v[185],v[186],70,250,51,164,b,t[8])
    line(v[187],v[188],v[189],v[190],70,250,51,164,b,t[8])
    line(v[191],v[192],v[57],v[58],70,250,51,164,b,t[8])
    line(v[193],v[194],v[195],v[196],70,250,51,164,b,t[9])
    line(v[197],v[198],v[31],v[32],70,250,51,164,b,t[10])
    line(v[199],v[200],v[201],v[202],70,250,51,164,b,t[10])
    line(v[203],v[204],v[205],v[206],70,250,51,164,b,t[10])
    line(v[207],v[208],v[209],v[210],70,250,51,164,b,t[10])
    line(v[211],v[212],v[213],v[214],70,250,51,164,b,t[10])
    line(v[215],v[216],v[217],v[218],70,250,51,164,b,t[10])
    pt(v[9],v[10],1,1,t[11])
    pt(v[11],v[12],1,1,t[12])
    pt(v[13],v[14],1,1,t[11])
    pt(v[21],v[22],1,1,t[13])
    pt(v[23],v[24],1,1,t[14])
    pt(v[37],v[38],1,1,t[12])
    pt(v[39],v[40],1,1,t[11])
    pt(v[41],v[42],1,1,t[12])
    pt(v[51],v[52],1,1,t[14])
    pt(v[53],v[54],1,1,t[13])
    pt(v[55],v[56],1,1,t[14])
    pt(v[57],v[58],1,1,t[13])
    pt(v[59],v[60],1,1,t[14])
    pt(v[69],v[70],1,1,t[11])
    pt(v[71],v[72],1,1,t[12])
    pt(v[81],v[82],1,1,t[13])
    pt(v[83],v[84],1,1,t[14])
    pt(v[85],v[86],1,1,t[13])
    pt(v[95],v[96],1,1,t[12])
    pt(v[105],v[106],1,1,t[14])
    pt(v[113],v[114],1,1,t[11])
    pt(v[123],v[124],1,1,t[13])
    pt(v[125],v[126],1,1,t[14])
    pt(v[135],v[136],1,1,t[12])
    pt(v[143],v[144],1,1,t[14])
    pt(v[145],v[146],1,1,t[13])
    pt(v[147],v[148],1,1,t[14])
    pt(v[161],v[162],1,1,t[11])
    pt(v[163],v[164],1,1,t[12])
    pt(v[165],v[166],1,1,t[11])
    pt(v[167],v[168],1,1,t[12])
    pt(v[175],v[176],1,1,t[13])
    pt(v[177],v[178],1,1,t[14])
  end,109,37}
-- Reuse transformed vertices shared by adjoining facets. Only numbers live in
-- the scratch array. Never cache a framebuffer or allocate masks while flying.
local mesh={}
local oldKit,oldX,oldY,oldS,oldC
local function skyline(kit,hx,hy,s,c,roll,phase)
  local v,a=mesh,kit[1]
  -- The display can refresh several times between attitude packets.
  if kit==oldKit and hx==oldX and hy==oldY and s==oldS and c==oldC then
    kit[3](v,kit[2],roll,s,c,phase)
    return
  end
  oldKit,oldX,oldY,oldS,oldC=nil,hx,hy,s,c
  -- In the common case the rotated rectangle containing the entire
  -- silhouette is on the physical LCD. Skip 4 clamps per vertex then.
  local width,height=kit[4],kit[5]
  local ax,ay=abs(c),abs(s)
  local inside=abs(hx-159.5)+width*ax+height*ay<159 and
               abs(hy-119.5)+width*ay+height*ax<119
  hx,hy=hx+.5-128*(s+c),hy+.5+128*(s-c)
  if inside then
    for i=1,#a,4 do
      local u,z,m,n=byte(a,i,i+3)
      v[i],v[i+1]=(hx+c*u+s*z)//1,(hy-s*u+c*z)//1
      v[i+2],v[i+3]=(hx+c*m+s*n)//1,(hy-s*m+c*n)//1
    end
  else
    for i=1,#a,4 do
      local u,z,m,n=byte(a,i,i+3)
      local x,y=(hx+c*u+s*z)//1,(hy-s*u+c*z)//1
      if x<0 then x=0 elseif x>319 then x=319 end
      if y<0 then y=0 elseif y>239 then y=239 end
      v[i],v[i+1]=x,y
      x,y=(hx+c*m+s*n)//1,(hy-s*m+c*n)//1
      if x<0 then x=0 elseif x>319 then x=319 end
      if y<0 then y=0 elseif y>239 then y=239 end
      v[i+2],v[i+3]=x,y
    end
  end
  oldKit=kit
  kit[3](v,kit[2],roll,s,c,phase)
end
local lights={
  [0]={rgb(0x2185fe),rgb(0x1971cf),rgb(0xd4eeff)},
  [5]={rgb(0x8086d5),rgb(0xff9183),rgb(0xffdad1)},
  [6]={rgb(0xf2e390),rgb(0xbcce67),rgb(0xfbffbb)},
  {rgb(0x4eeded),rgb(0x738bff),rgb(0xc3ffed),rgb(0x33c9aa),rgb(0x168699),rgb(0x136482),rgb(0x164562)},
  {rgb(0xffad38),rgb(0xce6b1f),rgb(0xffefb4),rgb(0xffb532),rgb(0xb87325),rgb(0x654019),rgb(0x403032)},
  {rgb(0xc1eeff),rgb(0x6696fb),rgb(0xfffbd9),rgb(0xffb253),rgb(0xff8935),rgb(0x673556),rgb(0x18406f)},
  {rgb(0x698dff),rgb(0xc46cff),rgb(0xe4eaff),rgb(0xb981ff),rgb(0x9263e1),rgb(0x422c73),rgb(0x282459)}
}
-- Fixed celestial coordinates, a minimum separation, and a few brighter
-- point sources. The entire field moves with the attitude, never the timer.
local function heavens(id,hx,hy,s,c,lo,hi,p,reduced)
  if id==3 then
    for i=1,11 do
      local v=-48-i*31%126
      if v>lo-1 and v<hi+4 then
        local u=i*67%175-95
        local x,y=hx+c*u+s*v,hy-s*u+c*v
        local w=4+i%10
        rung(x-c*w,y+s*w,x+c*w,y-s*w,p[2])
        if i%2==1 then rung(x-c*3-s*2,y+s*3-c*2,x+c*6-s*2,y-s*6-c*2,p[1]) end
      end
    end
    return
  end
  -- Low-contrast light pools behind the stars. No glitter or random refresh.
  if id==0 or id==4 then
    -- Retain the two original guide stars even when the nebula is off.
    for i=reduced and 1 or 0,reduced and 4 or 9,reduced and 3 or 1 do
      local v=-26-i*10
      if v>=lo-16 and v<=hi+16 then
        local u=(id==0 and -77 or 0)+i*7+(i%3)*2
        local x,y=(hx+c*u+s*v+.5)//1,(hy-s*u+c*v+.5)//1
        if x>54 and x<265 and y>35 and y<179 then
          if not reduced then mask(mist,x-15,y-15,i%3==2 and p[2] or p[1]) end
          if id==0 and (i==1 or i==4) then mask(guideStar,x-4,y-4,p[3]) end
        end
      end
    end
  end
end
-- Original and Aurora use the 3.1.1 sky, independent of the effects budget.
local function classicField(id,hx,hy,s,c,lo,hi,p)
  local ink=p[3]
  -- Translate packed coordinates once per frame.
  local ax,ay=hx+.5-128*c-220*s,hy+.5+128*s-220*c
  for i=1,6 do
    local h=15-32*i
    if h>=lo-5 and h<=hi+36 then
      local row=classicChart[i]
      for j=1,#row,3 do
        local u,v,m=byte(row,j,j+2)
        local x,y=(ax+c*u+s*v)//1,(ay-s*u+c*v)//1
        if x>65 and x<254 and y>46 and y<168 then
          if m==5 then mask(guideStar,x-4,y-4,ink)
          else mask(classicPin[m],x-2,y-2,ink) end
        end
      end
    end
  end
end
-- First stars in a band are anchors. Fainter layers are never regenerated,
-- so points remain fixed in the sky through attitude and load changes.
local starInk={[2]=rgb(0xc08c50),[4]=rgb(0xbcb4ed)}
local function starField(id,hx,hy,s,c,lo,hi,load)
  if id==3 or lo> -11 then return end
  local size=id==4 and 1 or 2
  if load>=43 then size=size+2 end
  local ink=starInk[id]
  local ax,ay=hx-128*c-220*s-2.5,hy+128*s-220*c-2.5
  for i=1,8 do
    local top=9-24*i
    if top>=lo-5 and top<=hi+28 then
      local row=starChart[i]
      for j=5,byte(row,size),3 do
        local u,z,m=byte(row,j,j+2)
        local x,y=(ax+c*u+s*z)//1,(ay-s*u+c*z)//1
        if x>=64 and x<250 and y>=45 and y<164 then
          mask(pin[m],x,y,ink)
        end
      end
    end
  end
end
-- The moon and sun use the same optical projection as the shoreline.
local function skyLight(id,hx,hy,s,c,p)
  if id==1 or id==0 then return end
  local h=id==2 and -22 or id==3 and -16 or -27
  local x,y=(hx+c*53+s*h+.5)//1,(hy-s*53+c*h+.5)//1
  if x<44 or x>275 or y<26 or y>189 then return end
  if id==2 then
    mask(icon.halo,x-22,y-22,p[4])
    mask(corona,x-26,y-26,p[4])
    mask(brightRim,x-14,y-14,p[3])
    mask(newMoon,x-14,y-14,void)
    mask(flare,x-4,y-23,C.text)
  elseif id==3 then
    mask(haze,x-26,y-26,p[3])
    mask(icon.halo,x-22,y-22,p[4])
    mask(sol,x-14,y-14,p[3])
  else
    mask(haze,x-26,y-26,p[2])
    mask(icon.halo,x-22,y-22,p[1])
    mask(luna,x-11,y-11,C.text)
    mask(guideStar,x-21,y-12,C.ice)
  end
end
-- Projected texture for highlights and the distant, darker wave fronts.
-- Only the tiny wave texture uses a quantized angle. No frame-time bitmap I/O.
local waveU={-64,76,26,-31,58,-75,25,-22,88,-59,31}
local waveD={11,15,18,30,39,45,60,75,98,127,159}
local function water(id,t,hx,hy,s,c,p,lo,hi,roll)
  local tex=ripples[((roll/18+.5)//1)%10+1]
  if lo<52 then
    local delta=math.sin((t%375)*.01675516)
    local u=id==1 and -54 or 53
    local ax,ay=hx+c*u,hy-s*u
    for i=1,4 do
      local z=11*i-1
      local w=(i%3-1)*2*delta
      local x,y=(ax+s*z+c*w+.5)//1,(ay+c*z-s*w+.5)//1
      if x>58 and x<261 and y>39 and y<175 then
        if i==1 and id~=3 then mask(haze,x-26,y-26,p[5]) end
        mask(tex,x-10,y-10,p[2+i])
        if i==1 then mask(tex,(x+c*6+s*3)//1-10,(y-s*6+c*3)//1-10,p[4]) end
      end
    end
  end
  for i=1,11 do
    local z=waveD[i]
    if z>hi+12 then break end
    if z>=lo-13 then
      local u=waveU[i]
      local x,y=(hx+c*u+s*z+.5)//1,(hy-s*u+c*z+.5)//1
      if x>58 and x<261 and y>39 and y<175 then mask(tex,x-10,y-10,i<=5 and p[6] or p[7]) end
    end
  end
end
local function themed(d,hx,hy,s,c,off)
  local id=d.theme
  local span=90*abs(s)+57*abs(c)
  local lo,hi=-span-off,span-off
  local p=lights[id]
  -- Screen-only overload guard. Radio polling, RGB and flight warnings are
  -- independent of this branch. Even under pressure, retain the full pitch
  -- ladder, wing, horizon, bank index, and the attitude background.
  local load=getUsage and getUsage() or 0
  local reduced=load>=35 or (d.easeUntil and d.now<d.easeUntil)
  if id==0 or id>4 then
    if lo < -10 and id~=6 then
      if id==5 and not reduced then
        local x,y=(hx-68*c-36*s+.5)//1,(hy+68*s-36*c+.5)//1
        if x>54 and x<265 and y>35 and y<179 then
          mask(mist,x-15,y-15,p[1])
          mask(guideStar,x-4,y-4,p[3])
        end
        x,y=(hx-49*c-66*s+.5)//1,(hy+49*s-66*c+.5)//1
        if x>54 and x<265 and y>35 and y<179 then
          mask(mist,x-15,y-15,p[2])
          mask(guideStar,x-4,y-4,p[3])
        end
      end
      classicField(id,hx,hy,s,c,lo,hi,p)
    end
    if load>=43 then return end
    if hi>=(id==0 and -29 or id==5 and -49 or -101) and lo<=(id==0 and 97 or id==5 and 50 or 74) then
      skyline(terrain[id],hx,hy,s,c,d.camR,(d.phase//24)%8+1)
    end
    return
  end
  if lo < -10 then
    if not reduced then heavens(id,hx,hy,s,c,lo,hi,p,reduced) end
    if id<2 then
      classicField(id,hx,hy,s,c,lo,hi,p)
    else
      starField(id,hx,hy,s,c,lo,hi,load)
    end
  end
  if load>=43 then return end
  if hi > -55 then skyLight(id,hx,hy,s,c,p) end
  if hi > 0 and not reduced then water(id,d.phase,hx,hy,s,c,p,lo,hi,d.camR) end
  if lo <= 1 and hi >= (id==1 and -76 or -48) then skyline(terrain[id],hx,hy,s,c,d.camR) end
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
  themed(d,hx,hy,sr,cr,off)
  -- Clear the mask overscan outside the viewport before painting side data.
  rect(0,25,320,26,C.base)
  rect(0,164,320,57,C.base)
  rect(0,51,70,113,C.base)
  rect(250,51,70,113,C.base)
  if d.hasHorizon then
    clip(d.ax,d.ay+1,d.bx,d.by+1,70,250,51,164,SOLID,C.shadow)
    clip(d.ax,d.ay,d.bx,d.by,70,250,51,164,SOLID,C.text)
  end
  for deg=-90,90,10 do
    if deg~=0 then
      local dist=deg*1.12
      local x,y=hx+sr*dist,hy+cr*dist
      local pole=abs(deg)==90
      local major=pole or deg%20==0
      if x>33 and x<286 and y>16 and y<199 then
        if major then
          local n=steps[abs(deg)]
          -- Keep the 80 and 90 labels separate when inverted or banking.
          local wide=abs(deg)<60 and 30 or abs(sr)>.84 and 32 or 41
          for side=-1,1,2 do
            local dx,dy=cr*side,-sr*side
            local length=pole and 32 or 20
            mark(x+dx*6,y+dy*6-1,x+dx*length,y+dy*length-1,pole and C.accent or C.text)
            local reach=wide+(pole and 14 or 0)
            local lx,ly=round(x+dx*reach)-6,round(y+dy*reach)-4
            if lx>=72 and lx<=235 and ly>=52 and ly<=153 and not (ly>138 and (d.camTilt>0 or lx<112 or lx>192)) and (ly<94 or ly>113 or lx<117 or lx>191) then
              mask(n,lx,ly+1,C.shadow)
              mask(n,lx,ly,C.text)
            end
          end
        else
          mark(x-cr*10,y+sr*10,x+cr*10,y-sr*10,C.ice)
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
local heat,warm={},{}
for i=0,15 do
  heat[i]=rgb(207+i*3,53+i*4,58+i*3)
  warm[i]=rgb(210+i*3,136+i*5,43+i*3)
end
local function status(x,y,label,symbol,ink,bg)
  if bg then
    rect(x,y,100,23,bg)
    corners(x,y,100,23,C.base)
    -- Restrict the fine trim to the three normal indicators.
    if C.edge and y==170 and (bg==C.panel or bg==C.batteryBg or bg==C.indigo or bg==C.cyanBg) then
      rect(x+7,y,86,1,C.edge)
      if bg~=C.panel then rect(x+39,y,22,1,ink) end
    end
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
  status(110,170,"ARMED","unlock",C.text,C.ignition[(15*q*q)//1])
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
  else status(5,170,"BATTERY","bolt",d.cv and (C.cellInk or C.good) or C.dim,d.cv and C.batteryBg or C.panel) end
  if d.test then status(110,170,"TEST",nil,C.amber,C.amberBg)
  elseif d.displayArm then armLamp(d)
  elseif d.blocked then status(110,170,"ARM BLOCK","lock",C.amber,C.amberBg)
  elseif d.displayArm==nil then status(110,170,"ARM --",nil,C.muted,C.panel)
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
  if C.edge then
    rect(0,221,24,1,C.edge)
    rect(296,221,24,1,C.edge)
  end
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
    local b=Bitmap.open(folder..name..".png")
    local bw,bh=Bitmap.getSize(b)
    if bw==w and bh==h then return b end
  end
  local function load(name,w,h)
    if Bitmap and Bitmap.open and Bitmap.getSize and lcd.drawBitmap then
      local ok,img=pcall(bitmap,name,w,h)
      if ok then return img end
    end
  end
  local amber,rose,hot,blue,aqua
  local lake,track,side,stripe,edge
  local leftTrail,rightTrail,led,lastStyle
  local function useStyle(p)
    if p~=lastStyle then
      amber,rose,hot,blue,aqua=p[1],p[2],p[3],p[4],p[5]
      lake,track,side,stripe,edge=p[6],p[7],p[8],p[9],p[10]
      leftTrail,rightTrail,led=p[11],p[12],p[13]
      lastStyle=p
    end
  end
  local line=lcd.drawLine
  local glow="\19\0\19\0\1\2\3\5\7\9\11\13\14\15\14\13\11\9\7\5\3\2\1\2\4\6\8\12\15\19\22\24\25\24\22\19\15\12\8\6\4\2\3\6\9\13\18\24\30\34\37\39\37\34\30\24\18\13\9\6\3\5\8\13\19\27\35\44\50\55\57\55\50\44\35\27\19\13\8\5\7\12\18\27\37\49\60\70\77\79\77\70\60\49\37\27\18\12\7\9\15\24\35\49\64\79\91\100\103\100\91\79\64\49\35\24\15\9\11\19\30\44\60\79\97\113\123\127\123\113\97\79\60\44\30\19\11\13\22\34\50\70\91\113\131\143\147\143\131\113\91\70\50\34\22\13\14\24\37\55\77\100\123\143\156\161\156\143\123\100\77\55\37\24\14\15\25\39\57\79\103\127\147\161\166\161\147\127\103\79\57\39\25\15\14\24\37\55\77\100\123\143\156\161\156\143\123\100\77\55\37\24\14\13\22\34\50\70\91\113\131\143\147\143\131\113\91\70\50\34\22\13\11\19\30\44\60\79\97\113\123\127\123\113\97\79\60\44\30\19\11\9\15\24\35\49\64\79\91\100\103\100\91\79\64\49\35\24\15\9\7\12\18\27\37\49\60\70\77\79\77\70\60\49\37\27\18\12\7\5\8\13\19\27\35\44\50\55\57\55\50\44\35\27\19\13\8\5\3\6\9\13\18\24\30\34\37\39\37\34\30\24\18\13\9\6\3\2\4\6\8\12\15\19\22\24\25\24\22\19\15\12\8\6\4\2\1\2\3\5\7\9\11\13\14\15\14\13\11\9\7\5\3\2\1"
  local dot="\9\0\9\0\0\0\0\32\64\32\0\0\0\0\2\164\255\255\255\164\2\0\0\164\255\255\255\255\255\164\0\32\255\255\255\255\255\255\255\32\64\255\255\255\255\255\255\255\64\32\255\255\255\255\255\255\255\32\0\164\255\255\255\255\255\164\0\0\2\164\255\255\255\164\2\0\0\0\0\32\64\32\0\0\0"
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
    -- The panorama is clean. Move each silhouette in world coordinates,
    -- independently of pan. Still mode draws neither birds nor a meteor.
    if t~=0 and s.style==3 then
      local lead=t%2200//5-44+dx-36
      for i=0,2 do
        local u=lead+i*15
        if u>=-3 and u<=322 then
          local p=t+i*23
          local v=(i==1 and 33 or i==0 and 37 or 39)+math.abs((p//22)%6-3)-1
          local flap=p%83
          local tip=flap<16 and -2 or flap<27 and -1 or flap<37 and 1 or -1
          stroke(u-3,v+tip,u,v,C.muted)
          stroke(u,v,u+3,v+tip,C.muted)
          rect(u,v,1,1,C.pale)
        end
      end
    elseif s.style==0 or (s.style==1 and t~=0) or s.style==5 then
      local f=(t+90)%477
      if t~=0 and f<106 then
        -- Keep the meteor above Earth's limb and left of the summit.
        local u,v=273-f+dx,30+f//4
        if s.style==0 then u,v=152-f+dx,30+f//5
        elseif s.style==5 then u,v=152-f+dx,30+f//6 end
        stroke(u,v,u+12,v-3,edge)
        stroke(u,v,u+5,v-1,C.purple)
        rect(u,v,2,1,C.text)
      end
      if t%165<60 then mask(icon.star,62+dx,35,C.pale) end
      if t%244>125 then mask(icon.star,309+dx-40,39,aqua) end
    end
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
    local now=d.now
    useStyle(C.sim)
    entry(w,d,true)
    local s=w.sim
    if not s then
      s={start=now,tm=now,left={pos=0},right={pos=0},phase=0}
      w.sim=s
      s.thr,s.ail,s.ele,s.rud=stickId("thr"),stickId("ail"),stickId("ele"),stickId("rud")
    end
    if s.style~=d.theme then
      s.style=d.theme
      s.coast=load(d.theme==0 and "coast" or "c"..d.theme,392,86)
      s.scope=load(d.theme==0 and "scope" or "s"..d.theme,320,96)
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
    local c=not d.tx and C.dim or d.tx<=20 and C.red or d.tx<=45 and C.amber or C.good
    if C.charge and d.tx and d.tx<=45 then rect(293,18,20,2,c) end
    right(288,7,d.txText,c,ui)
    mask(icon.tx,294,7,c)
    if d.tx and d.tx>0 then rect(297,10,max(1,round(d.tx*.11)),4,c) end
    return true
  end
end

local function background(w)
  if w.pad then w.pad.t=nil end
  if not w.live then
    if getRSSI and (getRSSI() or 0)>0 then w.seenLink=true end
    return
  end
  local now=getTime()
  if w.d.lastTime and now-w.d.lastTime>=5 then
    poll(w,now)
    leds(w)
  end
end

local function refresh(w,event,touch)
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
  -- HOME follows live telemetry. Flight/loss latches only own safety and records.
  local canRest=d.lost and not d.test
  local sim=isStickPage(d)
  local action=controls(w,d,sim)
  C=looks[d.theme] or looks[0]
  leds(w)
  if sim then simulator(w,d) return end
  entry(w,d,false)
  if w.sim then w.sim=nil end
  if w.nav and navlib.paint(w,d,C,event,touch,canRest,action) then
    keyGuide(d,false,w.nav)
    return
  end
  if canRest then standby(w.nav,d) return end
  attitude(d)
  readouts(d)
  header(d)
  battery(d)
  link(d)
  lamps(d)
  footer(d)
  keyGuide(d,true)
  if d.camP then
    local dt=getTime()-d.now
    if dt>=3 then
      d.slow=(d.slow or 0)+1
      if d.slow>=3 then d.easeUntil=d.now+600 d.slow=0 end
    elseif d.slow and d.slow>0 then d.slow=d.slow-1 end
  else d.slow,d.easeUntil=nil,nil end
end

-- Data only. Each string is a width, height and width*height alpha samples.
-- Same A8 layout as Bitmap.toMask on the V12. No runtime SD card I/O.
ui = {
  [65]="\9\0\11\0\0\0\0\150\208\136\0\0\0\0\0\25\255\255\255\15\0\0\0\0\106\255\174\255\89\0\0\0\0\201\255\58\255\185\0\0\0\19\255\205\0\224\255\14\0\0\92\255\200\111\210\255\85\0\0\183\255\255\255\255\255\177\0\19\255\243\20\16\22\250\255\18\88\255\141\0\0\0\146\255\87\12\18\0\0\0\0\0\18\12\0\0\0\0\0\0\0\0\0",
  [66]="\8\0\11\0\53\189\198\205\188\107\0\0\80\255\254\224\255\255\127\0\72\255\103\0\0\255\227\0\74\255\146\46\97\255\124\0\78\255\255\255\255\231\24\0\74\255\147\48\76\255\219\0\72\255\100\0\0\189\255\22\77\255\206\147\175\255\231\0\74\255\255\255\255\216\53\0\0\19\15\13\12\0\0\0\0\0\0\0\0\0\0\0",
  [67]="\8\0\11\0\0\13\155\252\255\183\36\0\0\201\255\238\224\255\238\24\108\255\160\0\0\112\255\155\200\255\25\0\0\0\74\55\231\255\10\0\0\0\0\0\213\255\15\0\0\0\23\20\138\255\109\0\0\66\255\157\24\249\255\169\154\255\255\52\0\48\213\255\255\235\74\0\0\0\0\30\33\0\0\0\0\0\0\0\0\0\0\0",
  [68]="\8\0\11\0\120\223\233\237\193\77\0\0\156\255\230\221\255\255\107\0\148\255\42\0\24\232\255\24\150\255\56\0\0\106\255\94\150\255\54\0\0\75\255\122\150\255\57\0\0\90\255\105\148\255\36\0\0\194\255\41\153\255\170\148\218\255\160\0\141\255\255\255\250\136\0\0\10\19\14\13\0\0\0\0\0\0\0\0\0\0\0\0",
  [69]="\7\0\11\0\90\223\231\239\239\239\54\117\255\241\221\222\221\50\108\255\72\0\0\0\0\110\255\118\43\47\38\0\113\255\255\255\255\255\13\110\255\142\77\82\70\0\108\255\64\0\0\0\0\113\255\190\148\151\148\33\107\255\255\255\255\255\64\0\19\15\14\14\14\0\0\0\0\0\0\0\0",
  [70]="\7\0\11\0\63\223\231\239\238\239\67\79\255\250\220\220\220\62\72\255\117\0\0\0\0\73\255\117\0\0\0\0\77\255\251\226\230\191\0\76\255\229\189\191\160\0\72\255\111\0\0\0\0\74\255\129\0\0\0\0\68\255\117\0\0\0\0\0\19\0\0\0\0\0\0\0\0\0\0\0\0",
  [71]="\9\0\11\0\0\0\92\221\255\224\99\0\0\0\102\255\255\219\255\255\109\0\19\255\245\32\0\37\255\255\12\81\255\125\0\0\0\0\23\0\110\255\90\0\70\194\176\165\34\94\255\111\0\90\229\255\255\59\34\255\212\0\0\0\191\255\24\0\157\255\218\146\204\255\170\0\0\0\155\255\255\255\170\12\0\0\0\0\14\37\19\0\0\0\0\0\0\0\0\0\0\0\0",
  [72]="\9\0\11\0\13\218\156\0\0\0\156\218\13\18\255\205\0\10\0\205\255\18\16\255\191\0\0\0\191\255\16\18\255\218\69\75\69\218\255\18\20\255\255\255\255\255\255\255\20\18\255\218\69\75\69\218\255\18\16\255\191\0\0\0\191\255\16\16\255\201\0\10\0\201\255\16\15\255\185\0\0\0\185\255\15\0\18\13\0\0\0\13\18\0\0\0\0\0\0\0\0\0\0",
  [73]="\3\0\11\0\88\241\68\110\255\86\109\255\85\110\255\86\110\255\86\110\255\86\110\255\85\110\255\86\103\255\80\0\20\0\0\0\0",
  [74]="\7\0\11\0\0\0\0\0\92\207\53\0\0\0\0\131\255\76\0\0\0\0\124\255\72\0\0\0\0\125\255\73\0\0\0\0\125\255\73\16\43\19\0\127\255\73\109\255\89\0\125\255\73\58\255\210\84\235\255\32\0\131\255\255\255\107\0\0\0\18\38\13\0\0\0\0\0\0\0\0\0",
  [75]="\8\0\11\0\152\223\23\0\0\189\222\45\197\255\32\0\166\255\134\0\189\255\0\110\255\169\0\0\194\255\86\255\204\0\0\0\191\255\255\255\176\0\0\0\185\255\226\185\255\87\0\0\187\255\45\0\255\250\14\0\194\255\29\0\107\255\167\0\178\255\28\0\0\198\255\66\12\19\0\0\0\0\19\16\0\0\0\0\0\0\0\0",
  [76]="\6\0\11\0\184\208\0\0\0\0\239\255\0\0\0\0\229\255\0\0\0\0\231\255\0\0\0\0\231\255\0\0\0\0\231\255\13\0\0\0\231\255\0\0\0\0\231\255\148\143\145\88\209\255\255\255\255\172\15\19\14\14\14\0\0\0\0\0\0\0",
  [77]="\11\0\11\0\36\216\222\142\0\0\0\157\223\202\15\48\255\255\253\12\0\22\255\255\255\21\45\255\246\255\82\0\101\255\243\255\19\43\255\183\255\179\0\200\251\197\255\16\42\255\146\201\255\18\255\175\178\255\16\42\255\139\106\255\108\255\79\180\255\16\42\255\148\19\255\235\255\0\191\255\16\43\255\164\0\212\255\189\0\205\255\16\40\255\153\0\111\255\91\0\189\255\15\0\19\11\0\0\19\0\0\13\18\0\0\0\0\0\0\0\0\0\0\0\0",
  [78]="\9\0\11\0\48\223\196\0\0\0\148\223\20\65\255\255\125\0\0\194\255\25\63\255\255\255\34\0\188\255\24\61\255\174\255\195\0\190\255\24\57\255\131\133\255\51\172\255\24\57\255\148\0\255\211\179\255\25\57\255\157\0\113\255\255\255\28\58\255\156\0\0\212\255\255\30\54\255\143\0\0\53\255\246\26\0\19\10\0\0\0\15\19\0\0\0\0\0\0\0\0\0\0",
  [79]="\9\0\11\0\0\0\97\223\255\223\97\0\0\0\107\255\255\218\255\255\108\0\20\255\244\30\0\29\244\255\20\82\255\125\0\11\0\125\255\82\110\255\88\0\0\0\88\255\110\94\255\107\0\13\0\107\255\94\35\255\211\0\0\0\211\255\35\0\158\255\216\146\216\255\158\0\0\0\155\255\255\255\156\0\0\0\0\0\15\37\15\0\0\0\0\0\0\0\0\0\0\0\0",
  [80]="\7\0\11\0\150\223\234\237\187\52\0\196\255\222\223\255\253\33\190\255\16\0\105\255\129\191\255\16\0\45\255\147\190\255\92\81\212\255\70\188\255\255\255\255\130\0\190\255\62\40\19\0\0\195\255\16\0\0\0\0\179\255\25\0\0\0\0\13\19\0\0\0\0\0\0\0\0\0\0\0\0",
  [81]="\9\0\11\0\0\0\97\223\255\223\97\0\0\0\107\255\255\218\255\255\108\0\20\255\244\30\0\29\244\255\20\82\255\125\0\12\0\125\255\82\110\255\88\0\0\0\89\255\110\94\255\107\0\45\0\103\255\94\35\255\212\0\156\209\208\255\35\0\158\255\209\160\255\255\145\0\0\0\155\255\255\254\255\117\0\0\0\0\15\41\18\122\196\18\0\0\0\0\0\0\0\0\0",
  [82]="\7\0\11\0\177\224\237\235\180\44\0\233\255\219\227\255\243\23\230\255\0\0\123\255\101\232\255\0\0\89\255\110\227\255\153\153\252\255\36\224\255\255\255\255\77\0\230\255\0\110\255\100\0\235\255\0\0\252\255\14\217\242\10\0\103\255\117\15\18\0\0\0\18\19\0\0\0\0\0\0\0",
  [83]="\7\0\11\0\0\76\220\255\235\99\0\56\255\255\189\248\255\99\153\255\51\0\19\206\140\114\255\197\78\15\0\0\11\168\255\255\255\160\11\0\0\35\103\207\255\155\163\184\0\0\0\255\234\162\255\193\116\183\255\162\0\164\255\255\255\180\16\0\0\18\38\21\0\0\0\0\0\0\0\0\0",
  [84]="\8\0\11\0\97\239\237\227\224\237\239\97\89\220\217\255\255\217\219\89\0\0\0\224\249\0\0\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\0\0\0\228\251\0\0\0\0\0\0\233\255\0\0\0\0\0\0\215\237\0\0\0\0\0\0\15\16\0\0\0\0\0\0\0\0\0\0\0",
  [85]="\8\0\11\0\119\223\42\0\0\87\223\67\155\255\55\0\0\113\255\88\148\255\53\0\0\108\255\84\150\255\53\0\0\109\255\85\150\255\54\0\0\110\255\85\151\255\48\0\0\103\255\86\134\255\98\0\0\157\255\72\46\255\255\156\173\255\240\13\0\84\239\255\255\217\48\0\0\0\0\34\30\0\0\0\0\0\0\0\0\0\0\0",
  [86]="\9\0\11\0\109\223\89\0\0\0\124\226\72\61\255\198\0\0\0\240\255\26\0\228\255\22\0\46\255\186\0\0\135\255\96\0\129\255\96\0\0\48\255\185\0\219\255\22\0\0\0\240\255\30\255\206\0\0\0\0\144\255\136\255\110\0\0\0\0\53\255\255\255\30\0\0\0\0\0\211\255\188\0\0\0\0\0\0\0\18\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [87]="\12\0\11\0\148\223\48\0\23\220\190\0\0\84\222\105\124\255\116\0\78\255\255\38\0\167\255\74\43\255\185\0\146\255\255\95\0\237\255\11\0\248\249\0\216\229\254\160\0\255\198\0\0\177\255\41\255\146\197\222\61\255\125\0\0\107\255\128\255\69\128\255\141\255\59\0\0\44\255\224\255\15\65\255\231\255\11\0\0\0\239\255\224\0\18\255\255\197\0\0\0\0\160\255\145\0\0\188\255\114\0\0\0\0\0\19\0\0\0\0\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [88]="\8\0\11\0\109\229\109\0\0\113\229\96\24\252\255\19\23\255\241\16\0\72\255\158\167\255\57\0\0\0\178\255\255\162\0\0\0\0\37\255\255\32\0\0\0\0\176\255\255\175\0\0\0\81\255\152\172\255\73\0\24\255\255\0\26\255\246\18\172\255\88\0\0\118\255\153\26\16\0\0\0\0\18\24\0\0\0\0\0\0\0\0",
  [89]="\8\0\11\0\184\221\43\0\0\69\223\151\94\255\184\0\0\215\255\61\0\194\255\35\62\255\160\0\0\44\255\185\204\255\24\0\0\0\165\255\255\136\0\0\0\0\22\255\251\11\0\0\0\0\0\250\224\0\0\0\0\0\0\255\233\0\0\0\0\0\0\237\215\0\0\0\0\0\0\16\15\0\0\0\0\0\0\0\0\0\0\0",
  [90]="\8\0\11\0\40\234\239\239\239\223\222\40\36\215\220\220\216\255\255\26\0\0\0\0\117\255\92\0\0\0\0\54\255\193\0\0\0\0\0\229\255\23\0\0\0\0\144\255\98\0\0\0\0\53\255\161\0\0\0\0\14\232\255\156\146\146\142\24\45\255\255\255\255\255\255\46\0\16\19\15\14\14\13\0\0\0\0\0\0\0\0\0",
  [48]="\8\0\11\0\0\0\156\255\255\135\0\0\0\160\255\206\219\255\124\0\32\255\200\0\0\232\255\11\88\255\106\0\0\145\255\54\109\255\86\0\0\121\255\73\98\255\96\0\0\133\255\63\48\255\167\0\0\205\255\22\0\208\255\133\150\255\174\0\0\33\213\255\255\195\19\0\0\0\0\32\29\0\0\0\0\0\0\0\0\0\0\0",
  [49]="\8\0\11\0\0\0\0\114\224\172\0\0\0\0\163\255\255\228\0\0\0\0\212\87\240\229\0\0\0\0\0\0\253\229\0\0\0\0\0\0\252\229\0\0\0\0\0\0\252\229\0\0\0\0\0\0\251\228\0\0\0\0\0\0\255\233\0\0\0\0\0\0\237\215\0\0\0\0\0\0\16\15\0\0\0\0\0\0\0\0\0\0",
  [50]="\8\0\11\0\0\0\130\232\228\123\0\0\0\157\255\209\219\255\138\0\0\246\210\0\0\241\254\0\0\16\10\0\0\254\228\0\0\0\0\0\176\255\82\0\0\0\0\172\255\136\0\0\0\0\170\255\110\0\0\0\0\169\255\244\136\148\133\10\0\230\255\255\255\255\255\20\0\13\19\18\14\14\13\0\0\0\0\0\0\0\0\0",
  [51]="\8\0\11\0\0\0\131\232\228\118\0\0\0\183\255\209\223\255\121\0\0\194\153\0\0\255\233\0\0\0\0\40\96\255\153\0\0\0\15\255\255\226\18\0\0\0\0\69\110\255\201\0\19\128\70\0\0\190\255\21\15\255\255\128\138\255\226\0\0\57\230\255\255\219\45\0\0\0\0\33\31\0\0\0\0\0\0\0\0\0\0\0",
  [52]="\8\0\11\0\0\0\0\15\175\188\57\0\0\0\0\148\255\255\91\0\0\0\50\255\233\255\86\0\0\0\222\241\102\255\85\0\0\99\255\61\76\255\79\0\23\254\207\0\109\255\92\0\103\255\255\255\255\255\255\97\47\139\146\145\193\255\186\50\0\0\0\0\79\255\65\0\0\0\0\0\13\32\12\0\0\0\0\0\0\0\0\0",
  [53]="\8\0\11\0\0\99\223\234\235\239\124\0\0\152\255\222\219\223\114\0\0\177\255\0\0\0\0\0\0\207\249\156\220\140\0\0\0\204\255\207\224\255\153\0\0\0\26\0\0\229\255\0\0\108\67\0\0\201\255\12\0\243\255\98\116\255\186\0\0\42\220\255\255\202\25\0\0\0\0\33\30\0\0\0\0\0\0\0\0\0\0\0",
  [54]="\8\0\11\0\0\0\90\213\228\125\0\0\0\89\255\254\237\255\167\0\0\245\241\0\0\143\186\0\44\255\143\129\222\140\0\0\76\255\251\222\215\255\193\0\70\255\218\0\0\198\255\31\32\255\179\0\0\166\255\35\0\195\255\111\105\255\218\0\0\25\204\255\255\218\38\0\0\0\0\30\33\0\0\0\0\0\0\0\0\0\0\0",
  [55]="\8\0\11\0\16\220\239\239\238\223\185\0\15\201\220\219\218\255\243\0\0\0\0\0\62\255\138\0\0\0\0\0\223\255\19\0\0\0\0\69\255\148\0\0\0\0\0\215\255\24\0\0\0\0\63\255\156\0\0\0\0\0\215\255\28\0\0\0\0\47\255\150\0\0\0\0\0\0\10\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [56]="\8\0\11\0\0\16\168\255\255\150\0\0\0\176\255\177\193\255\142\0\0\255\228\0\0\255\234\0\0\178\255\69\88\255\141\0\0\41\255\255\255\233\15\0\14\233\242\89\109\255\201\0\70\255\119\0\0\187\255\38\34\255\248\92\111\255\249\15\0\82\243\255\255\227\59\0\0\0\0\35\32\0\0\0\0\0\0\0\0\0\0\0",
  [57]="\8\0\11\0\0\21\177\255\251\122\0\0\0\204\255\166\201\255\109\0\55\255\152\0\0\235\249\0\70\255\135\0\0\227\255\33\20\255\255\131\179\255\255\46\0\50\221\255\177\178\255\28\20\113\70\0\0\234\242\0\13\255\255\117\178\255\116\0\0\50\231\255\255\156\0\0\0\0\0\35\22\0\0\0\0\0\0\0\0\0\0\0",
  [37]="\12\0\11\0\0\45\237\255\80\0\0\19\208\40\0\0\0\196\199\154\245\0\0\184\189\0\0\0\0\237\105\34\255\0\76\255\13\0\0\0\0\147\255\243\198\0\255\91\0\0\0\0\0\0\120\141\0\164\196\0\68\54\0\0\0\0\0\0\62\255\13\147\255\255\106\0\0\0\0\0\243\103\0\255\69\132\229\0\0\0\0\156\212\0\0\255\95\153\221\0\0\0\43\240\33\0\0\125\255\255\84\0\0\0\12\10\0\0\0\0\34\25\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [43]="\8\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\109\109\0\0\0\0\0\0\230\230\0\0\0\0\36\41\222\222\41\36\0\0\243\255\255\255\255\243\0\0\62\73\229\229\73\62\0\0\0\0\229\229\0\0\0\0\0\0\110\110\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [58]="\4\0\11\0\0\0\0\0\0\0\0\0\0\41\33\0\0\255\226\0\0\163\140\0\0\0\0\0\0\0\0\0\0\196\169\0\0\250\218\0\0\20\16\0\0\0\0\0",
  [63]="\6\0\11\0\0\119\230\226\113\0\145\255\219\229\255\113\161\186\0\0\255\209\0\0\0\142\255\135\0\0\170\255\155\0\0\24\255\188\0\0\0\0\87\31\0\0\0\40\209\123\0\0\0\63\255\177\0\0\0\0\30\0\0\0\0\0\0\0\0\0",
  [46]="\4\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\196\169\0\0\250\218\0\0\20\16\0\0\0\0\0",
  [33]="\4\0\11\0\0\198\179\0\0\249\226\0\0\246\223\0\0\249\226\0\0\246\223\0\0\249\227\0\0\56\51\0\0\179\180\0\0\248\246\0\0\20\20\0\0\0\0\0",
  [47]="\4\0\11\0\0\0\170\255\0\0\237\189\0\28\255\107\0\87\255\38\0\162\245\0\0\232\178\0\26\255\102\0\90\255\38\0\169\250\0\0\252\183\0\0\81\38\0\0",
  [32]="\4\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [98]="\7\0\11\0\119\223\42\0\0\0\0\155\255\47\0\0\0\0\150\255\68\145\138\20\0\152\255\238\253\255\217\0\146\255\132\0\157\255\78\151\255\41\0\72\255\121\147\255\58\0\92\255\110\151\255\212\88\232\255\43\144\255\169\255\255\127\0\10\19\0\28\28\0\0\0\0\0\0\0\0\0",
  [99]="\7\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\107\164\120\12\0\0\195\255\249\255\234\21\85\255\150\0\107\232\57\146\255\57\0\0\0\0\136\255\70\0\14\52\13\54\255\210\51\176\255\64\0\124\255\255\255\153\0\0\0\31\69\38\0\0\0\0\0\0\0\0\0",
  [109]="\10\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\78\140\36\143\121\0\82\154\81\0\165\255\229\255\255\182\255\255\255\75\144\255\109\20\255\255\26\90\255\148\150\255\44\0\240\237\0\46\255\150\148\255\54\0\242\241\0\54\255\148\152\255\54\0\246\246\0\54\255\152\140\255\50\0\227\227\0\50\255\140\10\19\0\0\16\16\0\0\19\10\0\0\0\0\0\0\0\0\0\0",
  [100]="\7\0\11\0\0\0\0\0\42\223\119\0\0\0\0\47\255\155\0\24\140\147\73\255\151\14\230\255\252\246\255\152\100\255\136\0\129\255\146\148\255\51\0\37\255\151\136\255\69\0\54\255\147\61\255\219\86\212\255\151\0\139\255\255\169\255\145\0\0\29\28\0\19\10\0\0\0\0\0\0\0",
  [104]="\7\0\11\0\74\188\56\0\0\0\0\116\255\85\0\0\0\0\109\255\82\116\152\50\0\113\255\234\255\255\255\33\109\255\170\13\151\255\102\109\255\85\0\87\255\110\109\255\95\0\95\255\108\110\255\95\0\95\255\110\106\255\91\0\91\255\106\12\32\10\0\10\32\12\0\0\0\0\0\0\0",
  [115]="\6\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\163\163\66\0\103\255\232\233\255\109\199\255\53\0\80\46\85\255\255\252\147\21\0\42\94\173\255\213\175\248\55\48\255\221\61\231\255\255\219\47\0\0\35\35\0\0\0\0\0\0\0\0",
  [121]="\7\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\114\138\10\0\22\140\89\157\255\74\0\114\255\105\32\255\164\0\216\255\0\0\218\246\23\255\165\0\0\113\255\145\255\63\0\0\28\255\255\237\0\0\0\0\179\255\136\0\0\0\0\168\255\40\0\0\37\230\255\189\0\0\0",
  [122]="\7\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\11\139\151\151\141\130\12\20\239\255\253\255\255\16\0\0\0\131\255\96\0\0\0\73\255\183\0\0\0\24\255\222\0\0\0\10\207\255\163\109\112\19\44\255\255\255\255\255\46\0\16\19\16\14\14\0\0\0\0\0\0\0\0",
  [45]="\5\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\70\70\70\70\70\255\255\255\255\255\70\70\70\70\70\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [95]="\5\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\15\15\15\15\15\255\255\255\255\255\118\118\118\118\118",
}
big = {
  [48]="\15\0\20\0\0\0\0\0\76\172\220\232\213\155\54\0\0\0\0\0\0\10\177\255\255\255\255\255\255\255\140\0\0\0\0\0\193\255\255\255\255\255\255\255\255\255\138\0\0\0\84\255\255\255\145\41\23\54\182\255\255\255\36\0\0\186\255\255\153\0\0\0\0\0\206\255\255\128\0\0\235\255\255\37\0\0\0\0\0\89\255\255\184\0\18\252\255\252\13\0\0\0\0\0\55\255\255\208\0\20\255\255\249\10\0\0\0\0\0\53\255\255\211\0\20\255\255\249\10\0\0\0\0\0\53\255\255\211\0\20\255\255\249\10\0\0\0\0\0\53\255\255\211\0\20\255\255\249\10\0\0\0\0\0\53\255\255\211\0\20\255\255\248\10\0\0\0\0\0\53\255\255\211\0\13\248\255\255\20\0\0\0\0\0\64\255\255\201\0\0\221\255\255\63\0\0\0\0\0\125\255\255\167\0\0\156\255\255\208\10\0\0\0\35\250\255\255\96\0\0\44\255\255\255\233\144\124\158\255\255\255\246\12\0\0\0\112\255\255\255\255\255\255\255\255\255\66\0\0\0\0\0\82\223\255\255\255\255\255\201\52\0\0\0\0\0\0\0\0\50\90\102\85\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [49]="\15\0\20\0\0\0\0\0\0\0\99\151\147\148\151\116\0\0\0\0\0\0\0\0\19\255\255\255\255\255\228\0\0\0\0\0\0\0\0\116\255\255\255\255\255\212\0\0\0\0\0\0\0\0\228\255\255\109\255\255\215\0\0\0\0\0\0\0\73\255\255\202\40\255\255\215\0\0\0\0\0\0\0\190\255\255\95\32\255\255\215\0\0\0\0\0\0\33\255\255\255\10\46\255\255\215\0\0\0\0\0\0\164\255\255\169\0\55\255\255\215\0\0\0\0\0\0\96\117\117\36\0\52\255\255\215\0\0\0\0\0\0\0\0\0\0\0\51\255\255\215\0\0\0\0\0\0\0\0\0\0\0\51\255\255\215\0\0\0\0\0\0\0\0\0\0\0\51\255\255\215\0\0\0\0\0\0\0\0\0\0\0\51\255\255\215\0\0\0\0\0\0\0\0\0\0\0\51\255\255\215\0\0\0\0\0\0\0\0\0\0\0\51\255\255\215\0\0\0\0\0\0\0\0\0\0\0\51\255\255\213\0\0\0\0\0\0\0\0\0\0\0\52\255\255\218\0\0\0\0\0\0\0\0\0\0\0\47\255\255\201\0\0\0\0\0\0\0\0\0\0\0\0\19\19\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [50]="\15\0\20\0\0\0\0\0\53\156\216\231\213\151\45\0\0\0\0\0\0\0\136\255\255\255\255\255\255\255\123\0\0\0\0\0\128\255\255\255\255\255\255\255\255\255\111\0\0\0\26\255\255\255\173\47\24\50\178\255\255\255\18\0\0\98\255\255\210\0\0\0\0\0\226\255\255\80\0\0\151\255\255\138\0\0\0\0\0\156\255\255\111\0\0\75\143\143\62\0\0\0\0\0\175\255\255\108\0\0\0\0\0\0\0\0\0\0\32\255\255\255\70\0\0\0\0\0\0\0\0\0\80\239\255\255\249\11\0\0\0\0\0\0\57\148\231\255\255\255\255\90\0\0\0\0\0\43\196\255\255\255\255\255\255\103\0\0\0\0\0\56\255\255\255\255\255\248\155\34\0\0\0\0\0\0\237\255\255\255\176\84\14\0\0\0\0\0\0\0\84\255\255\252\55\0\0\0\0\0\0\0\0\0\0\146\255\255\141\0\0\0\0\0\0\0\0\0\0\0\169\255\255\253\239\237\237\237\237\237\234\237\62\0\0\176\255\255\255\255\255\255\255\255\255\255\255\78\0\0\162\255\255\255\255\255\255\255\255\255\255\255\68\0\0\11\19\19\19\19\19\19\19\19\19\19\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [51]="\15\0\20\0\0\57\130\127\129\129\129\129\129\129\129\128\129\35\0\0\129\255\255\255\255\255\255\255\255\255\255\255\81\0\0\131\255\255\255\255\255\255\255\255\255\255\255\76\0\0\46\106\103\106\106\109\106\89\132\255\255\255\79\0\0\0\0\0\0\0\0\0\97\227\255\255\255\65\0\0\0\0\0\0\0\91\230\255\255\255\209\68\0\0\0\0\0\0\45\200\255\255\255\227\96\0\0\0\0\0\0\0\0\136\255\255\255\157\23\0\0\0\0\0\0\0\0\0\127\255\255\255\249\249\221\116\0\0\0\0\0\0\0\134\255\255\255\255\255\255\255\184\0\0\0\0\0\0\33\73\72\74\84\158\255\255\255\98\0\0\0\0\0\0\0\0\0\0\0\138\255\255\186\0\0\200\243\237\33\0\0\0\0\0\61\255\255\205\0\0\227\255\255\74\0\0\0\0\0\87\255\255\195\0\0\161\255\255\220\20\0\0\0\15\220\255\255\143\0\0\48\255\255\255\245\153\123\150\241\255\255\255\40\0\0\0\114\255\255\255\255\255\255\255\255\255\110\0\0\0\0\0\80\219\255\255\255\255\255\220\80\0\0\0\0\0\0\0\0\46\87\102\88\47\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [52]="\15\0\20\0\0\0\0\0\0\0\100\112\110\111\113\64\0\0\0\0\0\0\0\0\84\255\255\255\255\255\166\0\0\0\0\0\0\0\0\234\255\255\226\255\255\156\0\0\0\0\0\0\0\116\255\255\173\88\255\255\158\0\0\0\0\0\0\19\255\255\255\30\98\255\255\158\0\0\0\0\0\0\148\255\255\166\0\112\255\255\158\0\0\0\0\0\35\255\255\255\26\0\109\255\255\158\0\0\0\0\0\182\255\255\127\0\0\108\255\255\158\0\0\0\0\58\255\255\240\0\0\0\108\255\255\158\0\0\0\0\205\255\255\96\0\12\0\110\255\255\160\0\0\0\94\255\255\197\0\0\0\0\98\255\255\151\0\0\0\157\255\255\153\85\89\89\85\161\255\255\196\84\89\30\146\255\255\255\255\255\255\255\255\255\255\255\255\255\99\162\255\255\255\255\255\255\255\255\255\255\255\255\255\101\75\140\139\140\140\140\142\140\194\255\255\219\139\142\47\0\0\0\0\0\0\0\0\95\255\255\148\0\0\0\0\0\0\0\0\0\0\0\112\255\255\162\0\0\0\0\0\0\0\0\0\0\0\105\255\255\154\0\0\0\0\0\0\0\0\0\0\0\12\31\31\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [53]="\15\0\20\0\0\29\151\150\151\151\151\151\151\151\150\151\141\11\0\0\57\255\255\255\255\255\255\255\255\255\255\255\22\0\0\53\255\255\255\255\255\255\255\255\255\255\255\22\0\0\54\255\255\240\106\106\106\106\106\105\106\99\0\0\0\54\255\255\210\0\0\0\0\0\0\0\0\0\0\0\54\255\255\217\0\0\0\0\0\0\0\0\0\0\0\54\255\255\210\0\78\153\173\142\65\0\0\0\0\0\54\255\255\221\155\255\255\255\255\255\180\10\0\0\0\53\255\255\255\255\255\255\255\255\255\255\179\0\0\0\57\255\255\255\255\91\24\40\158\255\255\255\58\0\0\23\109\107\107\57\0\0\0\0\191\255\255\141\0\0\0\0\0\0\0\0\0\0\0\98\255\255\175\0\0\139\194\194\63\0\0\0\0\0\89\255\255\179\0\0\202\255\255\131\0\0\0\0\0\136\255\255\160\0\0\129\255\255\245\31\0\0\0\40\253\255\255\97\0\0\32\255\255\255\251\152\124\158\255\255\255\251\14\0\0\0\102\255\255\255\255\255\255\255\255\255\75\0\0\0\0\0\78\220\255\255\255\255\255\211\63\0\0\0\0\0\0\0\0\48\88\102\87\44\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [54]="\15\0\20\0\0\0\0\0\63\160\216\232\221\176\86\0\0\0\0\0\0\0\161\255\255\255\255\255\255\255\194\19\0\0\0\0\164\255\255\255\255\255\255\255\255\255\201\0\0\0\53\255\255\255\160\46\23\38\142\255\255\255\70\0\0\144\255\255\183\0\0\0\0\0\199\255\255\161\0\0\190\255\255\82\0\0\0\0\0\77\180\178\110\0\0\205\255\255\59\0\30\64\70\42\0\0\0\0\0\0\205\255\255\73\146\255\255\255\255\219\78\0\0\0\0\205\255\255\255\255\255\255\255\255\255\255\92\0\0\0\205\255\255\255\211\103\76\111\226\255\255\255\25\0\0\205\255\255\207\0\0\0\0\10\227\255\255\117\0\0\205\255\255\86\0\0\0\0\0\112\255\255\169\0\0\205\255\255\64\0\0\0\0\0\87\255\255\180\0\0\188\255\255\100\0\0\0\0\0\127\255\255\164\0\0\124\255\255\231\23\0\0\0\35\248\255\255\100\0\0\25\255\255\255\246\152\124\158\255\255\255\249\14\0\0\0\90\255\255\255\255\255\255\255\255\255\67\0\0\0\0\0\70\217\255\255\255\255\255\200\52\0\0\0\0\0\0\0\0\47\89\102\85\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [55]="\15\0\20\0\0\63\130\127\129\129\129\129\129\129\129\127\129\47\0\0\143\255\255\255\255\255\255\255\255\255\255\255\109\0\0\145\255\255\255\255\255\255\255\255\255\255\255\101\0\0\52\106\103\106\106\106\106\107\102\227\255\255\108\0\0\0\0\0\0\0\0\0\0\14\255\255\255\73\0\0\0\0\0\0\0\0\0\0\177\255\255\209\0\0\0\0\0\0\0\0\0\0\50\255\255\255\63\0\0\0\0\0\0\0\0\0\0\195\255\255\193\0\0\0\0\0\0\0\0\0\0\66\255\255\255\47\0\0\0\0\0\0\0\0\0\0\216\255\255\173\0\0\0\0\0\0\0\0\0\0\87\255\255\255\35\0\0\0\0\0\0\0\0\0\0\232\255\255\155\0\0\0\0\0\0\0\0\0\0\109\255\255\255\23\0\0\0\0\0\0\0\0\0\13\249\255\255\134\0\0\0\0\0\0\0\0\0\0\128\255\255\251\15\0\0\0\0\0\0\0\0\0\0\228\255\255\118\0\0\0\0\0\0\0\0\0\0\20\255\255\255\23\0\0\0\0\0\0\0\0\0\0\23\246\255\229\0\0\0\0\0\0\0\0\0\0\0\0\18\19\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [56]="\15\0\20\0\0\0\0\0\94\178\221\233\221\178\94\0\0\0\0\0\0\41\215\255\255\255\255\255\255\255\215\41\0\0\0\19\245\255\255\255\255\255\255\255\255\255\245\19\0\0\120\255\255\255\117\37\22\37\117\255\255\255\120\0\0\174\255\255\128\0\0\0\0\0\128\255\255\174\0\0\173\255\255\78\0\10\0\10\0\78\255\255\173\0\0\123\255\255\180\0\0\0\0\0\180\255\255\120\0\0\22\250\255\255\210\129\108\129\210\255\255\243\19\0\0\0\26\204\255\255\255\255\255\255\255\185\21\0\0\0\0\62\219\255\255\255\255\255\255\255\205\53\0\0\0\54\255\255\255\219\143\122\142\217\255\255\255\48\0\0\183\255\255\163\0\0\0\0\0\162\255\255\179\0\0\228\255\255\34\0\0\0\0\0\34\255\255\228\0\0\231\255\255\34\0\0\0\0\0\35\255\255\232\0\0\205\255\255\164\0\0\0\0\0\164\255\255\205\0\0\101\255\255\255\219\143\122\143\219\255\255\255\101\0\0\0\178\255\255\255\255\255\255\255\255\255\178\0\0\0\0\0\120\238\255\255\255\255\255\238\120\0\0\0\0\0\0\0\0\53\90\102\90\53\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [57]="\15\0\20\0\0\0\0\0\67\165\218\232\217\163\62\0\0\0\0\0\0\0\167\255\255\255\255\255\255\255\154\0\0\0\0\0\182\255\255\255\255\255\255\255\255\255\154\0\0\0\70\255\255\255\147\42\23\47\163\255\255\255\45\0\0\164\255\255\166\0\0\0\0\0\190\255\255\133\0\0\200\255\255\72\0\0\0\0\0\97\255\255\174\0\0\204\255\255\66\0\0\0\0\0\90\255\255\179\0\0\178\255\255\133\0\0\0\0\0\160\255\255\179\0\0\97\255\255\255\88\0\0\0\101\255\255\255\179\0\0\0\219\255\255\255\232\206\235\255\255\255\255\179\0\0\0\29\216\255\255\255\255\255\243\172\255\255\179\0\0\0\0\0\91\176\204\193\143\23\74\255\255\179\0\0\25\44\42\0\0\0\0\0\0\95\255\255\177\0\0\166\255\255\142\0\11\0\13\0\140\255\255\151\0\0\122\255\255\242\21\0\0\0\42\255\255\255\85\0\0\32\255\255\255\241\145\124\161\255\255\255\239\0\0\0\0\112\255\255\255\255\255\255\255\255\255\59\0\0\0\0\0\90\229\255\255\255\255\255\199\51\0\0\0\0\0\0\0\0\53\91\102\84\37\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [43]="\12\0\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\19\19\0\0\0\0\0\0\0\0\0\125\255\255\94\0\0\0\0\0\0\0\0\138\255\255\103\0\0\0\0\0\0\0\0\129\255\255\94\0\0\0\0\0\40\47\43\156\255\255\128\43\47\36\0\20\253\255\255\255\255\255\255\255\255\230\0\21\255\255\255\255\255\255\255\255\255\249\0\13\173\190\186\232\255\255\221\185\190\156\0\0\0\0\0\125\255\255\90\0\0\0\0\0\0\0\0\134\255\255\101\0\0\0\0\0\0\0\0\144\255\255\108\0\0\0\0\0\0\0\0\67\140\140\50\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [45]="\12\0\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\62\67\67\67\67\67\67\66\68\53\0\20\255\255\255\255\255\255\255\255\255\227\0\21\255\255\255\255\255\255\255\255\255\235\0\12\161\175\174\175\175\175\175\174\175\139\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [46]="\7\0\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\46\109\48\0\0\0\76\255\255\255\78\0\0\190\255\255\255\191\0\0\191\255\255\255\191\0\0\76\255\255\255\78\0\0\0\45\107\47\0\0\0\0\0\0\0\0\0",
}
tiny = {
  [48]="\6\0\9\0\21\235\255\255\234\20\141\255\36\36\255\141\229\208\0\0\208\229\242\189\0\0\189\242\216\221\0\0\221\216\110\255\86\87\255\111\0\169\255\255\170\0\0\0\31\31\0\0\0\0\0\0\0\0",
  [49]="\6\0\9\0\0\45\245\255\133\0\0\127\165\252\145\0\0\11\0\255\146\0\0\0\0\255\145\0\0\0\0\255\144\0\0\0\0\255\147\0\0\0\0\244\136\0\0\0\0\18\10\0\0\0\0\0\0\0",
  [50]="\6\0\9\0\33\245\252\255\200\0\127\255\24\70\255\69\13\19\0\75\255\51\0\0\37\255\169\0\0\32\249\182\0\0\37\248\255\78\78\33\112\255\255\255\255\111\0\16\19\16\16\0\0\0\0\0\0\0",
  [51]="\6\0\9\0\45\255\255\255\207\0\110\215\0\56\255\75\0\0\58\152\237\33\0\0\201\255\175\0\20\13\0\22\255\132\158\255\62\76\255\129\32\215\255\255\185\12\0\0\35\30\0\0\0\0\0\0\0\0",
  [52]="\6\0\9\0\0\0\99\255\240\0\0\14\244\251\242\0\0\166\232\139\255\0\47\255\29\114\255\0\218\255\147\219\255\117\169\211\229\254\255\169\0\0\0\131\253\0\0\0\0\16\29\0\0\0\0\0\0\0",
  [53]="\6\0\9\0\40\255\255\255\255\40\59\255\38\0\10\0\95\255\175\217\103\0\63\207\150\176\255\76\0\0\0\0\255\161\120\255\54\73\255\102\20\200\255\255\169\0\0\0\36\32\0\0\0\0\0\0\0\0",
  [54]="\6\0\9\0\0\175\255\255\252\37\78\255\64\25\201\106\178\238\121\218\122\0\188\255\173\156\255\114\180\255\0\0\232\205\92\255\80\55\255\141\0\158\255\255\193\13\0\0\30\36\0\0\0\0\0\0\0\0",
  [55]="\6\0\9\0\140\255\255\254\255\118\12\28\23\120\255\50\0\0\0\242\189\0\0\0\94\255\46\0\0\0\240\204\0\0\0\86\255\54\0\0\0\210\198\0\0\0\0\23\0\0\0\0\0\0\0\0\0\0",
  [56]="\6\0\9\0\25\232\255\255\229\24\118\255\23\24\255\114\54\250\117\119\250\52\10\209\255\255\209\0\168\255\0\0\255\167\180\255\41\41\255\179\29\209\255\255\209\28\0\0\36\36\0\0\0\0\0\0\0\0",
  [57]="\6\0\9\0\31\241\254\255\202\0\164\255\25\47\255\106\201\244\0\0\255\180\77\255\231\211\255\188\12\84\134\53\243\166\122\255\45\105\255\59\15\197\255\255\131\0\0\0\35\24\0\0\0\0\0\0\0\0",
  [126]="\6\0\9\0\0\118\222\222\118\0\0\196\109\109\196\0\0\69\249\249\69\0\0\0\29\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [43]="\6\0\9\0\0\0\0\0\0\0\0\0\70\70\0\0\0\0\194\194\0\0\66\158\235\235\158\66\82\199\249\249\199\82\0\0\194\194\0\0\0\0\119\119\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [45]="\6\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\63\155\153\153\155\63\92\229\227\227\229\92\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
}
icon = {
  dawn="\21\0\16\0\0\0\0\0\0\0\0\0\0\0\25\64\67\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\29\163\236\255\255\239\177\44\0\0\0\0\0\0\0\0\0\0\0\0\41\229\255\255\255\254\255\255\243\63\0\0\0\0\0\0\0\0\0\0\24\222\255\250\254\255\255\254\249\255\238\29\0\0\0\0\0\0\0\0\0\60\253\255\252\255\255\255\251\255\255\255\147\0\0\0\0\0\0\0\0\0\0\56\224\255\251\252\255\255\227\84\148\236\0\0\0\0\0\0\0\0\0\0\0\24\187\255\255\251\142\19\0\9\192\29\0\0\0\0\0\0\0\0\0\0\0\0\150\193\51\0\0\0\0\27\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ridge="\21\0\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\57\103\0\0\0\0\0\0\0\0\18\0\0\0\0\0\0\0\0\0\16\219\255\130\0\0\0\0\0\0\126\226\28\0\0\0\0\0\0\0\0\173\255\247\255\162\0\0\0\8\161\255\255\199\0\0\0\0\0\0\0\119\255\254\255\255\255\209\9\27\199\255\255\255\255\149\0\0\0\0\0\68\254\254\218\67\195\251\127\69\225\255\255\175\173\255\255\92\0\0\0\27\234\254\251\57\0\8\32\85\246\255\255\146\0\18\233\253\247\44\0\0\191\255\255\112\0\0\0\136\255\255\247\100\0\0\0\78\255\255\214\15\153\255\254\170\0\0\25\183\255\251\220\58\0\0\0\0\0\157\255\255\184\45\37\39\0\0\0\20\49\34\39\13\0\0\0\0\0\0\0\39\37\46\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  tx="\19\0\11\0\82\237\255\255\255\255\255\255\255\255\255\255\255\255\255\249\100\0\0\237\219\102\100\99\98\98\98\98\98\98\98\99\100\99\201\246\19\0\255\96\0\0\0\0\0\0\0\0\0\0\0\0\0\61\255\35\0\254\98\0\8\0\0\0\0\0\0\0\0\0\0\0\69\253\82\203\255\98\0\0\0\0\0\0\0\0\0\0\0\0\0\69\252\108\255\255\98\0\0\0\0\0\0\0\0\0\0\0\0\0\69\252\107\255\254\99\0\0\0\0\0\0\0\0\0\0\0\0\0\70\253\89\227\255\91\0\0\0\0\0\0\0\0\0\0\0\0\0\57\255\37\10\251\203\70\69\67\67\67\67\67\67\67\67\67\69\68\180\255\23\0\98\240\255\255\255\255\255\255\255\255\255\255\255\255\255\249\117\0\0\0\19\40\39\40\40\40\40\40\40\40\40\40\39\40\25\0\0\0",
  case="\36\0\57\0\0\0\0\0\0\0\0\0\0\0\0\185\251\249\251\251\251\251\251\251\251\251\249\251\209\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\16\254\255\255\255\255\255\255\255\255\255\255\255\255\255\38\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\89\154\152\154\154\154\154\154\154\154\154\153\154\107\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\13\13\13\13\13\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\12\13\13\13\13\13\11\0\0\0\0\0\0\75\188\248\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\251\199\91\0\0\0\125\255\243\157\133\133\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\132\133\133\150\231\255\151\0\75\255\188\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\162\255\107\208\236\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\214\238\255\152\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\118\255\254\127\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\96\254\255\131\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\99\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\130\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\98\255\255\131\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\99\255\254\128\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\96\254\255\145\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\111\255\220\226\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\201\245\93\255\164\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\136\255\128\0\148\255\214\122\100\99\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\98\99\100\116\200\255\173\0\0\0\110\235\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\245\130\0\0",
  lit="\28\0\4\0\201\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\255\222\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\222\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\254\255\238",
  bolt="\14\0\14\0\0\0\0\0\0\0\0\162\203\106\0\0\0\0\0\0\0\0\0\0\113\255\255\68\0\0\0\0\0\0\0\0\0\44\249\254\216\0\0\0\0\0\0\0\0\0\0\206\255\255\137\0\8\0\0\0\0\0\0\0\134\255\251\251\34\0\0\0\0\0\0\0\0\61\254\251\255\246\162\158\159\153\15\0\0\0\12\222\255\253\255\255\255\255\255\103\0\0\0\0\157\255\251\255\252\254\247\255\109\0\0\0\0\0\43\38\40\38\202\253\255\140\0\0\0\0\0\0\0\0\0\14\236\255\166\0\0\0\0\0\0\0\0\0\0\78\255\188\0\0\0\0\0\0\0\0\0\0\0\163\225\13\0\0\0\0\0\0\0\0\0\0\13\195\41\0\0\0\0\0\0\0\0\0\0\0\42\58\0\0\0\0\0\0\0\0",
  alert="\14\0\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\157\187\0\0\0\0\0\0\0\0\0\0\0\23\249\255\44\0\0\0\0\0\0\0\0\0\0\164\208\184\196\0\0\0\0\0\0\0\0\0\44\255\44\11\255\74\0\0\0\0\0\0\0\0\202\172\76\93\138\229\0\0\0\0\0\0\0\74\255\19\154\217\0\253\109\0\0\0\0\0\0\228\155\0\152\220\0\116\249\15\0\0\0\0\109\252\18\0\128\157\0\0\232\146\0\0\0\15\252\117\0\0\75\91\0\0\82\255\34\0\0\148\216\0\0\0\181\216\0\0\0\187\183\0\51\254\139\66\71\67\93\100\67\70\68\113\255\76\187\255\252\255\255\255\255\253\255\255\255\254\253\219\35\53\41\40\40\40\41\42\40\40\40\41\51\43",
  shield="\14\0\14\0\0\0\0\0\0\23\143\159\33\0\0\0\0\0\0\0\0\46\152\249\255\255\255\166\58\0\0\0\0\79\191\255\255\160\47\37\146\247\255\205\95\0\12\242\242\120\25\0\0\0\0\18\106\229\255\33\0\234\156\0\0\0\164\194\0\0\0\118\252\20\0\219\180\0\9\0\174\239\0\0\0\145\245\9\0\199\203\0\0\0\181\242\0\0\0\168\229\0\0\184\224\0\0\0\143\170\0\0\0\192\216\0\0\120\255\37\0\0\125\150\0\0\15\249\155\0\0\8\230\183\0\0\150\177\0\0\150\247\22\0\0\0\94\255\181\25\0\0\13\160\255\128\0\0\0\0\0\101\255\240\70\51\224\255\121\0\0\0\0\0\0\0\41\203\255\255\222\57\0\0\0\0\0\0\0\0\0\0\163\184\17\0\0\0\0\0",
  flight="\14\0\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\100\80\0\0\0\0\0\0\0\0\0\0\0\12\239\222\0\0\0\0\0\0\0\0\0\0\0\136\255\255\117\0\0\0\0\0\0\0\0\0\36\247\253\253\243\29\0\0\0\0\0\0\0\0\174\255\252\252\255\169\0\0\0\0\0\0\0\64\255\252\255\255\252\255\64\0\0\0\0\0\0\208\255\250\252\253\250\254\208\0\0\0\0\0\104\255\248\255\255\255\255\248\255\111\0\0\0\16\231\255\255\214\92\79\201\255\255\238\23\0\0\145\255\221\113\10\0\0\0\98\210\255\166\0\64\234\113\13\0\0\0\0\0\0\0\97\227\86\68\28\0\0\0\0\0\0\0\0\0\0\18\75\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  lock="\14\0\14\0\0\0\0\0\0\10\60\64\16\0\0\0\0\0\0\0\0\0\72\226\255\255\237\94\0\0\0\0\0\0\0\37\249\224\102\97\206\255\60\0\0\0\0\0\0\140\255\40\0\0\17\245\176\0\0\0\0\0\0\163\254\0\0\0\0\225\198\0\0\0\0\0\0\182\254\103\47\42\92\238\209\13\0\0\0\8\186\255\253\255\255\255\255\255\255\210\18\0\0\39\255\255\254\253\255\254\254\254\253\255\66\0\0\39\253\255\253\249\66\43\239\254\252\253\65\0\0\39\255\255\254\248\42\18\235\254\252\255\65\0\0\39\253\255\253\255\244\238\255\254\253\253\65\0\0\39\255\254\253\254\255\255\253\254\252\255\66\0\0\8\183\255\255\255\255\255\255\255\255\206\18\0\0\0\0\66\70\70\71\71\70\70\69\14\0\0",
  unlock="\14\0\14\0\0\0\0\0\0\10\60\64\16\0\0\0\0\0\0\0\0\0\72\228\255\255\239\98\0\0\0\0\0\0\0\38\249\215\102\97\200\243\54\0\0\0\0\0\0\144\255\16\0\0\0\19\17\0\0\0\0\0\0\162\254\0\0\0\0\0\0\0\0\0\0\0\0\167\254\76\45\42\66\66\64\13\0\0\0\8\186\255\253\255\255\255\255\255\255\210\19\0\0\39\255\255\254\254\255\254\255\252\251\255\66\0\0\39\253\255\253\249\66\43\239\254\252\253\65\0\0\39\255\255\254\248\42\18\235\254\252\255\65\0\0\39\253\255\253\255\244\238\255\254\253\253\65\0\0\39\255\254\253\254\255\255\253\254\252\255\66\0\0\8\183\255\255\255\255\255\255\255\255\206\18\0\0\0\0\66\70\70\71\71\70\70\69\14\0\0",
  signal="\14\0\14\0\0\0\0\0\0\0\0\0\0\0\0\11\18\0\0\0\0\0\0\0\0\0\0\0\0\188\234\83\0\0\0\0\0\0\0\0\0\0\0\219\255\104\0\0\0\0\0\0\0\0\18\10\0\212\254\99\0\0\0\0\0\0\0\79\238\190\0\213\255\100\0\0\0\0\0\0\0\97\255\216\0\212\255\100\0\0\0\0\10\21\0\93\254\210\0\212\255\100\0\0\0\0\191\238\63\78\255\211\0\212\255\100\0\0\0\0\217\255\79\75\255\211\0\212\255\100\0\17\10\0\211\254\75\76\255\211\0\212\255\100\84\237\190\0\211\254\76\76\254\210\0\211\254\100\106\255\220\0\213\255\78\78\255\214\0\215\255\102\91\249\202\0\202\250\69\69\250\202\0\203\250\91\8\42\29\0\29\42\0\0\42\29\0\29\42\8",
  radio="\14\0\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\26\0\0\0\0\0\0\0\0\31\0\0\0\70\245\51\0\0\0\0\0\0\25\248\102\0\0\215\210\49\93\0\0\0\0\97\57\179\238\10\49\255\80\156\255\10\95\108\0\235\197\53\255\82\101\254\48\245\135\76\255\255\107\96\255\46\245\141\104\254\48\250\122\87\255\255\121\83\255\47\244\144\58\255\72\173\250\13\125\139\11\225\212\48\255\92\0\228\191\54\123\0\0\0\0\127\70\156\246\16\0\88\255\53\0\0\0\0\0\0\26\255\122\0\0\0\48\0\0\0\0\0\0\0\0\55\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  tip="\10\0\6\0\160\255\251\255\255\255\255\252\255\189\0\182\255\251\255\255\252\255\205\17\0\10\208\255\252\253\255\229\26\0\0\0\30\231\255\253\245\51\0\0\0\0\0\50\243\255\74\0\0\0\0\0\0\0\94\117\0\0\0\0",
  wingS="\62\0\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\51\57\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\154\255\255\178\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\106\255\252\251\255\136\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\13\148\214\192\189\189\189\189\189\189\189\189\189\189\189\189\189\189\190\213\166\21\0\0\0\0\0\88\253\251\254\254\250\255\114\0\0\0\0\0\9\150\213\214\216\216\216\216\216\216\216\216\216\216\216\216\216\216\215\215\163\25\162\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\197\0\0\0\0\66\253\254\254\254\254\254\252\255\92\0\0\0\0\171\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\195\240\249\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\253\249\255\170\0\0\58\244\253\253\255\255\255\255\254\251\254\83\0\0\141\255\249\253\252\251\251\251\251\251\251\251\251\251\251\251\251\251\251\251\252\249\255\180\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\253\255\251\255\159\49\234\255\253\254\254\250\246\255\254\254\254\247\58\126\255\251\255\254\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\212\26\177\236\236\238\238\238\238\238\238\238\238\238\238\238\238\238\238\246\255\253\255\253\255\249\255\254\255\251\255\91\65\255\252\254\254\255\252\255\253\255\253\255\241\216\217\216\216\216\216\216\216\216\216\216\216\216\216\216\235\192\41\0\0\16\17\17\17\17\17\17\17\17\17\17\17\17\17\18\19\36\212\255\252\255\254\255\254\255\251\255\115\0\0\89\255\252\254\254\255\255\255\253\255\230\44\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\25\216\255\250\253\254\255\251\255\140\0\0\0\0\112\255\250\254\254\253\251\252\236\43\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\43\251\255\255\252\249\255\155\0\0\0\0\0\0\126\255\250\252\255\255\255\71\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\199\223\255\255\203\10\0\0\0\0\0\0\0\181\255\255\228\205\95\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\77\85\8\0\0\0\0\0\0\0\0\0\78\84\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  wing="\62\0\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\16\203\219\32\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\180\255\255\205\10\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\60\180\158\156\156\156\156\156\156\156\156\156\156\156\156\156\156\155\182\82\0\0\0\0\0\0\0\167\255\255\255\255\191\0\0\0\0\0\0\0\59\182\157\156\156\156\156\156\156\156\156\156\156\156\156\156\156\155\180\81\0\0\197\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\248\54\0\0\0\0\0\143\255\255\156\135\255\255\170\0\0\0\0\0\33\234\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\226\0\0\81\207\186\185\185\185\185\185\185\185\185\185\185\185\185\185\186\185\242\255\230\42\0\0\0\131\255\255\183\0\0\157\255\255\160\0\0\0\25\213\255\249\187\186\186\185\185\185\185\185\185\185\185\185\185\185\185\184\207\105\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\80\254\255\230\31\0\116\255\255\193\11\0\0\0\168\255\255\142\0\12\210\255\255\107\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\88\253\255\198\109\255\255\212\18\0\0\0\0\0\191\255\255\122\175\255\255\114\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\113\255\255\255\255\222\25\0\0\0\0\0\0\10\201\255\255\255\255\142\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\117\145\216\239\50\0\0\0\0\0\0\0\0\29\227\232\144\131\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\19\25\0\0\0\0\0\0\0\0\0\0\18\25\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  halo="\44\0\44\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\10\11\12\12\12\12\11\10\9\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\11\13\15\16\18\19\19\19\19\18\17\15\13\11\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\11\14\17\20\22\24\25\26\27\27\26\25\24\22\20\18\15\12\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\10\14\17\21\24\27\30\32\34\36\36\36\36\34\33\30\28\24\21\18\14\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\12\16\20\24\28\33\36\40\42\44\46\47\47\46\44\43\40\37\33\29\25\21\16\12\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\12\17\22\27\31\37\41\45\49\52\55\57\58\58\57\55\53\50\46\42\37\32\27\22\18\13\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\12\17\23\28\34\40\45\51\56\60\64\67\69\71\71\69\67\64\61\56\51\46\40\34\29\23\18\13\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\12\17\23\29\35\42\48\55\61\67\72\77\81\83\84\84\83\81\77\73\68\62\56\49\43\36\29\23\18\12\8\0\0\0\0\0\0\0\0\0\0\0\0\10\16\22\28\35\43\49\57\65\72\79\85\90\94\97\98\98\97\94\91\86\80\73\66\58\51\43\36\29\23\17\11\0\0\0\0\0\0\0\0\0\0\0\8\14\20\27\34\42\50\58\66\75\84\91\98\104\109\112\114\114\112\110\105\98\92\85\77\68\59\51\43\35\28\21\15\9\0\0\0\0\0\0\0\0\0\0\11\17\24\32\40\48\57\67\76\86\95\104\112\117\118\119\119\119\119\118\117\113\105\96\87\78\68\58\49\41\33\25\18\12\0\0\0\0\0\0\0\0\0\9\14\21\28\37\45\55\65\75\86\96\107\116\119\118\118\118\118\118\118\118\118\119\116\108\97\88\77\66\56\47\38\29\22\15\9\0\0\0\0\0\0\0\0\11\17\24\32\41\51\61\72\84\95\107\117\118\118\118\118\118\118\118\118\118\118\118\118\117\108\96\85\74\63\52\43\34\25\18\12\0\0\0\0\0\0\0\0\13\20\27\36\46\56\67\79\91\104\116\118\118\118\118\118\118\118\118\118\118\118\118\118\118\117\105\93\81\68\57\47\37\28\21\14\8\0\0\0\0\0\0\9\15\22\30\39\49\60\72\85\98\112\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\113\99\87\74\62\51\41\31\23\15\9\0\0\0\0\0\0\10\16\24\33\42\52\64\77\90\104\117\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\117\106\92\79\66\54\43\34\25\17\10\0\0\0\0\0\0\11\17\25\34\44\55\67\80\94\109\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\111\96\82\69\56\45\35\26\18\12\0\0\0\0\0\0\12\18\26\35\46\57\69\83\97\112\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\114\98\84\71\58\47\37\27\19\13\0\0\0\0\0\0\12\19\27\36\47\58\71\84\98\114\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\115\100\86\72\59\48\38\28\20\13\0\0\0\0\0\0\12\19\27\36\47\58\71\84\98\114\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\115\100\86\72\59\48\38\28\20\13\0\0\0\0\0\0\12\19\27\36\46\57\70\83\97\112\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\114\99\85\71\58\47\37\28\20\13\0\0\0\0\0\0\11\18\25\34\44\55\67\81\94\110\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\112\96\83\69\57\46\35\26\19\12\0\0\0\0\0\0\10\16\24\33\43\53\65\77\91\105\117\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\118\107\92\79\66\54\44\34\25\17\11\0\0\0\0\0\0\9\15\22\30\40\50\61\73\86\98\113\119\118\118\118\118\118\118\118\118\118\118\118\118\118\118\119\114\100\87\75\62\51\41\32\23\16\10\0\0\0\0\0\0\0\13\20\27\36\46\56\67\80\92\105\116\118\118\118\118\118\118\118\118\118\118\118\118\118\118\117\107\94\81\69\58\47\38\29\21\14\8\0\0\0\0\0\0\0\11\17\25\33\42\51\62\73\85\96\108\117\118\118\118\118\118\118\118\118\118\118\118\118\118\109\97\86\75\63\53\43\34\26\18\12\0\0\0\0\0\0\0\0\9\15\22\29\37\46\56\65\76\87\97\108\117\119\118\118\118\118\118\118\118\118\119\117\110\99\89\78\67\57\47\38\30\22\15\10\0\0\0\0\0\0\0\0\0\12\18\25\32\41\49\58\68\78\87\96\105\113\117\119\119\118\118\119\119\118\114\106\97\89\79\69\59\50\42\33\26\19\12\0\0\0\0\0\0\0\0\0\0\9\14\21\27\35\43\51\59\68\77\85\93\99\106\111\114\115\115\114\111\107\100\93\86\78\69\60\52\44\36\28\21\15\10\0\0\0\0\0\0\0\0\0\0\0\11\16\22\29\36\43\51\59\66\74\81\87\92\96\99\100\100\99\96\92\87\82\74\67\59\52\44\37\30\23\17\11\0\0\0\0\0\0\0\0\0\0\0\0\0\12\18\23\29\36\43\49\56\62\68\74\79\82\85\86\86\85\83\79\74\69\63\57\50\43\37\30\24\18\13\8\0\0\0\0\0\0\0\0\0\0\0\0\0\8\13\18\23\29\35\41\46\52\57\62\66\69\71\72\72\71\69\66\62\58\53\47\41\35\30\24\19\14\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\13\18\23\27\33\38\43\47\51\54\56\58\59\59\58\57\54\51\47\43\38\33\28\23\18\14\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\12\17\21\25\29\34\37\41\43\45\47\48\48\47\46\44\41\38\34\30\26\21\17\13\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\11\15\18\22\25\28\31\34\36\37\38\38\37\36\34\32\29\25\22\19\15\12\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\12\15\18\21\23\25\26\27\28\28\28\26\25\23\21\18\15\12\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\12\14\16\17\19\19\20\20\20\19\17\16\14\12\10\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\9\11\12\12\13\13\12\12\11\9\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  star="\5\0\5\0\0\0\78\0\0\0\0\188\25\0\69\175\255\191\83\0\24\201\44\0\0\0\92\0\0",
  corner="\6\0\6\0\253\255\250\140\47\8\255\231\62\0\0\0\248\58\0\0\0\0\141\0\0\0\0\0\42\0\0\0\0\0\0\0\0\0\0\0",
  r0="\6\0\6\0\0\0\0\0\0\0\42\0\0\0\0\0\141\0\0\0\0\0\248\58\0\0\0\0\255\231\62\0\0\0\253\255\250\140\47\8",
  r1="\6\0\6\0\0\0\0\0\0\0\0\0\0\0\0\42\0\0\0\0\0\141\0\0\0\0\58\248\0\0\0\62\231\255\8\47\140\250\255\253",
  r2="\6\0\6\0\8\47\140\250\255\253\0\0\0\62\231\255\0\0\0\0\58\248\0\0\0\0\0\141\0\0\0\0\0\42\0\0\0\0\0\0",
}


words = {
  ["TELEM LOST"]="\73\0\11\0\97\239\237\227\224\237\239\97\90\223\231\239\239\239\54\184\208\0\0\0\0\90\223\231\239\239\239\54\36\216\222\142\0\0\0\157\223\202\15\0\0\0\0\184\208\0\0\0\0\0\0\97\223\255\223\97\0\0\0\76\220\255\235\99\0\97\239\237\227\224\237\239\97\89\220\217\255\255\217\219\89\117\255\241\221\222\221\50\239\255\0\0\0\0\117\255\241\221\222\221\50\48\255\255\253\12\0\22\255\255\255\21\0\0\0\0\239\255\0\0\0\0\0\107\255\255\218\255\255\108\0\56\255\255\189\248\255\99\89\220\217\255\255\217\219\89\0\0\0\224\249\0\0\0\108\255\72\0\0\0\0\229\255\0\0\0\0\108\255\72\0\0\0\0\45\255\246\255\82\0\101\255\243\255\19\0\0\0\0\229\255\0\0\0\0\20\255\244\30\0\29\244\255\20\153\255\51\0\19\206\140\0\0\0\224\249\0\0\0\0\0\0\229\252\0\0\0\110\255\118\43\47\38\0\231\255\0\0\0\0\110\255\118\43\47\38\0\43\255\183\255\179\0\200\251\197\255\16\0\0\0\0\231\255\0\0\0\0\82\255\125\0\11\0\125\255\82\114\255\197\78\15\0\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\113\255\255\255\255\255\13\231\255\0\0\0\0\113\255\255\255\255\255\13\42\255\146\201\255\18\255\175\178\255\16\0\0\0\0\231\255\0\0\0\0\110\255\88\0\0\0\88\255\110\11\168\255\255\255\160\11\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\110\255\142\77\82\70\0\231\255\13\0\0\0\110\255\142\77\82\70\0\42\255\139\106\255\108\255\79\180\255\16\0\0\0\0\231\255\13\0\0\0\94\255\107\0\13\0\107\255\94\0\0\35\103\207\255\155\0\0\0\229\252\0\0\0\0\0\0\228\251\0\0\0\108\255\64\0\0\0\0\231\255\0\0\0\0\108\255\64\0\0\0\0\42\255\148\19\255\235\255\0\191\255\16\0\0\0\0\231\255\0\0\0\0\35\255\211\0\0\0\211\255\35\163\184\0\0\0\255\234\0\0\0\228\251\0\0\0\0\0\0\233\255\0\0\0\113\255\190\148\151\148\33\231\255\148\143\145\88\113\255\190\148\151\148\33\43\255\164\0\212\255\189\0\205\255\16\0\0\0\0\231\255\148\143\145\88\0\158\255\216\146\216\255\158\0\162\255\193\116\183\255\162\0\0\0\233\255\0\0\0\0\0\0\215\237\0\0\0\107\255\255\255\255\255\64\209\255\255\255\255\172\107\255\255\255\255\255\64\40\255\153\0\111\255\91\0\189\255\15\0\0\0\0\209\255\255\255\255\172\0\0\155\255\255\255\156\0\0\0\164\255\255\255\180\16\0\0\0\215\237\0\0\0\0\0\0\15\16\0\0\0\0\19\15\14\14\14\0\15\19\14\14\14\0\0\19\15\14\14\14\0\0\19\11\0\0\19\0\0\13\18\0\0\0\0\0\15\19\14\14\14\0\0\0\0\15\37\15\0\0\0\0\0\18\38\21\0\0\0\0\0\15\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["FAILSAFE"]="\55\0\11\0\63\223\231\239\238\239\67\0\0\0\150\208\136\0\0\0\88\241\68\184\208\0\0\0\0\0\76\220\255\235\99\0\0\0\0\150\208\136\0\0\0\63\223\231\239\238\239\67\90\223\231\239\239\239\54\79\255\250\220\220\220\62\0\0\25\255\255\255\15\0\0\110\255\86\239\255\0\0\0\0\56\255\255\189\248\255\99\0\0\25\255\255\255\15\0\0\79\255\250\220\220\220\62\117\255\241\221\222\221\50\72\255\117\0\0\0\0\0\0\106\255\174\255\89\0\0\109\255\85\229\255\0\0\0\0\153\255\51\0\19\206\140\0\0\106\255\174\255\89\0\0\72\255\117\0\0\0\0\108\255\72\0\0\0\0\73\255\117\0\0\0\0\0\0\201\255\58\255\185\0\0\110\255\86\231\255\0\0\0\0\114\255\197\78\15\0\0\0\0\201\255\58\255\185\0\0\73\255\117\0\0\0\0\110\255\118\43\47\38\0\77\255\251\226\230\191\0\0\19\255\205\0\224\255\14\0\110\255\86\231\255\0\0\0\0\11\168\255\255\255\160\11\0\19\255\205\0\224\255\14\0\77\255\251\226\230\191\0\113\255\255\255\255\255\13\76\255\229\189\191\160\0\0\92\255\200\111\210\255\85\0\110\255\86\231\255\13\0\0\0\0\0\35\103\207\255\155\0\92\255\200\111\210\255\85\0\76\255\229\189\191\160\0\110\255\142\77\82\70\0\72\255\111\0\0\0\0\0\183\255\255\255\255\255\177\0\110\255\85\231\255\0\0\0\0\163\184\0\0\0\255\234\0\183\255\255\255\255\255\177\0\72\255\111\0\0\0\0\108\255\64\0\0\0\0\74\255\129\0\0\0\0\19\255\243\20\16\22\250\255\18\110\255\86\231\255\148\143\145\88\162\255\193\116\183\255\162\19\255\243\20\16\22\250\255\18\74\255\129\0\0\0\0\113\255\190\148\151\148\33\68\255\117\0\0\0\0\88\255\141\0\0\0\146\255\87\103\255\80\209\255\255\255\255\172\0\164\255\255\255\180\16\88\255\141\0\0\0\146\255\87\68\255\117\0\0\0\0\107\255\255\255\255\255\64\0\19\0\0\0\0\0\12\18\0\0\0\0\0\18\12\0\20\0\15\19\14\14\14\0\0\0\18\38\21\0\0\12\18\0\0\0\0\0\18\12\0\19\0\0\0\0\0\0\19\15\14\14\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["LOW LINK"]="\57\0\11\0\184\208\0\0\0\0\0\0\97\223\255\223\97\0\0\148\223\48\0\23\220\190\0\0\84\222\105\0\0\0\0\184\208\0\0\0\0\88\241\68\48\223\196\0\0\0\148\223\20\152\223\23\0\0\189\222\45\239\255\0\0\0\0\0\107\255\255\218\255\255\108\0\124\255\116\0\78\255\255\38\0\167\255\74\0\0\0\0\239\255\0\0\0\0\110\255\86\65\255\255\125\0\0\194\255\25\197\255\32\0\166\255\134\0\229\255\0\0\0\0\20\255\244\30\0\29\244\255\20\43\255\185\0\146\255\255\95\0\237\255\11\0\0\0\0\229\255\0\0\0\0\109\255\85\63\255\255\255\34\0\188\255\24\189\255\0\110\255\169\0\0\231\255\0\0\0\0\82\255\125\0\11\0\125\255\82\0\248\249\0\216\229\254\160\0\255\198\0\0\0\0\0\231\255\0\0\0\0\110\255\86\61\255\174\255\195\0\190\255\24\194\255\86\255\204\0\0\0\231\255\0\0\0\0\110\255\88\0\0\0\88\255\110\0\177\255\41\255\146\197\222\61\255\125\0\0\0\0\0\231\255\0\0\0\0\110\255\86\57\255\131\133\255\51\172\255\24\191\255\255\255\176\0\0\0\231\255\13\0\0\0\94\255\107\0\13\0\107\255\94\0\107\255\128\255\69\128\255\141\255\59\0\0\0\0\0\231\255\13\0\0\0\110\255\86\57\255\148\0\255\211\179\255\25\185\255\226\185\255\87\0\0\231\255\0\0\0\0\35\255\211\0\0\0\211\255\35\0\44\255\224\255\15\65\255\231\255\11\0\0\0\0\0\231\255\0\0\0\0\110\255\85\57\255\157\0\113\255\255\255\28\187\255\45\0\255\250\14\0\231\255\148\143\145\88\0\158\255\216\146\216\255\158\0\0\0\239\255\224\0\18\255\255\197\0\0\0\0\0\0\231\255\148\143\145\88\110\255\86\58\255\156\0\0\212\255\255\30\194\255\29\0\107\255\167\0\209\255\255\255\255\172\0\0\155\255\255\255\156\0\0\0\0\160\255\145\0\0\188\255\114\0\0\0\0\0\0\209\255\255\255\255\172\103\255\80\54\255\143\0\0\53\255\246\26\178\255\28\0\0\198\255\66\15\19\14\14\14\0\0\0\0\15\37\15\0\0\0\0\0\0\19\0\0\0\0\19\0\0\0\0\0\0\0\15\19\14\14\14\0\0\20\0\0\19\10\0\0\0\15\19\0\12\19\0\0\0\0\19\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["SET CELLS"]="\60\0\11\0\0\76\220\255\235\99\0\90\223\231\239\239\239\54\97\239\237\227\224\237\239\97\0\0\0\0\0\13\155\252\255\183\36\0\90\223\231\239\239\239\54\184\208\0\0\0\0\184\208\0\0\0\0\0\76\220\255\235\99\0\56\255\255\189\248\255\99\117\255\241\221\222\221\50\89\220\217\255\255\217\219\89\0\0\0\0\0\201\255\238\224\255\238\24\117\255\241\221\222\221\50\239\255\0\0\0\0\239\255\0\0\0\0\56\255\255\189\248\255\99\153\255\51\0\19\206\140\108\255\72\0\0\0\0\0\0\0\224\249\0\0\0\0\0\0\0\108\255\160\0\0\112\255\155\108\255\72\0\0\0\0\229\255\0\0\0\0\229\255\0\0\0\0\153\255\51\0\19\206\140\114\255\197\78\15\0\0\110\255\118\43\47\38\0\0\0\0\229\252\0\0\0\0\0\0\0\200\255\25\0\0\0\74\55\110\255\118\43\47\38\0\231\255\0\0\0\0\231\255\0\0\0\0\114\255\197\78\15\0\0\11\168\255\255\255\160\11\113\255\255\255\255\255\13\0\0\0\229\252\0\0\0\0\0\0\0\231\255\10\0\0\0\0\0\113\255\255\255\255\255\13\231\255\0\0\0\0\231\255\0\0\0\0\11\168\255\255\255\160\11\0\0\35\103\207\255\155\110\255\142\77\82\70\0\0\0\0\229\252\0\0\0\0\0\0\0\213\255\15\0\0\0\23\20\110\255\142\77\82\70\0\231\255\13\0\0\0\231\255\13\0\0\0\0\0\35\103\207\255\155\163\184\0\0\0\255\234\108\255\64\0\0\0\0\0\0\0\228\251\0\0\0\0\0\0\0\138\255\109\0\0\66\255\157\108\255\64\0\0\0\0\231\255\0\0\0\0\231\255\0\0\0\0\163\184\0\0\0\255\234\162\255\193\116\183\255\162\113\255\190\148\151\148\33\0\0\0\233\255\0\0\0\0\0\0\0\24\249\255\169\154\255\255\52\113\255\190\148\151\148\33\231\255\148\143\145\88\231\255\148\143\145\88\162\255\193\116\183\255\162\0\164\255\255\255\180\16\107\255\255\255\255\255\64\0\0\0\215\237\0\0\0\0\0\0\0\0\48\213\255\255\235\74\0\107\255\255\255\255\255\64\209\255\255\255\255\172\209\255\255\255\255\172\0\164\255\255\255\180\16\0\0\18\38\21\0\0\0\19\15\14\14\14\0\0\0\0\15\16\0\0\0\0\0\0\0\0\0\0\30\33\0\0\0\0\19\15\14\14\14\0\15\19\14\14\14\0\15\19\14\14\14\0\0\0\18\38\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["BATTERY"]="\55\0\11\0\53\189\198\205\188\107\0\0\0\0\0\150\208\136\0\0\0\97\239\237\227\224\237\239\97\97\239\237\227\224\237\239\97\90\223\231\239\239\239\54\177\224\237\235\180\44\0\184\221\43\0\0\69\223\151\80\255\254\224\255\255\127\0\0\0\25\255\255\255\15\0\0\89\220\217\255\255\217\219\89\89\220\217\255\255\217\219\89\117\255\241\221\222\221\50\233\255\219\227\255\243\23\94\255\184\0\0\215\255\61\72\255\103\0\0\255\227\0\0\0\106\255\174\255\89\0\0\0\0\0\224\249\0\0\0\0\0\0\224\249\0\0\0\108\255\72\0\0\0\0\230\255\0\0\123\255\101\0\194\255\35\62\255\160\0\74\255\146\46\97\255\124\0\0\0\201\255\58\255\185\0\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\110\255\118\43\47\38\0\232\255\0\0\89\255\110\0\44\255\185\204\255\24\0\78\255\255\255\255\231\24\0\0\19\255\205\0\224\255\14\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\113\255\255\255\255\255\13\227\255\153\153\252\255\36\0\0\165\255\255\136\0\0\74\255\147\48\76\255\219\0\0\92\255\200\111\210\255\85\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\110\255\142\77\82\70\0\224\255\255\255\255\77\0\0\0\22\255\251\11\0\0\72\255\100\0\0\189\255\22\0\183\255\255\255\255\255\177\0\0\0\0\228\251\0\0\0\0\0\0\228\251\0\0\0\108\255\64\0\0\0\0\230\255\0\110\255\100\0\0\0\0\250\224\0\0\0\77\255\206\147\175\255\231\0\19\255\243\20\16\22\250\255\18\0\0\0\233\255\0\0\0\0\0\0\233\255\0\0\0\113\255\190\148\151\148\33\235\255\0\0\252\255\14\0\0\0\255\233\0\0\0\74\255\255\255\255\216\53\0\88\255\141\0\0\0\146\255\87\0\0\0\215\237\0\0\0\0\0\0\215\237\0\0\0\107\255\255\255\255\255\64\217\242\10\0\103\255\117\0\0\0\237\215\0\0\0\0\19\15\13\12\0\0\0\12\18\0\0\0\0\0\18\12\0\0\0\15\16\0\0\0\0\0\0\15\16\0\0\0\0\19\15\14\14\14\0\15\18\0\0\0\18\19\0\0\0\16\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["CRITICAL BAT"]="\81\0\11\0\0\13\155\252\255\183\36\0\177\224\237\235\180\44\0\88\241\68\97\239\237\227\224\237\239\97\88\241\68\0\13\155\252\255\183\36\0\0\0\0\150\208\136\0\0\0\184\208\0\0\0\0\0\0\0\0\53\189\198\205\188\107\0\0\0\0\0\150\208\136\0\0\0\97\239\237\227\224\237\239\97\0\201\255\238\224\255\238\24\233\255\219\227\255\243\23\110\255\86\89\220\217\255\255\217\219\89\110\255\86\0\201\255\238\224\255\238\24\0\0\25\255\255\255\15\0\0\239\255\0\0\0\0\0\0\0\0\80\255\254\224\255\255\127\0\0\0\25\255\255\255\15\0\0\89\220\217\255\255\217\219\89\108\255\160\0\0\112\255\155\230\255\0\0\123\255\101\109\255\85\0\0\0\224\249\0\0\0\109\255\85\108\255\160\0\0\112\255\155\0\0\106\255\174\255\89\0\0\229\255\0\0\0\0\0\0\0\0\72\255\103\0\0\255\227\0\0\0\106\255\174\255\89\0\0\0\0\0\224\249\0\0\0\200\255\25\0\0\0\74\55\232\255\0\0\89\255\110\110\255\86\0\0\0\229\252\0\0\0\110\255\86\200\255\25\0\0\0\74\55\0\0\201\255\58\255\185\0\0\231\255\0\0\0\0\0\0\0\0\74\255\146\46\97\255\124\0\0\0\201\255\58\255\185\0\0\0\0\0\229\252\0\0\0\231\255\10\0\0\0\0\0\227\255\153\153\252\255\36\110\255\86\0\0\0\229\252\0\0\0\110\255\86\231\255\10\0\0\0\0\0\0\19\255\205\0\224\255\14\0\231\255\0\0\0\0\0\0\0\0\78\255\255\255\255\231\24\0\0\19\255\205\0\224\255\14\0\0\0\0\229\252\0\0\0\213\255\15\0\0\0\23\20\224\255\255\255\255\77\0\110\255\86\0\0\0\229\252\0\0\0\110\255\86\213\255\15\0\0\0\23\20\0\92\255\200\111\210\255\85\0\231\255\13\0\0\0\0\0\0\0\74\255\147\48\76\255\219\0\0\92\255\200\111\210\255\85\0\0\0\0\229\252\0\0\0\138\255\109\0\0\66\255\157\230\255\0\110\255\100\0\110\255\85\0\0\0\228\251\0\0\0\110\255\85\138\255\109\0\0\66\255\157\0\183\255\255\255\255\255\177\0\231\255\0\0\0\0\0\0\0\0\72\255\100\0\0\189\255\22\0\183\255\255\255\255\255\177\0\0\0\0\228\251\0\0\0\24\249\255\169\154\255\255\52\235\255\0\0\252\255\14\110\255\86\0\0\0\233\255\0\0\0\110\255\86\24\249\255\169\154\255\255\52\19\255\243\20\16\22\250\255\18\231\255\148\143\145\88\0\0\0\0\77\255\206\147\175\255\231\0\19\255\243\20\16\22\250\255\18\0\0\0\233\255\0\0\0\0\48\213\255\255\235\74\0\217\242\10\0\103\255\117\103\255\80\0\0\0\215\237\0\0\0\103\255\80\0\48\213\255\255\235\74\0\88\255\141\0\0\0\146\255\87\209\255\255\255\255\172\0\0\0\0\74\255\255\255\255\216\53\0\88\255\141\0\0\0\146\255\87\0\0\0\215\237\0\0\0\0\0\0\30\33\0\0\0\15\18\0\0\0\18\19\0\20\0\0\0\0\15\16\0\0\0\0\20\0\0\0\0\30\33\0\0\0\12\18\0\0\0\0\0\18\12\15\19\14\14\14\0\0\0\0\0\0\19\15\13\12\0\0\0\12\18\0\0\0\0\0\18\12\0\0\0\15\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["LOW BAT"]="\56\0\11\0\184\208\0\0\0\0\0\0\97\223\255\223\97\0\0\148\223\48\0\23\220\190\0\0\84\222\105\0\0\0\0\53\189\198\205\188\107\0\0\0\0\0\150\208\136\0\0\0\97\239\237\227\224\237\239\97\239\255\0\0\0\0\0\107\255\255\218\255\255\108\0\124\255\116\0\78\255\255\38\0\167\255\74\0\0\0\0\80\255\254\224\255\255\127\0\0\0\25\255\255\255\15\0\0\89\220\217\255\255\217\219\89\229\255\0\0\0\0\20\255\244\30\0\29\244\255\20\43\255\185\0\146\255\255\95\0\237\255\11\0\0\0\0\72\255\103\0\0\255\227\0\0\0\106\255\174\255\89\0\0\0\0\0\224\249\0\0\0\231\255\0\0\0\0\82\255\125\0\11\0\125\255\82\0\248\249\0\216\229\254\160\0\255\198\0\0\0\0\0\74\255\146\46\97\255\124\0\0\0\201\255\58\255\185\0\0\0\0\0\229\252\0\0\0\231\255\0\0\0\0\110\255\88\0\0\0\88\255\110\0\177\255\41\255\146\197\222\61\255\125\0\0\0\0\0\78\255\255\255\255\231\24\0\0\19\255\205\0\224\255\14\0\0\0\0\229\252\0\0\0\231\255\13\0\0\0\94\255\107\0\13\0\107\255\94\0\107\255\128\255\69\128\255\141\255\59\0\0\0\0\0\74\255\147\48\76\255\219\0\0\92\255\200\111\210\255\85\0\0\0\0\229\252\0\0\0\231\255\0\0\0\0\35\255\211\0\0\0\211\255\35\0\44\255\224\255\15\65\255\231\255\11\0\0\0\0\0\72\255\100\0\0\189\255\22\0\183\255\255\255\255\255\177\0\0\0\0\228\251\0\0\0\231\255\148\143\145\88\0\158\255\216\146\216\255\158\0\0\0\239\255\224\0\18\255\255\197\0\0\0\0\0\0\77\255\206\147\175\255\231\0\19\255\243\20\16\22\250\255\18\0\0\0\233\255\0\0\0\209\255\255\255\255\172\0\0\155\255\255\255\156\0\0\0\0\160\255\145\0\0\188\255\114\0\0\0\0\0\0\74\255\255\255\255\216\53\0\88\255\141\0\0\0\146\255\87\0\0\0\215\237\0\0\0\15\19\14\14\14\0\0\0\0\15\37\15\0\0\0\0\0\0\19\0\0\0\0\19\0\0\0\0\0\0\0\0\19\15\13\12\0\0\0\12\18\0\0\0\0\0\18\12\0\0\0\15\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["DISARMED"]="\60\0\11\0\120\223\233\237\193\77\0\0\88\241\68\0\76\220\255\235\99\0\0\0\0\150\208\136\0\0\0\177\224\237\235\180\44\0\36\216\222\142\0\0\0\157\223\202\15\90\223\231\239\239\239\54\120\223\233\237\193\77\0\0\156\255\230\221\255\255\107\0\110\255\86\56\255\255\189\248\255\99\0\0\25\255\255\255\15\0\0\233\255\219\227\255\243\23\48\255\255\253\12\0\22\255\255\255\21\117\255\241\221\222\221\50\156\255\230\221\255\255\107\0\148\255\42\0\24\232\255\24\109\255\85\153\255\51\0\19\206\140\0\0\106\255\174\255\89\0\0\230\255\0\0\123\255\101\45\255\246\255\82\0\101\255\243\255\19\108\255\72\0\0\0\0\148\255\42\0\24\232\255\24\150\255\56\0\0\106\255\94\110\255\86\114\255\197\78\15\0\0\0\0\201\255\58\255\185\0\0\232\255\0\0\89\255\110\43\255\183\255\179\0\200\251\197\255\16\110\255\118\43\47\38\0\150\255\56\0\0\106\255\94\150\255\54\0\0\75\255\122\110\255\86\11\168\255\255\255\160\11\0\19\255\205\0\224\255\14\0\227\255\153\153\252\255\36\42\255\146\201\255\18\255\175\178\255\16\113\255\255\255\255\255\13\150\255\54\0\0\75\255\122\150\255\57\0\0\90\255\105\110\255\86\0\0\35\103\207\255\155\0\92\255\200\111\210\255\85\0\224\255\255\255\255\77\0\42\255\139\106\255\108\255\79\180\255\16\110\255\142\77\82\70\0\150\255\57\0\0\90\255\105\148\255\36\0\0\194\255\41\110\255\85\163\184\0\0\0\255\234\0\183\255\255\255\255\255\177\0\230\255\0\110\255\100\0\42\255\148\19\255\235\255\0\191\255\16\108\255\64\0\0\0\0\148\255\36\0\0\194\255\41\153\255\170\148\218\255\160\0\110\255\86\162\255\193\116\183\255\162\19\255\243\20\16\22\250\255\18\235\255\0\0\252\255\14\43\255\164\0\212\255\189\0\205\255\16\113\255\190\148\151\148\33\153\255\170\148\218\255\160\0\141\255\255\255\250\136\0\0\103\255\80\0\164\255\255\255\180\16\88\255\141\0\0\0\146\255\87\217\242\10\0\103\255\117\40\255\153\0\111\255\91\0\189\255\15\107\255\255\255\255\255\64\141\255\255\255\250\136\0\0\10\19\14\13\0\0\0\0\0\20\0\0\0\18\38\21\0\0\12\18\0\0\0\0\0\18\12\15\18\0\0\0\18\19\0\19\11\0\0\19\0\0\13\18\0\0\19\15\14\14\14\0\10\19\14\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["ARMED"]="\42\0\11\0\0\0\0\150\208\136\0\0\0\177\224\237\235\180\44\0\36\216\222\142\0\0\0\157\223\202\15\90\223\231\239\239\239\54\120\223\233\237\193\77\0\0\0\0\25\255\255\255\15\0\0\233\255\219\227\255\243\23\48\255\255\253\12\0\22\255\255\255\21\117\255\241\221\222\221\50\156\255\230\221\255\255\107\0\0\0\106\255\174\255\89\0\0\230\255\0\0\123\255\101\45\255\246\255\82\0\101\255\243\255\19\108\255\72\0\0\0\0\148\255\42\0\24\232\255\24\0\0\201\255\58\255\185\0\0\232\255\0\0\89\255\110\43\255\183\255\179\0\200\251\197\255\16\110\255\118\43\47\38\0\150\255\56\0\0\106\255\94\0\19\255\205\0\224\255\14\0\227\255\153\153\252\255\36\42\255\146\201\255\18\255\175\178\255\16\113\255\255\255\255\255\13\150\255\54\0\0\75\255\122\0\92\255\200\111\210\255\85\0\224\255\255\255\255\77\0\42\255\139\106\255\108\255\79\180\255\16\110\255\142\77\82\70\0\150\255\57\0\0\90\255\105\0\183\255\255\255\255\255\177\0\230\255\0\110\255\100\0\42\255\148\19\255\235\255\0\191\255\16\108\255\64\0\0\0\0\148\255\36\0\0\194\255\41\19\255\243\20\16\22\250\255\18\235\255\0\0\252\255\14\43\255\164\0\212\255\189\0\205\255\16\113\255\190\148\151\148\33\153\255\170\148\218\255\160\0\88\255\141\0\0\0\146\255\87\217\242\10\0\103\255\117\40\255\153\0\111\255\91\0\189\255\15\107\255\255\255\255\255\64\141\255\255\255\250\136\0\0\12\18\0\0\0\0\0\18\12\15\18\0\0\0\18\19\0\19\11\0\0\19\0\0\13\18\0\0\19\15\14\14\14\0\10\19\14\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["ARM --"]="\41\0\11\0\0\0\0\150\208\136\0\0\0\177\224\237\235\180\44\0\36\216\222\142\0\0\0\157\223\202\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\25\255\255\255\15\0\0\233\255\219\227\255\243\23\48\255\255\253\12\0\22\255\255\255\21\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\106\255\174\255\89\0\0\230\255\0\0\123\255\101\45\255\246\255\82\0\101\255\243\255\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\201\255\58\255\185\0\0\232\255\0\0\89\255\110\43\255\183\255\179\0\200\251\197\255\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\19\255\205\0\224\255\14\0\227\255\153\153\252\255\36\42\255\146\201\255\18\255\175\178\255\16\0\0\0\0\70\70\70\70\70\70\70\70\70\70\0\92\255\200\111\210\255\85\0\224\255\255\255\255\77\0\42\255\139\106\255\108\255\79\180\255\16\0\0\0\0\255\255\255\255\255\255\255\255\255\255\0\183\255\255\255\255\255\177\0\230\255\0\110\255\100\0\42\255\148\19\255\235\255\0\191\255\16\0\0\0\0\70\70\70\70\70\70\70\70\70\70\19\255\243\20\16\22\250\255\18\235\255\0\0\252\255\14\43\255\164\0\212\255\189\0\205\255\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\88\255\141\0\0\0\146\255\87\217\242\10\0\103\255\117\40\255\153\0\111\255\91\0\189\255\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\12\18\0\0\0\0\0\18\12\15\18\0\0\0\18\19\0\19\11\0\0\19\0\0\13\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["MODE --"]="\49\0\11\0\36\216\222\142\0\0\0\157\223\202\15\0\0\97\223\255\223\97\0\0\120\223\233\237\193\77\0\0\90\223\231\239\239\239\54\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\255\255\253\12\0\22\255\255\255\21\0\107\255\255\218\255\255\108\0\156\255\230\221\255\255\107\0\117\255\241\221\222\221\50\0\0\0\0\0\0\0\0\0\0\0\0\0\0\45\255\246\255\82\0\101\255\243\255\19\20\255\244\30\0\29\244\255\20\148\255\42\0\24\232\255\24\108\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\43\255\183\255\179\0\200\251\197\255\16\82\255\125\0\11\0\125\255\82\150\255\56\0\0\106\255\94\110\255\118\43\47\38\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\42\255\146\201\255\18\255\175\178\255\16\110\255\88\0\0\0\88\255\110\150\255\54\0\0\75\255\122\113\255\255\255\255\255\13\0\0\0\0\70\70\70\70\70\70\70\70\70\70\42\255\139\106\255\108\255\79\180\255\16\94\255\107\0\13\0\107\255\94\150\255\57\0\0\90\255\105\110\255\142\77\82\70\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\42\255\148\19\255\235\255\0\191\255\16\35\255\211\0\0\0\211\255\35\148\255\36\0\0\194\255\41\108\255\64\0\0\0\0\0\0\0\0\70\70\70\70\70\70\70\70\70\70\43\255\164\0\212\255\189\0\205\255\16\0\158\255\216\146\216\255\158\0\153\255\170\148\218\255\160\0\113\255\190\148\151\148\33\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\255\153\0\111\255\91\0\189\255\15\0\0\155\255\255\255\156\0\0\141\255\255\255\250\136\0\0\107\255\255\255\255\255\64\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\19\11\0\0\19\0\0\13\18\0\0\0\0\15\37\15\0\0\0\10\19\14\13\0\0\0\0\0\19\15\14\14\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["AIR MODE"]="\58\0\11\0\0\0\0\150\208\136\0\0\0\88\241\68\177\224\237\235\180\44\0\0\0\0\0\36\216\222\142\0\0\0\157\223\202\15\0\0\97\223\255\223\97\0\0\120\223\233\237\193\77\0\0\90\223\231\239\239\239\54\0\0\25\255\255\255\15\0\0\110\255\86\233\255\219\227\255\243\23\0\0\0\0\48\255\255\253\12\0\22\255\255\255\21\0\107\255\255\218\255\255\108\0\156\255\230\221\255\255\107\0\117\255\241\221\222\221\50\0\0\106\255\174\255\89\0\0\109\255\85\230\255\0\0\123\255\101\0\0\0\0\45\255\246\255\82\0\101\255\243\255\19\20\255\244\30\0\29\244\255\20\148\255\42\0\24\232\255\24\108\255\72\0\0\0\0\0\0\201\255\58\255\185\0\0\110\255\86\232\255\0\0\89\255\110\0\0\0\0\43\255\183\255\179\0\200\251\197\255\16\82\255\125\0\11\0\125\255\82\150\255\56\0\0\106\255\94\110\255\118\43\47\38\0\0\19\255\205\0\224\255\14\0\110\255\86\227\255\153\153\252\255\36\0\0\0\0\42\255\146\201\255\18\255\175\178\255\16\110\255\88\0\0\0\88\255\110\150\255\54\0\0\75\255\122\113\255\255\255\255\255\13\0\92\255\200\111\210\255\85\0\110\255\86\224\255\255\255\255\77\0\0\0\0\0\42\255\139\106\255\108\255\79\180\255\16\94\255\107\0\13\0\107\255\94\150\255\57\0\0\90\255\105\110\255\142\77\82\70\0\0\183\255\255\255\255\255\177\0\110\255\85\230\255\0\110\255\100\0\0\0\0\0\42\255\148\19\255\235\255\0\191\255\16\35\255\211\0\0\0\211\255\35\148\255\36\0\0\194\255\41\108\255\64\0\0\0\0\19\255\243\20\16\22\250\255\18\110\255\86\235\255\0\0\252\255\14\0\0\0\0\43\255\164\0\212\255\189\0\205\255\16\0\158\255\216\146\216\255\158\0\153\255\170\148\218\255\160\0\113\255\190\148\151\148\33\88\255\141\0\0\0\146\255\87\103\255\80\217\242\10\0\103\255\117\0\0\0\0\40\255\153\0\111\255\91\0\189\255\15\0\0\155\255\255\255\156\0\0\141\255\255\255\250\136\0\0\107\255\255\255\255\255\64\12\18\0\0\0\0\0\18\12\0\20\0\15\18\0\0\0\18\19\0\0\0\0\0\19\11\0\0\19\0\0\13\18\0\0\0\0\15\37\15\0\0\0\10\19\14\13\0\0\0\0\0\19\15\14\14\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["ANGLE"]="\40\0\11\0\0\0\0\150\208\136\0\0\0\48\223\196\0\0\0\148\223\20\0\0\92\221\255\224\99\0\0\184\208\0\0\0\0\90\223\231\239\239\239\54\0\0\25\255\255\255\15\0\0\65\255\255\125\0\0\194\255\25\0\102\255\255\219\255\255\109\0\239\255\0\0\0\0\117\255\241\221\222\221\50\0\0\106\255\174\255\89\0\0\63\255\255\255\34\0\188\255\24\19\255\245\32\0\37\255\255\12\229\255\0\0\0\0\108\255\72\0\0\0\0\0\0\201\255\58\255\185\0\0\61\255\174\255\195\0\190\255\24\81\255\125\0\0\0\0\23\0\231\255\0\0\0\0\110\255\118\43\47\38\0\0\19\255\205\0\224\255\14\0\57\255\131\133\255\51\172\255\24\110\255\90\0\70\194\176\165\34\231\255\0\0\0\0\113\255\255\255\255\255\13\0\92\255\200\111\210\255\85\0\57\255\148\0\255\211\179\255\25\94\255\111\0\90\229\255\255\59\231\255\13\0\0\0\110\255\142\77\82\70\0\0\183\255\255\255\255\255\177\0\57\255\157\0\113\255\255\255\28\34\255\212\0\0\0\191\255\24\231\255\0\0\0\0\108\255\64\0\0\0\0\19\255\243\20\16\22\250\255\18\58\255\156\0\0\212\255\255\30\0\157\255\218\146\204\255\170\0\231\255\148\143\145\88\113\255\190\148\151\148\33\88\255\141\0\0\0\146\255\87\54\255\143\0\0\53\255\246\26\0\0\155\255\255\255\170\12\0\209\255\255\255\255\172\107\255\255\255\255\255\64\12\18\0\0\0\0\0\18\12\0\19\10\0\0\0\15\19\0\0\0\0\14\37\19\0\0\0\15\19\14\14\14\0\0\19\15\14\14\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["ACRO"]="\33\0\11\0\0\0\0\150\208\136\0\0\0\0\13\155\252\255\183\36\0\177\224\237\235\180\44\0\0\0\97\223\255\223\97\0\0\0\0\25\255\255\255\15\0\0\0\201\255\238\224\255\238\24\233\255\219\227\255\243\23\0\107\255\255\218\255\255\108\0\0\0\106\255\174\255\89\0\0\108\255\160\0\0\112\255\155\230\255\0\0\123\255\101\20\255\244\30\0\29\244\255\20\0\0\201\255\58\255\185\0\0\200\255\25\0\0\0\74\55\232\255\0\0\89\255\110\82\255\125\0\11\0\125\255\82\0\19\255\205\0\224\255\14\0\231\255\10\0\0\0\0\0\227\255\153\153\252\255\36\110\255\88\0\0\0\88\255\110\0\92\255\200\111\210\255\85\0\213\255\15\0\0\0\23\20\224\255\255\255\255\77\0\94\255\107\0\13\0\107\255\94\0\183\255\255\255\255\255\177\0\138\255\109\0\0\66\255\157\230\255\0\110\255\100\0\35\255\211\0\0\0\211\255\35\19\255\243\20\16\22\250\255\18\24\249\255\169\154\255\255\52\235\255\0\0\252\255\14\0\158\255\216\146\216\255\158\0\88\255\141\0\0\0\146\255\87\0\48\213\255\255\235\74\0\217\242\10\0\103\255\117\0\0\155\255\255\255\156\0\0\12\18\0\0\0\0\0\18\12\0\0\0\30\33\0\0\0\15\18\0\0\0\18\19\0\0\0\15\37\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["HORIZON"]="\54\0\11\0\13\218\156\0\0\0\156\218\13\0\0\97\223\255\223\97\0\0\177\224\237\235\180\44\0\88\241\68\40\234\239\239\239\223\222\40\0\0\97\223\255\223\97\0\0\48\223\196\0\0\0\148\223\20\18\255\205\0\10\0\205\255\18\0\107\255\255\218\255\255\108\0\233\255\219\227\255\243\23\110\255\86\36\215\220\220\216\255\255\26\0\107\255\255\218\255\255\108\0\65\255\255\125\0\0\194\255\25\16\255\191\0\0\0\191\255\16\20\255\244\30\0\29\244\255\20\230\255\0\0\123\255\101\109\255\85\0\0\0\0\117\255\92\0\20\255\244\30\0\29\244\255\20\63\255\255\255\34\0\188\255\24\18\255\218\69\75\69\218\255\18\82\255\125\0\11\0\125\255\82\232\255\0\0\89\255\110\110\255\86\0\0\0\54\255\193\0\0\82\255\125\0\11\0\125\255\82\61\255\174\255\195\0\190\255\24\20\255\255\255\255\255\255\255\20\110\255\88\0\0\0\88\255\110\227\255\153\153\252\255\36\110\255\86\0\0\0\229\255\23\0\0\110\255\88\0\0\0\88\255\110\57\255\131\133\255\51\172\255\24\18\255\218\69\75\69\218\255\18\94\255\107\0\13\0\107\255\94\224\255\255\255\255\77\0\110\255\86\0\0\144\255\98\0\0\0\94\255\107\0\13\0\107\255\94\57\255\148\0\255\211\179\255\25\16\255\191\0\0\0\191\255\16\35\255\211\0\0\0\211\255\35\230\255\0\110\255\100\0\110\255\85\0\53\255\161\0\0\0\0\35\255\211\0\0\0\211\255\35\57\255\157\0\113\255\255\255\28\16\255\201\0\10\0\201\255\16\0\158\255\216\146\216\255\158\0\235\255\0\0\252\255\14\110\255\86\14\232\255\156\146\146\142\24\0\158\255\216\146\216\255\158\0\58\255\156\0\0\212\255\255\30\15\255\185\0\0\0\185\255\15\0\0\155\255\255\255\156\0\0\217\242\10\0\103\255\117\103\255\80\45\255\255\255\255\255\255\46\0\0\155\255\255\255\156\0\0\54\255\143\0\0\53\255\246\26\0\18\13\0\0\0\13\18\0\0\0\0\15\37\15\0\0\0\15\18\0\0\0\18\19\0\20\0\0\16\19\15\14\14\13\0\0\0\0\15\37\15\0\0\0\0\19\10\0\0\0\15\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["RTH"]="\24\0\11\0\177\224\237\235\180\44\0\97\239\237\227\224\237\239\97\13\218\156\0\0\0\156\218\13\233\255\219\227\255\243\23\89\220\217\255\255\217\219\89\18\255\205\0\10\0\205\255\18\230\255\0\0\123\255\101\0\0\0\224\249\0\0\0\16\255\191\0\0\0\191\255\16\232\255\0\0\89\255\110\0\0\0\229\252\0\0\0\18\255\218\69\75\69\218\255\18\227\255\153\153\252\255\36\0\0\0\229\252\0\0\0\20\255\255\255\255\255\255\255\20\224\255\255\255\255\77\0\0\0\0\229\252\0\0\0\18\255\218\69\75\69\218\255\18\230\255\0\110\255\100\0\0\0\0\228\251\0\0\0\16\255\191\0\0\0\191\255\16\235\255\0\0\252\255\14\0\0\0\233\255\0\0\0\16\255\201\0\10\0\201\255\16\217\242\10\0\103\255\117\0\0\0\215\237\0\0\0\15\255\185\0\0\0\185\255\15\15\18\0\0\0\18\19\0\0\0\15\16\0\0\0\0\18\13\0\0\0\13\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["ATT LOST"]="\59\0\11\0\0\0\0\150\208\136\0\0\0\97\239\237\227\224\237\239\97\97\239\237\227\224\237\239\97\0\0\0\0\184\208\0\0\0\0\0\0\97\223\255\223\97\0\0\0\76\220\255\235\99\0\97\239\237\227\224\237\239\97\0\0\25\255\255\255\15\0\0\89\220\217\255\255\217\219\89\89\220\217\255\255\217\219\89\0\0\0\0\239\255\0\0\0\0\0\107\255\255\218\255\255\108\0\56\255\255\189\248\255\99\89\220\217\255\255\217\219\89\0\0\106\255\174\255\89\0\0\0\0\0\224\249\0\0\0\0\0\0\224\249\0\0\0\0\0\0\0\229\255\0\0\0\0\20\255\244\30\0\29\244\255\20\153\255\51\0\19\206\140\0\0\0\224\249\0\0\0\0\0\201\255\58\255\185\0\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\0\0\0\0\231\255\0\0\0\0\82\255\125\0\11\0\125\255\82\114\255\197\78\15\0\0\0\0\0\229\252\0\0\0\0\19\255\205\0\224\255\14\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\0\0\0\0\231\255\0\0\0\0\110\255\88\0\0\0\88\255\110\11\168\255\255\255\160\11\0\0\0\229\252\0\0\0\0\92\255\200\111\210\255\85\0\0\0\0\229\252\0\0\0\0\0\0\229\252\0\0\0\0\0\0\0\231\255\13\0\0\0\94\255\107\0\13\0\107\255\94\0\0\35\103\207\255\155\0\0\0\229\252\0\0\0\0\183\255\255\255\255\255\177\0\0\0\0\228\251\0\0\0\0\0\0\228\251\0\0\0\0\0\0\0\231\255\0\0\0\0\35\255\211\0\0\0\211\255\35\163\184\0\0\0\255\234\0\0\0\228\251\0\0\0\19\255\243\20\16\22\250\255\18\0\0\0\233\255\0\0\0\0\0\0\233\255\0\0\0\0\0\0\0\231\255\148\143\145\88\0\158\255\216\146\216\255\158\0\162\255\193\116\183\255\162\0\0\0\233\255\0\0\0\88\255\141\0\0\0\146\255\87\0\0\0\215\237\0\0\0\0\0\0\215\237\0\0\0\0\0\0\0\209\255\255\255\255\172\0\0\155\255\255\255\156\0\0\0\164\255\255\255\180\16\0\0\0\215\237\0\0\0\12\18\0\0\0\0\0\18\12\0\0\0\15\16\0\0\0\0\0\0\15\16\0\0\0\0\0\0\0\15\19\14\14\14\0\0\0\0\15\37\15\0\0\0\0\0\18\38\21\0\0\0\0\0\15\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["LQ"]="\15\0\11\0\184\208\0\0\0\0\0\0\97\223\255\223\97\0\0\239\255\0\0\0\0\0\107\255\255\218\255\255\108\0\229\255\0\0\0\0\20\255\244\30\0\29\244\255\20\231\255\0\0\0\0\82\255\125\0\12\0\125\255\82\231\255\0\0\0\0\110\255\88\0\0\0\89\255\110\231\255\13\0\0\0\94\255\107\0\45\0\103\255\94\231\255\0\0\0\0\35\255\212\0\156\209\208\255\35\231\255\148\143\145\88\0\158\255\209\160\255\255\145\0\209\255\255\255\255\172\0\0\155\255\255\254\255\117\0\15\19\14\14\14\0\0\0\0\15\41\18\122\196\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["SNR"]="\23\0\11\0\0\76\220\255\235\99\0\48\223\196\0\0\0\148\223\20\177\224\237\235\180\44\0\56\255\255\189\248\255\99\65\255\255\125\0\0\194\255\25\233\255\219\227\255\243\23\153\255\51\0\19\206\140\63\255\255\255\34\0\188\255\24\230\255\0\0\123\255\101\114\255\197\78\15\0\0\61\255\174\255\195\0\190\255\24\232\255\0\0\89\255\110\11\168\255\255\255\160\11\57\255\131\133\255\51\172\255\24\227\255\153\153\252\255\36\0\0\35\103\207\255\155\57\255\148\0\255\211\179\255\25\224\255\255\255\255\77\0\163\184\0\0\0\255\234\57\255\157\0\113\255\255\255\28\230\255\0\110\255\100\0\162\255\193\116\183\255\162\58\255\156\0\0\212\255\255\30\235\255\0\0\252\255\14\0\164\255\255\255\180\16\54\255\143\0\0\53\255\246\26\217\242\10\0\103\255\117\0\0\18\38\21\0\0\0\19\10\0\0\0\15\19\0\15\18\0\0\0\18\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["RSSI"]="\24\0\11\0\177\224\237\235\180\44\0\0\76\220\255\235\99\0\0\76\220\255\235\99\0\88\241\68\233\255\219\227\255\243\23\56\255\255\189\248\255\99\56\255\255\189\248\255\99\110\255\86\230\255\0\0\123\255\101\153\255\51\0\19\206\140\153\255\51\0\19\206\140\109\255\85\232\255\0\0\89\255\110\114\255\197\78\15\0\0\114\255\197\78\15\0\0\110\255\86\227\255\153\153\252\255\36\11\168\255\255\255\160\11\11\168\255\255\255\160\11\110\255\86\224\255\255\255\255\77\0\0\0\35\103\207\255\155\0\0\35\103\207\255\155\110\255\86\230\255\0\110\255\100\0\163\184\0\0\0\255\234\163\184\0\0\0\255\234\110\255\85\235\255\0\0\252\255\14\162\255\193\116\183\255\162\162\255\193\116\183\255\162\110\255\86\217\242\10\0\103\255\117\0\164\255\255\255\180\16\0\164\255\255\255\180\16\103\255\80\15\18\0\0\0\18\19\0\0\18\38\21\0\0\0\0\18\38\21\0\0\0\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["dBm"]="\25\0\11\0\0\0\0\0\42\223\119\53\189\198\205\188\107\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\47\255\155\80\255\254\224\255\255\127\0\0\0\0\0\0\0\0\0\0\0\0\24\140\147\73\255\151\72\255\103\0\0\255\227\0\78\140\36\143\121\0\82\154\81\0\14\230\255\252\246\255\152\74\255\146\46\97\255\124\0\165\255\229\255\255\182\255\255\255\75\100\255\136\0\129\255\146\78\255\255\255\255\231\24\0\144\255\109\20\255\255\26\90\255\148\148\255\51\0\37\255\151\74\255\147\48\76\255\219\0\150\255\44\0\240\237\0\46\255\150\136\255\69\0\54\255\147\72\255\100\0\0\189\255\22\148\255\54\0\242\241\0\54\255\148\61\255\219\86\212\255\151\77\255\206\147\175\255\231\0\152\255\54\0\246\246\0\54\255\152\0\139\255\255\169\255\145\74\255\255\255\255\216\53\0\140\255\50\0\227\227\0\50\255\140\0\0\29\28\0\19\10\0\19\15\13\12\0\0\0\10\19\0\0\16\16\0\0\19\10\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["dB"]="\15\0\11\0\0\0\0\0\42\223\119\53\189\198\205\188\107\0\0\0\0\0\0\47\255\155\80\255\254\224\255\255\127\0\0\24\140\147\73\255\151\72\255\103\0\0\255\227\0\14\230\255\252\246\255\152\74\255\146\46\97\255\124\0\100\255\136\0\129\255\146\78\255\255\255\255\231\24\0\148\255\51\0\37\255\151\74\255\147\48\76\255\219\0\136\255\69\0\54\255\147\72\255\100\0\0\189\255\22\61\255\219\86\212\255\151\77\255\206\147\175\255\231\0\0\139\255\255\169\255\145\74\255\255\255\255\216\53\0\0\0\29\28\0\19\10\0\19\15\13\12\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["YAW"]="\29\0\11\0\184\221\43\0\0\69\223\151\0\0\0\150\208\136\0\0\0\148\223\48\0\23\220\190\0\0\84\222\105\94\255\184\0\0\215\255\61\0\0\25\255\255\255\15\0\0\124\255\116\0\78\255\255\38\0\167\255\74\0\194\255\35\62\255\160\0\0\0\106\255\174\255\89\0\0\43\255\185\0\146\255\255\95\0\237\255\11\0\44\255\185\204\255\24\0\0\0\201\255\58\255\185\0\0\0\248\249\0\216\229\254\160\0\255\198\0\0\0\165\255\255\136\0\0\0\19\255\205\0\224\255\14\0\0\177\255\41\255\146\197\222\61\255\125\0\0\0\22\255\251\11\0\0\0\92\255\200\111\210\255\85\0\0\107\255\128\255\69\128\255\141\255\59\0\0\0\0\250\224\0\0\0\0\183\255\255\255\255\255\177\0\0\44\255\224\255\15\65\255\231\255\11\0\0\0\0\255\233\0\0\0\19\255\243\20\16\22\250\255\18\0\0\239\255\224\0\18\255\255\197\0\0\0\0\0\237\215\0\0\0\88\255\141\0\0\0\146\255\87\0\0\160\255\145\0\0\188\255\114\0\0\0\0\0\16\15\0\0\0\12\18\0\0\0\0\0\18\12\0\0\0\19\0\0\0\0\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["PWR"]="\26\0\11\0\150\223\234\237\187\52\0\148\223\48\0\23\220\190\0\0\84\222\105\177\224\237\235\180\44\0\196\255\222\223\255\253\33\124\255\116\0\78\255\255\38\0\167\255\74\233\255\219\227\255\243\23\190\255\16\0\105\255\129\43\255\185\0\146\255\255\95\0\237\255\11\230\255\0\0\123\255\101\191\255\16\0\45\255\147\0\248\249\0\216\229\254\160\0\255\198\0\232\255\0\0\89\255\110\190\255\92\81\212\255\70\0\177\255\41\255\146\197\222\61\255\125\0\227\255\153\153\252\255\36\188\255\255\255\255\130\0\0\107\255\128\255\69\128\255\141\255\59\0\224\255\255\255\255\77\0\190\255\62\40\19\0\0\0\44\255\224\255\15\65\255\231\255\11\0\230\255\0\110\255\100\0\195\255\16\0\0\0\0\0\0\239\255\224\0\18\255\255\197\0\0\235\255\0\0\252\255\14\179\255\25\0\0\0\0\0\0\160\255\145\0\0\188\255\114\0\0\217\242\10\0\103\255\117\13\19\0\0\0\0\0\0\0\0\19\0\0\0\0\19\0\0\0\15\18\0\0\0\18\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["RF"]="\14\0\11\0\177\224\237\235\180\44\0\63\223\231\239\238\239\67\233\255\219\227\255\243\23\79\255\250\220\220\220\62\230\255\0\0\123\255\101\72\255\117\0\0\0\0\232\255\0\0\89\255\110\73\255\117\0\0\0\0\227\255\153\153\252\255\36\77\255\251\226\230\191\0\224\255\255\255\255\77\0\76\255\229\189\191\160\0\230\255\0\110\255\100\0\72\255\111\0\0\0\0\235\255\0\0\252\255\14\74\255\129\0\0\0\0\217\242\10\0\103\255\117\68\255\117\0\0\0\0\15\18\0\0\0\18\19\0\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["Hz"]="\16\0\11\0\13\218\156\0\0\0\156\218\13\0\0\0\0\0\0\0\18\255\205\0\10\0\205\255\18\0\0\0\0\0\0\0\16\255\191\0\0\0\191\255\16\11\139\151\151\141\130\12\18\255\218\69\75\69\218\255\18\20\239\255\253\255\255\16\20\255\255\255\255\255\255\255\20\0\0\0\131\255\96\0\18\255\218\69\75\69\218\255\18\0\0\73\255\183\0\0\16\255\191\0\0\0\191\255\16\0\24\255\222\0\0\0\16\255\201\0\10\0\201\255\16\10\207\255\163\109\112\19\15\255\185\0\0\0\185\255\15\44\255\255\255\255\255\46\0\18\13\0\0\0\13\18\0\0\16\19\16\14\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["mW"]="\22\0\11\0\0\0\0\0\0\0\0\0\0\0\148\223\48\0\23\220\190\0\0\84\222\105\0\0\0\0\0\0\0\0\0\0\124\255\116\0\78\255\255\38\0\167\255\74\78\140\36\143\121\0\82\154\81\0\43\255\185\0\146\255\255\95\0\237\255\11\165\255\229\255\255\182\255\255\255\75\0\248\249\0\216\229\254\160\0\255\198\0\144\255\109\20\255\255\26\90\255\148\0\177\255\41\255\146\197\222\61\255\125\0\150\255\44\0\240\237\0\46\255\150\0\107\255\128\255\69\128\255\141\255\59\0\148\255\54\0\242\241\0\54\255\148\0\44\255\224\255\15\65\255\231\255\11\0\152\255\54\0\246\246\0\54\255\152\0\0\239\255\224\0\18\255\255\197\0\0\140\255\50\0\227\227\0\50\255\140\0\0\160\255\145\0\0\188\255\114\0\0\10\19\0\0\16\16\0\0\19\10\0\0\0\19\0\0\0\0\19\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  ["/s"]="\10\0\11\0\0\0\170\255\0\0\0\0\0\0\0\0\237\189\0\0\0\0\0\0\0\28\255\107\0\72\163\163\66\0\0\87\255\38\103\255\232\233\255\109\0\162\245\0\199\255\53\0\80\46\0\232\178\0\85\255\255\252\147\21\26\255\102\0\0\42\94\173\255\213\90\255\38\0\175\248\55\48\255\221\169\250\0\0\61\231\255\255\219\47\252\183\0\0\0\0\35\35\0\0\81\38\0\0\0\0\0\0\0\0",
}
steps = {
  [80]="\12\0\9\0\25\232\255\255\229\24\21\235\255\255\234\20\118\255\23\24\255\114\141\255\36\36\255\141\54\250\117\119\250\52\229\208\0\0\208\229\10\209\255\255\209\0\242\189\0\0\189\242\168\255\0\0\255\167\216\221\0\0\221\216\180\255\41\41\255\179\110\255\86\87\255\111\29\209\255\255\209\28\0\169\255\255\170\0\0\0\36\36\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [90]="\12\0\9\0\31\241\254\255\202\0\21\235\255\255\234\20\164\255\25\47\255\106\141\255\36\36\255\141\201\244\0\0\255\180\229\208\0\0\208\229\77\255\231\211\255\188\242\189\0\0\189\242\12\84\134\53\243\166\216\221\0\0\221\216\122\255\45\105\255\59\110\255\86\87\255\111\15\197\255\255\131\0\0\169\255\255\170\0\0\0\35\24\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0",

  [20]="\12\0\9\0\33\245\252\255\200\0\21\235\255\255\234\20\127\255\24\70\255\69\141\255\36\36\255\141\13\19\0\75\255\51\229\208\0\0\208\229\0\0\37\255\169\0\242\189\0\0\189\242\0\32\249\182\0\0\216\221\0\0\221\216\37\248\255\78\78\33\110\255\86\87\255\111\112\255\255\255\255\111\0\169\255\255\170\0\0\16\19\16\16\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [40]="\12\0\9\0\0\0\99\255\240\0\21\235\255\255\234\20\0\14\244\251\242\0\141\255\36\36\255\141\0\166\232\139\255\0\229\208\0\0\208\229\47\255\29\114\255\0\242\189\0\0\189\242\218\255\147\219\255\117\216\221\0\0\221\216\169\211\229\254\255\169\110\255\86\87\255\111\0\0\0\131\253\0\0\169\255\255\170\0\0\0\0\16\29\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  [60]="\12\0\9\0\0\175\255\255\252\37\21\235\255\255\234\20\78\255\64\25\201\106\141\255\36\36\255\141\178\238\121\218\122\0\229\208\0\0\208\229\188\255\173\156\255\114\242\189\0\0\189\242\180\255\0\0\232\205\216\221\0\0\221\216\92\255\80\55\255\141\110\255\86\87\255\111\0\158\255\255\193\13\0\169\255\255\170\0\0\0\30\36\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
}
icon.scale="\170\0\16\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\145\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\220\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\175\255\255\252\37\21\235\255\255\234\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\45\255\255\255\207\0\21\235\255\255\234\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\21\235\255\255\234\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\45\255\255\255\207\0\21\235\255\255\234\20\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\175\255\255\252\37\21\235\255\255\234\20\0\0\78\255\64\25\201\106\141\255\36\36\255\141\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\110\215\0\56\255\75\141\255\36\36\255\141\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\141\255\36\36\255\141\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\110\215\0\56\255\75\141\255\36\36\255\141\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\78\255\64\25\201\106\141\255\36\36\255\141\0\0\178\238\121\218\122\0\229\208\0\0\208\229\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\58\152\237\33\229\208\0\0\208\229\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\229\208\0\0\208\229\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\58\152\237\33\229\208\0\0\208\229\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\178\238\121\218\122\0\229\208\0\0\208\229\0\0\188\255\173\156\255\114\242\189\0\0\189\242\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\201\255\175\0\242\189\0\0\189\242\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\242\189\0\0\189\242\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\201\255\175\0\242\189\0\0\189\242\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\188\255\173\156\255\114\242\189\0\0\189\242\0\0\180\255\0\0\232\205\216\221\0\0\221\216\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\20\13\0\22\255\132\216\221\0\0\221\216\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\216\221\0\0\221\216\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\20\13\0\22\255\132\216\221\0\0\221\216\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\180\255\0\0\232\205\216\221\0\0\221\216\0\0\92\255\80\55\255\141\110\255\86\87\255\111\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\158\255\62\76\255\129\110\255\86\87\255\111\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\110\255\86\87\255\111\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\158\255\62\76\255\129\110\255\86\87\255\111\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\92\255\80\55\255\141\110\255\86\87\255\111\0\0\0\158\255\255\193\13\0\169\255\255\170\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\32\215\255\255\185\12\0\169\255\255\170\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\169\255\255\170\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\32\215\255\255\185\12\0\169\255\255\170\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\158\255\255\193\13\0\169\255\255\170\0\0\0\0\0\30\36\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\35\30\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\35\30\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\30\36\0\0\0\0\31\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"

return { name=NAME, options=options, translate=translate, create=create, update=update, refresh=refresh, background=background }
