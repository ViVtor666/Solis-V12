-- Run from package root. Real launcher + real race storage on mock SD.
-- A small deterministic race fixture drives results, including preemption
-- and retries. At the end the two shipped games run under the real host.
local root="/WIDGETS/GlowArc/"
local file={"bld25","nit25"}
local function path(id,suffix) return root..file[id]..suffix..".dat" end
local function diskTests()
 local files,opened,writes,cut,fault={},0,0
 local ioMock={
  open=function(p,mode)
   assert(p==path(1,"A") or p==path(1,"B") or p==path(2,"A") or p==path(2,"B"))
   if mode=="r" then
    if not files[p] then return end
   elseif mode=="w" then
    if fault=="readonly" then return end
    writes=writes+1 files[p]=""
   else error("Incorrect file mode") end
   opened=opened+1 return {path=p,mode=mode}
  end,
  read=function(h,n)
   assert(h.mode=="r" and n==375)
   if fault==h.path then error("Removed") end
   if fault=="read" then return nil,"blocked" end
   return string.sub(files[h.path],1,n)
  end,
  write=function(h,d)
   assert(h.mode=="w" and #d==374)
   if fault=="write" then return nil,"full" end
   if fault=="exception" then error("I/O failure") end
   files[h.path]=string.sub(d,1,cut or #d)
   if fault=="false" then files[h.path]="" return false end
  end,
  close=function(h)
   opened=opened-1
   if fault=="close" and h.mode=="w" then files[h.path]="" return nil,"blocked" end
   h.mode=false
  end
 }
 local env=setmetatable({io=ioMock},{__index=_G})
 local m=assert(loadfile("COPY"..root.."race25.lua","t",env))()
 local function fixture(id,g,v)
  local data=string.format(id==1 and "RL1%05d" or "NS1%05d",g)
  local sum=g
  for i=1,45 do
   data=data..string.format("%08d",v)
   sum=(sum*31+v%65521)%65521
  end
  return data..string.format("%05d!",sum)
 end
 local function read(id,value,problem)
  local r,g=m.read(root,id)
  assert(#r==45 and g==(problem or false) and opened==0)
  for i=1,45 do assert(r[i]==value,"wrong record in slot "..i) end
  return r
 end
 for id=1,2 do
  local A,B=path(id,"A"),path(id,"B")
  local r=read(id,0)
  for i=1,45 do r[i]=102 end
  assert(m.write(root,id,r) and files[A]==fixture(id,0,102) and not files[B])
  local a=files[A]
  for i=1,45 do r[i]=913 end
  assert(m.write(root,id,r) and files[A]==a and files[B]==fixture(id,1,913))
  local b=files[B]
  for i=1,45 do r[i]=1004 end
  for pos=0,373 do
   cut=pos
   assert(not m.write(root,id,r) and files[B]==b)
   read(id,913)
  end
  cut=nil
  assert(m.write(root,id,r) and files[A]==fixture(id,2,1004))
  local good=files[A]
  for k=1,#good do
   files[A]=good:sub(1,k-1)..string.char(good:byte(k)+1)..good:sub(k+1)
   read(id,913)
  end
  files[A]=good.."!" read(id,913)
  files[A]=fixture(3-id,2,1004) read(id,913)
  files[A]=fixture(id,2,1005) read(id,913)
  files[A]=good
  for i=1,45 do r[i]=2022 end
  for _,kind in ipairs({"exception","readonly","write","false","close"}) do
   fault=kind assert(not m.write(root,id,r))
   files[B]=b read(id,1004)
  end
  local before=writes
  for _,kind in ipairs({A,B,"read"}) do
   fault=kind
   read(id,kind=="read" and 0 or kind==B and 1004 or 913,true)
   assert(not m.write(root,id,r) and writes==before)
  end
  fault=nil
  for _,bad in ipairs({1.5,-1,16777215,5,10,0/0,math.huge,"34",false}) do
   r[40]=bad assert(not m.write(root,id,r) and writes==before)
  end
  assert(not m.write(root,id,{1,2}) and not m.write(root,id,nil))
  files[A],files[B]=fixture(id,65534,103),fixture(id,65535,203)
  read(id,203)
  -- New high score with a lower rank must retain the rank from storage.
  for i=1,45 do r[i]=211 end
  assert(m.write(root,id,r) and files[A]==fixture(id,0,213))
  read(id,213)
  for i=1,45 do r[i]=4 end
  assert(m.write(root,id,r) and files[B]==fixture(id,1,214))
  read(id,214)
  before=writes
  assert(m.write(root,id,r) and writes==before)
  env.io=false read(id,0,true) assert(not m.write(root,id,r))
  env.io=ioMock read(id,214)
  for i=1,45 do r[i]=16777214 end
  assert(m.write(root,id,r))
  read(id,16777214)
 end
 assert(opened==0)
 print("PASS race SD. All short writes, every byte corrupted, I/O errors, title isolation, grade/points, wrap, 45 slots per game")
end
diskTests()

local h=assert(loadfile("TESTS/launcher.lua"))("career")
local tap,frame,many,home,at=h.tap,h.frame,h.many,h.home,h.at
local db,env=h.db,h.env
local scripts={root.."blade.lua",root.."drift.lua"}
local original=env.loadScript
local function seen(txt)
 local all=table.concat(h.labels()," ")
 assert(string.find(all,txt,1,true),txt.." absent from "..all)
end
local finish,stale
local function fixture()
 return function()
  return {
   new=function(seed,mode,spec,op,kit)
    assert(mode==4 and op<=15 and op>=1)
    return {mode=mode,spec=spec,op=op,kit=kit or 1,brief=not stale,score=0}
   end,
   step=function(s,u,dt)
    assert(s.rankText and type(s.session)=="boolean" and s.unlocked>=s.op)
    if finish then
     s.score,s.medal=finish[1],finish[2]
     s.result,s.failed,s.brief=not not s.medal,not s.medal,true
     finish=nil
    elseif s.brief then
     if u.next then
      if s.result and s.op<15 then s.op=s.op+1 else s.brief=false end
      s.result,s.failed,s.resultSaved=nil,nil,nil
     elseif u.C then s.kit=s.kit%3+1
     elseif u.A or u.B then s.op=(s.op-1+(u.A and -1 or 1))%s.unlocked+1 end
    end
   end,
   draw=function(s)
    assert(s.op<=s.unlocked and s.rankText and type(s.session)=="boolean")
    if s.result then assert(s.resultSaved) end
   end
  }
 end
end
env.loadScript=function(p,m)
 if p==scripts[1] or p==scripts[2] then return fixture end
 return original(p,m)
end
local w
local function boot(n,op,spec)
 w=h.restart()
 h.launch(n,4,spec or 1) at("play")
 assert(w.s.op==op and w.s.brief and w.s.unlocked>=op)
end
local function clear(pts,medal,delta,session)
 local s=w.s
 local before=h.stats()
 if s.brief then tap(6) end
 assert(not s.brief and not s.resultSaved)
 finish={pts,medal}
 frame() at("play")
 assert(s.brief and s.session==session)
 if medal then assert(s.resultSaved and s.result and not s.failed)
 else assert(s.failed and not s.resultSaved and not s.result) end
 many(10)
 assert(h.stats()==before+delta)
end
for n,name in ipairs({"REDLINE","NIGHT SHIFT"}) do
 w=h.restart()
 h.selectTitle(n) tap(6) at("guide")
 assert(w.mode==4) seen(name) seen("Race 1 of 15")
 tap(4) seen(name) seen("3 Kit") tap(4)
 tap(2) assert(w.mode==1)
 tap(1) assert(w.mode==4)
 tap(1) assert(w.mode==3)
 tap(2) assert(w.mode==4)
 h.press(6) many(14) at("ready")
 h.lift(6) many(4) at("play") assert(w.s.brief and w.s.rankText=="NEW")
 tap(2) assert(w.s.op==1)
 tap(3) assert(w.s.kit==2)
 h.press(6) many(6) assert(not w.s.brief)
 h.lift(6) tap(4) at("pause") seen("RACE  1 / 15")
 h.press(6) many(12) at("ready") h.lift(6) at("play")
 assert(w.s.kit==2 and w.s.brief and w.s.op==1)
 clear(9999,nil,0,false)
 tap(5) home()
 boot(n,1)
 for op=1,15 do
  assert(w.s.op==op and w.s.unlocked==op and w.s.rankText=="NEW")
  clear(n*100+op,"A",1,false)
  assert(w.s.rankText=="RANK A    "..(n*100+op))
  assert(w.s.unlocked==math.min(op+1,15))
  if op<15 then tap(6) assert(w.s.brief) end
 end
 tap(5) home()
 assert(db[path(n,"A")] and db[path(n,"B")] and not db[root.."arc22A.dat"])
 for i=1,72 do assert(w.best[i]==0) end
 boot(n,15,2) assert(w.s.rankText=="NEW")
 tap(2) assert(w.s.op==1)
 tap(3) tap(6) tap(4) at("pause") tap(6) many(10) at("play")
 assert(w.s.op==1 and w.s.kit==2 and w.s.spec==2)
 clear(654,"B",1,false)
 tap(5) home()
 for _,r in ipairs({{300,"S",1,"S",654},{788,"C",1,"S",788},{100,"B",0,"S",788}}) do
  boot(n,15,2) tap(2)
  clear(r[1],r[2],r[3],false)
  assert(w.s.rankText=="RANK "..r[4].."    "..r[5])
  tap(5) home()
 end
 -- NoSave sessions share unlocks in RAM but never leak into disk records.
 h.opts.NoSave=1
 boot(n,1)
 clear(800,"S",0,true)
 tap(5) home() h.launch(n,4,3) assert(w.s.op==2 and w.s.unlocked==2)
 tap(5) home()
 h.opts.NoSave=0 h.update() many(8) h.launch(n,4,1) at("play")
 assert(w.s.op==15)
 tap(2) assert(w.s.rankText=="RANK A    "..(100*n+1))
 tap(5) home()
 -- An unsuccessful write stays visibly session-only. The same score on a
 -- retry can commit it later without requiring a new high score.
 h.readOnly(true) boot(n,15,3) clear(512,"A",0,true) tap(5) home()
 h.readOnly(false) h.launch(n,4,3)
 assert(w.s.session and w.s.rankText=="RANK A    512")
 clear(500,"C",1,false)
 boot(n,15,3)
 assert(w.s.rankText=="RANK A    512" and not w.s.session)
 tap(6) frame(33) at("pause") tap(4) at("play")
 local before=h.stats()
 finish={8888,"S"}
 h.setLink(1) frame() home() finish=nil
 h.setLink(0) many(6) home()
 assert(h.stats()==before)
 boot(n,15,3) assert(w.s.rankText=="RANK A    512")
 tap(5) home()
 h.setMissing(root.."race25.lua")
 boot(n,1) assert(w.s.session)
 clear(284,"A",0,true) tap(5) home()
 h.setMissing(nil)
 stale=true w=h.restart() h.launch(n,4,1) at("err") tap(5) home() stale=false
 print("PASS host",name,"15 stages, all vehicles, held keys, kit retry, score and grade merge, SD recovery, NoSave, RF loss")
end
env.loadScript=original
local total,frames,peak,draws=h.stats()
print("Fixture writes",total,"frames",frames,"peak instructions",peak,"peak draws",draws)
if (...)=="host-only" then debug.setmetatable("",h.originalStrings) return end
-- Real campaigns, same radio inputs, no substituted game module.
for n=1,2 do
 boot(n,15,1)
 assert(w.s.brief and w.s.unlocked==15)
 tap(1) assert(w.s.op==14)
 assert(w.s.rankText=="RANK A    "..(n*100+14))
 tap(2) assert(w.s.op==15)
 local kit=w.s.kit
 tap(3) assert(w.s.kit~=kit) kit=w.s.kit
 tap(6) many(3) assert(not w.s.brief)
 tap(4) at("pause") tap(6) many(9) at("play")
 assert(w.s.brief and w.s.op==15 and w.s.kit==kit)
 tap(5) home()
end
-- Drive the first race of each release with only physical radio inputs.
-- The pilot samples the path/curve state. No positions or scores are set.
local function raceOne(n)
 local r=h.restart()
 h.selectTitle(n) tap(6) at("guide")
 assert(r.mode==4) seen("Race 1 of 15")
 tap(6) many(11) at("play")
 local s=r.s
 assert(s and s.op==1 and s.unlocked==1 and s.brief)
 local sw,axes=h.sw,h.axes
 local before=h.stats()
 tap(6) at("play") assert(not s.brief)
 for tick=1,1250 do
  local turn
  if n==1 then
   local phase=(s.z+s.v*.2+s.shift)*2*math.pi/s.size
   local bend=s.sign*s.scale*(.57*math.sin(phase*3)+.42*math.sin(phase*5))
   local pad=math.floor((s.z-6.04)/12+1)*12+6
   local x=((pad//12*7+2+pad//48+s.offset)%3-1)*.60
   local target=x*math.min(1,math.max(0,(11-(pad-s.z))/6))
   turn=(bend*s.v*s.v*.088+(target-s.x)*3-.24*s.vx+.24*s.x)/2.82
   axes[3]=1024
   sw[21]=s.z%24>9 and s.z%24<9.9
  else
   local k=(s.i+4)%100*2
   local heading=math.atan(s.path[k+2]-s.y,s.path[k+1]-s.x)
   local diff=(heading-s.h+math.pi)%(2*math.pi)-math.pi
   turn=diff*1.35
   axes[3]=860
   sw[15]=math.abs(diff)>.31 and s.v>55
   sw[18]=math.abs(diff)<.09 and s.v>49 and s.charge>28
  end
  turn=math.min(1,math.max(-1,turn))
  axes[1]=math.floor(turn*991+.5)+(turn>0 and 33 or -33)
  frame(5) at("play")
  if s.brief then break end
 end
 assert(s.result and s.resultSaved and not s.session,s.reason or s.why or "not clear")
 assert(s.unlocked==2 and s.op==1 and s.score>0 and s.medal)
 local best="RANK "..s.medal.."    "..s.score
 assert(s.rankText==best)
 sw[15],sw[18],sw[21]=false,false,false
 axes[1],axes[3]=0,-1024
 many(8) assert(h.stats()==before+1)
 tap(6) assert(s.op==2 and s.rankText=="NEW" and s.brief)
 tap(5) home()
 local fresh=h.restart()
 h.launch(n,4,1) at("play") assert(fresh.s.op==2)
 tap(1) assert(fresh.s.op==1 and fresh.s.rankText==best)
 tap(5) home()
 print("PASS real stick-input race",n,best,"mission 2 unlock, one write and reboot")
end
for n=1,2 do
 db[path(n,"A")],db[path(n,"B")]=nil,nil
 raceOne(n)
end
debug.setmetatable("",h.originalStrings)
print("PASS shipped racers, real mode 4 briefing / selection / loadout / launch / pause / retry / back")
