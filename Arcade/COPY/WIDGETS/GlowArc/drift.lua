-- Neon Drift • Night Shift, six circuits, three garages. Legacy events untouched.
-- EdgeTX 320x240. The only bitmap retained by the game is the current road plate.
return function(a)
 local R,L,T,C,B,P,F=a.rect,a.line,a.text,a.rgb,a.bitmap,a.blit,math.floor
 local sin,cos,abs,min,max,sqrt=math.sin,math.cos,math.abs,math.min,math.max,math.sqrt
 local ink,white,blue,pink,moon=C(10,10,28),C(255,249,221),C(55,235,255),C(255,64,136),C(187,181,245)
 local gold,purple,ruby,tarmac,smoke=C(255,181,75),C(73,63,124),C(255,51,52),C(28,20,50),C(129,103,161)
 local plate,map
 local function course(n)
  if map==n and plate then return end
  plate=nil
  if collectgarbage then pcall(collectgarbage,"collect") end
  plate,map=B("drift"..n..".png"),n
 end
 local fmt=string.format
 local mint=C(89,255,165)
 local colors={gold,pink,blue}
 local circuits={"FLUX CITY","EMBER BAY","FROST RUN","JADE RAIN","DUNE RAIL","ION DOCKS"}
 local length={753,721,848,811,886,848}
 -- Flying-lap targets include corner difficulty and running direction.
 local forwardPar={8.9,9.3,10.5,10.85,10.8,10.6}
 local reversePar={9.2,9.3,10.8,10.8,10.95,10.55}
 local bends={{25,42,74},{37,67,84},{37,77,93},{14,74,93},{40,63,85},{35,72,88}}
 -- 100 equidistant knots per plate. Each XY pair uses three bytes, 12 bits per axis,
 -- in tenths of a pixel. Only the active track expands to a numeric array.
 local paths={
"\056\065\204\060\241\195\065\161\188\070\081\183\075\001\180\079\177\177\084\113\176\089\033\176\093\209\177\098\129\180\103\049\184\107\225\191\112\145\201\117\033\217\121\145\243\125\178\022\129\162\064\133\114\109\137\066\153\141\082\190\145\210\212\150\130\213\155\018\198\159\162\179\164\066\162\168\226\165\172\226\205\176\003\004\178\147\067\180\131\136\181\243\208\182\212\025\183\036\101\183\052\176\183\036\251\182\213\070\182\101\145\181\197\220\180\230\038\179\166\110\178\006\181\175\198\247\172\151\046\168\135\085\164\039\111\159\151\128\154\231\140\150\055\146\145\135\148\140\215\147\136\039\142\131\119\133\126\215\120\122\103\096\118\087\058\114\183\010\111\086\213\108\038\159\104\214\105\101\086\055\097\070\016\092\197\252\088\021\243\083\101\248\078\214\007\074\086\029\069\230\055\065\198\090\061\230\134\058\070\181\054\166\229\050\247\020\047\055\065\043\023\102\038\135\119\033\231\107\029\167\076\025\215\032\022\134\234\019\214\173\017\246\104\017\022\030\016\245\211\017\069\136\017\197\061\018\132\243\019\084\168\020\052\094\021\004\020\021\211\202\022\179\128\023\211\055\025\098\240\027\146\174\030\162\117\034\050\068\038\050\028\042\129\254\047\001\232\051\161\216",
"\097\135\128\102\007\136\106\119\142\110\247\148\115\119\152\119\247\156\124\119\159\128\247\160\133\119\161\138\007\161\142\135\159\147\007\156\151\135\150\155\247\141\160\103\127\164\167\104\168\183\073\172\119\033\175\198\240\178\134\183\180\182\120\182\086\053\183\053\239\183\053\167\182\133\095\181\037\027\179\004\219\176\036\165\172\100\125\168\004\107\163\132\101\159\004\100\154\132\101\150\004\102\145\132\101\141\004\098\136\148\087\132\100\061\129\036\012\127\035\203\126\003\134\125\051\063\124\146\247\123\194\176\122\082\108\119\146\051\116\018\007\111\241\233\107\145\216\103\033\206\098\161\199\094\033\193\089\177\187\085\049\182\080\177\177\076\049\174\071\177\171\067\049\169\062\177\168\058\049\168\053\161\170\049\033\173\044\177\180\040\049\190\035\209\206\031\161\233\027\210\015\024\114\062\021\162\119\019\114\181\017\210\249\016\195\063\016\227\135\017\227\205\019\180\015\022\036\075\025\084\126\029\052\163\033\164\170\038\036\164\042\148\152\047\004\139\051\116\129\055\244\125\060\084\140\063\100\191\064\101\004\064\133\076\064\085\148\064\005\220\063\230\037\064\038\108\065\070\178\067\246\235\071\135\024\075\135\057\079\199\080\084\039\097\088\151\109\093\007\119",
"\046\225\184\052\033\172\057\097\165\062\177\162\068\001\160\073\081\161\078\145\162\083\225\164\089\049\167\094\129\170\099\193\174\105\017\177\110\097\180\115\161\183\120\241\184\126\065\183\131\145\181\136\209\177\142\033\172\147\113\168\152\177\165\158\001\163\163\081\166\168\145\177\173\161\203\177\209\253\180\226\066\182\178\146\183\114\229\183\035\058\181\179\139\178\035\201\173\115\240\168\132\014\163\132\041\158\132\069\153\148\101\149\052\148\148\068\227\150\245\043\154\117\107\158\053\167\161\245\227\165\102\035\167\086\113\167\150\198\166\039\023\162\135\083\157\167\117\152\135\137\147\087\152\142\007\162\136\199\167\131\119\166\126\055\159\121\007\141\116\055\105\112\119\046\109\150\231\107\054\155\105\038\077\103\005\255\100\197\179\097\229\107\094\005\050\089\149\003\084\196\224\079\164\207\074\100\214\069\132\247\065\165\049\062\101\116\059\117\186\056\150\001\053\166\072\050\134\141\047\006\204\042\134\247\037\070\249\032\054\225\027\134\186\023\054\136\019\118\077\016\182\005\016\245\178\019\005\099\021\117\024\023\212\204\025\116\124\025\020\040\022\195\220\019\227\149\017\099\074\017\066\247\019\242\174\023\098\110\027\114\056\031\226\010\036\177\231\041\177\203",
"\128\039\138\133\023\158\138\023\168\143\039\173\148\055\173\153\071\168\158\087\160\163\087\147\168\055\127\172\215\094\176\183\042\179\150\231\181\102\156\182\038\076\181\085\252\178\005\192\173\165\152\169\005\118\164\117\083\160\021\043\156\084\245\154\164\169\155\084\089\157\004\013\159\003\194\161\019\120\162\227\045\164\034\222\163\098\143\160\162\075\156\242\019\152\193\230\148\033\198\143\049\180\138\033\179\133\065\200\128\209\240\124\194\032\120\210\083\117\002\136\113\034\189\109\066\241\105\067\035\101\003\080\096\131\116\091\147\132\086\163\114\082\083\073\078\131\019\075\002\216\071\178\155\068\082\095\064\194\036\060\225\241\056\065\208\051\081\190\046\065\182\041\049\182\036\049\192\031\081\213\026\177\247\022\226\044\020\082\113\018\130\189\017\067\011\016\147\092\016\131\173\017\147\252\020\212\056\025\148\084\030\132\099\035\132\112\040\132\127\045\084\153\049\036\205\050\101\026\050\069\107\049\149\187\048\198\012\048\086\092\048\246\172\052\022\235\056\135\017\061\087\041\066\087\056\071\103\061\076\119\059\081\119\044\085\183\001\089\054\199\092\086\135\095\150\072\099\054\017\103\245\250\108\070\035\111\118\098\114\070\166\117\022\233\120\039\041\123\199\098",
"\050\001\204\055\145\202\061\017\200\066\161\198\072\033\195\077\177\193\083\065\191\088\193\189\094\081\188\099\209\187\105\097\187\110\241\188\116\113\190\122\001\194\127\129\200\133\001\209\138\129\218\144\017\227\149\145\238\155\001\252\160\098\019\165\114\053\170\002\103\173\194\168\176\146\245\178\163\071\180\051\156\181\115\242\182\100\073\183\036\161\183\164\249\183\213\082\183\181\170\183\054\003\181\198\088\179\006\164\175\054\229\170\215\027\165\247\070\160\199\100\155\087\113\150\119\078\147\215\000\146\022\172\144\150\087\142\246\002\140\213\176\137\197\103\133\181\042\129\100\244\124\180\196\119\196\157\114\116\130\108\244\129\104\020\169\100\020\230\096\165\043\093\133\116\090\117\190\088\006\013\086\182\099\085\166\186\084\023\015\080\231\087\075\247\126\070\135\141\065\007\146\059\119\146\053\231\142\048\103\135\042\231\125\037\103\112\032\007\095\026\167\070\021\231\027\019\006\208\018\246\121\020\166\036\023\165\219\027\181\159\032\005\104\036\117\050\040\212\251\044\244\193\048\116\125\048\180\041\044\163\237\039\211\194\034\195\157\029\179\121\024\195\082\020\083\029\017\242\206\017\146\118\019\034\033\022\177\222\027\225\195\033\097\196\038\241\201\044\113\204",
"\061\071\128\066\119\147\071\183\157\077\007\160\082\071\159\087\151\155\092\231\150\098\039\144\103\119\138\108\199\132\114\007\128\119\087\126\124\167\125\129\247\125\135\071\125\140\151\124\145\215\123\151\039\120\156\119\114\161\183\105\166\247\090\171\247\063\176\135\019\180\054\216\182\230\143\184\070\061\184\037\233\182\037\155\178\037\100\173\149\057\168\213\018\164\020\236\159\100\197\154\212\154\150\212\099\149\132\021\152\083\206\156\051\147\160\083\095\164\147\043\168\178\247\172\130\187\173\210\108\171\162\032\167\161\233\162\209\196\157\177\175\152\113\165\147\033\162\141\225\165\136\145\172\131\081\185\126\049\205\121\049\233\116\146\018\112\162\075\109\098\142\106\130\213\103\211\030\101\035\104\098\115\177\095\131\247\091\228\053\087\020\088\081\212\092\076\180\072\071\244\035\067\195\239\065\067\166\065\163\082\066\178\255\067\162\172\067\098\088\063\210\026\059\049\242\054\049\212\049\017\194\043\193\189\038\145\205\034\049\251\030\178\059\027\178\129\025\002\202\022\163\022\020\147\100\018\195\180\017\116\006\016\228\090\017\228\173\020\084\248\023\149\059\027\053\121\030\245\181\034\149\243\037\230\053\041\022\121\044\102\187\047\246\250\051\231\050\056\103\096",
 }
 local function xy(p,i)
  local j=i%100*2
  return p[j+1],p[j+2]
 end
 local function decimal(t)
  local n=F(max(0,t)*10+.5)
  return fmt("%d.%d",n//10,n%10)
 end
 local function clock(t)
  local n=F(max(0,t)*100+.5)
  return fmt("%d.%02d",n//100,n%100)
 end
 -- The host keeps this module on Retry, and releases it on return to the arcade.
 -- Remember one Attack reference, never the previous run's earned score or medal.
 local session,last,back
 local function start(s,k,reverse)
  local p=s.path
  local packed=paths[k]
  for i=0,99 do
   local j=(reverse and -i or i)%100*3+1
   local h,l,m=string.byte(packed,j,j+2)
   p[i*2+1]=(h*16+l//16)*.1
   p[i*2+2]=(l%16*256+m)*.1
  end
  s.stage,s.rev,s.i,s.prog,s.best,s.gate=k,reverse,0,0,0,25
  s.x,s.y=p[1],p[2]
  local h=math.atan(p[4]-p[2],p[3]-p[1])
  s.v,s.h,s.d,s.spin=0,h,h,0
  s.charge,s.lap,s.lapt,s.cool=60,1,0,0
  s.ghost,s.record,s.trail,s.tt={},{},{},0
  s.fast,s.elapsed,s.rank=nil,0,1
  s.splits,s.reference,s.pb={},nil,nil
  if s.mode==3 then
   last,back=k,reverse
   if session and session.stage==k and session.rev==reverse and session.spec==s.spec then
    s.ghost,s.pb,s.reference=session.ghost,session.pb,session.splits
   end
  end
  s.slide,s.boost,s.skid,s.bank=false,false,0,0
  s.zone,s.won,s.draft=1,0,false
  s.red,s.cyan,s.redSpeed,s.cyanSpeed=0,0,24,25
  s.lead=nil
  s.msg,s.dur,s.linger,s.flash=circuits[k],1.5,0,0
  s.clean,s.split,s.hold,s.exit,s.perfect=true,nil,0,0,0
  local par=(reverse and reversePar or forwardPar)[k]
  s.par=F(par*(s.spec==2 and (k==4 and 96 or 94) or (s.spec==3 and 99 or 100))+.5)*.01
  if s.mode==1 then s.time=length[k]*.063+4
  elseif s.mode==3 then s.time=length[k]*.09+9 end
  course(k)
  if not plate then s.done="NO TRACK" s.detail="CHECK DRIFT PNG" end
 end
 local night={}
 local function new(seed,mode,spec,op,kit)
  mode=mode or 1
  local s={score=0,points=0,show=true,mode=mode,spec=spec or 1,path={},round=1,
   time=24,chain=0,peak=0,drifts=0,laps=0,cup=0,rc=0,cc=0,choose=mode==3,
   total=mode==1 and 3 or mode==3 and 4 or 2,phase=((seed or 0)%71)*.087}
  if mode~=3 then session,last,back=nil,nil,nil end
  if mode==4 then
   s.kit=min(3,max(1,kit or 1))
   s.unlocked=min(15,max(1,op or 1))
   night.prepare(s,s.unlocked)
  else start(s,last or 1,back or false) end
  return s
 end
 -- Signed cyclic index lets the racer back up without scoring a gate twice.
 local function seek(p,i,x,y)
  local best,xx,yy,seg,t=1e6,0,0,i,0
  for k=i-3,i+3 do
   local u,v=xy(p,k)
   local j,l=xy(p,k+1)
   j,l=j-u,l-v
   local w=min(1,max(0,((x-u)*j+(y-v)*l)/(j*j+l*l)))
   local bx,by=x-u-w*j,y-v-w*l
   local d=bx*bx+by*by
   if d<best then best,xx,yy,seg,t=d,bx,by,k,w end
  end
  return seg+t,xx,yy,sqrt(best)
 end
 -- Non-contact pacers use two racing lines. An opponent ahead creates a short wake
 -- that recharges the player's nitro. Both rivals continue unassisted by player rank.
 local function pace(s,z,v,base,phase,dt)
  if z>=300 then return z,v end
  local goal=base+6*sin(z*.21+phase)+4*sin(z*.39-phase)
  local p,i=s.path,F(z)
  local ax,ay=xy(p,i-2)
  local bx,by=xy(p,i+1)
  local cx,cy=xy(p,i+4)
  local curve=abs((bx-ax)*(cy-by)-(by-ay)*(cx-bx))
  goal=goal-min(14,curve*.021)
  v=v+max(-dt*43,min(goal-v,dt*56))
  return z+dt*v*100/length[s.stage],v
 end
 local paceGoals={76,76,81,81,86,87}
 local function race(s,dt)
  local pace1=paceGoals[s.stage]+(s.spec==2 and 5 or 0)
  local pace2=pace1-10
  if s.stage%2==0 then pace1,pace2=pace2,pace1 end
  s.red,s.redSpeed=pace(s,s.red,s.redSpeed,pace1,s.phase,dt)
  s.cyan,s.cyanSpeed=pace(s,s.cyan,s.cyanSpeed,pace2,3.4+s.phase,dt)
  -- Freeze arrival order once a rival finishes. A later car can overshoot the
  -- line by more pixels on its last frame without overtaking a finished driver.
  if not s.lead and (s.red>=300 or s.cyan>=300) then s.lead=s.red>=s.cyan and 1 or 2 end
  local red,cyan=s.red-s.prog,s.cyan-s.prog
  s.rank=1+((red>0 or s.red>=300) and 1 or 0)+((cyan>0 or s.cyan>=300) and 1 or 0)
  s.draft=s.v>40 and ((red>1 and red<6) or (cyan>1 and cyan<6))
  if s.draft then s.charge=min(100,s.charge+dt*16) end
 end
 local function apex(s)
  local z=bends[s.stage]
  return (s.lap-1)*100+(s.rev and 100-z[4-s.zone] or z[s.zone])
 end
 local function rush(s)
  if s.zone>3 then return end
  local target=apex(s)
  if s.prog>=target-4 and s.prog<=target+4 and s.slide and s.won~=s.zone then
   s.chain=min(6,s.chain+1)
   s.peak=max(s.peak,s.chain)
   s.won,s.drifts=s.zone,s.drifts+1
   local bonus=max(.3,1.75-.12*(s.round-1))
   s.time=s.time+bonus
   s.charge=min(100,s.charge+13)
   s.points=s.points+140*s.chain
   s.msg,s.dur,s.flash="X"..s.chain.."  +"..decimal(bonus).."S",.85,.32
   a.tone(920+100*s.chain,80)
  end
  if s.best>target+4 then
   if s.won~=s.zone then
    s.chain=0
    s.msg,s.dur="MISS",.42
   end
   s.zone=s.zone+1
  end
 end
 local function finish(s)
  if s.mode==1 then
   local rank=s.rank
   local rp=1+(s.red>=300 and 0 or 1)+((s.lead==2 or (not s.lead and s.cyan>s.red)) and 1 or 0)
   s.cup=s.cup+7-2*rank
   s.rc=s.rc+7-2*rp
   s.cc=9*s.stage-s.cup-s.rc
   s.points=s.points+500*(4-rank)+F(max(0,s.time)*20)
   if s.stage<6 then s.linger=3.8
   else
    local place=1+(s.cup<s.rc and 1 or 0)+(s.cup<s.cc and 1 or 0)
    s.win=place==1
    s.done=s.win and "CHAMPION" or "TOUR  P"..place
    s.detail="18 LAPS   /   "..s.cup.." PTS"
    if s.win then s.points=s.points+3000 end
   end
  elseif s.mode==2 then
   s.linger=2.5
   s.points=s.points+350*s.round
  else
   -- Compare a flying lap against course-specific par, normalized by length.
   local target=s.par
   local centis=F(s.fast*100+.5)
   local grade=centis<=F(target*100+.5) and "GOLD" or (centis<=F(target*112+.5) and "SILVER" or "BRONZE")
   s.win,s.done,s.detail=true,grade,clock(s.fast).." S  /  "..circuits[s.stage]
   s.points=s.points+F(15000*target/s.fast)
  end
  a.tone(1490,190)
 end
 local function lap(s)
  s.laps=s.laps+1
  s.fast=min(s.fast or s.lapt,s.lapt)
  local gap=s.pb and s.lapt-s.pb
  if not gap or gap<0 then
   s.pb=s.lapt
   s.ghost,s.record=s.record,s.ghost
   s.reference=s.splits
   if s.mode==3 then
    session={stage=s.stage,rev=s.rev,spec=s.spec,pb=s.pb,ghost=s.ghost,splits=s.reference}
   end
   s.msg="PB "..clock(s.pb)
   a.tone(1320,100)
  else
   s.msg="+"..clock(gap).." SEC"
   a.tone(900,75)
  end
  s.dur=1.45
  if s.clean then
   s.points=s.points+(s.mode==3 and 100 or 350)
   s.charge=min(100,s.charge+20)
  end
  if s.lap==s.total then
   s.points=s.points+F(s.bank)
   s.bank=0
   finish(s)
  else
   s.lap,s.lapt,s.zone,s.won=s.lap+1,0,1,0
   s.clean,s.splits,s.split=true,{},nil
   s.record[0]=F(s.path[1]+.5)+F(s.path[2]+.5)*320
  end
 end
 local function gate(s)
  local idx=s.gate%100//25
  s.gate=s.gate+25
  s.points=s.points+(s.mode==3 and 40 or 100)
  local gift=s.mode==2 and max(.38,1.48-.08*(s.round-1)) or 0
  s.time=s.time+gift
  s.gift=gift
  s.flash=.33
  s.charge=min(100,s.charge+8)
  a.tone(790,55)
  if idx==0 then lap(s)
  else
   s.splits[idx]=s.lapt
   if s.pb and s.reference[idx] then
    s.split=s.lapt-s.reference[idx]
    if s.mode==3 then
     s.msg,s.dur=(s.split<=0 and "-" or "+")..clock(abs(s.split)).." SEC",1
    end
   end
  end
 end
 -- NIGHT SHIFT is an isolated contract mode. Gate positions are knots, not
 -- frame numbers. A car can back up to line up but never cash a gate twice.
 local kits={"LINK","GUARD","KICK"}
 local cost={14,27,22}
 local span={1.3,3.4,1.8}
 local kitText={"14 / wider gates","27 / long shield","22 / power surge"}
 local lot={"SPORT","SPRINT","SLIDE"}
 local dusk,slate,iris=C(22,23,53),C(41,41,81),C(139,121,233)
 local zcol={blue,pink,gold,mint,moon}
 -- Route, signs and pace belong to the contract; the launcher owns car selection.
 -- A,B = left/right; P = pulse; D = drift; E = boost; H/L = speed tests.
 local chatter={
  "KIT / Keep the cells dry.",
  "VEX / Stay in my mirrors.",
  "KIT / No trains on radar.",
  "NIA / Kids in the last car.",
  "VEX / Winner gets my key.",
  "NIA / Is anyone out there?",
  "NIA / The hinges froze.",
  "NIA / Easy on the span.",
  "VEX / One more coil!",
  "VEX / I'll try the panel.",
  "NIA / Catch the loose end!",
  "NIA / Got a little slack.",
  "KIT / Bridge is clear.",
  "VEX / I can smell smoke.",
  "NIA / The tunnel's black."
 }
 local function job(n)
  local function make(name,road,laps,secs,pattern,quota,pace1,damage,goal,hint,line,mid,out)
   return {name=name,k=abs(road),rev=road<0,laps=laps,secs=secs,seq=pattern,need=quota,
           rival=pace1,hp=damage,goal=goal,hint=hint,line=line,mid=mid,out=out}
  end
  if n==1 then return make("PAPER RUN",1,2,39,"CCC",4,0,0,
   "Collect 4 green cells. Finish both laps.","Stay central. Tap 3 for a shield.",
   "KIT / I run dispatch.","KIT / Grit on the road.","KIT / One last train, then we sleep.")
  elseif n==2 then return make("RED WAKE",2,2,40,"",2,66,0,
   "Draft Vex for 2s total. Then finish.","Stay behind pink in her green wake.",
   "VEX / Name's Vex. Follow.","VEX / Feel that pull?","VEX / You can keep up. Try the ice.")
  elseif n==3 then return make("COLD START",3,2,43,"DDD",2,0,0,
   "Drift in 2 pink bends. Then finish.","Hold 1 + steer early at speed.",
   "KIT / Ice on the hill.","VEX / Nice angle, kid.","KIT / Power just cut out on Line 9.")
  elseif n==4 then return make("GLASS HEART",4,2,44,"",0,0,5,
   "Carry a fuse. Survive with 1+ HP.","Wall costs 1 HP. Tap 3 to guard.",
   "NIA / I'm on Line 9.","NIA / We lost the lights.","NIA / Still dark. Check the feeder.")
  elseif n==5 then return make("RIGHT OF WAY",5,2,40,"",0,67,0,
   "Beat Vex to win a rail pass.","Draft to refill. Hold 2 to pass.",
   "VEX / Beat me for it.","VEX / Watch the hairpin.","VEX / Take my pass. I'll clear docks.")
  elseif n==6 then return make("OPEN CHANNEL",6,2,45,"PPP",4,0,0,
   "Ping 4 relays. Then cross the line.","Tap 3 just before each blue gate.",
   "KIT / I hear static.","NIA / Sixty on board.","NIA / We're stuck above the harbour.")
  elseif n==7 then return make("SIDE DOOR",-1,2,39,"ABABAB",4,0,0,
   "Take 4 split gates on the lit side.","L / R from driver's view. Aim green.",
   "KIT / Wrong-way run.","NIA / Doors released.","NIA / No walkway. We need a bridge.")
  elseif n==8 then return make("QUIET MILE",-2,2,42,"LLL",4,0,0,
   "Pass 4 sensors at 150 KMH or less.","No boost at gold lines. Pull brake.",
   "KIT / Keep the bridge still.","NIA / Rails just shifted.","KIT / Bad news. East span is cracked.")
  elseif n==9 then return make("LIVE RAIL",-5,3,52,"HHH",6,0,0,
   "Hit 170 KMH at 6 yellow gates.","Use 2 on exits. Watch the hairpin.",
   "VEX / Crank the dynamo.","KIT / Voltage climbing.","NIA / Motor live. Brakes still locked.")
  elseif n==10 then return make("SIGNAL RACE",-4,2,41,"PPP",3,70,0,
   "Ping 3 gates AND beat Vex.","Tap 3 on blue. Save fuel for 2.",
   "VEX / Race to control.","VEX / Breaker is jammed.","VEX / Controller's fried. Go manual.")
  elseif n==11 then return make("THIN ICE",-3,3,56,"DDD",4,0,5,
   "4 pink drifts. Keep the cable safe.","Hold 1 in bends. Tap 3 before hits.",
   "NIA / Cable on my end.","KIT / Halfway across.","NIA / Cable tied. We can tow now.")
  elseif n==12 then return make("TOW LINE",-6,3,55,"",7,72,0,
   "Tow Nia for 7s total. Then finish.","Keep cyan close, ahead or behind.",
   "NIA / Match my speed.","NIA / Wheels turning!","NIA / We're rolling. Switch tracks!")
  elseif n==13 then return make("CROSS FEED",4,3,51,"APB",6,0,0,
   "6 gates. Left, pulse, right. Repeat.","Aim green. Tap 3 for blue.",
   "KIT / Route to platform 2.","NIA / I see the switch.","NIA / Brakes won't grab. Cut power!")
  elseif n==14 then return make("SURGE CUT",-2,3,51,"ELP",6,0,4,
   "6 gates. Boost, slow, ping. 4 HP.","2 / 150 KMH or less / 3. Repeat.",
   "VEX / I'll hold the span.","KIT / One bank still hot.","NIA / Slowing down. No station lights.")
  end
  return make("FIRST LIGHT",1,3,43,"CCCEEEPPP",6,75,0,
   "6 gates. Beat Vex (pink) and Kit.","Lap 1 cells. Lap 2 boost. Lap 3 ping.",
   "KIT / I'm the blue car.","NIA / We can see you!","NIA / All sixty off. Coffee's on me.")
 end
 local function say(s,text,c,force)
  if not force and s.voiceLeft>.25 then return end
  s.voice,s.voiceCol,s.voiceLeft=text,c,1.94
 end
 local function prepare(s,n)
  s.op=min(15,max(1,n))
  s.job=job(s.op)
  local j=s.job
  start(s,j.k,j.rev)
  s.err,s.done=s.done,nil
  s.brief,s.failed,s.result,s.resultSaved,s.medal=true,nil,nil,nil,nil
  s.score,s.points,s.laps,s.chain,s.peak,s.drifts=0,0,0,0,0,0
  s.total,s.time=j.laps,j.secs
  s.guard,s.turbo,s.pulse,s.hits,s.blocks=0,0,0,0,0
  s.marks,s.link,s.goalmet,s.q=0,0,false,1
  s.charge,s.hp,s.red,s.cyan=82,j.hp,(n==2 or n==12) and 5 or 0,0
  s.timeUsed,s.voiceLeft,s.announced,s.narrow=0,0,false,false
  s.show,s.place,s.why=false,1,nil
  s.target,s.kind,s.nextJob=nil,nil,nil
  s.opened=false
  s.redSpeed=(n==2 or n==12) and 54 or 28
  s.phase=(s.op*13%71)*.087
 end
 local function target(s)
  local seq=s.job.seq
  if #seq==0 or s.q>s.total*3 then s.kind,s.target=nil,nil return end
  local lap=(s.q-1)//3
  local n=(s.q-1)%3+1
  local idx=(s.q-1)%#seq+1
  s.kind=string.sub(seq,idx,idx)
  local knot=n==1 and 17 or n==2 and 48 or 79
  if s.kind=="D" then
   local bend=bends[s.stage]
   knot=s.rev and 100-bend[4-n] or bend[n]
  end
  s.target=lap*100+knot
 end
 local function page(s,u)
  if u.A or u.B then
   local n=(s.op-1+(u.A and -1 or 1))%min(15,max(1,s.unlocked or 1))+1
   if n~=s.op then s.rankText=nil end
   prepare(s,n)
  elseif u.C then
   if s.result then prepare(s,s.op)
   else s.kit=s.kit%3+1 end
  elseif u.next then
   if s.result and s.op<15 and (s.unlocked or s.op)>s.op then
    s.rankText=nil
    prepare(s,s.op+1)
    return
   end
   if s.failed or s.result or s.err then prepare(s,s.op) end
   if not s.err then
    s.brief=false
    say(s,s.job.line,white)
    target(s)
   end
  end
 end
 local function withdraw(s,why)
  s.brief,s.failed,s.why,s.result,s.resultSaved=true,true,why,nil,nil
  s.score=0
 end
 local function charge(s,u,dt)
  s.voiceLeft=s.voiceLeft-dt
  s.guard,s.turbo,s.pulse=max(0,s.guard-dt),max(0,s.turbo-dt),max(0,s.pulse-dt)
  if u.C then
   if s.charge>=cost[s.kit] then
    s.charge=s.charge-cost[s.kit]
    s.guard=span[s.kit]
    s.turbo=s.kit==3 and 1.35 or 0
    s.pulse=s.kit==1 and 1.65 or 1.22
   else say(s,"KIT / Out of charge.",gold) end
  end
 end
 local function impact(s)
  if s.guard>0 then
   s.guard=0 s.blocks=s.blocks+1
   say(s,"KIT / Guard took it.",mint)
   return true
  end
  s.hits=s.hits+1
  if s.job.hp>0 then s.hp=s.hp-1 end
  if s.hp==1 then say(s,"KIT / Last HP. Use 3!",pink,true)
  elseif s.hits==1 then say(s,"KIT / 3 guards a hit.",gold)
  else say(s,"KIT / Watch the rail.",pink) end
  return false
 end
 -- Lateral displacement in the driver's own frame (positive = right).
 local function lane(s)
  local x,y=xy(s.path,s.i)
  local u,v=xy(s.path,s.i+1)
  local dx,dy=u-x,v-y
  return (dx*(s.y-y)-dy*(s.x-x))/max(.1,sqrt(dx*dx+dy*dy))
 end
 local function tally(s)
  if s.goalmet then return end
  if s.job.need>0 and ((s.target and s.marks>=s.job.need) or s.link>=s.job.need) then
   s.goalmet=true
   say(s,s.job.rival>0 and s.op~=2 and s.op~=12 and (s.place==1 and "KIT / Hold that lead!" or "KIT / Now take the lead!") or "KIT / Make the finish!",mint,true)
  end
 end
 local function collect(s)
  local k=s.kind
  if not k then return end
  local d=s.prog-s.target
  local band=(k=="D" and 5 or (k=="A" or k=="B") and 2.65 or 1.7)+(s.kit==1 and .8 or 0)
  if d < -band then return end
  local ok=false
  if d<=band and s.cool<=0 and s.v>17 then
   local wide=s.kit==1 and 1.6 or 0
   if k=="D" then ok=s.slide
   elseif k=="C" then ok=abs(lane(s))<=7.2+wide
   elseif k=="A" then ok=lane(s)<-.6+wide*.5
   elseif k=="B" then ok=lane(s)>.6-wide*.5
   elseif k=="P" then ok=s.pulse>0
   elseif k=="L" then ok=not s.boost and s.v*2.35<151
   elseif k=="H" then ok=s.v*2.35>=170
   elseif k=="E" then ok=s.boost end
  end
  if ok then
   s.marks=s.marks+1
   s.chain=s.chain+1 s.peak=max(s.peak,s.chain)
   s.charge=min(100,s.charge+(k=="C" and 23 or 12))
   s.flash=.34
   if k=="P" then s.pulse=0 end
   tally(s)
   if not s.goalmet then
    if not s.announced and s.marks>=2 then
     say(s,s.job.mid,white,true)
     s.announced=true
    elseif s.chain>=3 then say(s,k=="D" and "VEX / Clean slide!" or "KIT / "..s.chain.." in a row!",mint)
    elseif s.marks>2 then say(s,k=="P" and "KIT / Got a reply." or "KIT / Locked in.",mint) end
   end
  elseif s.best>s.target+band then
   s.chain=0
   say(s,"KIT / We missed one.",gold)
  else return end
  s.q=s.q+1
  target(s)
 end
 local function pursuit(s,dt)
  local j=s.job
  if j.rival==0 then return end
  local base=j.rival+((s.spec==2 and s.op~=2 and s.op~=12) and 3 or 0)
  local r,c=s.red,s.cyan
  local delta=base
  if s.op==15 and r>173 and r<227 then delta=base+10 end
  s.red,s.redSpeed=pace(s,r,s.redSpeed,delta,s.phase,dt)
  if s.op==15 then
   s.cyan,s.cyanSpeed=pace(s,c,s.cyanSpeed,base+(c>240 and 12 or -3),2.57,dt)
  end
  local gap=s.red-s.prog
  local tog=s.op==12
  s.draft=s.v>30 and s.cool<=0 and ((tog and abs(gap)<7.5) or
    (gap>.3 and gap<8.5) or (s.op==15 and s.cyan-s.prog>.3 and s.cyan-s.prog<8.5))
  if s.draft then
   s.charge=min(100,s.charge+dt*14)
   if s.op==2 or tog then
    s.link=s.link+dt
    if not s.announced and s.link>j.need*.48 and s.voiceLeft<.35 then
     say(s,j.mid,blue,true)
     s.announced=true
    end
    tally(s)
   end
  end
  local prev=s.place
  s.place=1+(gap>0 and 1 or 0)+((s.op==15 and s.cyan>s.prog) and 1 or 0)
  if s.op==2 or tog then
   if not s.goalmet and not s.draft and s.elapsed>3.5 then
    say(s,gap<0 and "KIT / Ease off." or "KIT / Close the gap.",gold)
   end
  elseif s.best>5 and prev~=s.place then
   if s.place==1 then say(s,s.op==15 and "KIT / Get to that panel!" or "VEX / You're through.",mint)
   elseif prev==1 then say(s,s.cyan>s.red and "KIT / Left you a gap." or "VEX / Too wide!",pink) end
  end
 end
 local function debrief(s)
  local j=s.job
  if j.need>0 and not s.goalmet then
   return withdraw(s,s.op==2 and "LOST THE WAKE" or s.op==12 and "TOW DISCONNECTED" or "MISSED QUOTA")
  end
  -- No farming. Best distance, tagged gates and expiry time are all bounded.
  local par=s.par*s.total+1.7
  local quality=#j.seq>0
  local extra=(quality and (3*s.total-s.marks)*.043 or 0)
  local merit=s.timeUsed/par+.046*s.hits+.012*s.blocks+extra
  s.medal=merit<=1.10 and "S" or merit<=1.34 and "A" or merit<=1.6 and "B" or "C"
  s.score=F(2100*s.total+max(0,2600*(1.65-merit))+s.marks*155+s.peak*90+
    max(0,s.time)*57+max(0,600-100*s.hits)+min(s.perfect,10)*55)
  s.nextJob=s.op<15 and job(s.op+1).name or nil
  s.result,s.brief,s.failed,s.resultSaved=true,true,nil,nil
 end
 local function advance(s,dt,before,earned)
  local goal=s.total*100
  local excess=s.prog>=goal and dt*(s.prog-goal)/max(.001,s.prog-before) or 0
  s.timeUsed=s.elapsed-excess
  if s.job.hp>0 and s.hp<=0 then return withdraw(s,"CARGO LOST") end
  if s.time+excess<=0 then return withdraw(s,"TIME UP") end
  pursuit(s,dt-excess)
  -- Once a rival has finished there is no mathematical recovery. Do not make
  -- the driver complete a dead lap, even if the dispatch clock is still green.
  if (s.op==5 or s.op==10 or s.op==15) and (s.red>=goal or s.cyan>=goal) then
   return withdraw(s,"OUTRUN")
  end
  if earned>0 then collect(s) end
  if #s.job.seq>0 and s.marks+3*s.total-s.q+1<s.job.need then return withdraw(s,"MISSED QUOTA") end
  if s.prog>=s.gate then
   s.gate=s.gate+25
   s.charge=min(100,s.charge+8)
  end
  if s.best>=s.lap*100 then
   s.laps=s.lap
   if s.best>=goal then
    s.time=s.time+excess
    s.place=1+(s.red>=goal and 1 or 0)+(s.cyan>=goal and 1 or 0)
    return debrief(s)
   end
   s.lap=s.lap+1
   if s.clean then s.charge=min(100,s.charge+15) end
   s.clean,s.lapt=true,0
   if s.op==15 then say(s,s.lap==2 and "KIT / Boost the gates!" or "KIT / Ping the gates!",gold,true)
   elseif not s.announced then say(s,s.job.mid,white,true) s.announced=true
   elseif s.lap==s.total then say(s,"KIT / Last lap.",gold) end
  end
  if not s.opened and s.elapsed>2.08 and s.voiceLeft<=0 then
   s.opened=true
   if s.best<46 and not s.goalmet and not s.announced then say(s,chatter[s.op],moon) end
  end
  if s.time<6 and not s.narrow then say(s,"KIT / Six seconds left!",pink,true) s.narrow=true end
  s.score=F(s.best*13+s.marks*155+s.peak*90+s.perfect*55)
 end
 night.prepare=prepare
 local function step(s,u,dt)
  if s.done then return end
  if s.mode==4 then
   if s.brief then return page(s,u) end
   charge(s,u,dt)
  end
  if s.choose then
   if u.A or u.B or u.C then
    local k=(s.stage-1+(u.A and -1 or u.B and 1 or 0))%6+1
    start(s,k,s.rev~=(u.C or false))
    a.tone(530,42)
    return
   end
   if u.t<.1 then return end
   s.choose=false
  end
  if s.linger>0 then
   s.linger=s.linger-dt
   if s.linger<=0 or u.C then
    s.round=s.round+1
    start(s,(s.stage%6)+1,(s.round-1)//6%2==1)
   end
   return
  end
  if u.C and s.mode~=4 then
   s.show=not s.show
   s.msg,s.dur=s.show and "GHOST ON" or "GHOST OFF",1
  end
  s.dur,s.cool,s.flash=s.dur-dt,s.cool-dt,s.flash-dt
  s.lapt,s.elapsed=s.lapt+dt,s.elapsed+dt
  s.time=s.time-dt
  local p=s.path
  local r=u.r
  local brake=max(0,-u.p)
  s.boost=u.b and s.charge>0 and u.t>.4 and not u.a and brake<.15
  if s.boost then s.charge=max(0,s.charge-(s.spec==2 and 44 or 38)*dt) end
  -- Heading and velocity decouple on handbrake. Sprint trades turn-in for speed.
  -- Slide gives extra spin and faster recovery when the driver lets go.
  local v=s.v
  local gas=(s.boost and (s.spec==2 and 138 or 124) or (s.spec==2 and 97 or 87))*u.t
  if s.mode==4 and s.turbo>0 and not u.a and brake<.15 then gas=gas+u.t*18 end
  local accel=gas>v and (s.boost and 85 or (s.spec==2 and 72 or 63)) or 45
  v=max(0,v+max(-accel*dt,min(accel*dt,gas-v))-dt*(132*brake+(u.a and (s.spec==3 and 14 or 19) or 0)))
  local steer=r*(2.75+.90*abs(r))*(u.a and (s.spec==3 and 1.5 or 1.34) or (s.spec==2 and .96 or 1))*min(1,v/25)
  s.spin=s.spin+(steer-s.spin)*(1-.45^(dt*20))
  local gx,gy=xy(p,s.i+4)
  local dx,dy=gx-s.x,gy-s.y
  local help=(cos(s.h)*dy-sin(s.h)*dx)/max(2,sqrt(dx*dx+dy*dy))
  local assist=help*(u.a and 1.1 or (s.stage==1 and 1.8 or 1.4))*min(1,v/32)
  if s.mode==4 and not u.a and s.op<=4 then assist=assist*1.3 end
  s.h=s.h+(s.spin+assist)*dt
  local lag=u.a and (s.spec==3 and .83 or .805) or (s.spec==3 and .2 or .375)
  s.d=s.d+(s.h-s.d)*(1-lag^(dt*20))
  local x,y=s.x+cos(s.d)*v*dt,s.y+sin(s.d)*v*dt
  local before=s.prog
  local progress,bx,by,gap=seek(p,s.i,x,y)
  s.prog,s.i=progress,F(progress)
  if gap>13 then
   x,y=x-bx*(1-12/gap),y-by*(1-12/gap)
   if s.cool<=0 and v>13 then
    if s.mode==4 and impact(s) then
     s.cool=.28
     v=v*.87
    else
     s.time=s.time-.8
     s.msg,s.dur,s.cool="WALL  -0.8",.7,.66
     s.clean,s.chain=false,0
     v=v*.48
     a.tone(139,80)
    end
   end
   local ex,ey=xy(p,s.i+3)
   local turn=(math.atan(ey-y,ex-x)-s.h+math.pi)%(2*math.pi)-math.pi
   s.h=s.h+turn*.78
   s.d=s.h
   s.bank=0
  end
  s.x,s.y,s.v=x,y,v
  local earned=max(0,progress-s.best)
  s.best=max(s.best,progress)
  s.slide=abs(s.h-s.d)>.26 and v>34 and earned>0 and s.cool<=0
  -- Reward a clean handbrake release into the next straight. A meter refill
  -- keeps throttle authority with the player and cannot accelerate under brake.
  s.exit=max(0,s.exit-dt)
  if u.a then
   if s.slide and brake<.15 then s.hold=s.hold+dt else s.hold=0 end
  elseif s.hold>0 then
   if s.hold>=.19 and s.cool<=0 and brake<.15 and abs(help)<.46 and earned>0 and v>38 then
    s.exit,s.perfect=.52,s.perfect+1
    s.charge=min(100,s.charge+10)
    if s.mode~=3 then s.points=s.points+60 end
    a.tone(1060,45)
   end
   s.hold=0
  end
  if s.slide then
   s.skid=.20
   if s.mode~=3 then s.bank=s.bank+earned*(u.a and 12 or 5) end
   s.charge=min(100,s.charge+dt*(u.a and (s.spec==3 and 46 or 32) or 9))
  else
   s.skid=s.skid-dt
   if s.skid<=0 and s.bank>0 then s.points,s.bank=s.points+F(s.bank),0 end
  end
  if s.mode~=3 then s.points=s.points+earned*4 end
  local trail=s.trail
  local prev=trail[(s.tt-1)%14+1]
  if not prev or (prev[1]-x)^2+(prev[2]-y)^2>4 then
   s.tt=s.tt%14+1
   local e=trail[s.tt]
   if not e then e={} trail[s.tt]=e end
   e[1],e[2],e[3],e[4]=x,y,s.h,(s.slide and 1 or (s.boost and 2 or 0))
  end
  if s.mode==4 then return advance(s,dt,before,earned) end
  -- Up to 42.6 seconds at 12 Hz. Old samples beyond the new PB stay inaccessible.
  local n=F(s.lapt*12)
  if n<512 then s.record[n]=F(x+.5)+F(y+.5)*320 end
  if s.mode==1 then race(s,dt) elseif s.mode==2 then rush(s) end
  -- Interpolate the exact gate crossing between samples. Preserve the excess
  -- frame time in the next lap so splits remain independent of screen rate.
  if progress>=s.gate then
   local excess=dt*(progress-s.gate)/max(.001,progress-before)
   if s.time+excess>0 then
    s.lapt=s.lapt-excess
    gate(s)
    if not s.done and s.linger<=0 then s.lapt=s.lapt+excess end
   end
  end
  s.score=F(s.points)
  if s.time<=0 and not s.done and s.linger<=0 then
   s.done="TIME UP"
   s.detail=s.mode==2 and (s.laps.." LAPS  /  X"..s.peak.." CHAIN") or circuits[s.stage]
  end
 end
 local function car(s)
  local x,y,h=s.x,s.y,s.h
  local c,d=cos(h),sin(h)
  local body=s.cool>.3 and ruby or white
  -- Pair of light beams and cyan nitro jets.
  for j=-3,3,6 do
   local sx,sy=x-d*j,y+c*j
   L(sx+7*c,sy+7*d,sx+c*18-d*j*.7,sy+d*18+c*j*.7,s.boost and white or moon)
   if s.boost then
    L(sx-7*c,sy-7*d,sx-17*c,sy-17*d,blue)
    L(sx-7*c-d,sy-7*d+c,sx-12*c-d,sy-12*d+c,white)
   end
  end
  for j=-6,6 do
   local xx,yy=x-d*j,y+c*j
   local w=abs(j)>4 and 6 or 9
   L(xx-w*c,yy-w*d,xx+w*c,yy+w*d,ink)
   L(xx-w*c-d*.53,yy-w*d+c*.53,xx+w*c-d*.53,yy+w*d+c*.53,ink)
  end
  for j=-4,4 do
   local xx,yy=x-d*j,y+c*j
   local col=abs(j)==4 and colors[s.spec] or body
   local w=abs(j)==4 and 6 or 8
   L(xx-w*c,yy-w*d,xx+w*c,yy+w*d,col)
   L(xx-w*c-d*.53,yy-w*d+c*.53,xx+w*c-d*.53,yy+w*d+c*.53,col)
   if abs(j)<=3 then
    L(xx+c*1,yy+d*1,xx+c*4,yy+d*4,ink)
    L(xx-c*3,yy-d*3,xx-c*5,yy-d*5,purple)
   end
  end
  for j=-1,1,2 do
   local xx,yy=x-d*j*3,y+c*j*3
   R(xx+c*7-1,yy+d*7-1,2,2,blue)
   R(xx-c*8-1,yy-d*8-1,3,3,pink)
  end
 end
 local function opponent(p,z,side,c)
  if z>=300 then return end
  local i=F(z)
  local x,y=xy(p,i)
  local u,v=xy(p,i+1)
  local dx,dy=u-x,v-y
  local k=1/sqrt(dx*dx+dy*dy)
  x,y=x+dx*(z-i)-dy*k*side,y+dy*(z-i)+dx*k*side
  dx,dy=dx*k,dy*k
  for j=-4,4 do
   local xx,yy=x-dy*j,y+dx*j
   local color=abs(j)==4 and ink or (j==0 and white or c)
   local w=abs(j)==4 and 5 or 6
   L(xx-dx*w,yy-dy*w,xx+dx*w,yy+dy*w,color)
  end
  L(x+2*dx+dy*3,y+2*dy-dx*3,x+2*dx-dy*3,y+2*dy+dx*3,ink)
  L(x+dx+dy*3,y+dy-dx*3,x+dx-dy*3,y+dy+dx*3,ink)
  L(x-4*dx+dy*3,y-4*dy-dx*3,x-4*dx-dy*3,y-4*dy+dx*3,ink)
  L(x-6*dx,y-6*dy,x-10*dx,y-10*dy,c)
 end
 local function apexLights(s)
  if s.zone>3 then return end
  local p,k=s.path,apex(s)
  local col=s.won==s.zone and mint or pink
  for i=k-4,k+3 do
   local x,y=xy(p,i)
   local a1,b1=xy(p,i+1)
   local dx,dy=a1-x,b1-y
   local w=12.5/sqrt(dx*dx+dy*dy)
   if i%2==0 then
    L(x,y,x+dx*.6,y+dy*.6,col)
   end
   for j=-1,1,2 do
    local left,top=x-dy*w*j,y+dx*w*j
    L(left,top,left+dx*.96,top+dy*.96,col)
    if i%2==F(s.elapsed*6)%2 then R(left-2,top-2,5,5,col) R(left-1,top-1,3,3,white) end
   end
  end
 end
 local marqueeX={78,140,90,120,112,136}
 local marqueeY={86,136,73,113,71,140}
 -- Compose one annotated gate at a time. No sprites besides the road bitmap.
 -- The station billboard tracks the fate of Line 9, not just the lap number.
 -- All work stays inside the plate's existing 74 x 22 px sign.
 local function station(s)
  if s.op<3 then return end
  local x,y=marqueeX[s.stage],marqueeY[s.stage]
  local power=s.op<=8 and pink or s.op<=13 and gold or mint
  local tick=F(s.elapsed*3)
  local blink=tick%3>0
  local n=s.job.need
  local part=n>0 and min(1,max(s.link,s.marks)/n) or s.best/(100*s.total)
  local lit=F(10*part)
  local offset=0
  if s.op>=12 then offset=F(s.elapsed*(s.op==12 and 2 or 6))%8 end
  R(x-3,y-4,80,29,ink)
  R(x-1,y-3,75,1,purple)
  -- Platform gantry and catenary.
  R(x,y,74,1,slate)
  R(x+1,y,1,19,purple)
  R(x+72,y,1,19,purple)
  L(x+1,y+6,x+7,y,purple)
  L(x+72,y+6,x+66,y,purple)
  R(x+4,y+3,64,1,purple)
  L(x+30,y+8,x+35,y+3,moon)
  L(x+35,y+3,x+40,y+8,slate)
  R(x+9,y+18,57,2,purple)
  R(x+2,y+19,70,1,iris)
  for i=0,7 do R(x+5+8*i-offset%4,y+20,4,2,slate) end
  -- Three cars. The windows re-light as the driver meets this contract.
  for i=0,2 do
   local u=x+9+i*19
   R(u+2,y+7,15,1,moon)
   R(u,y+8,18,9,smoke)
   R(u+1,y+9,16,5,ink)
   R(u,y+15,18,1,power)
   for k=0,2 do
    local on=3*i+k<lit
    R(u+2+5*k,y+10,3,3,on and gold or slate)
   end
  end
  R(x+66,y+10,2,7,smoke)
  if blink then R(x+5,y+13,3,2,pink) R(x+67,y+13,3,2,power) end
  if s.goalmet then R(x+4,y+3,64,1,mint) end
 end
 local legend={A="LEFT",B="RIGHT",P="3 PING",D="1 SLIDE",C="CELL",H="170+",L="150 MAX",E="2 NITRO"}
 local laneInk={A=mint,B=mint,P=blue,D=pink,C=mint,H=gold,L=gold,E=blue}
 local function markLine(s,n,lo,hi,c,posts)
  local p=s.path
  local x,y=xy(p,n)
  local x1,y1=xy(p,n-1)
  local x2,y2=xy(p,n+1)
  local dx,dy=y1-y2,x2-x1
  local h=1/max(1,sqrt(dx*dx+dy*dy))
  dx,dy=dx*h,dy*h
  local u,v=x+dx*lo,y+dy*lo
  local r,b=x+dx*hi,y+dy*hi
  L(u,v,r,b,c)
  if posts then
   R(u-2,v-2,5,5,ink) R(r-2,b-2,5,5,ink)
   R(u-1,v-1,3,3,white) R(r-1,b-1,3,3,white)
  end
 end
 local function cable(s,c)
  local x,y=xy(s.path,F(s.red))
  local u,v=xy(s.path,F(s.red)+1)
  local dot=s.red-F(s.red)
  x,y=x+(u-x)*dot,y+(v-y)*dot
  if s.draft and s.red-s.prog<9 and s.red-s.prog>-8 then
   for i=1,7,2 do
    L(s.x+(x-s.x)*i/8,s.y+(y-s.y)*i/8,
      s.x+(x-s.x)*(i+1)/8,s.y+(y-s.y)*(i+1)/8,c)
   end
  end
 end
 function night.marks(s)
  station(s)
  local beat=F(s.elapsed*6)%2
  if s.target then
   local k,n=s.kind,s.target
   local col=laneInk[k]
   if k=="D" then
    for j=n-5,n+4 do
     local x,y=xy(s.path,j)
     local xx,yy=xy(s.path,j+1)
     local u,v=xx-x,yy-y
     local q=12/sqrt(u*u+v*v)
     for l=-1,1,2 do L(x-v*q*l,y+u*q*l,xx-v*q*l,yy+u*q*l,pink) end
     if j%2==beat then L(x,y,x+u*.65,y+v*.65,white) end
    end
   else
    local lo,hi=k=="B" and 0 or -13,k=="A" and 0 or 13
    markLine(s,n-1,lo,hi,slate)
    markLine(s,n+1,lo,hi,col)
    markLine(s,n,lo,hi,beat==1 and white or col,true)
    if k=="C" or k=="P" then
     local x,y=xy(s.path,n)
     local size=k=="P" and 7 or 5
     R(x-4,y-4,9,9,ink)
     L(x-size,y,x,y-size,col) L(x,y-size,x+size,y,col)
     L(x+size,y,x,y+size,col) L(x,y+size,x-size,y,col)
     R(x-2,y-2,5,5,col) R(x-1,y-1,3,3,white)
    end
   end
  end
  if s.job.rival>0 then
   if s.op==2 or s.op==12 then
    for j=2,8,2 do
     local c=(j//2)%2==beat and mint or iris
     markLine(s,F(s.red)-j,-8,8,c)
     if s.op==12 then markLine(s,F(s.red)+j,-8,8,c) end
    end
   end
   cable(s,mint)
   opponent(s.path,s.red,-6,s.op==12 and blue or pink)
   if s.op==15 then opponent(s.path,s.cyan,6,blue) end
  end
  if s.guard>0 or s.pulse>0 then
   local col=s.pulse>0 and blue or mint
   local d=s.pulse>0 and 14+F(s.elapsed*15)%4 or 12
   for i=-1,1,2 do for j=-1,1,2 do
    L(s.x+i*(d-4),s.y+j*d,s.x+i*d,s.y+j*d,col)
    L(s.x+i*d,s.y+j*(d-4),s.x+i*d,s.y+j*d,col)
   end end
  end
 end
 local function racecar(x,y,s,col)
  -- A 119 x 39 pixel garage vignette. Chassis change the silhouette too.
  R(x-3,y+31,122,6,ink)
  R(x+10,y+34,98,1,col)
  L(x+4,y+35,x+90,y+35,iris)
  R(x+4,y+15,104,11,ink)
  for i=0,7 do
   local lo,hi=35-2*i,74+3*i
   R(x+lo,y+3+i,hi-lo,1,ink)
   if i>=2 then R(x+lo+3,y+3+i,hi-lo-7,1,i<=3 and blue or purple) end
  end
  R(x+47,y+5,4,7,ink)
  R(x+35,y+2,39,2,white)
  L(x+20,y+11,x+35,y+3,col)
  L(x+74,y+3,x+98,y+11,col)
  R(x+4,y+11,94,3,col)
  R(x+3,y+14,105,6,col)
  R(x+2,y+20,114,6,purple)
  R(x+97,y+16,15,5,col)
  R(x+2,y+26,113,4,ink)
  R(x+3,y+27,112,1,white)
  R(x+6,y+10,27,2,white)
  R(x+54,y+11,44,1,white)
  R(x+93,y+14,14,2,white)
  R(x+101,y+17,11,3,blue)
  R(x+102,y+17,9,1,white)
  R(x+1,y+15,13,4,ruby)
  R(x+2,y+16,9,1,white)
  R(x+40,y+15,5,1,ink)
  L(x+38,y+12,x+41,y+25,purple)
  R(x+34,y+24,48,2,col)
  R(x+48,y+5,1,6,moon)
  for i=0,2 do L(x+70+i*4,y+18,x+67+i*4,y+24,ink) end
  if s.spec~=1 then
   R(x+7,y+6,3,5,ink) R(x+1,y+4,17,3,ink)
   R(x+2,y+4,15,1,col)
  end
  if s.spec==3 then R(x+36,y+21,46,4,ink) R(x+37,y+22,42,1,white) end
  for i=23,91,68 do
   R(x+i-10,y+20,21,11,ink) R(x+i-7,y+17,15,17,ink)
   R(x+i-5,y+20,11,12,smoke) R(x+i-6,y+22,13,7,moon)
   R(x+i-4,y+21,9,9,slate) R(x+i-5,y+24,11,3,ink)
   R(x+i-1,y+24,3,3,col) R(x+i-3,y+20,5,1,white)
  end
 end
 local function counter(s)
  local n=s.job.need
  if s.op==2 or s.op==12 then return decimal(min(n,s.link)).."/"..n.."s" end
  if n>0 then return s.marks>n and (s.marks.." TAG") or s.marks.."/"..n end
  if s.job.hp>0 then return s.hp.." HP" end
  return "P"..s.place.."/2"
 end
 local function legendText(s)
  if s.kind then return legend[s.kind],laneInk[s.kind] end
  if s.job.rival>0 and s.op~=2 and s.op~=12 then
   return s.place==1 and "DEFEND" or "PASS",s.place==1 and mint or pink
  end
  if s.goalmet then return "FINISH",mint end
  if s.op==2 or s.op==12 then
   if s.draft then return "LINKED",mint end
   return s.prog>s.red and "SLOW" or "CLOSE",gold
  end
  return s.guard>0 and "GUARD" or s.op==4 and "3 GUARD" or "FINISH",mint
 end
 local function status(s)
  if s.voiceLeft>0 then return s.voice,s.voiceCol end
  if s.goalmet and s.job.rival==0 then return "Quota in. Race for rank.",mint end
  if s.draft then return s.op==12 and "Tow cable tight." or "Draft / recharging",mint end
  if s.op==2 or s.op==12 then return s.goalmet and "Link done / free to pass" or "Match the speed above.",gold end
  if s.cool>0 then return "Scrape / check your line",gold end
  if s.turbo>0 then return "KICK / extra torque",pink end
  if s.exit>0 then return "Clean exit / +10",mint end
  if s.guard>0 then return "Shield  "..decimal(s.guard).."s",mint end
  if s.slide then return "Drifting / recharging",gold end
  if s.boost then return "Nitro burning",blue end
  return "3  "..kits[s.kit].."   /   "..cost[s.kit].." charge",moon
 end
 function night.hud(s)
  local j=s.job
  local lc=s.time<6 and pink or white
  local task,tint=legendText(s)
  local st,stc=status(s)
  R(0,0,320,20,ink)
  R(0,20,320,1,slate)
  R(0,20,320*s.best/(s.total*100),1,tint)
  R(0,1,3,17,lc)
  T(7,1,"L"..s.lap.."/"..s.total,white)
  T(49,1,decimal(s.time).."s",lc)
  R(102,3,1,14,purple)
  T(110,1,task,tint)
  T(180,1,counter(s),s.goalmet and mint or white)
  if s.op==2 or s.op==12 then T(252,1,(s.op==2 and "V " or "N ")..F(s.redSpeed*2.35),s.op==2 and pink or blue)
  elseif j.hp>0 and j.need>0 then T(255,1,s.hp.." HP",s.hp<=1 and pink or moon)
  elseif j.rival>0 and j.need>0 and s.op~=2 and s.op~=12 then T(260,1,"P"..s.place,s.place==1 and mint or gold)
  else T(256,1,fmt("#%02d",s.op),moon) end
  if s.flash>0 then R(181,17,35,2,mint) end
  R(0,219,320,21,ink)
  T(6,220,fmt("%03d",F(s.v*2.35)),white)
  R(38,226,42,6,purple)
  R(38,226,.42*s.charge,6,s.boost and white or s.charge>=cost[s.kit] and blue or pink)
  if s.guard>0 then R(38,234,42*s.guard/span[s.kit],2,mint) end
  R(38+.42*cost[s.kit],224,1,10,white)
  R(87,222,2,14,stc)
  T(95,220,st,stc)
 end
 function night.card(s)
  local j=s.job
  local accent=s.failed and pink or s.result and mint or colors[s.spec]
  -- Leave scenery visible behind the dispatch ticket.
  R(0,0,320,25,ink)
  T(10,2,"NIGHT SHIFT",white)
  T(133,2,s.op<=5 and "LAST TRAIN" or s.op<=10 and "BLACKOUT" or "DAYBREAK",moon)
  T(251,2,fmt("%02d / 15",s.op),accent)
  for i=1,15 do
   local x=10+(i-1)*20+((i-1)//5)*2
   R(x,21,17,2,i==s.op and accent or i<=(s.unlocked or 1) and iris or slate)
  end
  R(0,36,182,46,ink) R(5,38,3,42,accent)
  T(14,40,j.name,white)
  T(14,60,circuits[s.stage]..(s.rev and "  REV" or "  FWD"),accent)
  R(184,36,136,46,ink)
  for i=1,4 do R(191,40+i*7,i*11,1,slate) end
  racecar(195,40,s,accent)
  R(0,91,320,149,ink)
  R(0,91,320,1,accent)
  R(0,92,320,23,dusk)
  if s.err then
   T(10,95,"TRACK MISSING   /   5   MENU",pink)
   T(10,123,"Check drift"..j.k..".png on the SD card.",white)
   return
  end
  if s.result then
   T(10,95,s.op==15 and "SHIFT COMPLETE" or "RUN COMPLETE",mint)
   T(197,95,"RANK "..s.medal,gold)
   T(266,95,s.session and "TEMP" or "OK",moon)
   T(10,120,j.out,white)
   T(10,144,clock(s.timeUsed).."s",moon)
   T(85,144,counter(s),blue)
   T(170,144,s.hits.." HIT",moon)
   T(235,144,s.score.." PT",gold)
   R(10,166,300,1,slate)
   T(10,174,s.op==15 and "DAWN   /   LINE 9 BACK IN SERVICE" or "NEXT    "..s.nextJob,mint)
   T(10,194,"3  Replay brief      Guarded  "..s.blocks,moon)
  else
   if s.failed then
    T(10,95,s.why,pink)
    T(169,95,counter(s).."  /  "..clock(s.timeUsed).."s",white)
   else
    T(10,95,j.laps.." LAPS    "..j.secs.."s   /   "..lot[s.spec],white)
    T(181,95,s.rankText or "NEW",gold)
   end
   T(10,120,j.goal,white) T(10,140,j.hint,moon)
   R(10,164,300,1,slate)
   T(10,170,"3  "..kits[s.kit],blue) T(97,170,kitText[s.kit],white)
   T(10,193,s.failed and ("Hits  "..s.hits.."     Guarded  "..s.blocks.."     Lap  "..s.lap) or "1  Slide    2  Nitro    3  Pulse",moon)
  end
  R(0,215,320,25,dusk)
  T(10,219,"1 / 2   Job",white)
  T(115,219,"5  Menu",moon)
  R(202,215,118,2,accent)
  T(212,219,s.result and (s.op==15 and "6  Replay" or "6  Next") or s.failed and "6  Retry" or "6  Start",accent)
 end

 local function road(s)
  local lit=F((s.elapsed+.2)*6)%7
  if lit<4 then
   local ox,oy=marqueeX[s.stage]+lit*5,marqueeY[s.stage]
   L(ox+50,oy+20,ox+53,oy+15,white)
   L(ox+51,oy+20,ox+54,oy+15,white)
  end
  local p=s.path
  local g=s.gate%100
  local x,y=xy(p,g)
  local xx,yy=xy(p,g+1)
  local dx,dy=xx-x,yy-y
  local k=17/sqrt(dx*dx+dy*dy)
  local pulse=F(s.lapt*6)%2==0 and gold or white
  for j=-1,1,2 do
   R(x-dy*k*j-3,y+dx*k*j-3,6,6,ink)
   R(x-dy*k*j-2,y+dx*k*j-2,4,4,pulse)
  end
  if s.mode==2 then apexLights(s) end
  if s.mode==4 then night.marks(s) end
  for i=1,3 do
   x,y=xy(p,s.i+3+i*3)
   xx,yy=xy(p,s.i+4+i*3)
   dx,dy=(xx-x)*.4,(yy-y)*.4
   local c=i==1 and blue or smoke
   L(x-dy,y+dx,x+dx,y+dy,c)
   L(x+dy,y-dx,x+dx,y+dy,c)
  end
  if s.mode==1 then
   opponent(p,s.red,-7.6,pink)
   opponent(p,s.cyan,7.6,blue)
  end
  if s.pb and s.show and s.lapt<s.pb and s.lapt<42.6 then
   local n=F(s.lapt*12)
   local g=s.ghost[n]
   if g then
    x,y=g%320,F(g/320)
    local lead=s.ghost[n+1]
    if lead and (n+1)/12<s.pb then
     dx,dy=lead%320-x,F(lead/320)-y
     x,y=x+dx*(s.lapt*12-n),y+dy*(s.lapt*12-n)
     L(x,y,x-dx*1.5,y-dy*1.5,mint)
    end
    L(x,y-5,x+5,y,mint) L(x+5,y,x,y+5,mint)
    L(x,y+5,x-5,y,mint) L(x-5,y,x,y-5,mint)
   end
  end
  local tr=s.trail
  for i=1,#tr-1 do
   local v=tr[(s.tt-i)%14+1]
   local w=tr[(s.tt-i-1)%14+1]
   if v and w and v[4]~=0 then
    local dx,dy=sin(v[3])*3,cos(v[3])*3
    local col=v[4]==1 and tarmac or (i<6 and blue or purple)
    L(v[1]-dx,v[2]+dy,w[1]-dx,w[2]+dy,col)
    L(v[1]+dx,v[2]-dy,w[1]+dx,w[2]-dy,col)
    if i<10 then
     if v[4]==2 then
      L(v[1]+dx,v[2]-dy,w[1]+dx,w[2]-dy,i<6 and blue or purple)
      L(v[1]-dx,v[2]+dy,w[1]-dx,w[2]+dy,i<6 and blue or purple)
     else
      local size=i<6 and 3 or 2
      R(v[1]+dx*i*.25-1,v[2]-dy*i*.25-1,size,size,i<5 and moon or smoke)
      R(v[1]-dx*i*.25-1,v[2]+dy*i*.25-1,size,size,i<5 and moon or smoke)
     end
    end
   end
  end
  if s.cool>.30 then
   local k=18+(s.cool-.3)*-32
   for j=1,8 do
    local q=j*.785
    L(s.x+cos(q)*k,s.y+sin(q)*k,s.x+cos(q)*(k+3),s.y+sin(q)*(k+3),j%2==1 and gold or pink)
   end
  end
  car(s)
 end
 local function chip(x,y,w,c)
  R(x+3,y,w-6,18,ink)
  R(x,y+3,w,12,ink)
  R(x+1,y+1,w-2,16,ink)
  R(x+1,y+4,2,10,c)
 end
 local function hud(s)
  local mood=s.mode==1 and gold or (s.mode==2 and pink or blue)
  chip(4,3,101,mood)
  if s.mode==1 then
   T(12,4,"R"..s.stage.."/6",gold)
  elseif s.mode==2 then
   T(12,4,"R"..s.round,s.rev and blue or pink)
  else
   T(12,4,s.rev and "REV" or "FWD",blue)
  end
  T(57,4,"L"..s.lap.."/"..s.total,white)
  R(8,20,93,1,purple)
  R(8,20,(s.best-(s.lap-1)*100)*.93,1,s.flash>0 and white or mood)
  local timecolor=s.time<5 and pink or (s.flash>0 and mint or white)
  chip(116,3,87,timecolor)
  if s.mode==3 then
   local ticks=F(s.lapt*100+.5)
   T(123,4,fmt("%d.%02d S",ticks//100,ticks%100),timecolor)
  else
   local ticks=F(max(s.time,0)*10+.5)
   T(123,4,fmt("%d.%d SEC",ticks//10,ticks%10),timecolor)
  end
  chip(215,3,101,blue)
  if s.mode==3 then
   T(224,4,s.pb and "PB "..clock(s.pb) or "PAR "..clock(s.par),mint)
  else
   T(224,4,fmt("PT %d",s.score),blue)
  end
  chip(4,219,110,blue)
  T(10,220,fmt("%d KMH",F(s.v*2.35)),white)
  R(69,225,39,6,purple)
  R(69,225,.39*s.charge,6,s.boost and white or (s.exit>0 and mint or blue))
  for j=1,4 do R(69+j*8-1,225,1,6,ink) end
  local status,col
  if s.mode==3 and s.time<5 then status,col=decimal(s.time).." LEFT",pink
  elseif s.dur>0 then status,col=s.msg,s.cool>0 and pink or white
  elseif s.exit>0 then status,col="EXIT +10",mint
  elseif s.bank>0 then status,col="DRIFT +"..F(s.bank),gold
  elseif s.boost then status,col="NITRO",blue
  elseif s.draft then status,col="DRAFT",mint
  elseif s.mode==2 and s.flash>0 then status,col="+"..decimal(s.gift or 0).." SEC",mint
  elseif s.mode==2 then status,col="SLIDE PINK",pink
  elseif s.mode==3 then status,col=decimal(s.time).." LEFT",timecolor
  else status,col="GATE "..(s.gate//25-1)%4 .."/4",moon end
  chip(120,219,114,col)
  T(129,220,status,col)
  chip(240,219,76,mood)
  if s.mode==1 then
   local c1,c2=pink,blue
   if s.lead==2 or (not s.lead and s.cyan>s.red) then c1,c2=c2,c1 end
   R(249,224,6,9,s.rank==1 and white or c1)
   R(257,224,6,9,s.rank==2 and white or (s.rank==1 and c1 or c2))
   R(265,224,6,9,s.rank==3 and white or c2)
   T(280,220,"P"..s.rank,s.rank==1 and gold or white)
  elseif s.mode==2 then
   T(249,220,"X"..s.chain.." /6",s.chain>0 and gold or moon)
  elseif s.split then
   T(246,220,(s.split<=0 and "-" or "+")..clock(abs(s.split)),s.split<=0 and mint or pink)
  else T(252,220,s.clean and "CLEAN" or "WALL",s.clean and mint or pink) end
 end
 local function podium(s)
  local tour=s.mode==1
  local c=tour and (s.rank==1 and gold or moon) or pink
  R(56,66,208,108,ink)
  R(60,70,200,1,c)
  R(60,169,200,1,purple)
  T(74,78,tour and "ROUND "..s.stage.."  /  P"..s.rank or "STAGE "..s.round.." CLEAR",c)
  T(74,99,"BEST  "..clock(s.fast).." S",white)
  if tour then
   T(74,120,"YOU "..s.cup,gold)
   T(144,120,"R "..s.rc,pink)
   T(196,120,"C "..s.cc,blue)
  else
   T(74,120,"SLIDES "..s.drifts.."   X"..s.chain,blue)
  end
  T(74,147,"NEXT "..circuits[s.stage%6+1],mint)
  R(60,169,200*s.linger/(tour and 3.8 or 2.5),1,mint)
  if tour then
   R(74,138,s.cup*1.8,2,gold)
   R(144,138,s.rc*1.5,2,pink)
   R(196,138,s.cc*1.5,2,blue)
  end
  if tour and s.rank==1 then
   for i=-1,1,2 do
    R(228+i*9-2,83,5,9,gold)
    R(228+i*8-2,90,5,4,gold)
   end
   R(221,81,15,13,gold) R(224,92,9,5,gold)
   R(227,97,3,7,gold) R(222,102,13,3,gold)
   R(221,81,13,2,white) R(223,85,2,6,white)
  end
 end
 local function draw(s)
  if s.mode==4 then
   if plate then P(plate,0,0) else R(0,0,320,240,ink) end
   if s.brief then night.card(s) else road(s) night.hud(s) end
   return
  end
  if not plate then R(0,0,320,240,ink) return end
  P(plate,0,0)
  road(s)
  if s.choose then
   chip(5,3,136,blue)
   T(12,4,s.stage.."/6  "..circuits[s.stage],white)
   chip(146,3,96,gold)
   T(154,4,s.pb and "PB "..clock(s.pb) or "PAR "..clock(s.par),gold)
   chip(247,3,68,pink)
   T(255,4,s.rev and "3 REV" or "3 FWD",pink)
   chip(5,219,145,gold)
   T(13,220,"1 PREV   2 NEXT",gold)
   chip(161,219,154,mint)
   T(170,220,"THROTTLE  /  GO",mint)
  else
   hud(s)
   if s.linger>0 then podium(s) end
  end
 end
 return {new=new,step=step,draw=draw}
end
