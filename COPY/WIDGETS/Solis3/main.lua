-- SOLIS / 4.3.1 · 12 themes   EdgeTX 320 x 240   Betaflight + ExpressLRS 3.x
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
  {"Theme",VALUE,1,1,12}, -- Daybreak / Aurora / Eclipse / Orbit / Apex / Canopy / Lantern / Sakura / Route 66 / Cappadocia / Cassini / Powder
  {"MapKey",SWITCH or SOURCE,0}, -- edge toggles, zero = no assignment
  -- Slot 18 changes type so the old checkbox resets to 0. Do not shift 19/20.
  {"TipSec",VALUE,0,0,5}, -- theme name only, 0 = original 1.4 seconds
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
-- EdgeTX saves option 16 by slot. Relabel it without changing its Lua key.
local function translate(key)
  if key=="Theme" then return "Theme" end
  if key=="TipSec" then return "Theme tip (s)" end
end
-- Only the saved widget setting selects a theme. The renderer
-- uses the original art IDs, including 0 for Orbit and 3 for Daybreak.
local themeOrder={3,1,2,0,5,6,7,8,9,13,11,12}
local function setLook(w)
  local slot=opt(w,"Theme",1)
  if slot==13 then slot=10 end -- Preserve older Cappadocia selections.
  if type(slot)~="number" or slot<1 or slot>#themeOrder or slot%1~=0 then slot=1 end
  -- EdgeTX may mutate w.options in place. Compare the committed art ID.
  local d=w.d
  local id=themeOrder[slot]
  if d.theme~=id then
    if d.theme~=nil then d.pickAt,d.pickFrames=getTime(),0 end
    d.theme=id
    d.lastR,d.lastP,d.scene,d.vista=nil,nil,nil,nil
    d.sceneRetry,d.sceneTries=nil,nil
    if w.sim then
      local s=w.sim
      s.style,s.view,s.ready,s.assetError=nil,nil,false,nil
      s.reclaim=true
    end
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
  {rgb(0x010C1B),rgb(0x04152A),rgb(0x051A34),rgb(0x061732),rgb(0x081834),rgb(0x091835),rgb(0x0A1A38),rgb(0x0A2243),rgb(0x0A284B),rgb(0x0A3656),rgb(0x0A475F),rgb(0x0C5666),rgb(0x0E626C),rgb(0x127C77),rgb(0x14887D),rgb(0x35B298),rgb(0x54D6B1),rgb(0x73E0BD),rgb(0x93EACA),rgb(0xB2F4D6),rgb(0xD2FFE3),rgb(0x0D4E66),rgb(0x115A70),rgb(0x135B72),rgb(0x0F4B66),rgb(0x0C3F5C),rgb(0x0A2F4B),rgb(0x092338),rgb(0x081E32),rgb(0x051222),rgb(0x030F1D),rgb(0x031321),rgb(0x031C2A),rgb(0x072835),rgb(0x05142D),rgb(0x01091E)},
  {rgb(0x43ffbf),rgb(0x68ffde),rgb(0x05af8e),rgb(0x0dabba),rgb(0x77efff),rgb(0x011116),rgb(0x051116),rgb(0x0b2a32),rgb(0x155251),rgb(0x1a837b),
    {rgb(0x0E3B30),rgb(0x134E3F),rgb(0x18604B),rgb(0x1E795D),rgb(0x269673),rgb(0x2EB489),rgb(0x39DCA5),rgb(0x43FFBF)},
    {rgb(0x18373E),rgb(0x224A51),rgb(0x2A5A62),rgb(0x36717B),rgb(0x458D98),rgb(0x53A9B5),rgb(0x66CEDC),rgb(0x77EFFF)},
    {rgb(0x77EFFF),rgb(0x6FF1F5),rgb(0x68F3EC),rgb(0x60F5E3),rgb(0x59F8DA),rgb(0x51FAD1),rgb(0x4AFCC8),rgb(0x43FFBF)}})
-- Eclipse
style(2,{edge=rgb(0x746a2e),accent=rgb(0xffe54a),
    base=rgb(0x000000),
    head=rgb(0x000000),
    panel=rgb(0x101116),
    muted=rgb(0xd7d8db),
    dim=rgb(0x9fa3ac),
    rail=rgb(0x2a2b30),
    gold=rgb(0xffe33c),
    pale=rgb(0xfff8cf),
    purple=rgb(0xffee8b),
    indigo=rgb(0x191917),
    sea=rgb(0xfff3a9),
    cyanBg=rgb(0x312d15),
    ice=rgb(0xfff7ca),
    shadow=rgb(0x060608),
    text=rgb(0xfffdf4),
    good=rgb(0xffe965),
    batteryBg=rgb(0x191815),
    volts=rgb(0xfff19d),
    charge={[0]=0x2a2b30,0xcbb014,0xe5c81d,0xf6d824,0xffe235,0xffe650,0xffeb76,0xfff1a1,0xfff7c9,0xffc354,0xff5956},
    litBars={rgb(0xcbb014),rgb(0xe5c81d),rgb(0xf6d824),rgb(0xffe235),rgb(0xffe650),rgb(0xffeb76),rgb(0xfff1a1),rgb(0xfff7c9)},
    ignition={[0]=rgb(0x312d15),rgb(0x353015),rgb(0x393416),rgb(0x3e3817),rgb(0x423c18),rgb(0x474019),rgb(0x4b441a),rgb(0x4f471b),rgb(0x544c1c),rgb(0x584f1d),rgb(0x5d541e),rgb(0x61571f),rgb(0x655b20),rgb(0x6a5f21),rgb(0x6e6322),rgb(0x736723)}},
  {rgb(0x000000),rgb(0x000000),rgb(0x000000),rgb(0x010101),rgb(0x020202),rgb(0x030303),rgb(0x040403),rgb(0x050504),rgb(0x060605),rgb(0x080807),rgb(0x0b0b09),rgb(0x100f0d),rgb(0x161511),rgb(0x1d1b14),rgb(0x252318),rgb(0x302b1a),rgb(0x3e381f),rgb(0x504525),rgb(0x675b2d),rgb(0x938043),rgb(0xc4ae5e),rgb(0x383323),rgb(0x24221b),rgb(0x191814),rgb(0x12110e),rgb(0x0f0e0b),rgb(0x0b0b09),rgb(0x080807),rgb(0x060605),rgb(0x050504),rgb(0x040403),rgb(0x030303),rgb(0x020202),rgb(0x010101),rgb(0x000000),rgb(0x000000)},
  {rgb(0xffe132),rgb(0xffe651),rgb(0xdec011),rgb(0xd9bf28),rgb(0xfff4b0),rgb(0x030406),rgb(0x090a0d),rgb(0x292823),rgb(0x746a2d),rgb(0xbfac3c),
    {rgb(0x352f0a),rgb(0x49400e),rgb(0x5b5012),rgb(0x756717),rgb(0x93821c),rgb(0xb29d23),rgb(0xdbc12b),rgb(0xffe132)},
    {rgb(0x353324),rgb(0x494633),rgb(0x5b573f),rgb(0x757050),rgb(0x938c66),rgb(0xb2aa7b),rgb(0xdbd197),rgb(0xfff4b0)},
    {rgb(0xfff4b0),rgb(0xfff19e),rgb(0xffee8c),rgb(0xffec7a),rgb(0xffe968),rgb(0xffe656),rgb(0xffe444),rgb(0xffe132)}})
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
  {rgb(0x061329),rgb(0x041A3B),rgb(0x042350),rgb(0x052D62),rgb(0x0A3570),rgb(0x0D3C7B),rgb(0x104285),rgb(0x154D93),rgb(0x1B59A0),rgb(0x226BB4),rgb(0x4788C7),rgb(0x709FD0),rgb(0x8CABD2),rgb(0xD6A098),rgb(0xFF9571),rgb(0xFFA560),rgb(0xFFB056),rgb(0xFFC071),rgb(0xFFD18C),rgb(0xFFE1A7),rgb(0xFFF2C2),rgb(0xC64B16),rgb(0xFB842D),rgb(0xE7712C),rgb(0xBF512E),rgb(0xA2423A),rgb(0x6E2D47),rgb(0x3E224C),rgb(0x252353),rgb(0x17244F),rgb(0x11244C),rgb(0x10234C),rgb(0x0C2349),rgb(0x071F3D),rgb(0x031222),rgb(0x020A16)},
  {rgb(0xff9437),rgb(0xffac52),rgb(0xf15d22),rgb(0x1c87df),rgb(0x67d4ff),rgb(0x081933),rgb(0x071225),rgb(0x392635),rgb(0x914644),rgb(0xe07841),
    {rgb(0x372519),rgb(0x4B301C),rgb(0x5D3A1F),rgb(0x764823),rgb(0x945927),rgb(0xB36A2B),rgb(0xDB8031),rgb(0xFF9437)},
    {rgb(0x173243),rgb(0x1F4356),rgb(0x265167),rgb(0x30657F),rgb(0x3C7E9B),rgb(0x4896B7),rgb(0x58B7DD),rgb(0x67D4FF)},
    {rgb(0x67D4FF),rgb(0x7CCAE2),rgb(0x92C1C5),rgb(0xA8B8A9),rgb(0xBDAF8C),rgb(0xD3A670),rgb(0xE99D53),rgb(0xFF9437)}})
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
-- Lantern / Jiufen
style(7,{
  base=rgb(0x020910), head=rgb(0x04151e), panel=rgb(0x08212a), rail=rgb(0x13404b),
  muted=rgb(0xb8dce1), dim=rgb(0x8cb4c0), edge=rgb(0x207184), accent=rgb(0x56e3df),
  gold=rgb(0xff955c), text=rgb(0xf6fffc), pale=rgb(0xfff0cb), volts=rgb(0xa3fff3),
  good=rgb(0x6fe7dd), sea=rgb(0x79f6e4), ice=rgb(0xddfffb), purple=rgb(0xffab78),
  cyanBg=rgb(0x083d48), shadow=rgb(0x020918), indigo=rgb(0x32201e), batteryBg=rgb(0x082a33),
  charge={[0]=0x13404b,0x057e99,0x0897a7,0x0ab4b7,0x11cdcd,0x33dddb,0x63efe3,0x86f6e5,0xb9fff0,0xffc354,0xff5956},
  litBars={rgb(0x057e99),rgb(0x0897a7),rgb(0x0ab4b7),rgb(0x11cdcd),rgb(0x33dddb),rgb(0x63efe3),rgb(0x86f6e5),rgb(0xb9fff0)},
  ignition={[0]=rgb(0x083d48),rgb(0x08404b),rgb(0x08434d),rgb(0x084650),rgb(0x094853),rgb(0x094b55),rgb(0x094e58),rgb(0x09515b),rgb(0x09545d),rgb(0x095760),rgb(0x095a63),rgb(0x095d65),rgb(0x0a5f68),rgb(0x0a626b),rgb(0x0a656d),rgb(0x0a6870)}},
  {rgb(0x010616),rgb(0x020920),rgb(0x030d29),rgb(0x041033),rgb(0x061741),rgb(0x091e50),rgb(0x0b255e),rgb(0x0e2f6b),rgb(0x123878),rgb(0x154285),rgb(0x29548d),rgb(0x3c6595),rgb(0x5a6a97),rgb(0x777098),rgb(0x95759a),rgb(0xae7a91),rgb(0xc77f88),rgb(0xdf837e),rgb(0xf88875),rgb(0xfca07c),rgb(0xffb882),rgb(0x217c95),rgb(0x196982),rgb(0x11566f),rgb(0x0c4b64),rgb(0x074059),rgb(0x06354d),rgb(0x052941),rgb(0x05213a),rgb(0x041832),rgb(0x04162d),rgb(0x031329),rgb(0x031124),rgb(0x030e1f),rgb(0x020c1b),rgb(0x020916)},
  {rgb(0xff955c),rgb(0xffb478),rgb(0xf86433),rgb(0x10bdca),rgb(0x56e3df),rgb(0x041321),rgb(0x030e18),rgb(0x0d303c),rgb(0x246674),rgb(0x48a6aa),
    {rgb(0x2a1f1c),rgb(0x483025),rgb(0x67412e),rgb(0x855237),rgb(0xa46241),rgb(0xc2734a),rgb(0xe18453),rgb(0xff955c)},
    {rgb(0x0f2c31),rgb(0x19464a),rgb(0x236063),rgb(0x2d7a7c),rgb(0x389594),rgb(0x42afad),rgb(0x4cc9c6),rgb(0x56e3df)},
    {rgb(0x56e3df),rgb(0x6ed8cc),rgb(0x86cdba),rgb(0x9ec2a7),rgb(0xb7b694),rgb(0xcfab81),rgb(0xe7a06f),rgb(0xff955c)}})
-- Sakura / Lake Kawaguchi
style(8,{
  base=rgb(0x080a18), head=rgb(0x10152a), panel=rgb(0x191f38), rail=rgb(0x323e5d),
  muted=rgb(0xd6d8f1), dim=rgb(0xa7accf), edge=rgb(0x73547b), accent=rgb(0xff9dcb),
  gold=rgb(0x89dcff), text=rgb(0xfff9fe), pale=rgb(0xffe6f2), volts=rgb(0xffc1dc),
  good=rgb(0xffc5e1), sea=rgb(0xa5e5ff), ice=rgb(0xecfaff), purple=rgb(0x9bdcff),
  cyanBg=rgb(0x1e355a), shadow=rgb(0x0a0921), indigo=rgb(0x34223d), batteryBg=rgb(0x30203d),
  charge={[0]=0x323e5d,0xb2568a,0xd8699b,0xed7da9,0xff91bd,0xffa4c9,0xffbad9,0xffd0e7,0xffe6f0,0xffc354,0xff5956},
  litBars={rgb(0xb2568a),rgb(0xd8699b),rgb(0xed7da9),rgb(0xff91bd),rgb(0xffa4c9),rgb(0xffbad9),rgb(0xffd0e7),rgb(0xffe6f0)},
  ignition={[0]=rgb(0x1e355a),rgb(0x1f375d),rgb(0x1f395f),rgb(0x203b62),rgb(0x213e64),rgb(0x224067),rgb(0x224269),rgb(0x23446c),rgb(0x24466e),rgb(0x254871),rgb(0x254a73),rgb(0x264c76),rgb(0x274f78),rgb(0x28517b),rgb(0x28537d),rgb(0x295580)}},
  {rgb(0x001c53),rgb(0x002464),rgb(0x002b75),rgb(0x003385),rgb(0x003a96),rgb(0x0041a1),rgb(0x0049ab),rgb(0x0050b6),rgb(0x0058c0),rgb(0x005fcb),rgb(0x0468d2),rgb(0x0972d9),rgb(0x0d7bdf),rgb(0x1285e6),rgb(0x168eed),rgb(0x259df3),rgb(0x35acf9),rgb(0x44bbff),rgb(0x68caff),rgb(0x8cdaff),rgb(0xb0e9ff),rgb(0x388dda),rgb(0x287ccd),rgb(0x176bbf),rgb(0x0e61b2),rgb(0x0557a5),rgb(0x034e9a),rgb(0x02448e),rgb(0x003b83),rgb(0x00357a),rgb(0x002f71),rgb(0x002968),rgb(0x00245e),rgb(0x001f53),rgb(0x001a49),rgb(0x00153e)},
  {rgb(0xff9dcb),rgb(0xffc9df),rgb(0xf0639a),rgb(0x448de4),rgb(0x89dcff),rgb(0x0c1733),rgb(0x070f23),rgb(0x292445),rgb(0x744772),rgb(0xc56c98),
    {rgb(0x302235),rgb(0x4e344a),rgb(0x6b4560),rgb(0x895775),rgb(0xa6688b),rgb(0xc47aa0),rgb(0xe18bb6),rgb(0xff9dcb)},
    {rgb(0x1d2c3d),rgb(0x2c4559),rgb(0x3c5e74),rgb(0x4b7790),rgb(0x5b91ac),rgb(0x6aaac8),rgb(0x7ac3e3),rgb(0x89dcff)},
    {rgb(0x89dcff),rgb(0x9ad3f8),rgb(0xabcaf0),rgb(0xbcc1e9),rgb(0xccb8e1),rgb(0xddafda),rgb(0xeea6d2),rgb(0xff9dcb)}})
-- Route 66 / Last light
style(9,{
  base=rgb(0x0e040e), head=rgb(0x190913), panel=rgb(0x26101f), rail=rgb(0x482232),
  muted=rgb(0xeecac7), dim=rgb(0xbc969e), edge=rgb(0x8f4144), accent=rgb(0xff9951),
  gold=rgb(0xffdf88), text=rgb(0xfff9ed), pale=rgb(0xfff2cb), volts=rgb(0xffd69e),
  good=rgb(0xffd4a0), sea=rgb(0xffd68d), ice=rgb(0xfff3dd), purple=rgb(0xffad77),
  cyanBg=rgb(0x4b221b), shadow=rgb(0x120411), indigo=rgb(0x442232), batteryBg=rgb(0x401d18),
  charge={[0]=0x482232,0xb44b31,0xcd5325,0xed6c28,0xff8531,0xff9a43,0xffb460,0xffcb75,0xffe397,0xffc354,0xff5956},
  litBars={rgb(0xb44b31),rgb(0xcd5325),rgb(0xed6c28),rgb(0xff8531),rgb(0xff9a43),rgb(0xffb460),rgb(0xffcb75),rgb(0xffe397)},
  ignition={[0]=rgb(0x4b221b),rgb(0x4f241c),rgb(0x53271c),rgb(0x57291d),rgb(0x5b2b1d),rgb(0x5f2d1e),rgb(0x63301e),rgb(0x67321f),rgb(0x6a341f),rgb(0x6e3620),rgb(0x723920),rgb(0x763b21),rgb(0x7a3d21),rgb(0x7e3f22),rgb(0x824222),rgb(0x864423)}},
  {rgb(0x0b0517),rgb(0x110518),rgb(0x160518),rgb(0x1c051a),rgb(0x2d081f),rgb(0x3b0a23),rgb(0x460b26),rgb(0x520d2a),rgb(0x630f2a),rgb(0x7e132b),rgb(0x98162c),rgb(0xad1c2b),rgb(0xbd2428),rgb(0xdc3424),rgb(0xec3c21),rgb(0xf85b23),rgb(0xfd7626),rgb(0xff8427),rgb(0xff9733),rgb(0xffaa3e),rgb(0xffbd4a),rgb(0x89242b),rgb(0x82222a),rgb(0x7b2029),rgb(0x6e1c28),rgb(0x641827),rgb(0x4c1124),rgb(0x3e0e20),rgb(0x340d1e),rgb(0x1c0818),rgb(0x1a0818),rgb(0x180717),rgb(0x120515),rgb(0x0e0515),rgb(0x0b0414),rgb(0x090414)},
  {rgb(0xff9951),rgb(0xffbc66),rgb(0xff6334),rgb(0xe7a243),rgb(0xffdf88),rgb(0x14071b),rgb(0x100817),rgb(0x3b1721),rgb(0x944130),rgb(0xe78847),
    {rgb(0x351c19),rgb(0x522e21),rgb(0x6f4029),rgb(0x8c5231),rgb(0xa86339),rgb(0xc57541),rgb(0xe28749),rgb(0xff9951)},
    {rgb(0x352722),rgb(0x524131),rgb(0x6f5c3f),rgb(0x8c764e),rgb(0xa8905c),rgb(0xc5aa6b),rgb(0xe2c579),rgb(0xffdf88)},
    {rgb(0xffdf88),rgb(0xffd580),rgb(0xffcb78),rgb(0xffc170),rgb(0xffb769),rgb(0xffad61),rgb(0xffa359),rgb(0xff9951)}})
-- Cassini / Rings of ice
style(11,{
  base=rgb(0x090719), head=rgb(0x100c24), panel=rgb(0x1c1737), rail=rgb(0x393059),
  muted=rgb(0xd7d0f5), dim=rgb(0xa398c7), edge=rgb(0x604d96), accent=rgb(0xc293ff),
  gold=rgb(0x97beff), text=rgb(0xf9f6ff), pale=rgb(0xe9e4ff), volts=rgb(0xd2baff),
  good=rgb(0xd3bcff), sea=rgb(0xa8dbff), ice=rgb(0xe4ecff), purple=rgb(0xdaa9ff),
  cyanBg=rgb(0x202a54), shadow=rgb(0x0b0621), indigo=rgb(0x342053), batteryBg=rgb(0x281d49),
  charge={[0]=0x393059,0x6754bb,0x8068df,0x9273ff,0xa588ff,0xbba2ff,0xcebbff,0xd6d0ff,0xefe1ff,0xffc354,0xff5956},
  litBars={rgb(0x6754bb),rgb(0x8068df),rgb(0x9273ff),rgb(0xa588ff),rgb(0xbba2ff),rgb(0xcebbff),rgb(0xd6d0ff),rgb(0xefe1ff)},
  ignition={[0]=rgb(0x202a54),rgb(0x222c58),rgb(0x242f5c),rgb(0x253160),rgb(0x273364),rgb(0x293668),rgb(0x2b386c),rgb(0x2d3a70),rgb(0x2e3d75),rgb(0x303f79),rgb(0x32417d),rgb(0x344481),rgb(0x364685),rgb(0x374889),rgb(0x394b8d),rgb(0x3b4d91)}},
  {rgb(0x06041e),rgb(0x070522),rgb(0x070628),rgb(0x09072c),rgb(0x0c0930),rgb(0x0e0c35),rgb(0x100e3d),rgb(0x151141),rgb(0x18164b),rgb(0x201c59),rgb(0x25256a),rgb(0x2d2c79),rgb(0x3b3887),rgb(0x494495),rgb(0x5654a3),rgb(0x665fb1),rgb(0x716abc),rgb(0x7f78c8),rgb(0x9086d5),rgb(0xa28fde),rgb(0xc0acf0),rgb(0x58569b),rgb(0x42488b),rgb(0x303876),rgb(0x242b65),rgb(0x1c2257),rgb(0x151d4c),rgb(0x101843),rgb(0x0e1336),rgb(0x0a0f2a),rgb(0x080c24),rgb(0x070a1f),rgb(0x06091c),rgb(0x050718),rgb(0x050617),rgb(0x040514)},
  {rgb(0xc293ff),rgb(0xe5caff),rgb(0x9a50ef),rgb(0x5c72ff),rgb(0x97beff),rgb(0x100e38),rgb(0x090723),rgb(0x271b4e),rgb(0x6a498e),rgb(0xb79eea),
    {rgb(0x271d3e),rgb(0x3d2e5a),rgb(0x533f75),rgb(0x695091),rgb(0x8060ac),rgb(0x9671c8),rgb(0xac82e3),rgb(0xc293ff)},
    {rgb(0x20243e),rgb(0x313a5a),rgb(0x425075),rgb(0x536691),rgb(0x647cac),rgb(0x7592c8),rgb(0x86a8e3),rgb(0x97beff)},
    {rgb(0x97beff),rgb(0x9db8ff),rgb(0xa3b2ff),rgb(0xa9acff),rgb(0xb0a5ff),rgb(0xb69fff),rgb(0xbc99ff),rgb(0xc293ff)}})
