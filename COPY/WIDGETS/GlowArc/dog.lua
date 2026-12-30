-- SKY LANCE   /   DEAD AIR
-- ENU coordinates in metres. F, R and U are columns of an aircraft frame.
-- Local stick axes drive flight. A separate camera frame never changes weapon geometry.
return function(a)
 local sin,cos,sqrt,abs,min,max,F=math.sin,math.cos,math.sqrt,math.abs,math.min,math.max,math.floor
 local function clip(v,l,h) return max(l,min(v,h)) end
 local function flight(s,u,dt)
  local rx,ry,rz=s.rx,s.ry,s.rz
  local fx,fy,fz=s.fx,s.fy,s.fz
  local ux,uy,uz=s.ux,s.uy,s.uz
  local r,p,y=u.r,-u.p,clip(u.y or 0,-1,1)
  s.rudder=y
  local t=u.slow and .06 or u.fast and 1 or .47
  local terrain=s.canyon and not u.level
  if terrain then
   -- Low-level coordinated steering. Wings bank into the turn, then
   -- return level when the lateral stick is released.
   local bank=math.atan(-rz,uz)
   y=clip(1.28*u.r*cos(bank)+.76*y,-1,1)
   p=0
   r=clip((u.r*.85-bank)*1.46,-1,1)
  end
  if u.level then
   r=clip(math.atan(rz,uz)*1.55,-1,1)
   p=clip(((s.z<145 and .42 or 0)-fz)*2.8,-1,1)*clip(uz*3,0,1)
   y=0 t=max(.55,t)
  end
  -- A modest change of field of view, filtered in real time.
  local lens=u.slow and 198 or u.fast and 169 or 185
  s.focal=s.focal+(lens-s.focal)*(1-math.exp(-dt*6.6))
  if abs(s.focal-lens)<.06 then s.focal=lens end
  local speed=s.v
  local load=clip((speed-75)/65,.23,1)
  local corner=(1-.0025*abs(speed-183))*load
  local hard=not s.canyon and p>.7 and t<.32 and speed>124 and not u.level
  s.high=hard
  local dv=(85+t*s.top-speed)*(u.slow and 1.34 or u.fast and 1.06 or .75)-17*fz-abs(p)*11
  if hard then dv=dv-43 end
  s.v=clip(speed+dt*dv,68,s.top+112)
  s.stall=s.v<92
  local roll=r*(.46+.54*r*r)*s.rollRate
  local pitch=p*(.57+.43*p*p)*(p<0 and .74 or 1)*s.turnRate*corner*(hard and 1.65 or 1)
  local yaw=y*(.8+.2*y*y)*(s.canyon and .87 or .66)*load
  -- Below stall speed the nose falls with respect to gravity, including inverted flight.
  if s.stall then
   local drop=(92-s.v)*.023
   pitch=pitch-uz*drop yaw=yaw-rz*drop
  end
  if s.z>3150 and fz>0 then
   local down=clip((s.z-3150)*.006,0,1.75)
   pitch=pitch-down*(fz>.997 and 1 or uz) yaw=yaw-down*rz
  end
  local d=1-math.exp(-dt*16)
  s.rr=s.rr+(roll-s.rr)*d s.pr=s.pr+(pitch-s.pr)*d s.yr=s.yr+(yaw-s.yr)*d
  local c,b=cos(s.rr*dt),sin(s.rr*dt)
  rx,ux=rx*c-ux*b,ux*c+rx*b
  ry,uy=ry*c-uy*b,uy*c+ry*b
  rz,uz=rz*c-uz*b,uz*c+rz*b
  c,b=cos(s.pr*dt),sin(s.pr*dt)
  fx,fy,fz=fx*c+ux*b,fy*c+uy*b,fz*c+uz*b
  c,b=cos(s.yr*dt),sin(s.yr*dt)
  fx,rx=fx*c+rx*b,rx*c-fx*b
  fy,ry=fy*c+ry*b,ry*c-fy*b
  fz,rz=fz*c+rz*b,rz*c-fz*b
  if terrain then
   -- Compensate vertical drift from banked rudder turns. A neutral Y
   -- holds the chosen height. Only the pilot can select it or follow the course.
   local goal=-u.p*.64
   fz=s.fz+(goal-s.fz)*(1-math.exp(-5.1*dt))
   local norm=sqrt((1-fz*fz)/max(.00001,fx*fx+fy*fy))
   fx,fy=fx*norm,fy*norm
  end
  -- Rebuild an orthonormal basis to bound roundoff on float-only radios.
  local n=1/sqrt(fx*fx+fy*fy+fz*fz)
  fx,fy,fz=fx*n,fy*n,fz*n
  ux,uy,uz=ry*fz-rz*fy,rz*fx-rx*fz,rx*fy-ry*fx
  n=1/sqrt(ux*ux+uy*uy+uz*uz)
  ux,uy,uz=ux*n,uy*n,uz*n
  s.rx,s.ry,s.rz=fy*uz-fz*uy,fz*ux-fx*uz,fx*uy-fy*ux
  s.fx,s.fy,s.fz=fx,fy,fz s.ux,s.uy,s.uz=ux,uy,uz
  local ds=s.v*dt
  s.x,s.y,s.z=s.x+fx*ds,s.y+fy*ds,min(3500,s.z+fz*ds)
  s.burn,s.bank,s.p=t,clip(s.rr*.205,-1,1),s.pr*.54
  s.elapsed=s.elapsed+dt
 end
 local function project(s,e)
  local x,y,z=e.x-s.x,e.y-s.y,e.z-s.z
  local f=x*s.fx+y*s.fy+z*s.fz
  local r=x*s.rx+y*s.ry+z*s.rz
  local u=x*s.ux+y*s.uy+z*s.uz
  local k=s.focal/max(2,f)
  local dist=sqrt(x*x+y*y+z*z)
  e.d,e.right,e.up,e.front=dist,r,u,f
  e.screenX,e.screenY=160+k*r,113-k*u
  e.aim=f/max(1,dist)
 end
 -- Codename / scene / deadline / objective / encounter sequence / spawn altitude / orders.
 local ops={
  {"BREAKWATER",1,220,"SWEEP",{"FF","FFF","FFF"},780,"Clear all 3 patrols over port."},
  {"WHITE WAKE",2,246,"LANE",{"DD","DFF","DDD"},515,"Open the lane. Sink all pickets."},
  {"COLD ECHO",3,286,"BOMBERS",{"BF","BBF","BBFF"},1020,"Intercept BMRs before release."},
  {"BLACK REEF",4,258,"RIGS",{"SS","GS","PRP"},570,"Kill SAMs. Cut radar before rigs."},
  {"SWITCHYARD",3,292,"DEPOT",{"GGF","SSG","HFR"},650,"Silence AA. Destroy the depot."},
  {"NEEDLE RUN",1,245,"MASK",{"C","GS","HHF"},150,"Under 285 m. 8 gates in 40 sec."},
  {"BLUE HOUR",2,300,"COVER",{"FFF","FFFF","EFF"},1230,"Stop the ace. Protect the tug."},
  {"IRON TIDE",4,308,"FLEET",{"DDF","DDD","VFF"},620,"Kill escorts, then break armor."},
  {"SUN MIRROR",1,277,"ARRAY",{"GGS","SSF","RPR"},555,"Cut 2 dishes before broadcast."},
  {"FALSE NORTH",3,356,"INTERCEPT",{"FFF","BBF","BBFF","EE"},1070,"Stop bombers. Hunt their cover."},
  {"LONG SHADOW",2,275,"DAM",{"SFF","GSS","RRR"},340,"Strike radars from below 420 m."},
  {"UNDERTOW",1,368,"FLEET",{"DDF","VFF","DDG","VEF"},560,"Breach two battle groups."},
  {"GHOST LINE",3,287,"MASK",{"C","GS","SGR","HR"},150,"Under 235 m. 10 gates in 46 sec."},
  {"OPEN CIRCUIT",4,365,"AIRBASE",{"FFF","GGS","SSF","HEG"},650,"Hit HQ when its shield drops."},
  {"LAST LIGHT",1,430,"DUEL",{"FFF","EE","X","X","X"},1070,"Break the screen. Defeat Rook."}
 }
 local planes={
 -- name, top delta, roll, pull, HP, missile range, cooldown, cannon dps, lock
  {"KESTREL",240,2.92,1.18,100,1800,2.28,153,.38},
  {"SWIFT",218,3.65,1.37,86,1490,2.05,202,.32},
  {"MANTA",267,2.48,1.01,125,2210,2.85,134,.52}
 }
 -- Missile name, damage, range, lock time, reload, air / ground / ace.
 -- Values are cos(1.18 * acos(old threshold)) after the 2.3 target-specific
 -- modifiers. Precompute once to keep trigonometry out of refresh().
 local loads={
  {"SEEKER",100,1,1,1,0.9043632509,0.8864444355,0.9361438496},
  {"HAMMER",200,1.15,1.55,1.72,0.9043632509,0.8864444355,0.9763555953},
  {"RAPTOR",94,.61,.50,.58,0.7796150271,0.7796150271,0.7987020164},
 }
 local function arm(s,i)
  local kit,g=loads[i],planes[s.spec]
  s.kit,s.weapon,s.mslHit=i,kit[1],kit[2]
  s.range,s.lockSec,s.reload=g[6]*kit[3],g[9]*kit[4],g[7]*kit[5]
  s.cone,s.groundCone,s.aceCone=kit[6],kit[7],kit[8]
 end
 local function endrun(s,why)
  s.done=why s.detail=s.kills.." KILLS   /   "..F(s.elapsed).." S"
  if s.mode==3 then s.detail=s.passed.." / 36    PERFECT "..s.precise end
 end
 local function place(s)
  s.x,s.y,s.z=0,0,s.canyon and 150 or (s.op==11 and 340 or (s.mode==1 and ops[s.op][6] or 890))
  s.fx,s.fy,s.fz=0,1,0 s.rx,s.ry,s.rz=1,0,0 s.ux,s.uy,s.uz=0,0,1
  s.rr,s.pr,s.yr,s.bank,s.p,s.v,s.burn=0,0,0,0,0,185,.45
  s.stall,s.high=false,false
  s.lookX,s.lookY,s.looking,s.focal=0,0,false,185
  s.rudder,s.trackCam,s.focus,s.blend=0,false,nil,0
  if s.canyon then s.v=254 end
 end
 local function clear(s)
  s.target,s.pin,s.lock,s.active,s.count=nil,nil,0,0,0
  s.next,s.tag,s.hit,s.grace,s.incoming,s.flare,s.decoy=0,0,0,6,0,0,0
  s.guns,s.jam,s.heat,s.cannon,s.cd,s.shot,s.homing=false,false,0,0,0,0,nil
  s.downTime,s.strikeTime=0,0
  s.notice,s.msg,s.track,s.shield,s.threat=0,"",0,false,0
 end
 local function setup(s,n)
  s.resultSaved=nil s.op=n s.leg=0 s.score=0 s.kills=0 s.elapsed=0 s.hp=s.maxHP
  s.streak,s.chain,s.medal,s.result=0,0,nil,nil
  s.gunKills,s.breaks=0,0
  s.scene=s.mode==1 and ops[n][2] or (s.mode==2 and 2 or 4)
  s.time=s.mode==1 and ops[n][3] or (s.mode==2 and 75 or 210)
  s.rng=(s.seed*31+n*977)%65536
  s.canyon=s.mode==1 and (n==6 or n==13)
  s.urgency,s.window,s.exitTime=0,0,0
  s.boat=(s.mode==1 and (n==1 or n==2 or n==7 or n==8 or n==12 or n==15)) and {x=-861,y=2040,z=8} or nil
  s.cameo,s.aceTime,s.phase,s.canyonAlert,s.canyonGates,s.wall,s.lockout=0,0,0,0,0,0,0
  s.calls,s.say,s.talk,s.speaker=nil,nil,0,nil
  s.busy,s.rxText,s.rxTime,s.pending,s.picks=0,nil,0,nil,{}
  s.checkSix,s.warnAt,s.tempAt,s.countdown=4,0,0,false
  s.fireTime,s.bearingAt,s.lastSeek,s.adviceAt=0,0,-7,0
  s.fired,s.evaded,s.intercepted,s.damageTaken,s.rail=0,0,0,0,1
  s.flak,s.exposure,s.salvo,s.cool,s.ground=0,0,0,0,false
  s.help,s.waveTime,s.bound=0,0,0
  if s.mode==1 then
   s.script=nil
   s.script=a.opload(n)
   if not s.script or not s.script.beats then error("Missing ops/op"..(n<10 and "0" or "")..n..".lua") end
  end
  place(s) clear(s)
  s.brief=true s.wait=0 s.blocked=0 s.releaseKey=nil
 end
 local jets,dx,dy,last
 local function new(seed,mode,spec,unlocked,weapon)
  local g=planes[spec or 1]
  local s={seed=seed%977,mode=mode or 1,spec=spec or 1,unlocked=unlocked or 1,ops=ops,
    plane=g[1],top=g[2],rollRate=g[3],turnRate=g[4],maxHP=g[5],range=g[6],reload=g[7],damage=g[8],lockSec=g[9],
    cam={},foes={{},{},{},{}},gates={{},{},{}},passed=0,precise=0,ring=1}
  if last~=s.spec then
   jets={} last=s.spec
   local name=last==1 and "dog" or "jet"..last
   for i=1,5 do jets[i]=a.bitmap(name..(i-1)..".png") end
   if last==2 then dx={-33,-39,-44,-43,-32} dy={-28,-28,-21,-28,-28}
   elseif last==3 then dx={-30,-44,-51,-49,-37} dy={-42,-22,-14,-22,-42}
   else dx={-34,-49,-56,-55,-42} dy={-41,-25,-18,-25,-41} end
  end
  arm(s,weapon or 1)
  setup(s,s.mode==1 and s.unlocked or 1)
  return s
 end
 local function note(s,t,sec,hz)
  s.msg,s.notice=t,sec
  if hz then a.tone(hz,70) end
 end
 local hps={F=90,E=172,B=100,D=172,P=235,S=98,G=85,H=222,R=96,V=336,X=790}
 local endless={"FF","FFF","EF","DFD","EFE","FFEF","BFEE","FEEF"}
 local banks={
  panic={"BANDIT|I'm hit! I'm hit!","BANDIT|Mayday! Going down!","BANDIT|No! My wing!","BANDIT|I'm on fire!","BANDIT|I can't pull up!","BANDIT|Where's my chute?!","BANDIT|I'm spinning! Help!","BANDIT|Bail out! Bail out!","BANDIT|No, no, no!","BANDIT|I lost both engines!","BANDIT|Come on! Pull up!","BANDIT|Get me out of here!","BANDIT|Smoke! I can't see!","BANDIT|Somebody answer me!","BANDIT|Ejecting! Cover me!","BANDIT|Hold on, hold on!"},
  bomber={"BANDIT|Crew, bail out!","BANDIT|The bay's on fire!","BANDIT|Get out! Jump!","BANDIT|We've lost the tail!"},
  last={"PIP|One left. Stay on him.","AWACS|One hostile left.","PIP|Just one more, Lark.","AWACS|One contact left."},
  gun={"PIP|Nice shooting, Lark!","PIP|You cut him in half!","LARK|Guns did the trick.","AWACS|Gun kill confirmed."},
  double={"PIP|Two in a row!","AWACS|Double kill, Lark.","PIP|Leave one for me!"},
  ace={"BANDIT|How did he get me?!","BANDIT|No! I'm out of flares!","BANDIT|He read my turn!","PIP|You got their ace!"},
  rook={"ROOK|No! I'm going down!"},
  cheer={"DECK|They're protecting us!","DECK|Look! Our fighters!","DECK|Those jets came back!","DECK|Dad, they're with us!"},
  channel={"DECK|Look! Open water!","DECK|We made it through!","DECK|The guns went quiet!","DECK|Mom, we're past them!"},
  sister={"DECK|Mom! That's his plane!","DECK|The tug's still moving!","DECK|Look! The tow held!"},
  deck={"DECK|They stayed with us!","DECK|The big ship's sinking!","DECK|Look! The strait's open!"},
  harbor={"DECK|I can see the harbor!","DECK|We're almost home!","DECK|Look! The harbor lights!"},
  ship={"BANDIT|Abandon ship!","BANDIT|We're taking water!","BANDIT|Fire on the bridge!","AWACS|Destroyer sunk.","PIP|She's going under!"},
  heavy={"PIP|Battleship's down!","AWACS|Big ship is sinking.","BANDIT|All hands, jump!"},
  radar={"AWACS|Radar destroyed.","PIP|That dish is gone.","LARK|Radar down."},
  rig={"PIP|Rig's on fire!","AWACS|Platform destroyed.","BANDIT|Get off the rig!"},
  sam={"PIP|Launcher down.","AWACS|Missile site down.","BANDIT|The rack's cooking off!","LARK|That's one less threat."},
  flak={"PIP|That gun's quiet.","AWACS|Gun destroyed.","BANDIT|Our gun's gone!","LARK|Gun pit down."},
  base={"PIP|Direct hit on the base!","AWACS|Building destroyed.","BANDIT|The roof's coming in!"},
  hit={"PIP|Hit! Still moving.","AWACS|Hit. Target active.","PIP|Good hit! Go again.","AWACS|Hit. Still in play.","LARK|Needs another pass."},
  miss={"PIP|He dodged it!","BANDIT|Shook him off!","PIP|He broke the lock!","LARK|Missile missed.","AWACS|No hit. Reengage."},
  alert={"PIP|Missile! Break!","AWACS|Missile inbound!","PIP|Break now, Lark!","AWACS|Evade! Evade!","PIP|Watch it! Missile!"},
  evade={"PIP|It missed!","LARK|I'm clear!","AWACS|Threat evaded.","PIP|Nice break!"},
  decoy={"LARK|Flares out!","PIP|It took the bait!","LARK|Flares away.","PIP|Good flares!"},
  dmg={"PIP|Lark, you all right?","LARK|I'm hit. Still flying.","PIP|You took a hit!","LARK|Felt that one."},
  critical={"PIP|Stay with me, Lark!","LARK|Keep flying. Come on.","PIP|Get out of there!"},
  tail={"PIP|Bandit on your six!","AWACS|Check six, Lark!","PIP|Behind you! Turn!","AWACS|Bandit behind you."},
  hot={"LARK|Guns hot. Cooling.","PIP|Let the gun cool!","LARK|Cannon overheated."},
  low={"AWACS|Pull up!","PIP|Watch the ground!","PIP|Up, Lark! Pull up!"},
  high={"PIP|Too high! Get down!","AWACS|Below the radar!"},
  mid={"PIP|Halfway. Keep going.","AWACS|Halfway through.","PIP|Halfway. Still clear."},
  exit={"AWACS|Clear of the canyon.","PIP|They never saw us!","LARK|Made it through."},
  urgent={"PIP|Hurry! He's closing!","AWACS|Time's running out!","PIP|We're out of time!"},
  left={"PIP|Target to your left.","AWACS|Contact left of you.","PIP|Look left, Lark!"},
  right={"PIP|Target to your right.","AWACS|Contact right of you.","PIP|Look right, Lark!"},
  above={"PIP|Look up. There he is!","AWACS|Target above you."},
  below={"PIP|Look under your nose.","AWACS|Target below you."},
  rear={"PIP|Turn around, Lark.","AWACS|Target behind you."},
  near={"PIP|He's all yours!","AWACS|Target dead ahead."},
  shield={"AWACS|Shield up. Switch!","PIP|Pick another target."},
  escort={"PIP|Kill the escorts!","AWACS|Escorts first."},
  dish={"AWACS|The radar protects it.","PIP|Hit the dish first!"},
  ceiling={"AWACS|Below four twenty!","PIP|Get lower to attack!"},
  timer={"AWACS|Twenty seconds left!","PIP|Twenty seconds, Lark!"},
 }
 -- Aircrew radio and on-deck dialogue share the text strip. Weapon
 -- confirmations have their own header and never delay a line.
 local function radio(s,group)
  s.calls=group s.cursor=0 s.say=nil s.intercept=nil
  -- A first pass at a new group often starts with a missile. Leave it an
  -- opening. Pip introduces himself immediately on the very first launch.
  s.talk=(s.op==1 and s.leg==1 or s.canyon or s.phase>0) and 0 or .69
 end
 local celebration={sister=true,cheer=true,channel=true,deck=true,harbor=true}
 local function send(s,kind)
  local rows=banks[kind]
  local i=(s.picks[kind] or s.seed+5+(s.op-1)*7)%#rows+1
  s.picks[kind]=i
  local row=rows[i]
  local k=string.find(row,"|",1,true)
  s.rxSpeaker=string.sub(row,1,k-1)
  s.rxText=string.sub(row,k+1)
  s.rxTime=celebration[kind] and 2.6 or min(2.35,1.22+#s.rxText*.05)
  s.busy=s.rxTime
  s.pending=nil
 end
 local function ready(s,g)
  if s.busy>0 then return false end
  if s.say then return false end
  if s.calls and s.cursor==1 and s.calls[2] and not (s.op>=13 and s.leg==#ops[s.op][5]) then
   if (g=="panic" or g=="bomber" or g=="ace") and s.op~=2 and not s.intercept then
    s.intercept=true
   elseif g~="alert" and g~="low" and g~="high" then return false end
  end
  if celebration[g] and s.calls and s.cursor<#s.calls then return false end
  if g=="rook" and s.calls and s.cursor==0 then return false end
  return true
 end
 local function react(s,g,p,life)
  if s.mode==3 or s.silent or s.done then return end
  if s.pending and s.priority>p then return end
  if ready(s,g) then send(s,g)
  elseif life and life>s.busy then s.pending,s.priority,s.expire=g,p,life end
 end
 local function talk(s,dt)
  if s.mode==3 then return end
  s.busy=s.busy-dt
  s.rxTime=s.rxTime-dt
  s.fireTime=s.fireTime-dt
  if s.rxTime<=0 then s.rxText=nil end
  s.talk=s.talk-dt
  if s.talk<=0 then s.say=nil end
  -- Give direct replies a turn on a busy channel. Keep urgent warnings
  -- and missile calls time-sensitive, never bury short exchanges in chatter.
  local reply=s.calls and s.talk<=0 and s.cursor==1 and s.calls[2] and
      not (s.op>=13 and s.leg==#ops[s.op][5])
  if reply and s.pending and s.priority<6 and s.busy<=0 then s.pending=nil end
  if s.pending then
   s.expire=s.expire-dt
   local g=s.pending
   if s.expire<=0
    or g=="alert" and s.incoming<=0 or g=="last" and s.active~=1
    or g=="hit" and (not s.homing or s.homing.hp<=0)
    or (g=="urgent" or g=="timer") and s.window<=0 then s.pending=nil
   elseif ready(s,g) then send(s,g) end
  end
  if s.calls and s.talk<=0 then
   local j=s.cursor+1
   -- The captain cannot answer before the jammer falls. The final scene
   -- waits for the ace to go down and his last caption to finish.
   if (s.op==13 and s.leg==4 and j==2 and s.dishes>0)
    or (s.op==14 and s.leg==4 and j==2 and s.foes[1].hp>0)
    or (s.op==15 and s.phase==3 and j>=2 and (s.active>0 or s.pending=="rook")) then return end
   local row=s.calls[j]
   if not row then s.calls=nil return end
   if s.busy>0 then return end
   local k=string.find(row,"|",1,true)
   s.speaker=string.sub(row,1,k-1)
   s.say=string.sub(row,k+1)
   s.cursor=j s.talk=2.50 s.rxText=nil
   s.busy=s.talk
  end
 end
 -- Bearings are relative to the pilot's nose, regardless of the chase camera.
 -- Determine the direction only when the channel is clear. Do not cache it.
 local function vector(s,e)
  if s.mode==3 or s.silent or s.incoming>0 or s.busy>0 or s.say or s.pending or s.shot>0 then return end
  if s.calls and not (s.op>=13 and s.leg==#ops[s.op][5] and s.cursor==1) then return end
  if s.elapsed>=s.adviceAt then
   local g
   if s.op==11 and s.leg==3 and s.z>420 then g="ceiling"
   elseif e.shield then
    g=e.k=="V" and "escort" or e.k=="P" and "dish" or "shield"
   end
   if g then
    s.adviceAt=s.elapsed+9 s.bearingAt=s.elapsed+5
    react(s,g,3) return
   end
  end
  local chosen=s.track>4.1 and e==s.pin
  if s.elapsed<s.bearingAt or s.lockout>0 or e.shield or e.ready then return end
  if not chosen and (s.waveTime<3.5 or e.aim>.66 or s.elapsed<s.lastSeek+11) then return end
  local g
  if e.aim<-.68 then g="rear"
  elseif e.aim>.965 then g="near"
  elseif abs(e.up)>abs(e.right) then g=e.up<0 and "below" or "above"
  else g=e.right<0 and "left" or "right" end
  s.bearingAt=s.elapsed+5.5 s.lastSeek=s.elapsed
  react(s,g,2)
 end
 local groundCalls={D="ship",V="heavy",P="rig",R="radar",S="sam",G="flak",H="base"}
 local function down(s,e,h)
  if s.mode==3 then return end
  local k=e.k
  if k=="X" then react(s,"rook",10,7)
  elseif s.boat and s.active==0 and s.leg==#ops[s.op][5] then
   react(s,s.op==1 and "cheer" or s.op==2 and "channel" or s.op==7 and "sister" or s.op==8 and "deck" or "harbor",10,9)
  elseif e.ground then
   if s.op==13 and s.leg==4 and k=="R" or s.op==14 and k=="H" then return end
   react(s,groundCalls[k],4,1.28)
  elseif k=="B" then react(s,"bomber",6,1.62)
  elseif k=="E" then react(s,"ace",6,1.65)
  elseif s.kills==1 or (s.kills+s.op)%2==0 then react(s,"panic",6,1.71)
  elseif h<s.mslHit and s.kills%3~=0 then react(s,"gun",4,1.35)
  elseif s.chain==2 then react(s,"double",4,1.35)
  elseif s.active==1 then react(s,"last",4,1.35)
  else react(s,"panic",5,1.71) end
 end
 local function center(s,y)
  return (s.op==6 and 1 or 1.2)*(310*(1-cos(y*.00123))+175*sin(y*.00215))
 end
 local function route(s)
  for j=1,3 do
   local e=s.gates[j]
   e.y=(s.canyonGates+j)*1100
   e.x,e.z,e.size=center(s,e.y),147,s.op==6 and 106 or 86
   project(s,e)
  end
 end
 local function wave(s)
  s.leg=s.leg+1
  local patrol=s.mode==2
  local group=patrol and endless[s.leg<=8 and s.leg or 5+s.leg%4] or ops[s.op][5][s.leg]
  if patrol then s.scene=(s.leg//3+1)%4+1 else radio(s,s.script.beats[s.leg]) end
  s.window=0 s.urgency=0
  if s.op==7 and s.leg==3 then s.window=87
  elseif s.op==9 and s.leg==3 then s.window=100 end
  s.grace=5 s.next=0 s.waveTime=0 s.track=0 s.threat=0 s.flak=0
  s.target,s.pin,s.lock,s.homing,s.shot,s.cd=nil,nil,0,nil,0,0
  s.focus=nil
  s.guns=false s.jam=false s.heat=0 s.exposure=0 s.flare=0
  s.downTime,s.strikeTime=0,0
  if group=="C" then
   s.run=s.op==6 and 40 or 46 s.lastGate=s.op==6 and 8 or 10
   s.roof=s.op==6 and 285 or 235 s.half=s.op==6 and 245 or 211
   s.canyon=true s.count=0 s.active=0 route(s)
   return
  end
  local h=math.atan(s.fx,s.fy)
  if abs(s.fz)>.97 then h=math.atan(s.ry,-s.rx) end
  s.count,s.active=#group,#group
  if group=="X" then s.phase=s.leg-2 end
  s.defended=false s.dishes=0
  for i=1,#group do
   local e=s.foes[i]
   local k=string.sub(group,i,i)
   local flying=k=="F" or k=="E" or k=="B" or k=="X"
   e.k,e.ground,e.ace,e.ordinary=k,not flying,k=="E" or k=="X",k=="F" or k=="B"
   local bearing=h+(i-(#group+1)*.5)*(flying and .365 or .294)
   if s.leg>1 then bearing=bearing+sin(s.leg*2.33+s.seed*.26)*.48 end
   local dist=(not flying and 1770 or k=="B" and 1610 or e.ace and 1510 or 1240)+i*89
   e.x,e.y=s.x+sin(bearing)*dist,s.y+cos(bearing)*dist
   e.z=e.ground and 19 or clip(s.z+(i%2==0 and -123 or 87),270,2450)
   e.h,e.turn=bearing+(i%2==0 and -1 or 1)*(s.leg==1 and .42 or 1.12),0
   e.phase=(s.seed%13)*.42+i*2+s.leg
   e.hp,e.max,e.burst,e.flash,e.jink=hps[k],hps[k],0,0,0
   e.speed=e.ground and ((k=="D" or k=="V") and 19 or 0) or k=="B" and 118 or e.ace and 211 or 144
   e.run=k=="B" and not patrol and (s.op==3 and 72 or 65) or 0
   e.shield=k=="V" or k=="P" or (k=="H" and s.op==14)
   if e.shield then s.defended=true end
   if k=="R" then s.dishes=s.dishes+1 end
   e.vx,e.vy,e.vz=sin(e.h)*e.speed,cos(e.h)*e.speed,0
   e.pip,e.evade,e.flare,e.ready,e.fall=nil,0,0,false,0
   project(s,e)
   if not s.target and not e.shield then s.target=e end
  end
  if s.leg>1 then
   s.hp=min(s.maxHP,s.hp+(patrol and 14 or 20))
   note(s,group=="X" and "ROOK" or "SECTOR "..s.leg,.9,1090)
  end
 end
 local function hurt(s,amount)
  s.hp=max(0,s.hp-amount) s.hit=.4 s.damageTaken=s.damageTaken+amount
  note(s,"DMG  -"..amount,.7,105)
  if s.hp<=0 then endrun(s,"JET LOST")
  else react(s,s.hp/s.maxHP<.3 and "critical" or "dmg",5,.95) end
 end
 local function finish(s)
  s.score=s.score+F(s.time*12+s.hp*7)+s.gunKills*320
  local ratio=s.time/ops[s.op][3]+s.hp/s.maxHP
  s.medal=ratio>=1.56 and (s.gunKills>0 or s.breaks>0 or s.canyonGates>=8) and "S" or ratio>=1.22 and "A" or ratio>=.82 and "B" or "C"
  s.unlocked=max(s.unlocked,min(15,s.op+1))
  s.result=true s.wait=.55 s.brief=true
 end
 local function damage(s,e,h)
  if e.shield or (s.op==11 and e.k=="R" and s.z>420) or e.hp<=0 or s.next>0 then return end
  if e.k=="X" and s.lockout>0 then return end
  -- Only stamp real damage. A scripted zero-damage phase handoff, a
  -- protected target and a boss waiting for radio must not report HIT.
  if h>0 and not e.ready then s.strikeTime=.42 end
  e.hp=e.hp-h e.flash=.12
  if e.k=="X" and s.phase<3 then
   local threshold=s.phase==1 and 536 or 267
   if e.hp<=threshold then
    e.hp=threshold
    if s.calls then e.ready=true return end
    e.ready=false e.jink=s.phase==1 and 1 or -1
    s.leg=s.leg+1 s.phase=s.phase+1
    s.lockout=2.0 s.waveTime=0 s.grace=3 s.incoming=0 s.shot=0 s.lock=0
    s.hp=min(s.maxHP,s.hp+12) s.flare=0
    s.score=s.score+1550 e.evade=2.05 e.flare=.95 e.h=e.h+1.65
    radio(s,s.script.beats[s.leg])
    note(s,s.phase==2 and "ROOK / BREAK" or "ROOK / LAST",1.4,305)
    return
   end
  end
  if e.hp>0 then
   if h==s.mslHit and not e.ready then react(s,"hit",3,.66) end
   return
  end
  s.kills=s.kills+1 s.active=s.active-1
  if e.k=="R" then s.dishes=s.dishes-1 end
  if s.window>0 and ((s.op==7 and e.k=="E") or (s.op==9 and s.dishes==0)) then
   s.score=s.score+F(s.window*12) s.window=0
  end
  s.chain=s.streak>0 and min(5,s.chain+1) or 1 s.streak=12
  s.score=s.score+F(e.max*7)+s.chain*120+max(0,500-F(e.d*.38))
  if s.mode==2 then s.time=min(130,s.time+max(5,14-F(s.leg*.5))) end
  down(s,e,h)
  e.burst=.66
  e.fall=e.ground and 0 or 1.72
  if e.fall>0 then e.vz=min(-48,e.vz-56) end
  if e==s.target then s.target,s.pin,s.lock=nil,nil,0 end
  s.downTime,s.strikeTime=.95,0
  a.tone(162,70)
  if s.active==0 then
   s.next=2.55 s.urgency=0 s.incoming=0 s.shot=0 s.target=nil s.lock=0 s.flak=0
  end
 end
 local function move(s,e,dt)
  local k=e.k
  local x,y,z=s.x-e.x,s.y-e.y,s.z-e.z
  local d=max(1,sqrt(x*x+y*y))
  local ex,ey=sin(e.h),cos(e.h)
  local face=(x*ex+y*ey)/d
  e.phase=e.phase+dt
  e.evade=e.evade-dt e.flare=e.flare-dt
  if not e.ground then
   if e.run>0 then
    e.run=e.run-dt
    s.threat=s.threat==0 and e.run or min(s.threat,e.run)
    if e.run<=0 then endrun(s,"BOMBER THROUGH") return end
   end
   local turn
   if e.evade>0 then turn=e.jink
   elseif k=="B" and d<2000 then turn=.15*sin(e.phase)
   elseif k=="X" and s.phase==2 and d<1160 then turn=sin(e.phase*.98)>.12 and 1 or -.87
   elseif e.ordinary and s.waveTime<3.4 then turn=.21*sin(e.phase)
   elseif d>1120 or (face>.18 and d>545) then
    turn=clip((x*ey-y*ex)*2.1/d,-1,1)
    if face<-.5 then turn=turn<0 and -1 or 1 end
   else turn=sin(e.phase*1.18)*(e.ace and .92 or .61) end
   e.turn=e.turn+(turn-e.turn)*dt*(e.evade>0 and 6 or 2.6)
   e.h=e.h+e.turn*dt*(e.evade>0 and 1.72 or k=="X" and (s.phase==2 and 1.43 or 1.13) or e.ace and 1 or .59)
   local v=e.speed+clip((d-1700)*.24,0,242)
   if k=="X" then v=v+(s.phase==2 and 42 or s.phase==3 and -28 or 12) end
   e.vx,e.vy=ex*v,ey*v
   e.vz=clip(z*.28+sin(e.phase*1.51)*(e.ace and 82 or 27),-96,96)
   if k=="X" then
    if s.phase==3 and d>670 then e.vz=max(-135,e.vz-69)
    elseif s.phase==1 then e.vz=clip(e.vz+44*cos(e.phase),-124,124) end
   end
   e.z=clip(e.z+dt*e.vz,128,2890)
  end
  e.x,e.y=e.x+e.vx*dt,e.y+e.vy*dt
  e.flash=e.flash-dt
  e.shield=(k=="V" and s.active>1) or (k=="P" and s.dishes>0) or (k=="H" and s.op==14 and s.waveTime<5.72)
  if k=="X" then
   -- ROOK's last attack is a low crossing burst. Break his nose line,
   -- do not waste the flare cooldown on the cannon.
   if s.phase==3 and e.d<843 and face>.81 and abs(z)<205 and s.lockout<=0 then
    s.urgency=s.urgency+dt
    if s.urgency>1.26 then
     s.urgency=0 s.flak=.46 s.gunSite=e
     if abs(s.rr)<1.13 and not s.high then hurt(s,13) end
    end
   else s.urgency=max(0,s.urgency-2*dt) end
  end
  project(s,e)
  if k=="G" then
   if e.d<1080 and s.waveTime>2.4 then
    s.exposure=s.exposure+dt
    if s.exposure>1.64 then
     s.exposure=0 s.flak=.41 s.gunSite=e
     if s.v<252 and abs(s.rr)<1.11 then hurt(s,9) end
    end
   end
   return
  end
  if s.grace>0 or s.incoming>0 then return end
  local sam=k=="S"
  if ((k=="D" or k=="V" or sam) and e.d<(sam and 2390 or 1640)) or
     (not e.ground and k~="B" and e.d<1870 and face>(e.ace and .12 or .51) and abs(z)<660 and d>115) then
   s.incoming=sam and 2.2 or k=="X" and 2.18 or 2.68
   s.lx,s.ly,s.lz=s.fx,s.fy,s.fz
   s.salvo=sam and 28 or k=="X" and 34 or e.ordinary and 16 or 22
   s.grace=s.mode==2 and max(5,9-s.leg*.33) or k=="X" and (s.phase==3 and 4.5 or 5.8) or sam and 6.3 or e.ace and 7.5 or 9.3
   a.tone(480,120)
   react(s,"alert",7,.35)
  end
 end
 -- One draw from a bounded local generator per air-to-air missile, never
 -- per tick. This leaves the other games' random streams undisturbed.
 local function incomingShot(s,e)
  if e.ground then return false end
  s.rng=(s.rng*25173+13849)%65536
  local probability=e.ordinary and .10 or e.k=="E" and .24 or s.phase==2 and .35 or s.phase==3 and .16 or .25
  s.fired=s.fired+1
  if s.rng>=65536*probability then return false end
  s.evaded=s.evaded+1
  e.jink=s.rng%2==0 and -1 or 1
  if s.rng%4<2 then
   e.flare=.86 note(s,"DECOY",.8,307)
  else
   e.evade=1.28 note(s,"EVADED",.8,397)
  end
  return true
 end
 -- The kill registers at impact. A wreck has no targeting, damage or AI.
 local function debris(s,e,dt)
  e.burst=e.burst-dt
  if (e.fall or 0)>0 then
   e.fall=e.fall-dt
   e.z=e.z+e.vz*dt-20*dt*dt
   e.vz=e.vz-40*dt
   if e.z<=2 then e.z=2 e.fall=0 e.burst=.42 end
  end
  e.x=e.x+e.vx*dt e.y=e.y+e.vy*dt
  project(s,e)
 end
 local function fight(s,u,dt)
  s.waveTime=s.waveTime+dt
  if s.next>0 then
   s.guns=false s.target=nil s.lock=0 s.threat=0
   for i=1,s.count do
    local e=s.foes[i]
    if e.burst>0 or (e.fall or 0)>0 then debris(s,e,dt) end
   end
   s.next=max(.001,s.next-dt)
   if s.next<.002 and not s.calls and not (s.pending and s.priority>=10) and
      (s.mode~=1 or s.leg<#ops[s.op][5] or s.busy<=0 and s.rxTime<=0) then
    if s.mode==1 and s.leg>=#ops[s.op][5] then finish(s)
    elseif s.mode==1 and s.op==3 and s.leg==1 then
     s.cameo=9.1 s.next=0 radio(s,s.script.ace) s.talk=2.02
    else wave(s) end
   end
   return
  end
  if s.phase>0 and s.foes[1].ready and not s.calls then damage(s,s.foes[1],0) end
  if s.window>0 then
   s.window=s.window-dt
   if s.window>19 and s.window<=20 and not s.countdown then
    s.countdown=true react(s,"timer",6,.85)
   elseif s.window>5 and s.window<=6 and s.countdown==true then
    s.countdown=2
    if s.op==7 then react(s,"urgent",7,.65) end
   end
   if s.window<=0 then endrun(s,s.op==7 and "TUG LOST" or "ORDER SENT") return end
  end
  s.threat=0
  local target,best,gun,err=nil,-5,nil,1
  if s.cycle then
   local prev=0
   for i=1,s.count do if s.target==s.foes[i] then prev=i end end
   for j=1,s.count do
    local e=s.foes[(prev+j-1)%s.count+1]
    if e.hp>0 then s.pin=e s.track=6 break end
   end
  end
  s.track=s.track-dt
  local oldExposure=s.exposure
  for i=1,s.count do
   local e=s.foes[i]
   if e.hp<=0 and (e.burst>0 or (e.fall or 0)>0) then debris(s,e,dt) end
   if e.hp>0 then
    move(s,e,dt)
    if s.done then return end
    local q=e.aim-min(1,e.d*.00036)*.2
    if e==s.target then q=q+.067 end
    if e.k=="B" then q=q+.125 elseif e.k=="S" then q=q+.073 end
    if e.k=="E" and s.window>0 then q=q+.28 end
    if e.shield then q=q-2.4 end
    -- While SB is down keep the selected contact even behind the wing.
    -- A press of 6 pre-empts that contact on this very frame.
    if s.track>0 and e==s.pin then q=3 end
    if s.trackCam and not s.cycle and e==s.target then q=4 end
    if q>best then target,best=e,q end
    if s.mode~=3 and not e.ground and e.k~="B" and e.aim<-.77 and e.d<1020 and s.elapsed>s.checkSix and s.incoming<=0 then
     s.checkSix=s.elapsed+14 s.bearingAt=s.elapsed+5 react(s,"tail",2)
    end
    e.pip=nil
    if e.d<945 and e.front>22 then
     local t=e.d/1450
     local px,py,pz=e.vx*t,e.vy*t,e.vz*t
     local x=e.right+px*s.rx+py*s.ry+pz*s.rz
     local y=e.up+px*s.ux+py*s.uy+pz*s.uz
     do
      local z=e.front+px*s.fx+py*s.fy+pz*s.fz
      e.leadR,e.leadU,e.leadF=x,y,z
     end
     e.pip,e.py=160+x*s.focal/e.front,113-y*s.focal/e.front
     local sq=x*x+y*y
     local miss=sq/(e.d*e.d)
     -- +40% radius on both the angular and close-range gates (squared).
     if not e.shield and miss<err and (miss<(e.ace and .01176 or .0294) or sq<(e.ground and 2470 or 960)) then gun,err=e,miss end
    end
   end
  end
  if oldExposure==s.exposure then s.exposure=max(0,s.exposure-2*dt) end
  -- SC is a manual release. A dry release also spends the cooldown.
  -- Only a real evasion can earn combat points or a reply from the wingman.
  local released=u.C and s.flare<=0
  if released then
   s.flare=7.8 s.decoy=1
   if s.incoming<=0 then note(s,"FLARES",.62,1240) end
  end
  if s.incoming>0 then
   local escape=s.fx*s.lx+s.fy*s.ly+s.fz*s.lz<.05
   if released or escape then
    if escape then s.breaks=s.breaks+1 end
    s.incoming=0 s.score=s.score+(escape and 200 or 75)
    react(s,escape and "evade" or "decoy",3,.68)
    note(s,escape and "BREAK  +200" or "EVADED",.82,1640)
   else
    local old=s.incoming s.incoming=old-dt
    if s.incoming<=0 then
     hurt(s,s.salvo)
     if s.done then return end
    elseif F(old*4)~=F(s.incoming*4) then a.tone(540,65) end
   end
  end
  if s.target~=target then s.target=target s.lock=0 end
  local e=target
  local cone=e and (e.ace and s.aceCone or e.ground and s.groundCone or s.cone) or 1
  if e and not e.ready and not e.shield and s.lockout<=0 and (s.op~=11 or e.k~="R" or s.z<=420) and e.aim>cone and e.d<s.range and e.d>42 then
   if s.lock<1 and s.lock+dt/s.lockSec>=1 then a.tone(1320,60) end
   s.lock=min(1,s.lock+dt/s.lockSec)
  else s.lock=0 end
  if s.shot>0 then
   s.shot=s.shot-dt
   if s.homing.hp<=0 then s.shot=0
   elseif s.miss and s.shot<=.36 then s.shot=0 react(s,"miss",4,.78)
   elseif s.shot<=0 then damage(s,s.homing,s.mslHit) end
  end
  if s.next<=0 and u.b and s.lock==1 and s.cd<=0 and s.shot<=0 and s.target then
   s.cd,s.shot,s.lock,s.homing=s.reload,.13+e.d/1380,0,e
   s.flight,s.launchD=s.shot,e.d
   if not s.silent then
    s.fireCall=e.ground and "AWACS   RIFLE" or "AWACS   FOX 2"
    s.fireTime=1.02
   end
   s.mx,s.my,s.mz=s.x,s.y,s.z
   s.rail=-(s.rail or 1)
   a.tone(860,80)
   s.miss=incomingShot(s,e)
  end
  if e and e.hp>0 and not u.a and not (u.b and s.lock>0) then vector(s,e) end
  s.guns=s.next<=0 and u.a and not s.jam and s.active>0
  if s.guns then
   s.heat=min(1,s.heat+dt*.455)
   if s.heat>=1 then
    s.jam=true
    if s.elapsed>s.tempAt then s.tempAt=s.elapsed+17 react(s,"hot",2) end
   end
   if gun and gun.hp>0 then damage(s,gun,dt*s.damage) if gun.hp<=0 then s.gunKills=s.gunKills+1 end end
   s.cannon=s.cannon-dt
   if s.cannon<=0 then s.cannon=.15 a.tone(220,26) end
  else
   s.heat=max(0,s.heat-dt*.67)
   if s.jam and s.heat<=.10 then s.jam=false end
  end
 end
 local function canyon(s,dt)
  s.run=s.run-dt
  local x=abs(s.x-center(s,s.y))
  local wall=x>s.half or s.y< -100
  s.wall=clip(s.wall+(wall and dt or -2*dt),0,2)
  s.canyonAlert=clip(s.canyonAlert+dt*(s.z>s.roof and 1 or -.5),0,4)
  if s.wall>.64 or x>s.half+79 then endrun(s,"CANYON WALL") return end
  if s.canyonAlert>2.4 then endrun(s,"RADAR DETECTED") return end
  if s.run<=0 then endrun(s,"WINDOW CLOSED") return end
  if s.y>=s.gates[1].y then
   local d=(s.x-s.gates[1].x)^2+(s.z-s.gates[1].z)^2
   s.canyonGates=s.canyonGates+1
   if d<s.gates[1].size^2 then s.score=s.score+570 a.tone(1020,45)
   else s.score=s.score+115 end
   if s.canyonGates==s.lastGate//2 then react(s,"mid",4,.9) end
   if s.canyonGates>=s.lastGate then
    react(s,"exit",5,.75)
    s.canyon=false s.next=1.6
    note(s,"UNDETECTED",1.5,1540)
    return
   end
  end
  route(s)
 end
 local function rings(s)
  for j=1,3 do
   local n=s.ring+j-1
   local e=s.gates[j]
   local w=min(1,(n-1)*.135)
   e.x,e.y,e.z=520*w*sin(n*.965),830*n,890+w*(386*sin(n*.72)+158*cos(n*1.16))
   e.size=217-n*2.1
   project(s,e)
  end
 end
 -- Screen focus is separate from fire control. Slew around the shorter
 -- arc on handoff. Relax the camera near the bore for manual aiming.
 local function wrap(x)
  return (x+3.14159265)%6.28318531-3.14159265
 end
 local function gaze(s,u,dt)
  local e=s.trackCam and s.target
  if e and e.hp>0 and s.next<=0 then
   if e~=s.focus then s.blend=.255 end
   local flat=sqrt(e.front*e.front+e.right*e.right)
   -- At the vertical pole, hold azimuth instead of spinning on tiny
   -- lateral errors. Around the nose the reticle stays still and the
   -- target crosses it. Outside 30 degrees the camera follows fully.
   local tx=flat>max(.001,e.d*.042) and math.atan(e.right,e.front) or s.lookX
   local ty=math.atan(e.up,flat)
   if e.aim>.8660254 then
    local q=clip((sqrt(max(0,2-2*e.aim))-.105)/.41264,0,1)
    q=q*q*(3-2*q)
    tx=tx*q
    local blend=q
    -- Leave room above the aircraft for a low contact and its lead pip.
    if ty<0 then
     q=clip((-ty-.05)/.195,0,1)
     q=max(blend,q*q*(3-2*q))
    end
    ty=ty*q
   end
   local k=min(1,dt/max(.001,s.blend))
   local limit=dt*12.6
   s.blend=max(0,s.blend-dt)
   s.lookX=wrap(s.lookX+clip(wrap(tx-s.lookX)*k,-limit,limit))
   s.lookY=s.lookY+clip((ty-s.lookY)*k,-limit,limit)
   s.focus=e
  elseif s.trackCam and s.active>0 and not s.target then
   -- Between a kill and the next selection do not jerk toward the nose.
   s.focus=nil
  else
   s.focus=nil
   local x,y=u.cx or 0,u.cy or 0
   local mix=1-math.exp(-dt*15)
   local tx=x*(.55+.45*x*x)*3.14159
   if abs(s.lookX)<.006 and abs(tx)>.10 then s.lookX=0 end
   s.lookX=wrap(s.lookX+wrap(tx-s.lookX)*mix)
   s.lookY=s.lookY+(y*1.418-s.lookY)*mix
  end
  s.looking=s.focus~=nil or abs(s.lookX)+abs(s.lookY)>.036
 end
 local function step(s,u,dt)
  if s.done then return end
  s.center=abs(u.p)<=.06
  s.pitch=u.p
  if s.brief then
   s.wait=s.wait-dt
   -- Key events are rising edges. Centering while held never starts flight.
   s.releaseKey=u.a and 1 or (s.mode==3 and u.b and 2 or nil)
   s.blocked=s.center and 0 or max(0,s.blocked-dt)
   if s.result then s.exitTime=s.exitTime+dt end
   if s.wait>0 then return end
   if s.result then
    if u.A then
     if s.op==15 then s.win=true endrun(s,"DEAD AIR CLEAR")
     else setup(s,s.op+1) end
    elseif u.B then setup(s,s.op) end
   elseif u.A or (s.mode==3 and u.B) then
    if not s.center then s.blocked=2.5 return end
    s.brief=false
    if s.mode==3 then s.free=u.B rings(s) else wave(s) end
    if s.boat then project(s,s.boat) end
    talk(s,0)
    a.tone(997,80)
   elseif u.next and s.mode~=3 then
    arm(s,s.kit%3+1) a.tone(700+130*s.kit,40)
   elseif s.mode==1 and (u.B or u.C) then
    setup(s,(s.op-1+(u.B and -1 or 1))%s.unlocked+1)
   end
   return
  end
  talk(s,dt)
  if s.cameo>0 then
   local old=s.cameo
   s.cameo=old-dt
   if old>7.08 and s.cameo<=7.08 then a.tone(116,125) end
   if s.cameo<=0 then
    if s.calls then s.cameo=.001
    else s.cameo=0 wave(s) end
   end
   return
  end
  s.cycle=u.next and true or false
  s.trackCam=u.trackCam and s.mode~=3 and not s.canyon or false
  if not s.free and s.next<=0 then s.time=max(0,s.time-dt) end
  s.streak,s.notice,s.hit,s.decoy=s.streak-dt,s.notice-dt,s.hit-dt,s.decoy-dt
  s.flare,s.cd,s.grace=s.flare-dt,s.cd-dt,s.grace-dt
  s.flak=s.flak-dt s.lockout=s.lockout-dt
  s.downTime,s.strikeTime=s.downTime-dt,s.strikeTime-dt
  if s.next>0 then
   -- Leave the pilot in control during regroup. No extra descent if
   -- a ship was destroyed right in front of the nose.
   if s.mode==1 and s.leg==#ops[s.op][5] then s.help=1.1
   elseif s.z<210 and s.fz<0 and not u.level then s.help=1.1 end
  end
  if s.help>0 and s.next>0 then
   s.help=s.help-dt
   local level=u.level u.level=true flight(s,u,dt) u.level=level
  else flight(s,u,dt) end
  if s.boat then
   s.boat.x=s.boat.x+dt*12
   s.boat.y=s.boat.y+dt*3
   project(s,s.boat)
  end
  if s.mode~=3 and s.next<=0 and s.elapsed>s.warnAt then
   if s.z<90 and s.fz<-.14 then s.warnAt=s.elapsed+7 react(s,"low",7)
   elseif s.canyon and s.canyonAlert>.15 then s.warnAt=s.elapsed+5 react(s,"high",7) end
  end
  -- Once the escort objective has been completed the victory exchange
  -- must never turn into a ditching while the pilot is listening.
  if s.next>0 and s.mode==1 and s.leg==#ops[s.op][5] then
   s.z=max(12,s.z)
  end
  if s.z<7 then
   if s.free then place(s) note(s,"RESET",.8,180) else endrun(s,"DITCHED") end
   return
  end
  if s.time<=0 then endrun(s,"TIME OUT") return end
  if s.canyon then canyon(s,dt)
  elseif s.mode~=3 then fight(s,u,dt)
  elseif s.free then
   if s.cycle then s.scene=s.scene%4+1 end
   if u.C then place(s) end
  else
   local e=s.gates[1]
   if s.y>=e.y then
    local d2=(s.x-e.x)^2+(s.z-e.z)^2
    local perfect=d2<(e.size*.32)^2
    if d2<e.size*e.size then
     s.passed=s.passed+1 s.chain=min(8,s.chain+1)
     if perfect then s.precise=s.precise+1 end
     s.score=s.score+300+s.chain*80+(perfect and 460 or 0)
     note(s,(perfect and "BULLSEYE" or "CLEAR").."  x"..s.chain,1,perfect and 1540 or 970)
    else s.chain=0 note(s,"MISSED",1,155) end
    s.ring=s.ring+1
    if s.ring==37 then
     s.win=s.passed>=24
     if s.win then s.score=s.score+F(s.time)*20 end
     endrun(s,s.win and "SKYWAY CLEAR" or "NEED 24 GATES") return
    end
   end
   rings(s)
  end
  gaze(s,u,dt)
 end
 -- Cockpit
 local R,L,T,C,B,P=a.rect,a.line,a.text,a.rgb,a.bitmap,a.blit
 local world,clamp=a.world,clip
 -- Static HUD primitives fit in the viewport and use integer pixels.
 local box=lcd.drawFilledRectangle
 local ink,sea,purple,blue,ghost=C(15,17,46),C(30,43,90),C(34,35,88),C(78,112,169),C(136,173,214)
 local mint,ice,white,gold,red,hot=C(56,255,208),C(113,222,255),C(250,248,235),C(255,200,93),C(255,68,91),C(255,125,54)
 local names={F="FTR",B="BMR",E="ACE",S="SAM",D="DDG",G="AA",R="RAD",P="RIG",V="BB",H="HQ",X="ROOK"}
 local tri,seg=lcd.drawFilledTriangle,lcd.drawLineWithClipping
 local function line(x,y,u,v,color)
  seg(F(x),F(y),F(u),F(v),0,320,0,240,255,color)
 end
 local function arrow(sx,sy)
  sy=-sy
  if abs(sx)+abs(sy)<.02 then sy=-1 end
  local fac=max(abs(sx)/136,abs(sy)/73,.0001)
  local x,y=F(160+sx/fac),F(113+sy/fac)
  local v=1/max(.001,sqrt(sx*sx+sy*sy))
  local i,j=sx*v,sy*v
  a.tri(x+i*10,y+j*10,x-i*6+j*8,y-j*6-i*8,x-i*6-j*8,y-j*6+i*8,ink)
  a.tri(x+i*8,y+j*8,x-i*4+j*6,y-j*4-i*6,x-i*4-j*6,y-j*4+i*6,gold)
 end
 local function jet(s)
  local b=clip(F(s.bank*3+.5)+3,1,5)
  local size=F(s.focal*(100/185)+.5)
  local k0=size*.01
  local x,y=F(160+s.bank*11),F(172-s.p*9+(size-100)*.36+.5)
  local ax=b==3 and 5 or abs(3-b)==2 and 3 or 5
  local ay=(b-3)*2
  local f=F(s.elapsed*24)%4
  for k=-1,1,2 do
   local xx,yy=F(x+ax*k*k0+.5),F(y+(9+ay*k)*k0+.5)
   local len=F(6+s.burn*(13+f*1.8))
   L(xx,yy,xx,yy+len+4,red)
   box(xx-2,yy,5,F(len*.49),hot)
   box(xx-1,yy+3,3,F(len*.77),gold)
   box(xx,yy,1,F(len*.65),white)
  end
  if jets[b] then
   if size==100 then P(jets[b],x+dx[b],y+dy[b])
   else lcd.drawBitmap(jets[b],F(x+dx[b]*k0+.5),F(y+dy[b]*k0+.5),size) end
  else
   L(x-42,y+9-ay*8,x,y-15,ice) L(x,y-15,x+42,y+9+ay*8,ice)
   L(x-42,y+9-ay*8,x+42,y+9+ay*8,white)
   R(x-5,y-15,10,25,ghost)
  end
  if s.decoy>0 then
   local t=1-s.decoy
   for k=-1,1,2 do
    for i=1,4 do
     local xx,yy=x+k*(16+(118+i*12)*t),y-(i-2.5)*80*t+34*t*t
     L(xx,yy,xx-k*27,yy+9*(i-2.5),gold)
     R(xx-2,yy-2,5,5,white)
    end
   end
  end
 end
 -- Rotate the chase view around the actual aircraft; retain its own
 -- frame for gun lead, threats, movement, missile tracking and radar.
 local function camera(s)
  if not s.looking then return s end
  local v=s.cam
  local h,b=cos(s.lookX),sin(s.lookX)
  local m,n=cos(s.lookY),sin(s.lookY)
  v.x,v.y,v.z=s.x,s.y,s.z
  v.canyon,v.scene,v.op,v.mode=s.canyon,s.scene,s.op,s.mode
  v.elapsed,v.v,v.focal=s.elapsed,s.v,s.focal
  local x,y,z=s.fx*h+s.rx*b,s.fy*h+s.ry*b,s.fz*h+s.rz*b
  v.rx,v.ry,v.rz=s.rx*h-s.fx*b,s.ry*h-s.fy*b,s.rz*h-s.fz*b
  v.fx,v.fy,v.fz=x*m+s.ux*n,y*m+s.uy*n,z*m+s.uz*n
  v.ux,v.uy,v.uz=s.ux*m-x*n,s.uy*m-y*n,s.uz*m-z*n
  v.cosx,v.sinx,v.cosy,v.siny=h,b,m,n
  -- Keep the projected nose clear of the reticle and weapon strip,
  -- including the near-vertical views. Rails use this same transform.
  local tilt=n*.94441031-m*.32876917
  local d=tilt*h
  v.slope,v.lift=tilt,m*.94441031+n*.32876917
  v.size=s.focal/185*(1-.20*d*d)
  v.center=170+F((s.focal/185-1)*27-8*d*d*d+.5)
  return v
 end
 -- Camera-only projection. Never overwrite the real HUD aim coordinates.
 local function view(s,e)
  if not s.looking then return F(e.screenX),F(e.screenY),e.front,e.right,e.up end
  local v=s.cam
  local d=e.front*v.cosx+e.right*v.sinx
  local f=d*v.cosy+e.up*v.siny
  local r=e.right*v.cosx-e.front*v.sinx
  local u=e.up*v.cosy-d*v.siny
  local k=s.focal/max(2,f)
  return F(160+k*r),F(113-k*u),f,r,u
 end
 -- Aircraft seen from the rotating chase camera. The local right and
 -- forward vectors also locate the cannon, missile rails and flare ports.
 local function exhaust(s,tx,ty,ax,ay,dx,dy)
  local length=11+s.burn*17+F(s.elapsed*24)%4
  for side=-1,1,2 do
   local x,y=tx+side*ax*5,ty+side*ay*5
   local u,v=x-dx*length,y-dy*length
   line(x+1,y+1,u+1,v+1,red)
   line(x-1,y-1,x-dx*length*.72-1,y-dy*length*.72-1,hot)
   line(x,y,u,v,hot)
   line(x,y-1,x-dx*length*.64,y-dy*length*.64-1,gold)
   R(x-3,y-3,7,5,ink) R(x-2,y-2,5,4,hot) R(x-1,y-1,3,2,white)
  end
 end
 local function orbit(s,v)
  local cs,sn=v.cosx,v.sinx
  local b,c=v.slope,v.lift
  local k=v.size
  local ax,ay=cs*k,b*sn*k
  local dx,dy=-sn*k,b*cs*k
  local x,y=160,v.center
  local span=s.spec==2 and 36 or s.spec==3 and 49 or 44
  local accent=s.spec==2 and ice or s.spec==3 and gold or hot
  local nose=s.spec==3 and 35 or 40
  local f,g=F(x+dx*nose),F(y+dy*nose)
  local tx,ty=F(x-dx*25),F(y-dy*25)
  local nx,ny=F(x+dx*18),F(y+dy*18)
  local h=c*k
  local below=b>.10
  if cs<=0 then exhaust(s,tx,ty,ax,ay,dx,dy) end
  -- Swept wings, rear stabilizers and angled twin fins. Draw the farther
  -- wing first. Maintain fuselage thickness even exactly broadside.
  local far=sn>0 and 1 or -1
  for side=far,-far,-2*far do
   local r,t=ax*side,ay*side
   local l,m=F(x+r*span-dx*12),F(y+t*span-dy*12)
   local p,q=F(x+r*11-dx*14),F(y+t*11-dy*14)
   local col=side==1 and ice or ghost
   tri(l,m+1,nx,ny,tx,ty+1,ink)
   tri(l,m-1,nx,ny-1,p,q-1,below and blue or col)
   tri(l,m,p,q,tx,ty,sea)
   local sl,st=l-r*10+dx*5,m-t*10+dy*5
   a.tri(l,m,p,q,x+4*r,y+4*t,below and sea or blue)
   line(l,m,nx,ny,white)
   line(sl,st,x+r*8,y+t*8,below and blue or ghost)
   line(l,m,l-r*11+dx*6,m-t*11+dy*6,accent)
   R(l-1,m-1,3,2,side==1 and mint or red)
   local u,j=F(tx+6*r),F(ty+6*t)
   local w,z=F(tx+20*r-7*dx),F(ty+20*t-7*dy)
   tri(w,z,u,j,x,y,blue)
   line(w,z,u,j,white)
   local e,i=F(tx+r*13-dx*5),F(ty+t*13-dy*5-h*16)
   local b0,d0=F(x+5*r),F(y+5*t)
   tri(u,j,e,i,b0,d0,side==far and sea or blue)
   line(e,i,u,j,ink)
   line(e,i,b0,d0,ghost)
   line(e,i,.61*e+.39*b0,.61*i+.39*d0,accent)
   line(e,i+1,.61*e+.39*b0,.61*i+.39*d0+1,accent)
   line(u,j,nx,ny,ink)
  end
  local width=max(2,abs(h)*5)
  -- Three faces keep the white radome and dark canopy legible at
  -- low elevations. Foreshortening must not swap the head and tail.
  for side=-1,1,2 do
   local r,t=ax*side,ay*side
   local u,j=F(tx+r*8),F(ty+t*8)
   local m,n=F(x+r*7),F(y+t*7)
   tri(u,j,m,n,x,F(y-h*6),side==1 and ghost or blue)
   tri(m,n,x,F(y-h*6),f,g,below and ghost or white)
   line(u,j,m,n,ink) line(m,n,f,g,ink)
  end
  tri(tx,F(ty+width*.68),tx,F(ty-width),f,g,ink)
  tri(tx,F(ty-2*h),x,F(y-6*h),f,g,below and ghost or white)
  line(tx,ty,x,y,blue)
  if not below then
   local a0,b0=x+dx*5,y+dy*5
   a.tri(a0,b0-5*h,a0+dx*7,b0+dy*7-9*h,nx+dx*6,ny+dy*6-2*h,ink)
   line(a0+dx*7,b0+dy*7-9*h,nx+dx*4,ny+dy*4-3*h,ice)
  end
  if cs>0 then exhaust(s,tx,ty,ax,ay,dx,dy) end
  line(nx,ny,f,g,white)
  line(nx,ny+1,f,g+1,ice)
  -- A solid mint dart rides just beyond the nose. Viewed end-on,
  -- use a bullseye (nose toward the pilot) or the twin hot exhausts.
  local d=sqrt(dx*dx+dy*dy)
  if d>(s.focus and .24 or .145) then
   local i,j=dx/d,dy/d
   local u,v=f+i*6,g+j*6
   a.tri(u+i*4,v+j*4,u-i*5+j*6,v-j*5-i*6,u-i*5-j*6,v-j*5+i*6,ink)
   a.tri(u+i*2,v+j*2,u-i*4+j*4,v-j*4-i*4,u-i*4-j*4,v-j*4+i*4,mint)
  elseif cs<0 then
   R(f-4,g-4,9,9,ink) R(f-3,g-3,7,7,mint) R(f-1,g-1,3,3,ink)
  end
  if s.focus and d<=.24 then
   -- At a foreshortened angle identify the visible end explicitly.
   local back=cs>0
   local px,py=back and tx or f,back and ty or g
   local color=back and hot or mint
   line(px+9,py+2,px+21,py+14,ink)
   line(px+9,py+1,px+21,py+13,color)
   box(px+21,py+6,41,16,ink)
   T(px+25,py+6,back and "TAIL" or "NOSE",color)
  end
  if s.decoy>0 then
   -- Project two fans from the tail in orbit / SB tracking views.
   local t=1-s.decoy
   for side=-1,1,2 do
    for j=1,4 do
     local out=side*(12+(68+17*j)*t)
     local aft=26+(128-12*j)*t
     local fall=(45*t*t+(j-2.5)*22*t)*c*k
     local xx,yy=x+ax*out-dx*aft,y+ay*out-dy*aft+fall
     L(xx,yy,xx-ax*side*19+dx*17,yy-ay*side*19+dy*17-fall*.26,gold)
     R(xx-2,yy-2,5,5,hot) R(xx-1,yy-1,3,3,white)
    end
   end
  end
 end
 local function ground(e,x,y,u,v,c)
  local k=e.k
  if k=="D" or k=="V" or k=="P" then
   a.tri(x-u,y-v,x+u,y+v,x-v*.55,y+u*.55,c)
   line(x-u-v*.16,y-v+u*.16,x+u-v*.16,y+v+u*.16,white)
   a.tri(x-.48*u,y-.48*v,x+.44*u,y+.44*v,x+v*.42,y-u*.42,blue)
   if k=="V" then
    line(x+u*.7,y+v*.7,x+u*.78+v*.21,y+v*.78-u*.21,gold)
    line(x-u*.45,y-v*.45,x-u*.28+v*.29,y-v*.28-u*.29,gold)
   elseif k=="P" then
    line(x-u,y-v,x-u+v*.6,y-v-u*.6,hot)
    line(x+u,y+v,x+u+v*.6,y+v-u*.6,hot)
   end
  elseif k=="H" then
   a.tri(x-u,y-v,x+u,y+v,x+v*.78,y-u*.78,c)
   line(x-u*.76+v*.21,y-v*.76-u*.21,x+u*.76+v*.21,y+v*.76-u*.21,gold)
   line(x+v*.5,y-u*.5,x+v*1.45,y-u*1.45,ink)
   line(x+v*1.3-u*.22,y-u*1.3-v*.22,x+v*1.3+u*.22,y-u*1.3+v*.22,white)
  elseif k=="R" then
   line(x,y,x+v*1.1,y-u*1.1,c)
   a.tri(x-u+v*1.4,y-v-u*1.4,x+u+v*1.4,y+v-u*1.4,x+v*.6,y-u*.6,white)
   line(x-u+v*1.4,y-v-u*1.4,x+u+v*1.4,y+v-u*1.4,c)
  else
   a.tri(x-u,y-v,x+u,y+v,x+v*.56,y-u*.56,c)
   for z=-1,1,2 do
    local l,m=x+u*z*.29,y+v*z*.29
    local n=k=="S" and .56 or .31
    line(l,m,l+v*n-u*.42,m-u*n-v*.42,white)
   end
  end
  line(x,y,x+v*.76,y-u*.76,c) R(x+v*.76-1,y-u*.76-1,3,2,red)
 end
 local function rook(x,y,w,b)
  local m,n=x+F(w*.27),y-F(w*.4)
  tri(x-w,y-b,x+w,y+b,m,n,ink)
  tri(x-w,y-b,x,y+3,m,n,red)
  line(x-w,y-b,x+w,y+b,white)
  line(x,y+2,x-F(w*.58),y-b*.58,gold)
  line(x+2,y+1,x+5,y-w*.52,ink)
  line(x-2,y,x-5,y-w*.52,ink)
  R(x-3,y+1,7,2,hot)
 end
 local function contacts(s)
  if s.boat then
   -- The ferry is a moving civilian in world space, absent from target selection.
   local x,y,d=view(s,s.boat)
   if d>35 and x>7 and x<313 and y>52 and y<199 then
    local v=s.looking and s.cam or s
    local w=clip(15600/d,6,29)*(s.focal/185)/max(.1,sqrt(v.uz*v.uz+v.rz*v.rz))
    local l,m=v.uz*w,v.rz*w
    a.tri(x-l,y-m,x+l,y+m,x-m*.62,y+l*.62,ink)
    line(x-l,y-m,x+l,y+m,white)
    line(x-l*.6+m*.26,y-m*.6-l*.26,x+l*.5+m*.26,y+m*.5-l*.26,ice)
    line(x,y,x+m*.7,y-l*.7,white)
    R(x+m*.7-2,y-l*.7-2,4,4,mint)
   end
  end
  for i=1,s.count do
   local e=s.foes[i]
   local x,y,front,right,up=view(s,e)
   if e.hp>0 then
    local tracked=e==s.target
    if front>8 and x>=14 and x<=306 and y>39 and y<207 then
     local wing=F(clamp(4680/(e.d+80),6,30)*(s.focal/185)+.5)
     if e.ground then wing=F(wing*1.52) elseif e.ace then wing=F(wing*1.26) end
     local ang=F(e.turn*wing*.7)
     local c=e.flash>0 and white or ink
     if e.ground then
      local v=s.looking and s.cam or s
      local f=wing/max(.1,sqrt(v.uz*v.uz+v.rz*v.rz))
      if e.k=="R" then f=f*.72 elseif e.k=="V" then f=f*1.52 end
      ground(e,x,y,v.uz*f,v.rz*f,c)
     elseif e.k=="X" then rook(x,y,F(wing*1.39),ang)
     else
     if e.k=="B" then wing=F(wing*1.32) end
     L(x-wing,y-ang,x+wing,y+ang,c)
     L(x-wing,y-ang,x,y-2,c)
     L(x+wing,y+ang,x,y-2,c)
     L(x-2,y,x-3,y-4,c) L(x+2,y,x+3,y-4,c)
     R(x-2,y-1,5,3,c)
     if wing>9 then
      L(x-wing,y-ang-1,x-1,y-3,blue)
      L(x+wing,y+ang-1,x+1,y-3,blue)
      L(x-3,y,x-5,y-wing*.43,c) L(x+3,y,x+5,y-wing*.43,c)
      R(x-1,y-4,3,5,c)
      R(x-wing,y-ang,3,1,red) R(x+wing-3,y+ang,3,1,red)
     end
     R(x-2,y,2,1,hot) R(x+1,y,2,1,hot)
     end
     if e.flare>0 then
      local k=(1-e.flare)*43
      for j=-1,1,2 do
       line(x+k*j,y+k*.68,x+k*j*.7,y+k*.5,gold)
       R(x+k*j,y+k*.68,4,3,white)
      end
     end
     local r=tracked and 12+F(8*(1-s.lock)) or 9
     local tint=tracked and (s.lock>=1 and mint or gold) or red
     if not tracked then
      box(x-2,y-10,5,2,e.obj and red or ghost)
     else
      for k=-1,1,2 do
       for j=-1,1,2 do
        local m,n=x+k*r,y+j*r
        R(m-(k+1)*3,n-1,7,2,ink)
        R(m-1,n-(j+1)*3,2,7,ink)
        R(m-(k+1)*3,n,7,1,tint)
        R(m,n-(j+1)*3,1,7,tint)
       end
      end
      local iy=y-r-18
      if iy<42 then iy=y+r+3 end
      iy=min(iy,195)
      local ix=clamp(x-32,2,252)
      if iy>68 and iy<134 then ix=clamp(ix,55,199) end
      if iy<62 and ix>36 and ix<214 then
       if y>88 then iy=63 else ix=ix<127 and 31 or 222 end
      end
      if iy>160 and ix<62 then ix=63 end
      if iy>133 and ix>51 and ix<216 then ix=ix<127 and 63 or 217 end
      -- The tracking HUD owns the upper-right strip. Keep the target's
      -- range close to its bracket, clear of both the cross and the strip.
      if s.focus==e and x>=110 and x<=210 and y>=72 and y<=152 then
       if y<105 then ix,iy=x+24,y-9
       elseif y>120 then ix,iy=x+24,y-17
       else ix,iy=x-32,y-r-19 end
       if ix>219 and iy>113 then ix=x-99 end
      end
      local tw=e.k=="X" and 80 or 66
      ix=min(ix,319-tw)
      R(ix,iy,tw,15,ink)
      T(ix+2,iy,(e.shield and (e.k=="H" and "WAIT" or "SHD") or names[e.k]).." "..F(e.d),tint)
      R(ix,iy+15,max(1,F(tw*e.hp/e.max)),2,red)
      if e.pip then
       local i,j=e.pip,e.py
       if s.looking and e.leadF then
        local v=s.cam
        local q=e.leadF*v.cosx+e.leadR*v.sinx
        local dep=q*v.cosy+e.leadU*v.siny
        if dep>10 then
         local k=s.focal/dep
         i=160+(e.leadR*v.cosx-e.leadF*v.sinx)*k
         j=113-(e.leadU*v.cosy-q*v.siny)*k
        else i=-1 end
       end
       if i>0 and i<320 and j>38 and j<217 then
        L(x,y,i,j,white)
        R(i-3,j-3,7,7,ink) R(i-2,j-2,5,5,mint)
       end
      end
     end
    elseif tracked then arrow(right,up) end
   elseif front>0 and x>-40 and x<360 and y>-40 and y<280 and (e.burst>0 or (e.fall or 0)>0) then
    if (e.fall or 0)>0 then
     local v=s.looking and s.cam or s
     local z=clip(880/front,.58,2.0)
     local age=1.72-e.fall
     local b=sin(11*age+e.phase)*5*z
     for j=1,6 do
      local drift=sin(e.phase+j*2.3-age*5)*j*.43
      local w=z*(1+j*.62)
      local h=min(age*37,j*3.7)*z
      R(x+drift+v.rz*h-w*.5,y-v.uz*h-w*.5,w,w,j<3 and hot or j>4 and ghost or sea)
     end
     L(x-b,y-3*z,x+b,y+3*z,ink)
     R(x-2*z,y-z,4*z,2*z,hot) R(x-z,y-z,2*z,2*z,gold)
    end
    if e.burst>0 then
    local t=(.66-e.burst)*1.51
    for k=1,9 do
     local dx=sin(k*2.4)*(15+k*2)*t
     local dy=cos(k*2.4)*(15+k*2)*t
     R(x+dx,y+dy,8-6*t,7-5*t,k%3==0 and red or gold)
    end
    R(x-8+8*t,y-7+7*t,16*(1-t),14*(1-t),white)
    end
   end
  end
  if s.flak>0 and s.gunSite then
   local i,j,d=view(s,s.gunSite)
   if d>8 then
    local x,y=clip(i,-100,420),clip(j,-100,340)
    line(x,y,150,178,gold) line(x+7,y,180,192,hot)
   end
  end
 end
 local function sight(s)
  -- Project the gunsight along the true nose axis.
  local x,y=160,113
  if s.looking then
   local v=s.cam
   local f=v.cosx*v.cosy
   local r,u=-v.sinx,-v.cosx*v.siny
   local k=s.focal/max(f,.001)
   x,y=F(160+r*k+.5),F(113-u*k+.5)
   if f<.01 or x<15 or x>304 or y<52 or y>199 then
    if s.focus then return end
    -- Mint edge cue points to the offscreen nose. A yellow arrow remains
    -- reserved for an offscreen opponent during the camera handoff.
    local l=max(abs(r)/126,abs(u)/63,.0001)
    local a0,b0=r/l,-u/l
    local len=max(.001,sqrt(a0*a0+b0*b0))
    local xx,yy=160+a0,113+b0
    local w,z=a0/len,b0/len
    a.tri(xx+7*w,yy+7*z,xx-5*w+5*z,yy-5*z-5*w,xx-5*w-5*z,yy-5*z+5*w,ink)
    line(xx-4*w+4*z,yy-4*z-4*w,xx+5*w,yy+5*z,mint)
    line(xx-4*w-4*z,yy-4*z+4*w,xx+5*w,yy+5*z,mint)
    return
   end
  end
  for k=-1,1,2 do
   box(x-1+k*7,y-2,2,5,ink)
   box(x+k*7,y-2,1,5,mint)
   box(x+k*10-3,y,7,1,white)
   box(x-2,y+k*7,5,1,ink)
   box(x-2,y+1+k*7,5,1,mint)
  end
 end
 local cx,cy={},{}
 for i=0,12 do cx[i],cy[i]=cos(i*.52359878),sin(i*.52359878) end
 -- A body-fixed steering display. The central cross is the nose. The
 -- diamond is the contact in the pilot's own right/up frame, independent
 -- of camera lag, bank, and the side of the aircraft visible on the LCD.
 local function director(s,e)
  local r,u=e.right,e.up
  local flat=sqrt(r*r+u*u)
  local angle=math.atan(flat,e.front)
  local deg=F(angle*57.29578+.5)
  local rear=deg>90
  local col=deg<=2 and mint or gold
  local tx,ty=278,162
  local az=F(abs(math.atan(r,e.front))*57.29578+.5)
  local el=F(abs(math.atan(u,sqrt(e.front*e.front+r*r)))*57.29578+.5)
  local h=el>=87 and "VERT" or az>=179 and "SIX" or az<2 and "CTR" or (r>0 and "R" or "L")..az
  local v=el<2 and "LVL" or (u>0 and "UP" or "DN")..el
  box(231,43,83,17,ink)
  T(236,44,h.."  "..v,white)
  -- Wide range on the outer rim. Resolve the final 15 degrees near
  -- the cross. At exactly six o'clock either turn is equally short.
  local dist=min(22,angle*52)
  if deg>=179 and abs(r)+abs(u)<e.d*.003 then r,u,flat=0,1,1 end
  local scale=dist/max(.001,flat)
  local x,y=F(tx+r*scale+.5),F(ty-u*scale+.5)
  if lcd.drawFilledCircle then
   lcd.drawFilledCircle(tx,ty,28,rear and gold or blue)
   lcd.drawFilledCircle(tx,ty,27,ink)
  else
   box(tx-28,ty-28,57,57,rear and gold or blue)
   box(tx-27,ty-27,55,55,ink)
  end
  for i=-1,1,2 do
   box(tx+i*7-4,ty,9,1,mint) box(tx,ty+i*6-2,1,5,mint)
   box(tx+i*25-1,ty,3,1,ghost) box(tx,ty+i*25-1,1,3,ghost)
  end
  if deg>7 then line(tx,ty,x,y,ghost) end
  for i=-1,1,2 do
   line(x-5,y,x,y+5*i,col) line(x+5,y,x,y+5*i,col)
   line(x-4,y,x,y+4*i,col) line(x+4,y,x,y+4*i,col)
  end
  box(tx-1,ty-1,3,3,white)
  local status=deg>=179 and "SIX" or rear and "AFT" or "SB"
  box(245,192,68,17,ink)
  T(251,193,status.."  "..deg,rear and gold or deg<=2 and mint or ice)
 end
 local function hoops(s,v)
  local seg=lcd.drawLineWithClipping
  for j=3,1,-1 do
   local e=s.gates[j]
   local _,__,depth,right,up=view(s,e)
   if (s.canyon and s.canyonGates+j<=s.lastGate or not s.canyon and s.ring+j<=37) and depth>8 and depth>e.d*.30 then
    local rad=e.size
    local ox,oy
    for i=0,12 do
     local x,z=rad*cx[i],rad*cy[i]
     local q=depth+v.fx*x+v.fz*z
     if q>8 then
      local k=s.focal/q
      local u,v=F(160+k*(right+v.rx*x+v.rz*z)),F(113-k*(up+v.ux*x+v.uz*z))
      if ox then
       seg(ox,oy,u,v,0,320,0,240,255,j==1 and mint or white)
       if j==1 then
        seg(ox+1,oy+1,u+1,v+1,0,320,0,240,255,blue)
        R(u-2,v-2,5,5,i%3==0 and gold or ink)
       end
      end
      ox,oy=u,v
     else ox=nil end
    end
   end
  end
  local g=s.gates[1]
  local x,y,front,r,u=view(s,g)
  if front<=0 or x<12 or x>308 or y<40 or y>201 then arrow(r,u)
  else R(x-2,y-2,5,5,ink) R(x-1,y-1,3,3,gold) end
 end
 local function label(x,y,str,c)
  T(x+1,y+1,str,ink) T(x,y,str,c)
 end
 local function radar(s)
  local ang=math.atan(s.fx,s.fy)
  local x,y=cos(ang)*.014,sin(ang)*.014
  local seg=lcd.drawLineWithClipping
  for i=1,12 do seg(36+F(cx[i-1]*26),204+F(cy[i-1]*26),36+F(cx[i]*26),204+F(cy[i]*26),0,320,0,240,255,ice) end
  L(36,204,20,184,ghost) L(36,204,52,184,ghost)
  a.tri(36,200,33,207,39,207,mint)
  for i=1,s.count do
   local e=s.foes[i]
   if e.hp>0 then
    local k=min(1,1590/max(e.d,1))
    local u,v=e.x-s.x,e.y-s.y
    local r,b=36+(u*x-v*y)*k,204-(u*y+v*x)*k
    box(F(r)-2,F(b)-2,6,6,ink) box(F(r)-1,F(b)-1,4,4,s.target==e and gold or red)
   end
  end
 end
 local function two(i) return i<10 and "0"..i or ""..i end
 local function clock(t)
  local v=max(0,F(t+.99)) return F(v/60)..":"..two(v%60)
 end
 -- The last ferry reaches the pier. Both escorts rock their wings over her.
 local function rescue(s)
  local t=s.exitTime
  local dawn,rose,glow=C(126,110,180),C(227,124,138),C(255,166,113)
  box(10,147,300,6,dawn) box(10,153,300,6,rose)
  box(10,159,300,6,glow) box(10,165,300,12,sea)
  box(10,165,300,3,blue)
  box(211,155,11,10,gold) box(208,158,17,7,gold)
  box(206,160,21,5,gold) box(211,159,11,6,white)
  box(203,161,24,1,glow) box(235,157,26,1,gold)
  box(41,151,39,1,rose) box(56,152,36,1,rose)
  for i=0,4 do
   local x=F(216+sin(2*t+3*i)*4)
   box(x-11+i,165+i*2,22-i*3,1,i<2 and gold or hot)
  end
  -- Harbor light, roofline and landing stage.
  tri(10,157,10,167,81,167,sea)
  box(22,154,5,10,ink) box(21,153,7,4,ink) box(23,154,3,2,white)
  box(24,150,1,3,ink) box(12,160,7,4,ink)
  tri(231,165,309,158,309,166,sea)
  for i=0,6 do
   local h=4+(i*11)%7
   local x=262+i*7
   box(x,165-h,6,h,sea) box(x+1,166-h,2,1,gold)
   box(x-34,169,2,5,ink)
  end
  box(226,168,84,3,ink) box(226,167,84,1,ghost)
  -- The ferry slows to a stop alongside the dock.
  local x=F(138+61*(1-math.exp(-t*.22)))
  local y=168+F(.5+.7*sin(t*2))
  box(x-24,y-1,42,5,ink) tri(x+18,y-1,x+25,y-1,x+18,y+3,ink)
  box(x-19,y-5,29,4,white) box(x-9,y-8,16,3,white)
  box(x-7,y-7,14,2,blue) box(x-13,y-9,3,4,red)
  for j=-4,2 do box(x+4*j,y-4,2,2,sea) end
  box(x-24,y+2,42,1,red)
  for j=1,5 do box(x-21-j*6,y+3+F(sin(5*t+j)*1.5),5,1,ice) end
  box(x+14,y-5,2,4,red) box(x+14,y-7,2,2,ink)
  line(x+15,y-4,x+18,y-6+F(2*sin(9*t)),ink)
  -- Stagger the salute by the distance between the two jets.
  for i=0,1 do
   local j=F((t*54+70-i*39)%352)
   if j>=13 and j<=306 then
    local h=153+i*3
    local k=min(1,(j-13)*.06,(306-j)*.06)
    local r=F(9*k)
    local b=F(.5+5*k*sin((j-115)*.112)*max(0,1-abs(j-x)/91))
    local w=F(2.8*k)
    line(max(10,j-r-17),h,j-r,h,white)
    tri(j-r,h-w,j-r,h,j,h,sea)
    tri(j-r,h,j+w,h-1,j+r,h,ink)
    line(j-r,h+1,j+r-w,h+1,ink)
    line(j+w,h-w,j+2*w,h-1,white)
    tri(j-w,h,j-2*w,h-b,j+w,h,blue)
    tri(j-w,h+1,j-2*w,h+1+b,j+w,h,ink)
    line(j-2*w,h+1+b,j+w,h,i==0 and white or mint)
    box(j-r-1,h,2,1,gold)
   end
  end
 end

 local function brief(s)
  local campaign=s.mode==1
  local r=s.result
  local code=campaign and two(s.op).."   "..ops[s.op][1] or (s.mode==2 and "SCRAMBLE" or "SKYWAY")
  local c=r and gold or mint
  box(0,0,320,240,ink)
  box(0,0,320,55,sea) box(0,0,4,55,c)
  T(12,5,campaign and "SKY LANCE   /   DEAD AIR" or "SKY LANCE   /   FREE OPS",ice)
  if r then T(206,5,s.session and "SESSION" or "CLEAR",s.session and gold or mint)
  elseif campaign then T(206,5,s.rank and string.sub(s.rank,1,6) or "NEW",gold) end
  T(12,28,code,white)
  T(238,28,r and "RANK  "..s.medal or campaign and two(s.op).." / 15" or s.plane,c)
  -- Dossier insignia. Keep this entire screen independent of the world renderer.
  for i=0,2 do
   local x=268+i*11
   tri(x,18,x+8,8,x+11,18,i==2 and gold or ghost)
  end
  box(10,54,300,1,blue)
  if campaign then
   local lines=r and s.script.debrief or s.script.summary
   T(12,62,s.script.place,gold)
   T(228,62,r and clock(s.elapsed) or clock(s.time),ghost)
   T(12,85,lines[1],white) T(12,103,lines[2],white)
   if r then
    T(12,129,s.score.." PTS    "..s.kills.." DOWN    "..F(s.hp).." HP",c)
    if s.op==15 then rescue(s) else T(12,153,s.gunKills.." GUN KILLS     "..s.breaks.." BREAKS",ice) end
   else
    T(12,129,ops[s.op][7],mint)
    T(12,153,"2 / 3   Op     6   "..s.weapon.."   "..s.plane,ice)
   end
  else
   T(12,62,s.mode==2 and "Intercept successive patrols." or "Hit 24 of 36, or fly unscored.",gold)
   T(12,86,"Left   Roll + pitch    Right   Look",white)
   T(12,104,"SD   Boost      SA   Brake",white)
   T(12,128,s.mode==2 and "4 Gun    5 MSL    SC Flare" or "2   Level      S1 / S2   Yaw",mint)
   T(12,152,s.mode==2 and "6   "..s.weapon.."     2   Level" or "Free   3 Reset     6 Scene",ice)
  end
  box(10,178,300,1,blue)
  if r then
   T(12,187,s.op==15 and "DEAD AIR    /    END OF WATCH" or "NEXT   "..two(s.op+1).."    "..ops[s.op+1][1],gold)
   T(12,213,s.op==15 and "1   Finish            2   Replay" or "1   Continue          2   Replay",white)
  else
   T(12,186,"LEFT  Y",ghost)
   box(85,192,115,3,blue) box(138,191,9,5,mint)
   if s.pitch then R(140+F(s.pitch*56+.5),187,5,13,s.center and white or red) end
   if not s.center then
    local alert=s.blocked>0
    T(215,186,"LOCKED",alert and red or gold)
    box(10,207,300,25,alert and gold or sea)
    T(18,211,alert and "CENTER LEFT STICK, THEN RETRY" or "MOVE LEFT STICK TO MIDDLE",alert and ink or gold)
   elseif s.releaseKey then
    T(215,186,"CENTERED",mint)
    T(12,212,"RELEASE "..s.releaseKey.." THEN PRESS AGAIN",gold)
   else
    T(222,186,"READY",mint)
    T(12,212,s.mode==3 and "1   Gates     2   Free     5   Back" or "1  Launch    SA-    SD+    5  Back",white)
   end
  end
 end
 local function comms(s)
  if s.silent then return end
  local words=s.say or s.rxText
  if not words then return end
  local id=s.say and s.speaker or s.rxSpeaker
  local c=(id=="ROOK" or id=="BANDIT") and red or id=="PIP" and mint or id=="AWACS" and gold or (id=="FERRY" or id=="TUG") and ice or (id=="DECK" or id=="SIS") and C(255,182,170) or white
  box(6,21,308,18,(id=="DECK" or id=="SIS") and C(47,27,46) or ink)
  box(6,21,3,18,c)
  T(13,22,id,c)
  if id=="DECK" or id=="SIS" then
   -- A lit cabin window over two ripples marks a scene aboard the ferry.
   box(67,28,9,3,c) box(69,25,5,3,c)
   box(66,33,5,1,c) box(73,33,4,1,c)
  elseif s.busy>0 then
   for i=1,3 do
    local h=1+F((sin(i*3.75+s.busy*16)+1)*2)
    box(66+i*3,30-h,2,2*h,c)
   end
  end
  T(83,22,words,white)
 end
 -- Argent Pass: an intercepted rescue feed, never a live lockable contact.
 local function cut(s)
  local t=9.1-s.cameo
  local u=clip((t-2.02)*.68,0,1)
  local q=1.47*u*u
  local a0,b0=sin(q),cos(q)
  local x,y=213-119*a0,191-119*b0
  L(0,191,319,191,ink)
  for j=0,3 do
   local h=198+j*8
   box(0,h,320,9,j%2==0 and sea or purple)
   line(38+j*39,h+2,62+j*39,h+2,blue)
  end
  a.tri(42,204,213,178,282,204,ink)
  R(186,176,52,18,ink) R(204,170,19,20,sea)
  for i=0,6 do R(190+i*7,181,3,4,gold) end
  if t<2.02 then line(125,186,x,y+14,white) line(288,190,x,y+14,ink)
  else line(125,186,153,190,ink) line(288,190,254,185,ink) end
  for i=0,6 do
   local px,py=x+17*i*a0,y+17*i*b0
   local wx,wy=b0*(i+2),-a0*(i+2)
   line(px-wx,py-wy,px-wx+17*a0,py-wy+17*b0,ink)
   line(px+wx,py+wy,px+wx+17*a0,py+wy+17*b0,ink)
   line(px-wx,py-wy,px+wx+17*a0,py+wy+17*b0,i%2==0 and red or white)
   line(px+wx,py+wy,px-wx+17*a0,py-wy+17*b0,ink)
  end
  R(x-4,y-6,8,6,white) R(x-2,y-10,4,5,F(t*5)%2==1 and red or gold)
  if t<3.6 then
   local f=20+t*83
   local h=100+6*sin(t*2)
   line(f-170,h-5,f-28,h,white) line(f-122,h+6,f-29,h+4,ghost)
   a.tri(f-35,h-4,f+34,h,f-12,h+6,ink)
   a.tri(f-7,h,f-40,h-15,f-24,h,ink)
   a.tri(f+3,h,f-38,h+19,f-20,h+3,sea)
   a.tri(f-20,h+3,f-31,h+18,f-35,h+1,ink)
   R(f-35,h-2,8,5,hot) R(f-47,h,13,2,gold)
   R(f-18,h-3,5,8,white) R(f+7,h+3,11,3,ice)
   line(f-1,h-2,f+15,h,red)
  else
   local p=t-3.6
   local k=312-p*46
   local h=121-p*13+sin(p*1.3)*15
   line(319,106,k,h,ghost)
   rook(F(k),F(h),F(23-3*p),F(13*cos(p)))
  end
  if t>=2 and t<5 then
   for i=1,20 do
    local k=t-2
    local xx=188+sin(i*1.89)*k*(19+i)
    local yy=94+cos(i*1.89)*k*44+37*k*k
    if yy<190 then R(xx,yy,6-k*2,7-k*2,i%3==0 and white or i%2==0 and hot or gold) end
   end
  end
  T(10,218,"ARGENT     /     RELAY  03",white)
  T(246,218,t<2.1 and "LIVE" or "LOST",t<2.1 and mint or red)
  comms(s)
 end
 local relay={mode=1,op=3,scene=3,x=0,y=1700,z=1000,fx=0,fy=1,fz=0,rx=1,ry=0,rz=0,ux=0,uy=0,uz=1}
 -- Perspective rays from the visible mounts. The sky has its optical centre
 -- at (160,113), while the close aircraft is lower in the chase frame.
 -- Use homogeneous depth so a broadside shot crosses the edge of the LCD
 -- and a rear view never mirrors rounds after they pass the camera.
 local function weapons(s,v)
  local f,r,u,cs,sn,pitch=1,0,0,1,0,-.3288
  local k=s.focal/185
  local ax,ay=160+F(s.bank*11),172-s.p*9+(k-1)*36
  if s.looking then
   cs,sn=v.cosx,v.sinx
   f,r,u=cs*v.cosy,-sn,-cs*v.siny
   pitch,k=v.slope,v.size
   ax,ay=160,v.center
  end
  if s.shot>0 then
   -- The projectile continues to the original contact even after key 6.
   -- Interpolate from the actual release point in world coordinates.
   local t=1-s.shot/s.flight
   local side=s.rail
   local x=ax-160+side*27*cs*k
   local y=ay-111+side*27*pitch*sn*k
   local e=s.homing
   local dx,dy,dz=s.mx-s.x+(e.x-s.mx)*t,s.my-s.y+(e.y-s.my)*t,s.mz-s.z+(e.z-s.mz)*t
   local z=dx*v.fx+dy*v.fy+dz*v.fz
   local px=(dx*v.rx+dy*v.ry+dz*v.rz)*s.focal
   local py=-(dx*v.ux+dy*v.uy+dz*v.uz)*s.focal
   local w=s.launchD*.56*(1-t)^2
   local den=w+z
   if den>max(.01,w*.09) then
    local a0,b0=(x*w+px)/den,(y*w+py)/den
    local i,j=160+a0,113+b0
    local vx,vy=a0-x,b0-y
    local d=min(.68,(24-16*t)/max(.1,sqrt(vx*vx+vy*vy)))
    local l,m=d*vx,d*vy
    L(i-l,j-m,i-.38*l,j-.38*m,ghost)
    L(i-.38*l,j-.38*m,i,j,white)
    L(i-.25*l,j-.25*m+1,i,j+1,hot)
    R(i-2,j-2,5,5,hot) R(i-1,j-1,3,3,white)
   end
  end
  if not s.guns then return end
  -- Spacing and flashes depend on simulation time, never on refresh count.
  local phase=(s.elapsed*6.4)%1
  local px,py=r*s.focal,-u*s.focal
  for side=-1,1,2 do
   local x=ax-160+(side*14*cs-22*sn)*k
   local y=ay-113+(side*14*sn+22*cs)*pitch*k
   local flash=phase<.5 and 3 or 2
   R(160+x-flash,112+y,flash*2+1,3,hot)
   R(159+x,113+y-flash,3,flash*2+1,gold)
   R(159+x,112+y,3,3,white)
   for j=0,3 do
    local t=(j+phase)*.23
    local a0=1+t*(f-1)
    if a0<.1 then break end
    local b=t+.095
    local a1=max(.1,1+b*(f-1))
    local i,l=160+(x+(px-x)*t)/a0,113+(y+(py-y)*t)/a0
    local m,n=160+(x+(px-x)*b)/a1,113+(y+(py-y)*b)/a1
    L(i,l,m,n,gold)
    if j==0 then L(i,l+1,m,n+1,hot) end
   end
  end
 end
 local function draw(s)
  if s.brief then brief(s) return end
  local v=camera(s)
  if s.cameo>0 then world(relay) cut(s) return end
  world(v)
  local combat=s.mode~=3 and not s.canyon
  if combat then contacts(s) radar(s)
  elseif not s.free then hoops(s,v) end
  if s.looking then orbit(s,v) else jet(s) end
  if combat and (s.guns or s.shot>0) then weapons(s,v) end
  if combat then
   sight(s)
   if s.focus then director(s,s.focus) end
  end
  if s.hit>0 then
   box(0,0,3,240,red) box(317,0,3,240,red)
  end
  local obj
  if s.canyon then obj="GATE  "..(s.canyonGates+1).."/"..s.lastGate
  elseif s.mode==1 then obj=ops[s.op][4].."  "..s.leg.."/"..#ops[s.op][5]
  elseif s.mode==2 then obj="WAVE  "..s.leg
  else obj=s.free and "FREE" or s.passed.."/24    G"..min(36,s.ring) end
  label(7,4,obj,white)
  if s.fireTime>0 and not s.silent then label(125,4,s.fireCall,gold)
  else label(142,4,s.score.."",gold) end
  comms(s)
  if not s.free then label(262,3,clock(s.canyon and s.run or s.time),white) end
  if s.phase>0 and s.next<=0 then
   label(35,39,"ROOK "..s.phase,white)
   box(96,44,128,4,ink)
   R(97,45,126*s.foes[1].hp/790,2,red)
   box(138,44,1,4,white) box(180,44,1,4,white)
  elseif s.canyon then
   label(109,42,"MAX  "..s.roof.." m",mint)
  elseif s.window>0 then label(107,41,(s.op==7 and "TUG   " or "UPLINK   ")..F(s.window+1),s.window<20 and red or gold)
  elseif s.threat>0 then label(111,41,"DROP   "..F(s.threat+1),gold)
  end
  local warn,col=nil,red
  if s.wall>0 then warn="CANYON WALL"
  elseif s.z<80 and s.fz<-.06 then warn="PULL UP"
  elseif s.incoming>0 then
   warn=(s.flare>0 or s.scOff) and "MSL    BREAK" or s.scHeld and "MSL  RESET SC" or "MSL   SC DOWN"
  elseif s.canyon and s.canyonAlert>.03 then warn="RADAR   DIVE"
  elseif s.canyon and s.v<245 then warn="HOLD  SD" col=gold
  elseif s.op==11 and s.leg==3 and s.z>420 then warn="BELOW 420 m"
  elseif s.stall then warn="STALL"
  elseif s.phase>0 and (s.lockout>0 or s.foes[1].ready) then warn="ROOK   BREAK" col=gold
  elseif s.urgency>.31 then warn="ROLL NOW"
  elseif s.target and s.target.shield then warn=s.target.k=="H" and "HOLD FIRE" or "SHIELDED" col=gold
  elseif s.notice>0 and s.hit>0 then warn=s.msg
  elseif s.strikeTime>0 or s.downTime>0 then
   -- Leave the normal status strip available for combat feedback.
  elseif s.notice>0 then warn=s.msg col=gold
  elseif abs(s.rudder)>.06 then warn=s.rudder<0 and "YAW   L" or "YAW   R" col=mint
  elseif s.looking and not s.focus then warn="VIEW  "..F(s.lookX*57.2958+.5) col=ice
  elseif s.high then warn="HIGH G" col=gold end
  if warn then
   local y=s.canyon and 67 or 193
   local x=F(160-3.85*#warn)
   R(x-4,y-1,#warn*8+9,17,ink) T(x,y,warn,col)
  end
  -- Keep warnings readable even if we score and take fire simultaneously.
  -- A follow-up shot on a second enemy can coexist with a recent kill.
  if combat and (s.strikeTime>0 or s.downTime>0) then
   local x,y=warn and 7 or 160,warn and 60 or 192
   if s.downTime>0 then
    local w=s.chain>1 and 110 or 88
    if not warn then x=160-w//2 end
    box(x,y,w,18,ink) box(x,y,2,18,mint)
    T(x+7,y+1,"DESTROYED",mint)
    if s.chain>1 then T(x+87,y+1,"x"..s.chain,white) end
   end
   if s.strikeTime>0 then
    if s.downTime>0 then x,y=warn and 123 or 7,60
    elseif not warn then x=139 end
    box(x,y,42,18,ink) box(x,y,2,18,gold)
    T(x+10,y+1,"HIT",gold)
   end
  end
  if s.canyon and s.canyonAlert>0 then R(107,84,106*s.canyonAlert/2.4,3,red) end
  label(7,81,s.burn>.9 and "BST" or s.burn<.1 and "BRK" or "SPD",s.burn>.9 and gold or ice)
  label(7,97,F(s.v*3.6).."",white)
  label(278,81,"ALT",ice)
  label(274,97,F(s.z).."",s.z<105 and gold or white)
  if combat then
   local pct=F(s.hp*100/s.maxHP)
   label(72,214,"HP "..pct,pct<35 and red or white)
   box(72,231,50,4,ink) R(73,232,pct*.48,2,pct<35 and red or mint)
   label(137,214,s.jam and "HOT" or "GUN",s.jam and red or white)
   box(137,231,34,4,ink) R(138,232,32*(1-s.heat),2,s.jam and red or gold)
   label(184,214,s.lock>=1 and s.cd<=0 and "LOCK" or "MSL",s.lock>=1 and mint or white)
   box(184,231,44,4,ink) R(185,232,42*(1-max(s.cd,0)/s.reload),2,mint)
   local fl=s.scOff and "N/A" or s.flare>0 and "FLR  "..F(s.flare+1) or s.scHeld and "SC MID" or "FLR"
   label(245,214,fl,s.flare>0 and ghost or fl=="FLR" and mint or gold)
   box(245,231,56,4,ink) R(246,232,54*(1-max(0,s.flare)/7.8),2,ice)
  elseif s.canyon then
   label(9,217,"SD  BOOST",ice)
   label(218,217,F(s.gates[1].d).." m",white)
   box(110,224,100,3,ink)
   R(158+clip((s.x-center(s,s.y))/s.half,-1,1)*47,220,5,10,gold)
  else label(10,216,s.free and "3  RESET     6  SCENE" or "PERFECT  "..s.precise,white) end
 end
 return {new=new,step=step,draw=draw}
end
