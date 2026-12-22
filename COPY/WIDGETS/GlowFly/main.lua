-- Solis • GlowFly | AfterGlow Simulator 1.12 Alpha • Community for the V12 Max
-- ARCADE only. Reads sticks and switches. It never changes model settings or RF.
local root="/WIDGETS/GlowFly/"
local function part(n)
  local f,e=loadScript(root..n..".lua","t")
  if f then return f("defer") end
end
-- Preserve option order for existing EdgeTX models. New SWITCH slots start clear. The IDs
-- identify positions (including inverted and logical switches), not sources.
local options={
  {"Reset",SWITCH,0},{"Next",SWITCH,0},{"FPS",SWITCH,0},
  {"Pause",SWITCH,0},{"Prev",SWITCH,0},{"Tune",SWITCH,0},
  {"Whoop",BOOL,0},{"NoSticks",BOOL,0},{"FreeOnly",BOOL,0},
  {"Arm",SWITCH,0},{"CrashFlip",SWITCH,0},
  {"Mute",BOOL,0},{"LiteSnd",BOOL,0},{"NoLED",BOOL,0},{"Angle",SWITCH,0}
}
-- Session-only trims. Keep existing community option positions.
-- Label, state field, factory value, range, step, guidance.
local trims={
  {"POWER", "power", 100,70,130,5,"Sustained thrust above hover"},
  {"GRIP",  "grip", 100,0,160,10,"Low-speed horizontal braking"},
  {"BOOST", "boost", 10,0,20,1,"Kick on a quick throttle rise"},
  {"RATE",  "maxRate", 680,400,1000,20,"AIR roll + pitch  /  deg per sec"},
  {"CAM",   "cam", 0,0,65,5,"Tilt  /  Auto = Sport 30, Whoop 25"},
  {"FALL",  "fall", 160,0,160,10,"Higher = faster descent at low throttle"},
  {"CUT",   "cut", 100,0,160,10,"Higher = less rise after throttle cut"}
}
local function applyTrim(p,k,value)
  p[trims[k][2]]=value
  if k==5 then
    p.camCos,p.camSin=nil,nil
    if value>0 then
      p.camCos,p.camSin=math.cos(value*.01745329252),math.sin(value*.01745329252)
    end
  end
end
local function menu(w)
  local rect,text,RGB=lcd.drawFilledRectangle,lcd.drawText,lcd.RGB
  local ink,amber,mint=RGB(16,14,40),RGB(255,173,98),RGB(87,255,229)
  local pale,soft=RGB(255,243,217),RGB(176,196,237)
  rect(0,0,320,240,ink)
  text(12,6,"AFTERGLOW   /   TUNING",amber+SMLSIZE)
  text(249,6,w.p.classic and "WHOOP" or "SPORT",mint+SMLSIZE)
  for i=1,#trims do
    local opt=trims[i]
    local y=26+(i-1)*19
    local value=w.p[opt[2]]
    local active=w.tuning==i
    local fg=active and mint or soft
    if active then rect(6,y,308,18,RGB(48,36,88)) end
    text(13,y+1,opt[1],fg+SMLSIZE)
    rect(97,y+8,132,3,RGB(104,77,142))
    local k=math.floor((value-opt[4])*132/(opt[5]-opt[4])+.5)
    if k>0 then rect(97,y+8,k,3,fg) end
    rect(96+k,y+5,3,9,active and amber or pale)
    text(249,y+1,i==5 and value==0 and "AUTO" or tostring(value),pale+SMLSIZE)
  end
  text(12,164,trims[w.tuning][7],mint+SMLSIZE)
  rect(10,189,300,1,RGB(91,61,124))
  text(12,194,"TUNE  Row      PREV / NEXT  Adjust",soft+SMLSIZE)
  text(12,215,"RESET  Default     PAUSE  Done",pale+SMLSIZE)
end
local function stop(w)
  if w.motor then w.motor.stop() end
  if w.lights then w.lights.stop() end
