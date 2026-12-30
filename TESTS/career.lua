-- From the extracted package root, run lua TESTS/career.lua.
-- The pilot observes the flight, then drives four physical stick axes,
-- both wheels, SA / SB / SC / SD and the front keys through the radio host.
-- All scores use a private memory card. No game state is edited.
local follow=(...)=="follow"
local pilot=assert(loadfile("TESTS/pilot.lua"))()
local h=assert(loadfile("TESTS/launcher.lua"))("career")
local db,root,axes,sw=h.db,h.root,h.axes,h.sw
local flares=0
local function oldSlot(g,base)
 local sum=g
 local data=string.format("AG2%05d",g)
 for i=1,45 do
  local v=base+i
  sum=(sum*31+v)%65521
  data=data..string.format("%08d",v)
 end
 return data..string.format("%05d!",sum)
end
-- Generation wrap. Every old chapter has a score. None should bypass
-- a mission in Dead Air. The other eight modes should keep their bests.
local older,newer=oldSlot(65535,3000),oldSlot(0,5000)
local oldA,oldB=root.."arc21A.dat",root.."arc21B.dat"
local A,B=root.."arc22A.dat",root.."arc22B.dat"
db[oldA],db[oldB]=older,newer
local function retained(w)
 assert(db[oldA]==older and db[oldB]==newer,"2.1 files changed")
 for i=1,27 do
  if i<19 or i>21 then assert(w.best[i]==5000+i,"legacy slot "..i) end
 end
end
local function axis(x,dead)
 local sign=x<0 and -1 or x>0 and 1 or 0
 return math.floor(.5+sign*(dead+math.abs(x)*(1024-dead)))
end
local function drive(w,i,dt)
 local u={}
 pilot(w.s,u,i)
 axes[1],axes[2]=0,0
 axes[3],axes[4]=axis(u.p,64),axis(u.r,33)
 -- The card records outward polarities of + and -, with SC down at 7.
 axes[5],axes[6]=axis(math.max(-u.y,0),94),-axis(math.max(u.y,0),94)
 sw[7]=not w.s.brief and u.C or false
 sw[8],sw[9]=not sw[7],false
 sw[3],sw[12]=u.slow,u.fast
 sw[4]=follow
 -- A single front key at a time, even when the abstract pilot requests
 -- simultaneous cannon and missile fire. Give a ready missile one tick.
 local k
 if w.s.brief then k=u.A and 15 or u.B and 18
 elseif u.level then k=18
 elseif u.b and w.s.cd<=0 and w.s.lock>=.9 then k=27
 elseif u.a then k=24
 elseif u.b then k=27 end
 for id=15,30,3 do sw[id]=id==k end
 h.frame(dt)
 assert(w.leftDir==1 and w.rightDir==-1 and w.keys[10]==7)
 if w.u.C then
  assert(sw[7] and not sw[8] and w.u.y==0 and not sw[21])
  flares=flares+1
 end
end
local function release()
 for i=1,6 do axes[i]=0 end
 for id in pairs(sw) do sw[id]=nil end
 h.frame()
