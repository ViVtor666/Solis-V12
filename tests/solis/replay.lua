-- Desktop-only checks for the shipped Solis3 Lua widget.
-- From the repository or release root: lua tests/solis/replay.lua .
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
local uiAt={}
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
  local raw=assert(loadfile(path(file),mode or "t",env))
  if file==folder.."nav.lua" or file==folder.."scope.lua" then
    return function(text,...)
      local function audit(x,y,str,...)
        uiAt[x..","..y]=str
        return text(x,y,str,...)
      end
      return raw(audit,...)
    end
  end
  return raw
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
  uiAt={}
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
local function connect(w,four)
  rssi=94
  for k,v in pairs({RQly=100,["1RSS"]=-62,["2RSS"]=-65,RSNR=9,RFMD=8,TPWR=100,FM="AIR*",RxBt=4.12,Curr=1.5,Capa=42,GPS={lat=1.0,lon=1.0},Sats=13,GSpd=9,Hdg=65,GAlt=35}) do values[k]=v end
  if four then values.GPS.lon,values.RxBt,values.Capa,values.GSpd=-1,16.4,5,0 end
  frame(w,20)
  check(not w.d.lost and w.d.fmDisarmed and not w.d.vista and w.nav.valid,"live transition failed")
end
local function near(x,y,eps,label)
  check(type(x)=="number" and math.abs(x-y)<=eps,label.." expected "..tostring(y)..", got "..tostring(x))
end
-- Each test uses the shipped main and nav, including their real paint paths.
local function got(x,y,s)
  eq(uiAt[x..","..y],s,"label at "..x..","..y)
end
local function activate(w)
  values.FM,values.ch5="AIR",1024
  frame(w)
  return w.nav.run
end
local function land(w,dt)
  values.FM,values.ch5="AIR*",-1024
  frame(w,dt)
  check(w.nav.summary and not w.nav.active,"not a frozen flight")
end
local function testRecord()
  for slot=1,12 do
    local w=create(slot)
    connect(w)
    press(w,2)
    got(26,6,"GPS NAV")
    check(w.nav.pre,"preflight fix never armed")
    local startLat=values.GPS.lat
    stale.GPS,stale.Sats,stale.GAlt=true,true,true
    local r=activate(w)
    check(not r.lat,"invented airborne GPS observation")
    eq(r.homeLat,startLat,"stale sample exactly at arm lost origin")
    eq(r.base,35,"altitude baseline")
    stale={}
    values.GPS.lat=startLat+200/111195
    values.GAlt,values.GSpd,values.RQly=68,114.9,12
    frame(w,100)
    got(213,116,"SPEED KM/H")
    got(213,130,"114.9")
    got(213,46,"200")
    got(213,88,"33")
    check(w.d.low==2,"12% warning suppressed")
    values.GSpd,values.RQly=6.8,100
    frame(w)
    got(213,130,"6.8")
    values.GPS.lat=startLat+3/111195
    frame(w,120)
    values.GAlt=36
    frame(w)
    local q=r.avgLQ
    near(q,(100+12+100+100+100)/5,0.001,"100ms-bin avg")
    local count=r.lqCount
    values.RQly=2
    stale.RQly=true
    frame(w,15)
    eq(r.lqCount,count,"included stale LQ")
    stale.RQly=nil
    values.RQly=100
    if slot%2==1 then
      stale.GPS=true
      frame(w,160)
    end
    local function packMean(bins)
      return tostring(math.floor(100-88/bins+.5))
    end
    local bins=(slot%2==1) and 10 or 9
    local num=packMean(bins)
    land(w)
    got(10,119,"AVG LQ  %")
    got(10,133,num)
    got(10,173,"200")
    got(116,173,"33")
    got(222,173,"114.9")
    press(w,2)
    got(26,6,"FLIGHT MAP")
    got(213,32,"RANGE  m")
    got(213,46,"200")
    got(213,74,"MAX ALT  m")
    got(213,88,"33")
    got(213,116,"TOP KM/H")
    got(213,130,"114.9")
    got(104,223,"AVG LQ "..packMean(bins+2).."%")
    if slot%2==1 then got(11,34,"LAST FIX") end
    rssi=0
    frame(w)
    press(w,2)
    got(213,130,"114.9")
    got(104,223,"AVG LQ "..packMean(bins+2).."%")
    rssi=99
    stale={}
    values.RQly=86
    values.GSpd=0
    frame(w,40)
    local second=activate(w)
    eq(second.avgLQ,86,"LQ mixed across flights")
    eq(second.maxSpeed,0,"speed mixed across flights")
    eq(second.homeLat,values.GPS.lat,"old Home retained")
    check(second~=r and w.nav.pack.arms==2 and w.nav.pack.maxSpeed==114.9,"leg not reset or pack was cleared")
    land(w)
  end
  print("PASS 12 themes: live 114.9 -> 6.8, summary/map TOP 114.9, stale final fix, recall, new pack")