-- Powder / Alpine gondola
style(12,{
  base=rgb(0x040d1b), head=rgb(0x0a1b33), panel=rgb(0x102b46), rail=rgb(0x2b496c),
  muted=rgb(0xd2e8ff), dim=rgb(0x96b8db), edge=rgb(0x385d88), accent=rgb(0x86eaff),
  gold=rgb(0xff944c), text=rgb(0xf7fbff), pale=rgb(0xe4faff), volts=rgb(0xbceeff),
  good=rgb(0x9cecff), sea=rgb(0x8ef6ff), ice=rgb(0xf4fdff), purple=rgb(0xffa26a),
  cyanBg=rgb(0x0f385e), shadow=rgb(0x070d27), indigo=rgb(0x462522), batteryBg=rgb(0x133853),
  charge={[0]=0x2b496c,0x3a7bde,0x438ffe,0x4baeff,0x61ceff,0x7bddff,0x9cedff,0xb9f6ff,0xe0fcff,0xffc354,0xff5956},
  litBars={rgb(0x3a7bde),rgb(0x438ffe),rgb(0x4baeff),rgb(0x61ceff),rgb(0x7bddff),rgb(0x9cedff),rgb(0xb9f6ff),rgb(0xe0fcff)},
  ignition={[0]=rgb(0x0f385e),rgb(0x103a61),rgb(0x113c64),rgb(0x123e67),rgb(0x133f6a),rgb(0x14416d),rgb(0x154370),rgb(0x164573),rgb(0x184777),rgb(0x19497a),rgb(0x1a4b7d),rgb(0x1b4d80),rgb(0x1c4e83),rgb(0x1d5086),rgb(0x1e5289),rgb(0x1f548c)}},
  {rgb(0x001c53),rgb(0x002162),rgb(0x002671),rgb(0x002b80),rgb(0x00338f),rgb(0x003b9d),rgb(0x0042ac),rgb(0x004aba),rgb(0x0053c8),rgb(0x005dd5),rgb(0x0066e3),rgb(0x0974ea),rgb(0x1382f0),rgb(0x1c90f7),rgb(0x349ffa),rgb(0x4badfc),rgb(0x63bcff),rgb(0x85ccff),rgb(0xa8dbff),rgb(0xcaebff),rgb(0xffecda),rgb(0xf9fcff),rgb(0xe5f2ff),rgb(0xd1e7ff),rgb(0xbad8fa),rgb(0xa4c8f6),rgb(0x8db9f1),rgb(0x75a4e3),rgb(0x5e8ed4),rgb(0x4679c6),rgb(0x3a6bb7),rgb(0x2f5ca7),rgb(0x234e98),rgb(0x1b4183),rgb(0x13356d),rgb(0x0b2858)},
  {rgb(0xff944c),rgb(0xffc48c),rgb(0xf04f20),rgb(0x43acff),rgb(0x86eaff),rgb(0x091d41),rgb(0x05122f),rgb(0x142e51),rgb(0x39597b),rgb(0x7dbafb),
    {rgb(0x2c2323),rgb(0x4a3329),rgb(0x68432f),rgb(0x865335),rgb(0xa5643a),rgb(0xc37440),rgb(0xe18446),rgb(0xff944c)},
    {rgb(0x19303f),rgb(0x294b5a),rgb(0x386576),rgb(0x488091),rgb(0x579aad),rgb(0x67b5c8),rgb(0x76cfe4),rgb(0x86eaff)},
    {rgb(0x86eaff),rgb(0x97dee5),rgb(0xa9d1cc),rgb(0xbac5b2),rgb(0xcbb999),rgb(0xdcad7f),rgb(0xeea066),rgb(0xff944c)}})
