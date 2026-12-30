-- Test from extracted package root.
local root="/WIDGETS/GlowArc/"
local folder="COPY"..root
assert(io.open(folder.."fpv/main.lua","rb")):close()
local now,frames,tones,lights=0,0,0,0
local sw,axes,labels,pad={},{0,0,-1024,0,0,0},{},{}
local modelName,internal,external,link="ARCADE",0,0,0
local missing,broken,unavailable
local ctl=root.."skyctl.dat"
local function seeded() return {[ctl]="SL1+-7!"} end
local db,writes,readonly=seeded(),0,false
local env=setmetatable({SMLSIZE=0,SWITCH=4,BOOL=2,LED_STRIP_LENGTH=7},{__index=_G})
env._G=env
env.model={
 getInfo=function() return {name=modelName} end,
 getModule=function(n) return {Type=n==0 and internal or external} end
}
env.getTime=function()return now end
env.getRSSI=function()return link end
local ids={ail=1,ele=2,thr=3,rud=4,s1=5,s2=6}
env.getFieldInfo=function(name)return {id=ids[name]} end
env.getValue=function(id)return axes[ids[id] or id] end
env.getSwitchValue=function(id)
 if id==unavailable then return nil end
 return sw[id] or false
end
env.playTone=function(hz,duration)
 -- GlowFly explicitly stops the motor sound with duration zero.
 assert(hz and duration and hz>0 and duration>=0)
 tones=tones+1
end
env.setRGBLedColor=function(i,r,g,b)
 assert(i>=0 and i<=6 and r>=0 and g>=0 and b>=0 and r<=255 and g<=255 and b<=255)
 pad[i]=r+g+b
 return true