end
local function testGaps()
  local w=create(9)
  connect(w)
  values.GPS.lat=1.00001
  stale.FM=true
  frame(w)
  values.ch5=1024
  values.GPS.lat=1.00002
  frame(w)
  stale.FM=nil
  stale.GPS=true
  local r=activate(w)
  eq(r.homeLat,1.00001,"asynchronous FM / GPS")
  stale.GPS=nil
  values.GSpd=11.8
  frame(w)
  near(r.dist,1.11195,0.05,"pre-arm origin")
  land(w)
  press(w,2)
  got(213,130,"11.8")
  for _,reason in ipairs({"age","sats","zero","lost","fs","model","noFM","stalled","wrongGPS"}) do
    w=create(9)
    connect(w)
    if reason=="age" then stale.GPS=true frame(w,160)
    elseif reason=="sats" then values.Sats=4 frame(w)
    elseif reason=="zero" then values.GPS.lat,values.GPS.lon=0,0 frame(w)
    elseif reason=="lost" then rssi=0 frame(w) rssi=95
    elseif reason=="fs" then values.FM="!FS!" frame(w)
    elseif reason=="model" then info.filename="another.yml" stale.GPS=true frame(w,110)
    elseif reason=="noFM" then stale.FM=true frame(w,160)
    elseif reason=="stalled" then now=now+250
    elseif reason=="wrongGPS" then values.GPS=123 frame(w) end
    stale={}
    values.GPS={lat=1,lon=1}
    values.Sats=14
    r=activate(w)
    frame(w,80)
    check(r.lat and not r.homeLat and not r.dist and not r.maxAlt,reason.." invented Home")
    land(w)
    press(w,2)
    got(11,34,"NO HOME")
    got(213,46,"--")
    got(213,130,"9.0")
  end
  local g,k,spd=fields.GPS,fields.Sats,fields.GSpd
  fields.GPS,fields.Sats,fields.GSpd=nil,nil,nil
  w=create(9)
  rssi=90
  values.RQly,values.FM=89,"AIR*"
  values.GPS,values.Sats,values.GSpd={lat=1,lon=1},14,58
  frame(w)
  fields.GPS,fields.Sats=g,k
  frame(w,110)
  check(w.nav.pre,"missed discovery")
  r=activate(w)
  check(r.homeLat and not r.maxSpeed,"missing velocity should be empty")
  fields.GSpd=spd
  frame(w,110)
  near(r.maxSpeed,58,.01,"late GSpd")
  values.GSpd=500
  stale.GSpd=true
  frame(w)
  eq(r.maxSpeed,58,"recorded stale speed")
  land(w)
  press(w,2)
  got(213,130,"58.0")
  print("PASS staggered sensors, cold discovery, no false Home across nine invalidation cases, no stale speed")
end
local function testMisc()
  for _,p in ipairs({{4,18.52},{5,36},{6,10.9728},{7,10},{8,16.09344}}) do
    fields.GSpd.unit=p[1]
    local w=create(1)
    connect(w)
    values.GSpd=10
    local r=activate(w)
    near(r.maxSpeed,p[2],.0001,"unit conversion")
  end
  fields.GSpd.unit=nil
  register("Alt")
  local w=create(3)
  connect(w)
  values.Alt=2
  stale.GAlt=true
  frame(w,160)
  local r=activate(w)
  eq(r.base,2,"baro origin missing")
  values.Alt,values.GAlt=11,1300
  stale.GAlt=nil
  frame(w)
  near(r.maxAlt,9,.01,"mixed altitude sources")
  w=create(9)
  connect(w)
  stale.RQly=true
  r=activate(w)
  land(w)
  check(r.avgLQ==nil,"invented missing RQly")
  eq(w.nav.pack.lqCount,1,"stale LQ overwrote the single live connection sample")
  got(10,133,"100")
  press(w,2)
  got(104,223,"AVG LQ 100%")
  w=create(9)
  stale.RQly=true
  connect(w)
  activate(w)
  land(w)
  got(10,133,"--")
  press(w,2)
  got(104,223,"AVG LQ --")
  w=create(9)
  connect(w)
  r=activate(w)
  values.RQly=20
  for i=1,9 do frame(w,1) end
  eq(r.lqCount,1,"frame rate counted multiple times")
  frame(w,1)
  eq(r.avgLQ,60,"LQ bins inconsistent")
  rssi=0
  frame(w,50)
  eq(r.avgLQ,60,"LQ averaged lost data")
  rssi=98
  values.FM="!FS!"
  frame(w,50)
  eq(r.avgLQ,60,"LQ averaged failsafe")
  print("PASS units, baro fallback, absent/stale LQ, rapid callbacks, loss and failsafe")