end
-- On V12 the ten physical keys have three consecutive position IDs.
-- Protect the release edge as well as the active position (SA up vs down).
local function sameControl(x,y)
  if x==0 or y==0 then return false end
  x,y=math.abs(x),math.abs(y)
  return x==y or (x<=30 and y<=30 and (x-1)//3==(y-1)//3)
end
local function update(w,opts)
  stop(w)
  opts=opts or {}
  w.last,w.arm,w.drive,w.paused=-1,0,0,false
  w.noSticks=opts.NoSticks==1 or opts.NoSticks==true
  w.p.classic=opts.Whoop==1 or opts.Whoop==true
  if not w.p.power then
    for k=1,#trims do applyTrim(w.p,k,trims[k][3]) end
  end
  w.hasPause=(opts.Pause or 0)~=0
  w.free=opts.FreeOnly==1 or opts.FreeOnly==true
  w.armId,w.flipId,w.angleId=opts.Arm or 0,opts.CrashFlip or 0,opts.Angle or 0
  -- Air is selected whenever neither mode is active.
  w.fpsId=opts.FPS and opts.FPS~=0 and opts.FPS or nil
  w.meter,w.rate,w.worst=false,"-- FPS","-- ms"
  w.mute=opts.Mute==true or opts.Mute==1
  w.lite=opts.LiteSnd==true or opts.LiteSnd==1
  w.dark=opts.NoLED==true or opts.NoLED==1
  local map,used={},{}
  w.conflict,w.problem,w.detail=false,nil,nil
  -- Positive positions on one lever are mutually exclusive. Keep the
  -- ARM control separate. Never let an action double as a mode change.
  for i,opt in ipairs(options) do
    local name=opt[1]
    local id=opts[name] or 0
    if opt[2]==SWITCH and id~=0 then
      for _,binding in ipairs(used) do
        local other,j=binding[1],binding[2]
        if sameControl(other,id) and (i==10 or j==10 or (j<=6 and i>6)
          or other==id or other<0 or id<0) then
          w.conflict=true
          w.problem="Switch conflict"
          w.detail=options[j][1].."  /  "..name
          break
        end
      end
      if w.conflict then break end
      local key={id,i}
      used[#used+1]=key
      if i<=6 and i~=3 then map[#map+1]=key end
    end
  end
  w.keys=#map>0 and map or nil
  w.bindings=used
  if not w.conflict then
    if w.armId==0 then
      w.problem="Choose your Arm switch"
      w.detail="Select a dedicated switch position."
    elseif w.noSticks and (opts.Reset or 0)==0 then
      w.problem="Assign Reset"
      w.detail="Or turn off NoSticks for yaw reset."
    end
  end
end
-- A nil result means the radio cannot resolve this switch. Validate on
-- entry and after an edit, before sampling any launch or action edges.
local function unavailable(w)
  for _,binding in ipairs(w.bindings) do
    if getSwitchValue(binding[1])==nil then return options[binding[2]][1] end
  end
end
-- Cache only fixed gimbal IDs. Model guards and live values still run on every frame.
local function axisId(name)
  local info=getFieldInfo and getFieldInfo(name)
  if info and info.id and info.id>0 then return info.id end
  return name
end
local function create(zone,opts)
  local w={zone=zone,pad=1,p={},state=0,stage=0}
  w.th,w.ya,w.ro,w.pi=axisId("thr"),axisId("rud"),axisId("ail"),axisId("ele")
  update(w,opts)
  return w
end
-- Capture the initial state on startup and after backgrounding. Held
-- positions never cause a spurious action, even after an RF block.
local function poll(w,initial)
  local map,action=w.keys,nil
  for i=1,#map do
    local key=map[i]
    local down=getSwitchValue(key[1])
    if down and not key[3] and not initial and not action then action=key[2] end
    key[3]=down
  end
  return action
end
local function reset(w,now,manual)
  w.tuning=nil
  local a=w.city.pads[w.pad]
  w.impact.cancel(w.p)
  w.arm,w.drive,w.resume,w.localPad=0,0,false,false
  w.armHeld,w.selected=getSwitchValue(w.armId),w.flipId~=0 and getSwitchValue(w.flipId) or false
  w.angle=w.angleId~=0 and getSwitchValue(w.angleId) or false
  w.airSeen=not w.armHeld and not w.selected
  w.flipReady=false
  w.blocked,w.pauseChanged=nil,false
  -- Only the simulator Reset action may accept a switch already held.
  w.resetReady=manual and w.armHeld and not w.selected
  w.hint=w.resetReady and "HOLD THR LOW" or w.armHeld and "ARM OFF" or (w.selected and "SELECT AIR" or "HOLD THR LOW")
  w.engine.reset(w.p,a[1],a[2],a[3],a[4])
  w.p.angle=w.angle and not w.selected
  w.state,w.last,w.low,w.reset,w.score,w.tag=0,now,0,0,0,0
  w.hit,w.elapsed,w.lastGate=0,0,0
  w.paused,w.settled,w.p.support,w.waitRelease=false,false,nil,false
  w.course.reset(w)
  w.count,w.since,w.held,w.peak=0,now,0,0
  w.rate,w.worst,w.showSlow="-- FPS","-- ms",false
end
local abs,min,max=math.abs,math.min,math.max
local function axis(a)
  if a>18 then return min(1,(a-18)/1006) end
  if a< -18 then return max(-1,(a+18)/1006) end
  return 0
end
local function allowed()
  if not model or not model.getInfo or not model.getModule or not getRSSI then return false end
  local info=model.getInfo()
  if not info or info.name~="ARCADE" then return false end
  local a,b=model.getModule(0),model.getModule(1)
  return a and b and a.Type==0 and b.Type==0 and getRSSI()==0
end
local function msg(w,s)
  local z=w.zone
  lcd.drawFilledRectangle(0,0,z.w,z.h,lcd.RGB(14,13,38))
  lcd.drawText(10,10,"AFTERGLOW   /   MERIDIAN",lcd.RGB(255,175,95)+SMLSIZE)
  lcd.drawText(10,38,s,lcd.RGB(244,240,255)+SMLSIZE)
end
-- First run uses the same native EdgeTX editor as later changes.
local function setup(w,title,detail)
  local bg,card=lcd.RGB(14,13,38),lcd.RGB(35,31,63)
  local gold,mint,white=lcd.RGB(255,177,97),lcd.RGB(94,227,205),lcd.RGB(244,240,255)
  local function text(x,y,s,c) lcd.drawText(x,y,s,c+SMLSIZE) end
  lcd.drawFilledRectangle(0,0,320,240,bg)
  lcd.drawFilledRectangle(14,16,4,13,gold)
  text(25,14,"AFTERGLOW   /   SETUP",gold)
  text(265,14,"1.12",white)
  lcd.drawFilledRectangle(14,46,292,60,card)
  lcd.drawFilledRectangle(14,46,3,60,mint)
  text(25,56,title,mint)
  text(25,79,detail,white)
  text(15,124,"01   Hold wheel until outlined. Release.",white)
  text(15,148,"02   Press wheel > Widget settings",white)
  text(15,172,"03   Pick a position, confirm, then RTN.",white)
  text(15,207,"ARCADE   /   BOTH RF OFF",gold)
end
-- Enter unpowered dynamics only when the pilot drops ARM or a pause
-- interlock fires. Contacts never enter this path.
local function coast(w)
  w.state,w.hit,w.low,w.reset=3,0,0,0
  w.arm,w.drive,w.airSeen,w.flipReady=0,0,false,false
  w.resume,w.racing=w.racing or w.resume,false
  w.manual=true
  w.p.shock=nil
  w.hint="ARM OFF"
  w.waitRelease=w.yawLeft
end
-- Number of integration steps in each sweep, indexed by elapsed 10 ms
-- ticks. An ordinary 50 ms frame retains five original 10 ms substeps.
-- Slower frames use at most 26.67 ms per step and 100 ms per sweep.
local substeps={1,2,3,4,5, 3,4,4,5,5, 3,3,4,4,4, 4,4,4,4,4, 3,3,3,3}
local function counter(w,now)
  w.meter=not w.meter
  w.count,w.since,w.peak,w.rate,w.worst=0,now,0,"-- FPS","-- ms"
end
local function advance(w,now)
  local h,rd,al,el=getValue(w.th),getValue(w.ya),getValue(w.ro),getValue(w.pi)
  if h==nil or rd==nil or al==nil or el==nil then
    w.last=-1 return
  end
  w.rawH,w.rawY,w.rawR,w.rawP=h,rd,al,el
  local t=min(1,max(0,(h+1024)/2048))
  local r,e,y=axis(al),axis(el),axis(rd)
  w.thr=t
  local dt=now-w.last
  local restart=dt<0 or dt>24 or w.last<0
  if w.fpsId and (not not getSwitchValue(w.fpsId))~=w.meter then counter(w,now) end
  local key=w.keys and poll(w,restart)
  if restart then reset(w,now) return end
  local arm,flip=getSwitchValue(w.armId),w.flipId~=0 and getSwitchValue(w.flipId) or false
  local angle=w.angleId~=0 and getSwitchValue(w.angleId) or false
  if w.tuning then
    -- No ARM or Turtle transitions can queue behind the panel.
    if arm or flip or key==4 then reset(w,now) return end
    if key==6 then w.tuning=w.tuning%#trims+1
    elseif key==1 or key==2 or key==5 then
      local k=w.tuning
      local opt=trims[k]
      local v=w.p[opt[2]]
      if k==5 and v==0 then v=w.p.classic and 25 or 30 end
      if key==1 then v=opt[3] else v=v+(key==2 and opt[6] or -opt[6]) end
      applyTrim(w.p,k,min(opt[5],max(opt[4],v)))
    end
    w.last=now
    return
  end
  if key==4 and w.state<2 and w.arm==0 and not arm and not flip
    and not w.localPad and t<.05 then
    w.tuning,w.last=1,now
    return
  end
  if key then
    if key==4 then
      if w.state>=2 then
        if arm~=w.armHeld or flip~=w.selected then
          w.pauseChanged=true
        end
        w.paused=not w.paused
        w.last,w.since,w.count,w.low,w.reset=now,now,0,0,0
        if w.paused then w.frozen=now
        else w.tag=w.tag+now-w.frozen end
        return
      end
    else
      if key==6 then w.p.classic=not w.p.classic
      elseif key==2 or key==5 then w.pad=(w.pad-1+(key==2 and 1 or -1))%#w.city.pads+1 end
      reset(w,now,key==1)
      w.padLock=true
      return
    end
  end
  if w.paused then
    -- No queued ARM or mode transition on leaving the menu.
    if arm~=w.armHeld or flip~=w.selected then w.pauseChanged=true end
    w.last=now return
  end
  w.last=now
  if dt==0 then return end
  -- Count genuine refresh intervals, not the integration substeps.
  if w.meter and now~=w.since then
    w.count=w.count+1
    if dt>w.peak then w.peak=dt end
    if now-w.since>=100 then
      w.rate=math.floor(100*w.count/(now-w.since)+.5).." FPS"
      w.showSlow=w.peak>6
      w.worst=(w.peak*10).." ms"
      w.since,w.count,w.peak=now,0,0
    end
  end
  w.yawLeft=y<-.90
  if not w.yawLeft then w.waitRelease=false end
  if t<.05 then
    w.low=w.low+dt
    w.reset=w.arm==0 and not w.noSticks and w.yawLeft and not w.waitRelease and w.reset+dt or 0
    if w.reset>=100 then reset(w,now,true) return end
  else w.low,w.reset=0,0 end
  local edge=arm and not w.armHeld
  if w.resetReady then
    if not arm or flip or w.pauseChanged then
      w.resetReady=false
    elseif w.low>=15 and t<.05 and abs(r)<=.2 and abs(e)<=.2 then
      edge,w.resetReady=true,false
    else
      w.hint=(t>=.05 or w.low<15) and "HOLD THR LOW" or "STICKS"
      return
    end
  end
  local changed=flip~=w.selected
  local wasHeld=w.armHeld
  w.armHeld,w.selected,w.angle=arm,flip,angle
  local p=w.p
  -- A Turtle request is ignored while flying. Keep the last valid controller.
  -- The Angle loop only acts in integrate(), never on a falling body.
  if not flip then p.angle=angle elseif w.arm~=1 then p.angle=false end
  local ready=p.angle and "ARM ANGLE" or "ARM AIR"
  if w.pauseChanged then
    w.pauseChanged=false
    w.flipReady,w.airSeen=false,false
    if w.arm~=0 then
      if w.arm==2 then w.impact.cancel(p) else coast(w) end
      w.arm,w.drive,p.motor=0,0,0
    end
    edge=false
  end
  -- Release before changing mode. Air mode never reverses the rotors in flight.
  if w.arm==1 and not arm then
    if w.state==2 or w.localPad then
      local settled=w.state==1
      coast(w) w.settled=settled
    end
    w.arm,p.motor=0,0
  elseif w.arm==2 and (not arm or not flip) then
    w.impact.cancel(p)
    w.arm,w.drive,p.motor=0,0,0
    if not flip then w.flipReady=false end
    edge=false
  end
  if w.arm==0 then
    if not arm then
      w.blocked=nil
      if not flip then w.airSeen,w.flipReady=true,false
      elseif changed then w.flipReady=w.airSeen and not wasHeld end
    elseif changed then w.flipReady=false end
    if edge then
      if t>=.05 then w.blocked="THR HIGH"
      elseif abs(r)>.2 or abs(e)>.2 then w.blocked="STICKS"
      elseif w.state==3 and not w.settled then w.blocked="MOVING"
      elseif flip then
        if not w.flipReady or changed then w.blocked="MODE"
        elseif w.state~=3 or p.uz>0 then w.blocked="UPRIGHT"
        else w.arm=2 end
      elseif changed then w.blocked="MODE"
      elseif w.state==3 and p.uz<.75 then w.blocked="INVERTED"
      elseif w.state==0 and w.low<15 then w.blocked="WAIT"
      else
        w.arm,w.state=1,1
        w.localPad=w.settled or w.localPad
        p.motor,p.boostCmd=.09,nil
      end
    end
  end
  if w.state==3 then
    if w.resume then w.elapsed=w.elapsed+dt end
    if w.arm==2 then
      w.settled,w.drive=w.impact.flip(p,dt*.01,w.city,r,e)
    elseif not w.settled then
      w.settled=w.impact.advance(p,dt*.01,w.city)
    end
    if w.arm==2 then
      w.hint=not w.settled and "FLIPPING" or (p.uz>0 and "SELECT AIR" or "MOVE R STICK")
    elseif arm then w.hint="ARM OFF"
    elseif not w.settled then w.hint="SETTLING"
    elseif p.uz<0 then
      if w.flipId==0 then w.hint=w.noSticks and "USE RESET" or "YAW LEFT 1s"
      elseif not flip then w.hint="SELECT FLIP"
      elseif not w.flipReady then w.hint="SELECT AIR"
      else w.hint=t>=.05 and "THR LOW" or "ARM FLIP" end
    elseif flip then w.hint="SELECT AIR"
    else w.hint=t>=.05 and "THR LOW" or ready end
    return
  end
  if w.state<2 and w.arm==0 then
    w.hint=arm and "ARM OFF" or (flip and "SELECT AIR" or
      ((t>=.05 or w.low<15) and "HOLD THR LOW" or ready))
    if w.localPad then if w.resume then w.elapsed=w.elapsed+dt end return end
    if not w.fpsId and not w.noSticks and y>.92 and t<.05 then
      if w.held>=0 then
        w.held=w.held+dt
        if w.held>=80 then
          counter(w,now)
          w.held=-1
        end
      end
    else w.held=0 end
    if abs(r)<.5 then w.padLock=false end
    if not w.noSticks and t<.05 and abs(r)>.92 and not w.padLock then
      w.pad=(w.pad-1+(r>0 and 1 or -1))%#w.city.pads+1
      reset(w,now) w.padLock=true return
    end
    if w.low>=15 then w.state=1 end
    return
  elseif w.state<2 then
    w.hint="ARMED  /  THR UP"
    if t>.12 and abs(r)<.6 and abs(e)<.6 then
      w.state=2
      w.settled=false
      if w.resume then w.racing,w.resume=true,false end
      p.support=nil
    else
      if w.resume then w.elapsed=w.elapsed+dt end
      return
    end
  end
  local integrate=w.engine.integrate
  local ground=1 -- touching down at idle never teleports to the start
  -- Allow a slow display to catch up in real time up to the 240 ms
  -- pause guard. Ordinary frames keep the previous exact 10 ms steps.
  -- Longer frames use adaptive substeps and multiple short box sweeps.
  local segments=dt<=10 and 1 or (dt<=20 and 2 or 3)
  local n=substeps[dt]
  local h=dt<=5 and .01 or dt*.01/(n*segments)
  for i=1,segments do
    local x0,y0,z0=p.x,p.y,p.z
    -- A powered craft is free to lift off the face it touched last
    -- frame. Don't let a stale support keep it floating on manual cut.
    p.support=nil
    local impact=integrate(p,h,t,r,e,y,n,ground)
    local at,nx,ny,nz,b=w.city.sweep(x0,y0,z0,p.x,p.y,p.z,p.classic)
    if at then
      local x,y,z=x0+(p.x-x0)*at,y0+(p.y-y0)*at,z0+(p.z-z0)*at
      if w.impact.strike(p,x,y,z,nx,ny,nz,b) then w.hit=now end
    elseif impact==1 then
      w.impact.strike(p,p.x,p.y,.15,0,0,1,nil)
      w.hit=now
    end
    local g,f,dir=w.city.pass(x0,y0,z0,p)
    if w.racing or g==1 then
      w.course.move(w,x0,y0,z0,p,g,f,dir,w.elapsed+(i-1)*dt/segments,dt/segments)
    end
    if g and (g~=w.lastGate or now-w.tag>90) then
      w.tag,w.lastGate,w.score=now,g,w.score+1
    end
  end
  w.elapsed=w.elapsed+dt
end
local function background(w)
  if w.last>=0 then stop(w) end
  w.last=-1
end
local function refresh(w,event)
  if not allowed() then
    background(w)
    msg(w,"Use ARCADE   /   Both RF OFF   /   No link")
    return
  end
  if (w.zone.w<320 or w.zone.h<240) and event==nil then
    background(w) msg(w,"Use one full-screen zone + App mode") return
  end
  if not getSwitchValue then
    background(w) msg(w,"Switch API required") return
  end
  if w.problem then
    background(w) setup(w,w.problem,w.detail) return
  end
  if w.last<0 then
    local missing=unavailable(w)
    if missing then
      background(w) setup(w,"Switch unavailable", "Reassign  /  "..missing) return
    end
  end
  if w.stage<7 then
    local key=({"physics","city","impact","course","motor","lights","draw"})[w.stage+1]
    local mod=part(key)
    if mod then
      w[key=="physics" and "engine" or key]=mod
      if key=="impact" and w.city.prepare then w.city.prepare() end
      if key=="course" and w.city.extend then w.city.extend() end
      if key=="motor" and w.city.indexSouth then w.city.indexSouth() end
      w.stage=w.stage+1
    end
    msg(w,(mod and "Loading  /  " or "Check install  /  ")..key)
    return
  end
  local now=getTime()
  advance(w,now)
  if w.last<0 then stop(w) msg(w,"Check stick inputs") return end
  if w.tuning then menu(w) return end
  if w.arm~=0 and not w.paused and not w.pauseChanged and not w.mute then
    w.motor.run(w,now)
  else w.motor.stop() end
  if not w.dark then w.lights.run(now,w.rawH,w.rawY,w.rawR,w.rawP) end
  w.draw(w,w.paused and w.frozen or now)
end
return {name="GlowFly",options=options,create=create,update=update,background=background,refresh=refresh}
