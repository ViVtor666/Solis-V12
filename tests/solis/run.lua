-- Desktop-only checks for the shipped Solis3 Lua widget.
-- From the repository or release root: lua tests/solis/run.lua COPY
-- Requires Lua 5.3 or 5.4. No transmitter, package manager or writes.
local dir=(arg[1] or "COPY"):gsub("[/\\]+$","")
local function exists(path)
  local f=io.open(path,"rb")
  if f then f:close() return true end
end
if exists(dir.."/COPY/WIDGETS/Solis3/main.lua") then dir=dir.."/COPY" end
if exists(dir.."/WIDGETS/Solis3/main.lua") then dir=dir.."/WIDGETS/Solis3" end
assert(exists(dir.."/main.lua"),"Supply the release root, COPY or WIDGETS/Solis3")
local count=12
local ids={3,1,2,0,5,6,7,8,9,13,11,12}
local titles={"DAYBREAK","AURORA","ECLIPSE","ORBIT","APEX","CANOPY","LANTERN","SAKURA","ROUTE 66","CAPPADOCIA","CASSINI","POWDER"}
local folder="/WIDGETS/Solis3/"
local function path(s)
  assert(s:sub(1,#folder)==folder,"unexpected SD path "..s)
  return dir.."/"..s:sub(#folder+1)
end
local checks,frames,draws,opens,applies,lamp=0,0,0,0,0,{}
local info,now,rssi,cpu,values,ops,images,ledFrames,failedOpen,suppress,stale,sounds
local attempts,failOnce={},{}
local modules={[0]=1,[1]=1}

local function check(test,description)
  checks=checks+1
  if not test then error("at frame "..frames.." tick "..(now or -1)..": "..description,2) end
end
local function eq(actual,expected,desc)
  check(actual==expected,desc.." (expected "..tostring(expected)..", got "..tostring(actual)..")")
end
local function reset(name)
  info={name=name or "TEST1S",filename=(name or "TEST1S")..".yml"}
  values={["tx-voltage"]=7.8,thr=-1024,ch5=-1024,ail=0,rud=0,ele=0}
  for i=1,6 do values["SW"..i]=-1024 end
  now,rssi,cpu,ledFrames=400,0,0,0
  failedOpen,suppress,stale,sounds=nil,nil,{},{}
end
reset()
local fields,byid={},{}
local function register(label)
  local i=#byid+1
  byid[i]=label
  fields[label]={id=i}
end
for _,k in ipairs({"RxBt","Curr","Capa","RQly","1RSS","2RSS","RSNR","RFMD","TPWR","FM","Ptch","Roll","Yaw","tx-voltage","ch5","thr","ail","ele","rud","GPS","Sats","GSpd","Hdg","GAlt","SW1","SW2","SW3","SW4","SW5","SW6"}) do register(k) end
local function value(id) return values[byid[id] or id] end
local env=setmetatable({
  BOOL=1,VALUE=2,SOURCE=3,SWITCH=4,SOLID=0,SMLSIZE=0,
  LED_STRIP_LENGTH=7,BLING_LED_STRIP_LENGTH=1,
  getTime=function() return now end,
  getUsage=function() return cpu end,
  getRSSI=function() return rssi end,
  getDateTime=function() return {year=2026,mon=12,day=19,hour=17,min=8,sec=0} end,
  getVersion=function() return "2.12","V12 MAX" end,
  getFieldInfo=function(k) return fields[k] end,
  getSwitchInfo=function(id) if byid[id]:match("^SW") then return {type=1,isCustomisableSwitch=true} end end,
  getValue=value,
  getSourceValue=function(id) local v=value(id) return v,v~=nil,v~=nil and not stale[byid[id] or id] end,
  fstat=function(path) return {size=120} end,
  playFile=function(file) local name=assert(file:match("^/SOUNDS/SOLIS/(%a+%d*)%.wav$"),file); sounds[name]=(sounds[name] or 0)+1 end,
  setRGBLedColor=function(i,r,g,b)
    assert(i>=0 and i<=6 and math.min(r,g,b)>=0 and math.max(r,g,b)<=255,"bad LED write")
    lamp[i]=r*65536+g*256+b
    return true
  end,
  applyRGBLedColors=function() applies,ledFrames=applies+1,ledFrames+1 end,
  model={getInfo=function() return info end,getModule=function(i) return {Type=modules[i]} end},
}, {__index=_G})
env._G=env
env.loadScript=function(file,mode)
  if file==folder.."sim.lua" then
    assert(info.name=="SIM" and rssi==0 and modules[0]==0 and modules[1]==0,
      "SIM script entered outside the dedicated RF-off model")
  end
  return assert(loadfile(path(file),mode or "t",env))
end
env.pcall=function(fn,...)
  local ok,a,b,c,d=pcall(fn,...)
  if not ok then error("caught by widget pcall: "..tostring(a),2) end
  return ok,a,b,c,d
end
env.Bitmap={
 open=function(s)
   opens=opens+1
   local name=s:sub(#folder+1)
   attempts[name]=(attempts[name] or 0)+1
   if failedOpen==name or failedOpen=="all" or failOnce[name] then
     failOnce[name]=nil
     return {w=0,h=0,name=name}
   end
   local f=assert(io.open(path(s),"rb"))
   local hdr=f:read(33)
   f:close()
   assert(hdr:sub(1,8)=="\137PNG\13\10\26\10" and hdr:sub(13,16)=="IHDR",s)
   local w,h=string.unpack(">I4I4",hdr,17)
   assert(w>0 and h>0 and hdr:byte(25)==8,"invalid PNG dimensions or depth: "..s)
   return {w=w,h=h,name=name}
 end,
 getSize=function(b) return b.w,b.h end,
}
local function op(k,...)
  draws=draws+1
  for i=1,select("#",...) do local n=select(i,...) if not (n and (type(n)=="string" or (type(n)=="number" and n==n and math.abs(n)<1e16))) then error("bad argument "..i.." for "..k) end end
  if not suppress then ops[#ops+1]=k.." "..table.concat({...}," ") end
end
local masks,byMask={},{}
env.lcd={
 RGB=function(r,g,b) return g and r*65536+g*256+b or r end,
 drawBitmap=function(b,x,y,scale)
   assert(b and b.w>0 and b.h>0,"missing bitmap was drawn")
   if b.name:match("^Sky/") then
     assert(scale==200 and x<=0 and y<=0 and x+b.w*2>=320 and y+b.h*2>=240,
       "sky image does not cover the viewport")
   end
   images[b.name]=(images[b.name] or 0)+1
   op("bitmap",b.name,x,y,scale or 100)
 end,
 drawBitmapPattern=function(mask,x,y,color)
   assert(type(mask)=="string","invalid mask "..tostring(mask))
   if not byMask[mask] then
     local w,h=string.unpack("<I2I2",mask)
     assert(#mask==4+w*h,"invalid mask length "..#mask.." "..w.."x"..h)
     masks[#masks+1]=mask byMask[mask]=#masks
   end
   op("mask",byMask[mask],x,y,color)
 end,
 drawLine=function(...) op("line",...) end,
 drawLineWithClipping=function(...) op("clip",...) end,
 drawFilledRectangle=function(...) op("rect",...) end,
 drawFilledTriangle=function(...) op("tri",...) end,
 drawText=function(_,_,s) error("unexpected EdgeTX fallback: "..s) end
}
local widget=env.loadScript(folder.."main.lua")()
eq(widget.name,"Solis3","widget name")
eq(#widget.options,20,"option count")
eq(widget.options[16][1],"Theme","theme option index")
eq(widget.options[16][3],1,"fresh theme default")
eq(widget.options[16][4],1,"theme minimum")
eq(widget.options[16][5],count,"theme maximum")
eq(widget.translate("Theme"),"Theme","theme label")
for i,key in ipairs({"LQWarn","LQCrit","VWarn","VCrit","Cells","BatAlarm","LampTest","Still","CamTilt","NoChime",
                     "LinkSnd","SoundSet","NoLED","RawPitch","ArmCH","Theme","MapKey","TipSec","KeyHint","NoKeys"}) do
  eq(widget.options[i][1],key,"saved model option index "..i)
end
local function defaults(theme)
  local t={}
  for _,v in ipairs(widget.options) do t[v[1]]=v[3] end
  t.Theme=theme
  return t
end
local function frame(w,dt)
  frames=frames+1
  now=now+(dt or 10)
  images,ops={},{}
  widget.refresh(w)
  check(w.nav and (w.driver or w.options.NoLED==1) and w.live,"missing nav or RGB module")
  check(w.options.NoKeys==1 or w.pad and #w.pad.keys==6,"not all V12 keys registered")
end
local function expect(file)
  if images[file]~=1 then error("missing or duplicated draw of "..file.." | "..table.concat(ops,"\n"):sub(1,125),2) end
  checks=checks+1
end
local function theme(w,slot)
  eq(w.d.theme,ids[slot],"incorrect internal ID for slot "..slot)
end
local function standby(w,slot)
  theme(w,slot)
  check(w.d.vista and w.d.vista.img and w.d.lost,"not in standby")
  expect("rest"..ids[slot]..".png")
end
local function groundArt(key,slot)
  check(#ops>10,"ground page did not draw instruments")
  local name="rest"..ids[slot]..".png"
  expect(name)
  check(next(images)==name and next(images,name)==nil,"SW"..key.." drew extra art")
end
local function create(slot,name)
  reset(name)
  local w=widget.create({x=0,y=0,w=320,h=240},defaults(slot),folder)
  frame(w)
  return w
end
local function press(w,i)
  values["SW"..i]=1024
  frame(w)
  values["SW"..i]=-1024
  frame(w)
end
local function update(w,k,v)
  w.options[k]=v
  widget.update(w,w.options)
  frame(w)
  if k=="Theme" then
    for i=1,6 do
      if not w.d.pickAt then break end
      frame(w)
    end
    check(not w.d.pickAt,"Theme menu did not settle within seven refreshes")
  end
end
local function sweep(w,slot,mode)
  local old=w.options.Theme
  for _,key in ipairs({5,4}) do
    for i=1,count do
      local before=opens
      local run=w.nav.run
      press(w,key)
      theme(w,slot)
      eq(w.aux and w.aux.page,key,"ground page did not open")
      eq(w.options.Theme,slot,"ground page changed saved slot")
      -- Both ground pages borrow the warm standby panorama when available.
      eq(opens,before+(mode and 1 or 0),"unexpected ground page bitmap I/O")
      check(not w.preview and not w.d.pickAt,"ground page queued theme load")
      eq(w.nav.run,run,"ground page replaced flight history")
      groundArt(key,slot)
      slot=(slot-1+(key==5 and 1 or -1))%count+1
      update(w,"Theme",slot)
      check(not w.aux,"settings change retained an auxiliary page")
      theme(w,slot)
      eq(w.options.Theme,slot,"menu selection lost")
      check(w.nav.run==run,"menu broke navigation history")
      if not mode then
        eq(w.d.note,titles[slot],"title after menu selection")
        standby(w,slot)
      else expect(mode..ids[slot]..".png") end
    end
  end
  eq(slot,old,"sweep did not return to initial theme")
end
local function testDefaults()
  -- Exercise a missing option, an empty table, exact firmware defaults and saved slot values.
  local function start(opts,slot)
    reset()
    local saved=opts.Theme
    local w=widget.create({x=0,y=0,w=320,h=240},opts,folder)
    frame(w)
    standby(w,slot)
    eq(opts.Theme,saved,"create changed saved default")
    local prior=opens
    for _,key in ipairs({4,5,5,4}) do
      press(w,key)
      eq(w.aux and w.aux.page,key,"standby shortcut")
      check(not w.d.noteUntil and not w.d.pickAt,"page shortcut activated theme note")
      eq(opens,prior,"page shortcut reloaded standby image")
      groundArt(key,slot)
    end
    eq(opts.Theme,saved,"page shortcut modified saved theme")
    info.filename="switched.yml"
    frame(w,110)
    standby(w,slot)
    eq(opts.Theme,saved,"model switch modified saved theme")
    check(not w.preview and not w.aux,"preview or ground page survived model switch")
    return w
  end
  start({},1)
  start(defaults(nil),1)
  local fw={}
  for _,def in ipairs(widget.options) do fw[def[1]]=def[3] end
  eq(fw.Theme,1,"fresh EdgeTX defaults")
  start(fw,1)
  start(defaults(1),1)
  if count==12 then
    local legacy=start(defaults(13),10)
    update(legacy,"Theme",12)
    standby(legacy,12)
    update(legacy,"Theme",13)
    standby(legacy,10)
    update(legacy,"Theme",10)
    standby(legacy,10)
    print("PASS saved slot 13 and new slot 10 both select Cappadocia")
  end
  local saved4=start(defaults(4),4)
  update(saved4,"Theme",1)
  standby(saved4,1)
  update(saved4,"Theme",4)
  standby(saved4,4)
  update(saved4,"Theme",nil)
  standby(saved4,1)
  print("PASS absent Theme, firmware default, saved slots 1 and 4, model reset, SW4/SW5 keep palette ("..titles[1].." / "..titles[4]..")")
end
local function testKeys()
  local w=create(1)
  standby(w,1)
  sweep(w,1)
  press(w,4)
  check(w.aux and w.aux.page==4 and not w.aux.live,"standby finder invented a signal")
  update(w,"TipSec",3)
  standby(w,1)
  update(w,"Theme",2)
  standby(w,2)
  eq(w.d.noteUntil-w.d.now,300,"TipSec not applied on menu selection")
  press(w,5)
  check(w.aux and w.aux.page==5 and not w.d.noteUntil and not w.linkLog,"standby link page left an old tip or fabricated readings")
  press(w,1)
  standby(w,2)
  info.filename="another.yml"
  frame(w,101)
  standby(w,2)
  check(w.preview==nil,"model switch retained preview")
  press(w,6)
  check(w.d.helpUntil and w.d.helpUntil>now,"help did not open")
  press(w,6)
  check(not w.d.helpUntil,"help did not close")
  update(w,"NoKeys",1)
  press(w,4)
  press(w,5)
  check(not w.aux,"NoKeys still opened an auxiliary page")
  theme(w,2)
  for slot=1,count do
    local fresh=create(slot)
    standby(fresh,slot)
    press(fresh,6)
  end
  for _,invalid in ipairs({0, -1,1.5,12.5,13.5,14,99, "bad", false}) do standby(create(invalid),1) end
  print("PASS options, standby Finder / Link Check, NoKeys, menu selection, in-place update, saved model reset, guide")
end
local function testMotion()
  for slot=1,count do
    local w=create(slot)
    local loaded=opens
    local first=table.concat(ops,"\n")
    local differs=false
    for i=1,15 do
      frame(w,31)
      standby(w,slot)
      if first~=table.concat(ops,"\n") then differs=true end
    end
    check(differs,"no standby motion in "..titles[slot])
    update(w,"Still",1)
    check(not w.d.motion and w.d.phase==0,"Still ignored")
    local still=table.concat(ops,"\n")
    for i=1,6 do
      frame(w,47)
      check(table.concat(ops,"\n")==still,"Still modified standby drawing")
    end
    eq(opens,loaded,"bitmap cache miss in standby")
    update(w,"Still",0)
    eq(w.d.phase,w.d.now,"motion did not resume")
    if slot>=7 then
      suppress=true
      for i=1,3000 do frame(w,1) end
      suppress=nil
      eq(opens,loaded,"standby animation reloaded images")
      check(ledFrames>500,"RGB callback absent")
    end
  end
  print("PASS standby motion, Still, bitmap reuse, RGB output")
end
local function testFallback()
  for slot=1,count do
    local w=create(slot)
    local id=ids[slot]
    failedOpen="rest"..id..".png"
    w.d.vista=nil
    frame(w)
    expect((id==0 and "night" or "n"..id)..".png")
    failedOpen=nil
    frame(w,101)
    standby(w,slot)
    failedOpen="all"
    w.d.vista=nil
    frame(w)
    check(next(images)==nil and #ops>60,"basic fallback missing")
    frame(w,110) frame(w,310)
    local n=opens
    frame(w,400)
    eq(n,opens,"unbounded allocation retries")
  end
  failedOpen=nil
  print("PASS missing SD art and bounded retry behavior")
end
local function connect(w)
  rssi=94
  for k,v in pairs({RQly=100,["1RSS"]=-62,["2RSS"]=-65,RSNR=9,RFMD=8,TPWR=100,FM="AIR*",RxBt=4.12,Curr=1.5,Capa=42,GPS={lat=1.0,lon=1.0},Sats=13,GSpd=9,Hdg=65,GAlt=35}) do values[k]=v end
  frame(w,20)
  check(not w.d.lost and w.d.fmDisarmed and not w.d.vista and w.nav.valid,"live transition failed")
end
local function near(x,y,eps,label)
  check(type(x)=="number" and math.abs(x-y)<=eps,label.." expected "..tostring(y)..", got "..tostring(x))
end
local function testGroundArt()
  -- The radio is connected and disarmed. No warm vista is left in memory.
  local w=create(1)
  connect(w)
  update(w,"Still",1)
  local before=opens
  press(w,4)
  eq(opens,before+1,"cold Finder did not load exactly one panorama")
  for i=1,32 do frame(w,25) end
  local frozen=table.concat(ops,"\n")
  for i=1,3 do
    frame(w,25)
    groundArt(4,1)
    check(table.concat(ops,"\n")==frozen,"Still animated a steady Finder within the same second")
  end
  values["1RSS"]=-43
  for i=1,6 do frame(w,25) end
  check(w.aux.live and w.aux.db>-50 and w.aux.trend==1,"Still froze Finder telemetry")
  eq(opens,before+1,"Finder reopened its panorama during updates")
  press(w,5)
  groundArt(5,1)
  eq(opens,before+1,"switching from Finder to Link Check triggered I/O")
  -- Keep the inputs constant inside a single 500 ms time bin.
  local log=w.linkLog.live
  frame(w,log.edge-now)
  frozen=table.concat(ops,"\n")
  for i=1,4 do
    frame(w,10)
    groundArt(5,1)
    check(table.concat(ops,"\n")==frozen,"Still animated a fixed Link Check sample")
  end
  values["1RSS"],values.RQly,values.TPWR=-97,48,1000
  frame(w,5)
  check(log.lastLQ==48 and log.lastRSSI==-65 and log.lastPwr==1000,"Still froze Link Check telemetry")
  check(table.concat(ops,"\n")~=frozen,"Link Check stopped drawing new inputs in Still")
  values["1RSS"],values.RQly,values.TPWR=-43,100,100
  press(w,4)
  groundArt(4,1)
  eq(opens,before+1,"switching from Link Check to Finder triggered I/O")
  -- Leave both pages first to drop the shared handle. A failed open must
  -- fall back to instruments, then recover on a fresh entry.
  local file="rest"..ids[1]..".png"
  for _,key in ipairs({4,5}) do
    press(w,1)
    check(not w.aux and not w.d.vista,"expected a cold ground page")
    before=opens
    local prior=attempts[file]
    failedOpen=file
    press(w,key)
    eq(attempts[file],prior+1,"missing panorama not requested once")
    for i=1,12 do
      frame(w,25)
      check(w.aux and w.aux.page==key,"missing panorama closed SW"..key)
      if key==4 then
        check(w.aux.live and w.aux.db==-43,"missing panorama broke search")
      else
        eq(w.linkLog.live.lastRSSI,-43,"missing panorama broke Link Check")
      end
      check(next(images)==nil and #ops>20,"missing panorama left SW"..key.." empty")
    end
    eq(opens,before+1,"unbounded ground page fallback I/O")
    failedOpen=nil
    press(w,1)
    press(w,key)
    groundArt(key,1)
    eq(attempts[file],prior+2,"re-entry did not reload restored panorama")
  end
  values.ch5=1024
  frame(w)
  check(not w.aux,"local ARM request did not veto Link Check")
  values.ch5=-1024
  press(w,5)
  groundArt(5,1)
  stale.FM=true
  frame(w)
  check(not w.aux,"expired FM kept Link Check active")
  stale.FM=nil
  press(w,5)
  groundArt(5,1)
  values.FM="!FS!"
  frame(w)
  check(w.d.fs and not w.aux,"Link Check obscured failsafe")
  print("PASS shared panorama cache, Still, live updates, missing SD art, re-entry and Link Check guards")
end
local function testGroundPages()
  local toneCount=0
  env.playTone=function(freq,length)
    check(freq>0 and length>0,"invalid search tone")
    check(rssi>0 and values.FM=="AIR*" and values.ch5<0,"finder sound without a confirmed disarm")
    toneCount=toneCount+1
  end
  -- A model with no downlink RSSI sensor can use a valid uplink sensor.
  local w=create(1)
  connect(w)
  press(w,4)
  check(w.aux.src=="1RSS" and w.aux.db==-62,"missing TRSS fallback")
  register("TRSS")
  register("TQly")
  values.TRSS,values.TQly=-83,95
  for i=1,22 do frame(w) end
  check(w.aux.src=="TRSS" and w.aux.db==-83 and w.aux.peak==-83,"late discovery kept 1RSS history")
  update(w,"NoChime",1)
  press(w,4)
  check(w.aux.mute,"NoChime did not mute Finder on entry")
  local silent=toneCount
  for i=1,15 do frame(w) end
  eq(toneCount,silent,"muted entry still played search audio")
  press(w,3)
  check(not w.aux and w.nav.pack and w.nav.summary and not w.nav.run,"SW3 did not show preflight pack")
  update(w,"NoChime",0)
  values.RQly=39
  press(w,4)
  for i=1,15 do frame(w) end
  check(w.d.low==2 and toneCount==silent,"Finder competed with critical link warning")
  values.RQly,values.RxBt=100,3.25
  for i=1,15 do frame(w) end
  check(w.d.batt==2 and toneCount==silent,"Finder competed with critical battery warning")
  values.RxBt=4.1
  stale.FM=true
  frame(w)
  check(not w.aux and toneCount==silent,"expired FM kept Finder active")
  stale.FM=nil
  rssi=0
  press(w,4)
  check(w.aux and not w.aux.live,"missing-link preview fabricated data")
  rssi,values.FM=95,"AIR"
  frame(w)
  check(not w.aux and w.nav.active and w.d.armed and toneCount==silent,"armed reconnect failed to restore HUD")
  for slot=1,count do
    w=create(slot)
    connect(w)
    values.TRSS,values.TQly=-87,96
    local artOpens=opens
    press(w,4)
    groundArt(4,slot)
    local a=w.aux
    check(a and a.page==4 and a.src=="TRSS" and a.live and a.db==-87 and a.quality==96,"Finder live TRSS")
    local prior=toneCount
    for i=1,32 do
      values.TRSS=-87+i
      frame(w)
    end
    check(toneCount>prior and a.trend==1 and a.peak>=-65,"rising signal did not reach audio, trend and peak")
    press(w,4)
    prior=toneCount
    for i=1,15 do frame(w) end
    check(a.mute and prior==toneCount,"Finder mute")
    press(w,4)
    check(not a.mute,"Finder unmute")
    stale.TRSS=true
    prior=toneCount
    for i=1,15 do frame(w) end
    check(not a.live and not a.db and a.src=="TRSS" and prior==toneCount,"stale TRSS drove audio or fell back to 1RSS")
    stale.TRSS=nil
    values.TQly=0
    frame(w)
    check(not a.live and not a.db,"zero return quality accepted")
    values.TQly=98
    values.TRSS=0
    frame(w)
    check(not a.live and not a.db,"zero RSSI accepted")
    values.TRSS=-68
    frame(w)
    check(a.live and a.db==-68 and a.trend==0,"recovery used a stale sample")
    local peak=a.peak
    rssi=0
    prior=toneCount
    for i=1,15 do frame(w) end
    check(w.aux==a and not a.live and not a.db and a.peak==peak and prior==toneCount,"telemetry loss left a live search")
    groundArt(4,slot)
    rssi=95
    frame(w)
    check(w.aux==a and a.live,"Finder did not reacquire on confirmed disarm")
    groundArt(4,slot)
    values.SW4=1024
    for i=1,14 do frame(w) end
    values.SW4=-1024
    frame(w)
    check(a.found,"momentary hold did not confirm recovery")
    prior=toneCount
    for i=1,15 do frame(w) end
    eq(toneCount,prior,"recovery still played tones")
    groundArt(4,slot)
    eq(opens,artOpens+1,"telemetry loss, reconnect or recovery reloaded Finder art")
    press(w,2)
    check(not w.aux and w.nav.map,"Finder to GPS")
    press(w,5)
    check(w.aux.page==5 and not w.aux.saved,"empty Link Check offered a previous flight")
    press(w,1)
    check(not w.aux and not w.nav.map,"Link Check to HOME")
    press(w,4)
    values.ch5=1024
    frame(w)
    check(not w.aux,"local arm request did not veto Finder")
    values.ch5=-1024
    press(w,5)
    values.FM="AIR"
    frame(w)
    local run=w.nav.run
    check(not w.aux and w.nav.active and run,"fresh ARM did not close Link Check")
    local armedOpens=opens
    for _,k in ipairs({4,5}) do
      press(w,k)
      check(not w.aux and w.nav.run==run and w.nav.active,"ground shortcut intercepted armed HUD")
      eq(opens,armedOpens,"ground shortcut triggered bitmap I/O in flight")
    end
    -- The last 30 seconds should be collected even off the Link Check page.
    suppress=true
    for i=1,305 do frame(w) end
    suppress=nil
    local r=w.linkLog.live
    check(r.count==60 and r.lossCS==0 and r.gapCS==0,"30s window failed to roll over")
    values.RQly,values.TPWR,values["1RSS"],values["2RSS"]=12,500,-81,-86
    frame(w)
    local i=r.head
    check(r.lq[i]==12 and r.rssi[i]==-81 and r.pwr[i]==500,"LQ dip / antenna RSSI / TPWR were not synchronized")
    values.RQly=100
    stale.RQly,stale.TPWR,stale["1RSS"],stale["2RSS"]=true,true,true,true
    frame(w)
    check(not r.lastLQ and not r.lastPwr and not r.lastRSSI,"stale data reported as live")
    stale={}
    values.TPWR=25
    frame(w,20)
    check(r.lowCS==10 and r.weak[i]==10,"a 100ms 12% reading should count only its real duration")
    check(r.pwr[i]==500 and r.lastPwr==25,"power spike overwritten or current power frozen")
    check(r.gapCS==20 and r.lossCS==0,"stale fields counted as an RF outage")
    rssi=0
    frame(w)
    for j=1,6 do frame(w) end
    check(w.nav.active and not w.linkLog.last and r.down,"signal loss prematurely ended flight")
    rssi=96
    frame(w)
    check(r.drops==1 and r.lossCS==70 and not r.down and r.lq[i]==12,"outage timing overwrote isolated LQ dip")
    values.FM="AIR*"
    frame(w)
    check(w.nav.summary and w.nav.run==run and w.linkLog.last==r and w.linkLog.live~=r,"missing frozen tail")
    local edge=r.tick
    local priorOpens=opens
    press(w,5)
    check(w.aux.page==5 and w.aux.saved,"SW5 did not default to the flight tail")
    groundArt(5,slot)
    eq(opens,priorOpens+1,"cold Link Check did not open exactly one panorama")
    local savedDraw=table.concat(ops,"\n")
    press(w,5)
    check(not w.aux.saved,"SW5 did not select live")
    groundArt(5,slot)
    check(table.concat(ops,"\n")~=savedDraw,"LIVE retained the saved drawing")
    press(w,5)
    check(w.aux.saved,"SW5 did not restore the flight tail")
    groundArt(5,slot)
    rssi=0
    for j=1,10 do frame(w) end
    groundArt(5,slot)
    eq(opens,priorOpens+1,"FLIGHT/LIVE switch or unplug reopened Link Check art")
    check(w.aux.saved and r.tick==edge and r.lowCS==10 and r.lossCS==70 and w.linkLog.live.lossCS>0,"unplug changed frozen readings")
    press(w,3)
    check(not w.aux and w.nav.summary and w.nav.run==run,"SW3 lost the flight after unplug")
    press(w,4)
    check(not w.aux.live and run.lat and run.lon,"unplug erased recorded location")
    press(w,6)
    check(w.aux and w.d.helpUntil and w.d.helpUntil>now,"Finder quick guide")
    press(w,6)
    info.filename="other.yml"
    frame(w,110)
    check(not w.aux and not w.linkLog and not w.nav.run,"model change retained search or flight data")
    theme(w,slot)
  end
  -- A latched group remains high indefinitely. It must never confirm FOUND.
  local normal=env.getSwitchInfo
  env.getSwitchInfo=function() return {type=2,isCustomisableSwitch=true} end
  w=create(1)
  connect(w)
  values.TRSS,values.TQly=-42,99
  values.SW4=1024
  for i=1,18 do frame(w) end
  check(w.aux.page==4 and not w.aux.found,"latched SW4 falsely confirmed recovery")
  values.SW4,values.SW5=-1024,1024
  frame(w)
  check(w.aux.page==5,"group release won over new selection")
  values.SW5,values.SW4=-1024,1024
  frame(w)
  env.EVT_VIRTUAL_ENTER_LONG,env.EVT_VIRTUAL_ENTER=52,51
  now=now+10
  widget.refresh(w,env.EVT_VIRTUAL_ENTER_LONG)
  check(w.aux.found,"encoder hold did not confirm a latched-key search")
  now=now+10
  widget.refresh(w,env.EVT_VIRTUAL_ENTER)
  check(w.aux.found,"encoder release undid recovery")
  now=now+70
  widget.refresh(w,env.EVT_VIRTUAL_ENTER)
  check(not w.aux.found and w.aux.live,"resume did not restart search")
  env.EVT_VIRTUAL_ENTER_LONG,env.EVT_VIRTUAL_ENTER=nil,nil
  values.FM="!FS!"
  frame(w)
  check(not w.aux and w.d.fs,"failsafe suppressed by Finder")
  env.getSwitchInfo=normal
  env.playTone=nil
  fields.TRSS,fields.TQly=nil,nil
  print("PASS all palettes, Finder signal, mute, hold, loss and reacquisition, Link Check 30s, frozen tail, stale gaps, ARM / FS guards")
end
local function testMissingPages()
  local seenLED={}
  for slot=1,count do
    local w=create(slot)
    failedOpen="all"
    connect(w)
    check(next(images)==nil and #ops>70 and w.d.cv and w.d.fmDisarmed,"missing inset broke live telemetry")
    press(w,2)
    check(next(images)==nil and #ops>20 and w.nav.map,"missing NAV art broke live GPS")
    press(w,1)
    values.FM,values.ch5="AIR",1024
    values.Ptch,values.Roll=.08,.18
    frame(w)
    frame(w,400)
    check(w.nav.active and w.d.armed and w.d.camP and next(images)==nil,"HUD depended on bitmap")
    local key=table.concat(lamp,",",0,6)
    check(seenLED[key]==nil,"RGB palette duplicated across "..tostring(seenLED[key]).." and "..titles[slot])
    seenLED[key]=titles[slot]
    values.FM,values.ch5="AIR*",-1024
    frame(w)
    check(next(images)==nil and #ops>20 and w.nav.summary and w.nav.finished,"missing report art broke summary")
  end
  print("PASS missing live, GPS, and summary art, unique steady RGB palettes")
end
local function testHorizon()
  local w=create(1)
  connect(w)
  local d=w.d
  -- A point of the horizon must project to the pitch offset along the screen gravity axis.
  local function geometry(p,b)
    near(d.camP,p,1e-4,"camera pitch")
    near(d.camR,b,1e-4,"camera roll")
    local s,c=math.sin(math.rad(b)),math.cos(math.rad(b))
    local maxOffset=89.5*math.abs(s)+56*math.abs(c)
    eq(d.hasHorizon,math.abs(p*1.12)<maxOffset,"horizon visibility")
    if d.hasHorizon then
      near((d.ax-159.5)*s+(d.ay-107)*c,p*1.12,1.2,"horizon A")
      near((d.bx-159.5)*s+(d.by-107)*c,p*1.12,1.2,"horizon B")
    end
  end
  values.FM,values.ch5="AIR",1024
  for slot=1,count do
    theme(w,slot)
    for _,bank in ipairs({0,90,-90,180,-180,5.25,-14.9,43,-53,89.9999,179.99}) do
      for _,pitch in ipairs({0,4.33,-4.33,42,-42,70,-70,89.5,-89.5}) do
        values.Ptch,values.Roll=-math.rad(pitch),math.rad(bank)
        frame(w,5)
        geometry(pitch,bank)
      end
    end
    values.Ptch,values.Roll=-math.rad(5),math.rad(10)
    frame(w)
    geometry(5,10)
    local run=w.nav.run
    press(w,5)
    theme(w,slot)
    geometry(5,10)
    eq(w.nav.active,true,"GPS interrupted by SW5")
    update(w,"Theme",slot%count+1)
    geometry(5,10)
    check(w.nav.active and w.nav.run==run,"GPS session interrupted by theme menu")
  end
  values.Ptch,values.Roll=math.rad(7),0
  update(w,"CamTilt",30)
  geometry(23,0)
  update(w,"RawPitch",1)
  geometry(37,0)
  values.Ptch=math.rad(60)
  frame(w)
  geometry(90,0)
  stale.Ptch,stale.Roll=true,true
  frame(w,91)
  check(not d.camP and not d.camR,"stale attitude still shown")
  expect(ids[1]==0 and "night.png" or "n"..ids[1]..".png")
  stale.Ptch,stale.Roll=nil,nil
  frame(w)
  geometry(90,0)
  print("PASS pitch, tilt, roll, inverted and offscreen horizon, stale attitude, same-pose theme changes")
end
local function testSafety()
  for slot=1,count do
    local w=create(slot)
    local d=w.d
    values.ch5=1024
    frame(w)
    check(d.beforeLink and not d.armed and not d.displayArm,"CH5 armed without controller")
    values.ch5=-1024
    connect(w)
    frame(w,40)
    eq(d.level,7,"settled 4.12 V charge")
    values.RxBt=3.7
    frame(w)
    frame(w,18)
    near(d.level,4.75,1e-5,"charge interpolation")
    frame(w,18)
    eq(d.level,4,"settled discharge")
    values.RxBt=4.2
    frame(w)
    frame(w,18)
    near(d.level,7,1e-5,"recharge interpolation")
    update(w,"Still",1)
    eq(d.level,8,"Still did not settle battery")
    update(w,"Still",0)
    values.FM,values.ch5,values.thr="AIR!",1024,-500
    frame(w)
    check(d.blocked and d.thrHigh and not d.displayArm and not w.nav.active,"arm block advisory")
    values.FM,values.thr="AIR?",-1024
    frame(w)
    check(d.noRescue and not d.thrHigh and not d.armed,"no rescue advisory")
    values.FM,values.Ptch,values.Roll="AIR",.08,.18
    frame(w)
    eq(sounds.sarm,1,"arm FX")
    check(d.displayArm and d.ignition and w.nav.active,"missing confirmed arm transition")
    cpu=49
    values.RQly,values.RxBt=70,3.50
    frame(w)
    check(d.low==1 and d.batt==1,"warning threshold")
    values.RQly=40
    frame(w)
    check(d.low==2 and d.batt==1,"critical link threshold")
    values.RQly,values.RxBt=100,3.30
    frame(w)
    check(d.low==0 and d.batt==2,"critical battery threshold")
    values.RQly=39
    frame(w)
    check(d.low==2 and d.batt==2 and not d.fs,"overload hid critical status")
    for i=1,6 do eq(lamp[i],lamp[0],"critical RGB priority") end
    values.FM="!FS!"
    frame(w)
    check(d.fs and d.mode=="FAILSAFE" and not d.displayArm and not d.ignition,"FS priority failed")
    eq(lamp[0]//65536,173,"failsafe LED priority")
    check(lamp[0]%256>=11,"critical warning hid failsafe")
    press(w,2)
    press(w,5)
    theme(w,slot)
    check(d.fs and not d.displayArm and not w.preview,"failsafe accepted a shortcut")
    values.FM="!FS!*"
    frame(w)
    check(d.fs and not d.fmDisarmed,"FS suffix ended warning")
    values.FM,values.RQly,values.RxBt="AIR",100,3.8
    frame(w)
    check(d.displayArm and not d.fs and not d.ignition,"FS exit replayed ignition")
    eq(sounds.sarm,1,"FS exit replayed arm FX")
    stale.FM=true
    frame(w,91)
    check(not d.fmFresh and not d.displayArm and not d.armed,"stale arm legend")
    stale.FM=nil
    frame(w)
    local run=w.nav.run
    rssi=0
    frame(w)
    check(d.lost and not d.beforeLink and not d.displayArm and not d.camR and not d.cv,"loss did not clear live values")
    standby(w,slot)
    eq(w.nav.run,run,"loss cleared GPS record")
    rssi=94
    frame(w)
    check(not d.lost and d.armed and not d.ignition and w.nav.run==run,"reconnect reset flight")
    eq(sounds.sarm,1,"reconnect replayed arm FX")
    cpu=0
    values.FM,values.ch5="AIR*",-1024
    frame(w)
    check(d.fmDisarmed and not d.displayArm,"disarm failed")
    eq(sounds.sdis,1,"disarm FX")
    update(w,"LampTest",fields.SW6.id)
    values.SW6=1024
    frame(w)
    check(d.test and d.fs and d.lost and d.batt==2 and d.low==2 and not d.displayArm,"lamp test lost alert")
    check(not d.helpUntil,"lamp test opened key guide")
    values.SW6=-1024
    frame(w)
    check(not d.test and d.fmDisarmed,"lamp test did not exit")
    update(w,"NoLED",1)
    local before=applies
    frame(w,30)
    check(not w.driver and applies==before,"NoLED ignored")
    update(w,"NoLED",0)
    check(w.driver and applies>before,"LED restart failed")
  end
  print("PASS charge, blocked ARM, advisory, low/critical/FS priority, reconnect, stale FM, audio, lamp test, RGB")
end
local function testBatteryAudio()
  local w=create(count)
  connect(w)
  update(w,"NoChime",1)
  values.RxBt=3.40
  for i=1,24 do frame(w) end
  check(not sounds.slow,"3.40V prematurely alarmed")
  values.RxBt=3.39
  stale.RxBt=true
  for i=1,24 do frame(w) end
  check(not sounds.slow,"stale battery triggered audio")
  stale.RxBt=nil
  for i=1,21 do frame(w) end
  check(not sounds.slow,"2 seconds or less triggered audio")
  frame(w)
  eq(sounds.slow,1,"battery warning muted by NoChime")
  for i=1,24 do frame(w) end
  eq(sounds.slow,1,"alarm replay")
  values.RxBt=nil
  for i=1,53 do frame(w) end
  check(not w.voltSent and not w.d.cv and w.d.cells==0,"power removal did not reset battery")
  update(w,"BatAlarm",0)
  values.RxBt=16.2
  frame(w)
  check(w.d.cells==-1 and not w.d.cv,"ambiguous 4S or 5S pack accepted")
  values.RxBt=15.4
  frame(w)
  eq(w.d.cells,-1,"cell count changed after initial ambiguous sample")
  update(w,"Cells",4)
  eq(w.d.cells,4,"pack change 1S to 4S")
  values.RxBt=13.1
  for i=1,25 do frame(w) end
  eq(sounds.slow,1,"BatAlarm ignored")
  eq(w.d.batt,2,"BatAlarm hid visual warning")
  print("PASS fresh low voltage timing, one alarm per pack, pack replacement, BatAlarm independent of NoChime")
end
local function testLive()
  for slot=1,count do
    local w=create(slot)
    connect(w)
    local id=ids[slot]
    expect((id==0 and "night" or "n"..id)..".png")
    values.Ptch,values.Roll,values.Yaw=.03,-.15,.1
    frame(w,50)
    check(w.d.camR and w.d.camP,"missing attitude")
    press(w,6)
    check(w.d.helpUntil and w.d.helpUntil>now,"flight guide did not open")
    press(w,6)
    check(not w.d.helpUntil,"flight guide did not close")
    press(w,2)
    expect("nav"..id..".png")
    if slot==1 then sweep(w,slot,"nav") end
    press(w,1)
    values.FM,values.ch5="AIR",1024
    frame(w)
    check(w.nav.active and w.d.armed and w.d.ignition,"arm state")
    suppress=true
    for i=1,65 do
      values.Ptch=1.5*math.cos(i*.1)
      values.Roll=math.rad((i-32)*5.625)
      values.Yaw=i*.09
      values.GPS.lat=values.GPS.lat+.00001
      values.Capa=values.Capa+1
      cpu=(i%12==0 and 45 or i%6==0 and 36 or 10)
      frame(w,5)
    end
    cpu,suppress=0,nil
    values.RxBt,values.RQly=3.27,33
    frame(w)
    check(w.d.low==2 and w.d.batt==2,"warning test")
    values.RxBt,values.RQly=3.75,100
    press(w,3)
    expect("rep"..id..".png")
    check(w.nav.active and w.nav.stats,"live summary not active")
    press(w,1)
    values.FM,values.ch5="AIR*",-1024
    frame(w)
    check(w.nav.summary and w.nav.finished and not w.nav.active,"post-flight summary missing")
    expect("rep"..id..".png")
    if slot==1 then sweep(w,slot,"rep") end
    press(w,1)
    frame(w,30)
    rssi=0
    frame(w)
    standby(w,slot)
    check(not w.d.beforeLink and w.nav.run and w.nav.finished,"lost telemetry wiped summary")
    press(w,3)
    expect("rep"..id..".png")
  end
  print("PASS telemetry, inset, flight HUD, GPS, arm/disarm, alerts and replay")
end
local function testGPSFaults()
  for slot=1,count do
    local w=create(slot)
    connect(w)
    values.FM,values.ch5="AIR",1024
    frame(w)
    local n=w.nav
    local run=n.run
    check(n.valid and n.active and run.homeLat and run.homeLon,"missing preflight home fix")
    local lat,lon,ts=run.homeLat,run.homeLon,run.fixTime
    values.GPS.lat=lat+.08
    frame(w)
    check(not n.valid and run.fixTime==ts and run.lat==lat,"accepted impossible GPS jump")
    values.GPS.lat,values.GPS.lon=0,0
    frame(w)
    check(not n.valid and run.fixTime==ts,"accepted GPS zero coordinates")
    values.Sats=4
    values.GPS.lat,values.GPS.lon=lat+.0003,lon+.0001
    frame(w,140)
    check(not n.valid and run.gpsGap and run.breakPath and run.fixTime==ts,"GPS gap not flagged")
    values.Sats=13
    frame(w,10)
    check(n.valid and run.fixTime==now and run.dist>30 and run.dist<40,"invalid GPS recovery")
    eq(run.homeLat,lat,"GPS outage moved home")
    values.FM="!FS!"
    frame(w)
    check(n.hazard and run.gap and not n.valid,"FS did not break route")
    rssi=0
    frame(w)
    check(n.active and n.hazard and n.run==run,"loss or FS finished flight")
    rssi=91
    values.ch5=-1024
    values.FM="WAIT"
    frame(w)
    check(n.active and n.hazard,"WAIT with low CH5 cleared failsafe loss")
    values.FM="AIR*"
    frame(w)
    check(not n.active and n.finished and n.hazard,"premature release of loss latch")
    frame(w,30)
    check(not n.hazard and n.restOK,"reconfirmed disarm did not release loss latch")
    info.filename="replacement.yml"
    frame(w,110)
    check(w.nav~=n and not w.nav.run,"model switch retained old GPS record")
    values.Sats=0
    frame(w)
    values.FM,values.ch5="AIR",1024
    frame(w)
    values.Sats=12
    frame(w,20)
    check(w.nav.valid and w.nav.active and not w.nav.run.homeLat and not w.nav.run.dist,
          "in-flight initial fix invented home")
  end
  print("PASS GPS jump rejection, outage, late fix, hazard latch and model reset")
end
local function testRadioGuards()
  for _,m in ipairs({{0,1},{1,0},{1,1},{0,0}}) do
    modules[0],modules[1]=m[1],m[2]
    local w=create(1,"TEST1S")
    standby(w,1)
    check(not w.sim,"flight model entered SIM")
    reset("SIM")
    if m[1]==0 and m[2]==0 then rssi=94 end
    w=widget.create({x=0,y=0,w=320,h=240},defaults(1),folder)
    frame(w,20)
    check(not w.sim,"SIM bypassed active module or RSSI guard")
    frame(w,100)
    check(not w.sim,"SIM bypassed active module or RSSI guard after refresh")
  end
  modules[0],modules[1]=1,1
  print("PASS non-SIM model, active RF module and live RSSI guards")
end
-- Synthetic 4S telemetry across a figure-eight for a populated GPS view.
-- Also exercise telemetry and the flight summary while the palette changes.
local function testRoute()
  for slot=1,count do
    local w=create(slot,"TEST4S")
    update(w,"Cells",4)
    connect(w)
    values.RxBt=16.75
    frame(w,20)
    values.FM,values.ch5="AIR",1024
    values.Ptch,values.Roll,values.Yaw=.08,.18,.4
    frame(w)
    local originalRun=w.nav.run
    check(w.nav.active and originalRun,"no synthetic armed session")
    press(w,5)
    theme(w,slot)
    check(not w.aux and w.nav.active and w.nav.run==originalRun and not w.d.noteUntil,"SW5 changed active flight recording")
    press(w,4)
    theme(w,slot)
    check(not w.aux and w.nav.active and w.nav.run==originalRun,"SW4 obscured flight mode")
    suppress=true
    for i=1,146 do
      local a=math.pi*2*i/146
      local x=100*math.sin(a)
      local y=69*math.sin(a*2)+12*math.sin(a)
      local dx=100*math.cos(a)
      local dy=138*math.cos(2*a)+12*math.cos(a)
      values.GPS.lat=1.0+y/111195
      values.GPS.lon=1.0+x/(111195*math.cos(math.rad(1.0)))
      values.Capa=42+math.floor(i*3.8)
      values.GAlt=35+28*math.sin(.5*a)+3*math.sin(3*a)
      values.GSpd=math.sqrt(dx*dx+dy*dy)*2*math.pi/146*3.6
      values.Hdg=(math.deg(math.atan(dx,dy))+360)%360
      values.Curr=12.5+4.5*math.sin(i*.17)+3*math.sin(i*.27)
      values.RxBt=16.36-i*.013-.21*math.sin(i*.17)
      values["1RSS"]=-59-math.floor(math.abs(x)*.18)
      values["2RSS"]=values["1RSS"]-4
      values.RQly=100-i%5
      frame(w,100)
      if i==119 then
        suppress=nil
        frame(w,10)
        press(w,2)
        expect("nav"..ids[slot]..".png")
        check(w.nav.run.dist>20 and w.nav.run.tail>10,"no route for live map")
        press(w,1)
        suppress=true
      end
    end
    suppress=nil
    values.FM,values.ch5="AIR*",-1024
    frame(w)
    expect("rep"..ids[slot]..".png")
    check(w.nav.summary and w.nav.run==originalRun and w.nav.run.seconds>=146,"broken completed flight")
  end
  print("PASS inert SW4/SW5 in active flight and full synthetic GPS flight")
end

-- Slot order matters because models persist numbers. This independent
-- allow-list catches wrong, otherwise valid art (e.g. Cassini in Aurora).
local foreground={
  {"pinebank","boat6"}, {"island"}, {"isleg"}, {"asteroid","sat6"},
  {"apexPine","apexRock"}, {"wood","jungle"}, {"lampSide","lamp6"},
  {"blossom"}, {"station","mile"}, {"sandstone","balloon6"},
  {"floe","asteroid"}, {"alpine","cable6"}
}
local function settleSim(w,slot)
  for i=1,35 do
    frame(w,5)
    if w.sim.ready and not w.d.pickAt then break end
  end
  theme(w,slot)
  check(w.sim.ready and not w.sim.assetError,"SIM failed to load "..titles[slot])
end
local function assetSet(slot)
  local wanted={["gauge.png"]=true, ["cap.png"]=true}
  for _,stem in ipairs(foreground[slot]) do
    wanted[stem..".png"]=true
    for n=0,9 do wanted["Art/"..stem..n..".png"]=true end
  end
  for n=0,24 do wanted["Sky/"..ids[slot].."/"..n..".png"]=true end
  return wanted
end
local function testSim()
  modules[0],modules[1]=0,0
  local w
  for slot=1,count do
    attempts={}
    if not w then
      w=create(slot,"SIM")
      suppress=true
    else update(w,"Theme",slot) end
    settleSim(w,slot)
    local expected=assetSet(slot)
    for file in pairs(attempts) do
      check(expected[file],titles[slot].." loaded unexpected art "..file)
    end
    for file in pairs(expected) do
      if file~="gauge.png" and file~="cap.png" then
        eq(attempts[file],1,titles[slot].." load count for "..file)
      end
    end
    local oldOpens,view=opens,w.sim.view
    update(w,"Theme",slot)
    press(w,4)
    press(w,5)
    check(not w.aux,"SIM entered ground tools")
    theme(w,slot)
    eq(w.options.Theme,slot,"switch changed saved model option")
    eq(w.sim.view,view,"duplicate setting or shortcut restarted SIM")
    local seenProp=false
    for _,roll in ipairs{0,1024,-1024,512,-512} do
      values.ail,values.ele,values.rud=roll,0,0
      for i=1,12 do
        frame(w,8)
        expect("cap.png")
        expect("gauge.png")
        for name in pairs(images) do
          check(expected[name],titles[slot].." drew stale or wrong art "..name)
          if not name:match("^Sky/") and name~="cap.png" and name~="gauge.png" then
            seenProp=true
          end
        end
      end
      local angle=12+math.floor(roll*12/1024+.5)
      expect("Sky/"..ids[slot].."/"..angle..".png")
    end
    check(seenProp,"no foreground: "..titles[slot])
    eq(opens,oldOpens,"unexpected bitmap I/O in motion")
  end
  print("PASS 12 SIM scenes, foreground isolation, 25 sky files per theme, five roll poses and warm cache")

  local prior=opens
  for i=1,48 do
    w.options.Theme=1+(i-1)%count
    widget.update(w,w.options)
    frame(w,3)
  end
  eq(opens,prior,"loaded intermediate encoder choices")
  settleSim(w,count)
  local sky="Sky/7/24.png"
  attempts={}
  failOnce[sky],failOnce["lampSide.png"]=true,true
  update(w,"Theme",7)
  settleSim(w,7)
  eq(attempts[sky],2,"no recovery after a transient sky failure")
  eq(attempts["lampSide.png"],2,"no recovery after a transient foreground failure")
  values.ail=1024
  for i=1,12 do frame(w,8) end
  expect(sky)
  for _,failure in ipairs{
    {"Sky/6/0.png","CHECK SKY"}, {"Sky/6/12.png","CHECK SKY"},
    {"Sky/6/24.png","CHECK SKY"}, {"wood.png","CHECK ART"}
  } do
    failedOpen=failure[1]
    update(w,"Theme",6)
    for i=1,70 do
      frame(w,5)
      check(not w.sim.ready,"committed a scene without "..failedOpen)
      expect("cap.png")
      expect("gauge.png")
    end
    eq(w.sim.assetError,failure[2],"bad missing-asset message")
    prior=opens
    for i=1,90 do frame(w,7) end
    eq(opens,prior,"unbounded missing-asset retries")
    failedOpen=nil
    update(w,"Theme",1)
    settleSim(w,1)
  end
  for _,reason in ipairs{"RSSI","module"} do
    if reason=="RSSI" then rssi=90 else modules[1]=1 end
    frame(w,10)
    check(not w.sim,reason.." did not end SIM")
    rssi,modules[1]=0,0
    settleSim(w,1)
  end
  print("PASS rapid menu edits, image retries, permanent loss, RF and RSSI re-entry")
end

testDefaults()
testKeys()
testSafety()
testBatteryAudio()
testMissingPages()
testHorizon()
testMotion()
testFallback()
testLive()
testGPSFaults()
testRadioGuards()
testRoute()
testGroundArt()
testGroundPages()
testSim()
print(string.format("PASS %d themes, %d frames, %d checks, %d draw calls, %d bitmap opens, %d RGB commits",count,frames,checks,draws,opens,applies))