end
testRecord()
testGaps()
testMisc()
local function testReady()
  local function seen(expected)
    for _,s in pairs(uiAt) do if s==expected then return end end
    error("not displayed: "..expected)
  end
  local w=create(9)
  connect(w)
  press(w,2)
  seen("HOME READY")
  values.Sats=3
  frame(w)
  seen("WAIT FIX")
  values.Sats=12
  stale.GAlt=true
  frame(w)
  seen("HOME READY")
  stale.GPS,stale.Sats=true,true
  values.Alt=8
  frame(w)
  stale.Alt=true
  local r=activate(w)
  eq(r.base,8,"baro sent between GPS frames")
  stale.GPS,stale.Sats=false,false
  frame(w)
  stale.GPS,stale.Sats=true,true
  values.Alt=21
  stale.Alt=false
  frame(w)
  eq(r.maxAlt,13,"baro sent between GPS frames in flight")
  got(213,88,"13")
  land(w)
  press(w,1)
  press(w,3)
  got(10,119,"AVG LQ  %")
  press(w,2)
  got(213,116,"TOP KM/H")
  got(213,88,"13")

  w=create(9)
  connect(w)
  stale.GAlt=true
  frame(w,160)
  stale.GAlt=nil
  values.GAlt=111
  r=activate(w)
  eq(r.base,111,"first fresh height at ARM missed")
  values.GAlt=135
  frame(w)
  near(r.maxAlt,24,.01,"launch height")
  land(w)
  w=create(9)
  connect(w)
  stale.GAlt=true
  frame(w,160)
  r=activate(w)
  check(r.homeLat and not r.base,"guessed missing height")
  stale.GAlt=nil
  values.GAlt=100
  frame(w)
  check(r.maxDist==0 and not r.maxAlt,"rebaselined altitude midair")
  land(w)
  press(w,2)
  got(213,46,"0")
  got(213,88,"--")
  print("PASS HOME READY, separate baro frames, first GAlt at ARM, missing altitude, SW1 -> SW3 -> SW2")
end
testReady()
-- Synthetic 04:32 profile, with no coordinates or log data from the pilot.
local function flight272()
  local w=create(9)
  connect(w)
  press(w,2)
  values.GSpd=0
  local r=activate(w)
  suppress=true
  for i=1,2719 do
    local f=math.sin(math.pi*i/2720)
    values.GPS.lat=1+200*f/111195
    values.GPS.lon=1+(200/(math.cos(math.rad(1))*111195))*f*math.sin(i/24)
    values.GAlt=35+33*f
    values.GSpd=i==1260 and 114.9 or (i>=2680 and 6.8 or 8+20*f)
    values.RQly=i%10==1 and 70 or 100
    stale.GPS=i>=2700
    frame(w)
  end
  suppress=false
  land(w)
  eq(r.seconds,272,"flight time")
  got(222,173,"114.9")
  press(w,2)
  local reported=uiAt["213,130"]
  print("04:32 | summary 114.9 | map "..uiAt["213,116"].." "..reported)
  got(11,34,"LAST FIX")
  got(213,130,"114.9")
  eq(r.avgLQ,97,"expected average over 2720 LQ windows")
  got(104,223,"AVG LQ 97%")
  got(213,88,"33")
  check(r.maxDist>250 and r.tail<=48,"lost peak or exceeded point budget")