end
-- Match actual LCD submissions against the story in playing order, including
-- Rook's unselectable flyby between the first two waves of Cold Echo.
local function cueSheet(script)
 local list={n=0,ticks=0}
 local function append(group)
  for _,line in ipairs(group) do list[#list+1]=line end
 end
 for i,group in ipairs(script.beats) do
  append(group)
  if i==1 and script.ace then append(script.ace) end
 end
 return list
end
-- Read the installed scripts independently. The HUD must convey the whole
-- mission and result with the sticks centred and before another key press.
local scripts,expected={},0
for op=1,15 do
 scripts[op]=dofile("COPY"..root..string.format("ops/op%02d.lua",op))
 expected=expected+#cueSheet(scripts[op])
end
local function readCard(s)
 local pair=s.result and scripts[s.op].debrief or scripts[s.op].summary
 local i=1
 for _,label in ipairs(h.labels()) do
  if label==pair[i] then i=i+1 end
 end
 assert(i==3,"Missing or reversed card text in operation "..s.op)
end
local shortest=math.huge
local function readRadio(s,list,dt)
 if s.brief then readCard(s) end
 local line=s.say and s.speaker.."|"..s.say
 if line~=list.current then
  if list.current then
   shortest=math.min(shortest,list.ticks)
   assert(list.ticks>=249,"Less than 2.5 seconds on screen: "..list.current)
  end
  list.current,list.ticks=line,0
  if line then
   list.n=list.n+1
   assert(list[list.n]==line,"Unexpected caption in operation "..s.op..": "..line)
  end
 end
 if not line then return end
 if s.cursor==2 and s.leg==#scripts[s.op].beats then
  if s.op==13 then assert(s.dishes==0,"Radio before jammer destruction")
  elseif s.op==14 then assert(s.foes[1].hp<=0,"Radio before HQ destruction")
  elseif s.op==15 then assert(s.active==0,"Radio before final blow") end
 end
 local who,words=false,false
 for _,label in ipairs(h.labels()) do
  if label==s.speaker then who=true end
  if label==s.say then words=true end
 end
 assert(who and words,"Missing call sign or caption on LCD: "..line)
 list.ticks=list.ticks+dt
end
local function verify(w,spec,op)
 local slot=27+(op-1)*3+spec
 local grade=({C=1,B=2,A=3,S=4})[w.s.medal]
 assert(w.s.resultSaved and not w.volatile and grade)
 assert(w.best[slot]==w.s.score*10+grade,"score / grade "..slot)
 local total=0
 for i=27+spec,72,3 do total=total+w.best[i]//10 end
 assert(total==w.best[18+spec],"campaign sum "..spec)
 local count=h.stats()
 assert(count==(spec-1)*15+op,"missing or duplicate write")
 assert(#db[count%2==1 and A or B]==500,"incomplete snapshot")
 retained(w)
end
local wins,retries,captions=0,0,0
for spec=1,3 do
 local w=h.restart()
 retained(w)
 assert(w.best[18+spec]==0)
 if spec==1 then
  for i=28,72 do assert(w.best[i]==0) end
  assert(h.stats()==0)
 end
 h.launch(3,1,spec)
 h.at("play")
 axes[5],axes[6]=1024,-1024 h.frame()
 assert(w.leftDir==1 and w.rightDir==-1 and w.u.y==0)
 axes[5],axes[6]=0,0 h.many(2)
 if spec>1 then
  assert(w.s.op==15 and w.s.unlocked==15 and w.s.rank=="NEW")
  h.tap(3)
 end
 local name=w.s.plane
 local before=retries
 -- Three different update intervals also change the order in which
 -- missiles arrive relative to a rendered frame.
 local dt=({5,3,7})[spec]
 for op=1,15 do
  local win=false
  for round=1,6 do
   h.at("play")
   local s=w.s
   assert(s.op==op and s.brief and not s.result and s.spec==spec)
   if round%2==0 then h.tap(6) end
   local cues=cueSheet(scripts[op])
   for i=1,16000 do
    drive(w,i,dt)
    if not s.done then readRadio(s,cues,dt) end
    if s.done or s.result then break end
   end
   release()
   if s.result then
    assert(not cues.current and cues.n==#cues,"Incomplete radio in operation "..op)
    captions=captions+cues.n
    verify(w,spec,op)
    h.many(16)
    assert(s.brief and s.result,"Result advanced without player input")
    readCard(s)
    h.tap(1)
    if op==15 then h.at("over") assert(s.win)
    else h.at("play") assert(s.unlocked>=op+1 and s.op==op+1) end
    wins=wins+1 win=true
    break
   end
   assert(s.done,"unresponsive mission "..op)
   retries=retries+1
   h.tap(6) h.many(10)
  end
  assert(win,name.." unable to finish operation "..op)
 end
 assert(captions==spec*expected,"Missing campaign captions")
 print(string.format("%s 15/15 at %d ms, %d retries, %d points, %d/%d captions, 30 briefing/result cards",name,dt*10,retries-before,w.best[18+spec],captions-(spec-1)*expected,expected))
end
local w=h.restart()
retained(w)
for slot=28,72 do assert(w.best[slot]>0,"missing chapter "..slot) end
local writes,frames,peak,calls=h.stats()
assert(wins==45 and writes==45)
-- Remove the last byte from the newest snapshot, retaining all but the
-- last aircraft's final mission. A reboot must select the prior slot.
db[A]=string.sub(db[A],1,499)
w=h.restart()
retained(w)
for i=28,71 do assert(w.best[i]>0) end
assert(w.best[72]==0 and h.stats()==45)
h.launch(3,1,3)
assert(w.s.op==15 and w.s.unlocked==15 and w.s.rank=="NEW")
debug.setmetatable("",h.originalStrings)
assert(flares>0,"Campaign replay never released a flare on SC")
print(string.format("PASS %d SC down flare presses with no yaw or key 3 during combat",flares))
print(string.format("PASS %d ordered scripted captions with call sign and text on the mocked LCD, shortest %.2f s (goal 2.50 s)",captions,shortest*.01))
print(string.format("PASS 2.1 import, %d clears and writes, reboot and rollback. %d host refreshes, ~%d peak VM instructions, %d mocked LCD calls",wins,frames,peak,calls))
