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
-- SOLIS 2.4.4 | First light. EdgeTX 2.12, HelloRadioSky V12.
-- Optional independent Special Function: ON / RGB LED / solis / enabled, repeating.
-- Choose Lua Override for the desired SW1..SW6 OFF and ON colours.
-- Read-only telemetry. No writes to radio settings, switches or channels.

local AUX = 0        -- V12 decorative strip slot, not the GPIO status light. Set -1 to skip.
local BRIGHT = 68     -- percent, 0..100
local GAUGE = true    -- in flight the outer pairs fade first as average cell voltage falls
local CELLS = { AIR65=1, SEEKER3=4, TITANX5=6 } -- model name in caps without punctuation
local WARN, CRIT = 350, 330 -- average centivolts, visual only. Adjust to match Solis.
local LINK_LOW, LINK_BAD = 70, 40
local ORDER = {'SW1','SW2','SW3','SW4','SW5','SW6'}
-- The two triplets fan out from the speaker. Everything is clocked in 10 ms.
local min,max,floor,cos=math.min,math.max,math.floor,math.cos
local names={'RQly','FM','RxBt'}
local ids={}
local boot,lookup,last,lastMode,linked,linkAt,armAt,lostAt,cells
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
local isSim,modelAt=false,nil
local warning,warningAt
local intro,simAt,prevH,prevY,prevR,prevP,sent
local function identify(t)
  modelAt=t
  isSim,cells=false,nil
  if model and model.getInfo then
    local item=model.getInfo()
    local name=string.upper(item and item.name or '')
    isSim=name=='SIM'
    cells=CELLS[(string.gsub(name,'[^A-Z0-9]',''))]
    if type(cells)~='number' or cells<1 or cells>8 then cells=nil end
  end
end
local function init()
  boot=getTime()
  warning,warningAt=nil,nil
  last,lookup,lastMode,linked,linkAt,armAt,lostAt=nil,nil,nil,nil,nil,nil,nil
  intro,simAt,prevH,sent=true,nil,nil,nil
  identify(boot)
  auxOK=AUX>=0 and type(setRGBLedColor)=='function' and LED_STRIP_LENGTH==7 and (not BLING_LED_STRIP_LENGTH or BLING_LED_STRIP_LENGTH==1)
  active=false
end
local function find(t)
  lookup=t
  for i=1,3 do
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
local cachedFM,cachedState
local function classify(fm)
  if type(fm)~='string' then return 'unknown' end
  if fm==cachedFM then return cachedState end
  local name,suffix=decodeFM(fm)
  cachedFM=fm
  if name=='FS' then cachedState='fs'
  elseif not name then cachedState='unknown'
  elseif suffix=='!' then cachedState='blocked'
  elseif suffix=='?' then cachedState='norescue'
  elseif suffix=='*' or name=='WAIT' then cachedState='ready'
  else cachedState='arm' end
  return cachedState
