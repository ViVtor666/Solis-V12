-- AfterGlow Arcade 2.5 Alpha | EdgeTX 2.12 | V12 Max Personal
-- ARCADE only. Each title is created on demand. Never changes the model or RF.
local root="/WIDGETS/GlowArc/"
local options={
 {"ActionA",SWITCH,15},{"ActionB",SWITCH,18},{"ActionC",SWITCH,21},
 {"Pause",SWITCH,24},{"Back",SWITCH,27},{"Start",SWITCH,30},
 {"Mute",BOOL,0},{"NoLED",BOOL,0},{"NoSave",BOOL,0},{"InvPitch",BOOL,0},
 -- Append only. Existing 2.1 widgets retain their first ten option slots.
 {"SkyBrake",SWITCH,3},{"SkyBoost",SWITCH,12},{"SkyTrack",SWITCH,4}
}
local titles={
 {"blade","BLADE CIRCUIT",89,242,242,"REDLINE   /   15 RACES",
   {{"GRAND PRIX","Three races, 3 laps each. Win the cup."},{"TIME TRIAL","Solo. Beat your splits on all 3 tracks."},{"OVERDRIVE","Survive the gates. Time gets tighter."},
    {"REDLINE","15-race campaign"}},
   {{"VECTOR","Balanced grip and hull"},{"COMET","Top speed, wider line"},{"VIPER","Tight turns, light hull"}},
   "Roll steer    THR speed    Pull brake","1 Carve     2 Boost      3 Pulse"},
 {"drift","NEON DRIFT",255,93,157,"NIGHT SHIFT   /   15 RACES",
   {{"TOUR","6 races x 3 laps. Draft to build nitro."},{"RUSH","Drift through pink zones to add time."},{"ATTACK","Low THR   1/2 Track   3 Reverse"},
    {"NIGHT SHIFT","15-race campaign"}},
   {{"SPORT","All-round grip"},{"SPRINT","High top speed"},{"SLIDE","Drift specialist"}},
   "Roll steer    THR speed    Pull brake","1 Slide     2 Nitro      3 Ghost"},
 {"dog","SKY LANCE",126,211,255,"DEAD AIR    /    15 OPERATIONS",
   {{"CAMPAIGN","Dead Air    /    15 operations"},{"ONSLAUGHT","Kill for time. Repair between waves."},{"SKYWAY","Fly a 36-ring course or explore freely."}},
   {{"KESTREL","Balanced fighter"},{"SWIFT","Agility and cannon"},{"MANTA","Long range, heavy"}},
   "Left  Roll + pitch     Right  Look","SA Brake    SD Boost    1 Pause"},
 {"fpv","AFTERGLOW FPV",183,141,255,"SIMULATOR   /   PERSONAL 1.12","Bundled GlowFly 1.12 Personal.","At launch keep ARM off, THR low.","Use your usual FPV controls.","6  Pause    /    Tuning on pad","Disarm, then hold 5 to exit."}
}
local f,abs,min,max=math.floor,math.abs,math.min,math.max
local function ok(v) return v==true or v==1 end
local function allowed()
 if not model or not model.getInfo or not model.getModule or not getRSSI then return false end
 local i=model.getInfo()
 if not i or i.name~="ARCADE" then return false end
 local a,b=model.getModule(0),model.getModule(1)
 return a and b and a.Type==0 and b.Type==0 and getRSSI()==0
end
local function buttons(w,clear)
 local b=w.keys
 for i=1,6 do
  local v=getSwitchValue(b[i])
  if v==nil then return false end
  v=ok(v)
  w.edge[i]=not clear and v and not w.down[i]
  w.down[i]=v
 end
 return true
end
local function paintKey(i,r,g,b,off)
 if LED_STRIP_LENGTH==7 and setRGBLedColor and setRGBLedColor(i,r,g,b) then return end
 if setCFSLedColor then
  if off then setCFSLedColor("SW"..i) else setCFSLedColor("SW"..i,r,g,b) end
 end
