-- Run from the package root with texlua TESTS/blade.lua.
local root="COPY/WIDGETS/GlowArc/"
local draws,peak,tones=0,0,0
local seen={}
local function paint() draws=draws+1 end
local function tone(hz,ms)assert(hz>0 and ms>0) tones=tones+1 end
local function bitmap(file)
 local f=assert(io.open(root..file,"rb"))
 assert(f:read(8)=="\137PNG\13\10\26\10")
 f:close()
 seen[file]=true
 return file
end
local api={rect=paint,line=paint,tri=paint,text=paint,blit=paint,
 rgb=function(r,g,b)return (r*256+g)*256+b end,bitmap=bitmap,tone=tone}
local make=assert(loadfile(root.."blade.lua"))()
local game=make(api)
local function stick()return {t=1,r=0,p=0,y=0,a=false,b=false,c=false,C=false}end
local function draw(s)
 draws=0
 game.draw(s)
 assert(draws>100 and draws<=300,draws)
 peak=math.max(peak,draws)
end
local function check(dt)
 local u=stick()
 local function step(s)game.step(s,u,dt)end
 local s=game.new(123)
 assert(s.place==4 and s.map==1 and s.craft==1 and s.mode==1)
 -- Behind a rival and within the slipstream.
 s.ai[1].x=0 s.ai[1].phase=-s.ai[1].z*.071
 step(s)
 assert(s.draft)
 u.r,u.a,u.b=.74,true,true
 local x,v,c=s.x,s.v,s.charge
 step(s)
 assert(s.x>x and s.v>v and s.charge<c and s.skid and s.burn)
 u.b,u.p=false,-1
 v=s.v s.v=4 step(s)
 assert(s.v<4 and not s.burn)
 u=stick() u.C=true s=game.new(123)
 step(s)
 assert(s.wave>0 and s.charge==10 and s.ai[1].shock>0 and s.ai[3].shock>0)
 draw(s)
 -- A mine in the blast radius stays gone after the pulse ends.
 s=game.new(123,2) s.z=7 step(s)
 assert(s.clean>=12)
 u.C=false s.guard=0 s.wave=0 s.z=11.999 s.x=-.62
 local t=s.timer
 step(s)
 assert(math.abs(s.timer-t-dt)<.001 and s.hit<=0)
 s=game.new(123,2) s.z=11.999 s.x=-.62 step(s)
 assert(s.hit>0 and s.timer>.72 and s.hp==100)
 -- Repair, acceleration and combo break.
 s=game.new(123) s.hp=63 s.z=5.999 s.x=.6 step(s)
 assert(s.hp==70 and s.charge==66 and s.turbo>0 and s.streak==1 and s.pads==1)
 s.x=.74 s.z=17.999 step(s)
 assert(s.streak==0 and s.pads==1)
 s.x=1.1 s.hp=8 step(s)
 assert(s.hp==100 and s.spin>0 and s.v<1)
 s=game.new(123,3) s.z=23.999 s.time=4 step(s)
 assert(s.time>9 and s.score>0)
 s.x=1.1 s.hp=8 step(s)
 assert(s.done=="HULL LOST" and s.hp==0)
 s=game.new(123,3) s.time=.002 s.z=23.999 step(s)
 assert(s.done=="TIME UP")
end
for _,dt in ipairs({.01,.03,.05,.075})do check(dt)end
print("PASS Blade controls, slipstream, pulse, mine, penalties, repairs, timer and hull")
-- This controller only supplies stick and button values. It never writes state.
local function pilot(s,u,i)
 local clamp=function(x) return math.max(-1,math.min(1,x)) end
 local t=(s.z+s.v*.2)*6.2831853/s.size
 local k=s.map
 local b=k==1 and .57*math.sin(t*3)+.42*math.sin(t*5) or k==2 and .77*math.sin(t*4)+.39*math.sin(t*9) or .76*math.sin(t*5)-.55*math.sin(t*3)+.21*math.sin(t*11)
 local n=math.floor((s.z-6.04)/12+1)*12+6
 local j=s.mode==2 and n%s.size or n
 local x=((j//12*7+s.map*2+j//48+s.offset)%3-1)*.60
 local tar=x*math.min(1,math.max(0,(11-(n-s.z))/6))
 u.a=math.abs(b)>.74
 u.r=clamp((b*s.v*s.v*.088+ (tar-s.x)*3-.24*s.vx+.24*s.x)/(2.82*(u.a and 1.36 or 1)))
 u.t=1 u.b=s.charge>17 and math.abs(b)<.5 and n-s.z>1
 local pulse=(s.z%24)>9.4 and (s.z%24)<10.1 and (s.mode~=1 or s.map>1 or s.lap>1)
 u.C=pulse and not u.c u.c=pulse
end
local function run(mode,spec,dt)
 local s=game.new(123,mode,spec)
 local u=stick()
 local frames,ghost,trial=0,0,0
 while not s.done and frames*dt<600 do
  frames=frames+1
  pilot(s,u,frames)
  local score,active=s.score,s.breaktime>0
  game.step(s,u,dt)
  assert(s.score>=score and s.charge>=0 and s.charge<=100)
  assert(s.x>=-1 and s.x<=1 and s.hp>=0 and s.hp<=100)
  if mode==2 and s.lap>=2 then
   assert(#s.trace>=s.size and s.cursor<=s.size)
   if s.cursor>0 and s.cursor<s.size and s.ai[1].z>s.z then ghost=ghost+1 end
   if s.times[3] then trial=trial+1 end
  end
  if frames%7==1 or not active and s.breaktime>0 or s.done then draw(s) end
 end
 assert(s.done and s.detail and s.score>0 and s.pads>95)
 if mode==1 then
  assert(s.cleared==3 and s.rank==1 and s.win)
  assert(s.points+s.cup[1]+s.cup[2]+s.cup[3]==60)
 elseif mode==2 then
  assert(s.win and s.cleared==3 and s.gold>=2 and ghost>90 and trial>900)
  assert(s.score==300000-math.floor(s.tot*1000+.5))
 else
  assert(s.cleared>=7 and s.done=="TIME UP")
 end
 local score,z=s.score,s.z
 game.step(s,u,.05)
 assert(s.score==score and s.z==z)
 print("PASS Blade",mode,spec,frames.." frames",s.score,s.done,s.detail)
 return s.score
end
for mode=1,3 do
 for spec=1,3 do
  local score=run(mode,spec,.05)
  if mode==1 and spec==1 then assert(run(mode,spec,.05)==score) end
 end
end
run(1,3,.075)
run(2,1,.03)
local n=0
for _ in pairs(seen)do n=n+1 end
assert(n==18 and tones>0)
print("PASS Blade",n.." assets",peak.." peak draw requests")