end
flight272()
-- Synthetic 4S flight. Assert displayed strings, including legitimate zero
-- degrees bearing, against expected readings independent of the run table.
local function testAllFields()
  local function seenAtY(y,s)
    for key,text in pairs(uiAt) do
      if key:match(","..y.."$") and text==s then
        check(true,"found "..s)
        return
      end
    end
    check(false,"missing "..s.." on row "..y)
  end
  local function position(lat,tag)
    got(9,200,lat)
    got(111,200,"1.00000W")
    seenAtY(200,tag)
  end
  local function live(clock,lat,distance,height,speed,bearing,cell,lq)
    got(26,6,"GPS NAV")
    got(131,6,"SAT 14")
    seenAtY(6,clock)
    got(12,165,"25m")
    got(213,46,distance)
    got(213,88,height)
    got(213,130,speed)
    got(213,158,"TO HOME")
    got(213,172,bearing)
    position(lat,"GPS")
    got(8,223,cell)
    got(98,223,lq)
  end
  local function summary()
    got(9,23,"00:20")
    got(10,93,"14.40")
    got(116,93,"3.60")
    got(222,93,"17.5")
    got(10,133,"95")
    got(116,133,"-78")
    got(222,133,"47")
    got(10,173,"45")
    got(116,173,"15")
    got(222,173,"45.0")
    position("0.99996N","FIX 00:19")
  end
  local function recalledMap()
    got(26,6,"FLIGHT MAP")
    got(131,6,"SAT 15")
    seenAtY(6,"00:20")
    got(12,165,"25m")
    got(213,46,"45")
    got(213,88,"15")
    got(213,130,"45.0")
    got(213,158,"TO HOME")
    got(213,172,"0")
    position("0.99996N","FIX 00:19")
    got(8,223,"MIN 3.60V/c")
    got(104,223,"AVG LQ 95%")
  end
  local metres={10,22.5,35,45,42,31,19,7,-5,-17,-25,-24,-19,-14,-10,-7,-5,-5,-5}
  for slot=1,12 do
    local w=create(slot,"TEST4S")
    w.options.Cells=4
    connect(w,true)
    press(w,2)
    activate(w)
    for i,m in ipairs(metres) do
      values.GPS.lat=1+m/111195
      values.GSpd=math.abs(m-(metres[i-1] or 0))*3.6
      values.Hdg=i>4 and i<12 and 180 or 0
      values.Sats=i<17 and 14 or 15
      values.GAlt=35+math.min(15,3*i,2*(19-i))
      values.RQly=i%2==1 and 90 or 100
      values["1RSS"],values["2RSS"]=i==4 and -78 or -67,-82
      values.RxBt=i==4 and 14.4 or 15.2
      values.Curr=i==4 and 17.5 or 8
      values.Capa=5+math.floor(47*i/19)
      frame(w,100)
      if i==4 then
        live("00:04","1.00040N","45","12","36.0","180","3.60V/c","LQ 100%")
      elseif i==11 then
        live("00:11","0.99978N","25","15","28.8","0","3.80V/c","LQ 90%")
      end
    end
    land(w,100)
    summary()
    press(w,2)
    recalledMap()
    rssi=0
    frame(w)
    press(w,3)
    summary()
    press(w,2)
    recalledMap()
  end
  print("PASS 12 themes: all 9 flight metrics, both bearings, timers, position, SAT, scale and footers, offline recall")