end
local function lamps(w,state)
 if not applyRGBLedColors or w.led==state or (w.dark and state) then return end
 local c=titles[w.sel]
 for i=1,6 do
  if not state then paintKey(i,0,0,0,true)
  elseif state=="play" and w.sel==3 then
   if i==1 then paintKey(i,88,52,14)
   elseif i==3 and w.mode~=3 then paintKey(i,4,3,10)
   elseif i==5 then paintKey(i,150,61,15)
   else paintKey(i,63,105,127) end
  elseif state=="brief" and w.sel<=2 then
   if i==6 then paintKey(i,19,140,86)
   elseif i==5 then paintKey(i,94,15,29)
   elseif i==3 or i==4 then paintKey(i,88,52,14)
   else paintKey(i,c[3]//2,c[4]//2,c[5]//2) end
  elseif state=="brief" then
   if i==1 then paintKey(i,19,140,86)
   elseif i==5 then paintKey(i,94,15,29)
   else paintKey(i,63,105,127) end
  elseif state=="play" and i==4 then paintKey(i,88,52,14)
  elseif (i==6 and state~="play") or (state=="pause" and i==(w.sel==3 and 1 or 4)) then paintKey(i,19,140,86)
  elseif (state=="home" and i<=2) or (state=="guide" and i<5 and w.sel<4) or (state=="play" and (i<=3 or (i==6 and w.sel==3))) then
   paintKey(i,c[3]//2,c[4]//2,c[5]//2)
  elseif i==5 and state~="home" then paintKey(i,94,15,29)
  else paintKey(i,4,3,10) end
 end
 applyRGBLedColors()
 w.led=state
end
local function release(w)
 w.neutral=false
 w.cal=nil
 if w.fpv and w.sub then w.fpv.background(w.sub) end
 if w.a then w.a.world=nil end
 w.retry=nil w.weapon=nil
 w.game,w.s,w.sub,w.fpv,w.cover,w.chunk=nil,nil,nil,nil,nil,nil
 w.exitSince,w.freq,w.stage=nil,nil,0
 lamps(w,nil)
end
local function background(w)
 if not w.cold or w.game or w.sub then release(w) end
 w.state,w.cold,w.last,w.neutral="home",true,nil,false
 w.debug,w.error,w.phase,w.detail=nil,nil,nil,nil
end
-- A deliberate, one-time controller setup, isolated from campaign scores.
-- No bit of flight input can modify this mapping.
local ctlFile=root.."skyctl.dat"
local function readMap()
 local h=io.open(ctlFile,"r")
 if not h then return end
 local ok,d=pcall(io.read,h,8)
 io.close(h)
 if ok and type(d)=="string" and #d==7 and string.find(d,"^SL1[+-][+-][79]!$") then return d end
end
local function writeMap(d)
 if readMap()==d then return true end
 local h=io.open(ctlFile,"w")
 if not h then return false end
 local ok,v,err=pcall(io.write,h,d)
 io.close(h)
 return ok and v~=false and not err and readMap()==d
end
local function setMap(w,d)
 w.leftDir=string.sub(d,4,4)=="+" and 1 or -1
 w.rightDir=string.sub(d,5,5)=="+" and 1 or -1
 w.keys[10]=tonumber(string.sub(d,6,6))
 w.scReady=false
end
local function update(w,o)
 background(w)
 o=o or {}
 w.problem=nil
 w.mute,w.dark,w.nosave,w.inv=ok(o.Mute),ok(o.NoLED),ok(o.NoSave),ok(o.InvPitch)
 w.skyProblem=nil
 for i=1,6 do
  local opt=options[i]
  local v=o[opt[1]]
  if v==nil then v=opt[3] end
  if v==0 then w.problem="Bind "..opt[1].." in widget settings" end
  for j=1,i-1 do
   local x=abs(w.keys[j])
   if x==abs(v) or (x<=30 and abs(v)<=30 and (x-1)//3==(abs(v)-1)//3) then
    w.problem="Conflict   "..opt[1].." / "..options[j][1]
   end
  end
  w.keys[i]=v
 end
 -- SA down is position 3, SD down is 12 on the V12 Max Personal model.
 -- Upgrading an existing widget may yield empty new slots (value zero).
 -- V12 Max SB-down uses the same position as the Personal FPV arm key.
 -- A missing or occupied optional camera input must not block a sortie.
 w.noTrack,w.noFlare=false,false
 w.keys[10]=w.keys[10] or 7
 for i=7,9 do
  local opt=options[i+4]
  local v=o[opt[1]]
  if v==nil or v==0 then v=opt[3] end
  for j=1,i-1 do
   local x=abs(w.keys[j])
   if x==abs(v) or (x<=30 and abs(v)<=30 and (x-1)//3==(abs(v)-1)//3) then
    if i==9 then w.noTrack=true
    else w.skyProblem="Check "..opt[1].." binding" end
   end
  end
  w.keys[i]=v
 end
 for i=1,9 do
  local n=abs(w.keys[i])
  if n>=7 and n<=9 and (i~=9 or not w.noTrack) then w.noFlare=true end
 end
 if not w.nosave and not w.saved then w.needsRead=true end
end
local function create(z,o)
 local w={zone=z,sel=1,keys={},edge={},down={},u={},best={},mode=1,spec=1,choice={4,4,1,1},races={},car={1,1,1,1}}
 for i=1,72 do w.best[i]=0 end
 local function id(name)
  local h=getFieldInfo and getFieldInfo(name)
  return h and h.id and h.id>0 and h.id or name
 end
 w.r,w.p,w.t,w.y=id("ail"),id("ele"),id("thr"),id("rud")
 w.dial1,w.dial2=id("s1"),id("s2")
 update(w,o)
 return w
end
local function stick(x)
 if x>33 then return min(1,(x-33)/991) elseif x< -33 then return max(-1,(x+33)/991) else return 0 end
end
-- OUT is independently fixed for each wheel. Negative travel is idle.
local function dial(id,dir)
 local x=getValue(id)
 if type(x)~="number" or x~=x then return 0,true,0 end
 return min(1,max(0,((dir or 0)*x-94)/930)),false,x
end
local function sight(w)
 w.left,w.leftOff,w.rawL=dial(w.dial1,w.leftDir)
 w.right,w.rightOff,w.rawR=dial(w.dial2,w.rightDir)
 w.u.y=w.right-w.left
 local sw
 if not w.noFlare and w.leftDir then sw=getSwitchValue(w.keys[10]) end
 w.scOff,w.scDown=sw==nil,ok(sw)
 local follow
 if not w.noTrack then follow=getSwitchValue(w.keys[9]) end
 w.trackOff=follow==nil
 w.u.trackCam=ok(follow)
end
local function guard(w)
 -- A live press belongs to the screen on which it began.
 w.holdLevel,w.holdGun,w.holdMSL=w.down[2],w.down[4],w.down[5]
 w.scReady,w.scPulse=not (w.scDown or w.scOff),false
end
local function axes(w)
 local r,p,t,y=getValue(w.r),getValue(w.p),getValue(w.t),getValue(w.y)
 if type(r)~="number" or type(p)~="number" or type(t)~="number" or type(y)~="number" then return false end
 local u=w.u
 if w.sel==3 and w.state~="home" then
  -- Mode 2. The original throttle axis is friction-held. Give it a
  -- wider dead zone about hardware centre. Never alter model trims.
  local slow,fast=getSwitchValue(w.keys[7]),getSwitchValue(w.keys[8])
  w.skyOffline=slow==nil or fast==nil
  slow,fast=ok(slow),ok(fast)
  u.slow,u.fast=slow,fast and not slow
  w.boostKey=fast
  sight(w)
  u.r,u.cx,u.cy=stick(y),stick(r),stick(p)
  t=w.inv and -t or t
  if t>64 then u.p=min(1,(t-64)/960)
  elseif t< -64 then u.p=max(-1,(t+64)/960)
  else u.p=0 end
  u.t=.5
 else
  u.r,u.p,u.y,u.t=stick(r),stick(w.inv and -p or p),stick(y),max(0,min(1,(t+1024)/2048))
  u.slow,u.fast,u.cx,u.cy,u.trackCam=false,false,0,0,false
 end
 u.next,u.c=w.edge[6],w.down[3]
 u.A,u.B,u.C=w.edge[1],w.edge[2],w.edge[3]
 if w.sel==3 and w.s and not w.s.brief then
  if not w.down[2] then w.holdLevel=false end
  if not w.down[4] then w.holdGun=false end
  if not w.down[5] then w.holdMSL=false end
  u.level=w.down[2] and not w.holdLevel
  u.a,u.b=w.down[4] and not w.holdGun,w.down[5] and not w.holdMSL
  u.A,u.B,u.lookKey=false,false,false
  if w.mode~=3 then
   -- Only an actual transition into SC down fires. Never queue across
   -- launch, pause, replay, cutscenes, or a disconnected source.
   if w.state~="play" or w.scOff or w.s.canyon or w.s.cameo>0 or w.s.next>0 then
    w.scReady,w.scPulse=false,false
   elseif not w.scDown then w.scReady=true
   elseif w.scReady then w.scReady,w.scPulse=false,true end
   u.C,u.c=w.scPulse==true,false
   w.s.scHeld,w.s.scOff=w.scDown,w.scOff
  end
 else
  u.a,u.b=w.down[1],w.down[2]
  u.level,u.lookKey=w.sel~=3 and w.down[5],w.sel~=3 and w.down[6]
 end
 return true
end
local function msg(w,txt)
 lcd.drawFilledRectangle(0,0,320,240,lcd.RGB(13,13,33))
 lcd.drawText(14,94,"AFTERGLOW   /   ARCADE",SMLSIZE+lcd.RGB(255,173,99))
 lcd.drawText(14,121,txt,SMLSIZE+lcd.RGB(234,240,255))
end
local function tone(w,hz,ms)
 if not w.mute and playTone and hz then
  playTone(f(hz),min(135,max(10,f(ms or 35))),0,(PLAY_BACKGROUND or 32)+(PLAY_NOW or 16),0,1)
 end
end
local function opload(n)
 local file="ops/op"..(n<10 and "0" or "")..n..".lua"
 local chunk,err=loadScript(root..file,"t")
 if not chunk then error("Check "..file.."  "..(err or "missing"),0) end
 return chunk()
end
local function init(w)
 if not w.a then
  local k=loadScript(root.."api.lua","t")
  if not k then w.fault="Check api.lua" return end
  w.fault=nil
  w.a=k()(root,function(hz,ms)w.freq,w.ms=hz,ms end)
  w.a.opload=opload
  local c=w.a.rgb
  w.light,w.ink,w.dim,w.gray,w.amber=c(249,245,231),c(10,11,29),c(35,36,63),c(172,177,208),c(255,175,90)
  for _,v in ipairs(titles) do v.color=c(v[3],v[4],v[5]) end
 elseif w.needsRead and not w.nosave then
  w.needsRead=nil
  local k=loadScript(root.."scores.lua","t")
  if k then
   w.store=k()
   local pass,records=pcall(w.store.read,root)
   if pass and type(records)=="table" and #records==72 then
    for j=1,72 do w.best[j]=max(w.best[j],records[j]) end
    w.saved=true
   else
    -- A partly updated 2.1 installation must never receive 2.2 data.
    w.store=nil
    w.fault="Update scores.lua   /   Session only"
   end
  end
 end
end
local function key(a,x,y,n,txt,fg,bg)
 a.rect(x,y+1,14,14,fg)
 a.text(x+3,y,n,bg)
 a.text(x+19,y,txt,fg)
end
local function home(w)
 local a,c=w.a,titles[w.sel]
 local R,T=a.rect,a.text
 if w.cover==nil then
  if collectgarbage then pcall(collectgarbage,"collect") end
  w.cover=a.bitmap("art"..w.sel..".png") or false
 end
 if w.cover then a.blit(w.cover,0,0)
 else
  R(0,0,320,240,w.ink) T(13,60,c[2],c.color) T(13,104,"Install art"..w.sel..".png",w.gray)
 end
 T(14,174,c[6],w.light)
 if w.sel<=3 then T(258,174,"2.5",c.color) end
 for i=1,4 do R(14+(i-1)*74,196,70,3,i==w.sel and c.color or w.dim) end
 key(a,14,211,"1","PREV",w.gray,w.ink)
 key(a,87,211,"2","NEXT",w.gray,w.ink)
 key(a,222,211,"6","SELECT",c.color,w.ink)
end
local function slot(w) return ((w.sel-1)*3+w.mode-1)*3+w.spec end
local function chapter(w,n) return 27+(n-1)*3+w.spec end
local function opened(w)
 -- Access follows the story across airframes. Records stay separate.
 for i=1,14 do
  local k=28+(i-1)*3
  if w.best[k]==0 and w.best[k+1]==0 and w.best[k+2]==0 then return i end
 end
 return 15
end
local ranks={"C","B","A","S"}
local grade={C=1,B=2,A=3,S=4}
-- Keep NoSave progress in a different bank, including if toggled mid-session.
-- Mode 4 must never address slot(w), which is only for the 3 legacy modes.
local function raceProgress(r)
 r.cleared=0
 for i=1,45,3 do
  if r[i]==0 and r[i+1]==0 and r[i+2]==0 then break end
  r.cleared=r.cleared+1
 end
 r.open=min(15,r.cleared+1)
end
local function raceLoad(w)
 local n=w.sel+(w.nosave and 2 or 0)
 w.cup=w.races[n]
 if w.cup then return end
 local r,fault
 if not w.nosave then
  if not w.raceStore then
   local chunk=loadScript(root.."race25.lua","t")
   if chunk then
    local pass,m=pcall(chunk)
    if pass and type(m)=="table" and m.read and m.write then w.raceStore=m end
   end
  end
  if w.raceStore then
   local ok,records,err=pcall(w.raceStore.read,root,w.sel)
   if ok and type(records)=="table" and #records==45 then r,fault=records,err end
  end
 end
 if not r then
  r,fault={},true
  for i=1,45 do r[i]=0 end
 end
 r.session=fault==true
 raceProgress(r)
 w.cup,w.races[n]=r,r
end
local function raceRank(w)
 local s,r=w.s,w.cup
 local hi=r[(s.op-1)*3+w.spec]
 w.picked=s.op
 s.unlocked,s.session=r.open,r.session
 s.rankText=hi>0 and ("RANK "..ranks[hi%10].."    "..(hi//10)) or "NEW"
end
local function raceAward(w)
 local s,r=w.s,w.cup
 if not s.brief or s.failed or s.op<1 or s.op>r.open or s.op~=w.picked
    or not grade[s.medal] or type(s.score)~="number" or not (s.score>=0) then
  error("Invalid race result",0)
 end
 local i=(s.op-1)*3+w.spec
 local old=r[i]
 local value=max(old//10,min(1677721,f(s.score)))*10+max(old%10,grade[s.medal])
 if value>old then r[i],r.session=value,true end
 if r.session and not w.nosave and w.raceStore then
  local ok,verified=pcall(w.raceStore.write,root,w.sel,r)
  r.session=not (ok and verified==true)
 end
 raceProgress(r)
 raceRank(w)
 s.resultSaved=true
end
local raceTips={
 {"Follow the goal on each race card.","1 Carve    2 Boost    3 Pulse","Brief    1/2 Race    3 Kit    6 Go"},
 {"Chase the target on each shift.","1 Slide    2 Nitro    3 Pulse","Brief    1/2 Race    3 Kit    6 Go"}
}
local tips={
 {{"Draft behind the pack for energy.","Finish 1st for 10 cup points.","Rivals can be stunned with 3."},
  {"Three flying laps per circuit.","Beat the ghost of your best lap.","A hit costs 0.72 s. Aim for gold."},
  {"Pass each gate to buy more time.","Miss a gate and the clock runs down.","Hull at zero ends the run."},
  "Hold 1 to carve through a bend.","Pads repair and grant a burst.","Spend 30 EN on 3 to clear mines."},
 {{"Six courses. Three laps per race.","Draft for nitro. A clean lap adds 20.","Earn 5 / 3 / 1 points by position."},
  {"Hold a slide in the pink zones.","Chain 6 for the largest time gain.","Two laps, then the next course."},
  {"With THR down, select a course.","Raise THR to start. Beat PAR for gold.","Retry keeps your best ghost."},
  "Tap 1 and turn to start a slide.","Release as you line up the exit.","Use 2 on straights. 3 toggles ghost."},
 {{"Center the left stick. 1 to launch.","2 / 3 Op    6 Loadout    5 Back","4 Gun   5 MSL   6 TGT   SC FLARE"},
  {"Kills add time. Waves restore HP.","Aim at the cyan pip. Burst the gun.","4 Gun   5 MSL   6 TGT   SC FLARE"},
  {"1 starts rings. Gold center pays.","2 flies free. Use 3 to reset.","In free flight, 6 changes the sky."},
  "1 Pause    2 Level    SB Track","S1 / S2 OUT    3 Calibrate","SA Brake + pull for G. SD Boost."}
}
local function wheels(w,y)
 local T=w.a.text
 local color=titles[3].color
 local function value(v,k,off)
  if off then return "N/A" elseif not k then return "CAL" end
  return f(v*100+.5).."%"
 end
 T(15,y,"S1 L  "..value(w.left,w.leftDir,w.leftOff),w.left>0 and color or w.gray)
 T(116,y,"S2 R  "..value(w.right,w.rightDir,w.rightOff),w.right>0 and color or w.gray)
 T(218,y,w.trackOff and "SB N/A" or w.u.trackCam and "SB TRACK" or "SB FREE",w.u.trackCam and color or w.gray)
end
local function beginCal(w)
 w.tips,w.cal,w.candidate,w.holdOut=false,1,nil,0
 w.calAt=w.now
end
local function calibrate(w)
 local a=w.a
 local R,T=a.rect,a.text
 local color=titles[3].color
 local l,r=w.rawL,w.rawR
 local good=not w.leftOff and not w.rightOff
 local center=good and abs(l)<=94 and abs(r)<=94
 local end1,mid,end2=getSwitchValue(7),getSwitchValue(8),getSwitchValue(9)
 local sc=(ok(end1)~=ok(end2) and not ok(mid)) and (ok(end1) and 7 or 9) or nil
 local ready=ok(mid) and not ok(end1) and not ok(end2)
 local dt=max(0,min(8,w.now-w.calAt))
 w.calAt=w.now
 local unavailable=not good or end1==nil or end2==nil or mid==nil or w.noFlare
 if unavailable then
  w.cal,w.holdOut,w.candidate=1,0,nil
 elseif w.cal==1 then
  w.holdOut=center and ready and w.holdOut+dt or 0
  if w.holdOut>=10 then w.cal,w.holdOut=2,0 end
 elseif w.cal==2 then
  if abs(l)>=550 and abs(r)>=550 and sc then
   local data="SL1"..(l>0 and "+" or "-")..(r>0 and "+" or "-")..sc.."!"
   if data~=w.candidate then w.holdOut=0 w.candidate=data end
   w.holdOut=min(50,w.holdOut+dt)
   if w.holdOut==50 then w.cal=3 tone(w,950) end
  else w.holdOut=0 w.candidate=nil end
 elseif w.cal==3 and (not sc or sc~=tonumber(string.sub(w.candidate,6,6))) then
  w.cal,w.candidate,w.holdOut=1,nil,0
 end
 if w.edge[5] then w.cal=nil w.skipped=true return end
 if w.edge[4] then beginCal(w) end
 if w.cal==3 and w.edge[6] and center then
  setMap(w,w.candidate)
  local pass,saved=false,false
  if not w.nosave then pass,saved=pcall(writeMap,w.candidate) end
  w.tempCal=not (pass and saved)
  w.cal,w.skipped=nil,false
  tone(w,1230) sight(w)
  return
 end
 R(0,0,320,240,w.ink) R(0,0,320,3,color)
 T(14,13,"SKY LANCE   /   CONTROLS",color)
 T(263,13,w.cal.." / 3",w.gray)
 for j=1,3 do R(14+(j-1)*99,37,94,3,j<=w.cal and color or w.dim) end
 local t1,t2
 if unavailable then t1,t2="Check S1, S2 and SC inputs","5 skips setup. 4 tries again."
 elseif w.cal==1 then t1,t2="Release both wheels.","Set SC to the middle."
 elseif w.cal==2 then t1,t2="Move SC DOWN and leave it.","Hold BOTH wheels OUT together."
 else t1,t2="Release wheels. Keep SC down.","Press 6 to save. 4 to redo." end
 T(14,54,t1,w.light) T(14,75,t2,w.light)
 for j=1,2 do
  local x=j==1 and 14 or 186
  local v=min(1,abs(j==1 and l or r)/1024)
  local bar=f(v*118+.5)
  T(x,110,j==1 and "<  S1 LEFT" or "S2 RIGHT  >",color)
  R(x,134,118,6,w.dim)
  if bar>0 then R(j==1 and x+118-bar or x,134,bar,6,v>=.537 and color or w.amber) end
 end
 T(147,110,"SC",w.gray)
 for j=1,3 do R(148,126+j*5-5,16,3,((ready and j==2) or (sc and j==3)) and color or w.dim) end
 R(14,158,292,1,w.dim)
 if w.cal==2 then
  T(14,172,sc and "OUT" or "SC  MID",w.amber)
  R(85,177,219,5,w.dim)
  if w.holdOut>0 then R(85,177,f(w.holdOut*4.38),5,color) end
 else T(14,172,w.cal==1 and "Yaw left / right    SC Flare" or center and "Ready to save" or "Return both wheels to center",w.amber) end
 key(a,14,209,"4","REDO",w.gray,w.ink)
 key(a,115,209,"5",w.leftDir and "CANCEL" or "SKIP",w.gray,w.ink)
 key(a,241,209,"6","SAVE",w.cal==3 and center and color or w.dim,w.ink)
end
local function page(w)
 local a,c=w.a,titles[w.sel]
 local R,T=a.rect,a.text
 R(0,0,320,240,w.ink)
 R(0,0,320,3,c.color)
 T(14,14,"0"..w.sel.."   /   "..c[2],c.color)
 if w.sel<4 then
  local mode,v=c[7][w.mode],c[8][w.spec]
  local race=w.mode==4
  if race then
   local r=w.cup
   T(208,14,r.session and "SESSION" or r.cleared.." / 15 CLEAR",r.session and w.amber or w.light)
  else T(208,14,"HI  "..w.best[slot(w)],w.light) end
  if w.tips then
   local rows=tips[w.sel]
   local guide=race and raceTips[w.sel] or rows[w.mode]
   R(14,40,292,1,w.dim)
   T(14,48,"FIELD GUIDE     /     "..mode[1],c.color)
   for i=1,3 do
    T(14,51+i*21,guide[i],w.light)
    local hint=race and w.sel==2 and i==3 and "3 spends charge for a pulse." or rows[i+3]
    T(14,w.sel==3 and 113+i*19 or 120+i*20,hint,w.gray)
   end
   if w.sel==3 then wheels(w,190) end
   key(a,14,211,"4","SETUP",w.amber,w.ink)
   key(a,188,211,"5","BACK",w.gray,w.ink)
   key(a,249,211,"6","GO",c.color,w.ink)
   return
  end
  R(12,40,296,50,w.dim) R(12,40,3,50,c.color)
  T(23,45,"0"..w.mode.." / 0"..#c[7].."     "..mode[1],c.color)
  T(15,97,v[1],w.amber) T(103,97,v[2],w.light)
  if race or (w.sel==3 and w.mode==1) then
   local op=race and w.cup.open or opened(w)
   local done=(race and w.cup.cleared==15) or
      (not race and op==15 and (w.best[70]>0 or w.best[71]>0 or w.best[72]>0))
   if race then T(23,67,done and "Campaign    /    All 15 clear" or "Campaign    /    Race "..op.." of 15",w.light)
   else T(23,67,done and "Dead Air    /    15 of 15 clear" or "Dead Air    /    Op "..op.." of 15",w.light) end
   for i=1,15 do
    local color=(done or i<op) and c.color or i==op and w.amber or w.dim
    R(14+(i-1)*19,120,16,3,color)
   end
  else
   T(23,67,mode[2],w.light)
   R(14,121,292,1,w.dim)
  end
  if w.sel==3 then
   T(15,126,c[9],w.light)
   if w.skyProblem or w.skyOffline then
    T(15,145,w.skyProblem or "Check SkyBrake / SkyBoost",w.amber)
   else
    T(15,145,"4 Guide",w.gray)
    T(100,145,w.u.slow and "SA BRAKE ON" or "SA BRAKE --",w.u.slow and c.color or w.gray)
    T(205,145,w.u.fast and "SD BOOST ON" or w.boostKey and "SD BOOST CUT" or "SD BOOST --",
      w.u.fast and c.color or w.boostKey and w.amber or w.gray)
   end
   wheels(w,165)
   local hint=w.mode==3 and "1 Pause    2 Level    3 Reset in Free" or "4 Gun   5 MSL   6 TGT   SC FLARE"
   if w.leftOff or w.rightOff then hint="N/A = dial or switch unavailable"
   elseif not w.leftDir then hint="Yaw + SC off    4 then 3 to set"
   elseif w.mode~=3 and w.scOff then hint="SC N/A    Check switch bindings"
   elseif w.scDown then hint="SC DOWN    Move SC to middle"
   elseif w.tempCal then hint="Yaw set for this session only"
   end
   T(15,184,hint,w.light)
  else
   T(15,130,c[9],w.light) T(15,153,race and w.sel==2 and "1 Slide     2 Nitro      3 Pulse" or c[10],w.light)
   T(15,178,"4  Guide     /    In game  4  Pause",w.gray)
  end
  key(a,14,209,"1","-",w.gray,w.ink)
  key(a,44,209,"2","MODE",w.gray,w.ink)
  key(a,115,209,"3","TYPE",w.amber,w.ink)
  key(a,184,209,"5","BACK",w.gray,w.ink)
  key(a,249,209,"6","GO",c.color,w.ink)
  return
 end
 T(247,14,"GUIDE",w.gray)
 R(14,41,292,1,w.dim)
 for j=1,5 do
  if j%2==0 then R(9,46+j*27-27,302,25,w.dim) end
  T(15,51+(j-1)*27,c[6+j],j==5 and c.color or w.light)
 end
 T(14,183,w.sel==4 and "GlowFly defaults  /  ARM off" or "4   Pause    /    5   Quit from pause",w.gray)
 key(a,14,211,"5","BACK",w.gray,w.ink)
 key(a,222,211,"6","START",c.color,w.ink)
end
local function panel(w)
 local a,c,s=w.a,titles[w.sel],w.s
 local R,T=a.rect,a.text
 local pause=w.state=="pause"
 if pause then
  R(16,29,288,180,w.ink) R(16,29,288,3,c.color)
  T(29,42,"PAUSED   /   "..c[7][w.mode][1],c.color)
  if w.mode==4 then T(29,65,"RACE  "..s.op.." / 15     "..s.rankText,w.light)
  else T(29,65,"PTS "..s.score.."      HI "..w.best[slot(w)],w.light) end
  R(29,88,259,1,w.dim)
  if w.sel==3 and w.mode~=3 then
   T(29,98,s.plane.."     /     "..s.weapon.."   "..f(s.range).."M",w.amber)
   T(29,120,"4 Gun   5 MSL   6 TGT   SC FLARE",w.light)
   local mode=w.hideText and "OFF" or "TEXT"
   T(29,142,"3 Captions  "..mode.."     2 Level",w.gray)
  else
   local lines=w.mode==4 and raceTips[w.sel] or tips[w.sel][w.mode]
   for j=1,3 do T(29,76+j*22,lines[j],j==1 and w.amber or w.light) end
  end
  key(a,29,178,w.sel==3 and "1" or "4","RESUME",w.light,w.ink)
  key(a,139,178,"5","MENU",w.gray,w.ink)
  key(a,221,178,"6","RETRY",c.color,w.ink)
  return
 end
 R(28,46,268,151,w.ink) R(28,46,268,3,c.color)
 T(42,60,c[2],c.color)
 T(42,85,s.done,w.light)
 T(42,108,"PTS   "..s.score.."       HI   "..w.best[slot(w)],w.light)
 T(42,131,s.detail or "RUN COMPLETE",w.gray)
 if w.record then T(196,60,w.volatile and "SESSION HI" or "NEW BEST",w.amber) end
 R(42,155,238,1,w.dim)
 key(a,42,166,"5","MENU",w.gray,w.ink)
 key(a,191,166,"6","RETRY",c.color,w.ink)
end
local function fail(w,s,detail)
 release(w) w.state,w.error="err",s
 w.detail=type(detail)=="string" and detail or nil
end
-- Keep a caught runtime failure on screen even after the game is released.
-- The error path cannot depend on the loaded game's API or bitmap assets.
local function faultPage(w)
 local col,draw=lcd.RGB,lcd.drawText
 local accent,white=SMLSIZE+col(255,164,97),SMLSIZE+col(248,246,236)
 lcd.drawFilledRectangle(0,0,320,240,col(13,13,33))
 draw(12,10,"AFTERGLOW   /   2.5",accent)
 draw(12,35,w.error or "Runtime error",white)
 lcd.drawFilledRectangle(12,58,294,1,col(100,113,160))
 local reason=w.debug or w.detail or "No message from Lua"
 for i=0,5 do
  local j=1+i*32
  if j>#reason then break end
  draw(12,68+i*21,string.sub(reason,j,j+31),white)
 end
 draw(12,210,"5   BACK",accent)
end
local function launch(w)
 local c=titles[w.sel]
 if w.stage==0 then
  w.stage=1
  if collectgarbage then pcall(collectgarbage,"collect") end
 elseif w.stage==1 and w.sel==3 then
  local k,err=loadScript(root.."world.lua","t")
  if not k then fail(w,"Check world.lua",err) return end
  w.a.world=k()(w.a) w.stage=4
 elseif w.stage==1 or w.stage==4 then
  local name=w.sel==4 and "fpv/main.lua" or c[1]..".lua"
  local err
  w.chunk,err=loadScript(root..name,"t")
  if not w.chunk then fail(w,"Check "..name,err) return end
  w.stage=2
 elseif w.stage==2 then
  if w.sel==4 then
   local g=w.chunk()
   local o={}
   for _,opt in ipairs(g.options) do o[opt[1]]=opt[3] end
   if g.name~="GlowFly" or o.Arm~=4 or o.Pause~=30 then
    fail(w,"Check fpv version") return
   end
   if w.mute then o.Mute=1 end
   if w.dark then o.NoLED=1 end
   w.sub=g.create(w.zone,o) w.fpv=g w.state="fpv"
  else
   w.a.missing=nil
   w.game=w.chunk()(w.a)
   if w.a.missing then fail(w,"Check "..w.a.missing) return end
   w.stage=3
  end
  w.chunk=nil
 else
  local op=w.sel==3 and opened(w) or w.mode==4 and w.cup.open or 1
  w.s=w.game.new(w.now+177,w.mode,w.spec,w.retry or op,w.weapon)
  if w.sel==3 then w.s.unlocked=op end
  w.retry=nil w.picked=nil
  if w.mode==4 then
   if not w.s.brief or not w.s.op then fail(w,"Update "..c[1]..".lua") return end
   raceRank(w)
  end
  if w.a.missing then fail(w,"Check "..w.a.missing) return end
  w.state="ready" w.record=false
 end
end
local function save(w)
 w.volatile=true
 if w.store and not w.nosave and w.saved then
  local pass,saved=pcall(w.store.write,root,w.best)
  w.volatile=not (pass and saved)
 end
end
local function award(w)
 local s=w.s
 s.resultSaved=true
 local id=chapter(w,s.op)
 local old=w.best[id]
 local value=max(old//10,min(1677721,f(s.score)))*10+max(old%10,grade[s.medal] or 1)
 if value>old then
  w.best[id]=value
  local total=0
  for i=1,15 do total=total+w.best[chapter(w,i)]//10 end
  w.best[slot(w)]=total
  save(w)
 end
 s.session=w.nosave or w.volatile
 w.picked=nil
end
local function play(w,dt)
 local e=w.edge
 local career=w.sel==3 and w.mode==1
 local sky=w.sel==3
 local race=w.mode==4
 local brief=(sky or race) and w.s.brief
 if sky and w.mode~=3 then w.s.silent=w.hideText end
 if w.state=="ready" then
  if e[5] then release(w) w.state="home" return end
  if w.down[1] or w.down[2] or w.down[3] or w.down[6] or ((sky or race) and (w.down[4] or w.down[5])) then msg(w,"Release keys   /   5   Menu") return end
  if w.s.choose and w.u.t>=.1 then msg(w,"ATTACK     Lower THR   /   5   Menu") return end
  w.phase="LED"
  w.state="play" dt=0 lamps(w,brief and "brief" or "play")
  w.phase=nil
 end
 if w.state=="play" then
  if brief and (race or not w.s.result) and e[5] then
   release(w) w.state="home" return
  end
  if e[sky and not brief and 1 or 4] or dt>32 or dt<0 then
   w.state="pause" lamps(w,"pause") tone(w,390)
  elseif dt>0 and not w.s.done then
   w.phase="step"
   w.game.step(w.s,w.u,min(dt,7)*.01)
   if sky then w.scPulse=false end
   if (sky or race) and brief~=w.s.brief then
    if sky and not w.s.brief then guard(w) end
    lamps(w,w.s.brief and "brief" or "play")
   end
   w.phase=nil
   if w.freq then tone(w,w.freq,w.ms) w.freq=nil end
   if career and w.s.result and not w.s.resultSaved then award(w) end
   if race then
    w.phase="race record"
    if w.s.result and not w.s.resultSaved then raceAward(w)
    elseif w.picked~=w.s.op or not w.s.rankText then raceRank(w) end
    w.phase=nil
   elseif w.s.done then
    w.state="over" lamps(w,"over")
    tone(w,w.s.win and 1100 or 175,120)
    if not career and not w.s.free and w.s.score>w.best[slot(w)] then
     w.best[slot(w)]=min(99999999,f(w.s.score)) w.record=true
     save(w)
     msg(w,w.volatile and "Session best" or "New best") return
    end
   end
  end
 elseif e[5] then release(w) w.state="home" return
 elseif e[6] then w.weapon=w.s.kit w.retry=(career or race) and w.s.op or nil w.stage=3 w.s=nil w.state="load" tone(w,610) msg(w,"Restarting") return
 elseif w.state=="pause" and sky and w.mode~=3 and e[3] then
  w.hideText=not w.hideText
  w.s.silent=w.hideText
  if w.s.silent then w.s.pending=nil w.s.rxText=nil w.s.fireTime=0 end
 elseif w.state=="pause" and e[sky and 1 or 4] then
  if sky then guard(w) end
  w.state="play" lamps(w,brief and "brief" or "play") tone(w,760)
 end
 if career and w.s.brief and w.picked~=w.s.op then
  w.phase="record"
  w.picked=w.s.op
  local hi=w.best[chapter(w,w.s.op)]
  w.s.rank=hi>0 and ("RANK "..(ranks[hi%10] or "-").."    "..(hi//10)) or "NEW"
 end
 w.phase=w.s.brief and "brief" or "draw"
 w.game.draw(w.s)
 w.phase=nil
 if w.state~="play" then panel(w) end
end
local function run(w,event)
 if not allowed() then background(w) msg(w,"Use ARCADE   /   Both RF OFF   /   No link") return end
 if (w.zone.w<320 or w.zone.h<240) and event==nil then
  background(w) msg(w,"Open a full-screen zone in App mode") return
 end
 if w.problem or not getSwitchValue or not buttons(w,w.cold) or not axes(w) then
  background(w) msg(w,w.problem or "Check switch and stick inputs") return
 end
 local now=getTime()
 local dt=now-(w.last or now)
 w.now,w.last,w.cold=now,now,false
 if not w.a or (w.needsRead and not w.nosave) then
  init(w) msg(w,w.fault or "Power on") return
 end
 local e=w.edge
 if w.sel==3 and w.state~="home" and w.state~="guide" and w.state~="err" and (w.skyProblem or w.skyOffline) then
  fail(w,w.skyProblem or "Check SkyBrake / SkyBoost")
 end
 if w.state=="fpv" then
  if getSwitchValue(27) and not getSwitchValue(4) then
   w.exitSince=w.exitSince or now
   if now-w.exitSince>=100 then release(w) w.state="home" return end
  else w.exitSince=nil end
  w.fpv.refresh(w.sub,event) return
 elseif w.state=="home" then
  local r=w.u.r
  if abs(r)<.3 then w.neutral=true end
  local step=0
  if e[1] or (w.neutral and r<-.72) then step=-1
  elseif e[2] or (w.neutral and r>.72) then step=1 end
  if step~=0 then
   w.neutral=false w.sel=(w.sel-1+step)%4+1 w.cover=nil lamps(w,nil)
   tone(w,450+80*w.sel)
  elseif e[6] then
   w.tips=false
   if w.sel==3 then
    if not w.mapRead then
     w.mapRead=true
     if not w.nosave then
      local pass,data=pcall(readMap)
      if pass and data then setMap(w,data) end
     end
    end
    sight(w)
    w.cal=nil
    if not w.leftDir and not w.skipped and not w.noFlare then beginCal(w) end
   end
   w.mode,w.spec=w.choice[w.sel],w.car[w.sel]
   if w.sel<=2 then raceLoad(w) end
   w.state="guide" w.cover=nil tone(w,860)
   if w.cal then calibrate(w) else page(w) end
   lamps(w,"guide") return
  end
  lamps(w,"home") home(w)
 elseif w.state=="guide" then
  if w.sel==3 and w.cal then
   calibrate(w)
   if not w.cal then page(w) end
   return
  end
  if w.sel==3 and w.tips and e[3] then beginCal(w) calibrate(w) return end
  if e[5] then w.state="home" w.neutral=false lamps(w,"home") home(w)
  elseif e[6] then
   if w.sel==3 and (w.skyProblem or w.skyOffline) then page(w) tone(w,180) return end
   release(w) w.state="load" tone(w,965) msg(w,"Loading   /   "..titles[w.sel][2])
  else
   if w.sel<4 and e[4] then w.tips=not w.tips tone(w,710) end
   if w.sel<4 and (e[1] or e[2] or e[3]) then
    w.tips=false
    if e[3] then w.spec=w.spec%3+1
    else w.mode=(w.mode-1+(e[1] and -1 or 1))%#titles[w.sel][7]+1 end
    w.choice[w.sel],w.car[w.sel]=w.mode,w.spec
    tone(w,540+w.mode*62+w.spec*22)
   end
   page(w)
  end
 elseif w.state=="load" then
  launch(w)
  if w.detail then faultPage(w) else msg(w,"Loading   /   "..titles[w.sel][2]) end
 elseif w.state=="err" then
  if e[5] then
   release(w) w.state="home" w.neutral=false
   w.debug,w.error,w.phase,w.detail=nil,nil,nil,nil
   msg(w,"Menu")
  elseif w.debug or w.detail then faultPage(w)
  else msg(w,(w.error or "Check installation").."   /   5 Back") end
 else play(w,dt) end
end
local function refresh(w,event)
 local pass,err=pcall(run,w,event)
 if not pass then
  local code=titles[w.sel][2].."   /   "..(w.phase or w.state)
  local detail=type(err)=="string" and err or "Lua raised a non-text error"
  if string.sub(detail,1,#root)==root then detail=string.sub(detail,#root+1) end
  fail(w,code)
  w.debug,w.phase=detail,nil
  faultPage(w)
 end
end
return {name="GlowArc",options=options,create=create,update=update,background=background,refresh=refresh}