end
-- Embedded use shares the widget's snapshot. Standalone SF uses CRSF sensors.
local function state(t,d)
  local up,mode,cv,low,bad
  if d then
    if d.test then
      lastMode,armAt=nil,nil
      return 'fs',t-boot
    end
    up=not d.lost
    if d.fs then mode='fs'
    elseif d.blocked or d.thrHigh then mode='blocked'
    elseif d.noRescue then mode='norescue'
    elseif not d.fmFresh or d.armed==nil then mode='unknown'
    elseif d.armed then mode='arm' else mode='ready' end
    if d.cv and d.vFresh then cv=d.cv*100 end
    low=d.low>=1 or (cv and d.batt>=1)
    bad=d.low==2 or (cv and d.batt==2)
  else
    if not lookup or t-lookup>=250 then find(t) end
    local lq=read(1)
    up=type(lq)=='number' and lq>0 and (not getRSSI or getRSSI()>0)
    if up then
      local fm,fresh=read(2)
      -- Bridge short gaps between valid FM packets, just like the widget.
      -- Never start a warning from an aged value or keep it across link loss.
      if fm and fresh~=false then
        mode=classify(fm)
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
      bad=(cv and cv<=CRIT+.001) or lq<=LINK_BAD
      low=(cv and cv<=WARN+.001) or lq<=LINK_LOW
    end
  end
  if not up then
    warning,warningAt=nil,nil
    if linked then lostAt=t end
    linked,lastMode,armAt=false,nil,nil
    if lostAt then return 'lost',t-lostAt end
    if t-boot<275 then return 'boot',t-boot end
    return 'night',t-boot-275
  end
  if not linked then linkAt=t end
  linked,lostAt=true,nil
  if mode~='arm' then armAt=nil
  elseif lastMode=='ready' or lastMode=='blocked' or lastMode=='norescue' then armAt=t end
  lastMode=mode
  if mode=='fs' then return 'fs',t-boot end
  if bad then return 'crit',t-boot end
  if low then return 'low',t-boot end
  if mode=='blocked' or mode=='norescue' then return mode,t-boot end
  if mode=='arm' then
    if armAt and t-armAt<90 then return 'ignition',t-armAt end
    return 'arm',t-boot,cv
  end
  if t-linkAt<125 then return 'link',t-linkAt end
  return mode,t-linkAt-125
end
-- Each colour is a radial shell: k=0 inner, 1 middle, 2 outer, -1 aux.
local function dusk(t,n,core)
    local a=wave(t+93*n,570)
    if core then return 120+40*a,55+28*a,147+42*a end
    if n==0 then return 72+54*a,29+20*a,144+45*a end
    if n==1 then return 46+28*a,21+24*a,132+48*a end
    return 21+19*a,19+30*a,98+36*a
end
local function paint(scene,t,k,cv)
  local core=k<0
  local n=core and 0 or k
  if scene=='boot' then
    local a=t-(core and -14 or 25*k)
    local sunrise=smooth(a/79)
    local fall=smooth((a-78)/132)
    local night=core and 1 or 1-.21*k
    local p=sunrise*(1-fall)
    local w=wave(max(0,min(160,a)),160)
    local r,g,b=72*night+170*p+10*w,29*night+109*p+24*w,144*night+42*w-74*p
    -- Match the breathing phase on the last frame, including the outer pair.
    if t<185 then return r,g,b end
    local x,y,z=dusk(t-275,n,core)
    local q=smooth((t-185)/90)
    return r+q*(x-r),g+q*(y-g),b+q*(z-b)
  elseif scene=='night' then
    return dusk(t,n,core)
  elseif scene=='link' then
    local a=t-14*n
    local p=smooth(a/40)
    local q=wave(max(0,min(90,a)),90)
    return 70*(1-p)+22*p+142*q,28+153*p+64*q,148+6*p+93*q
  elseif scene=='blocked' then
    -- Amber at the speaker. Keep the full red wave for flight warnings.
    if n==0 then return 244,135,28 end
    return 79-21*n,42-11*n,14
  elseif scene=='norescue' then
    if n==2 then return 214,128,34 end
    return 44,84,107
  elseif scene=='ready' then
    local a=wave(t-72*n,420)
    if core then return 39+16*a,225,158+26*a end
    return 28+18*a-10*n,192+44*a-19*n,144+39*n+15*a
  elseif scene=='ignition' then
    local a=t-13*n
    local w=wave(max(0,min(62,a)),62)
    local q=smooth(a/56)
    return 27+175*w,203-58*q+64*w,167+84*q+47*w
  elseif scene=='arm' then
    if core then return 38,201,255 end
    local f=1
    if GAUGE and cv and n>0 then
      f=.15+.85*smooth((cv-345-15*n)/19)
    end
    return (37-15*n)*f,(182-43*n)*f,(254-18*n)*f
  elseif scene=='low' then
    local p=wave(t-16*n,166)
    return 158+94*p,66+50*p+9*n,8+18*p
  elseif scene=='crit' then
    local p=wave(t,103)
    return 157+98*p,25+24*p,6+9*p
  elseif scene=='fs' then
    local p=wave(t-14*n,92)
    return 255,7+22*p,16+58*p
  elseif scene=='lost' then
    local p=wave(t,142)
    if core then return 251,12,34 end
    return 128+126*p,8+10*p,35+45*p
  end
  return 45,79,113 -- linked, no recognised mode