end
testAllFields()
local function test415()
  local function label(s)
    for x,v in pairs(uiAt) do if v==s then check(true,s) return end end
    check(false,"missing label "..s)
  end
  -- The GPS tick precedes the first fresh DISARM frame, not vice versa.
  local w=create(9)
  connect(w)
  press(w,2)
  got(213,46,"-62")
  got(213,88,"35")
  got(213,130,"9.0")
  got(213,172,"0")
  label("HOME READY")
  label("ALT + SPD OK")
  values.Sats=0
  frame(w)
  stale.FM=true
  values.Sats=14
  values.GPS.lat=1.00001
  frame(w)
  stale.GPS,stale.FM,stale.GAlt=true,nil,true
  frame(w)
  local r=activate(w)
  eq(r.homeLat,1.00001,"GPS before FM")
  eq(r.base,35,"launch height when GPS leads")
  stale={}
  values.GPS.lat=1.00001+18/111195
  frame(w)
  stale.GPS,stale.Sats=true,true
  values.GSpd,values.GAlt=93,78
  frame(w)
  got(213,88,"43")
  got(213,130,"93.0")
  stale={GSpd=true,GAlt=true}
  frame(w)
  near(r.maxSpeed,93,.001,"staggered speed")
  near(r.maxAlt,43,.001,"staggered altitude")
  stale={GPS=true,Sats=true}
  values.GSpd,values.GAlt=444,500
  frame(w,115)
  got(213,46,"--")
  got(213,88,"--")
  got(213,130,"--")
  got(213,172,"--")
  land(w)
  got(116,173,"43")
  got(222,173,"93.0")
  press(w,2)
  got(213,158,"LAST BRG")
  got(213,172,"180")
  got(213,130,"93.0")
  -- CH5 can lead the last reported DISARM frame. A fresh-looking FM
  -- should not advance or discard the parked GPS across the switch edge.
  w=create(9)
  connect(w)
  values.ch5=1024
  values.GPS.lat=1.00006
  frame(w)
  stale.GPS=true
  r=activate(w)
  eq(r.homeLat,1,"CH5 led the new FC mode")
  -- A pending fix without confirmation cannot survive a switch change.
  w=create(9)
  rssi=96
  values.RQly,values.GPS,values.Sats=99,{lat=1,lon=2},13
  frame(w)
  stale.GPS=true
  values.FM,values.ch5="AIR*",1024
  frame(w)
  r=activate(w)
  check(not r.homeLat,"unmatched pending fix accepted")
  -- Explicitly test cold discovery, with no fresh FM until after a fix.
  w=create(9)
  rssi=96
  values.RQly,values.GPS,values.Sats,values.GAlt=99,{lat=1,lon=2},13,135
  frame(w)
  press(w,2)
  label("CHECK FM")
  stale.GPS,stale.GAlt=true,true
  values.FM="AIR*"
  frame(w)
  label("HOME READY")
  label("NO GSPD")
  r=activate(w)
  eq(r.homeLat,1,"pre-FM independent location")
  eq(r.base,135,"pre-FM independent height")
  check(not r.lat,"created nonexistent point at ARM")
  stale={}
  frame(w)
  got(213,46,"0")
  got(213,88,"0")
  got(213,130,"--")
  got(213,158,"NEAR H  m")
  got(213,172,"0.0")
  values.GPS.lat=1+1.7/111195
  values.GSpd=0
  frame(w)
  got(213,172,"1.7")
  land(w)
  press(w,2)
  got(213,130,"0.0")
  got(213,158,"LAST DIST m")
  got(213,172,"1.7")
  rssi=0
  frame(w)
  press(w,2)
  got(213,172,"1.7")
  -- A second power-up as already armed must not create a launch point.
  w=create(9)
  rssi=96
  values.RQly,values.GPS,values.Sats,values.Alt=99,{lat=1,lon=2},13,88
  frame(w)
  r=activate(w)
  check(not r.homeLat and not r.base and not r.maxDist,"no DISARM frame")
  -- Alt baseline survives absent GPS, including a late fix, never a new Home.
  w=create(9)
  connect(w)
  values.Sats=0
  values.Alt=0
  frame(w)
  press(w,2)
  label("WAIT FIX")
  r=activate(w)
  values.Alt=22
  frame(w)
  got(213,88,"22")
  values.Sats=14
  values.Alt=12
  frame(w)
  got(213,46,"--")
  got(213,88,"12")
  got(213,172,"--")
  land(w)
  got(116,173,"22")
  press(w,2)
  got(213,88,"22")
  -- No GPS sensor on the model. Barometric altitude still has a real reference.
  local g=fields.GPS
  fields.GPS=nil
  w=create(9)
  rssi=97
  values.RQly,values.FM,values.Alt=100,"AIR*",12
  frame(w)
  press(w,2)
  label("NO GPS")
  r=activate(w)
  values.Alt=21
  frame(w)
  got(213,88,"9")
  land(w)
  label("MAX ALT 9m")
  press(w,2)
  got(213,88,"9")
  got(213,130,"--")
  fields.GPS=g
  -- Barometer and GPS can both be missing or stale. No zero substitution.
  w=create(9)
  connect(w)
  press(w,2)
  stale.GAlt,stale.GSpd=true,true
  frame(w,160)
  label("NO ALT/SPD")
  got(213,88,"--")
  got(213,130,"--")
  r=activate(w)
  stale={}
  values.GSpd=4
  frame(w)
  values.Sats=0
  values.GSpd=700
  frame(w)
  check(r.maxSpeed==4 and not r.maxAlt,"invalid fix rejected incorrectly")
  print("PASS GPS diagnostics, GPS-first, delayed peaks, near Home, old bearing, independent barometer and missing sources")
end
test415()

