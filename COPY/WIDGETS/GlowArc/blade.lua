-- Blade Circuit / AfterGlow Arcade. Coordinates measured in 32 m sectors
-- along the course, lateral positions in half-widths. World events and the
-- projected deck share the same sector index, including at a lap seam.
return function(a)
 local R,L,T,B,P,D=a.rect,a.line,a.text,a.bitmap,a.blit,a.tri
 local F,min,max,abs,sin,cos=math.floor,math.min,math.max,math.abs,math.sin,math.cos
 local function C(n)return a.rgb((n>>16)&255,(n>>8)&255,n&255) end
 local ink,white,blue,gold,hot,pink,teal=C(0x100e25),C(0xfffae6),C(0x58caff),C(0xffc955),C(0xff4558),C(0xff5ca4),C(0x51ffe0)
 local deep,shadow,mint=C(0x262644),C(0x141329),C(0x44dfae)
 -- rail, shoulder, two deck tones, steel, inset strip, dark pylon, hover flash
 local paint={
  {0xffc46d,0xa04764,0x393053,0x403554,0x634569,0x874f72,0x271e42,0xff7061},
  {0xfe61b6,0x763397,0x272451,0x2c2857,0x453872,0x62459b,0x171636,0xb474ff},
  {0x68e6ff,0x3461a8,0x1d334d,0x233854,0x395779,0x4b7093,0x112139,0xa4f8ff}
 }
 for j=1,3 do for i=1,8 do paint[j][i]=C(paint[j][i]) end end
 local names={"SOL COAST","PARALLAX","FROST RING"}
 local rival={pink,gold,blue}
 local awards={10,6,3,1}
 local specs={{4.85,2.82,6.7,1.0},{5.14,2.63,5.7,1.22},{4.71,3.20,8.4,.82}}
 local length={144,168,192}
 local record={28.40,33.70,39.40}
 local function clock(t)
  local n=F(t*100+.5)
  return (n//100).."."..(n%100<10 and "0" or "")..(n%100)
 end
 local sky,course,frame,ship
 local q={}
 for i=1,16 do q[i]={} end
 local function resetArt(k,craft)
  if frame~=craft then frame=craft ship=nil end
  if k~=course then sky=nil course=k end
  if collectgarbage then pcall(collectgarbage,"collect") end
  if not sky then sky=B("blade"..k..".png") end
  if not ship then
   ship={}
   for i=1,5 do ship[i]=B("blade"..craft..i..".png") end
  end
 end
 local function bend(k,z)
  local t=z*6.2831853/length[k]
  if k==1 then return .57*sin(t*3)+.42*sin(t*5) end
  if k==2 then return .77*sin(t*4)+.39*sin(t*9) end
  return .76*sin(t*5)-.55*sin(t*3)+.21*sin(t*11)
 end
 -- Integrated curvature, normalized to fit each panoramic sky. Steering
 -- only nudges the chase camera. The skyline tracks the road.
 local function heading(k,z)
  local t=z*6.2831853/length[k]
  if k==1 then return -21*cos(t*3)-9*cos(t*5) end
  if k==2 then return -24*cos(t*4)-5*cos(t*9) end
  return -13*cos(t*5)+16*cos(t*3)-2*cos(t*11)
 end
 local function info(s,x,time,hz)
  s.notice,s.show=x,time
  if hz then a.tone(hz,64) end
 end
 -- REDLINE. Each strip is a briefing, live traffic and a finish cue.
 -- title, sky, laps, seconds, task, quota, grid size, fastest AI, briefing,
 -- instructions, opening, sector 2, halfway, approach, result.
 local legs={
  {"TEST PILOT",1,1,55,"PADS",3,0,0,
   "The Sol Cup needs a fourth pilot.",
   "Ride 3 mint pads. Finish in time.",
   "JO|I'm Jo. I built your ship.","JO|Pads fix hull and fuel boost.",
   "PAX|Pax here. Our clock runs fast.","JO|Only on the home straight.",
   "JO|You're in. Welcome to Sol."},
  {"GOLD LINE",2,1,57,"GATES",3,0,0,
   "Rue wants proof you can steer.",
   "Cross 3 gold gaps. Then finish.",
   "RUE|Rue here. Gold is your line.","JO|Aim for the moving marker.",
   "RUE|Don't chase it. Lead it.","RUE|Two more corners. Breathe.",
   "RUE|Keep that line in the heats."},
  {"FOUR WIDE",3,1,61,"RACE",2,3,4.26,
   "First heat. Four boats, two seats.",
   "Finish in the first two. Pulse on 3.",
   "KIP|I'm Kip. That's me in blue.","PAX|Watch Rue in the turns.",
   "KIP|Who's that on the outside?","JO|Five trails. Four ships.",
   "KIP|Eight? That's Dad's ship!"},
  {"BLUE ECHO",1,1,47,"LINK",4,1,4.28,
   "Kip recorded a fifth engine.",
   "Draft blue for 4 s. No need to pass.",
   "KIP|Got his tape. Get close.","JO|Tuck in behind the blue tail.",
   "PAX|A ghost lap. Ten years old.","KIP|They wiped his last split.",
   "KIP|They said he cut a gate."},
  {"TRIP WIRE",2,1,58,"PULSE",3,0,0,
   "Break into the old timing loop.",
   "Tap 3 at PULSE NOW. Clear 3 walls.",
   "PAX|Red wall ahead. Stand by.","JO|Mint pads refill the pulse.",
   "PAX|Got two sets of records.","KIP|Same day. Different times.",
   "PAX|Eight ran a full lap."},
  {"DYNAMO",3,1,60,"CARVE",6,0,0,
   "Match Eight's turns to his tape.",
   "Hold 1 and steer in turns for 6 s.",
   "JO|Carve hard on the bends.","PAX|Green fins mean it's working.",
   "KIP|He always banked late.","RUE|Listen to the replay.",
   "08|Last bend. This one's Kip's."},
  {"LIVE CARGO",1,1,44,"HULL",65,0,0,
   "Get his recorder to the pits.",
   "Finish at 65+ HP. Boost heats up.",
   "JO|Easy on the boost. Hot case.","JO|Let go of 2 to cool down.",
   "PAX|We only have one copy.","KIP|Rail sparks. Watch the hull.",
   "PAX|A second time stamp. Why?"},
  {"FLASH POINT",2,1,49,"FLASH",3,0,0,
   "Test the speed traps at full tilt.",
   "Cross 3 blue gates at 615+ KMH.",
   "PAX|Hit 2 before the blue arch.","JO|Start boosting on my cue.",
   "PAX|The clock skips at speed.","RUE|It did that in my trials.",
   "JO|They set it to skip on Eight."},
  {"WHITEOUT",3,1,32,"CLOCK",0,0,0,
   "Run on Eight's shortened clock.",
   "Each mint pad buys 2 s. Beat zero.",
   "RUE|So this was his handicap.","JO|Pads buy time. Don't miss.",
   "08|I was clear by a length!","KIP|He never got a hearing.",
   "RUE|My mother signed that call."},
  {"RIGHT OF WAY",2,1,45,"RACE",1,1,4.83,
   "Rue wants a clean head-to-head.",
   "Beat Rue. Draft, pulse, then boost.",
   "RUE|You get the inside lane.","JO|3 knocks Rue off the pace.",
   "RUE|Let's see that hull work.","JO|Last sector. Watch her burn.",
   "RUE|I'll testify at the Cup."},
  {"SIDEWINDER",1,1,45,"CHAIN",3,0,0,
   "Sync three clocks in a crosswind.",
   "Chain 3 mint pads. Avoid impacts.",
   "JO|Brace for gusts. Watch WIND.","RUE|Miss one, lose the chain.",
   "KIP|Left tower just synced.","PAX|Watch the far corner.",
   "PAX|All three agree to the tick."},
  {"RELAY ZERO",3,2,100,"RELAY",4,0,0,
   "Route the tape to the big screen.",
   "4 gold gaps AND 3 pulse walls.",
   "JO|Gold gap. Red pulse. Repeat.","RUE|Keep a pulse in reserve.",
   "PAX|The stands can see it.","KIP|They're chanting his name.",
   "JO|Officials want the raw file."},
  {"LAST PACKET",2,1,48,"PASS",4,1,4.55,
   "Kip has the original lap file.",
   "Draft blue 4 s, then beat Kip.",
   "KIP|Take the file. Then pass.","JO|One file. Two time stamps.",
   "KIP|Hear that crowd?","PAX|The judges are watching.",
   "KIP|Dad's here. Row fourteen."},
  {"MELTDOWN",1,2,79,"FLASH",6,0,0,
   "Recreate his last six splits.",
   "6 gates at 615+ KMH. Mind heat.",
   "JO|Save your boost for blue.","PAX|Cool between the gates.",
   "RUE|Same speed. Same line.","PAX|Every time stamp matches.",
   "PAX|They've reinstated Eight!"},
  {"THE LAST MILE",3,2,94,"FINAL",6,3,4.9,
   "One clear clock. Four contenders.",
   "6 gold gaps. Win the two-lap cup.",
   "RUE|No deals. May the best win.","KIP|Dad lent me his gloves.",
   "PAX|Eight's holding the flag!","JO|Last bend. Make it count.",
   "KIP|Dad says you earned it."}
 }
 local extras={
  {"STOCK","Strong hull   /   30 EN pulse"},
  {"ARC","20 EN pulse   /   costly boost"},
  {"RUSH","Fast boost   /   fragile hull"}
 }
 local pilots={"RUE","PAX","KIP"}
 local dim,cyan,wire,chill=C(0x9bafcd),C(0x82e9ff),C(0x474a73),C(0x006c89)
 local function digits(i)return (i<10 and "0" or "")..i end
 local function say(s,text,priority)
  if not text or s.air>0 and s.priority>=priority then return end
  local div=string.find(text,"|",1,true)
  s.who,s.lineText=string.sub(text,1,div-1),string.sub(text,div+1)
  s.air,s.priority=2.4,priority
 end
 local function spot(s)
  if s.mode==4 then
   return s.op==4 or s.op==13
  end
 end
 local function turn(s,z)
  if s.mode~=4 then return bend(s.map,z) end
  return s.sign*bend(s.map,z+s.shift)*s.scale
 end
 local function relay(s,i)
  if i<24 or i>=s.finish or i%24~=0 then return end
  local n=i//24
  if s.op==2 or s.op==15 or s.op==12 and n%2==1 then
   -- Moved by a station motor. Render and collision share this function.
   local move=s.op==2 and .14 or .19
   return 1,((n*5+s.op)%3-1)*.47+move*sin(s.elapsed*1.3+n)
  elseif s.op==5 or s.op==12 then return 2
  elseif s.op==8 or s.op==14 then return 3 end
 end
 local function count(s)
  local op=s.op
  if op==1 then return s.pads end
  if op==3 or op==10 then return s.place end
  if op==4 or op==13 or op==6 then return F(s.sync) end
  if op==5 then return s.walls end
  if op==7 then return s.hp end
  if op==9 then return s.pads end
  if op==11 then return s.combo end
  return s.gates
 end
 local function met(s)
  local op,n=s.op,s.job[6]
  if op==3 or op==10 then return s.place<=n end
  if op==12 and s.walls<3 or (op==13 or op==15) and s.place~=1 then return false end
  return count(s)>=n
 end
 local function report(s)
  local op,n=s.op,s.job[6]
  if op==3 or op==10 then return "P"..s.place.."   TOP "..n end
  if op==9 then return "+"..(s.pads*2).." S   PADS" end
  if op==7 then return s.hp.." HP    MIN 65" end
  if op==12 then return "G "..min(4,s.gates).."/4   P "..min(3,s.walls).."/3" end
  if op==13 and s.sync>=n then return s.place==1 and "P1   FILE OK" or "P2   BEAT KIP" end
  if op==15 then return "P"..s.place.."   G "..min(6,s.gates).."/6" end
  return (op==13 and "LINK" or s.job[5]).."  "..min(n,count(s)).."/"..n
 end
 local function result(s,reason)
  if s.brief then return end
  local op=s.op
  if not reason and not met(s) then
   if op==12 and s.walls<3 then reason="Pulse 3 red walls with key 3."
   elseif op==15 and s.gates<6 then reason="Cross 6 gold gaps over 2 laps."
   elseif op==3 or op==10 or op==15 or op==13 and s.sync>=4 then reason="Draft, pulse, then boost to pass."
   else reason=s.job[10] end
  end
  s.brief,s.failed,s.reason=true,reason~=nil,reason
  s.resultSaved,s.result=nil,nil
  if reason then s.score=0 s.medal=nil return end
  s.result=true
  local pace=s.finish/s.elapsed
  local skill=F(min(48,max(0,(pace-3.7)*34)))+F(s.hp*.2)+min(18,s.pads*2)+min(14,s.combo*4)
  skill=skill-min(12,s.tally*3)
  if s.rivals>0 and s.place==1 then skill=skill+4 end
  s.medal=skill>=89 and s.tally==0 and s.combo>=3 and "S" or skill>=72 and "A" or skill>=52 and "B" or "C"
  s.score=F(s.score+6000+pace*900+s.hp*12+s.combo*80+s.gates*180+s.walls*180+s.pads*50+(s.rivals>0 and (s.rivals+1-s.place)*450 or 0))
 end
 -- All collectible plates are centred on an integer station.
 local function item(s,i)
  local p=i%12
  if p~=6 and p~=0 then return end
  -- Identical lines each lap in trials. Survival changes lanes each run.
  if s.mode==4 and (i<=0 or i>=s.finish) then return end
  local j=s.mode==2 and i%s.size or i
  if p==6 then
   return 1,((j//12*7+s.map*2+j//48+s.offset)%3-1)*.60
  elseif s.mode==4 and (s.op<3 or spot(s) or s.op==5 or s.op==8) then return
  elseif i%24~=0 and (s.mode~=1 or s.map>1 or i>s.size) and i>s.clean then
   return 2,((j//12*5+s.map+j//96+s.offset)%3-1)*.62
  end
 end
 local function start(s)
  local k=s.stage
  s.map=(k-1)%3+1
  resetArt(s.map,s.craft)
  s.size=length[s.map]
  s.x,s.vx,s.z,s.lean,s.lap,s.v=0,0,0,0,1,1.25
  s.phase,s.turn,s.skid,s.spin=-.61,0,false,0
  s.grade=(s.map==3 and 18.8495559 or 12.5663706)/s.size
  s.guard,s.wave,s.hit,s.turbo,s.draft,s.burn,s.dry=0,0,0,0,false,false,false
  s.place,s.best,s.timer,s.clean,s.breaktime=4,1e3,0,0,0
  s.streak,s.split,s.offset=0,0,s.mode==3 and (s.seed+s.stage*5)%7 or 0
  s.times[1],s.times[2],s.times[3]=nil,nil,nil
  s.cursor=0
  s.line[0]=100
  if s.mode==3 then
   s.hp=min(100,s.hp+18)
   s.charge=min(100,s.charge+20)
   s.place=1
  else
   s.hp,s.charge=100,40
  end
  s.rivals=s.mode==1 and 3 or 0
  for i=1,3 do
   local e=s.ai[i]
   e.z,e.x,e.speed,e.shock=1+i*1.45,(i-2)*.59,1.22,0
   e.rate=4.40+i*.168+.053*(s.map-1)
   e.phase=(s.seed%701)*.013+i*2.1
  end
  info(s,s.mode==2 and ("GOLD "..record[s.map].." S") or names[s.map],1.45,600)
 end
 local function brief(s,n)
  if s.op~=n then s.rankText=nil end
  s.op=n s.job=legs[n] s.brief=true
  s.reason,s.failed,s.result,s.resultSaved,s.medal,s.done=nil,nil,nil,nil,nil,nil
  s.stage,s.map,s.score,s.elapsed=s.job[2],s.job[2],0,0
  s.offset,s.size=(n*7+n//4)%9,length[s.map]
  s.shift,s.sign,s.scale=(n*13)%s.size,n%2==0 and -1 or 1,.70+min(.34,n*.024)
  s.laps=s.job[3]
  s.finish=s.size*s.laps
  s.hot=n==7 or n==14
  s.jam=n==5 or n==12
  s.swing=n==11 or n==14
  s.dark=n==9 or n==10 or n==12 or n==15
  resetArt(s.map,s.craft)
 end
 local function enter(s)
  local op=s.op
  start(s)
  s.brief,s.failed=false,nil
  s.reason,s.result,s.resultSaved,s.medal,s.done=nil,nil,nil,nil,nil
  s.hp,s.pads,s.elapsed,s.score,s.sync,s.tally,s.heat,s.charge=100,0,0,0,0,0,0,s.jam and 88 or 54
  s.walls,s.gates,s.combo,s.air,s.priority,s.lastCall=0,0,0,0,0,-10
  s.time,s.rivals=s.job[4],s.job[7]
  s.offset=(op*7+op//4)%9
  s.bump,s.signal,s.event,s.rose,s.linked,s.temp=nil,nil,0,nil,nil,nil
  s.cost=s.kit==2 and 20 or 30
  s.range=s.kit==2 and 8 or 6.25
  s.nextGate=24
  s.show,s.wind,s.cold,s.scored=0,0,0,0
  for i=1,s.rivals do
   local e=s.ai[i]
   e.id=spot(s) and 3 or i
   e.phase=op*.61+i*1.9
   e.rate=s.job[8]-.145*(i-1)
   e.motor=0
   if spot(s) then e.z,e.x=1.8,0 end
  end
  s.place=s.rivals+1
  say(s,s.job[11],3)
 end
 local function menu(s,u,dt)
  s.ticks=(s.ticks or 0)+dt
  if s.result then
   if u.A or (u.next and s.op==15) then enter(s)
   elseif u.B or u.next then brief(s,s.op%s.unlocked+1)
   elseif u.C then brief(s,s.op) s.kit=s.kit%3+1 end
  elseif u.A or u.B then
   local n=(s.op-1+(u.B and 1 or -1))%s.unlocked+1
   if n~=s.op or s.failed then brief(s,n) end
  elseif u.C then
   if s.failed then brief(s,s.op) end
   s.kit=s.kit%3+1
  elseif u.next then enter(s) end
 end
 local function new(seed,mode,spec,op,kit)
  local s={mode=mode or 1,craft=spec or 1,seed=seed or 1,ai={{},{},{}},
   elapsed=0,stage=1,score=0,points=0,cup={0,0,0},hp=100,charge=24,
   time=14,tot=0,times={},line={},trace={},pads=0,gold=0,cleared=0,rank=4}
  if mode==4 then
   s.kit=kit or 1 s.unlocked=max(1,min(15,op or 1)) brief(s,s.unlocked)
  else start(s) end
  return s
 end
 local function place(s)
  local n=1
  for i=1,3 do
   if s.ai[i].z>s.z then n=n+1 end
  end
  return n
 end
 local function cup(s)
  s.points=s.points+awards[s.place]
  s.score=s.score+awards[s.place]*1000
  s.rank=1
  for i=1,3 do
   local v=s.ai[i].z
   local r=s.z>=v and 2 or 1
   for j=1,3 do if s.ai[j].z>v then r=r+1 end end
   s.cup[i]=s.cup[i]+awards[r]
   if s.cup[i]>s.points then s.rank=s.rank+1 end
  end
 end
 local function clear(s)
  s.cleared=s.cleared+1
  if s.mode==1 then
   cup(s)
   info(s,"P"..s.place.."  /  CUP "..s.points,2.35,1090)
  elseif s.mode==2 then
   s.tot=s.tot+s.best
   if s.best<=record[s.map] then s.gold=s.gold+1 end
   s.score=100000*s.stage-F(1000*s.tot+.5)
   info(s,"BEST "..clock(s.best).." S",2.35,1110)
  else
   info(s,"ZONE "..s.stage.."  CLEAR",2.35,970)
  end
  if s.mode~=3 and s.stage==3 then
   if s.mode==1 then
    s.win=s.rank==1
    s.done=s.win and "CUP CHAMPION" or "CUP FINISH"
    s.detail="RANK "..s.rank.." / 4     "..s.points.." CUP PTS"
   else
    s.win=true s.done=s.gold==3 and "TRIPLE GOLD" or "TIME TRIAL"
    s.detail=clock(s.tot).." S   /   "..s.gold.." GOLD"
   end
   return
  end
  s.breaktime=2.5
 end
 local function incident(s,label)
  if s.hp<=0 then return result(s,"Hull lost. Mint pads give repairs.") end
  if s.elapsed-s.lastCall>5 then
   if label=="CONTACT" then say(s,s.op==10 and "RUE|Easy there, pilot." or "PAX|Paint swap! Go wide.",1)
   elseif label=="RAIL" then say(s,"JO|That rail will cost us.",1)
   elseif label=="WALL" then say(s,"JO|Pulse a little earlier.",1)
   elseif label=="MINE" then say(s,"JO|Dodge red or use pulse.",1)
   else say(s,"JO|Let her cool. Lift off 2.",1) end
   s.lastCall=s.elapsed
  end
 end
 local function hit(s,label,damage)
  if s.guard>0 or s.brief then return end
  s.v=s.v*.66 s.guard=.97 s.hit=.33 s.streak=0
  if s.mode==2 then
   s.timer=s.timer+.72
   info(s,"+0.72 S",.7,161)
  else
   if s.mode==4 then
    s.tally=s.tally+1
    damage=damage*(s.kit==3 and 1.22 or s.kit==1 and .84 or 1)
   end
   s.hp=max(0,s.hp-F(damage/specs[s.craft][4]))
   info(s,label,.72,161)
   if s.mode==4 then return incident(s,label) end
   if s.hp==0 then
    if s.mode==3 then
     s.done="HULL LOST" s.detail="ZONE "..s.stage.."  /  "..s.pads.." PADS"
    else
     s.hp=100 s.v=.35 s.spin=1.2 s.guard=2.4
     info(s,"REBOOT",1.2,135)
    end
   end
  end
 end
 -- Packed elapsed milliseconds and lateral position for each station.
 -- Keep just this lap and the fastest one. Reuse the spare GP ship.
 local function ghost(s)
  local e=s.ai[1]
  local h,i=s.trace,s.cursor
  local ms=s.timer*1000
  while i<s.size and h[i+1]//256<=ms do i=i+1 end
  s.cursor=i
  if i==s.size then e.z=-10 return end
  local x,y=h[i],h[i+1]
  local f=(ms-x//256)/max(1,y//256-x//256)
  e.z=(s.lap-1)*s.size+i+f
  e.x=((x%256-100)+(y%256-x%256)*f)*.01
 end
 local function pulse(s,z)
  if not s.jam then return end
  local i=s.nextGate
  if relay(s,i)==2 and i-z<=s.range then info(s,"WALL DOWN",.88) end
 end
 local function check(s,i,x)
  if i%24~=0 then return end
  s.nextGate=i+24
  local kind,pos=relay(s,i)
  if kind==1 then
   if abs(x-pos)<.405 then
    s.gates=s.gates+1
    info(s,"GATE +"..s.gates,.75)
    if s.gates==1 then say(s,"JO|Clean through the gap.",1)
    elseif s.gates==s.job[6] then say(s,"PAX|Gold relays lit!",2) end
   else info(s,"WIDE",.65) end
  elseif kind==2 then
   if s.clean>=i then
    s.walls=s.walls+1
    info(s,"OPEN "..s.walls,.67)
    if s.walls==1 then say(s,"PAX|Line's live behind us.",1)
    elseif s.walls==3 then say(s,"JO|Three down. Good pulse.",2) end
   else hit(s,"WALL",20) end
   s.charge=min(100,s.charge+14)
  elseif kind==3 then
   if s.v*115.2>=615 then
    s.gates=s.gates+1
    info(s,"FLASH +"..s.gates,.75)
    if s.gates==1 then say(s,"PAX|That lit the whole tower!",1)
    elseif s.gates==s.job[6] then say(s,"RUE|All traps logged.",2) end
   else info(s,"SLOW "..F(s.v*115.2),1.05) end
   s.charge=min(100,s.charge+23)
  end
  if s.rivals==3 or s.op==10 then
   for j=1,s.rivals do
    local e=s.ai[j]
    if (i//24+j+s.op)%3==0 then
     e.motor=(s.op==3 and .6 or 1.1)
     if abs(e.z-s.z)<5 then say(s,pilots[j].."|Burning on the outside!",1) end
    end
   end
  end
 end
 local function direct(s,dt)
  if s.brief then return end
  local op=s.op
  local old=s.place
  s.place=1
  for i=1,s.rivals do if s.ai[i].z>s.z then s.place=s.place+1 end end
  local fill=spot(s) and s.draft or (op==6 and s.skid and abs(s.turn)>.38 and s.v>2.5)
  if fill and s.sync<s.job[6] then
   s.sync=min(s.job[6],s.sync+dt)
   if s.sync>=s.job[6] then
    say(s,op==6 and "PAX|Full charge. Head in." or op==13 and "KIP|File sent! Go, go!" or "KIP|That's his engine!",3)
    info(s,op==6 and "FULL CELL" or "LINK OK",1.1)
   elseif not s.linked then s.linked=true say(s,op==6 and "PAX|We're getting a charge." or "KIP|Got you on my tail.",1) end
  end
  s.signal=fill
  local f=s.z/s.finish
  if s.event<3 and f>=((s.event==0 and .19) or (s.event==1 and .50) or .82) and s.air<=0 then
   s.event=s.event+1 say(s,s.job[11+s.event],3)
  elseif s.hp<26 and not s.bump then
   s.bump=true say(s,"JO|Hull critical. Find mint.",2)
  elseif s.hp>63 then s.bump=false end
  if old~=s.place and s.elapsed-s.lastCall>4 and not spot(s) and s.air<=0 then
   if s.place==1 then say(s,"JO|Clear air. Hold the lead!",1)
   elseif old==1 then say(s,"JO|Lost the lead. Draft now.",1)
   elseif s.place<old then say(s,"PAX|Nice pass, rookie.",1) end
   s.lastCall=s.elapsed
  end
  if s.time<5 and not s.rose then
   s.rose=true say(s,s.op==9 and "JO|Time's red. Take a pad!" or "JO|Five seconds! Push!",2)
  elseif s.hot and s.heat>80 and not s.temp then
   s.temp=true say(s,"JO|Boost limit. Let go of 2!",2)
  elseif s.heat<56 then s.temp=false
  end
 end
 local function step(s,u,dt)
  local run=s.mode==4
  if run and s.brief then return menu(s,u,dt) end
  if s.done then return end
  if s.breaktime>0 then
   s.breaktime=s.breaktime-dt
   if s.breaktime<=0 then s.stage=s.stage+1 start(s) end
   return
  end
  s.elapsed=s.elapsed+dt
  s.guard,s.show,s.hit=s.guard-dt,s.show-dt,s.hit-dt
  s.wave,s.turbo,s.spin=s.wave-dt,s.turbo-dt,s.spin-dt
  local cfg=specs[s.craft]
  local x,z,v=s.x,s.z,s.v
  local c=turn(s,z)
  s.turn=c
  s.phase=-.61*cos(z*s.grade)
  if run then
   s.air,s.cold=s.air-dt,s.cold-dt
   if s.swing then s.wind=.51*sin(z*.14+s.op) end
  end
  s.skid=u.a and abs(u.r)>.16 and v>1
  local brake=max(0,-u.p)
  local target=1.3+u.t*(cfg[1]-1.3)
  if not u.b or s.charge>=12 then s.dry=false end
  local boost=u.b and not s.dry and s.charge>0 and brake<.1 and s.spin<=0
  if run and s.cold>0 then boost=false end
  local cost=s.cost or 30
  local radius=s.range or 6.25
  if u.C and s.charge>=cost and s.wave<=0 and s.spin<=0 then
   s.wave,s.guard,s.charge,s.clean=.72,max(s.guard,.8),s.charge-cost,z+radius
   boost=false
   info(s,"PULSE",.52,1100)
   if run then pulse(s,z) end
   for i=1,s.rivals do
    local e=s.ai[i]
    local d=e.z-z
    if d> -1 and d<radius and (not spot(s) or s.sync>=4) then
     e.shock=1.5
     if run then
      say(s,pilots[e.id]..(e.id==1 and "|My thrusters!" or e.id==3 and "|Hey! Fair enough." or "|Lost a fin!"),2)
     end
    end
   end
  end
  if run and u.C and not (s.wave>0) and s.charge<cost then info(s,"LOW EN",.67) end
  if s.hot then
   s.heat=min(100,max(0,s.heat+(boost and 56 or -18)*dt))
   if s.heat>=100 then
    s.cold=2.8 s.heat=65 boost=false s.turbo=0
    hit(s,"OVERHEAT",24)
    if s.brief then return end
   end
  end
  if s.turbo>0 or boost then target=target+1.46 end
  if boost and s.kit==3 then target=target+.42 end
  if s.draft then target=target+.48 end
  if s.skid then target=target*.92 end
  target=max(.68,target-brake*3.1)
  s.burn=boost or s.turbo>0
  if s.spin>0 then target=.7 s.burn=false end
  local drain=s.craft==3 and 27 or 34
  if s.kit==2 then drain=drain*1.37 end
  s.charge=min(100,max(0,s.charge+dt*((boost and -drain or 0)+(s.draft and 9 or 0)+(s.skid and abs(c)*14 or 0))))
  if s.charge==0 then s.dry=true end
  s.v=v+(target-v)*dt*(target>v and 2.25 or 3.6)
  local steer=u.r*cfg[2]*(s.skid and 1.36 or 1)
  local force=c*(v*v*.088)
  local seek=steer-force-x*.24+(s.wind or 0)
  s.vx=s.vx+(seek-s.vx)*dt*(cfg[3]+(s.skid and 3 or 0))
  s.lean=s.lean+(u.r-s.lean)*dt*7.5
  x=x+s.vx*dt
  if abs(x)>1 then
   x=x>0 and .985 or -.985
   s.vx=s.vx*-.42
   hit(s,"RAIL",18)
   if s.done or s.brief then return end
  end
  s.x=x
  local nz=z+s.v*dt
  if run then
   s.time=s.time-dt
   -- The finish counts if the clock runs out AFTER the nose crossed it.
   if s.time<0 and (nz<s.finish or s.time+(nz-s.finish)/s.v<0) then
    s.time=0 return result(s,s.op==9 and "Out of time. Mint pads add 2 s." or "Out of time. Boost on straights.")
   end
  end
  if s.mode==3 then
   s.time=s.time-dt
   if s.time<=0 then
    s.done="TIME UP" s.detail="ZONE "..s.stage.." / "..s.pads.." PADS"
    return
   end
   s.score=s.score+F(nz*32)-F(z*32)
  end
  s.timer=s.timer+dt
  if s.timer>96 and not run then s.done="TIME UP" s.detail=names[s.map] return end
  s.draft=false
  for i=1,s.rivals do
   local e=s.ai[i]
   local phase=e.phase
   e.shock=e.shock-dt
   local d=e.z-z
   local pace=min(.28,max(-.39,d*(d<0 and .042 or .012)))
   local want=e.rate+.21*sin(e.z*.082+phase)-pace
   local guide=spot(s) and s.sync<4
   if run then
    e.motor=e.motor-dt
    if e.motor>0 then want=want+1.22 end
    -- Blue pilot paces the transfer while the radio is open.
    if guide then want=min(5.55,max(1.3,v+(2.14-d)*1.65)) end
   end
   if e.shock>0 then want=want*.5 end
   e.speed=e.speed+(want-e.speed)*dt*2.5
   e.z=e.z+e.speed*dt
   e.x=sin(e.z*.071+phase)*.70
   if guide then e.x=sin(e.z*.09+e.phase)*.57 end
   if abs(e.x-x)<(guide and .43 or .26) then
    if d>.47 and d<(guide and 4.5 or 3.7) then s.draft=true
    elseif abs(d)<.26 and s.wave<=0 and e.shock<=0 then
     hit(s,"CONTACT",8)
     if s.brief then return end
     e.shock=.75
    end
   end
  end
  s.z=nz
  if run then direct(s,dt) end
  if s.mode==1 then s.place=place(s) end
  if s.mode==2 and s.best<999 then ghost(s) end
  if F(z)~=F(nz) then
   local i=F(nz)
   local kind,pos=item(s,i)
   if kind and abs(x-pos)<(kind==1 and .34 or .25) then
    if kind==1 then
     s.charge=min(100,s.charge+26) s.pads=s.pads+1
     s.hp=min(100,s.hp+(s.op==7 and 3 or 7))
     s.streak=min(5,s.streak+1) s.turbo=.59
     if s.mode~=2 then s.score=s.score+s.streak*40 end
     if run then
      s.combo=max(s.combo,s.streak)
      if s.hot then s.heat=max(0,s.heat-15) end
      if s.op==9 then s.time=s.time+2 end
      if s.streak==3 then say(s,"JO|Three in a row!",2)
      elseif s.op==1 and s.pads==1 then say(s,"JO|There's the first one!",1) end
     end
     info(s,s.op==9 and "+2 SEC" or "PAD  x"..s.streak,.5,830)
    elseif s.guard<=0 then hit(s,"MINE",28) end
   elseif kind==1 then s.streak=0 end
   if run and not s.brief then check(s,i,x) end
   if s.done or s.brief then return end
   if i%24==0 and s.mode==3 then
    local gain=max(3.60,5.40-.14*(s.stage-1))
    s.time=min(18,s.time+gain)
    info(s,"GATE  +"..clock(gain),.6,685)
   end
   local at=s.timer-(nz-i)/s.v
   if s.mode==2 then
    local j=(i-1)%s.size+1
    s.line[j]=F(at*1000+.5)*256+F(x*100+100.5)
   end
   if s.mode==2 and i%(s.size//3)==0 then
    local sector=(i//(s.size//3)-1)%3+1
    local delta=at-s.split
    s.split=at
    local mark=s.times[sector] or record[s.map]/3
    local gap=delta-mark
    s.times[sector]=min(s.times[sector] or 1e3,delta)
    info(s,"S"..sector.."  "..(gap>=0 and "+" or "-")..clock(abs(gap)).." S",1.4,gap>0 and 300 or 890)
   end
   if i%s.size==0 then
    local last=at
    if s.mode==2 then
     if last<s.best then s.trace,s.line=s.line,s.trace end
     s.cursor,s.ai[1].z=0,-10
     s.line[0]=F(x*100+100.5)
    end
    s.best=min(last,s.best)
    s.timer,s.split=s.timer-at,0
    if s.mode==1 then s.score=s.score+max(0,4000-F(last*100)) end
    if run and i>=s.finish then
     s.elapsed=s.elapsed-(nz-i)/s.v
     s.time=max(0,s.time+(nz-i)/s.v) s.z=i
     result(s)
    elseif s.lap==3 or s.mode==3 then clear(s)
    else
     s.lap=s.lap+1
     info(s,"LAP "..clock(last).." S",1,940)
    end
   end
  end
 end
 -- The deck is a perspective projection of the upcoming integer sectors.
 -- Continuous fractional depth keeps pylons, pads and rivals on the mesh.
 local function beacon(s,i,x,y,w)
  local kind,pos=relay(s,i)
  if kind==1 then
   local x0=x+pos*w
   for d=-1,1,2 do
    local xx=x0+d*.405*w
    local ext=max(1,w*.046)
    R(xx-ext,y-w*.84,2*ext,w*.84,ink)
    R(xx-ext*.65,y-w*.81,max(1,1.3*ext),.69*w,gold)
    R(xx-ext,y-w*.62,2*ext,max(1,.08*w),white)
    D(xx,y,xx-.117*w*d,y-.115*w,xx,y-.205*w,gold)
   end
   L(x0-.39*w,y,x0+.39*w,y,gold)
   D(x0-.11*w,y-w*.59,x0+.11*w,y-w*.59,x0,y-w*.46,gold)
  elseif kind==2 then
   if i>s.clean then
    for j=1,4 do
     local yy=y-j*w*.139
     L(x-w,yy,x+w,yy,hot)
    end
    for d=-1,1,2 do
     R(x+w*d-w*.068,y-w*.68,max(2,w*.136),w*.68,hot)
     D(x+w*d*.19,y-w*.64,x+w*d*.19,y-w*.22,x,y-w*.43,hot)
    end
    L(x,y-w*.56,x,y-w*.37,white)
    R(x-1,y-w*.33,2,2,white)
   else
    L(x-w,y,x+w,y,teal)
    L(x-w*.18,y-.39*w,x,y-.27*w,teal)
    L(x,y-.27*w,x+w*.22,y-.55*w,teal)
   end
  elseif kind==3 then
   for d=-1,1,2 do
    R(x+w*d*.88-w*.057,y-.7*w,max(2,.114*w),w*.7,blue)
    R(x+w*d*.88-w*.066,y-.65*w,max(2,.132*w),max(1,.11*w),white)
   end
   for j=1,3 do
    local yy=y-j*w*.096
    L(x-.49*w,yy,x,yy-.1*w,cyan)
    L(x+.49*w,yy,x,yy-.1*w,cyan)
   end
  end
 end
 -- Telemetry reconstructs a discarded qualifying lap, strip by strip.
 local function echo(s,card)
  if s.op<4 then return end
  local t=card and (s.ticks or 0) or s.elapsed
  local x=card and (142+8*sin(t*2)) or ((t*31+81)%410-48)
  local y=card and 39 or 68+3*sin(t*3)
  local c=s.op>=14 and gold or cyan
  for j=0,2 do
   local u=(j-1)*4
   L(x-39-j*3,y+u,x-18,y+u,wire)
   L(x-16,y+u,x-5,y+u,chill)
  end
  L(x-6,y-6,x+15,y-3,c)
  L(x+15,y-3,x+28,y+1,c)
  L(x+28,y+1,x-6,y+5,c)
  L(x-6,y+5,x+1,y,c)
  L(x+1,y,x-6,y-6,c)
  if s.op>=6 then
   L(x+4,y-4,x+7,y-8,c) L(x+7,y-8,x+14,y-3,c)
   L(x+1,y,x+23,y+1,white)
  end
  if s.op>=9 then
   D(x-4,y+4,x+8,y+1,x+21,y+1,chill)
   R(x-7,y-4,3,7,white) L(x-16,y,x-7,y,c)
  end
 end
 local function traffic(s)
  if s.air>0 then
   local tag=s.who
   local tint=tag=="KIP" and blue or tag=="RUE" and pink or tag=="PAX" and gold or tag=="JO" and teal or white
   R(12,30,296,19,ink) R(12,30,3,19,tint)
   T(20,31,tag,tint) T(81,31,s.lineText,white)
   R(12,48,296*min(1,s.air/2.4),1,tint)
  end
 end
 local function racing(s)
  local op=s.op
  local hue=paint[s.map][1]
  R(5,5,75,19,ink) R(83,5,154,19,ink) R(240,5,75,19,ink)
  T(11,6,"L"..s.lap.."/"..s.laps,hue)
  if s.rivals>0 then
   T(51,6,"P"..s.place,s.place==1 and gold or white)
   for i=1,s.rivals do R(5+300*min(1,s.ai[i].z/s.finish),24,4,5,rival[s.ai[i].id]) end
   R(5+300*s.z/s.finish,24,4,5,white)
  end
  local text=report(s)
  T(160-#text*4,6,text,met(s) and teal or white)
  T(248,6,clock(s.time),s.time<7 and hot or gold)
  R(5,25,310,3,ink) R(5,25,310*s.z/s.finish,3,hue)
  if s.laps>1 then R(159,24,2,5,white) end
  if op==4 or op==6 or op==13 then
   R(83,22,154*(s.sync/s.job[6]),2,s.signal and teal or chill)
  end
  if s.hot then
   R(218,192,94,15,ink) R(256,198,50,5,deep)
   T(220,191,"HEAT",s.heat>75 and hot or white)
   R(256,198,s.heat*.5,5,s.heat>75 and hot or gold)
  end
  if s.swing and abs(s.wind)>.24 then
   local dir=s.wind>0 and 1 or -1
   R(9,192,77,16,ink) T(13,191,"WIND",white)
   for j=0,1 do
    local x=61+j*dir*8
    D(x,195,x+dir*6,201,x,207,gold)
   end
  end
  traffic(s)
  local hint,tint=nil,teal
  local d=s.nextGate-s.z
  local kind,pos=relay(s,s.nextGate)
  if s.hot and s.heat>78 and s.cold<=0 then hint,tint="LIFT 2",hot
  elseif s.hit>0 or s.cold>0 then hint,tint=s.cold>0 and "COOLING" or s.notice,hot
  elseif kind==2 and d<s.range and s.clean<s.nextGate then
   if s.charge>=s.cost then hint,tint="3 PULSE NOW",gold
   else hint,tint="LOW EN",hot end
  elseif kind==3 and d<7 then
   if F(s.v*115.2)<615 then hint,tint="2 BOOST",gold
   else hint,tint="615+ READY",teal end
  elseif kind==1 and d<10 then
   local dx=pos-s.x
   hint,tint=abs(dx)<.405 and "IN LINE" or dx<0 and "< LEFT" or "RIGHT >",abs(dx)<.405 and teal or gold
  elseif s.show>0 then hint=s.notice
  elseif spot(s) and s.sync<4 then
   local e=s.ai[1]
   local gap=e.z-s.z
   hint=s.draft and "LINKING..." or gap<.47 and "BRAKE" or gap>4.5 and "CATCH KIP" or e.x<s.x and "< KIP" or "KIP >"
   tint=blue
  elseif op==6 and s.signal then hint="CHARGING"
  elseif op==11 and s.combo<3 then hint="CHAIN x"..s.streak
  elseif s.draft then hint="DRAFT"
  elseif s.burn then hint="BOOST"
  elseif s.skid then hint="CARVE" end
  if hint then R(100,211,114,21,ink) T(157-#hint*4,213,hint,tint) end
 end
 -- Debrief and route cards keep the same controls as the live launcher.
 local function card(s)
  local j=s.job
  local good,bad=s.result,s.failed
  local hue=bad and hot or good and gold or paint[s.map][1]
  local time=s.ticks or 0
  local n=s.op
  R(0,0,320,240,ink)
  if sky then P(sky,-48+34*sin(time*.19),-22) end
  R(0,0,320,21,ink)
  R(0,21,320,1,hue)
  R(9,5,3,11,hue) R(14,5,3,11,hue)
  T(23,2,"REDLINE   /   "..digits(n).."   "..j[1],white)
  T(262,2,n<6 and "ACT I" or n<11 and "ACT II" or "ACT III",hue)
  echo(s,true)
  local yy=42+sin(time*3)*2
  for i=1,5 do
   local dx=(time*98+i*53)%142
   local y0=25+i*8
   L(319-dx,y0,343-dx,y0,deep)
  end
  R(0,70,320,149,ink)
  D(0,34,0,70,171,70,ink) R(0,47,141,24,ink)
  T(10,50,names[s.map],hue)
  if ship[4] then P(ship[4],212,yy-21) end
  for i=1,15 do
   local color=i==n and hue or (i<=s.unlocked and dim or wire)
   R(10+(i-1)*20,72,17,3,color)
   if i==n then R(10+(i-1)*20,69,17,3,hue) end
  end
  if good or bad then
   local tag=bad and "DNF" or n==15 and "CHAMPION" or "CLEAR"
   T(10,80,tag,hue)
   T(108,80,good and "RANK "..s.medal or "TRY AGAIN",white)
   T(226,80,clock(s.elapsed).." s",dim)
   R(9,102,302,23,deep)
   if good then
    local p=string.find(j[15],"|",1,true)
    T(16,105,string.sub(j[15],1,p-1),teal)
    T(78,105,string.sub(j[15],p+1),white)
   else T(16,105,s.reason,white) end
   T(11,131,report(s),good and teal or gold)
   T(201,131,"HULL   "..s.hp,gold)
   T(11,152,"PADS  "..s.pads,dim)
   T(115,152,"CHAIN  "..s.combo,dim)
   T(219,152,"HITS  "..s.tally,dim)
   R(10,174,300,1,wire)
   T(11,178,good and "SCORE    "..s.score or "RETRY    "..extras[s.kit][1],hue)
   if good and s.session then T(206,178,"SESSION",gold)
   elseif good and n==15 then T(200,178,"LAST FLAG",teal)
   elseif bad then T(184,178,"3   CHANGE KIT",dim) end
   if good then
    T(10,199,n==15 and "Sol Cup    /    Pilot 08 cleared." or "1  REPLAY    2  NEXT    3  KIT",dim)
   else T(10,199,"1 / 2    SELECT RACE",dim) end
  else
   T(10,80,s.rankText or "NEW",hue)
   T(183,80,s.laps.." LAP"..(s.laps==1 and "" or "S").."   "..j[4].." s",white)
   T(10,104,j[9],dim)
   T(10,124,j[10],white)
   R(10,148,300,1,wire)
   T(10,153,"3   KIT    "..extras[s.kit][1],teal)
   T(174,153,({"VECTOR","COMET","VIPER"})[s.craft],gold)
   T(10,173,extras[s.kit][2],white)
   T(10,198,"1 / 2    SELECT RACE",dim)
   T(221,198,digits(n).." / 15",hue)
  end
  R(0,219,320,21,deep)
  T(10,221,"5  MENU",white)
  R(191,219,129,21,hue) D(179,240,191,219,191,240,hue)
  T(198,221,good and (n==15 and "6   REPLAY" or "6   NEXT") or bad and "6   RETRY" or "6   LAUNCH",ink)
 end
 local function road(s,h,k)
  local z=s.z
  local n=F(z+.39)
  local x=-s.x*.66
  local angle=-s.lean*.09
  local col=paint[k]
  local edge,stripe=col[1],col[2]
  local hill=sin(z*s.grade)
  local q0=q[1]
  q0.x,q0.y,q0.w=160+x*250+angle*139,h+225,250
  local dif=n+1.2-z
  local slope=(dif-.5)*s.turn*.14
  local sum=.07*s.turn*dif*dif
  for j=2,16 do
   local i=n+j-2
   local depth=i+1.2-z
   local w=139/depth
   local g=q[j]
   g.x,g.y,g.w=160+(x+sum)*w+139*angle,h+(.9+.42*(sin(i*s.grade)-hill))*w,w
   slope=slope+turn(s,i)*.14
   sum=sum+slope
  end
  for j=16,2,-1 do
   local i=n+j-2
   local hi,lo=q[j],q[j-1]
   local cx,cu,cy,cv,w,v=hi.x,lo.x,hi.y,lo.y,hi.w,lo.w
   local xl,xr,ul,ur=cx-w,cx+w,cu-v,cu+v
   local outage=s.dark and (i//24+s.op)%3==1
   local floor=outage and (i%2==0 and ink or shadow) or col[3+i%2]
   local rail=outage and (i%4<2 and blue or wire) or i%4<2 and edge or stripe
   D(xl,cy,xr+1,cy,ul,cv,floor)
   D(ul,cv,ur+1,cv,xr+1,cy,floor)
   if j<7 then
    local dh,dl=w*.062,v*.062
    if j<6 then
     D(xl,cy,xl,cy+dh*2,ul,cv,col[7])
     D(xl,cy+dh*2,ul,cv+dl*2,ul,cv,col[7])
     D(xr,cy,xr,cy+dh*2,ur,cv,col[7])
     D(xr,cy+dh*2,ur,cv+dl*2,ur,cv,col[7])
    end
    D(xl,cy,xl+dh,cy,ul,cv,rail)
    D(xl+dh,cy,ul+dl,cv,ul,cv,rail)
    D(xr,cy,xr-dh,cy,ur,cv,rail)
    D(xr-dh,cy,ur-dl,cv,ur,cv,rail)
    L(xl+dh,cy,ul+dl,cv,white)
    L(xr-dh,cy,ur-dl,cv,white)
    L(cx-w*.78,cy,cu-v*.78,cv,col[5])
    L(cx+w*.78,cy,cu+v*.78,cv,col[5])
    if i%2==1 then
     L(cx-w*.31,cy,cu-v*.31,cv,col[6])
     L(cx+w*.31,cy,cu+v*.31,cv,col[6])
     if j<6 then
      L(cx-w*.31,cy,cx-w*.23,cy,col[6])
      L(cx+w*.31,cy,cx+w*.23,cy,col[6])
      L(cx-w*.82,cy,cu-v*.90,cv,col[8])
      L(cx+w*.82,cy,cu+v*.90,cv,col[8])
     end
    end
   else
    L(xl,cy,ul,cv,edge)
    L(xr,cy,ur,cv,edge)
   end
   if i%4==0 and i%24~=0 then
    for d=-1,1,2 do
     local xx=cx+(w+1)*d
     local rw=max(1,w*.12)
     R(xx-rw*.5,cy-w*.93,rw,1.7*w,col[7])
     R(xx-rw*.48,cy-w*.91,max(1,rw*.85),max(1,w*.21),edge)
     L(xx,cy-w*.53,xx,cy-w*.11,col[8])
    end
   end
   if i%24==0 then
    local finish=i%s.size==0
    local event=s.mode==4 and relay(s,i)
    local rt=finish and white or (s.mode==3 and teal or col[8])
    if event then rt=event==3 and blue or event==2 and (s.clean>=i and teal or hot) or gold end
    local yh=cy-w*1.46
    local ds=max(1,w*.075)
    R(xl-ds,yh,ds,w*1.86,col[7]) R(xr,yh,ds,w*1.86,col[7])
    R(xl-ds,yh,w*2+ds*2,ds*1.45,col[7])
    R(xl,yh+ds,w*2,max(1,ds*.5),rt)
    L(xl,yh,xl,cy,rt) L(xr,yh,xr,cy,rt)
    L(xl,cy,xr,cy,rt)
    if j<8 then
     if finish and not event then
      for b=1,14,2 do R(xl+(b-1)*w/7,yh+w*.018,w/7,w*.06,white) end
     else
      for b=-1,1 do
       L(cx+(b*.28-.1)*w,yh+w*.055,cx+b*.28*w,yh+w*.01,rt)
       L(cx+b*.28*w,yh+w*.01,cx+(b*.28+.1)*w,yh+w*.055,rt)
      end
     end
    end
   end
   if s.mode==4 and i%24==0 and i>s.z then beacon(s,i,cx,cy,w) end
   local event,pos=item(s,i)
   if event==1 then
    local a0=cx+pos*w
    local b0=cu+pos*v
    local left,right=a0-.26*w,a0+.26*w
    local l2,r2=b0-.26*v,b0+.26*v
    D(left,cy,right,cy,l2,cv,mint)
    D(l2,cv,r2,cv,right,cy,mint)
    L(left,cy,l2,cv,teal) L(right,cy,r2,cv,teal)
    if j<9 then
     for a1=0,1 do
      local r=.22+.44*a1
      local m=a0+(b0-a0)*r
      local y=cy+(cv-cy)*r
      local u=w+(v-w)*r
      D(m,y-u*.06,m-u*.20,y+u*.04,m+u*.20,y+u*.04,white)
      D(m,y,m-u*.2,y+u*.04,m+u*.20,y+u*.04,mint)
     end
    end
   elseif event==2 then
    local xx=cx+pos*w
    local yy=cy-.16*w
    R(xx-w*.17,cy-w*.04,w*.34,w*.04,ink)
    D(xx-.18*w,yy,xx,yy-w*.19,xx+.18*w,yy,hot)
    D(xx-.18*w,yy,xx,yy+w*.13,xx+.18*w,yy,pink)
    R(xx-.05*w,yy-.095*w,max(1,.1*w),max(1,.14*w),white)
    L(xx-.18*w,yy,xx+.18*w,yy,ink)
   end
  end
  return n
 end
 local function foes(s,n)
  local phantom=s.mode==2 and s.best<999
  for i=1,phantom and 1 or s.rivals do
   local e=s.ai[i]
   local j=F(e.z)-n+2
   if j>=1 and j<16 and e.z>s.z-.17 then
    local t=e.z-F(e.z)
    local p,b=q[j],q[j+1]
    if j==1 then
     local d=e.z-s.z+1.2
     t=(d-139/p.w)/(139/b.w-139/p.w)
    end
    t=t*p.w/(b.w*(1-t)+p.w*t)
    local w=p.w+(b.w-p.w)*t
    local x=p.x+(b.x-p.x)*t+w*e.x
    local y=p.y+(b.y-p.y)*t-w*.15
    local c=(phantom or e.shock>0) and teal or rival[e.id or i]
    local dx=w*.265
    if phantom then
     L(x,y-.12*w,x-dx,y-.08*w,c)
     L(x,y-.12*w,x+dx,y-.08*w,c)
     L(x-dx,y-.08*w,x,y+.06*w,c)
     L(x+dx,y-.08*w,x,y+.06*w,c)
    else
     R(x-dx,y+.12*w,dx*2,max(1,.035*w),shadow)
     D(x,y-.18*w,x-dx,y,x+dx,y,ink)
     D(x,y-.12*w,x-dx,y-.08*w,x,y+.06*w,c)
     D(x,y-.12*w,x+dx,y-.08*w,x,y+.06*w,c)
     if w>44 and e.shock<=0 then
      for d=-1,1,2 do
       local wing=x+d*dx
       D(x+d*w*.085,y,wing,y-.16*w,wing-d*w*.066,y,c)
       L(wing,y-.16*w,x+d*w*.085,y-.058*w,white)
       D(x+d*w*.106,y,x+d*w*.048,y,x+d*w*.081,y+.14*w,c)
      end
      D(x,y-.136*w,x-.071*w,y,x+.071*w,y,ink)
     end
     R(x-w*.13,y-w*.025,w*.26,max(1,w*.068),ink)
     R(x-w*.09,y,w*.18,max(1,w*.032),white)
    end
    if s.mode==4 and w>16 then
     if e.motor>0 then D(x-w*.087,y,x+w*.087,y,x,y+w*.43,gold) end
     if spot(s) and s.sync<4 then
      for d=-1,1,2 do L(x+d*.21*w,y+.08*w,x+d*.46*w,y+.44*w,blue) end
     end
     if w>22 and x>18 and x<302 and y-.24*w>71 and (s.rivals==1 or w>41) then
      R(x-15,y-.24*w-20,31,16,ink)
      T(x-12,y-.24*w-21,pilots[e.id],c)
     end
    end
    L(x-3,y-.24*w-4,x,y-.24*w-1,c)
    L(x+3,y-.24*w-4,x,y-.24*w-1,c)
   end
  end
 end
 local function hero(s,h,colors)
  local x=160+s.x*39-s.lean*12.51
  local y=h+86+sin(s.elapsed*6)*1.4
  if s.hit>0 then x=x+4*sin(s.elapsed*140) end
  local lean=F(s.lean*2+3.5)
  D(x-35,h+106,x+35,h+106,x,h+97,shadow)
  D(x-35,h+106,x+35,h+106,x+5,h+111,shadow)
  local jet=s.burn and 39 or (10+s.v*1.55)
  for i=-1,1,2 do
   local ox=x+11*i
   local oy=y+7+(lean-3)*1.4*i
   local f=jet+sin(s.elapsed*42+i)*3
   local col=s.burn and teal or colors[8]
   local endx=ox-s.lean*7
   D(ox-4,oy,ox+4,oy,endx,oy+f,col)
   L(ox,oy,endx,oy+f*.75,white)
   L(ox-1,oy,endx-1,oy+f*.65,white)
   if s.skid then
    L(x+28*i,y+2+(lean-3)*3,x+29*i-s.lean*30,y+49,colors[1])
    L(x+26*i,y+2+(lean-3)*3,x+27*i-s.lean*31,y+42,white)
   end
  end
  if ship[lean] then P(ship[lean],x-42,y-26) else D(x-30,y,x+30,y,x,y-18,white) end
  if s.hit>0 and s.wave<=0 then
   local t=1-s.hit*3
   for j=-3,3 do
    local xx=x+j*(8+t*17)
    local yy=y+sin(j*7)*22+t*48
    L(xx,yy,xx+j*2,yy+13,j%2==1 and gold or hot)
   end
  end
  if s.wave>0 then
   local d=(.73-s.wave)*185
   local a,b=x+d,y
   for j=1,14 do
    local u,v=x+d*cos(j*.448799),y+d*.55*sin(j*.448799)
    L(a,b,u,v,teal) a,b=u,v
   end
  end
 end
 local function hud(s)
  local mode=s.mode
  if mode==4 then racing(s) else
  R(7,6,84,19,ink)
  R(229,6,84,19,ink)
  R(7,25,84,2,deep)
  R(7,25,84*((s.z%s.size)/s.size),2,white)
  if mode==1 then
   T(12,8,"LAP "..s.lap.." / 3",white)
   T(242,8,"POS "..s.place.."/4",s.place==1 and gold or white)
   for i=1,3 do
    R(7+79*((s.ai[i].z%s.size)/s.size),24,4,5,rival[i])
   end
   R(7+79*((s.z%s.size)/s.size),23,4,7,white)
  elseif mode==2 then
   T(12,8,"LAP "..s.lap.." / 3",white)
   T(234,8,clock(s.timer).." S",white)
  else
   T(12,8,"ZONE "..s.stage,white)
   T(234,8,clock(s.time).." S",s.time<5 and hot or white)
  end
  end
  R(8,211,84,21,ink)
  T(14,214,F(s.v*115.2).." KMH",s.burn and teal or white)
  R(218,207,94,25,ink)
  T(221,206,"EN",s.charge>=(s.cost or 30) and teal or white)
  R(243,213,64,6,deep)
  R(243,213,s.charge*.64,6,teal)
  R(243+(s.cost or 30)*.64,211,1,10,white)
  if mode==2 then
   R(218,226,94,10,ink)
   T(221,221,s.best<999 and ("PB  "..clock(s.best)) or ("GOAL "..clock(record[s.map])),s.best<=record[s.map] and gold or white)
  else
   R(223,224,7,4,gold)
   R(225,222,3,8,gold)
   R(243,222,64,4,deep)
   R(243,222,s.hp*.64,4,s.hp>25 and gold or hot)
  end
  local msg
  if s.breaktime>0 then msg=nil
  elseif s.show>0 then msg=s.notice
  elseif s.draft then msg="DRAFT"
  elseif s.skid then msg="CARVE"
  elseif s.burn then msg="BOOST" end
  if msg and mode~=4 then
   local ww=4*#msg
   R(153-ww,14,ww*2+14,18,ink)
   T(160-ww,15,msg,s.hit>0 and hot or teal)
  end
  local turn=turn(s,s.z+4)
  if abs(turn)>.57 then
   local d=turn>0 and 1 or -1
   local x=d==1 and 298 or 22
   for i=0,1 do
    local xx=x+i*d*8
    D(xx,114,xx,134,xx+d*7,124,gold)
   end
  end
  if s.hit>0 then
   R(0,0,4,240,hot) R(316,0,4,240,hot)
  end
 end
 local function draw(s)
  if s.brief then return card(s) end
  local h=84+F(s.phase*12)
  if sky then P(sky,-48-(s.sign or 1)*heading(s.map,s.z+(s.shift or 0))-s.lean*9,h-99)
  else R(0,0,320,180,deep) end
  R(0,h+85,320,155-h,ink)
  if s.dark or s.swing then
   local f=s.elapsed
   for i=1,12 do
    local x=(i*91+f*(s.swing and s.wind or -.55)*170)%339-9
    local y=(i*47+f*(s.swing and 32 or 116))%119+39
    L(x,y,x+(s.swing and s.wind*19 or -3),y+(s.swing and 1 or 8),s.swing and gold or cyan)
   end
  end
  if s.mode==4 and s.op>=4 and s.rivals<3 and (s.job[2]~=3 or s.op==9) then echo(s,false) end
  local n=road(s,h,s.map)
  foes(s,n)
  local colors=paint[s.map]
  if s.burn then
   for j=1,6 do
    local k=(j*43+s.elapsed*282)%88
    local d=j%2==1 and 1 or -1
    local x=160+d*(k+72)
    L(x,h+k+j*4,x+d*23,h+k+23+j*4,j%3==1 and white or colors[8])
   end
  end
  hero(s,h,colors)
  hud(s)
  if s.breaktime>0 then
   R(49,71,222,84,ink)
   R(49,71,222,2,colors[1])
   T(61,80,names[s.map],colors[1])
   T(61,103,s.notice,s.mode==2 and s.best<=record[s.map] and gold or white)
   if s.mode==1 then T(197,103,"RANK "..s.rank,gold) end
   T(61,127,"NEXT     "..names[s.stage%3+1],teal)
  end
 end
 return {new=new,step=step,draw=draw}
end