end
local function scale(v)
  return floor(.5+min(255,max(0,v*gain)))
end
-- Afterglow. SW1-3 warm, SW4-6 cool, paired across the speaker.
local function sweep(age,n,x,g,z)
  local a=age-15*n
  local mix=.16+.84*smooth((a-26)/59)
  local pulse=smooth(a/22)*(1-smooth((a-22)/46))
  local edge=1-.2*n
  return scale(x*mix+(1-mix)*(32*edge+218*pulse)),
         scale(g*mix+(1-mix)*(20*edge+155*pulse)),
         scale(z*mix+(1-mix)*(92*edge+73*pulse))
end
local function practice(t)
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
  local green=92+43*h
  -- One ice-blue colour across SW4..6. Both pitch directions have the
  -- same envelope. Fade idle breathing out as pitch takes over.
  local pitch=math.abs(p)
  local rightBase=.12+.09*breath*(1-pitch)+.24*pitch
  -- The first pulse travels from the speaker to the grips. Fold it into
  -- the actual stick field, so the destination is always the live position.
  for k=0,2 do
    local l=base+.62*max(0,1-math.abs(y+1-k))
    local q=rightBase+.64*max(0,1-math.abs(r+1-k))
    local lr,lg,lb,rr,rg,rb=255*l,green*l,119*l,57*q,173*q,255*q
    if intro then
      setCFSLedColor(ORDER[1+k],sweep(age,2-k,lr,lg,lb))
      setCFSLedColor(ORDER[4+k],sweep(age,k,rr,rg,rb))
    else
      setCFSLedColor(ORDER[1+k],scale(lr),scale(lg),scale(lb))
      setCFSLedColor(ORDER[4+k],scale(rr),scale(rg),scale(rb))
    end
  end
  if auxOK then
    local l=.42+.44*h+.1*breath
    setRGBLedColor(AUX,scale((169-84*r)*l),scale((99+42*r+36*h)*l),scale((200+47*r)*l))
  end
  applyRGBLedColors()
  return true
end

local function frame(d)
  if not applyRGBLedColors or not (rawCFS or (setRGBLedColor and LED_STRIP_LENGTH==7)) then return end
  local t=d and d.now or getTime()
  if not boot or t<boot or (last and t<last) then init() end
  if not last then boot=t end
  if last and t-last<5 then return end
  if last and t-last>100 then lastMode=nil armAt=nil end
  last=t
  if not d and (not modelAt or t-modelAt>=100) then identify(t) end
  local sim=d and d.name=='SIM' and d.lost and not d.test or (not d and isSim)
  if sim and practice(t) then
    linked,lastMode,armAt,lostAt=false,nil,nil,nil
    warning,warningAt=nil,nil
    active=true
    return
  end
  if simAt then intro=false; boot=t-275; simAt=nil end
  prevH,sent=nil,nil
  local scene,age,cv=state(t,d)
  if linked or lostAt or t-boot>=275 then intro=false end
  if auxOK then
    local r,g,b=paint(scene,age,-1,cv)
    setRGBLedColor(AUX,scale(r),scale(g),scale(b))
  end
  for k=0,2 do
    local r,g,b=paint(scene,age,k,cv)
    r,g,b=scale(r),scale(g),scale(b)
    setCFSLedColor(ORDER[3-k],r,g,b)
    setCFSLedColor(ORDER[4+k],r,g,b)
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