-- Inspect the new foreground, including unit and row choices on a frozen fix.
local function testFinder421()
  register("TRSS")
  register("TQly")
  for slot=1,12 do
    local w=create(slot)
    press(w,4)
    got(34,9,"QUAD FINDER")
    got(10,200,"NO GPS FIX")
    got(9,26,"--")
    press(w,1)
    connect(w)
    values.TRSS,values.TQly=-105,93
    values.GPS.lat,values.GPS.lon=-12.125,163.875
    for i=1,8 do frame(w,20) end
    local r=activate(w)
    for i=1,22 do frame(w,20) end
    land(w,20)
    check(r.fixTime and r.lat and r.lon,"synthetic fix missing")
    press(w,4)
    got(9,26,"-105")
    got(10,62,"TRSS")
    got(116,171,"93")
    got(9,200,"12.12500S")
    got(111,200,"163.87500E")
    got(10,139,"-8s")
    for i=1,10 do values.TRSS=-105+i*4 frame(w,25) end
    got(58,62,"RISING")
    for i=1,8 do values.TRSS=-65-i*4 frame(w,25) end
    got(58,62,"FADING")
    rssi=0
    frame(w,25)
    got(9,26,"12.12500")
    got(9,46,"163.87500")
    got(103,30,"S")
    got(115,50,"E")
    got(10,68,"LAST GPS FIX")
    got(116,157,"FIX AGE")
    got(234,200,"FLIGHT MAP")
    check(not w.aux.live,"offline fix leaked live data")
    frame(w,810)
    got(10,139,"WAITING FOR RF")
    eq(w.nav.run,r,"viewing the fix replaced the flight")
    rssi=95
    values.TRSS=-72
    for i=1,10 do frame(w,25) end
    got(9,26,"-72")
    values.SW4=1024
    for i=1,13 do frame(w) end
    values.SW4=-1024
    frame(w)
    got(31,62,"RECOVERED")
    got(222,171,"-72")
    got(116,171,"93")
    values.TRSS=-32
    frame(w,200)
    got(222,171,"-72")
    press(w,4)
    got(10,62,"TRSS")
    check(not w.aux.found,"resume retained finish screen")
  end
  print("PASS 12 Finder layouts, live trace, frozen fix, loss age, reacquisition and manual finish")
end
testFinder421()
-- Real page activations, 10 Hz telemetry. From first link to unplug:
-- idle 10s + fly 20s + idle 9s + fly 15s + idle 9s = 63s.
-- Capa at those boundaries is 0 / 3 / 63 / 66 / 96 / 99 mAh.
local function testPackSession()
  local w=create(9,"TEST4S")
  w.options.Cells=4
  rssi=96
  values.RQly,values["1RSS"],values["2RSS"]=100,-62,-92
  values.FM,values.RxBt,values.Curr,values.Capa="AIR*",16.4,1.2,0
  values.GPS,values.Sats,values.GAlt,values.GSpd={lat=1,lon=-2},14,35,0
  frame(w)
  local start=now
  local p=w.nav.pack
  check(p and p.t0==start and p.arms==0,"waiting for ARM to start the pack record")
  for i=1,95 do
    values.Capa=(i+15)//30
    frame(w)
  end
  press(w,3)
  got(9,23,"00:09")
  got(222,133,"3")
  check(not w.nav.active and not w.nav.run,"preflight report fabricated a flight")
  press(w,1)
  values.RQly,values.Curr,values.RxBt=80,10.8,15.8
  local first=activate(w)
  for i=1,199 do
    local f=math.min(i,200-i)/100
    values.GPS.lat=1+125*f/111195
    values.GAlt,values.GSpd=35+20*f,45
    values["1RSS"]=i==100 and -78 or -67
    values.RxBt,values.Curr=i==60 and 13.6 or 15.2,i==60 and 21.6 or 10.8
    values.Capa=3+(3*i+5)//10
    frame(w)
  end
  values.GPS.lat,values.GAlt,values.GSpd=1,35,0
  values.RQly,values["1RSS"]=100,-62
  values.RxBt,values.Curr,values.Capa=15.6,1.2,63
  land(w)
  eq(first.seconds,20,"first flight time")
  eq(p.arms,1,"first motor start count")
  got(9,23,"00:30")
  got(222,133,"63")
  got(10,173,"125")
  got(116,173,"20")
  got(222,173,"45.0")
  -- A one-second radio interruption cannot count the last cached values
  -- as live. The aircraft is moved six metres before the next launch.
  for i=1,89 do
    local lost=i>=19 and i<=28
    local f=math.min(1,i/60)
    rssi=lost and 0 or 96
    values.GPS.lat,values.GAlt=1+6*f/111195,35+3*f
    values.RxBt,values.Curr=lost and 11 or 15.6,lost and 90 or 1.2
    values.Capa=lost and 500 or 63+(i+15)//30
    frame(w)
    if i==28 then
      eq(p.seconds,31,"report clock ran on missing telemetry")
      eq(p.used,64,"missing telemetry added capacity")
    end
  end
  check(w.nav.pack==p and p.t0==start and p.arms==1,"short outage split a pack")
  values.RxBt,values.Curr=14.4,7.2
  local second=activate(w)
  check(second~=first and w.nav.pack==p and p.arms==2,"restart mixed flight and pack lifetime")
  near(second.homeLat,1+6/111195,1e-7,"second launch kept the wrong Home")
  for i=1,149 do
    local f=math.min(i,150-i)/75
    values.GPS.lat=1+(6+36*f)/111195
    values.GAlt,values.GSpd=38+27*f,17.28
    values.Capa=66+(i+2)//5
    if i>=149 then values.GPS.lat,values.GAlt,values.GSpd=1+6/111195,38,0 end
    frame(w)
  end
  values.RxBt,values.Curr,values.Capa=14.9,1.2,96
  land(w)
  eq(second.seconds,15,"second flight time")
  near(second.maxDist,36,.05,"old flight range leaked into map")
  near(second.maxSpeed,17.28,.01,"old flight speed leaked into map")
  got(9,23,"00:54")
  got(222,133,"96")
  -- Leave the summary while the battery is still connected.
  press(w,1)
  for i=3,88 do
    values.Capa=96+(i+15)//30
    frame(w)
  end
  press(w,3)
  local last=now
  eq(last-start,6300,"invalid replay duration")
  local function allSegments()
    got(9,23,"01:03")
    got(10,55,"2 ARMS  00:35")
    eq(p.armCS,3500,"ground time counted as armed")
    got(10,93,"13.60")
    got(116,93,"3.40")
    got(222,93,"21.6")
    -- 621 valid time bins, 200 at LQ 80 and the rest at 100.
    got(10,133,"94")
    got(116,133,"-78")
    got(222,133,"99")
    got(10,173,"125")
    got(116,173,"27")
    got(222,173,"45.0")
    got(9,200,"1.00005N")
    got(111,200,"2.00000W")
  end
  allSegments()
  rssi=0
  values.RxBt,values.Capa,values.Curr=16.7,0,80
  values.GPS.lat=2
  for i=1,100 do frame(w) end
  press(w,3)
  allSegments()
  check(w.nav.pack==p and p.arms==2 and p.endAt==last,"offline recall changed the pack endpoint")
  press(w,1)
  press(w,3)
  allSegments()
  press(w,2)
  got(213,46,"125")
  got(213,88,"27")
  got(213,130,"45.0")
  got(104,223,"AVG LQ 94%")
  local breaks=0
  for i=1,p.tail do if not p.joins[i] then breaks=breaks+1 end end
  check(p.tail<=48 and breaks>=2,"flight legs connected across a ground move")
  -- A real replacement: prolonged disarmed outage, fresh voltage and
  -- a zero capacity counter. No GPS yet on the new battery.
  values.GPS,values.Sats,values.GSpd,values.GAlt=nil,nil,nil,nil
  values.Curr,rssi=1.2,96
  frame(w)
  local nextStart=now
  for i=1,88 do
    values.Capa=(i+15)//30
    frame(w)
  end
  press(w,3)
  local fresh=w.nav.pack
  check(fresh and fresh.t0==nextStart and fresh.arms==0,"replacement battery did not reset the clock")
  check(not fresh.lat and not fresh.maxDist and not fresh.maxAlt and not fresh.maxSpeed,"GPS history crossed a battery change")
  got(9,23,"00:09")
  got(10,93,"16.70")
  got(222,93,"1.2")
  got(10,133,"100")
  got(116,133,"-62")
  got(222,133,"3")
  print("PASS whole pack: two flights, ground consumption, RF gap, unplug, SW3 recall, new 4S")