-- Cappadocia / First flights
style(13,{
  base=rgb(0x100818), head=rgb(0x1e1023), panel=rgb(0x2e1b2d), rail=rgb(0x513049),
  muted=rgb(0xefd3cb), dim=rgb(0xc19baf), edge=rgb(0x804863), accent=rgb(0xffaf66),
  gold=rgb(0xf592bf), text=rgb(0xfff6ed), pale=rgb(0xffe6bd), volts=rgb(0xffc789),
  good=rgb(0xffd191), sea=rgb(0xf5a6d0), ice=rgb(0xfff1d9), purple=rgb(0xffc181),
  cyanBg=rgb(0x49233f), shadow=rgb(0x190c21), indigo=rgb(0x492720), batteryBg=rgb(0x472423),
  charge={[0]=0x513049,0xbc4765,0xd95866,0xe46d67,0xf48164,0xff9c61,0xffb76d,0xffce85,0xffeaac,0xffc354,0xff5956},
  litBars={rgb(0xbc4765),rgb(0xd95866),rgb(0xe46d67),rgb(0xf48164),rgb(0xff9c61),rgb(0xffb76d),rgb(0xffce85),rgb(0xffeaac)},
  ignition={[0]=rgb(0x49233f),rgb(0x4c2440),rgb(0x4f2541),rgb(0x512642),rgb(0x542843),rgb(0x572944),rgb(0x5a2a45),rgb(0x5d2b46),rgb(0x5f2c47),rgb(0x622d48),rgb(0x652e49),rgb(0x682f4a),rgb(0x6b314b),rgb(0x6d324c),rgb(0x70334d),rgb(0x73344e)}},
  {rgb(0x060927),rgb(0x0a0d30),rgb(0x0d113a),rgb(0x111543),rgb(0x18194d),rgb(0x201d58),rgb(0x272162),rgb(0x3b2861),rgb(0x4f2e61),rgb(0x633560),rgb(0x8d4362),rgb(0xb75063),rgb(0xcc5d5f),rgb(0xe0695a),rgb(0xf57656),rgb(0xf88657),rgb(0xfc9758),rgb(0xffa759),rgb(0xffb769),rgb(0xffc779),rgb(0xffd789),rgb(0xda6953),rgb(0xb65555),rgb(0x924157),rgb(0x793754),rgb(0x5f2d50),rgb(0x492549),rgb(0x321c41),rgb(0x251838),rgb(0x18132f),rgb(0x15122d),rgb(0x12102b),rgb(0x100f29),rgb(0x0d0d27),rgb(0x0a0c25),rgb(0x070a23)},
  {rgb(0xffaf66),rgb(0xffd997),rgb(0xf9693b),rgb(0xd34986),rgb(0xf592bf),rgb(0x250d30),rgb(0x18091d),rgb(0x421b32),rgb(0x79415f),rgb(0xd17c96),
    {rgb(0x362324),rgb(0x53372d),rgb(0x6f4b37),rgb(0x8c5f40),rgb(0xa9734a),rgb(0xc68753),rgb(0xe29b5d),rgb(0xffaf66)},
    {rgb(0x351e33),rgb(0x502f47),rgb(0x6c3f5b),rgb(0x87506f),rgb(0xa36083),rgb(0xbe7197),rgb(0xda81ab),rgb(0xf592bf)},
    {rgb(0xf592bf),rgb(0xf696b2),rgb(0xf89aa6),rgb(0xf99e99),rgb(0xfba38c),rgb(0xfca77f),rgb(0xfeab73),rgb(0xffaf66)}})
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
        keys[#keys+1]={id=id,key=i,latched=meta and meta.type==2,momentary=meta and meta.type==1,skip=reserved}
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
local titles={"ORBIT","AURORA","ECLIPSE","DAYBREAK",false,"APEX","CANOPY","LANTERN","SAKURA","ROUTE 66",false,"CASSINI","POWDER","CAPPADOCIA"}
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
  if not k or sim or d.name=="SIM" then return end
  -- Never hide the flight instruments on a live ARM, incl. a pending request.
  if k==4 or k==5 then
    if d.txArmOn or (not d.lost and (d.armed or (n and n.active))) then return end
    if not d.lost and not d.fmDisarmed then
      d.note,d.noteUntil="CHECK FM / DISARM",d.now+125
      return
    end
  end
  local close=d.helpUntil and d.now<d.helpUntil
  d.keyFlash,d.keyAt=k,d.now
  d.helpUntil,d.noteUntil=nil,nil
  if k==6 then
    if not close then d.helpUntil=d.now+600 end
  elseif (k==2 or k==3) and not n then
    w.aux=nil
    d.note,d.noteUntil="NAV ERR",d.now+140
  elseif k==3 and not (n.pack or n.run) then
    w.aux=nil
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
  w.aux=nil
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
      resolve(w,now)
      w.lastFM,w.fmAt,w.mode=nil,nil,nil
      d.labelArmAt=nil
      d.vista,d.helpUntil,d.noteUntil,d.keyFlash=nil,nil,nil,nil
      pcall(bindPad,w)
    end
    w.modelKey=modelKey
    local date=getDateTime()
    d.date=fmt("%02d/%02d",date.mon,date.day)
    d.time=fmt("%02d:%02d",date.hour,date.min)
    w.headerAt=now
    if entering then setLook(w) end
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
  d.stream=rf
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
  d.pwr,d.pwrFresh=nil,nil
  if up then d.pwr,d.pwrFresh=num(w,"power") end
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
  d.zeroPack=up and d.vFresh and v and v>=0 and v<.5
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
  if w.nav then
    navlib.poll(w,d)
    if navlib.logLink then navlib.logLink(w,d) end
  end
  if w.aux and (d.test or d.fs or d.name=="SIM" or d.txArmOn or d.modelKey~=w.aux.key
      or now<w.aux.start or (not d.lost and not d.fmDisarmed)) then w.aux=nil end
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
local depth={-184,-132,-94,-60,-53,-47,-42,-37,-33,-27,-21,-17,-15,-11,-9,-6,-4,-3,-2,-1,0,2,4,6,10,13,20,29,35,50,60,72,101,140,187,222}
-- Reuse endpoints when the display refreshes faster than the attitude stream.
local function paint(d,sr,cr,offset)
  local stops,palette=depth,C.bands
  local ax,ay=abs(sr),abs(cr)
  local x,y,xs,ys=70,51,1,1
  if sr<0 then x,xs=249,-1 end
  if cr<0 then y,ys=163,-1 end
  if ax<.0001 then ax=0 end
  if ay<.0001 then ay=0 end
  local X,Y=319-x,214-y
  local a,b,c,e=ax==0 and X or x,y,x,ay==0 and Y or y
  local xw,yh=179*ax,112*ay
  local total=xw+yh
  local mid=total*.5+offset
  d.hasHorizon=mid>0 and mid<total
  -- A level, inverted or knife-edge view is a stack of native rectangles.
  -- No duplicate fill, undercoat or degenerate triangles along either axis.
  if ax==0 or ay==0 then
    d.lastR=nil
    local prev=0
    local scale=1/(ax==0 and ay or ax)
    for i=1,#stops do
      local q=mid+stops[i]
      if q>total then q=total end
      if q>=0 then
        local n=(q*scale+.5)//1
        if ax==0 then
          local v=y+ys*n
          rect(70,ys<0 and v or y+prev,180,n-prev+1,palette[i])
          if stops[i]==0 then d.ax,d.ay,d.bx,d.by=X,v,x,v end
        else
          local u=x+xs*n
          rect(xs<0 and u or x+prev,51,n-prev+1,113,palette[i])
          if stops[i]==0 then d.ax,d.ay,d.bx,d.by=u,y,u,Y end
        end
        prev=n
        if q>=total then break end
      end
    end
    return
  end
  -- Undercoat protects against 1px seams along oblique triangle edges.
  rect(70,51,180,113,offset>=0 and C.bands[4] or C.bands[30])
  local cache=d.strips
  if not cache then cache={} d.strips=cache end
  if d.lastR==d.camR and d.lastP==d.camP and d.lastPalette==palette then
    for i=1,d.ns,5 do
      local u,v,k,l,col=cache[i],cache[i+1],cache[i+2],cache[i+3],cache[i+4]
      tri(a,b,c,e,u,v,col)
      tri(u,v,c,e,k,l,col)
      a,b,c,e=u,v,k,l
    end
    return
  end
  local ix,iy=1/ax,1/ay
  local t,n=0,1
  local k1,k2=xw,yh
  if k1>k2 then k1,k2=k2,k1 end
  for i=1,#stops do
    local z=stops[i]
    local stop=mid+z
    if stop>total then stop=total end
    while t<stop do
      local q=stop
      if k1<q and t<k1 then q=k1 elseif k2<q and t<k2 then q=k2 end
      local u,v,k,l
      if q>=xw then u,v=X,y+ys*(((q-xw)*iy+.5)//1)
      else u,v=x+xs*((q*ix+.5)//1),y end
      if q>=yh then k,l=x+xs*(((q-yh)*ix+.5)//1),Y
      else k,l=x,y+ys*((q*iy+.5)//1) end
      local col=palette[i]
      tri(a,b,c,e,u,v,col)
      tri(u,v,c,e,k,l,col)
      cache[n],cache[n+1],cache[n+2],cache[n+3],cache[n+4]=u,v,k,l,col
      n=n+5
      a,b,c,e,t=u,v,k,l,q
    end
    if z==0 and d.hasHorizon then d.ax,d.ay,d.bx,d.by=a,b,c,e end
    if t>=total then break end
  end
  d.lastR,d.lastP,d.lastPalette,d.ns=d.camR,d.camP,palette,n-1
end
local clip=lcd.drawLineWithClipping
local function bank(roll)
  mask(icon.scale,75,32,C.muted)
  mask(icon.tip,155+round(clamp(roll,-60,60)*1.30),26,C.gold)
end
local function signed(v) return v and fmt("%+d",round(v)).."~" or "--" end
-- Inset art for missing attitude. Never simulate a horizon.
local attColor=rgb(255,152,131)
local glints={
  [0]={89,135,158,126,177,114,185,111,136,149,212,138,116,49,126,66,228,74},
  [5]={197,52,171,72,185,64,114,48,141,62,131,53,218,46},
  [6]={128,109,202,116,116,125,193,120,139,126,174,132},
  [7]={95,72,114,82,126,92,147,121,182,114,206,116,235,117,234,123,149,125},
  [8]={207,131,214,133,201,137,209,141,94,67,131,61,159,52},
  [9]={91,115,101,114,109,109,119,110,188,114,190,114}
}
glints[11]={105,89,150,79,174,74,216,60,161,132,169,139,154,135}
glints[12]={210,51,123,64,131,80,103,114,186,104,174,138,240,101}
glints[13]={124,82,124,85,90,92,90,114,227,118,239,100,193,103}
-- Optional single 180x136 image, loaded once. Keep a procedural fallback.
local function loadScene(id)
  local path=id==0 and "night" or "n"..id
  local skin=Bitmap.open(folder..path..".png")
  if not skin then return end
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
local labels={"HOME","GPS","FLIGHT","FINDER","LINK","HELP"}
local function keyGuide(d,compact,page)
  if d.helpUntil and d.now<d.helpUntil then
    if compact then
      -- Keep the battery, link quality, arm status and warning lamps visible.
      rect(70,51,180,114,C.base)
      rect(70,51,180,1,C.rail)
      text(76,59,"QUICK KEYS",C.accent,ui)
      text(244-width("4.3.1",ui),59,"4.3.1",C.muted,ui)
      for i=1,6 do
        local x=i<4 and 75 or 162
        local y=77+((i-1)%3)*26
        local ink=i<4 and C.accent or i==6 and C.gold or C.sea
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
      if page.page==4 then
        text(18,33,"SIGNAL",C.accent,ui)
        text(89,33,"-50 dBm IS STRONGER THAN -80",C.text,ui)
        text(18,50,"TRACE",C.accent,ui)
        text(89,50,"8s HISTORY / NO BEARING",C.text,ui)
        text(18,67,"LAST FIX",C.gold,ui)
        text(89,67,"LAST RECORDED FLIGHT GPS",C.text,ui)
      elseif page.page==5 then
        text(18,33,"FLIGHT",C.accent,ui)
        text(89,33,"LAST 30s BEFORE DISARM",C.text,ui)
        text(18,50,"LOSS",C.red,ui)
        text(89,50,"TELEMETRY INTERRUPTION",C.text,ui)
        text(18,67,"GAP",C.amber,ui)
        text(89,67,"MISSING SAMPLES",C.text,ui)
      end
      if d.keyHint then center(160,85,"PRESS 6 TO CLOSE",C.muted,ui) end
    end
    -- Two rows of three correspond to the two banks around the speaker.
    rect(9,108,302,97,C.base)
    rect(9,108,302,1,C.rail)
    rect(9,108,44,2,C.accent)
    rect(267,108,44,2,C.gold)
    text(18,117,"QUICK KEYS",C.accent,ui)
    center(160,117,"4.3.1",C.dim,ui)
    local name=titles[d.theme+1]
    text(302-width(name,ui),117,name,C.muted,ui)
    for i=1,6 do
      local x=17+(i-1)%3*97
      local y=i<4 and 135 or 166
      local ink=i<4 and C.accent or i==6 and C.gold or C.sea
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
  if not d.pickAt and lcd.drawBitmap and v.next and d.now>=v.next then
    local ok,img=pcall(readVista,d.theme)
    v.tries=v.tries+1
    if ok and img then
      v.img,v.next,v.small=img,nil,nil
      d.scene=nil
    else
      -- Only reclaim on the first standby failure, outside active flights.
      if v.tries==1 and not d.armed and not d.fs and not (n and n.active)
         and collectgarbage then pcall(collectgarbage,"collect") end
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
    -- An older nav.lua can still display new artwork without the new brushes.
    if d.motion and n and d.theme<=(navlib.lastArt or 6) then navlib.breathe(d,C) end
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
  elseif n.pack or (n.finished and n.run) then
    local s="LAST  "..navlib.timer((n.pack or n.run).seconds)
    floating(299-width(s,ui),220,s,C.accent,13)
    tri(305,222,305,230,310,226,C.black)
    tri(304,221,304,229,309,225,C.accent)
  elseif d.pickAt then
    corner("LOADING",C.muted)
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
  if landscape==nil or (d.sceneRetry and d.now>=d.sceneRetry) then
    landscape=false
    if Bitmap and Bitmap.open and Bitmap.getSize and lcd.drawBitmap then
      local ok,skin=pcall(loadScene,d.theme)
      if ok and skin then landscape=skin end
    end
    d.scene=landscape
    d.sceneTries=(d.sceneTries or 0)+1
    d.sceneRetry=not landscape and d.sceneTries<3 and d.now+100*d.sceneTries or nil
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
      local u=(d.theme==1 and 191 or d.theme==2 and 164 or d.theme==3 and 186 or 197)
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

looks[0].bands={rgb(0x010317),rgb(0x010419),rgb(0x01051e),rgb(0x010723),rgb(0x020825),rgb(0x020929),rgb(0x020b2d),rgb(0x030f34),rgb(0x041339),rgb(0x051a4b),rgb(0x07215a),rgb(0x08296d),rgb(0x083985),rgb(0x084ca0),rgb(0x0b5ba9),rgb(0x0955a4),rgb(0x074a99),rgb(0x06428c),rgb(0x063980),rgb(0x063277),rgb(0x052e70),rgb(0x052561),rgb(0x041f51),rgb(0x031b49),rgb(0x03163d),rgb(0x021239),rgb(0x020e2f),rgb(0x010c28),rgb(0x010a24),rgb(0x01091f),rgb(0x010819),rgb(0x010617),rgb(0x010515),rgb(0x010512),rgb(0x010410),rgb(0x01040f)}
looks[5].bands={rgb(0x0c0927),rgb(0x110c30),rgb(0x170d39),rgb(0x211044),rgb(0x281148),rgb(0x30154e),rgb(0x3c1853),rgb(0x501c58),rgb(0x65205c),rgb(0x86265d),rgb(0xa02a5b),rgb(0xb52f58),rgb(0xc93555),rgb(0xdd4153),rgb(0xe94c56),rgb(0xf75758),rgb(0xf8635d),rgb(0xfd6f65),rgb(0xff826d),rgb(0xff9079),rgb(0xffab87),rgb(0x452669),rgb(0x512d6c),rgb(0x5b3571),rgb(0x52326b),rgb(0x40265c),rgb(0x2f1f4d),rgb(0x211740),rgb(0x181335),rgb(0x100d28),rgb(0x0c0a23),rgb(0x0a091e),rgb(0x09091b),rgb(0x090719),rgb(0x080615),rgb(0x070614)}
looks[6].bands={rgb(0x02110d),rgb(0x041511),rgb(0x051814),rgb(0x102b21),rgb(0x153125),rgb(0x203b2c),rgb(0x284432),rgb(0x314c38),rgb(0x39543c),rgb(0x4c6743),rgb(0x677c4d),rgb(0x7e8c56),rgb(0x8b965b),rgb(0xa5ac65),rgb(0xb2b66a),rgb(0xc8c77a),rgb(0xd6d286),rgb(0xded88d),rgb(0xe5dd93),rgb(0xede29a),rgb(0xf4e8a0),rgb(0xc2c076),rgb(0x91984b),rgb(0x78843f),rgb(0x4f612d),rgb(0x42562b),rgb(0x2d4325),rgb(0x1c301f),rgb(0x14281b),rgb(0x071b13),rgb(0x051811),rgb(0x03140f),rgb(0x071611),rgb(0x0b1913),rgb(0x06160e),rgb(0x03130b)}
-- Small, indexed silhouettes. All coordinates rotate with the flight camera.
-- Color conversion, vertex merging and primitive ordering happen at build time.
local terrain={}
do
  local disc="\25\0\25\0\0\0\0\0\0\0\0\0\38\110\162\193\204\193\162\110\38\0\0\0\0\0\0\0\0\0\0\0\0\0\0\69\183\255\255\255\255\255\255\255\255\255\183\69\0\0\0\0\0\0\0\0\0\0\0\151\255\255\255\255\255\255\255\255\255\255\255\255\255\151\0\0\0\0\0\0\0\0\18\193\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\193\18\0\0\0\0\0\0\193\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\193\0\0\0\0\0\151\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\151\0\0\0\69\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\69\0\0\183\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\183\0\38\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\38\110\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\110\162\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\162\193\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\193\204\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\204\193\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\193\162\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\162\110\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\110\38\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\38\0\183\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\183\0\0\69\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\69\0\0\0\151\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\151\0\0\0\0\0\193\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\193\0\0\0\0\0\0\18\193\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\193\18\0\0\0\0\0\0\0\0\151\255\255\255\255\255\255\255\255\255\255\255\255\255\151\0\0\0\0\0\0\0\0\0\0\0\69\183\255\255\255\255\255\255\255\255\255\183\69\0\0\0\0\0\0\0\0\0\0\0\0\0\0\38\110\162\193\204\193\162\110\38\0\0\0\0\0\0\0\0"
  local glow="\31\0\31\0\0\0\0\0\0\0\0\0\0\0\0\1\4\7\9\9\9\7\4\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\5\12\18\19\21\21\22\21\21\19\18\12\5\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\5\14\19\22\25\27\28\30\30\30\28\27\25\22\19\14\5\0\0\0\0\0\0\0\0\0\0\0\0\0\9\19\22\26\30\33\36\38\40\40\40\38\36\33\30\26\22\19\9\0\0\0\0\0\0\0\0\0\0\1\12\20\25\30\34\39\44\48\51\52\53\52\51\48\44\39\34\30\25\20\12\1\0\0\0\0\0\0\0\0\12\21\26\32\38\44\51\56\61\65\68\68\68\65\61\56\51\44\38\32\26\21\12\0\0\0\0\0\0\0\9\20\26\32\40\48\56\64\71\77\82\85\86\85\82\77\71\64\56\48\40\32\26\20\9\0\0\0\0\0\5\19\25\32\40\49\58\68\78\87\95\100\104\105\104\100\95\87\78\68\58\49\40\32\25\19\5\0\0\0\0\14\22\30\38\48\58\70\82\93\104\113\120\125\126\125\120\113\104\93\82\70\58\48\38\30\22\14\0\0\0\5\19\26\34\44\56\68\82\96\109\122\132\140\146\147\146\140\132\122\109\96\82\68\56\44\34\26\19\5\0\0\12\22\30\39\51\64\78\93\109\125\139\151\160\166\168\166\160\151\139\125\109\93\78\64\51\39\30\22\12\0\1\18\25\33\44\56\71\87\104\122\139\155\168\179\185\187\185\179\168\155\139\122\104\87\71\56\44\33\25\18\1\4\19\27\36\48\61\77\95\113\132\151\168\183\194\201\204\201\194\183\168\151\132\113\95\77\61\48\36\27\19\4\7\21\28\38\51\65\82\100\120\140\160\179\194\206\214\216\214\206\194\179\160\140\120\100\82\65\51\38\28\21\7\9\21\30\40\52\68\85\104\125\146\166\185\201\214\222\224\222\214\201\185\166\146\125\104\85\68\52\40\30\21\9\9\22\30\40\53\68\86\105\126\147\168\187\204\216\224\227\224\216\204\187\168\147\126\105\86\68\53\40\30\22\9\9\21\30\40\52\68\85\104\125\146\166\185\201\214\222\224\222\214\201\185\166\146\125\104\85\68\52\40\30\21\9\7\21\28\38\51\65\82\100\120\140\160\179\194\206\214\216\214\206\194\179\160\140\120\100\82\65\51\38\28\21\7\4\19\27\36\48\61\77\95\113\132\151\168\183\194\201\204\201\194\183\168\151\132\113\95\77\61\48\36\27\19\4\1\18\25\33\44\56\71\87\104\122\139\155\168\179\185\187\185\179\168\155\139\122\104\87\71\56\44\33\25\18\1\0\12\22\30\39\51\64\78\93\109\125\139\151\160\166\168\166\160\151\139\125\109\93\78\64\51\39\30\22\12\0\0\5\19\26\34\44\56\68\82\96\109\122\132\140\146\147\146\140\132\122\109\96\82\68\56\44\34\26\19\5\0\0\0\14\22\30\38\48\58\70\82\93\104\113\120\125\126\125\120\113\104\93\82\70\58\48\38\30\22\14\0\0\0\0\5\19\25\32\40\49\58\68\78\87\95\100\104\105\104\100\95\87\78\68\58\49\40\32\25\19\5\0\0\0\0\0\9\20\26\32\40\48\56\64\71\77\82\85\86\85\82\77\71\64\56\48\40\32\26\20\9\0\0\0\0\0\0\0\12\21\26\32\38\44\51\56\61\65\68\68\68\65\61\56\51\44\38\32\26\21\12\0\0\0\0\0\0\0\0\1\12\20\25\30\34\39\44\48\51\52\53\52\51\48\44\39\34\30\25\20\12\1\0\0\0\0\0\0\0\0\0\0\9\19\22\26\30\33\36\38\40\40\40\38\36\33\30\26\22\19\9\0\0\0\0\0\0\0\0\0\0\0\0\0\5\14\19\22\25\27\28\30\30\30\28\27\25\22\19\14\5\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\5\12\18\19\21\21\22\21\21\19\18\12\5\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\4\7\9\9\9\7\4\1\0\0\0\0\0\0\0\0\0\0\0"
  local mist="\13\0\13\0\0\0\1\2\3\5\5\5\3\2\1\0\0\0\1\3\6\11\15\17\15\11\6\3\1\0\1\3\8\17\28\39\43\39\28\17\8\3\1\2\6\17\35\59\80\89\80\59\35\17\6\2\3\11\28\59\99\136\151\136\99\59\28\11\3\5\15\39\80\136\186\207\186\136\80\39\15\5\5\17\43\89\151\207\230\207\151\89\43\17\5\5\15\39\80\136\186\207\186\136\80\39\15\5\3\11\28\59\99\136\151\136\99\59\28\11\3\2\6\17\35\59\80\89\80\59\35\17\6\2\1\3\8\17\28\39\43\39\28\17\8\3\1\0\1\3\6\11\15\17\15\11\6\3\1\0\0\0\1\2\3\5\5\5\3\2\1\0\0"
  local spark="\9\0\9\0\0\0\0\0\41\0\0\0\0\0\0\0\1\90\1\0\0\0\0\0\2\9\153\9\2\0\0\0\1\9\40\253\40\9\1\0\41\90\153\253\255\253\153\90\41\0\1\9\40\253\40\9\1\0\0\0\2\9\153\9\2\0\0\0\0\0\1\90\1\0\0\0\0\0\0\0\41\0\0\0\0"
  local pin="\5\0\5\0\0\0\8\0\0\0\5\71\5\0\8\71\255\71\8\0\5\71\5\0\0\0\8\0\0"
  local dot="\3\0\3\0\1\16\1\16\209\16\1\16\1"
  local orb="\27\0\27\0\0\0\0\0\0\0\0\0\0\0\0\21\44\50\41\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\65\152\215\232\218\202\185\168\133\82\31\0\0\0\0\0\0\0\0\0\0\0\0\0\0\59\191\248\230\214\199\186\175\167\160\154\149\142\97\27\0\0\0\0\0\0\0\0\0\0\0\115\250\240\232\225\220\214\207\199\190\177\163\147\130\113\96\36\0\0\0\0\0\0\0\0\0\143\255\255\255\253\241\226\210\193\175\159\144\132\121\113\106\101\95\46\0\0\0\0\0\0\0\127\255\255\255\238\222\208\196\186\178\172\166\160\154\146\135\123\108\92\75\26\0\0\0\0\0\55\255\255\251\243\237\231\226\219\210\199\186\171\155\137\120\104\90\78\67\59\53\10\0\0\0\0\199\255\255\255\255\249\234\217\200\183\167\153\142\132\124\118\113\107\100\92\81\68\38\0\0\0\71\255\255\255\246\231\217\206\197\190\184\178\172\165\156\145\131\116\100\82\65\50\35\23\4\0\0\155\255\255\255\249\243\237\230\220\208\195\179\162\145\128\113\99\87\78\71\65\59\53\46\27\0\0\250\255\255\255\255\242\225\207\191\176\163\152\143\136\130\125\118\111\102\90\77\61\45\28\20\0\27\255\255\254\239\227\216\208\201\195\190\184\176\166\154\140\124\107\90\73\58\45\33\24\22\28\3\55\255\255\255\255\249\240\230\217\203\187\170\152\136\121\108\98\89\82\77\71\65\57\48\45\43\8\72\255\255\255\249\232\215\199\185\172\162\154\148\142\136\130\122\112\99\85\69\52\35\21\17\15\4\56\255\248\236\227\219\213\207\202\195\186\176\163\148\132\114\97\81\67\54\44\35\29\30\36\41\9\26\255\255\255\251\240\226\211\194\177\160\144\130\118\108\101\94\89\83\76\68\58\45\41\37\31\2\0\241\255\239\223\207\194\182\173\166\160\154\148\141\132\121\108\93\77\59\42\26\16\15\17\18\0\0\148\238\231\225\219\213\206\197\185\171\156\139\122\105\89\76\64\54\47\41\35\38\42\45\28\0\0\68\255\249\235\219\202\184\168\153\139\128\119\112\106\101\95\87\78\67\54\40\34\29\23\5\0\0\0\166\216\203\192\184\177\171\166\160\152\142\131\117\101\84\67\50\35\21\16\18\22\20\0\0\0\0\50\231\225\217\207\194\180\164\147\129\113\98\85\74\65\58\53\47\41\44\46\46\9\0\0\0\0\0\100\209\192\176\161\149\139\130\124\118\112\106\98\88\76\62\46\32\26\21\8\0\0\0\0\0\0\0\102\189\183\178\171\163\152\140\125\109\92\74\58\43\31\20\19\24\15\0\0\0\0\0\0\0\0\0\90\188\171\154\137\121\107\95\85\77\70\65\59\52\45\46\20\0\0\0\0\0\0\0\0\0\0\0\34\107\142\136\130\124\117\109\98\85\70\54\36\17\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\89\117\116\99\82\66\52\36\18\6\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\19\21\16\7\0\0\0\0\0\0\0\0\0\0\0"
  local corona="\37\0\37\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\6\11\9\6\7\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\21\35\28\33\49\40\29\42\42\23\16\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\16\31\28\46\66\51\53\84\69\51\75\67\39\45\48\27\9\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\21\45\62\52\66\112\96\86\143\118\89\134\105\66\87\75\40\35\34\10\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\19\39\37\58\104\104\96\178\182\140\240\202\157\234\159\121\158\104\62\71\60\32\11\0\0\0\0\0\0\0\0\0\0\0\0\0\15\42\70\75\76\147\204\159\255\255\235\255\255\255\255\237\240\255\137\120\129\78\41\37\24\0\0\0\0\0\0\0\0\0\0\0\22\33\46\94\146\136\180\255\255\222\255\151\212\182\160\247\165\255\255\206\249\186\90\75\72\48\17\0\0\0\0\0\0\0\0\0\16\50\67\71\101\212\255\238\255\221\115\163\97\118\106\99\137\100\195\159\227\255\211\149\153\104\51\29\15\0\0\0\0\0\0\0\7\27\54\104\148\152\224\255\207\117\147\76\86\66\64\62\62\72\70\111\87\186\199\216\255\222\105\64\57\45\10\0\0\0\0\0\1\32\43\56\104\216\255\219\161\166\81\72\63\40\46\34\36\40\35\53\51\73\111\97\211\255\218\145\132\96\54\24\1\0\0\0\0\13\49\80\107\127\198\255\228\102\80\76\33\44\21\30\18\21\25\18\35\26\57\47\93\149\144\245\255\196\97\49\31\12\0\0\0\0\22\43\88\166\255\255\150\134\109\48\41\32\20\17\17\10\12\16\12\17\24\26\40\69\65\129\255\255\170\101\78\59\37\0\0\0\10\37\51\77\140\255\255\171\75\54\51\22\21\12\13\7\6\7\9\10\8\16\17\32\30\69\116\131\180\255\200\131\75\39\8\0\0\23\57\93\139\189\234\150\124\91\45\22\23\10\11\5\4\4\4\5\6\8\7\15\14\36\46\53\109\230\255\231\115\59\34\14\0\0\24\49\94\177\255\255\162\76\43\37\27\11\10\5\5\4\3\2\2\2\3\7\8\17\16\33\71\111\147\200\186\122\84\56\34\0\3\29\46\74\127\233\207\145\97\57\27\13\11\7\4\2\2\1\1\2\2\3\5\6\10\22\29\36\59\118\237\255\214\127\72\41\3\8\46\77\126\203\255\178\93\51\31\22\17\10\4\3\2\1\1\1\1\2\2\3\6\7\12\26\50\86\140\219\255\172\93\51\29\5\9\42\74\130\230\255\227\135\80\46\26\14\7\3\2\2\1\0\0\1\1\1\3\6\8\12\17\28\47\81\144\255\167\101\61\37\8\7\29\51\87\149\230\134\78\45\26\15\9\5\3\2\1\1\0\0\1\1\2\3\5\9\15\26\45\78\134\229\255\255\149\87\51\12\9\42\74\130\230\255\227\135\80\46\26\14\7\3\2\2\1\0\0\1\1\1\3\6\8\12\17\28\47\81\144\255\167\101\61\37\8\8\46\77\126\203\255\178\93\51\31\22\17\10\4\3\2\1\1\1\1\2\2\3\6\7\12\26\50\86\140\219\255\172\93\51\29\5\3\29\46\74\127\233\207\145\97\57\27\13\11\7\4\2\2\1\1\2\2\3\5\6\10\22\29\36\59\118\237\255\214\127\72\41\3\0\24\49\94\177\255\255\162\76\43\37\27\11\10\5\5\4\3\2\2\2\3\7\8\17\16\33\71\111\147\200\186\122\84\56\34\0\0\23\57\93\139\189\234\150\124\91\45\22\23\10\11\5\4\4\4\5\6\8\7\15\14\36\46\53\109\230\255\231\115\59\34\14\0\0\10\37\51\77\140\255\255\171\75\54\51\22\21\12\13\7\6\7\9\10\8\16\17\32\30\69\116\131\180\255\200\131\75\39\8\0\0\0\22\43\88\166\255\255\150\134\109\48\41\32\20\17\17\10\12\16\12\17\24\26\40\69\65\129\255\255\170\101\78\59\37\0\0\0\0\13\49\80\107\127\198\255\228\102\80\76\33\44\21\30\18\21\25\18\35\26\57\47\93\149\144\245\255\196\97\49\31\12\0\0\0\0\1\32\43\56\104\216\255\219\161\166\81\72\63\40\46\34\36\40\35\53\51\73\111\97\211\255\218\145\132\96\54\24\1\0\0\0\0\0\7\27\54\104\148\152\224\255\207\117\147\76\86\66\64\62\62\72\70\111\87\186\199\216\255\222\105\64\57\45\10\0\0\0\0\0\0\0\16\50\67\71\101\212\255\238\255\221\115\163\97\118\106\99\137\100\195\159\227\255\211\149\153\104\51\29\15\0\0\0\0\0\0\0\0\0\22\33\46\94\146\136\180\255\255\222\255\151\212\182\160\247\165\255\255\206\249\186\90\75\72\48\17\0\0\0\0\0\0\0\0\0\0\0\15\42\70\75\76\147\204\159\255\255\235\255\255\255\255\237\240\255\137\120\129\78\41\37\24\0\0\0\0\0\0\0\0\0\0\0\0\0\19\39\37\58\104\104\96\178\182\140\240\202\157\234\159\121\158\104\62\71\60\32\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\21\45\62\52\66\112\96\86\143\118\89\134\105\66\87\75\40\35\34\10\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\16\31\28\46\66\51\53\84\69\51\75\67\39\45\48\27\9\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\21\35\28\33\49\40\29\42\42\23\16\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\6\11\9\6\7\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
  local aurora="\23\0\17\0\10\6\13\12\12\20\12\25\17\21\26\16\29\16\23\20\14\21\10\15\10\8\9\16\12\19\24\18\36\21\38\34\31\47\26\47\31\34\38\21\36\18\24\19\12\16\25\22\26\41\26\56\38\54\61\43\77\42\69\56\46\65\32\54\33\33\34\17\26\33\38\33\64\39\77\64\68\99\58\112\70\90\95\60\99\50\74\56\41\54\24\37\39\58\41\88\58\95\102\81\144\80\145\111\107\143\76\134\77\90\87\50\76\35\47\43\79\50\108\85\106\145\93\185\112\166\163\118\192\98\161\114\99\122\59\95\50\53\45\97\63\118\118\109\186\108\211\153\173\218\127\230\128\172\156\102\153\71\106\69\55\47\106\80\116\149\107\212\127\215\197\165\255\137\245\163\167\194\102\170\87\106\89\53\49\102\96\104\169\104\215\149\196\232\151\255\151\232\196\149\215\104\169\104\96\102\49\53\89\106\87\170\102\194\167\163\245\137\255\165\197\215\127\212\107\149\116\80\106\47\55\69\106\71\153\102\156\172\128\230\127\218\173\153\211\108\186\109\118\118\63\97\45\53\50\95\59\122\99\114\161\98\192\118\163\166\112\185\93\145\106\85\108\50\79\43\47\35\76\50\87\90\77\134\76\143\107\111\145\80\144\81\102\95\58\88\41\58\39\37\24\54\41\56\74\50\99\60\95\90\70\112\58\99\68\64\77\39\64\33\38\33\26\17\34\33\33\54\32\65\46\56\69\42\77\43\61\54\38\56\26\41\26\22\25\16\12\19\24\18\36\21\38\34\31\47\26\47\31\34\38\21\36\18\24\19\12\16\9\8\10\15\10\21\14\20\23\16\29\16\26\21\17\25\12\20\12\12\13\6\10"
  local city="\15\0\15\0\57\27\105\11\18\12\13\152\21\49\44\11\7\14\5\6\8\12\19\15\17\24\29\18\63\15\12\10\70\6\8\12\13\22\21\50\155\74\24\29\19\16\15\10\7\23\12\33\20\42\27\46\30\41\28\28\23\17\34\9\11\15\50\26\255\154\34\38\60\50\51\27\104\15\137\13\59\255\27\32\36\38\255\255\52\39\52\39\18\62\13\19\24\225\36\47\41\255\92\39\34\29\37\18\196\13\18\158\177\60\73\42\43\255\40\35\30\24\144\34\13\51\24\70\255\83\41\42\255\41\41\29\29\21\18\12\19\22\27\33\37\38\39\255\84\96\46\22\17\14\11\29\19\26\28\32\34\41\255\32\28\27\19\31\14\73\12\24\22\25\35\29\45\29\45\24\38\16\28\9\12\152\14\195\54\22\31\24\23\22\22\17\121\11\8\22\8\29\26\25\17\60\19\18\99\96\13\11\11\6\5\6\17\10\11\12\13\13\19\18\11\10\7\6\4"
  local gleam="\19\0\13\0\9\10\13\14\18\19\24\23\27\23\25\21\22\18\19\15\14\11\9\40\76\40\79\32\100\67\161\117\183\102\131\53\87\47\86\62\75\46\12\14\18\19\23\23\28\28\33\32\34\31\29\24\22\19\17\14\12\12\16\19\23\25\28\29\31\33\35\36\35\33\28\25\20\18\14\13\38\58\84\125\138\164\126\138\84\134\107\187\146\191\108\119\44\64\25\13\15\20\23\30\32\38\36\39\35\38\33\36\31\31\24\22\15\14\13\17\18\25\26\34\34\42\38\41\35\37\31\33\27\27\21\18\13\89\56\103\42\115\64\184\139\251\159\214\95\136\60\120\83\120\79\78\13\18\19\24\25\30\30\36\36\40\38\37\32\29\25\22\19\17\14\12\15\20\22\26\27\30\31\33\35\36\35\32\29\24\21\17\15\12\33\50\80\101\131\117\126\81\107\78\143\120\175\115\132\57\70\24\48\9\12\14\18\20\25\25\28\26\28\25\27\24\25\20\20\14\13\9\44\22\52\29\90\69\145\95\147\64\107\36\97\54\108\64\84\37\42"
  terrain[0]={"\186\127\22\140\54\130\54\134\22\144\54\140\22\150\91\123\91\127\91\133\128\121\128\125\128\131\165\123\165\127\165\133\202\130\202\134\202\140\234\140\234\144\234\150\42\144\104\135\73\141\143\133\188\136\163\145\133\141\46\154\57\151\67\147\77\150\79\160\71\167\153\162\165\157\175\151\187\150\196\152\204\161\54\90\113\94\153\110\174\97\208\107\72\95\128\128",
    {rgb(0x0484e8),rgb(0x7cfbff),rgb(0x08478d),rgb(0x03255a),rgb(0x97d8ff),rgb(0xffbf54),rgb(0xfff5ca),rgb(0xffa238),rgb(0x46baff),rgb(0xd4fcff),rgb(0x1459ad),rgb(0x031639)},
    function(v,t)
      if v[1]>=55 and v[1]<265 and v[2]>=36 and v[2]<179 then mask(glow,v[1]-15,v[2]-15,t[8]) end
      if v[1]>=63 and v[1]<257 and v[2]>=44 and v[2]<171 then mask("\15\0\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\23\121\183\204\183\121\23\0\0\0\0\0\0\0\101\247\255\255\255\255\255\247\101\0\0\0\0\0\101\255\255\255\255\255\255\255\255\255\101\0\0\0\23\247\255\255\255\255\255\255\255\255\255\247\23\0\0\121\255\255\255\255\255\255\255\255\255\255\255\121\0\0\183\255\255\255\255\255\255\255\255\255\255\255\183\0\0\204\255\255\255\255\255\255\255\255\255\255\255\204\0\0\183\255\255\255\255\255\255\255\255\255\255\255\183\0\0\121\255\255\255\255\255\255\255\255\255\255\255\121\0\0\23\247\255\255\255\255\255\255\255\255\255\247\23\0\0\0\101\255\255\255\255\255\255\255\255\255\101\0\0\0\0\0\101\247\255\255\255\255\255\247\101\0\0\0\0\0\0\0\23\121\183\204\183\121\23\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",v[1]-7,v[2]-7,t[7]) end
      tri(v[3],v[4],v[5],v[6],v[7],v[8],t[1])
      tri(v[3],v[4],v[7],v[8],v[9],v[10],t[1])
      tri(v[9],v[10],v[7],v[8],v[11],v[12],t[3])
      tri(v[9],v[10],v[11],v[12],v[13],v[14],t[3])
      clip(v[3],v[4],v[5],v[6],70,250,51,164,SOLID,t[2])
      tri(v[5],v[6],v[15],v[16],v[17],v[18],t[1])
      tri(v[5],v[6],v[17],v[18],v[7],v[8],t[1])
      tri(v[7],v[8],v[17],v[18],v[19],v[20],t[3])
      tri(v[7],v[8],v[19],v[20],v[11],v[12],t[3])
      clip(v[5],v[6],v[15],v[16],70,250,51,164,SOLID,t[2])
      tri(v[15],v[16],v[21],v[22],v[23],v[24],t[1])
      tri(v[15],v[16],v[23],v[24],v[17],v[18],t[1])
      tri(v[17],v[18],v[23],v[24],v[25],v[26],t[3])
      tri(v[17],v[18],v[25],v[26],v[19],v[20],t[3])
      clip(v[15],v[16],v[21],v[22],70,250,51,164,SOLID,t[2])
      tri(v[21],v[22],v[27],v[28],v[29],v[30],t[1])
      tri(v[21],v[22],v[29],v[30],v[23],v[24],t[1])
      tri(v[23],v[24],v[29],v[30],v[31],v[32],t[3])
      tri(v[23],v[24],v[31],v[32],v[25],v[26],t[3])
      clip(v[21],v[22],v[27],v[28],70,250,51,164,SOLID,t[2])
      tri(v[27],v[28],v[33],v[34],v[35],v[36],t[1])
      tri(v[27],v[28],v[35],v[36],v[29],v[30],t[1])
      tri(v[29],v[30],v[35],v[36],v[37],v[38],t[3])
      tri(v[29],v[30],v[37],v[38],v[31],v[32],t[3])
      clip(v[27],v[28],v[33],v[34],70,250,51,164,SOLID,t[2])
      tri(v[33],v[34],v[39],v[40],v[41],v[42],t[1])
      tri(v[33],v[34],v[41],v[42],v[35],v[36],t[1])
      tri(v[35],v[36],v[41],v[42],v[43],v[44],t[3])
      tri(v[35],v[36],v[43],v[44],v[37],v[38],t[3])
      clip(v[33],v[34],v[39],v[40],70,250,51,164,SOLID,t[2])
      clip(v[27],v[28],v[33],v[34],70,250,51,164,SOLID,t[10])
      if v[1]>=66 and v[1]<254 and v[2]>=47 and v[2]<168 then mask(spark,v[1]-4,v[2]-4,t[7]) end
      tri(v[45],v[46],v[19],v[20],v[47],v[48],t[4])
      tri(v[45],v[46],v[47],v[48],v[49],v[50],t[4])
      tri(v[51],v[52],v[53],v[54],v[55],v[56],t[4])
      tri(v[51],v[52],v[55],v[56],v[57],v[58],t[4])
      if v[59]>=63 and v[59]<257 and v[60]>=44 and v[60]<171 then mask(city,v[59]-7,v[60]-7,t[6]) end
      if v[61]>=63 and v[61]<257 and v[62]>=44 and v[62]<171 then mask(city,v[61]-7,v[62]-7,t[6]) end
      if v[63]>=63 and v[63]<257 and v[64]>=44 and v[64]<171 then mask(city,v[63]-7,v[64]-7,t[6]) end
      if v[65]>=63 and v[65]<257 and v[66]>=44 and v[66]<171 then mask(city,v[65]-7,v[66]-7,t[6]) end
      if v[67]>=63 and v[67]<257 and v[68]>=44 and v[68]<171 then mask(city,v[67]-7,v[68]-7,t[6]) end
      if v[69]>=63 and v[69]<257 and v[70]>=44 and v[70]<171 then mask(city,v[69]-7,v[70]-7,t[6]) end
      if v[71]>=63 and v[71]<257 and v[72]>=44 and v[72]<171 then mask(city,v[71]-7,v[72]-7,t[6]) end
      if v[73]>=63 and v[73]<257 and v[74]>=44 and v[74]<171 then mask(city,v[73]-7,v[74]-7,t[6]) end
      if v[75]>=63 and v[75]<257 and v[76]>=44 and v[76]<171 then mask(city,v[75]-7,v[76]-7,t[6]) end
      if v[77]>=63 and v[77]<257 and v[78]>=44 and v[78]<171 then mask(city,v[77]-7,v[78]-7,t[6]) end
      if v[79]>=63 and v[79]<257 and v[80]>=44 and v[80]<171 then mask(city,v[79]-7,v[80]-7,t[6]) end
      if v[81]>=63 and v[81]<257 and v[82]>=44 and v[82]<171 then mask(city,v[81]-7,v[82]-7,t[6]) end
      if v[63]>=68 and v[63]<252 and v[64]>=49 and v[64]<166 then mask(pin,v[63]-2,v[64]-2,t[7]) end
      if v[67]>=68 and v[67]<252 and v[68]>=49 and v[68]<166 then mask(pin,v[67]-2,v[68]-2,t[7]) end
      if v[75]>=68 and v[75]<252 and v[76]>=49 and v[76]<166 then mask(pin,v[75]-2,v[76]-2,t[7]) end
      if v[79]>=68 and v[79]<252 and v[80]>=49 and v[80]<166 then mask(pin,v[79]-2,v[80]-2,t[7]) end
      if v[83]>=69 and v[83]<251 and v[84]>=50 and v[84]<165 then mask(dot,v[83]-1,v[84]-1,t[5]) end
      if v[85]>=69 and v[85]<251 and v[86]>=50 and v[86]<165 then mask(dot,v[85]-1,v[86]-1,t[5]) end
      if v[87]>=69 and v[87]<251 and v[88]>=50 and v[88]<165 then mask(dot,v[87]-1,v[88]-1,t[5]) end
      if v[89]>=69 and v[89]<251 and v[90]>=50 and v[90]<165 then mask(dot,v[89]-1,v[90]-1,t[5]) end
      if v[91]>=69 and v[91]<251 and v[92]>=50 and v[92]<165 then mask(dot,v[91]-1,v[92]-1,t[5]) end
      if v[93]>=66 and v[93]<254 and v[94]>=47 and v[94]<168 then mask(spark,v[93]-4,v[94]-4,t[10]) end
    end,106,39}
  terrain[1]={"\19\66\49\83\53\99\23\82\63\81\67\97\81\89\85\105\114\73\118\89\141\75\145\91\181\85\185\101\219\70\223\86\20\128\54\111\103\128\32\128\67\117\85\128\152\128\188\116\206\119\232\128\178\128\208\108\235\128\185\117\201\114\72\117\217\114\23\80\53\97\67\95\85\103\118\87\145\89\185\99\223\84\41\93\108\94\132\88\164\94\203\92\54\139\76\139\175\139\193\139\60\82\74\115\193\80\159\91\75\98\198\95",
    {rgb(0x074056),rgb(0x0f8979),rgb(0x22b390),rgb(0x9affd3),rgb(0x0a3950),rgb(0x071729),rgb(0x247a8a),rgb(0x10516b),rgb(0x65ffaa),rgb(0x68eeff)},
    function(v,t)
      tri(v[1],v[2],v[3],v[4],v[5],v[6],t[1])
      tri(v[1],v[2],v[5],v[6],v[7],v[8],t[1])
      clip(v[7],v[8],v[5],v[6],70,250,51,164,SOLID,t[3])
      tri(v[3],v[4],v[9],v[10],v[11],v[12],t[1])
      tri(v[3],v[4],v[11],v[12],v[5],v[6],t[1])
      clip(v[5],v[6],v[11],v[12],70,250,51,164,SOLID,t[3])
      tri(v[9],v[10],v[13],v[14],v[15],v[16],t[1])
      tri(v[9],v[10],v[15],v[16],v[11],v[12],t[1])
      clip(v[11],v[12],v[15],v[16],70,250,51,164,SOLID,t[3])
      tri(v[13],v[14],v[17],v[18],v[19],v[20],t[1])
      tri(v[13],v[14],v[19],v[20],v[15],v[16],t[1])
      clip(v[15],v[16],v[19],v[20],70,250,51,164,SOLID,t[3])
      tri(v[17],v[18],v[21],v[22],v[23],v[24],t[1])
      tri(v[17],v[18],v[23],v[24],v[19],v[20],t[1])
      clip(v[19],v[20],v[23],v[24],70,250,51,164,SOLID,t[3])
      tri(v[21],v[22],v[25],v[26],v[27],v[28],t[1])
      tri(v[21],v[22],v[27],v[28],v[23],v[24],t[1])
      clip(v[23],v[24],v[27],v[28],70,250,51,164,SOLID,t[3])
      tri(v[25],v[26],v[29],v[30],v[31],v[32],t[1])
      tri(v[25],v[26],v[31],v[32],v[27],v[28],t[1])
      clip(v[27],v[28],v[31],v[32],70,250,51,164,SOLID,t[3])
      tri(v[33],v[34],v[35],v[36],v[37],v[38],t[5])
      tri(v[39],v[40],v[41],v[42],v[43],v[44],t[6])
      tri(v[45],v[46],v[47],v[48],v[49],v[50],t[5])
      tri(v[45],v[46],v[49],v[50],v[51],v[52],t[5])
      tri(v[53],v[54],v[55],v[56],v[57],v[58],t[6])
      tri(v[59],v[60],v[55],v[56],v[61],v[62],t[7])
      clip(v[35],v[36],v[63],v[64],70,250,51,164,SOLID,t[8])
      clip(v[55],v[56],v[65],v[66],70,250,51,164,SOLID,t[8])
      if v[67]>=59 and v[67]<261 and v[68]>=43 and v[68]<172 then mask(aurora,v[67]-11,v[68]-8,t[9]) end
      if v[69]>=59 and v[69]<261 and v[70]>=43 and v[70]<172 then mask(aurora,v[69]-11,v[70]-8,t[9]) end
      if v[71]>=59 and v[71]<261 and v[72]>=43 and v[72]<172 then mask(aurora,v[71]-11,v[72]-8,t[9]) end
      if v[73]>=59 and v[73]<261 and v[74]>=43 and v[74]<172 then mask(aurora,v[73]-11,v[74]-8,t[9]) end
      if v[75]>=59 and v[75]<261 and v[76]>=43 and v[76]<172 then mask(aurora,v[75]-11,v[76]-8,t[9]) end
      if v[77]>=59 and v[77]<261 and v[78]>=43 and v[78]<172 then mask(aurora,v[77]-11,v[78]-8,t[9]) end
      if v[79]>=59 and v[79]<261 and v[80]>=43 and v[80]<172 then mask(aurora,v[79]-11,v[80]-8,t[9]) end
      if v[81]>=59 and v[81]<261 and v[82]>=43 and v[82]<172 then mask(aurora,v[81]-11,v[82]-8,t[9]) end
      if v[83]>=59 and v[83]<261 and v[84]>=43 and v[84]<172 then mask(aurora,v[83]-11,v[84]-8,t[9]) end
      if v[85]>=59 and v[85]<261 and v[86]>=43 and v[86]<172 then mask(aurora,v[85]-11,v[86]-8,t[9]) end
      if v[87]>=59 and v[87]<261 and v[88]>=43 and v[88]<172 then mask(aurora,v[87]-11,v[88]-8,t[9]) end
      if v[89]>=59 and v[89]<261 and v[90]>=43 and v[90]<172 then mask(aurora,v[89]-11,v[90]-8,t[9]) end
      if v[91]>=59 and v[91]<261 and v[92]>=43 and v[92]<172 then mask(aurora,v[91]-11,v[92]-8,t[9]) end
      if v[93]>=61 and v[93]<259 and v[94]>=45 and v[94]<170 then mask(gleam,v[93]-9,v[94]-6,t[3]) end
      if v[95]>=61 and v[95]<259 and v[96]>=45 and v[96]<170 then mask(gleam,v[95]-9,v[96]-6,t[3]) end
      if v[97]>=61 and v[97]<259 and v[98]>=45 and v[98]<170 then mask(gleam,v[97]-9,v[98]-6,t[3]) end
      if v[99]>=61 and v[99]<259 and v[100]>=45 and v[100]<170 then mask(gleam,v[99]-9,v[100]-6,t[3]) end
      if v[101]>=68 and v[101]<252 and v[102]>=49 and v[102]<166 then mask(pin,v[101]-2,v[102]-2,t[10]) end
      if v[103]>=68 and v[103]<252 and v[104]>=49 and v[104]<166 then mask(pin,v[103]-2,v[104]-2,t[10]) end
      if v[105]>=68 and v[105]<252 and v[106]>=49 and v[106]<166 then mask(pin,v[105]-2,v[106]-2,t[10]) end
      if v[107]>=68 and v[107]<252 and v[108]>=49 and v[108]<166 then mask(pin,v[107]-2,v[108]-2,t[10]) end
      if v[109]>=68 and v[109]<252 and v[110]>=49 and v[110]<166 then mask(pin,v[109]-2,v[110]-2,t[10]) end
      if v[111]>=68 and v[111]<252 and v[112]>=49 and v[112]<166 then mask(pin,v[111]-2,v[112]-2,t[10]) end
    end,109,62}
  terrain[2]={"\181\102\191\90\170\113\22\128\44\108\61\112\87\110\123\128\24\128\44\109\73\118\99\122\111\128\136\128\170\123\199\120\231\108\233\128\158\128\205\120\234\111\235\128\183\128\215\117\230\119\234\128\46\115\72\115\79\123\95\128\59\112\71\115\204\118\220\113\58\115\60\101\65\101\67\115\58\97\66\97\66\101\58\101\56\97\62\93\68\97\59\99\65\99\63\99\44\89\93\86\214\86\179\133\179\139\179\145\183\154\183\164\171\133\193\133\175\140\187\140\177\146\195\146\170\156\181\156\48\137\74\137\71\144\85\144",
    {rgb(0x38352a),rgb(0x1b1a17),rgb(0x030404),rgb(0x000000),rgb(0xd3b32e),rgb(0xffe574),rgb(0xfffff3),rgb(0x887538),rgb(0x746632),rgb(0x4b4738),rgb(0xd8b83c),rgb(0x161719)},
    function(v,t)
      if v[1]>=48 and v[1]<272 and v[2]>=29 and v[2]<186 then mask("\45\0\45\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\9\14\15\18\21\18\15\14\9\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\18\30\40\49\50\41\43\49\43\41\50\49\40\30\18\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\20\37\51\57\55\66\71\58\59\68\59\58\71\66\55\57\51\37\20\7\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\3\21\42\44\47\66\80\77\88\101\83\81\94\81\83\101\88\77\80\66\47\44\42\21\3\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\14\35\40\54\63\63\81\110\110\117\141\119\111\131\111\119\141\117\110\110\81\63\63\54\40\35\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\22\50\55\54\65\87\90\100\145\159\158\194\172\154\182\154\172\194\158\159\145\100\90\87\65\54\55\50\22\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\25\45\61\79\81\82\110\132\130\181\227\216\255\236\189\222\189\236\255\216\227\181\130\132\110\82\81\79\61\45\25\0\0\0\0\0\0\0\0\0\0\0\0\0\27\52\60\72\99\122\119\132\182\187\212\242\194\195\177\135\160\135\177\195\194\242\212\187\182\132\119\122\99\72\60\52\27\0\0\0\0\0\0\0\0\0\0\0\17\43\64\83\94\115\160\185\175\213\193\144\168\149\135\133\97\115\97\133\135\149\168\144\193\213\175\185\160\115\94\83\64\43\17\0\0\0\0\0\0\0\0\0\13\37\46\67\102\133\149\187\255\210\146\146\111\109\115\94\99\70\82\70\99\94\115\109\111\146\146\210\255\187\149\133\102\67\46\37\13\0\0\0\0\0\0\0\3\37\51\62\73\103\160\212\236\207\185\121\99\92\70\85\67\73\51\59\51\73\67\85\70\92\99\121\185\207\236\212\160\103\73\62\51\37\3\0\0\0\0\0\0\19\40\59\82\102\118\160\252\221\154\134\113\70\69\52\58\51\52\37\43\37\52\51\58\52\69\70\113\134\154\221\252\160\118\102\82\59\40\19\0\0\0\0\0\8\41\49\62\87\127\167\193\168\163\139\96\87\66\45\44\36\40\36\28\31\28\36\40\36\44\45\66\87\96\139\163\168\193\167\127\87\62\49\41\8\0\0\0\0\28\56\72\85\100\130\191\209\145\103\100\87\60\56\37\33\24\30\25\21\22\21\25\30\24\33\37\56\60\87\100\103\145\209\191\130\100\85\72\56\28\0\0\0\4\42\60\85\118\150\175\196\151\129\97\65\61\54\38\36\21\21\19\17\16\16\16\17\19\21\21\36\38\54\61\65\97\129\151\196\175\150\118\85\60\42\4\0\0\17\48\63\85\121\176\246\218\139\92\77\63\42\36\34\24\21\15\12\13\13\11\13\13\12\15\21\24\34\36\42\63\77\92\139\218\246\176\121\85\63\48\17\0\0\32\59\79\104\134\177\239\190\148\104\65\45\39\28\22\21\16\11\10\11\10\8\10\11\10\11\16\21\22\28\39\45\65\104\148\190\239\177\134\104\79\59\32\0\1\38\56\82\119\167\227\228\157\112\88\71\50\30\23\19\13\13\11\7\6\7\6\7\6\7\11\13\13\19\23\30\50\71\88\112\157\228\227\167\119\82\56\38\1\6\36\50\70\100\147\219\208\160\117\80\55\40\33\24\14\12\8\8\7\5\4\4\4\5\7\8\8\12\14\24\33\40\55\80\117\160\208\219\147\100\70\50\36\6\13\44\60\80\108\144\194\147\109\85\68\55\41\28\19\15\11\7\5\5\3\4\3\4\3\5\5\7\11\15\19\28\41\55\68\85\109\147\194\144\108\80\60\44\13\16\45\63\89\125\175\231\165\117\81\56\38\27\21\18\14\10\7\5\4\3\2\2\2\3\4\5\7\10\14\18\21\27\38\56\81\117\165\231\175\125\89\63\45\16\17\40\56\78\109\152\191\139\102\75\55\41\30\22\16\11\8\5\4\4\3\2\2\2\3\4\4\5\8\11\16\22\30\41\55\75\102\139\191\152\109\78\56\40\17\21\49\68\94\131\182\222\160\115\82\59\43\31\22\16\11\8\6\4\3\2\2\1\2\2\3\4\6\8\11\16\22\31\43\59\82\115\160\222\182\131\94\68\49\21\23\56\78\109\151\208\255\184\130\92\65\46\32\23\16\12\9\7\4\3\2\2\2\2\2\3\4\7\9\12\16\23\32\46\65\92\130\184\255\208\151\109\78\56\23\18\49\67\93\127\175\232\168\124\92\69\52\38\26\17\11\8\7\4\4\2\2\2\2\2\4\4\7\8\11\17\26\38\52\69\92\124\168\232\175\127\93\67\49\18\13\47\66\94\134\190\255\205\145\100\66\43\30\23\19\13\9\9\6\4\4\3\3\3\4\4\6\9\9\13\19\23\30\43\66\100\145\205\255\190\134\94\66\47\13\9\50\69\94\126\165\211\171\117\85\67\53\39\25\19\19\12\11\6\5\5\4\4\4\5\5\6\11\12\19\19\25\39\53\67\85\117\171\211\165\126\94\69\50\9\1\42\54\70\90\120\167\189\149\112\77\51\41\38\28\20\17\10\8\9\7\5\6\5\7\9\8\10\17\20\28\38\41\51\77\112\149\189\167\120\90\70\54\42\1\0\24\42\59\86\125\177\228\155\106\85\77\61\41\33\26\16\14\13\11\8\7\8\7\8\11\13\14\16\26\33\41\61\77\85\106\155\228\177\125\86\59\42\24\0\0\14\44\62\84\109\137\176\178\156\129\90\64\56\39\25\23\18\17\16\11\10\11\10\11\16\17\18\23\25\39\56\64\90\129\156\178\176\137\109\84\62\44\14\0\0\4\40\51\64\84\122\189\255\197\134\105\90\60\40\38\26\30\22\19\17\16\16\16\17\19\22\30\26\38\40\60\90\105\134\197\255\189\122\84\64\51\40\4\0\0\0\20\40\58\89\132\179\219\209\174\143\92\64\60\41\44\35\34\22\23\24\22\24\23\22\34\35\44\41\60\64\92\143\174\209\219\179\132\89\58\40\20\0\0\0\0\7\42\62\86\109\132\173\251\223\142\102\95\68\61\61\46\43\31\29\35\31\35\29\31\43\46\61\61\68\95\102\142\223\251\173\132\109\86\62\42\7\0\0\0\0\0\27\54\66\82\113\161\201\210\163\151\112\88\97\72\70\50\47\38\49\43\49\38\47\50\70\72\97\88\112\151\163\210\201\161\113\82\66\54\27\0\0\0\0\0\0\4\39\52\74\102\123\130\156\226\184\134\143\123\97\95\62\67\52\70\59\70\52\67\62\95\97\123\143\134\184\226\156\130\123\102\74\52\39\4\0\0\0\0\0\0\0\13\48\64\75\80\98\141\174\186\207\203\149\144\115\86\91\74\97\82\97\74\91\86\115\144\149\203\207\186\174\141\98\80\75\64\48\13\0\0\0\0\0\0\0\0\0\23\46\50\61\88\111\119\156\235\249\203\200\137\127\120\107\135\115\135\107\120\127\137\200\203\249\235\156\119\111\88\61\50\46\23\0\0\0\0\0\0\0\0\0\0\0\21\38\54\71\77\93\141\177\183\235\255\175\185\157\156\187\160\187\156\157\185\175\255\235\183\177\141\93\77\71\54\38\21\0\0\0\0\0\0\0\0\0\0\0\0\0\23\45\50\57\83\115\123\139\182\173\167\215\198\227\255\222\255\227\198\215\167\173\182\139\123\115\83\57\50\45\23\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\18\36\49\71\83\87\111\131\115\128\155\140\179\207\182\207\179\140\155\128\115\131\111\87\83\71\49\36\18\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\12\41\55\58\67\87\89\80\99\109\101\133\148\131\148\133\101\109\99\80\89\87\67\58\55\41\12\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\25\42\53\64\59\58\75\76\74\99\106\94\106\99\74\76\75\58\59\64\53\42\25\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\28\45\40\44\55\53\54\73\76\68\76\73\54\53\55\44\40\45\28\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\13\26\40\37\40\53\54\49\54\53\40\37\40\26\13\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\6\12\20\22\21\22\20\12\6\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",v[1]-22,v[2]-22,t[5]) end
      if v[1]>=53 and v[1]<267 and v[2]>=34 and v[2]<181 then mask("\35\0\35\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\44\66\74\66\44\7\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\52\134\203\255\255\255\255\255\255\255\203\134\52\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\188\255\255\208\150\108\82\74\82\108\150\208\255\255\188\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\22\165\255\240\133\40\0\0\0\0\0\0\0\0\0\40\133\240\255\165\22\0\0\0\0\0\0\0\0\0\0\0\0\0\66\227\255\141\14\0\0\0\0\0\0\0\0\0\0\0\0\0\14\141\255\227\66\0\0\0\0\0\0\0\0\0\0\0\81\255\232\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\232\255\81\0\0\0\0\0\0\0\0\0\66\255\216\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\216\255\66\0\0\0\0\0\0\0\22\227\232\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\232\227\22\0\0\0\0\0\0\165\255\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\255\165\0\0\0\0\0\74\255\141\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\141\255\74\0\0\0\0\188\240\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\14\240\188\0\0\0\52\255\133\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\133\255\52\0\0\134\255\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\255\134\0\0\203\208\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\208\203\0\7\255\150\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\150\255\7\44\255\108\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\108\255\44\66\255\82\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\82\255\66\74\255\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\255\74\66\255\82\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\82\255\66\44\255\108\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\108\255\44\7\255\150\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\150\255\7\0\203\208\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\208\203\0\0\134\255\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\255\134\0\0\52\255\133\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\133\255\52\0\0\0\188\240\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\14\240\188\0\0\0\0\74\255\141\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\141\255\74\0\0\0\0\0\165\255\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\255\165\0\0\0\0\0\0\22\227\232\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\232\227\22\0\0\0\0\0\0\0\66\255\216\40\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\216\255\66\0\0\0\0\0\0\0\0\0\81\255\232\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\232\255\81\0\0\0\0\0\0\0\0\0\0\0\66\227\255\141\14\0\0\0\0\0\0\0\0\0\0\0\0\0\14\141\255\227\66\0\0\0\0\0\0\0\0\0\0\0\0\0\22\165\255\240\133\40\0\0\0\0\0\0\0\0\0\40\133\240\255\165\22\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\74\188\255\255\208\150\108\82\74\82\108\150\208\255\255\188\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\52\134\203\255\255\255\255\255\255\255\203\134\52\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\44\66\74\66\44\7\0\0\0\0\0\0\0\0\0\0\0\0\0\0",v[1]-17,v[2]-17,t[6]) end
      if v[1]>=54 and v[1]<266 and v[2]>=35 and v[2]<180 then mask("\33\0\33\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\121\179\221\247\255\247\221\179\121\48\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\89\196\255\255\255\255\255\255\255\255\255\255\255\196\89\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\48\0\0\0\0\0\0\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\0\0\0\0\113\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\113\0\0\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\0\0\0\0\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\0\0\0\0\0\89\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\89\0\0\0\0\196\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\196\0\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\121\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\121\0\0\179\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\179\0\0\221\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\221\0\0\247\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\247\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\247\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\247\0\0\221\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\221\0\0\179\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\179\0\0\121\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\121\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\0\196\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\196\0\0\0\0\89\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\89\0\0\0\0\0\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\0\0\0\0\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\0\0\113\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\113\0\0\0\0\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\0\0\0\0\0\0\48\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\48\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\89\196\255\255\255\255\255\255\255\255\255\255\255\196\89\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\121\179\221\247\255\247\221\179\121\48\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",v[1]-16,v[2]-16,t[4]) end
      if v[3]>=66 and v[3]<254 and v[4]>=47 and v[4]<168 then mask(spark,v[3]-4,v[4]-4,t[7]) end
      if v[5]>=68 and v[5]<252 and v[6]>=49 and v[6]<166 then mask(pin,v[5]-2,v[6]-2,t[7]) end
      tri(v[7],v[8],v[9],v[10],v[11],v[12],t[1])
      tri(v[7],v[8],v[11],v[12],v[13],v[14],t[1])
      tri(v[7],v[8],v[13],v[14],v[15],v[16],t[1])
      tri(v[17],v[18],v[19],v[20],v[21],v[22],t[2])
      tri(v[17],v[18],v[21],v[22],v[23],v[24],t[2])
      tri(v[17],v[18],v[23],v[24],v[25],v[26],t[2])
      tri(v[27],v[28],v[29],v[30],v[31],v[32],t[1])
      tri(v[27],v[28],v[31],v[32],v[33],v[34],t[1])
      tri(v[27],v[28],v[33],v[34],v[35],v[36],t[1])
      tri(v[37],v[38],v[39],v[40],v[41],v[42],t[2])
      tri(v[37],v[38],v[41],v[42],v[43],v[44],t[2])
      tri(v[45],v[46],v[47],v[48],v[49],v[50],t[3])
      tri(v[45],v[46],v[49],v[50],v[51],v[52],t[3])
      tri(v[7],v[8],v[53],v[54],v[55],v[56],t[3])
      tri(v[7],v[8],v[55],v[56],v[57],v[58],t[3])
      tri(v[7],v[8],v[57],v[58],v[59],v[60],t[3])
      clip(v[9],v[10],v[61],v[62],70,250,51,164,SOLID,t[11])
      clip(v[61],v[62],v[63],v[64],70,250,51,164,SOLID,t[9])
      clip(v[65],v[66],v[67],v[68],70,250,51,164,SOLID,t[11])
      tri(v[69],v[70],v[71],v[72],v[73],v[74],t[3])
      tri(v[69],v[70],v[73],v[74],v[75],v[76],t[3])
      clip(v[73],v[74],v[75],v[76],70,250,51,164,SOLID,t[11])
      tri(v[77],v[78],v[79],v[80],v[81],v[82],t[3])
      tri(v[77],v[78],v[81],v[82],v[83],v[84],t[3])
      tri(v[85],v[86],v[87],v[88],v[89],v[90],t[3])
      clip(v[91],v[92],v[93],v[94],70,250,51,164,SOLID,t[6])
      if v[95]>=64 and v[95]<256 and v[96]>=45 and v[96]<170 then mask(mist,v[95]-6,v[96]-6,t[5]) end
      if v[95]>=68 and v[95]<252 and v[96]>=49 and v[96]<166 then mask(pin,v[95]-2,v[96]-2,t[7]) end
      clip(v[69],v[70],v[55],v[56],70,250,51,164,SOLID,t[10])
      clip(v[55],v[56],v[57],v[58],70,250,51,164,SOLID,t[10])
      if v[97]>=68 and v[97]<252 and v[98]>=49 and v[98]<166 then mask(pin,v[97]-2,v[98]-2,t[6]) end
      if v[99]>=68 and v[99]<252 and v[100]>=49 and v[100]<166 then mask(pin,v[99]-2,v[100]-2,t[7]) end
      if v[101]>=68 and v[101]<252 and v[102]>=49 and v[102]<166 then mask(pin,v[101]-2,v[102]-2,t[6]) end
      if v[103]>=61 and v[103]<259 and v[104]>=45 and v[104]<170 then mask(gleam,v[103]-9,v[104]-6,t[6]) end
      if v[105]>=61 and v[105]<259 and v[106]>=45 and v[106]<170 then mask(gleam,v[105]-9,v[106]-6,t[6]) end
      if v[107]>=61 and v[107]<259 and v[108]>=45 and v[108]<170 then mask(gleam,v[107]-9,v[108]-6,t[11]) end
      if v[109]>=61 and v[109]<259 and v[110]>=45 and v[110]<170 then mask(gleam,v[109]-9,v[110]-6,t[11]) end
      if v[111]>=61 and v[111]<259 and v[112]>=45 and v[112]<170 then mask(gleam,v[111]-9,v[112]-6,t[11]) end
      clip(v[113],v[114],v[115],v[116],70,250,51,164,SOLID,t[11])
      clip(v[117],v[118],v[119],v[120],70,250,51,164,SOLID,t[11])
      clip(v[121],v[122],v[123],v[124],70,250,51,164,SOLID,t[9])
      clip(v[125],v[126],v[127],v[128],70,250,51,164,SOLID,t[9])
      clip(v[129],v[130],v[131],v[132],70,250,51,164,SOLID,t[10])
      clip(v[133],v[134],v[135],v[136],70,250,51,164,SOLID,t[10])
    end,107,42}
  terrain[3]={"\180\111\26\107\26\128\45\116\45\128\67\114\67\128\81\120\81\128\98\117\98\128\131\128\22\128\55\117\100\128\46\116\63\128\172\128\206\122\227\111\237\128\192\128\219\116\235\128\203\128\225\119\18\96\63\94\77\97\54\102\89\101\108\103\170\89\197\85\234\88\191\95\205\94\230\96\30\96\54\96\86\102\180\89\219\88\197\95\56\117\73\121\94\123\56\89\60\92\64\89\73\84\75\86\78\85\179\133\182\140\182\148\179\157\182\168\169\132\190\132\174\140\186\140\181\145\195\145\63\143\83\143\46\136\79\136",
    {rgb(0x6e3759),rgb(0x321d43),rgb(0x131534),rgb(0xfe9271),rgb(0xffefa6),rgb(0xfffad6),rgb(0xe9b1bf),rgb(0x7fc3fd),rgb(0xffb763),rgb(0xffe6b7)},
    function(v,t)
      if v[1]>=55 and v[1]<265 and v[2]>=36 and v[2]<179 then mask(glow,v[1]-15,v[2]-15,t[9]) end
      if v[1]>=58 and v[1]<262 and v[2]>=39 and v[2]<176 then mask(disc,v[1]-12,v[2]-12,t[6]) end
      tri(v[3],v[4],v[5],v[6],v[7],v[8],t[1])
      tri(v[7],v[8],v[5],v[6],v[9],v[10],t[1])
      tri(v[7],v[8],v[9],v[10],v[11],v[12],t[1])
      tri(v[11],v[12],v[9],v[10],v[13],v[14],t[1])
      tri(v[11],v[12],v[13],v[14],v[15],v[16],t[1])
      tri(v[15],v[16],v[13],v[14],v[17],v[18],t[1])
      tri(v[15],v[16],v[17],v[18],v[19],v[20],t[1])
      tri(v[19],v[20],v[17],v[18],v[21],v[22],t[1])
      tri(v[19],v[20],v[21],v[22],v[23],v[24],t[1])
      tri(v[25],v[26],v[27],v[28],v[29],v[30],t[2])
      tri(v[25],v[26],v[31],v[32],v[33],v[34],t[3])
      tri(v[35],v[36],v[37],v[38],v[39],v[40],t[1])
      tri(v[35],v[36],v[39],v[40],v[41],v[42],t[1])
      tri(v[43],v[44],v[45],v[46],v[47],v[48],t[2])
      tri(v[49],v[50],v[51],v[52],v[41],v[42],t[3])
      tri(v[53],v[54],v[55],v[56],v[57],v[58],t[8])
      tri(v[59],v[60],v[61],v[62],v[63],v[64],t[7])
      tri(v[65],v[66],v[67],v[68],v[69],v[70],t[8])
      tri(v[71],v[72],v[73],v[74],v[75],v[76],t[7])
      clip(v[77],v[78],v[79],v[80],70,250,51,164,SOLID,t[6])
      clip(v[59],v[60],v[81],v[82],70,250,51,164,SOLID,t[10])
      clip(v[83],v[84],v[85],v[86],70,250,51,164,SOLID,t[7])
      clip(v[87],v[88],v[75],v[76],70,250,51,164,SOLID,t[10])
      clip(v[89],v[90],v[91],v[92],70,250,51,164,SOLID,t[4])
      clip(v[91],v[92],v[93],v[94],70,250,51,164,SOLID,t[4])
      clip(v[95],v[96],v[97],v[98],70,250,51,164,SOLID,t[2])
      clip(v[97],v[98],v[99],v[100],70,250,51,164,SOLID,t[2])
      clip(v[101],v[102],v[103],v[104],70,250,51,164,SOLID,t[2])
      clip(v[103],v[104],v[105],v[106],70,250,51,164,SOLID,t[2])
      if v[107]>=61 and v[107]<259 and v[108]>=45 and v[108]<170 then mask(gleam,v[107]-9,v[108]-6,t[5]) end
      if v[109]>=61 and v[109]<259 and v[110]>=45 and v[110]<170 then mask(gleam,v[109]-9,v[110]-6,t[5]) end
      if v[111]>=61 and v[111]<259 and v[112]>=45 and v[112]<170 then mask(gleam,v[111]-9,v[112]-6,t[4]) end
      if v[113]>=61 and v[113]<259 and v[114]>=45 and v[114]<170 then mask(gleam,v[113]-9,v[114]-6,t[4]) end
      if v[115]>=61 and v[115]<259 and v[116]>=45 and v[116]<170 then mask(gleam,v[115]-9,v[116]-6,t[4]) end
      clip(v[117],v[118],v[119],v[120],70,250,51,164,SOLID,t[9])
      clip(v[121],v[122],v[123],v[124],70,250,51,164,SOLID,t[9])
      clip(v[125],v[126],v[127],v[128],70,250,51,164,SOLID,t[9])
      clip(v[129],v[130],v[131],v[132],70,250,51,164,SOLID,t[1])
      clip(v[133],v[134],v[135],v[136],70,250,51,164,SOLID,t[1])
    end,110,44}
  terrain[5]={"\20\128\40\115\67\111\87\115\102\112\140\128\90\119\107\128\155\109\180\92\225\128\182\123\152\127\169\110\147\121\120\124\169\107\156\111\170\99\163\112\161\124\176\105\180\106\169\120\152\121\169\115\160\117\175\110\175\125\210\116\196\110\218\125\193\116\149\118\179\119\235\128\38\128\44\109\50\128\47\128\55\101\63\128\49\122\61\122\60\128\64\115\68\128\199\128\205\110\211\128\208\128\215\104\222\128\210\122\220\122\44\97\74\98\51\97\66\98\74\104\97\104\189\99\219\98\72\134\124\150\24\140\22\151\141\142\231\146\153\156\231\156\128\128",
    {rgb(0x753668),rgb(0x46285c),rgb(0x251948),rgb(0x130f32),rgb(0x080b23),rgb(0xf96465),rgb(0xff9b80),rgb(0xc64363),rgb(0x9e365d),rgb(0x422768),rgb(0x65326b),rgb(0xffd7b8)},
    function(v,t)
      tri(v[1],v[2],v[3],v[4],v[5],v[6],t[1])
      tri(v[1],v[2],v[5],v[6],v[7],v[8],t[1])
      tri(v[1],v[2],v[7],v[8],v[9],v[10],t[1])
      tri(v[1],v[2],v[9],v[10],v[11],v[12],t[1])
      tri(v[1],v[2],v[3],v[4],v[13],v[14],t[2])
      tri(v[1],v[2],v[13],v[14],v[11],v[12],t[2])
      tri(v[15],v[16],v[17],v[18],v[19],v[20],t[3])
      tri(v[15],v[16],v[19],v[20],v[21],v[22],t[3])
      tri(v[15],v[16],v[17],v[18],v[19],v[20],t[2])
      tri(v[15],v[16],v[19],v[20],v[23],v[24],t[2])
      tri(v[15],v[16],v[23],v[24],v[25],v[26],t[2])
      tri(v[15],v[16],v[17],v[18],v[19],v[20],t[8])
      tri(v[15],v[16],v[19],v[20],v[27],v[28],t[8])
      tri(v[15],v[16],v[27],v[28],v[29],v[30],t[8])
      tri(v[31],v[32],v[17],v[18],v[19],v[20],t[6])
      tri(v[31],v[32],v[19],v[20],v[33],v[34],t[6])
      tri(v[31],v[32],v[33],v[34],v[35],v[36],t[6])
      tri(v[19],v[20],v[37],v[38],v[39],v[40],t[7])
      tri(v[19],v[20],v[41],v[42],v[27],v[28],t[2])
      tri(v[11],v[12],v[43],v[44],v[45],v[46],t[8])
      tri(v[11],v[12],v[45],v[46],v[47],v[48],t[8])
      tri(v[49],v[50],v[45],v[46],v[51],v[52],t[6])
      tri(v[53],v[54],v[45],v[46],v[55],v[56],t[7])
      tri(v[45],v[46],v[57],v[58],v[23],v[24],t[9])
      tri(v[19],v[20],v[59],v[60],v[61],v[62],t[10])
      tri(v[45],v[46],v[63],v[64],v[65],v[66],t[10])
      clip(v[15],v[16],v[17],v[18],70,250,51,164,SOLID,t[7])
      clip(v[17],v[18],v[19],v[20],70,250,51,164,SOLID,t[7])
      clip(v[37],v[38],v[39],v[40],70,250,51,164,SOLID,t[6])
      clip(v[17],v[18],v[67],v[68],70,250,51,164,SOLID,t[6])
      clip(v[45],v[46],v[69],v[70],70,250,51,164,SOLID,t[6])
      tri(v[3],v[4],v[13],v[14],v[15],v[16],t[3])
      tri(v[3],v[4],v[15],v[16],v[1],v[2],t[3])
      tri(v[25],v[26],v[59],v[60],v[71],v[72],t[4])
      tri(v[1],v[2],v[3],v[4],v[15],v[16],t[4])
      tri(v[73],v[74],v[75],v[76],v[77],v[78],t[5])
      tri(v[79],v[80],v[81],v[82],v[83],v[84],t[5])
      tri(v[85],v[86],v[81],v[82],v[87],v[88],t[5])
      tri(v[89],v[90],v[91],v[92],v[93],v[94],t[5])
      tri(v[95],v[96],v[97],v[98],v[99],v[100],t[5])
      tri(v[101],v[102],v[103],v[104],v[105],v[106],t[5])
      tri(v[107],v[108],v[103],v[104],v[109],v[110],t[5])
      clip(v[111],v[112],v[113],v[114],70,250,51,164,SOLID,t[8])
      clip(v[115],v[116],v[117],v[118],70,250,51,164,SOLID,t[6])
      clip(v[119],v[120],v[121],v[122],70,250,51,164,SOLID,t[8])
      clip(v[123],v[124],v[125],v[126],70,250,51,164,SOLID,t[8])
      tri(v[1],v[2],v[127],v[128],v[129],v[130],t[3])
      tri(v[1],v[2],v[129],v[130],v[131],v[132],t[3])
      tri(v[1],v[2],v[129],v[130],v[133],v[134],t[4])
      tri(v[135],v[136],v[71],v[72],v[137],v[138],t[3])
      tri(v[139],v[140],v[137],v[138],v[141],v[142],t[4])
    end,108,36}
  terrain[6]={"\173\90\166\94\177\92\137\128\158\102\152\103\116\128\24\128\40\106\117\128\134\128\206\111\227\128\22\128\39\74\56\128\26\106\52\106\39\128\52\128\64\101\76\128\55\117\73\117\64\128\78\128\86\115\94\128\86\128\157\128\165\114\173\128\165\128\176\128\185\106\194\128\185\128\191\128\204\91\217\128\194\113\214\113\204\128\202\128\218\73\234\128\206\106\230\106\218\128\50\114\74\104\59\135\81\136\183\117\171\143\197\135\212\143\51\134\65\134\180\140\194\140\172\134\186\134\84\144\98\144\128\128",
    {rgb(0x163f28),rgb(0x0c2b1d),rgb(0x061a14),rgb(0x020e0b),rgb(0x957d35),rgb(0xe9df74),rgb(0xfffbab),rgb(0x66914d),rgb(0x334933),rgb(0x2a6c42)},
    function(v,t)
      if v[1]>=55 and v[1]<265 and v[2]>=36 and v[2]<179 then mask(glow,v[1]-15,v[2]-15,t[6]) end
      if v[1]>=64 and v[1]<256 and v[2]>=45 and v[2]<170 then mask(mist,v[1]-6,v[2]-6,t[7]) end
      tri(v[3],v[4],v[5],v[6],v[7],v[8],t[5])
      tri(v[9],v[10],v[11],v[12],v[13],v[14],t[8])
      tri(v[15],v[16],v[17],v[18],v[19],v[20],t[1])
      tri(v[21],v[22],v[23],v[24],v[25],v[26],t[1])
      tri(v[27],v[28],v[29],v[30],v[31],v[32],t[4])
      tri(v[33],v[34],v[29],v[30],v[35],v[36],t[4])
      clip(v[29],v[30],v[37],v[38],70,250,51,164,SOLID,t[2])
      tri(v[39],v[40],v[41],v[42],v[43],v[44],t[2])
      tri(v[45],v[46],v[41],v[42],v[47],v[48],t[2])
      clip(v[41],v[42],v[49],v[50],70,250,51,164,SOLID,t[3])
      tri(v[51],v[52],v[53],v[54],v[55],v[56],t[3])
      clip(v[53],v[54],v[57],v[58],70,250,51,164,SOLID,t[4])
      tri(v[59],v[60],v[61],v[62],v[63],v[64],t[1])
      clip(v[61],v[62],v[65],v[66],70,250,51,164,SOLID,t[2])
      tri(v[67],v[68],v[69],v[70],v[71],v[72],t[2])
      clip(v[69],v[70],v[73],v[74],70,250,51,164,SOLID,t[3])
      tri(v[75],v[76],v[77],v[78],v[79],v[80],t[2])
      tri(v[81],v[82],v[77],v[78],v[83],v[84],t[2])
      clip(v[77],v[78],v[85],v[86],70,250,51,164,SOLID,t[3])
      tri(v[87],v[88],v[89],v[90],v[91],v[92],t[3])
      tri(v[93],v[94],v[89],v[90],v[95],v[96],t[3])
      clip(v[89],v[90],v[97],v[98],70,250,51,164,SOLID,t[4])
      if v[99]>=64 and v[99]<256 and v[100]>=45 and v[100]<170 then mask(mist,v[99]-6,v[100]-6,t[6]) end
      if v[99]>=68 and v[99]<252 and v[100]>=49 and v[100]<166 then mask(pin,v[99]-2,v[100]-2,t[7]) end
      if v[101]>=64 and v[101]<256 and v[102]>=45 and v[102]<170 then mask(mist,v[101]-6,v[102]-6,t[6]) end
      if v[101]>=68 and v[101]<252 and v[102]>=49 and v[102]<166 then mask(pin,v[101]-2,v[102]-2,t[7]) end
      if v[103]>=64 and v[103]<256 and v[104]>=45 and v[104]<170 then mask(mist,v[103]-6,v[104]-6,t[6]) end
      if v[103]>=68 and v[103]<252 and v[104]>=49 and v[104]<166 then mask(pin,v[103]-2,v[104]-2,t[7]) end
      if v[105]>=64 and v[105]<256 and v[106]>=45 and v[106]<170 then mask(mist,v[105]-6,v[106]-6,t[6]) end
      if v[105]>=68 and v[105]<252 and v[106]>=49 and v[106]<166 then mask(pin,v[105]-2,v[106]-2,t[7]) end
      if v[107]>=64 and v[107]<256 and v[108]>=45 and v[108]<170 then mask(mist,v[107]-6,v[108]-6,t[6]) end
      if v[107]>=68 and v[107]<252 and v[108]>=49 and v[108]<166 then mask(pin,v[107]-2,v[108]-2,t[7]) end
      if v[109]>=64 and v[109]<256 and v[110]>=45 and v[110]<170 then mask(mist,v[109]-6,v[110]-6,t[6]) end
      if v[109]>=68 and v[109]<252 and v[110]>=49 and v[110]<166 then mask(pin,v[109]-2,v[110]-2,t[7]) end
      if v[111]>=64 and v[111]<256 and v[112]>=45 and v[112]<170 then mask(mist,v[111]-6,v[112]-6,t[6]) end
      if v[111]>=68 and v[111]<252 and v[112]>=49 and v[112]<166 then mask(pin,v[111]-2,v[112]-2,t[7]) end
      if v[113]>=64 and v[113]<256 and v[114]>=45 and v[114]<170 then mask(mist,v[113]-6,v[114]-6,t[6]) end
      if v[113]>=68 and v[113]<252 and v[114]>=49 and v[114]<166 then mask(pin,v[113]-2,v[114]-2,t[7]) end
      clip(v[115],v[116],v[117],v[118],70,250,51,164,SOLID,t[9])
      clip(v[119],v[120],v[121],v[122],70,250,51,164,SOLID,t[9])
      clip(v[123],v[124],v[125],v[126],70,250,51,164,SOLID,t[9])
      clip(v[127],v[128],v[129],v[130],70,250,51,164,SOLID,t[9])
    end,106,55}
  terrain[7]={"\35\128\86\104\130\116\171\128\136\128\164\114\223\128\30\128\73\110\143\128\21\128\66\119\107\128\176\128\231\115\231\128\166\103\206\100\192\103\21\84\57\84\57\128\33\100\50\100\50\115\33\115\40\100\40\115\45\100\45\115\34\107\50\107\22\64\66\87\93\92\75\97\33\90\31\71\32\90\73\96\76\96\76\125\73\125\26\120\83\120\83\124\26\124\37\119\82\119\57\113\82\113\60\113\60\120\67\113\67\120\80\113\80\120\59\91\59\109\59\100\78\96\78\114\78\105\175\125\201\124\64\134\66\143\201\135\175\137\199\147\180\90\128\128",
    {rgb(0x21437b),rgb(0x0b2a53),rgb(0x061638),rgb(0x100c21),rgb(0x6f2834),rgb(0xc44c31),rgb(0xff761d),rgb(0xffc959),rgb(0xfff1a5),rgb(0xf83612),rgb(0x358696),rgb(0x799fcc),rgb(0xe96476),"\13\0\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\128\128\128\128\128\128\128\0\0\0\0\0\128\128\128\255\255\255\128\128\128\0\0\0\128\128\255\255\255\255\255\255\255\128\128\0\0\128\128\255\255\255\255\255\255\255\128\128\0\0\128\255\255\255\255\255\255\255\255\255\128\0\0\128\255\255\255\255\255\255\255\255\255\128\0\0\128\255\255\255\255\255\255\255\255\255\128\0\0\128\128\255\255\255\255\255\255\255\128\128\0\0\128\128\255\255\255\255\255\255\255\128\128\0\0\0\128\128\128\255\255\255\128\128\128\0\0\0\0\0\128\128\128\128\128\128\128\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\11\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\101\149\197\149\101\0\0\0\0\0\69\130\191\252\191\130\69\0\0\0\0\54\101\149\197\149\101\54\0\0\0\0\69\130\191\252\191\130\69\0\0\0\0\54\101\149\197\149\101\54\0\0\0\0\69\130\191\252\191\130\69\0\0\0\0\0\101\149\197\149\101\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"},
    function(v,t)
      tri(v[1],v[2],v[3],v[4],v[5],v[6],t[1])
      tri(v[1],v[2],v[5],v[6],v[7],v[8],t[1])
      tri(v[9],v[10],v[11],v[12],v[13],v[14],t[1])
      tri(v[15],v[16],v[17],v[18],v[19],v[20],t[2])
      tri(v[21],v[22],v[23],v[24],v[25],v[26],t[3])
      tri(v[27],v[28],v[29],v[30],v[31],v[32],t[2])
      tri(v[33],v[34],v[35],v[36],v[37],v[38],t[13])
      tri(v[39],v[40],v[41],v[42],v[43],v[44],t[4])
      tri(v[39],v[40],v[43],v[44],v[21],v[22],t[4])
      tri(v[45],v[46],v[47],v[48],v[49],v[50],t[8])
      tri(v[45],v[46],v[49],v[50],v[51],v[52],t[8])
      clip(v[53],v[54],v[55],v[56],70,250,51,164,SOLID,t[4])
      clip(v[57],v[58],v[59],v[60],70,250,51,164,SOLID,t[4])
      clip(v[61],v[62],v[63],v[64],70,250,51,164,SOLID,t[5])
      tri(v[65],v[66],v[67],v[68],v[69],v[70],t[4])
      tri(v[65],v[66],v[69],v[70],v[71],v[72],t[4])
      tri(v[65],v[66],v[71],v[72],v[73],v[74],t[4])
      clip(v[75],v[76],v[67],v[68],70,250,51,164,SOLID,t[6])
      clip(v[67],v[68],v[69],v[70],70,250,51,164,SOLID,t[6])
      clip(v[77],v[78],v[71],v[72],70,250,51,164,SOLID,t[5])
      clip(v[71],v[72],v[69],v[70],70,250,51,164,SOLID,t[5])
      tri(v[79],v[80],v[81],v[82],v[83],v[84],t[4])
      tri(v[79],v[80],v[83],v[84],v[85],v[86],t[4])
      tri(v[87],v[88],v[89],v[90],v[91],v[92],t[4])
      tri(v[87],v[88],v[91],v[92],v[93],v[94],t[4])
      clip(v[95],v[96],v[97],v[98],70,250,51,164,SOLID,t[6])
      clip(v[99],v[100],v[101],v[102],70,250,51,164,SOLID,t[5])
      clip(v[103],v[104],v[105],v[106],70,250,51,164,SOLID,t[5])
      clip(v[107],v[108],v[109],v[110],70,250,51,164,SOLID,t[5])
      clip(v[111],v[112],v[113],v[114],70,250,51,164,SOLID,t[5])
      clip(v[115],v[116],v[117],v[118],70,250,51,164,SOLID,t[6])
      if v[119]>=64 and v[119]<256 and v[120]>=45 and v[120]<170 then mask(t[14],v[119]-6,v[120]-6,t[10]) end
      if v[119]>=65 and v[119]<255 and v[120]>=46 and v[120]<169 then mask(t[15],v[119]-5,v[120]-5,t[8]) end
      if v[119]>=68 and v[119]<252 and v[120]>=49 and v[120]<166 then mask(pin,v[119]-2,v[120]-2,t[9]) end
      clip(v[121],v[122],v[123],v[124],70,250,51,164,SOLID,t[6])
      if v[125]>=64 and v[125]<256 and v[126]>=45 and v[126]<170 then mask(t[14],v[125]-6,v[126]-6,t[10]) end
      if v[125]>=65 and v[125]<255 and v[126]>=46 and v[126]<169 then mask(t[15],v[125]-5,v[126]-5,t[8]) end
      if v[125]>=68 and v[125]<252 and v[126]>=49 and v[126]<166 then mask(pin,v[125]-2,v[126]-2,t[9]) end
      if v[127]>=63 and v[127]<257 and v[128]>=44 and v[128]<171 then mask(city,v[127]-7,v[128]-7,t[8]) end
      if v[129]>=63 and v[129]<257 and v[130]>=44 and v[130]<171 then mask(city,v[129]-7,v[130]-7,t[8]) end
      if v[131]>=61 and v[131]<259 and v[132]>=45 and v[132]<170 then mask(gleam,v[131]-9,v[132]-6,t[7]) end
      if v[133]>=61 and v[133]<259 and v[134]>=45 and v[134]<170 then mask(gleam,v[133]-9,v[134]-6,t[7]) end
      if v[135]>=61 and v[135]<259 and v[136]>=45 and v[136]<170 then mask(gleam,v[135]-9,v[136]-6,t[8]) end
      if v[137]>=61 and v[137]<259 and v[138]>=45 and v[138]<170 then mask(gleam,v[137]-9,v[138]-6,t[8]) end
      if v[139]>=61 and v[139]<259 and v[140]>=45 and v[140]<170 then mask(gleam,v[139]-9,v[140]-6,t[8]) end
      if v[127]>=68 and v[127]<252 and v[128]>=49 and v[128]<166 then mask(pin,v[127]-2,v[128]-2,t[9]) end
      if v[129]>=68 and v[129]<252 and v[130]>=49 and v[130]<166 then mask(pin,v[129]-2,v[130]-2,t[9]) end
      if v[141]>=68 and v[141]<252 and v[142]>=49 and v[142]<166 then mask(pin,v[141]-2,v[142]-2,t[12]) end
    end,107,64}
  terrain[8]={"\152\84\181\84\157\84\167\80\178\84\24\128\56\112\74\95\80\95\98\111\135\128\61\128\53\114\70\105\100\113\81\104\72\114\75\95\84\112\62\111\78\97\93\116\25\128\42\115\65\120\110\128\153\128\195\119\231\111\231\128\190\128\220\117\227\128\172\104\176\104\174\128\170\128\173\104\170\124\195\104\199\104\201\128\197\128\196\104\197\124\167\110\204\110\204\112\167\112\165\103\206\103\206\106\165\106\163\99\186\101\208\99\205\103\166\103\183\105\187\105\187\111\183\111\185\107\185\109\25\116\48\89\81\77\60\93\42\98\61\90\77\78\88\83\53\107\206\114\173\136\197\139\174\147\76\138\40\137\89\137\51\134\63\134\24\117\43\99\33\119\128\128",
    {rgb(0x165da9),rgb(0x042c4b),rgb(0x0b4687),rgb(0x5baff7),rgb(0xb9e7ff),rgb(0xffffff),rgb(0xa11230),rgb(0xff4736),rgb(0x25122f),rgb(0xe43c8d),rgb(0xffa1d1),rgb(0xffefdc),rgb(0xffa2af),rgb(0x58bdff),"\23\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\0\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\255\255\0\255\255\0\0\0\255\255\255\255\255\0\0\255\255\0\255\255\0\0\0\255\255\255\255\255\0\0\255\255\255\255\255\255\255\0\255\255\255\255\255\0\0\0\255\255\255\255\255\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\255\255\255\255\255\255\0\255\255\255\255\255\255\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\255\255\255\255\255\255\255\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\0\255\255\255\255\255\255\255\255\255\255\255\0\0\0\255\255\255\0\0\0\0\0\0\0\255\0\0\0\255\255\255\0\0\0\0\0\0\255\255\255\0\0\0\0\0\0\0\0\0\0\0\255\255\255\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0","\23\0\17\0\0\0\0\255\255\0\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\255\255\0\255\255\0\0\0\255\255\0\0\0\0\0\255\255\0\255\255\0\0\0\255\255\255\255\255\0\0\255\255\255\0\0\0\0\0\255\255\255\255\255\0\0\0\255\255\0\0\0\0\255\255\0\255\255\0\0\0\0\255\255\0\0\0\0\0\255\255\255\0\0\0\0\255\255\255\255\255\255\0\0\255\255\255\0\0\0\255\255\0\255\255\0\0\0\0\255\255\0\0\0\255\255\0\255\255\0\0\0\0\255\255\255\255\255\0\255\0\255\255\255\0\0\0\255\255\255\255\255\0\0\255\0\255\255\0\0\0\0\255\0\0\0\0\0\0\0\255\255\0\0\0\0\0\255\255\255\255\0\0\0\0\0\0\0\0\0\0\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"},
    function(v,t)
      clip(v[1],v[2],v[3],v[4],70,250,51,164,SOLID,t[6])
      tri(v[5],v[6],v[7],v[8],v[9],v[10],t[6])
      tri(v[11],v[12],v[13],v[14],v[15],v[16],t[1])
      tri(v[11],v[12],v[15],v[16],v[17],v[18],t[1])
      tri(v[11],v[12],v[17],v[18],v[19],v[20],t[1])
      tri(v[11],v[12],v[19],v[20],v[21],v[22],t[1])
      tri(v[15],v[16],v[23],v[24],v[21],v[22],t[3])
      tri(v[25],v[26],v[15],v[16],v[27],v[28],t[5])
      tri(v[15],v[16],v[17],v[18],v[29],v[30],t[6])
      tri(v[15],v[16],v[29],v[30],v[31],v[32],t[6])
      tri(v[15],v[16],v[31],v[32],v[33],v[34],t[5])
      tri(v[35],v[36],v[17],v[18],v[37],v[38],t[6])
      clip(v[35],v[36],v[39],v[40],70,250,51,164,SOLID,t[6])
      clip(v[41],v[42],v[43],v[44],70,250,51,164,SOLID,t[5])
      tri(v[45],v[46],v[47],v[48],v[49],v[50],t[2])
      tri(v[45],v[46],v[49],v[50],v[51],v[52],t[2])
      tri(v[53],v[54],v[55],v[56],v[57],v[58],t[3])
      tri(v[53],v[54],v[57],v[58],v[59],v[60],t[3])
      tri(v[61],v[62],v[63],v[64],v[65],v[66],t[2])
      tri(v[67],v[68],v[69],v[70],v[71],v[72],t[7])
      tri(v[67],v[68],v[71],v[72],v[73],v[74],t[7])
      clip(v[75],v[76],v[77],v[78],70,250,51,164,SOLID,t[8])
      tri(v[79],v[80],v[81],v[82],v[83],v[84],t[7])
      tri(v[79],v[80],v[83],v[84],v[85],v[86],t[7])
      clip(v[87],v[88],v[89],v[90],70,250,51,164,SOLID,t[8])
      tri(v[91],v[92],v[93],v[94],v[95],v[96],t[8])
      tri(v[91],v[92],v[95],v[96],v[97],v[98],t[8])
      tri(v[99],v[100],v[101],v[102],v[103],v[104],t[8])
      tri(v[99],v[100],v[103],v[104],v[105],v[106],t[8])
      tri(v[107],v[108],v[109],v[110],v[111],v[112],t[9])
      tri(v[107],v[108],v[111],v[112],v[113],v[114],t[9])
      tri(v[107],v[108],v[113],v[114],v[115],v[116],t[9])
      tri(v[117],v[118],v[119],v[120],v[121],v[122],t[9])
      tri(v[117],v[118],v[121],v[122],v[123],v[124],t[9])
      clip(v[125],v[126],v[127],v[128],70,250,51,164,SOLID,t[6])
      clip(v[129],v[130],v[131],v[132],70,250,51,164,SOLID,t[9])
      clip(v[131],v[132],v[133],v[134],70,250,51,164,SOLID,t[9])
      clip(v[131],v[132],v[135],v[136],70,250,51,164,SOLID,t[9])
      if v[137]>=59 and v[137]<261 and v[138]>=43 and v[138]<172 then mask(t[15],v[137]-11,v[138]-8,t[10]) end
      if v[137]>=59 and v[137]<261 and v[138]>=43 and v[138]<172 then mask(t[16],v[137]-11,v[138]-8,t[11]) end
      if v[139]>=59 and v[139]<261 and v[140]>=43 and v[140]<172 then mask(t[15],v[139]-11,v[140]-8,t[10]) end
      if v[139]>=59 and v[139]<261 and v[140]>=43 and v[140]<172 then mask(t[16],v[139]-11,v[140]-8,t[11]) end
      if v[141]>=59 and v[141]<261 and v[142]>=43 and v[142]<172 then mask(t[15],v[141]-11,v[142]-8,t[10]) end
      if v[141]>=59 and v[141]<261 and v[142]>=43 and v[142]<172 then mask(t[16],v[141]-11,v[142]-8,t[11]) end
      if v[143]>=68 and v[143]<252 and v[144]>=49 and v[144]<166 then mask(pin,v[143]-2,v[144]-2,t[11]) end
      if v[145]>=68 and v[145]<252 and v[146]>=49 and v[146]<166 then mask(pin,v[145]-2,v[146]-2,t[11]) end
      if v[147]>=68 and v[147]<252 and v[148]>=49 and v[148]<166 then mask(pin,v[147]-2,v[148]-2,t[11]) end
      if v[149]>=61 and v[149]<259 and v[150]>=45 and v[150]<170 then mask(gleam,v[149]-9,v[150]-6,t[13]) end
      if v[151]>=61 and v[151]<259 and v[152]>=45 and v[152]<170 then mask(gleam,v[151]-9,v[152]-6,t[13]) end
      if v[153]>=61 and v[153]<259 and v[154]>=45 and v[154]<170 then mask(gleam,v[153]-9,v[154]-6,t[13]) end
      if v[155]>=61 and v[155]<259 and v[156]>=45 and v[156]<170 then mask(gleam,v[155]-9,v[156]-6,t[4]) end
      clip(v[157],v[158],v[159],v[160],70,250,51,164,SOLID,t[14])
      clip(v[161],v[162],v[163],v[164],70,250,51,164,SOLID,t[5])
      clip(v[165],v[166],v[167],v[168],70,250,51,164,SOLID,t[9])
      clip(v[167],v[168],v[169],v[170],70,250,51,164,SOLID,t[9])
    end,104,51}
  terrain[9]={"\184\113\69\115\150\128\69\128\157\128\184\118\199\119\228\112\233\128\19\128\39\109\57\104\59\95\78\95\81\110\95\118\110\128\59\96\71\95\65\110\34\118\73\96\82\112\84\104\88\104\90\116\34\116\80\128\184\128\237\113\237\128\80\110\92\117\35\116\57\119\44\120\63\123\140\128\101\191\173\191\102\191\172\191\139\133\139\135\138\140\138\144\137\151\136\159\134\171\133\186\71\136\71\117\68\119\74\119\38\144\55\143\191\145\223\147\80\126\82\126\76\126\78\126\79\126\128\128",
    {rgb(0x923137),rgb(0x691e32),rgb(0x3f1128),rgb(0x290d20),rgb(0xe14a21),rgb(0xbc3824),rgb(0x150819),rgb(0xffa04b),rgb(0x692236),rgb(0xffd97b),rgb(0x301121),rgb(0xa73523)},
    function(v,t)
      if v[1]>=55 and v[1]<265 and v[2]>=36 and v[2]<179 then mask(glow,v[1]-15,v[2]-15,t[8]) end
      if v[1]>=58 and v[1]<262 and v[2]>=39 and v[2]<176 then mask(disc,v[1]-12,v[2]-12,t[10]) end
      tri(v[3],v[4],v[5],v[6],v[7],v[8],t[1])
      tri(v[9],v[10],v[11],v[12],v[13],v[14],t[1])
      tri(v[9],v[10],v[13],v[14],v[15],v[16],t[1])
      tri(v[9],v[10],v[15],v[16],v[17],v[18],t[1])
      tri(v[19],v[20],v[21],v[22],v[23],v[24],t[2])
      tri(v[19],v[20],v[23],v[24],v[25],v[26],t[2])
      tri(v[19],v[20],v[25],v[26],v[27],v[28],t[2])
      tri(v[19],v[20],v[27],v[28],v[29],v[30],t[2])
      tri(v[19],v[20],v[29],v[30],v[31],v[32],t[2])
      tri(v[19],v[20],v[31],v[32],v[33],v[34],t[2])
      tri(v[35],v[36],v[37],v[38],v[39],v[40],t[3])
      tri(v[35],v[36],v[39],v[40],v[41],v[42],t[3])
      tri(v[43],v[44],v[27],v[28],v[29],v[30],t[5])
      tri(v[45],v[46],v[47],v[48],v[49],v[50],t[6])
      tri(v[45],v[46],v[49],v[50],v[51],v[52],t[6])
      tri(v[19],v[20],v[53],v[54],v[55],v[56],t[3])
      tri(v[57],v[58],v[59],v[60],v[61],v[62],t[3])
      clip(v[25],v[26],v[27],v[28],70,250,51,164,SOLID,t[5])
      clip(v[27],v[28],v[63],v[64],70,250,51,164,SOLID,t[5])
      clip(v[63],v[64],v[65],v[66],70,250,51,164,SOLID,t[5])
      clip(v[67],v[68],v[69],v[70],70,250,51,164,SOLID,t[6])
      clip(v[71],v[72],v[73],v[74],70,250,51,164,SOLID,t[6])
      tri(v[75],v[76],v[77],v[78],v[79],v[80],t[7])
      clip(v[75],v[76],v[81],v[82],70,250,51,164,SOLID,t[9])
      clip(v[75],v[76],v[83],v[84],70,250,51,164,SOLID,t[12])
      clip(v[85],v[86],v[87],v[88],70,250,51,164,SOLID,t[8])
      clip(v[89],v[90],v[91],v[92],70,250,51,164,SOLID,t[8])
      clip(v[93],v[94],v[95],v[96],70,250,51,164,SOLID,t[8])
      clip(v[97],v[98],v[99],v[100],70,250,51,164,SOLID,t[8])
      clip(v[101],v[102],v[103],v[104],70,250,51,164,SOLID,t[4])
      clip(v[105],v[106],v[107],v[108],70,250,51,164,SOLID,t[4])
      clip(v[109],v[110],v[111],v[112],70,250,51,164,SOLID,t[9])
      clip(v[113],v[114],v[115],v[116],70,250,51,164,SOLID,t[9])
      clip(v[117],v[118],v[119],v[120],70,250,51,164,SOLID,t[10])
      clip(v[121],v[122],v[123],v[124],70,250,51,164,SOLID,t[8])
      if v[125]>=64 and v[125]<256 and v[126]>=45 and v[126]<170 then mask(mist,v[125]-6,v[126]-6,t[8]) end
    end,109,63}
  terrain[11]={"\46\102\85\96\92\111\124\94\149\89\70\96\153\111\159\107\181\100\213\92\222\92\169\105\207\95\187\102\168\111\172\108\207\98\204\101\217\96\163\111\177\108\201\102\155\113\165\113\206\102\220\96\21\128\56\109\71\116\82\115\100\121\123\128\85\128\113\128\39\116\47\116\64\115\67\120\70\121\89\119\43\118\55\122\69\121\100\128\135\128\161\121\182\123\204\114\232\128\199\126\231\128\179\123\191\122\200\122\197\120\161\128\195\124\219\118\235\128\189\134\189\140\183\149\189\160\176\134\195\134\182\140\202\140\177\148\191\148\42\140\67\140\61\147\79\147\128\128",
    {rgb(0x555cb3),rgb(0x303985),rgb(0x151c54),rgb(0xbbb2f6),rgb(0xf7ddff),rgb(0x25235e),rgb(0xe4a7f7),rgb(0x764eb1),rgb(0x9c71d9),rgb(0xf1b5f4),rgb(0x8474ca),rgb(0xadb7ff)},
    function(v,t)
      if v[1]>=69 and v[1]<251 and v[2]>=50 and v[2]<165 then mask(dot,v[1]-1,v[2]-1,t[12]) end
      if v[3]>=69 and v[3]<251 and v[4]>=50 and v[4]<165 then mask(dot,v[3]-1,v[4]-1,t[12]) end
      if v[5]>=69 and v[5]<251 and v[6]>=50 and v[6]<165 then mask(dot,v[5]-1,v[6]-1,t[12]) end
      if v[7]>=69 and v[7]<251 and v[8]>=50 and v[8]<165 then mask(dot,v[7]-1,v[8]-1,t[12]) end
      if v[9]>=69 and v[9]<251 and v[10]>=50 and v[10]<165 then mask(dot,v[9]-1,v[10]-1,t[12]) end
      if v[11]>=66 and v[11]<254 and v[12]>=47 and v[12]<168 then mask(spark,v[11]-4,v[12]-4,t[5]) end
      clip(v[13],v[14],v[15],v[16],70,250,51,164,SOLID,t[8])
      clip(v[15],v[16],v[17],v[18],70,250,51,164,SOLID,t[8])
      clip(v[17],v[18],v[19],v[20],70,250,51,164,SOLID,t[8])
      clip(v[19],v[20],v[21],v[22],70,250,51,164,SOLID,t[8])
      clip(v[13],v[14],v[23],v[24],70,250,51,164,SOLID,t[9])
      clip(v[23],v[24],v[25],v[26],70,250,51,164,SOLID,t[9])
      clip(v[25],v[26],v[21],v[22],70,250,51,164,SOLID,t[9])
      if v[27]>=54 and v[27]<266 and v[28]>=35 and v[28]<180 then mask("\33\0\33\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\121\179\221\247\255\247\221\179\121\48\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\89\196\255\255\255\255\255\255\255\255\255\255\255\196\89\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\48\0\0\0\0\0\0\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\0\0\0\0\113\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\113\0\0\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\0\0\0\0\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\0\0\0\0\0\89\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\89\0\0\0\0\196\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\196\0\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\121\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\121\0\0\179\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\179\0\0\221\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\221\0\0\247\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\247\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\247\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\247\0\0\221\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\221\0\0\179\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\179\0\0\121\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\121\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\0\196\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\196\0\0\0\0\89\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\89\0\0\0\0\0\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\0\0\0\0\0\0\48\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\48\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\0\0\113\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\113\0\0\0\0\0\0\0\0\0\0\0\97\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\97\0\0\0\0\0\0\0\0\0\0\0\0\0\48\188\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\188\48\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\89\196\255\255\255\255\255\255\255\255\255\255\255\196\89\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\48\121\179\221\247\255\247\221\179\121\48\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",v[27]-16,v[28]-16,t[6]) end
      if v[27]>=54 and v[27]<266 and v[28]>=35 and v[28]<180 then mask("\33\0\33\0\0\0\0\0\0\0\0\0\0\0\0\0\1\29\46\52\48\39\27\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\55\107\143\136\123\111\100\92\84\77\68\40\15\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\62\139\158\152\145\140\134\129\122\116\108\97\85\70\53\28\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\17\123\181\180\178\173\167\159\149\136\122\109\96\83\71\59\49\39\29\23\4\0\0\0\0\0\0\0\0\0\0\0\44\181\206\201\193\183\171\158\145\132\121\111\104\98\92\86\79\70\59\45\37\30\7\0\0\0\0\0\0\0\0\0\46\198\204\196\186\177\168\161\155\149\143\137\130\122\113\102\89\75\60\45\30\20\21\22\6\0\0\0\0\0\0\0\20\177\201\199\196\193\190\185\179\172\162\150\136\121\109\96\84\74\65\56\49\41\36\39\41\36\4\0\0\0\0\0\0\147\221\221\218\212\204\194\182\169\156\143\132\121\112\107\101\96\90\82\73\61\47\35\31\26\23\14\0\0\0\0\0\83\229\224\216\206\195\185\176\169\162\156\151\145\138\129\121\111\99\85\71\56\43\30\21\22\25\29\34\14\0\0\0\0\181\213\209\205\202\199\195\191\185\178\169\157\144\130\115\103\91\81\72\64\57\50\43\38\40\41\39\37\28\0\0\0\72\223\226\226\223\217\209\199\188\175\162\149\137\127\118\110\105\100\95\88\80\69\56\42\31\27\24\21\20\21\8\0\0\159\233\228\220\210\200\189\180\172\165\159\154\148\142\134\124\115\103\90\77\63\49\37\25\22\25\29\33\36\39\28\0\2\211\215\211\207\203\200\197\193\188\181\172\161\148\135\120\106\94\84\75\67\60\54\48\40\40\41\40\37\34\30\25\0\46\221\225\225\223\218\211\201\190\177\165\152\140\130\121\113\106\101\96\90\82\72\61\47\32\28\24\22\20\21\23\26\7\83\230\227\219\210\200\190\181\172\165\160\154\149\143\136\127\116\105\92\79\65\52\39\28\21\24\28\32\36\39\41\41\15\94\210\207\204\200\197\195\191\186\180\172\162\150\136\122\108\94\84\75\67\60\54\48\41\40\41\40\38\35\31\27\23\10\100\217\219\218\214\208\200\189\177\164\152\140\129\120\112\105\99\94\89\81\72\61\48\34\29\25\22\21\21\22\25\29\17\97\218\214\206\196\187\178\170\163\157\152\147\141\134\126\116\103\91\78\65\52\39\28\21\23\27\31\35\38\40\41\40\17\70\196\195\193\191\189\186\182\177\169\160\148\135\122\108\94\81\72\64\58\52\46\40\39\41\41\39\36\32\28\24\21\8\42\205\208\206\202\194\184\173\161\149\137\127\117\109\102\96\90\85\78\70\59\47\34\30\26\23\21\20\22\25\28\32\8\1\193\195\188\179\171\163\157\151\146\142\136\130\123\113\101\88\75\62\49\36\25\21\23\26\30\34\38\40\41\40\37\0\0\119\179\179\178\177\174\169\163\154\144\131\118\104\91\78\67\59\52\46\41\35\39\40\41\39\36\33\28\25\22\14\0\0\61\189\188\183\175\165\154\142\131\121\111\103\97\91\84\78\72\64\54\42\35\31\27\23\21\20\21\24\27\32\12\0\0\0\141\164\158\152\146\141\137\133\128\123\116\107\96\83\69\56\43\30\21\21\22\25\29\33\37\40\41\40\32\0\0\0\0\54\158\160\160\157\152\145\135\124\111\98\84\72\60\50\43\38\32\34\38\40\41\40\37\34\29\25\22\8\0\0\0\0\0\108\157\150\141\131\120\110\101\94\87\81\76\69\62\55\46\39\36\32\28\24\22\20\21\23\27\21\0\0\0\0\0\0\12\111\126\124\121\119\115\111\105\97\87\75\61\46\34\23\21\20\22\24\28\32\36\39\41\36\4\0\0\0\0\0\0\0\27\124\132\128\120\110\99\86\73\61\50\40\31\26\29\34\37\40\41\40\38\34\30\25\5\0\0\0\0\0\0\0\0\0\23\92\99\92\85\78\72\67\62\56\49\41\41\39\37\33\29\25\22\21\21\20\6\0\0\0\0\0\0\0\0\0\0\0\8\60\90\89\85\79\71\60\47\34\27\24\21\20\21\24\27\31\35\26\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\27\60\63\52\42\31\25\24\25\29\33\36\39\41\40\33\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\12\25\37\40\42\42\41\40\37\34\29\18\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\9\14\14\12\10\8\5\0\0\0\0\0\0\0\0\0\0\0\0\0",v[27]-16,v[28]-16,t[7]) end
      tri(v[13],v[14],v[29],v[30],v[31],v[32],t[9])
      tri(v[29],v[30],v[31],v[32],v[33],v[34],t[9])
      tri(v[29],v[30],v[33],v[34],v[35],v[36],t[9])
      tri(v[33],v[34],v[21],v[22],v[37],v[38],t[9])
      tri(v[33],v[34],v[37],v[38],v[35],v[36],t[9])
      clip(v[13],v[14],v[39],v[40],70,250,51,164,SOLID,t[5])
      clip(v[39],v[40],v[41],v[42],70,250,51,164,SOLID,t[5])
      clip(v[41],v[42],v[43],v[44],70,250,51,164,SOLID,t[5])
      clip(v[43],v[44],v[37],v[38],70,250,51,164,SOLID,t[5])
      clip(v[37],v[38],v[21],v[22],70,250,51,164,SOLID,t[5])
      clip(v[45],v[46],v[47],v[48],70,250,51,164,SOLID,t[8])
      clip(v[47],v[48],v[49],v[50],70,250,51,164,SOLID,t[8])
      clip(v[49],v[50],v[51],v[52],70,250,51,164,SOLID,t[8])
      if v[41]>=68 and v[41]<252 and v[42]>=49 and v[42]<166 then mask(pin,v[41]-2,v[42]-2,t[5]) end
      tri(v[53],v[54],v[55],v[56],v[57],v[58],t[1])
      tri(v[53],v[54],v[57],v[58],v[59],v[60],t[1])
      tri(v[53],v[54],v[59],v[60],v[61],v[62],t[1])
      tri(v[53],v[54],v[61],v[62],v[63],v[64],t[1])
      tri(v[55],v[56],v[65],v[66],v[67],v[68],t[2])
      tri(v[55],v[56],v[67],v[68],v[59],v[60],t[2])
      tri(v[55],v[56],v[59],v[60],v[57],v[58],t[2])
      tri(v[69],v[70],v[55],v[56],v[71],v[72],t[4])
      tri(v[55],v[56],v[57],v[58],v[73],v[74],t[5])
      tri(v[55],v[56],v[75],v[76],v[77],v[78],t[4])
      tri(v[57],v[58],v[59],v[60],v[79],v[80],t[4])
      tri(v[53],v[54],v[81],v[82],v[83],v[84],t[3])
      tri(v[53],v[54],v[83],v[84],v[85],v[86],t[3])
      tri(v[53],v[54],v[85],v[86],v[87],v[88],t[3])
      tri(v[89],v[90],v[91],v[92],v[93],v[94],t[1])
      tri(v[89],v[90],v[93],v[94],v[95],v[96],t[1])
      tri(v[89],v[90],v[95],v[96],v[97],v[98],t[1])
      tri(v[95],v[96],v[99],v[100],v[101],v[102],t[2])
      tri(v[103],v[104],v[95],v[96],v[105],v[106],t[4])
      tri(v[95],v[96],v[107],v[108],v[109],v[110],t[5])
      tri(v[111],v[112],v[113],v[114],v[115],v[116],t[3])
      tri(v[111],v[112],v[115],v[116],v[117],v[118],t[3])
      if v[119]>=61 and v[119]<259 and v[120]>=45 and v[120]<170 then mask(gleam,v[119]-9,v[120]-6,t[7]) end
      if v[121]>=61 and v[121]<259 and v[122]>=45 and v[122]<170 then mask(gleam,v[121]-9,v[122]-6,t[7]) end
      if v[123]>=61 and v[123]<259 and v[124]>=45 and v[124]<170 then mask(gleam,v[123]-9,v[124]-6,t[11]) end
      if v[125]>=61 and v[125]<259 and v[126]>=45 and v[126]<170 then mask(gleam,v[125]-9,v[126]-6,t[11]) end
      clip(v[127],v[128],v[129],v[130],70,250,51,164,SOLID,t[4])
      clip(v[131],v[132],v[133],v[134],70,250,51,164,SOLID,t[4])
      clip(v[135],v[136],v[137],v[138],70,250,51,164,SOLID,t[11])
      clip(v[139],v[140],v[141],v[142],70,250,51,164,SOLID,t[2])
      clip(v[143],v[144],v[145],v[146],70,250,51,164,SOLID,t[2])
    end,107,39}
  terrain[12]={"\59\108\26\128\43\114\103\128\78\128\141\110\177\128\104\122\135\116\122\128\161\109\180\86\224\128\196\113\165\117\175\106\150\122\188\101\179\114\138\124\162\116\154\122\187\99\196\106\30\128\50\117\107\128\50\119\76\128\147\128\196\115\232\128\37\129\45\106\53\129\39\120\51\120\194\129\200\113\206\129\200\129\211\94\222\129\202\115\220\115\20\133\70\138\88\142\137\133\220\132\188\137\116\132\160\138\173\142\174\145\164\149\99\162\180\145\173\149\116\163\22\96\82\84\136\70\82\94\72\97\74\94\89\94\91\97\90\108\73\108\77\110\74\97\89\97\89\104\74\104\79\97\79\104\80\98\86\98\76\94\81\106\88\106",
    {rgb(0x72afe9),rgb(0x204e9e),rgb(0x3e78c4),rgb(0x061e46),rgb(0x0a1943),rgb(0xa7d2ff),rgb(0xfffbfa),rgb(0x4171ba),rgb(0xe8132b),rgb(0x8b0a26),rgb(0xffe7bc),rgb(0x83ccff),rgb(0xffffff),rgb(0x5c95df),"\13\0\13\0\0\0\0\0\0\35\56\35\0\0\0\0\0\0\0\0\99\213\255\255\255\213\99\0\0\0\0\0\144\255\255\255\255\255\255\255\144\0\0\0\99\255\255\255\255\255\255\255\255\255\99\0\0\213\255\255\255\255\255\255\255\255\255\213\0\35\255\255\255\255\255\255\255\255\255\255\255\35\56\255\255\255\255\255\255\255\255\255\255\255\56\35\255\255\255\255\255\255\255\255\255\255\255\35\0\213\255\255\255\255\255\255\255\255\255\213\0\0\99\255\255\255\255\255\255\255\255\255\99\0\0\0\144\255\255\255\255\255\255\255\144\0\0\0\0\0\99\213\255\255\255\213\99\0\0\0\0\0\0\0\0\35\56\35\0\0\0\0\0"},
    function(v,t)
      if v[1]>=55 and v[1]<265 and v[2]>=36 and v[2]<179 then mask(glow,v[1]-15,v[2]-15,t[11]) end
      if v[1]>=64 and v[1]<256 and v[2]>=45 and v[2]<170 then mask(t[15],v[1]-6,v[2]-6,t[7]) end
      tri(v[3],v[4],v[5],v[6],v[7],v[8],t[1])
      tri(v[9],v[10],v[11],v[12],v[13],v[14],t[1])
      tri(v[15],v[16],v[11],v[12],v[17],v[18],t[6])
      tri(v[19],v[20],v[21],v[22],v[23],v[24],t[2])
      tri(v[19],v[20],v[23],v[24],v[25],v[26],t[2])
      tri(v[23],v[24],v[25],v[26],v[27],v[28],t[3])
      tri(v[19],v[20],v[21],v[22],v[23],v[24],t[6])
      tri(v[19],v[20],v[23],v[24],v[29],v[30],t[6])
      tri(v[21],v[22],v[23],v[24],v[31],v[32],t[7])
      tri(v[33],v[34],v[35],v[36],v[37],v[38],t[7])
      tri(v[39],v[40],v[41],v[42],v[43],v[44],t[3])
      clip(v[23],v[24],v[45],v[46],70,250,51,164,SOLID,t[6])
      clip(v[45],v[46],v[47],v[48],70,250,51,164,SOLID,t[6])
      tri(v[49],v[50],v[51],v[52],v[53],v[54],t[3])
      tri(v[49],v[50],v[55],v[56],v[57],v[58],t[2])
      tri(v[59],v[60],v[61],v[62],v[63],v[64],t[8])
      tri(v[65],v[66],v[67],v[68],v[69],v[70],t[4])
      tri(v[71],v[72],v[67],v[68],v[73],v[74],t[4])
      tri(v[75],v[76],v[77],v[78],v[79],v[80],t[4])
      tri(v[81],v[82],v[83],v[84],v[85],v[86],t[4])
      tri(v[87],v[88],v[83],v[84],v[89],v[90],t[4])
      tri(v[91],v[92],v[93],v[94],v[95],v[96],t[3])
      tri(v[97],v[98],v[99],v[100],v[101],v[102],t[6])
      clip(v[103],v[104],v[105],v[106],70,250,51,164,SOLID,t[14])
      clip(v[105],v[106],v[107],v[108],70,250,51,164,SOLID,t[14])
      clip(v[107],v[108],v[109],v[110],70,250,51,164,SOLID,t[14])
      clip(v[109],v[110],v[111],v[112],70,250,51,164,SOLID,t[14])
      clip(v[111],v[112],v[113],v[114],70,250,51,164,SOLID,t[14])
      clip(v[107],v[108],v[115],v[116],70,250,51,164,SOLID,t[14])
      clip(v[115],v[116],v[117],v[118],70,250,51,164,SOLID,t[14])
      clip(v[117],v[118],v[119],v[120],70,250,51,164,SOLID,t[14])
      clip(v[121],v[122],v[123],v[124],70,250,51,164,SOLID,t[5])
      clip(v[123],v[124],v[125],v[126],70,250,51,164,SOLID,t[5])
      clip(v[123],v[124],v[127],v[128],70,250,51,164,SOLID,t[5])
      tri(v[129],v[130],v[131],v[132],v[133],v[134],t[9])
      tri(v[129],v[130],v[133],v[134],v[135],v[136],t[9])
      tri(v[129],v[130],v[135],v[136],v[137],v[138],t[9])
      tri(v[129],v[130],v[137],v[138],v[139],v[140],t[9])
      tri(v[139],v[140],v[137],v[138],v[141],v[142],t[10])
      tri(v[143],v[144],v[145],v[146],v[147],v[148],t[5])
      tri(v[143],v[144],v[147],v[148],v[149],v[150],t[5])
      clip(v[151],v[152],v[153],v[154],70,250,51,164,SOLID,t[9])
      clip(v[155],v[156],v[157],v[158],70,250,51,164,SOLID,t[12])
      clip(v[159],v[160],v[133],v[134],70,250,51,164,SOLID,t[11])
      clip(v[161],v[162],v[163],v[164],70,250,51,164,SOLID,t[11])
      if v[157]>=68 and v[157]<252 and v[158]>=49 and v[158]<166 then mask(pin,v[157]-2,v[158]-2,t[13]) end
      if v[23]>=66 and v[23]<254 and v[24]>=47 and v[24]<168 then mask(spark,v[23]-4,v[24]-4,t[13]) end
    end,108,58}
  terrain[13]={"\179\111\132\128\167\120\236\128\19\128\44\109\95\121\130\128\32\128\43\96\51\128\58\128\86\118\94\128\181\128\186\120\192\120\197\128\184\128\182\121\189\108\196\121\189\126\194\128\204\100\210\100\220\128\202\128\200\101\207\88\214\101\207\106\179\128\221\117\231\128\152\141\211\133\232\134\25\133\96\141\42\137\55\98\59\89\66\85\75\85\83\92\83\103\74\112\66\112\58\105\68\112\64\98\78\97\56\98\63\101\70\98\77\101\83\98\68\118\72\118\72\121\68\121\70\112\43\115\204\118\37\134\80\139\128\128",
    {rgb(0x803350),rgb(0x471c3d),rgb(0x271531),rgb(0x130f27),rgb(0xef6239),rgb(0xffa33d),rgb(0xfff2af),rgb(0xd82638),rgb(0x8e1936),rgb(0xfed473),rgb(0xfff2c1),rgb(0x9b4c6a)},
    function(v,t)
      if v[1]>=55 and v[1]<265 and v[2]>=36 and v[2]<179 then mask(glow,v[1]-15,v[2]-15,t[6]) end
      if v[1]>=58 and v[1]<262 and v[2]>=39 and v[2]<176 then mask(disc,v[1]-12,v[2]-12,t[7]) end
      tri(v[3],v[4],v[5],v[6],v[7],v[8],t[1])
      tri(v[9],v[10],v[11],v[12],v[13],v[14],t[1])
      tri(v[9],v[10],v[13],v[14],v[15],v[16],t[1])
      tri(v[17],v[18],v[19],v[20],v[21],v[22],t[3])
      tri(v[23],v[24],v[25],v[26],v[27],v[28],t[3])
      tri(v[29],v[30],v[31],v[32],v[33],v[34],t[3])
      tri(v[29],v[30],v[33],v[34],v[35],v[36],t[3])
      tri(v[29],v[30],v[31],v[32],v[37],v[38],t[2])
      tri(v[39],v[40],v[41],v[42],v[43],v[44],t[4])
      clip(v[29],v[30],v[31],v[32],70,250,51,164,SOLID,t[5])
      clip(v[39],v[40],v[41],v[42],70,250,51,164,SOLID,t[5])
      if v[45]>=64 and v[45]<256 and v[46]>=45 and v[46]<170 then mask(mist,v[45]-6,v[46]-6,t[6]) end
      if v[45]>=68 and v[45]<252 and v[46]>=49 and v[46]<166 then mask(pin,v[45]-2,v[46]-2,t[7]) end
      tri(v[47],v[48],v[49],v[50],v[51],v[52],t[3])
      tri(v[47],v[48],v[51],v[52],v[53],v[54],t[3])
      tri(v[47],v[48],v[49],v[50],v[55],v[56],t[2])
      tri(v[57],v[58],v[59],v[60],v[61],v[62],t[4])
      clip(v[47],v[48],v[49],v[50],70,250,51,164,SOLID,t[5])
      clip(v[57],v[58],v[59],v[60],70,250,51,164,SOLID,t[5])
      if v[63]>=64 and v[63]<256 and v[64]>=45 and v[64]<170 then mask(mist,v[63]-6,v[64]-6,t[6]) end
      if v[63]>=68 and v[63]<252 and v[64]>=49 and v[64]<166 then mask(pin,v[63]-2,v[64]-2,t[7]) end
      tri(v[65],v[66],v[67],v[68],v[69],v[70],t[4])
      tri(v[71],v[72],v[73],v[74],v[75],v[76],t[2])
      tri(v[77],v[78],v[79],v[80],v[81],v[82],t[2])
      tri(v[83],v[84],v[85],v[86],v[87],v[88],t[8])
      tri(v[83],v[84],v[87],v[88],v[89],v[90],t[8])
      tri(v[83],v[84],v[89],v[90],v[91],v[92],t[8])
      tri(v[83],v[84],v[91],v[92],v[93],v[94],t[8])
      tri(v[83],v[84],v[93],v[94],v[95],v[96],t[8])
      tri(v[83],v[84],v[95],v[96],v[97],v[98],t[8])
      tri(v[83],v[84],v[97],v[98],v[99],v[100],t[8])
      tri(v[87],v[88],v[89],v[90],v[95],v[96],t[6])
      tri(v[87],v[88],v[95],v[96],v[101],v[102],t[6])
      tri(v[87],v[88],v[101],v[102],v[103],v[104],t[6])
      tri(v[89],v[90],v[91],v[92],v[93],v[94],t[5])
      tri(v[89],v[90],v[93],v[94],v[95],v[96],t[5])
      tri(v[89],v[90],v[95],v[96],v[105],v[106],t[5])
      clip(v[89],v[90],v[105],v[106],70,250,51,164,SOLID,t[7])
      clip(v[105],v[106],v[95],v[96],70,250,51,164,SOLID,t[7])
      clip(v[107],v[108],v[109],v[110],70,250,51,164,SOLID,t[9])
      clip(v[109],v[110],v[111],v[112],70,250,51,164,SOLID,t[9])
      clip(v[111],v[112],v[113],v[114],70,250,51,164,SOLID,t[9])
      clip(v[113],v[114],v[115],v[116],70,250,51,164,SOLID,t[9])
      clip(v[97],v[98],v[117],v[118],70,250,51,164,SOLID,t[3])
      clip(v[117],v[118],v[119],v[120],70,250,51,164,SOLID,t[3])
      clip(v[119],v[120],v[95],v[96],70,250,51,164,SOLID,t[3])
      tri(v[117],v[118],v[119],v[120],v[121],v[122],t[4])
      tri(v[117],v[118],v[121],v[122],v[123],v[124],t[4])
      if v[125]>=64 and v[125]<256 and v[126]>=45 and v[126]<170 then mask(mist,v[125]-6,v[126]-6,t[6]) end
      if v[125]>=69 and v[125]<251 and v[126]>=50 and v[126]<165 then mask(dot,v[125]-1,v[126]-1,t[11]) end
      if v[127]>=68 and v[127]<252 and v[128]>=49 and v[128]<166 then mask(pin,v[127]-2,v[128]-2,t[10]) end
      if v[127]>=64 and v[127]<256 and v[128]>=45 and v[128]<170 then mask(mist,v[127]-6,v[128]-6,t[6]) end
      if v[129]>=68 and v[129]<252 and v[130]>=49 and v[130]<166 then mask(pin,v[129]-2,v[130]-2,t[7]) end
      clip(v[131],v[132],v[133],v[134],70,250,51,164,SOLID,t[12])
    end,109,43}
end

-- Reuse transformed vertices shared by adjoining facets. Only numbers live in
-- the scratch array. Never cache a framebuffer or allocate masks while flying.
local mesh={}
local oldKit,oldX,oldY,oldS,oldC
local function skyline(kit,hx,hy,s,c)
  local v,a=mesh,kit[1]
  -- The display can refresh several times between attitude packets.
  if kit==oldKit and hx==oldX and hy==oldY and s==oldS and c==oldC then
    kit[3](v,kit[2])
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
  kit[3](v,kit[2])
end
-- Only skip artwork that lies outside the viewport.
local function themed(d,hx,hy,s,c,off)
  local kit=terrain[d.theme]
  if not kit or abs(off)>90*abs(s)+57*abs(c)+kit[5] then return end
  skyline(kit,hx,hy,s,c)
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
  paint(d,sr,cr,off)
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
  -- Normal distance bounds first. The 7 px margin includes the label height,
  -- clipping edge, stroke shadow, and the maximum center-to-ink displacement.
  local span=90*abs(sr)+57*abs(cr)+7
  local first=max(-9,-((span+off)//11.2))
  local last=min(9,(span-off)//11.2)
  local cut=abs(sr)>.84 and 32 or 41
  local left,up=cr*6,sr*6
  local shortX,shortY=cr*10,sr*10
  local shadow,white=C.shadow,C.text
  for i=first,last do
    if i~=0 then
      local dist=i*10*1.12
      local x,y=hx+sr*dist,hy+cr*dist
      if x>33 and x<286 and y>16 and y<199 then
        local k=abs(i)
        if k==9 or i%2==0 then
          local n=steps[k*10]
          local pole=k==9
          local reach=pole and cut+14 or k<6 and 30 or cut
          local rx,ry=cr*reach,sr*reach
          local len=pole and 32 or 20
          local ex,ey=cr*len,sr*len
          local ink=pole and C.accent or white
          for side=-1,1,2 do
            local a,b,u,v=x+left*side,y-up*side-1,x+ex*side,y-ey*side-1
            if b>=21 and b<=194 and v>=0 then
              a,b,u,v=(a+.5)//1,(b+.5)//1,(u+.5)//1,(v+.5)//1
              clip(a,b+1,u,v+1,70,250,51,164,SOLID,shadow)
              clip(a,b,u,v,70,250,51,164,SOLID,ink)
            end
            local lx,ly=(x+rx*side+.5)//1-6,(y-ry*side+.5)//1-4
            if lx>=72 and lx<=235 and ly>=52 and ly<=153 and not (ly>138 and (d.camTilt>0 or lx<112 or lx>192)) and (ly<94 or ly>113 or lx<117 or lx>191) then
              mask(n,lx,ly+1,shadow)
              mask(n,lx,ly,white)
            end
          end
        elseif y+shortY>=21 and y+shortY<=194 then
          local a,b,u,v=(x-shortX+.5)//1,(y+shortY+.5)//1,(x+shortX+.5)//1,(y-shortY+.5)//1
          clip(a,b+1,u,v+1,70,250,51,164,SOLID,shadow)
          clip(a,b,u,v,70,250,51,164,SOLID,C.ice)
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
-- SIM only. Stick reads remain live even when decorative motion is off.
local simulator
do
  local function bitmap(name,w,h)
    local b=Bitmap.open(folder..name..".png")
    if not b then return end
    local bw,bh=Bitmap.getSize(b)
    if bw==w and bh==h then return b end
  end
  local function load(name,w,h)
    if Bitmap and Bitmap.open and Bitmap.getSize and lcd.drawBitmap then
      local ok,img=pcall(bitmap,name,w,h)
      if ok then return img end
    end
  end

  local line=lcd.drawLine
  local glow="\19\0\19\0\1\2\3\5\7\9\11\13\14\15\14\13\11\9\7\5\3\2\1\2\4\6\8\12\15\19\22\24\25\24\22\19\15\12\8\6\4\2\3\6\9\13\18\24\30\34\37\39\37\34\30\24\18\13\9\6\3\5\8\13\19\27\35\44\50\55\57\55\50\44\35\27\19\13\8\5\7\12\18\27\37\49\60\70\77\79\77\70\60\49\37\27\18\12\7\9\15\24\35\49\64\79\91\100\103\100\91\79\64\49\35\24\15\9\11\19\30\44\60\79\97\113\123\127\123\113\97\79\60\44\30\19\11\13\22\34\50\70\91\113\131\143\147\143\131\113\91\70\50\34\22\13\14\24\37\55\77\100\123\143\156\161\156\143\123\100\77\55\37\24\14\15\25\39\57\79\103\127\147\161\166\161\147\127\103\79\57\39\25\15\14\24\37\55\77\100\123\143\156\161\156\143\123\100\77\55\37\24\14\13\22\34\50\70\91\113\131\143\147\143\131\113\91\70\50\34\22\13\11\19\30\44\60\79\97\113\123\127\123\113\97\79\60\44\30\19\11\9\15\24\35\49\64\79\91\100\103\100\91\79\64\49\35\24\15\9\7\12\18\27\37\49\60\70\77\79\77\70\60\49\37\27\18\12\7\5\8\13\19\27\35\44\50\55\57\55\50\44\35\27\19\13\8\5\3\6\9\13\18\24\30\34\37\39\37\34\30\24\18\13\9\6\3\2\4\6\8\12\15\19\22\24\25\24\22\19\15\12\8\6\4\2\1\2\3\5\7\9\11\13\14\15\14\13\11\9\7\5\3\2\1"
  local dot="\9\0\9\0\0\0\0\32\64\32\0\0\0\0\2\164\255\255\255\164\2\0\0\164\255\255\255\255\255\164\0\32\255\255\255\255\255\255\255\32\64\255\255\255\255\255\255\255\64\32\255\255\255\255\255\255\255\32\0\164\255\255\255\255\255\164\0\0\2\164\255\255\255\164\2\0\0\0\0\32\64\32\0\0\0"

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

  local function stickId(k)
    local item=getFieldInfo(k)
    return item and item.id or k
  end
  local function axis(k)
    return clamp((getValue(k) or 0)/1024,-1,1)
  end

  local function label(cx,k,v,c)
    local b=fmt("%+d",round(100*v))
    local x=cx-((width(k,ui)+width(b,ui)+5)//2)
    text(text(x,224,k,C.muted,ui)+5,224,b,c,ui)
  end
  local function launch()
    local chunk=loadScript(folder.."sim.lua","t")
    if chunk then return chunk(load,glow) end
  end
  local function dashboard(s,d,h,a,e,r)
    local p=C.sim
    local amber,aqua=p[1],p[5]
    if s.gauge then lcd.drawBitmap(s.gauge,0,152)
    else
      rect(0,158,320,82,C.base,3)
      for x=42,277,235 do rect(x-24,188,49,1,C.muted) rect(x,164,1,49,C.muted) end
    end
    stick(s.left,42+round(r*20),188-round(h*40-20))
    stick(s.right,277+round(a*20),188-round(e*20))
    pad(s.left,amber,p[11],d.motion)
    pad(s.right,aqua,p[12],d.motion)
    local led=p[13]
    for i=0,round(h*24)-1 do rect(112+i*4,209,3,5,led[i//3+1]) end
    local st=tostring(round(h*100))
    local x=160-(width("THR",ui)+width(st,ui)+width("%",ui)+8)//2
    x=text(x,192,"THR",C.muted,ui)
    x=text(x+6,192,st,C.text,ui)
    text(x+2,192,"%",amber,ui)
    label(51,"YAW",r,amber)
    label(160,"PITCH",e,aqua)
    label(269,"ROLL",a,aqua)
    if s.cap then lcd.drawBitmap(s.cap,0,0) else rect(0,0,320,23,C.base,2) end
    mask(icon.dawn,6,4,amber)
    mask(icon.ridge,6,4,C.pale)
    rect(33,5,32,15,p[2])
    text(39,7,"SIM",C.base,ui,8)
    text(72,7,titles[s.style+1],C.text,ui,7)
    local now=d.now
    local sec=(now-s.start)//100
    if sec~=s.sec then
      s.clock=fmt("%02d:%02d",sec//60,sec%60)
      s.sec=sec
    end
    text(192-(#s.clock*4-2),7,s.clock,C.text,ui,10)
    local c=not d.tx and C.dim or d.tx<=20 and C.red or d.tx<=45 and C.amber or C.good
    if C.charge and d.tx and d.tx<=45 then rect(293,18,20,2,c) end
    right(288,7,d.txText,c,ui)
    mask(icon.tx,294,7,c)
    if d.tx and d.tx>0 then rect(297,10,max(1,round(d.tx*.11)),4,c) end

  end
  -- A hidden vista and route charts can keep hundreds of KiB of native
  -- bitmaps alive. The route history itself remains valid across this reset.
  local function reclaim(w,d)
    d.vista,d.scene,d.sceneRetry,d.sceneTries=nil,nil,nil,nil
    local n=w.nav
    if n then n.skin,n.rep,n.nav=nil,nil,nil end
    if collectgarbage then pcall(collectgarbage,"collect") end
  end
  function simulator(w,d)
    local now=d.now
    entry(w,d,true)
    local s=w.sim
    if not s then
      s={start=now,tm=now,left={pos=0},right={pos=0},phase=0}
      w.sim=s
      s.thr,s.ail,s.ele,s.rud=stickId("thr"),stickId("ail"),stickId("ele"),stickId("rud")
      s.reclaim=true
      if loadScript then
        local ok,draw=pcall(launch)
        if ok and type(draw)=="function" then s.draw=draw end
      end
    end
    s.style=d.theme
    local h=(axis(s.thr)+1)*.5
    local a,e,r=axis(s.ail),axis(s.ele),axis(s.rud)
    local dt=now-s.tm
    if dt<0 then s.start=now end
    s.tm=now
    if not d.pickAt and s.reclaim then
      reclaim(w,d)
      s.reclaim,s.hudTries=nil,0
    end
    if not d.pickAt and (not s.gauge or not s.cap) and s.hudTries<3 then
      s.gauge=s.gauge or load("gauge",320,88)
      s.cap=s.cap or load("cap",320,34)
      s.hudTries=s.hudTries+1
    end
    if d.pickAt then
      rect(0,0,320,240,C.base)
      center(160,104,titles[s.style+1],C.accent,ui)
    elseif s.draw and not s.assetError then
      s.draw(s,d.motion,h,a,e,r,clamp(dt,0,12),C)
    end
    if not d.pickAt and (s.assetError or not s.draw) then
      -- Never animate a disconnected foreground. The input gauges stay live.
      rect(0,0,320,240,C.base)
      center(160,86,"SIM LOAD ERROR",C.amber,ui)
      center(160,108,s.assetError or "CHECK SIM.LUA",C.text,ui)
      center(160,128,"RELOAD MODEL",C.muted,ui)
    end
    dashboard(s,d,h,a,e,r)
  end
end

-- Load the optional two-page renderer on the ground, only on demand.
-- The flight state machine and all alerts keep running behind these views.
local function openPage()
  local module=loadScript(folder.."scope.lua","t")
  if module then return module(text,width,ui,big,icon,bounded,center,readVista,navlib and navlib.clockDigits,navlib and navlib.fixDigits) end
end
local function showPage(w,d,k,ev)
  if k==1 or k==2 or k==3 then w.aux=nil return end
  local a=w.aux
  if k and (not a or a.page~=k) then
    local ok,lib=true,a and a.lib
    if not lib then ok,lib=pcall(openPage) end
    if not ok or type(lib)~="table" or not lib.draw or (k==5 and (not navlib or not navlib.logLink)) then
      w.aux=nil
      d.note,d.noteUntil="CHECK SCOPE / NAV",d.now+175
      return
    end
    -- Hand off only a valid panorama. No stale telemetry from the other tool.
    local art=a and a.art or nil
    a={lib=lib,page=k,key=d.modelKey,start=d.now,map=true,art=art}
    w.aux=a
    local quiet=opt(w,"NoChime",0)
    a.mute=(quiet==1 or quiet==true)
    a.saved=k==5 and w.linkLog and w.linkLog.last~=nil
    if w.nav then w.nav.down=nil end
    for j=1,#w.pad.keys do
      local b=w.pad.keys[j]
      if b.key==k then a.switch=b end
    end
    k,ev=nil,nil
  end
  if not a then return end
  if d.helpUntil and d.now<d.helpUntil then
    a.pressed=nil
    ev=nil
  end
  if not pcall(a.lib.draw,a,w,d,C,k,ev) then
    w.aux=nil
    d.note,d.noteUntil="SCOPE ERR",d.now+175
    return
  end
  keyGuide(d,false,a)
  return true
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
  if d.pickAt then
    -- Consecutive encoder edits only load the final choice. A frame limit
    -- also handles a stopped/wrapped clock or a resumed widget.
    d.pickFrames=d.pickFrames+1
    if d.now<d.pickAt or d.now-d.pickAt>=20 or d.pickFrames>=7 then
      d.pickAt,d.pickFrames=nil,nil
      if canRest and not sim and not action and not d.helpUntil
         and not (w.nav and (w.nav.active or w.nav.summary or w.nav.map)) then
        local sec=opt(w,"TipSec",0)
        local ticks=type(sec)=="number" and sec>=1 and sec<=5 and sec*100 or 140
        d.note,d.noteUntil=titles[d.theme+1],d.now+ticks
      end
    end
  end
  C=looks[d.theme] or looks[themeOrder[1]]
  leds(w)
  if sim then simulator(w,d) return end
  entry(w,d,false)
  if w.sim then
    w.sim=nil
    if canRest and collectgarbage then pcall(collectgarbage,"collect") end
  end
  if (action==4 or action==5 or w.aux) and showPage(w,d,action,event) then return end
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
