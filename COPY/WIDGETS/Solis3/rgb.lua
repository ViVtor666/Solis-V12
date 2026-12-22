-- V12 seven slots: try free switch LEDs, otherwise respect their Lua Override.
local rawCFS=setCFSLedColor
local slots={SW1=1,SW2=2,SW3=3,SW4=4,SW5=5,SW6=6}
local function setCFSLedColor(key,r,g,b)
  local i=slots[key]
  if setRGBLedColor and i and LED_STRIP_LENGTH==7 and setRGBLedColor(i,r or 0,g or 0,b or 0) then return true end
  if rawCFS then
    if r==nil then return rawCFS(key) end
    return rawCFS(key,r,g,b)
  end
end
-- SOLIS 4.1.0 | EdgeTX 2.12, HelloRadioSky V12.
-- Optional independent Special Function: ON / RGB LED / solis / enabled, repeating.
-- Choose Lua Override for the desired SW1..SW6 OFF and ON colours.
-- Read-only telemetry. No writes to radio settings, switches or channels.

local AUX = 0        -- V12 decorative strip slot, not the GPIO status light. Set -1 to skip.
local BRIGHT = 68     -- percent, 0..100
-- Standalone Special Function only. Automatic lighting follows the widget.
-- 0 Orbit, 1 Aurora, 2 Eclipse, 3 Daybreak, 4 reserved, 5 Apex, 6 Canopy.
-- 7 Lantern, 8 Sakura, 9 Route 66, 11 Cassini, 12 Powder, 13 Cappadocia.
local THEME = 0
-- Standalone only. Match the actual arm channel, or nil to disable the veto.
-- A low output never proves disarm. The widget supplies its own ArmCH setting.
local ARM_OUTPUT = 'ch5'
local GAUGE = true    -- in flight the outer pairs fade first as average cell voltage falls
local CELLS = {} -- standalone only, e.g. { QUAD=4 }. Use uppercase model names without punctuation.
local WARN, CRIT = 350, 330 -- average centivolts, visual only. Adjust to match Solis.
local LINK_LOW, LINK_BAD = 70, 40
local ORDER = {'SW1','SW2','SW3','SW4','SW5','SW6'}
-- The two triplets fan out from the speaker. Everything is clocked in 10 ms.
local min,max,floor,cos=math.min,math.max,math.floor,math.cos
local names={'RQly','FM','RxBt',ARM_OUTPUT}
local ids={}
local boot,lookup,last,lastMode,linked,linkAt,armAt,lostAt,cells
-- Ticks are 10 ms. Only a confirmed disarm may retire a loss indication.
local HOLD,FADE,MAX_GAP,RECHECK=300,100,50,25
-- Radio sensors age independently. A last, explicit FC disarm may bridge
-- up to 5 s of missing FM. A brief RQly-only bounce is not a new session.
local FM_TAIL,BOUNCE=500,200
local disarmedAt,confirmAt,recheck,retire,owner,selected
local lastSwitch,rearm
-- Separate visual continuity from the safety latch. These values never
-- authorize a safe disconnect, change the HUD or suppress live warnings.
local lookMode,lookAt,gauge,gaugeAt,gaugeWarning
local function clearLook()
  lookMode,lookAt,gauge,gaugeAt,gaugeWarning=nil,nil,nil,nil,nil
end
local auxOK,active=false,false
local gain=min(100,max(0,BRIGHT))*.01
local function unit(a) return min(1,max(0,a)) end
local function smooth(a)
  a=unit(a)
  return a*a*(3-2*a)
end
local function wave(t,period)
  return .5-.5*cos((t%period)*6.2831853/period)
end