end
testPackSession()


local function testPackEdges()
  local w=create(1,"PACK")
  w.options.Cells=4
  connect(w,true)
  values.RxBt,values.Capa=14.9,105
  frame(w)
  local p=w.nav.pack
  eq(p.used,100,"first nonzero Capa counted as consumption")
  local function dropout(cs,v,c)
    rssi=0
    frame(w,5)
    rssi=97
    values.RxBt,values.Capa=v,c
    frame(w,cs)
  end
  dropout(55,16.1,105)
  eq(w.nav.pack,p,"voltage rebound split the record")
  frame(w,250)
  dropout(55,16.1,0)
  eq(w.nav.pack,p,"single counter dropout split the record")
  values.Capa=106
  frame(w)
  eq(p.used,101,"counter rebound double counted mAh")
  dropout(950,16.1,106)
  eq(w.nav.pack,p,"increasing counter lost on long ground reconnect")
  values.Capa=105
  frame(w)
  frame(w)
  values.Capa=107
  frame(w)
  eq(p.used,102,"rounding error doubled capacity")
  values.Capa=0
  activate(w)
  frame(w)
  values.Capa=30
  frame(w,50)
  eq(p.used,132,"confirmed counter restart lost the previous leg")
  local mark=p.armCS
  rssi=0
  frame(w)
  frame(w,1200)
  eq(p.armCS,mark,"loss invented armed time")
  check(w.nav.active and not w.nav.finished,"loss declared disarm")
  press(w,3)
  check(w.nav.partial and w.nav.active,"partial recall not available")
  rssi=95
  frame(w)
  check(w.nav.active and w.nav.pack==p and p.arms==1,"in-flight reconnect started a new record")
  eq(p.armCS,mark,"reconnection added the missing interval")
  land(w)
  values.RxBt=0
  frame(w)
  local last=p.endAt
  for i=1,10 do frame(w) end
  eq(p.endAt,last,"USB continued a removed pack")
  eq(w.nav.pack,p,"USB cleared saved report")
  values.RxBt,values.Capa=16.5,140
  frame(w)
  check(w.nav.pack~=p and not w.nav.run and w.nav.pack.used==0,"live USB replacement failed")
  p=w.nav.pack
  values.RxBt,values.Capa=14.7,202
  frame(w)
  dropout(110,16.6,0)
  check(w.nav.pack~=p and w.nav.pack.arms==0,"rapid replacement lacked a fresh record")
  p=w.nav.pack
  info.filename="new-model.yml"
  frame(w,120)
  check(w.nav.pack~=p and w.nav.pack.used==0,"model change mixed packs")
  print("PASS reconnect, Capa reset, brief voltage rebound, missing ARM duration, USB, quick swap and model change")