end
env.applyRGBLedColors=function()lights=lights+1 end
env.io={
 open=function(path,mode)
  assert(path==root.."bld25A.dat" or path==root.."bld25B.dat" or
         path==root.."nit25A.dat" or path==root.."nit25B.dat" or path==ctl or path==root.."arc22A.dat" or path==root.."arc22B.dat" or
         (mode=="r" and (path==root.."arc21A.dat" or path==root.."arc21B.dat")))
  if mode=="r" then
   if db[path] then return {path,mode} end
  elseif mode=="w" and not readonly then return {path,mode} end
 end,
 read=function(h,n) assert(h[2]=="r") return string.sub(db[h[1]],1,n) end,
 write=function(h,data)
  assert(h[2]=="w") if h[1]~=ctl then writes=writes+1 end db[h[1]]=data
 end,
 close=function(h)h[2]=false end
}
env.loadScript=function(path,mode)
 assert(mode=="t")
 if path==missing then return nil,"test missing script" end
 if string.sub(path,1,#root)==root then return loadfile("COPY"..path,"t",env) end
 error("unexpected path "..path)
end
env.Bitmap={
 open=function(path)
  if path~=missing then return path end
 end,
 getSize=function(image)
  if image==broken then return 0,0 end
  return 320,240
 end
}
local draws=0
local function mark() draws=draws+1 end
env.lcd={
 RGB=function(r,g,b) return math.floor(r)*65536+math.floor(g)*256+math.floor(b) end,
 drawText=function(x,y,label)
  assert(type(x)=="number" and type(y)=="number" and label)
  labels[#labels+1]=tostring(label)
  mark()
 end,
 drawBitmap=function(b,x,y)assert(b and x and y)mark()end,
 drawFilledRectangle=function(x,y,w,h,c)assert(x and y and w and h and c)mark()end,
 drawFilledTriangle=mark,drawLineWithClipping=mark,drawFilledCircle=mark
}
-- Match builds that register string.* but omit the string metatable.
local originalStrings=debug.getmetatable("")
debug.setmetatable("",nil)
local launcher=assert(loadfile(folder.."main.lua","t",env))()
local opts={}
for _,item in ipairs(launcher.options) do opts[item[1]]=item[3] end
assert(opts.SkyBrake==3 and opts.SkyBoost==12 and opts.SkyTrack==4)
local keys={15,18,21,24,27,30}
for i,id in ipairs(keys) do assert(opts[launcher.options[i][1]]==id) end
local w
local function reset()
 w=launcher.create({w=320,h=240},opts)
end
local peak,maxcalls,memPeak,loads=0,0,0,0
local stats={{0,0,0},{0,0,0},{0,0,0}}
local function frame(dt,event)
 now=now+(dt or 5)
 labels={} draws=0 frames=frames+1
 local count=0
 local function hook() count=count+100 end
 if debug and debug.sethook then debug.sethook(hook,"",100) end
 launcher.refresh(w,event)
 if debug and debug.sethook then debug.sethook() end
 assert(not w.debug,tostring(w.debug))
 if w.state=="load" or w.state=="ready" then loads=math.max(loads,count) end
 if w.state=="play" then
  peak=math.max(peak,count) maxcalls=math.max(maxcalls,draws)
  local t=stats[w.sel]
  t[1],t[2]=math.max(t[1],count),math.max(t[2],draws)
 end
end
local function many(n)
 for i=1,n do frame() end
end
local function press(i)sw[keys[i]]=true frame()end
local function lift(i)sw[keys[i]]=false frame()end
local function tap(i)press(i) lift(i)end
local function at(state)
 assert(w.state==state,"expected "..state..", got "..tostring(w.state).." in #"..w.sel.." at frame "..frames.." "..table.concat(labels," "))
end
local function home()
 at("home")
 assert(not w.game and not w.s and not w.sub and not w.chunk and not (w.a and w.a.world))
end
local function selectTitle(n)
 home()
 for i=1,4 do if w.sel==n then break end tap(2) end
 assert(w.sel==n)
end
local function guide(n,mode,spec)
 if n==3 then axes[3]=0 elseif axes[3]==0 then axes[3]=-1024 end
 selectTitle(n) tap(6) at("guide")
 if n==4 then return end
 if n==3 and w.cal and opts.NoSave==1 then tap(5) at("guide") end
 for i=1,3 do if w.mode==(mode or 1) then break end tap(2) end
 for i=1,2 do if w.spec==(spec or 1) then break end tap(3) end
 assert(w.mode==(mode or 1) and w.spec==(spec or 1))
end
local function launch(n,mode,spec)
 guide(n,mode,spec) tap(6) many(11)
end
local function exit()
 tap(w.sel==3 and not w.s.brief and 1 or 4) at("pause") tap(5) home()
end
local function fail()
 at("err")
 assert(not w.s and not w.game and not w.chunk)
 tap(5) home()
end
-- The physical-input campaign replay reuses this exact widget harness.
-- No saved game or host file is touched. Standalone tests continue below.
if (...)=="career" then
 return {
  root=root,db=db,axes=axes,sw=sw,frame=frame,many=many,tap=tap,
  press=press,lift=lift,guide=guide,selectTitle=selectTitle,home=home,
  opts=opts,env=env,pad=pad,
  setLink=function(n) link=n end,
  setMissing=function(path) missing=path end,
  readOnly=function(yes) readonly=yes end,
  update=function() launcher.update(w,opts) end,
  launch=launch,at=at,originalStrings=originalStrings,
  labels=function() return labels end,
  restart=function()
   if w then launcher.background(w) end
   for id in pairs(sw) do sw[id]=nil end
   for i=1,6 do axes[i]=0 end
   reset() many(8) home()
   return w
  end,
  stats=function() return writes,frames,peak,maxcalls end
 }
end
-- Power, RF and focus guards. A held key must not open a page on recovery.
reset()
sw[30]=true
many(9) home() lift(6)
modelName="FLY" many(3) home() assert(w.cold)
modelName="ARCADE" internal=1 frame() assert(w.cold)
internal=0 external=1 frame() assert(w.cold)
external=0 link=1 frame() assert(w.cold)
link=0 unavailable=15 frame() assert(w.cold)
unavailable=nil axes[2]=nil frame() assert(w.cold)
axes[2]=0 w.zone.w=280 frame() assert(w.cold)
frame(5,0) assert(not w.cold)
w.zone.w=320
opts.ActionB=14 launcher.update(w,opts) frame() assert(w.problem)
opts.ActionB=0 launcher.update(w,opts) frame() assert(w.problem)
opts.ActionB=18 launcher.update(w,opts) frame() assert(not w.problem)
press(1) many(15) assert(w.sel==4) lift(1)
press(2) many(15) assert(w.sel==1) lift(2)
axes[1]=1000 many(7) assert(w.sel==2)
axes[1]=-1000 many(7) assert(w.sel==2)
axes[1]=0 frame() axes[1]=-1000 frame() assert(w.sel==1)
axes[1]=0 frame()
press(6) many(8) at("guide") lift(6) tap(5) home()
print("Launcher guards, switch conflicts, switch edges, roll centering OK")
for n=1,3 do
 for m=1,3 do
  guide(n,m,1) tap(4) assert(w.tips)
  tap(4) assert(not w.tips) tap(5) home()
 end
end
axes[3]=1000 launch(2,3,2) at("ready")
axes[3]=-1024 frame() at("play") assert(w.s.choose)
tap(2) tap(3) assert(w.s.rev and w.s.stage==2)
axes[3]=512 frame() assert(not w.s.choose) axes[3]=-1024 exit()
-- Verify physical hold indicators, invalid bindings isolated to the
-- flight game, and defaults restored for old widgets with empty slots.
local function textShown(message)
 assert(string.find(table.concat(labels," "),message,1,true),message)
end
opts.SkyBrake=15
launcher.update(w,opts) frame() assert(not w.problem and w.skyProblem)
guide(3) tap(6) at("guide") textShown("Check SkyBrake") tap(5)
launch(1) at("play") exit()
opts.SkyBrake=11
launcher.update(w,opts) frame() assert(w.skyProblem)
opts.SkyBrake,opts.SkyBoost=6,9
launcher.update(w,opts) frame() assert(not w.skyProblem)
guide(3)
sw[6]=true frame() textShown("BRAKE ON") assert(w.u.slow and not w.u.fast)
sw[9]=true frame() textShown("BOOST CUT") assert(w.u.slow and not w.u.fast)
sw[6]=false frame() textShown("BOOST ON") assert(w.u.fast and not w.u.slow)
sw[9]=false frame() assert(not w.u.slow and not w.u.fast)
unavailable=9 tap(6) at("guide") textShown("Check SkyBrake / SkyBoost") tap(5)
unavailable=nil
opts.SkyBrake,opts.SkyBoost=0,0
launcher.update(w,opts) frame()
assert(w.keys[7]==3 and w.keys[8]==12)
opts.SkyBrake,opts.SkyBoost=3,12
for mode=1,3 do
 launch(3,mode,1) at("play") assert(w.s.brief)
 tap(5) home()
end
launch(3) tap(6) assert(w.s.weapon=="HAMMER")
axes[3]=-1024 tap(1) assert(w.s.brief and not w.s.center)
axes[3]=64 frame() assert(w.s.center and w.u.p==0)
axes[3]=0
tap(1) tap(1) tap(6) many(15) at("play") assert(w.s.weapon=="HAMMER") exit()
print("Nine field guides, high-throttle course selection guard and missile choice on retry OK")
for n=1,3 do
 guide(n)
 press(1) many(6) assert(w.mode==(n==3 and 3 or 4)) lift(1)
 tap(2) assert(w.mode==1)
 press(3) many(6) assert(w.spec==2) lift(3)
 tap(3) assert(w.spec==3) tap(3) assert(w.spec==1)
 press(6) many(12) at("ready")
 press(1) lift(6) many(5) at("ready")
 lift(1) frame() at("play")
 assert(not w.u.A and not w.u.a)
 press(1) assert(w.u.A and w.u.a)
 frame() assert(not w.u.A and w.u.a==(n~=3)) lift(1)
 axes[1],axes[2],axes[3],axes[4]=1024,-1024,1024,20
 frame()
 if n==3 then
  assert(w.u.r==0 and w.u.p==1 and w.u.y==0 and w.u.cx==1 and w.u.cy==-1)
  axes[3],axes[4]=-1024,1024
  frame() assert(w.u.r==1 and w.u.p==-1)
 else assert(w.u.r==1 and w.u.p==-1 and w.u.t==1 and w.u.y==0) end
 axes={0,0,n==3 and 0 or -1024,0,0,0}
 local pause=n==3 and 1 or 4
 many(14) press(pause) at("pause")
 local state=w.s
 local saved={}
 for k,v in pairs(state) do saved[k]=v end
 many(11) lift(pause) at("pause")
 for k,v in pairs(saved) do assert(state[k]==v,"paused field changed: "..k) end
 tap(pause) at("play") assert(w.s==state)
 frame(42) at("pause")
 tap(6) many(8) at("play") assert(w.s~=state)
 exit()
 launch(n) at("play")
 launcher.background(w) home()
 for i=1,6 do assert(pad[i]==0) end
 press(6) many(3) home() lift(6)
 launch(n) at("play")
 link=9 frame() home() link=0 many(3)
end
selectTitle(1) launch(1) axes[1]=1024 exit() many(4) assert(w.sel==1)
axes[1]=0 frame() axes[1]=1024 frame() assert(w.sel==2)
axes[1]=0 frame()
print("All 3 arcade games: release lock, play, pause, focus loss, retry, RF loss and cleanup OK")
-- Finish a real Blade Circuit survival run with the throttle down.
local function lose()
 launch(1,3,1) at("play")
 assert(w.s.mode==3 and w.s.craft==1)
 for i=1,550 do frame() if w.state~="play" then break end end
 at("over")
 assert(w.s.score>0 and w.best[7]>=w.s.score and w.best[1]==0)
end
lose()
local best=w.best[7]
assert(writes==1 and not w.volatile)
many(25) assert(writes==1) tap(6) many(10) at("play") exit()
reset() many(8) assert(#w.best==72 and w.best[7]==best)
local old=tones
opts.Mute=1 opts.NoLED=1 opts.NoSave=1 opts.InvPitch=1
reset() many(8)
local commits=lights
assert(w.best[7]==0)
launch(3) axes[3]=1024 many(5) assert(w.u.p==-1)
axes[3]=0 exit()
assert(tones==old and lights==commits and writes==1)
opts.InvPitch=0
reset() many(8) lose() assert(w.volatile and writes==1)
tap(5) home()
db=seeded() readonly=true opts.NoSave=0 reset() many(8)
lose() assert(w.volatile and writes==1)
tap(5) home() readonly=false
opts.Mute=0 opts.NoLED=0
print("Game over, retry, save/reload, session best, read-only SD, mute and pitch inversion OK")
-- Exercise every guide combination, including the non-default craft art.
-- Inject a completed score into the final step to isolate host indexing.
db=seeded() reset() many(8)
for n=1,3 do
 for m=1,3 do
  for c=1,3 do
   launch(n,m,c) at("play")
   assert(w.s.mode==m and (w.s.spec or w.s.craft)==c)
   local slot=((n-1)*3+m-1)*3+c
   assert(w.best[slot]==0)
   if n==3 and m==1 then exit()
   else
    if n==3 then tap(1) end
    w.game.step=function(s) s.score=slot*100 s.done="FINISH" end
    frame() at("over") many(3)
    assert(w.best[slot]==slot*100,"bad mode index "..slot)
    tap(5) home()
   end
  end
 end
end
reset() many(8)
for i=1,72 do
 local expected=(i<=18 or (i>21 and i<=27)) and i*100 or 0
 assert(w.best[i]==expected,"wrong score after reboot "..i)
end
print("All 27 mode and craft selections, isolated personal bests and reboot OK")
-- Inject the debrief produced by Sky Lance on each chapter clear.
-- Keep the real game.step, result screen and host persistence logic.
local function chapter(c,op,score)
 assert(w.s.op==op and w.s.spec==c and w.s.brief)
 local count=writes
 w.s.result,w.s.brief,w.s.medal=true,true,"A"
 w.s.score,w.s.op,w.s.wait=score,op,.55
 w.s.unlocked=math.max(w.s.unlocked,math.min(15,op+1))
 many(14) at("play")
 local slot=28+(op-1)*3+c-1
 assert(writes==count+1,"chapter save count "..writes.." at "..slot)
 assert(w.best[slot]==score*10+3 and not w.volatile)
 local total=0
 for j=28+c-1,72,3 do total=total+w.best[j]//10 end
 assert(w.best[18+c]==total,"incorrect combined campaign score")
 return w.best[slot]
end
launch(3) at("play")
assert(w.s.op==1 and w.s.unlocked==1)
local first=chapter(1,1,123)
assert(w.best[29]==0 and w.best[31]==0)
exit()
reset() many(8)
assert(w.best[28]==first)
guide(3) textShown("Op 2 of 15") tap(5) home()
launch(3) at("play")
assert(w.s.op==2 and w.s.unlocked==2)
tap(2) assert(w.s.op==1) tap(3) assert(w.s.op==2)
for i=2,15 do
 chapter(1,i,122+i)
 tap(1)
 if i<15 then at("play") assert(w.s.op==i+1 and w.s.brief)
 else at("over") assert(w.s.win) end
end
tap(5) home()
reset() many(8)
for i=1,15 do
 local k=28+(i-1)*3
 assert(w.best[k]>0 and w.best[k+1]==0 and w.best[k+2]==0)
end
guide(3) textShown("15 of 15 clear") tap(5) home()
launch(3) at("play")
assert(w.s.op==15 and w.s.unlocked==15)
exit()
launch(3,1,2) at("play")
assert(w.s.op==15 and w.s.unlocked==15 and w.s.rank=="NEW")
tap(3) assert(w.s.op==1)
chapter(2,1,333)
assert(w.best[28]==first and w.best[29]>0 and w.best[30]==0)
exit()
-- Retry a lower-scoring run with a better rank, then a higher score
-- with a worse rank. A third replay that improves neither must not write.
launch(3,1,2)
assert(w.s.op==15 and w.s.unlocked==15)
tap(3) assert(w.s.op==1)
local count=writes
for i,row in ipairs({{100,"S",3334},{511,"B",5114},{300,"C",5114}}) do
 w.s.result,w.s.medal,w.s.score,w.s.wait=true,row[2],row[1],.48
 many(14)
 assert(w.best[29]==row[3] and w.best[20]==row[3]//10)
 assert(writes==count+math.min(2,i))
 tap(2) assert(w.s.op==1 and not w.s.result)
end
tap(4) at("pause") tap(6) many(10) at("play")
assert(w.s.op==1 and w.s.unlocked==15)
tap(1)
w.s.score=8000 w.s.time=.01
frame() at("over")
assert(not w.s.win and w.best[29]==5114 and writes==count+2)
tap(5) home()
-- End the final wave of an operation through the real step function.
launch(3,1,3) tap(3) tap(1)
assert(not w.s.brief and w.s.leg==1)
w.s.leg=#w.s.ops[1][5] w.s.next=.01 w.s.calls=nil
frame() many(55) at("play")
assert(w.s.result and w.s.resultSaved and w.s.unlocked==15)
assert(w.s.medal=="A" and w.best[30]==w.s.score*10+3 and w.best[21]==w.s.score)
exit()
reset() many(8)
assert(w.best[28]==first and w.best[29]==5114 and w.best[30]>0)
launch(3,1,3) assert(w.s.op==15)
-- A retry on a non-final chapter keeps the aircraft, mission and kit.
tap(2) tap(2) tap(6) assert(w.s.op==13)
local kit=w.s.kit
tap(1) tap(1) tap(6) many(10) at("play")
assert(w.s.op==13 and w.s.unlocked==15 and w.s.spec==3 and w.s.kit==kit and w.s.brief)
exit()
print("Sky Lance chapter autosave, rank and score improvements, unlock, completion, failure and retry OK")
-- Check the unlock path across airframes and a failed save. Preserve
-- the complete test campaign while exercising a fresh memory card.
do
 local previous=db
 db=seeded() reset() many(8)
 launch(3,1,2) chapter(2,1,222) exit()
 reset() many(8) launch(3,1,1)
 assert(w.s.op==2 and w.s.unlocked==2)
 chapter(1,2,444) exit()
 reset() many(8) launch(3,1,3)
 assert(w.s.op==3 and w.s.unlocked==3 and w.s.rank=="NEW")
 local before=writes
 readonly=true
 w.s.result,w.s.medal,w.s.score,w.s.wait=true,"B",911,.55
 many(14)
 assert(w.s.session and w.best[36]==9112 and w.volatile)
 assert(writes==before)
 exit() launch(3,1,2)
 assert(w.s.op==4 and w.s.unlocked==4)
 exit() readonly=false
 reset() many(8) launch(3,1,1)
 assert(w.s.op==3 and w.best[36]==0)
 exit()
 opts.NoSave=1 reset() many(8) launch(3,1,1)
 assert(w.s.op==1 and w.s.unlocked==1)
 w.s.result,w.s.medal,w.s.score,w.s.wait=true,"A",451,.55
 many(14) assert(w.s.session and w.best[28]==4513 and writes==before)
 exit() launch(3,1,2) assert(w.s.op==2 and w.s.unlocked==2) exit()
 opts.NoSave=0 db=previous reset() many(8)
 print("Shared progress across aircraft and safe session-only progression OK")
end
-- Test independently reversed scroll wheels and both physical SC endpoints.
-- The card holds calibration separately from the campaign snapshots.
local function sc(id)
 sw[7],sw[8],sw[9]=id==7,id==8,id==9
end
do
 local before=writes
 for _,bad in ipairs({"","SL1+-","SL1++8!","SL1+a7!","SL1+-7!bad"}) do
  db[ctl]=bad
  axes[5],axes[6]=1024,-1024 sc(7)
  reset() many(8) guide(3)
  assert(w.cal,"untrusted wheel preset accepted")
  many(18) tap(6) at("guide")
  assert(w.cal and db[ctl]==bad,"preloaded dials changed calibration")
  tap(5) at("guide")
  tap(5) home()
 end
 db[ctl]=nil
 reset() many(8)
 for _,preset in ipairs({{-1,1,9},{1,1,9},{-1,-1,7},{1,-1,7}}) do
  local l,r,k=preset[1],preset[2],preset[3]
  axes[5],axes[6]=0,0 sc(8)
  guide(3)
  if not w.cal then tap(4) tap(3) end
  assert(w.cal)
  many(6)
  local old=db[ctl]
  axes[5]=1024*l sc(k) many(16)
  assert(db[ctl]==old)
  axes[6]=1024*r many(16)
  axes[5],axes[6]=0,0 many(5)
  assert(db[ctl]==old)
  tap(6) at("guide")
  local expected="SL1"..(l>0 and "+" or "-")..(r>0 and "+" or "-")..k.."!"
  assert(not w.cal and db[ctl]==expected,"unexpected calibration: "..tostring(db[ctl]))
  sc(8) frame() tap(5) home()
  -- After cold start and loading the last op, the first travel is inward.
  reset() many(8) guide(3)
  assert(w.leftDir==l and w.rightDir==r and w.keys[10]==k)
  axes[5],axes[6]=-l*1024,-r*1024 frame() assert(w.u.y==0)
  axes[5],axes[6]=l*1024,0 frame() assert(w.u.y==-1) textShown("S1 L  100%")
  axes[6]=r*1024 frame() assert(w.u.y==0)
  axes[5]=0 frame() textShown("S2 R  100%") assert(w.u.y==1)
  axes[5],axes[6]=l*559,0 frame() assert(w.u.y==-.5)
  axes[5],axes[6]=90,-90 frame() assert(w.u.y==0)
  sw[4]=true frame() textShown("SB TRACK") assert(w.u.trackCam)
  sw[4]=false frame() textShown("SB FREE")
  tap(6) many(11) at("play") assert(w.s.op==15)
  tap(1) many(3)
  axes[5],axes[6]=nil,nil frame() assert(w.u.y==0)
  axes[5],axes[6]=-1024*l,-1024*r frame() assert(w.u.y==0 and not w.u.C)
  axes[5],axes[6]=1024*l,0 frame() assert(w.u.y==-1)
  axes[5],axes[6]=0,1024*r sc(k) frame() assert(w.u.y==1 and w.u.C)
  frame() assert(not w.u.C and w.u.y==1)
  axes[5],axes[6]=0,0 sc(8) frame()
  assert(db[ctl]==expected and w.leftDir==l and w.rightDir==r)
  exit()
  launch(3,3,1) tap(2) at("play") assert(w.s.free)
  assert(w.leftDir==l and w.rightDir==r)
  axes[5]=l*1024 many(10) assert(w.u.y==-1 and w.s.fx<-.17)
  axes[5]=0 axes[6]=r*1024 axes[4]=1024 frame()
  assert(w.u.r==1 and w.u.y==1)
  axes[4]=0 axes[6]=0 frame() assert(w.u.y==0)
  exit()
 end
 -- A cancelled or read-only reconfiguration cannot destroy the prior
 -- mapping or divert writes intended for scores.
 local old=db[ctl]
 for _,policy in ipairs({"cancel","readonly","noSave"}) do
  readonly=policy=="readonly"
  opts.NoSave=policy=="noSave" and 1 or 0
  sc(8) reset() many(8) guide(3)
  tap(4) tap(3) many(4)
  axes[5],axes[6]=-1024,1024 sc(9) many(15)
  tap(6) assert(w.cal and db[ctl]==old)
  axes[5],axes[6]=0,0 many(3)
  if policy=="cancel" then
   tap(5) assert(w.leftDir==1 and w.rightDir==-1 and w.keys[10]==7)
  else
   tap(6) assert(w.tempCal and w.leftDir==-1 and w.rightDir==1 and w.keys[10]==9)
  end
  assert(db[ctl]==old)
  tap(5) home()
 end
 opts.NoSave=0 readonly=false sc(8) reset() many(8)
 assert(writes==before)
 print("PASS explicit S1/S2 calibration, malformed presets, both SC endpoints, four sign pairs, cold starts, op 15 and Skyway")
end
-- Unplugged sources and conflicting camera bindings are optional.
axes[5],axes[6]=nil,nil unavailable=4 guide(3)
textShown("SB N/A") textShown("S1 L  N/A")
tap(6) many(11) tap(1) at("play")
assert(w.u.y==0 and not w.u.trackCam and not w.s.brief)
press(3) assert(not w.u.C and not w.u.c) lift(3) exit()
axes[5],axes[6],unavailable=0,0,nil
opts.SkyTrack=12 launcher.update(w,opts) frame() assert(w.noTrack and not w.skyProblem)
guide(3) sw[12]=true frame() assert(w.u.fast and not w.u.trackCam) sw[12]=false tap(5)
opts.SkyTrack=9 launcher.update(w,opts) frame() guide(3)
sc(9) frame() assert(w.u.trackCam and w.noFlare) sc(8) frame() assert(not w.u.trackCam) tap(5)
opts.SkyTrack=0 launcher.update(w,opts) frame() assert(w.keys[9]==4)
-- Check targeting, sticky held-key behavior across pause and live controls.
launch(3,2,1) press(1) many(3) at("play")
assert(not w.s.brief and not w.u.a and not w.u.b) lift(1)
sw[4]=true frame() assert(w.s.trackCam and w.s.target)
local before=w.s.target
press(6) assert(w.u.next and w.s.target~=before and not w.u.lookKey)
local pin=w.s.target
many(9) assert(not w.u.next and w.s.target==pin)
lift(6) assert(w.s.target==pin)
sw[4]=false frame() assert(not w.s.trackCam)
press(4) many(3) at("play") assert(w.u.a and not w.u.b and w.s.guns)
tap(1) at("pause") tap(1) at("play")
assert(not w.u.a and not w.s.guns)
lift(4) press(4) assert(w.u.a) lift(4)
press(5) many(3) at("play") assert(w.u.b and not w.u.a and not w.u.level)
tap(1) at("pause") tap(1) at("play") assert(not w.u.b)
lift(5) press(5) assert(w.u.b) lift(5)
press(2) assert(w.u.level and not w.u.b) lift(2)
press(3) assert(not w.u.C and not w.u.c) lift(3)
exit()
print("PASS locked wheel signs, cancellation, absent sources, remapped SB, fire/pause keys and edge-only target cycling")
-- Using only live inputs, point away in each direction while holding
-- SB. The chosen contact must stay in focus but lose the weapon lock.
-- Countersteer with the opposite physical wheel and launch on alignment.
for _,sign in ipairs({1,-1}) do
 launch(3,2,1)
 sw[4]=true tap(1) many(10)
 local target=w.s.target
 axes[sign>0 and 6 or 5]=sign>0 and -1024 or 1024
 many(24)
 assert(w.s.focus==target and target.aim<.9 and w.s.lock==0)
 for i=1,60 do
  local err=target.right/target.d
  axes[5],axes[6]=err<-.03 and 1024 or 0,err>.03 and -1024 or 0
  sw[27]=target.aim>.99
  frame()
  assert(w.s.trackCam and w.s.focus==target)
  if w.s.shot>0 then break end
 end
 assert(w.s.shot>0 and w.s.homing==target)
 axes[5],axes[6]=0,0 sw[27]=false frame()
 press(4) assert(w.s.guns and w.s.trackCam) lift(4)
 sw[4]=false exit()
end
print("PASS held SB tracking through left and right yaw, loss of lock, re-aim, missile and cannon fire")
-- SC down must fire only on a fresh edge. Holding through a pause, menu or
-- reload cannot produce a second release. Both wheels remain independent.
for mode=1,2 do
 sc(7) guide(3,mode,1) textShown("SC DOWN")
 tap(4) textShown("SC FLARE")
 tap(6) many(12) assert(w.s.brief)
 tap(1) many(3) assert(not w.s.brief and not w.u.C and w.u.y==0)
 sc(8) many(3)
 for _,v in ipairs({-1024,0,1024,0,1024,0,-1024}) do
  axes[6]=v frame() assert(not w.u.C and w.u.y==(v<0 and 1 or 0))
 end
 axes[6]=0 press(3) assert(not w.u.C and not w.u.c) lift(3)
 sc(9) frame() assert(not w.u.C)
 sc(8) many(3)
 w.s.incoming=2
 w.s.lx,w.s.ly,w.s.lz=w.s.fx,w.s.fy,w.s.fz
 sw[4]=true axes[6]=-1024 sc(7) frame()
 assert(w.u.C and w.u.y==1 and w.s.trackCam and w.s.flare>7 and w.s.incoming==0)
 local cd=w.s.flare
 axes[6]=1024 many(4) assert(not w.u.C and w.u.y==0 and w.s.flare<cd)
 axes[6]=0 sc(8) many(3) sc(7) frame() assert(w.s.flare<cd)
 sw[4]=false sc(8) many(3) tap(1) at("pause") textShown("SC FLARE")
 sc(7) many(3) tap(1) at("play") frame() assert(not w.u.C)
 sc(8) many(3) sc(7) frame() assert(w.u.C) frame() assert(not w.u.C)
 tap(1) tap(6) many(11) assert(w.s.brief)
 tap(1) many(3) assert(not w.u.C and w.s.flare<=0)
 sc(8) many(3)
 unavailable=7 frame() assert(not w.u.C and w.scOff)
 sc(7) unavailable=nil many(2) assert(not w.u.C and w.s.flare<=0)
 -- Two refreshes in one 10 ms hardware tick should not lose a switch
 -- transition. A manual release also works with no incoming missile.
 sc(8) many(3) assert(w.s.incoming<=0)
 sc(7) frame(0) assert(w.s.flare<=0)
 frame() assert(w.u.C and w.s.flare>7 and w.s.decoy>0,"SC down did not manually deploy")
 frame() assert(not w.u.C)
 sc(8) exit()
end
print("PASS SC flare, campaign and Onslaught, simultaneous yaw and tracking, missile defense, cooldown, holds, pause and retry")
-- Skyway scene switches once on key press. Hold 2 to level.
launch(3,3,1) tap(2) assert(w.s.free)
axes[6]=-1024 frame() axes[6]=0 many(2) axes[6]=1024 sc(7) frame()
assert(not w.u.C and w.u.y==0) sc(8)
axes[6]=0 press(3) assert(w.u.C and w.s.y==0) lift(3)
local scene=w.s.scene
press(6) assert(w.u.next and not w.u.lookKey and w.s.scene~=scene)
local after=w.s.scene
many(7) assert(not w.u.next and w.s.scene==after)
lift(6) assert(not w.u.lookKey and w.s.scene==after)
local fx=w.s.fx
axes[1],axes[2]=1024,1024 many(10)
assert(w.s.looking and w.s.lookX>3 and w.s.lookY>1)
assert(math.abs(w.s.fx-fx)<.01 and math.abs(w.s.rz)<.01 and math.abs(w.s.fz)<.01)
axes[1],axes[2]=0,0 many(12) assert(not w.s.looking)
local speed=w.s.v
sw[12]=true many(15) assert(w.u.fast and w.s.v>speed+35)
sw[3]=true many(15) assert(w.u.slow and not w.u.fast and w.s.v<speed)
sw[3],sw[12]=false,false frame() assert(not w.u.fast and not w.u.slow)
axes[4]=1024 many(6) axes[4]=0
assert(math.abs(w.s.rz)>.3)
press(2) assert(w.u.level)
many(40) lift(2) at("play")
assert(not w.u.level and math.abs(w.s.rz)<.08 and w.s.uz>.95)
exit()
print("Skyway free flight, scene step, yaw, camera independence, brakes, boost and hold-to-level OK")
missing=root.."api.lua" reset() many(5) assert(not w.a and w.fault)
missing=nil many(6) home()
missing=root.."art1.png" w.cover=nil frame() assert(not w.cover)
missing=nil frame()
for n,file in ipairs({"blade","drift","dog"}) do
 missing=root..file..".lua" launch(n) textShown("test missing script") fail() missing=nil
end
for n,file in ipairs({"blade1.png","drift1.png","dog1.png"}) do
 broken=root..file launch(n) fail() broken=nil
 launch(n) at("play") exit()
end
missing=root.."world.lua" launch(3) fail() missing=nil
missing=root.."fpv/main.lua" launch(4) fail() missing=nil
-- Never write the old format during a partial update.
local currentLoader=env.loadScript
env.loadScript=function(path,mode)
 if path==root.."scores.lua" then return function()
  return {read=function() local t={} for i=1,45 do t[i]=0 end return t end}
 end end
 return currentLoader(path,mode)
end
reset() many(7) home() assert(not w.saved and not w.store and w.fault)
env.loadScript=currentLoader
missing=root.."scores.lua" reset() many(7) home() launch(2) at("play") exit()
missing=nil
print("Missing launcher API, cover, game scripts, broken images, scores and bundled FPV module handled")
do
 reset() many(6) launch(4) many(18) at("fpv")
 assert(w.sub and w.sub.stage==7)
 sw[4]=true press(5) many(26) at("fpv")
 sw[4]=false many(24) home() lift(5)
 launch(4) many(15) at("fpv")
 internal=2 frame() home() internal=0
 print("Bundled GlowFly Personal integration, ARM exit interlock, hold 5 and RF dropout OK")
end

-- No hidden reference to the previous game's Lua state after changing title.
reset() many(6)
local oldMem
for pass=1,6 do
 for n=1,3 do
  launch(n,pass%3+1,pass%3+1) at("play")
  if n==3 then tap(1) end
  many(50) collectgarbage("collect")
  memPeak=math.max(memPeak,collectgarbage("count"))
  stats[n][3]=math.max(stats[n][3],collectgarbage("count"))
  exit()
 end
 launch(4) many(24) at("fpv") press(5) many(24) lift(5) home()
 collectgarbage("collect") collectgarbage("collect")
 local kb=collectgarbage("count")
 if oldMem then assert(kb<oldMem+15,"retained game data after exit") else oldMem=kb end
end
-- Inject a Lua failure without depending on the particular game code.
-- Check the first frame, subsequent frames and the return path.
for _,phase in ipairs({"step","draw","brief"}) do
 launch(3) at("play")
 if phase~="brief" then tap(1) end
 w.game[phase=="brief" and "draw" or phase]=function() error(root.."dog.lua:159: test message repeated across screen rows",0) end
 local function faultFrame()
  labels={} now=now+5 launcher.refresh(w,0)
  at("err")
  local str=table.concat(labels,"")
  assert(string.find(str,"AFTERGLOW   /   2.5",1,true))
  assert(string.find(str,"SKY LANCE   /   "..phase,1,true))
  assert(string.find(str,"dog.lua:159: test message repeated across screen rows",1,true))
  assert(not string.find(str,"Check install",1,true))
  assert(string.find(str,"5   BACK",1,true))
 end
 faultFrame() faultFrame()
 tap(5) home() assert(not w.debug)
end
-- Missing mission data must identify the exact file, including on a
-- subsequent frame. Do not require a functioning gameplay renderer.
guide(3) missing=root.."ops/op15.lua" tap(6)
for i=1,10 do labels={} now=now+5 launcher.refresh(w,0) end
at("err") textShown("ops/op15.lua") textShown("5   BACK")
missing=nil tap(5) home()
launch(3) tap(1) many(25) assert(w.s.leg==1 and w.s.active==#w.s.ops[w.s.op][5][1]) exit()
print("PASS no string metatable, original line + error visible, Back and relaunch")
debug.setmetatable("",originalStrings)
print(("PASS 24 repeat launches. Desktop VM after collection, menu %.1f KiB, peak live title %.1f KiB, load ~%d instructions"):format(oldMem,memPeak,loads))
for i,name in ipairs({"Blade Circuit","Neon Drift","Sky Lance"}) do
 local t=stats[i]
 print(("%s sample peak ~%d instructions, %d draw calls, live Lua vs menu +%.1f KiB"):format(name,t[1],t[2],t[3]-oldMem))
end
print(("Launcher passed %d refreshes, sampled play peak ~%d instructions, %d LCD calls (mocked desktop)"):format(frames,peak,maxcalls))