-- Paired gradients from the speaker to the grips. The first triplet is
-- steady in flight; the next breathes on the ground. The last two colours
-- match the virtual sticks, followed by the idle period and phase in ticks.
local palettes={
  [0]={0xACF6FF,0x28BDFF,0x1864FF,0xC6FBFF,0x42CCFF,0x2376FF,0x50A5FF,0x9DEFFF, 590,78},
  {0x93FFDE,0x18EFC5,0x0396AD,0xB0FFF0,0x43EEC2,0x00A5AD,0x43FFBF,0x77EFFF, 510,116},
  {0xfff19d,0xffe02b,0xc4a90b,0xfff3af,0xffe54b,0xb59e15,0xffe132,0xfff4b0, 630,-43},
  {0xFF8425,0x68CAFF,0x1778FF,0xFF9839,0x6ED9FF,0x247CFF,0xFF9437,0x67D4FF, 720,64},
  {0xE1C5FF,0xC180FF,0x7339EE,0xEED4FF,0xB580FF,0x713DE6,0xBA82FF,0xE2D5FF, 375,-128},
  {0xFFE6C6,0xFF9969,0xFF5934,0xFFF0DB,0xFFAC84,0xFF613C,0xFF7951,0xFFDAB3, 670,-65},
  {0xFFF0A6,0xC0E455,0x69B429,0xFFF1BB,0xD5EC6B,0x7FBE3B,0xB0E660,0xFFF3AD, 740,94},
  {0xFFA565,0x29D6CF,0x127DCE,0xFF662B,0x39DFCE,0x0876BC,0xFF955C,0x56E3DF, 615,81},
  {0xFFD6E8,0xFE86BB,0x5EC6FF,0xFFCEE6,0xFF74A9,0x58BFFF,0xFF9DCB,0x89DCFF, 792,-93},
  {0xFFDF88,0xFF8D37,0xD14B52,0xFFD767,0xFF792D,0xB23562,0xFF9951,0xFFDF88, 709,91},
  [11]={0xEAD2FF,0xA06CFF,0x5667F6,0xEEDAFF,0xB17AFF,0x6094FF,0xC293FF,0x97BEFF, 885,-96},
  [12]={0xFF8846,0x8FEAFF,0x246BFF,0xFF9B52,0x91F7FF,0x2088FF,0xFF944C,0x86EAFF, 610,68},
  [13]={0xFFE1A0,0xFF954B,0xBB447D,0xFFE9AC,0xFFA756,0xDB5889,0xFFAF66,0xF592BF, 810,-84}
}
local function colour(hex,f)
  return (hex//65536)*f,((hex//256)%256)*f,(hex%256)*f
end
local isSim,modelAt=false,nil
local warning,warningAt
local intro,simAt,prevH,prevY,prevR,prevP,sent
local function identify(t)
  modelAt=t
  isSim,cells,selected=false,nil,nil
  if model and model.getInfo then
    local item=model.getInfo()
    local name=string.upper(item and item.name or '')
    selected=item and item.filename or name
    isSim=name=='SIM'
    cells=CELLS[(string.gsub(name,'[^A-Z0-9]',''))]
    if type(cells)~='number' or cells<1 or cells>8 then cells=nil end
  end
end
local function init()
  boot=getTime()
  clearLook()
  disarmedAt,confirmAt,recheck,retire,owner=nil,nil,nil,nil,nil
  lastSwitch,rearm=nil,nil
  warning,warningAt=nil,nil
  last,lookup,lastMode,linked,linkAt,armAt,lostAt=nil,nil,nil,nil,nil,nil,nil
  intro,simAt,prevH,sent=true,nil,nil,nil
  identify(boot)
  auxOK=AUX>=0 and type(setRGBLedColor)=='function' and LED_STRIP_LENGTH==7 and (not BLING_LED_STRIP_LENGTH or BLING_LED_STRIP_LENGTH==1)
  active=false
end
local function find(t)
  lookup=t
  for i=1,#names do
    local f=getFieldInfo(names[i])
    ids[i]=f and f.id
  end
end
local function read(i)
  local id=ids[i]
  if id and id>0 then
    if getSourceValue then
      local v,valid,fresh=getSourceValue(id)
      if valid~=false and (i~=3 or fresh~=false) then return v,fresh end
    else return getValue(id) end
  end
  return nil
end
-- Same recognized Betaflight tokens as the dashboard. Standalone mode
-- reads only FM, without the widget's optional transmitter-stick hint.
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
local cachedFM,cachedState,cachedDisarmed
local function classify(fm)
  if type(fm)~='string' then return 'unknown' end
  if fm==cachedFM then return cachedState,cachedDisarmed end
  local name,suffix=decodeFM(fm)
  cachedFM=fm
  -- Betaflight emits *, ! or ? on disarmed frames. Bare WAIT can keep
  -- its connected animation, but supplies no proof of a safe switch-off.
  cachedDisarmed=name~=nil and name~='FS' and suffix~=''
  if name=='FS' then cachedState='fs'
  elseif not name then cachedState='unknown'
  elseif suffix=='!' then cachedState='blocked'
  elseif suffix=='?' then cachedState='norescue'
  elseif suffix=='*' or name=='WAIT' then cachedState='ready'
  else cachedState='arm' end
  return cachedState,cachedDisarmed
end
-- Embedded use shares the widget's snapshot. Standalone SF uses CRSF sensors.
local function state(t,d)
  local up,mode,cv,low,bad,disarmed,gap,request,voltageWarning
  if d then
    if d.test then
      clearLook()
      lastMode,armAt,disarmedAt,confirmAt=nil,nil,nil,nil
      retire=false
      lastSwitch,rearm=nil,nil
      return 'fs',t-boot
    end
    up=not d.lost
    gap=d.fmGap or not d.fmFresh
    request=d.txArmOn
    -- Connected warning colours and disconnect eligibility are independent.
    disarmed=d.fmFresh and d.armed==false and not d.fs and
      (d.fmDisarmed or (d.fmDisarmed==nil and d.mode~='WAIT'))
    if d.fs then mode='fs'
    elseif d.blocked or d.thrHigh then mode='blocked'
    elseif d.noRescue then mode='norescue'
    elseif not d.fmFresh or d.armed==nil then mode='unknown'
    elseif d.armed then mode='arm' else mode='ready' end
    if d.cv and d.vFresh then cv,voltageWarning=d.cv*100,d.batt end
    low,bad=d.low>=1,d.low==2
  else
    if not lookup or t-lookup>=250 then find(t) end
    local lq=read(1)
    local sw=ids[4] and getValue(ids[4])
    request=type(sw)=='number' and sw>0
    up=type(lq)=='number' and lq>0 and (not getRSSI or getRSSI()>0)
    if up then
      local fm,fresh=read(2)
      gap=fm==nil or fresh==false or fm==0 or fm==''
      -- Bridge short gaps between valid FM packets, just like the widget.
      -- Never start a warning from an aged value or keep it across link loss.
      if not gap then
        mode,disarmed=classify(fm)
        if mode=='fs' or mode=='blocked' or mode=='norescue' then
          warning,warningAt=mode,t
        else warning,warningAt=nil,nil end
      elseif fm and warningAt and t>=warningAt and t-warningAt<=90 then
        mode=warning
      else
        warning,warningAt=nil,nil
        mode='unknown'
      end
      local v=read(3)
      if cells and type(v)=='number' and v>0 and v<=4.55*cells then cv=v*100/cells end
      if cv then voltageWarning=cv<=CRIT+.001 and 2 or cv<=WARN+.001 and 1 or 0 end
      bad,low=lq<=LINK_BAD,lq<=LINK_LOW
    end
  end
  -- Only a new low-to-high transition after a confirmed disarm can veto
  -- it. Some models assign an unrelated, always-high output to Ch5.
  -- Once raised, the request stays latched until the switch drops. Then
  -- a separate fresh FC confirmation is still required to allow recovery.
  if not request then
    rearm=nil
  elseif lastSwitch==false and (disarmedAt or (lostAt and retire and t-lostAt<=BOUNCE)) then
    rearm=true
  end
  lastSwitch=request
  -- Keep the original loss time through a short RQly/RSSI rebound without
  -- an FM packet. A later live session must establish its own disarm.
  if up and gap and lostAt and t-lostAt<=BOUNCE and mode~='fs' then
    if rearm then retire=false end
    up=false
  end
  if not up then
    warning,warningAt=nil,nil
    if linked then
      clearLook()
      lostAt=t
      retire=disarmedAt~=nil and t-disarmedAt<=FM_TAIL and not recheck and not rearm
          and not (d and (d.fs or d.armed))
      disarmedAt,confirmAt=nil,nil
    end
    linked,lastMode,armAt=false,nil,nil
    if lostAt then
      local age=t-lostAt
      if retire and age>=HOLD then
        if age>=HOLD+FADE then return 'night',age-HOLD end
        return 'fade',age
      end
      return 'lost',age
    end
    if t-boot<275 then return 'boot',t-boot end
    return 'night',t-boot-275
  end
  if not linked then
    linkAt=t
    -- One transient reconnect must not downgrade an unresolved flight loss.
    recheck=lostAt~=nil and not retire
  end
  linked,lostAt,retire=true,nil,nil
  if rearm or mode=='fs' or mode=='arm' then
    disarmedAt,confirmAt=nil,nil
    if mode=='fs' then recheck=true end
  elseif disarmed then
    if recheck then
      if not disarmedAt or t-disarmedAt>MAX_GAP then confirmAt=t end
      if t-confirmAt>=RECHECK then recheck=false end
    end
    disarmedAt=t
  elseif gap then
    -- Never refresh the timestamp from a stale value. Drop incomplete
    -- re-confirmation after a hazardous loss or failsafe.
    if recheck or (disarmedAt and t-disarmedAt>FM_TAIL) then
      disarmedAt,confirmAt=nil,nil
    end
  else
    -- A live but unrecognised token or an unmarked WAIT is inconclusive.
    disarmedAt,confirmAt=nil,nil
  end
  -- FM is sent less frequently than link statistics. Preserve the visual
  -- scene between packets without replaying ignition or changing telemetry.
  -- Only real confirmations can extend the presentation window.
  if not gap then
    lookMode,lookAt=mode,t
  elseif mode=='unknown' and lookAt and t-lookAt<=FM_TAIL then
    mode=lookMode
  end
  -- Fresh voltages always drive the warning priority directly. Smooth just
  -- the decorative brightness and never jump to full power on missing RxBt.
  if cv then
    local dt=gaugeAt and t-gaugeAt
    if gauge and dt and dt>=0 and dt<FM_TAIL and mode=='arm' and lastMode=='arm' then
      gauge=gauge+(cv-gauge)*dt/(dt+28)
    else gauge=cv end
    gaugeAt,gaugeWarning=t,voltageWarning
  elseif gaugeAt and t-gaugeAt>FM_TAIL then
    gauge,gaugeAt,gaugeWarning=nil,nil,nil
  end
  cv=gauge
  if mode~='arm' then armAt=nil
  elseif lastMode=='ready' or lastMode=='blocked' or lastMode=='norescue' then armAt=t end
  lastMode=mode
  if mode=='fs' then return 'fs',t-boot end
  if bad or gaugeWarning==2 then return 'crit',t-boot end
  if low or gaugeWarning==1 then return 'low',t-boot end
  if mode=='blocked' or mode=='norescue' then return mode,t-boot end
  if mode=='arm' then
    if armAt and t-armAt<90 then return 'ignition',t-armAt,cv end
    return 'arm',t-boot,cv
  end
  if t-linkAt<125 then return 'link',t-linkAt end
  return mode,t-linkAt-125
end
-- Each colour is a radial shell: k=0 inner, 1 middle, 2 outer, -1 aux.
-- Decorative motion only on the ground. The launch wave settles to a
-- steady voltage gauge. All warnings bypass the palette completely.
local function normal(p,scene,t,k,n,cv)
  if scene=='arm' or scene=='ignition' then
    local f=1
    if GAUGE and cv and n>0 then f=.15+.85*smooth((cv-345-15*n)/19) end
    -- Eclipse is steady from the first armed frame. The other colourways
    -- ease between their own pigments, without any white ignition pulse.
    if scene=='arm' or p==palettes[2] then return colour(p[n+1],f) end
    local age=t-13*n
    local q=smooth(age/56)
    local a,b,c=colour(p[n+4],.83*(1-q))
    local x,y,z=colour(p[n+1],q*f)
    return a+x,b+y,c+z
  end
  local offline=scene=='boot' or scene=='night'
  local waveStart=scene=='boot' or scene=='link'
  local len=offline and 275 or 125
  local t0=waveStart and t-len or t
  local glow=wave(t0-k*p[10],p[9])
  if p==palettes[4] then
    local peak=glow*glow*glow
    glow=peak*peak
  end
  local f=offline and .22+.39*glow or .72+.26*glow
  local white=0
  if waveStart then
    local a=t*(125/len)-14*k
    local flash=wave(max(0,min(76,a)),76)
    f=f*(.35+.65*smooth(a/76))+.52*flash
    white=38*flash
  end
  local r,g,b=colour(p[n+4],f)
  return r+white,g+white,b+white
end
local function paint(scene,t,k,cv,palette)
  local core=k<0
  local n=core and 0 or k
  if scene=='night' or scene=='boot' or scene=='ready' or
     scene=='link' or scene=='ignition' or scene=='arm' then
    return normal(palette,scene,t,k,n,cv)
  end
  if scene=='blocked' then
    -- Amber at the speaker. Keep the full red wave for flight warnings.
    if n==0 then return 244,135,28 end
    return 79-21*n,42-11*n,14
  elseif scene=='norescue' then
    if n==2 then return 214,128,34 end
    if palette==palettes[2] or palette==palettes[0] or palette==palettes[5] or palette==palettes[6] then
      return colour(palette[n+1],.33)
    end
    return 44,84,107
  elseif scene=='low' then
    local p=wave(t-16*n,166)
    return 158+94*p,66+50*p+9*n,8+18*p
  elseif scene=='crit' then
    local p=wave(t,103)
    return 157+98*p,25+24*p,6+9*p
  elseif scene=='fs' then
    local p=wave(t-14*n,92)
    return 255,7+22*p,16+58*p
  elseif scene=='lost' or scene=='fade' then
    local p=wave(t,142)
    local r,g,b=128+126*p,8+10*p,35+45*p
    if core then r,g,b=251,12,34 end
    if scene=='lost' then return r,g,b end
    -- Crossfade into the running theme, preserving its phase on exit.
    local age=t-HOLD
    local x,y,z=normal(palette,'night',age,k,n)
    local q=smooth(age/FADE)
    return r+q*(x-r),g+q*(y-g),b+q*(z-b)
  end
  -- Missing or unrecognized FM has its own dim, steady theme fallback.
  return colour(palette[n+1],.50)
end
local function scale(v)
  return floor(.5+min(255,max(0,v*gain)))
end
-- SIM entry. Left stick on SW1-3 and right stick on SW4-6.
local function sweep(age,n,x,g,z,accent)
  local a=age-15*n
  local mix=.16+.84*smooth((a-26)/59)
  local pulse=smooth(a/22)*(1-smooth((a-22)/46))
  local edge=1-.2*n
  local red,green,blue=colour(accent,.23*edge+.78*pulse)
  local white=28*pulse
  return scale(x*mix+(1-mix)*(red+white)),
         scale(g*mix+(1-mix)*(green+white)),
         scale(z*mix+(1-mix)*(blue+white))
end
local function practice(t,palette)
  if not model.getModule or (getRSSI and getRSSI()>0) then return false end
  local a,b=model.getModule(0),model.getModule(1)
  if not a or not b or a.Type~=0 or b.Type~=0 then return false end
  -- First visible frame owns the sweep. Time spent on the splash is excluded.
  -- No cut to an unrelated palette while the sticks initialize.
  local h,y,r,p=getValue('thr'),getValue('rud'),getValue('ail'),getValue('ele')
  if type(h)~='number' or type(y)~='number' or type(r)~='number' or type(p)~='number' then return true end
  if not simAt then simAt=t end
  local age=t-simAt
  local abs=math.abs
  local moving=not prevH or abs(h-prevH)>=8 or abs(y-prevY)>=8 or abs(r-prevR)>=8 or abs(p-prevP)>=8
  if intro and age>=115 then intro=false; sent=nil end
  if not intro and not moving and sent and t-sent<10 then return true end
  if moving then prevH,prevY,prevR,prevP=h,y,r,p end
  sent=t
  h=unit((prevH+1024)/2048)
  y=unit((prevY+1024)/2048)*2-1
  r=unit((prevR+1024)/2048)*2-1
  p=unit((prevP+1024)/2048)*2-1
  -- Front view SW1 -> SW2 -> SW3. One shared hue and breathing envelope.
  -- Throttle lifts all three without clipping the moving yaw highlight.
  local breath=wave(t,170)
  local base=.08+.06*breath+.24*h
  -- One theme color across SW4..6. Both pitch directions have the
  -- same envelope. Fade idle breathing out as pitch takes over.
  local pitch=math.abs(p)
  local rightBase=.12+.09*breath*(1-pitch)+.24*pitch
  -- The first pulse travels from the speaker to the grips. Fold it into
  -- the actual stick field, so the destination is always the live position.
  for k=0,2 do
    local l=base+.62*max(0,1-math.abs(y+1-k))
    local q=rightBase+.64*max(0,1-math.abs(r+1-k))
    local lr,lg,lb=colour(palette[7],l)
    local rr,rg,rb=colour(palette[8],q)
    if intro then
      setCFSLedColor(ORDER[1+k],sweep(age,2-k,lr,lg,lb,palette[7]))
      setCFSLedColor(ORDER[4+k],sweep(age,k,rr,rg,rb,palette[8]))
    else
      setCFSLedColor(ORDER[1+k],scale(lr),scale(lg),scale(lb))
      setCFSLedColor(ORDER[4+k],scale(rr),scale(rg),scale(rb))
    end
  end
  if auxOK then
    local l=.42+.44*h+.1*breath
    local a,b,c=colour(palette[7],l*(1-r)*.5)
    local x,y,z=colour(palette[8],l*(1+r)*.5)
    setRGBLedColor(AUX,scale(a+x),scale(b+y),scale(c+z))
  end
  applyRGBLedColors()
  return true
end

local function frame(d)
  if not applyRGBLedColors or not (rawCFS or (setRGBLedColor and LED_STRIP_LENGTH==7)) then return end
  local t=d and d.now or getTime()
  if not boot or t<boot or (last and t<last) then init() end
  if not d and (not modelAt or t-modelAt>=100) then identify(t) end
  local key=d and (d.modelKey or d.name) or selected
  if not (d and d.test) and key~=owner then
    if owner then init() end
    owner=key
  end
  if not last then boot=t end
  if last and t-last<5 and (not d or d.lost~=linked) then
    -- Throttle LED writes, but never skip the last connected FM sample.
    if linked and (d or not isSim) then state(t,d) end
    return
  end
  if last and t-last>100 then lastMode=nil armAt=nil end
  last=t
  -- Keep a valid palette through cold start and malformed standalone settings.
  local palette=palettes[d and (d.theme or 0) or THEME] or palettes[0]
  local sim=d and d.name=='SIM' and d.lost and not d.test or (not d and isSim)
  if sim and practice(t,palette) then
    clearLook()
    linked,lastMode,armAt,lostAt=false,nil,nil,nil
    disarmedAt,confirmAt,recheck,retire=nil,nil,nil,nil
    lastSwitch,rearm=nil,nil
    warning,warningAt=nil,nil
    active=true
    return
  end
  if simAt then intro=false; boot=t-275; simAt=nil end
  prevH,sent=nil,nil
  local scene,age,cv=state(t,d)
  if linked or lostAt or t-boot>=275 then intro=false end
  if auxOK then
    local r,g,b=paint(scene,age,-1,cv,palette)
    setRGBLedColor(AUX,scale(r),scale(g),scale(b))
  end
  local flash=d and d.keyFlash
  if flash and (scene=="night" or scene=="boot" or scene=="ready") then
    local dt=t-d.keyAt
    if dt<0 or dt>32 then flash=nil end
  else flash=nil end
  for k=0,2 do
    local r,g,b=paint(scene,age,k,cv,palette)
    local a,b1,c=scale(r),scale(g),scale(b)
    local l,h=3-k,4+k
    if flash==l or flash==h then
      -- A single short lift in the existing theme. Alerts, flight and the
      -- logo are never modified, and no second LED writer is created.
      local f=1.0+1.1*(1-(t-d.keyAt)/32)
      local x,y,z=scale(r*f),scale(g*f),scale(b*f)
      if flash==l then
        setCFSLedColor(ORDER[l],x,y,z)
        setCFSLedColor(ORDER[h],a,b1,c)
      else
        setCFSLedColor(ORDER[l],a,b1,c)
        setCFSLedColor(ORDER[h],x,y,z)
      end
    else
      setCFSLedColor(ORDER[l],a,b1,c)
      setCFSLedColor(ORDER[h],a,b1,c)
    end
  end
  applyRGBLedColors()
  active=true
end
local function background()
  if active then
    for i=1,6 do setCFSLedColor(ORDER[i]) end
    if auxOK then setRGBLedColor(AUX,0,0,0) end
    applyRGBLedColors()
    active=false
    sent,prevH=nil,nil
  end
end
local function run() frame(nil) end
return {init=init,run=run,frame=frame,background=background}