end
testPackEdges()

local function testLinkScreen()
  local function rows(mode,q,b,p,loss)
    got(34,9,"LINK CHECK")
    got(10,55,mode)
    got(9,25,loss)
    got(9,84,q)
    got(9,121,b)
    got(9,158,p)
  end
  local function chart(r)
    -- Compare every painted column to an independent walk from newest to oldest.
    local byX={}
    for _,s in ipairs(ops) do
      local n,x,y,c=s:match("^mask (%d+) (%d+) (%d+) (%d+)")
      if n then
        local width,height=string.unpack("<I2I2",masks[tonumber(n)])
        x,y=tonumber(x),tonumber(y)
        if width==4 and height>=12 and x>=75 and y>=72 and y<178 then
          check(x<=311 and (311-x)%4==0,"off-grid sample")
          local col=byX[x] or {}
          if height==105 then
            eq(y,72,"flag offset")
            col.flag=c
          else
            local row=(y-72)//37+1
            check(not col[row] and row<=3 and y+height<=72+37*row,"stroke overflow")
            col[row]=true
          end
          byX[x]=col
        end
      end
    end
    local lost,gap
    for j=0,59 do
      local i=(r.head-j-1)%60+1
      local col=byX[311-4*j] or {}
      if j<r.count then
        eq(col[1] or false,not not r.lq[i],"quality shifted")
        eq(col[2] or false,not not r.rssi[i],"RSSI shifted")
        eq(col[3] or false,not not r.pwr[i],"power shifted")
        if r.loss[i]>0 or r.events[i]>0 then
          check(col.flag and (lost==nil or lost==col.flag),"missing loss marker")
          lost=col.flag
        elseif r.gap[i]>0 then
          check(col.flag and (gap==nil or gap==col.flag),"missing gap marker")
          gap=col.flag
        else check(not col.flag,"extra flag") end
      else check(next(col)==nil,"invented history") end
    end
    return lost,gap
  end
  for slot=1,12 do
    local w=create(slot)
    press(w,5)
    rows("LIVE  /  30s","--","--","--","--")
    press(w,1)
    connect(w,true)
    activate(w)
    for j=1,65 do frame(w,50) end
    values.RQly,values["1RSS"],values["2RSS"],values.TPWR=12,-110,-84,1000
    frame(w,50)
    rssi=0
    frame(w,50)
    frame(w,50)
    rssi=96
    values.RQly,values["1RSS"],values["2RSS"],values.TPWR=98,-60,-86,25
    frame(w,50)
    frame(w,50)
    frame(w,100)
    frame(w,50)
    land(w,20)
    press(w,5)
    local r=w.linkLog.last
    rows("FLIGHT  /  30s","12","-84","1000","1.00")
    got(10,201,"DROPS 1")
    local red,amber=chart(r)
    check(red and amber and red~=amber,"no visible distinction between loss and gap")
    press(w,5)
    rows("LIVE  /  30s","98","-60","25","0.00")
    chart(w.linkLog.live)
    stale["1RSS"],stale["2RSS"],stale.TPWR=true,true,true
    frame(w,50)
    rows("LIVE  /  30s","98","--","--","0.00")
    chart(w.linkLog.live)
    press(w,5)
    rows("FLIGHT  /  30s","12","-84","1000","1.00")
    chart(r)
  end
  print("PASS SW5 12 themes: wrap, loss and gap markers, extrema, sparse samples, live and frozen readings")
end
testLinkScreen()

print("PASS "..frames.." frames, "..checks.." checks")
