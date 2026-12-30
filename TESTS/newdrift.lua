-- NIGHT SHIFT. Run at the bundle root. No state injection during driving.
local root="COPY/WIDGETS/GlowArc/"
local peak,count,missing=0,0,false
local function drawcall() count=count+1 end
local function integer(n) assert(math.floor(n)==n) end
SMLSIZE=0
Bitmap={
 open=function(path)
  if missing then return nil end
  local f=assert(io.open(path,"rb"))
  local b=f:read(24)
  f:close()
  assert(string.sub(b,1,4)=="\137PNG" and string.sub(b,17,24)=="\0\0\1\64\0\0\0\240",path)
  return path
 end
}
lcd={
 RGB=function() return 0 end,
 drawFilledRectangle=function(x,y,w,h,color)
  integer(x) integer(y) integer(w) integer(h)
  assert(x>=0 and y>=0 and x+w<=320 and y+h<=240 and h>0 and w>0 and color)
  drawcall()
 end,
 drawLineWithClipping=drawcall,
 drawText=function(x,y,s,c)
  integer(x) integer(y)
  assert(x>=0 and x<320 and y>=0 and y<=224 and c and #s>0)
  if y==220 and x==95 then assert(#s<=30,s) end
  drawcall()
 end,
 drawBitmap=function(b,x,y) assert(b and x==0 and y==0) drawcall() end
}
local api=dofile(root.."api.lua")(root,function() end)
local g=dofile(root.."drift.lua")(api)
local function snap(s)
 count=0 g.draw(s)
 assert(count>3 and count<300,count)
 peak=math.max(peak,count)
end
-- Look a few knots ahead, then use only wheel, throttle, drift, boost and pulse.
local abs,cos,min,max,atan,pi=math.abs,math.cos,math.min,math.max,math.atan,math.pi
local function clip(q,a,b) return min(b,max(a,q)) end
local function driver(s)
 local i=(s.i+4)%100*2
 local m=(s.i+5)%100*2
 local x,y=s.path[i+1],s.path[i+2]
 local dx,dy=s.path[m+1]-x,s.path[m+2]-y
 local dist=s.target and s.target-s.prog or 9999
 local off=0
 if dist<9 and (s.kind=="A" or s.kind=="B") then off=s.kind=="A" and -.70 or .70 end
 local turn=(atan(y+off*dx-s.y,x-off*dy-s.x)-s.h+pi)%(2*pi)-pi
 local rate=abs(turn)
 local t,gas=.92,rate<.09 and s.v>49 and s.charge>28
 if s.spec==2 and s.stage~=1 then t=.84 end
 if s.op==2 or s.op==12 then
  gas=false
  t=clip((s.redSpeed+1+(s.red-s.prog-(s.op==2 and 3 or 1))*6)/(s.spec==2 and 97 or 87),.25,1)
 elseif s.kind=="L" and dist<7 then
  t,gas=.58,false
 elseif s.kind=="H" and dist<7 or s.kind=="E" and dist<5 then
  t,gas=1,true
 elseif s.kind=="E" or s.kind=="P" then gas=false end
 local shield=s.kind=="P" and dist<6 and s.pulse<=0
 if s.job.hp>0 and rate>.23 and s.guard<.1 and s.charge>54 then shield=true end
 return {t=t,p=0,r=math.floor(1024*clip(turn*1.35,-1,1)+.5)/1024,a=rate>.31 and s.v>55 and not(s.kind=="E" and dist<4),b=gas,C=shield}
end
local function race(s,dt,behavior)
 assert(s.mode==4 and s.brief and not s.done)
 snap(s)
 g.step(s,{next=true},dt)
 assert(not (s.failed or s.result or s.brief or s.resultSaved))
 local prev=false
 for frame=1,5000 do
  local u=behavior(s)
  local held=u.C
  u.C=held and not prev
  prev=held
  g.step(s,u,dt)
  if frame%17==1 then snap(s) end
  assert(s.charge>=0 and s.charge<=100 and not s.done)
  if s.brief then
   snap(s)
   if s.result then
    assert(s.score>0 and s.score%1==0 and s.laps==s.total and not s.failed and not s.resultSaved)
    assert(s.medal and string.find("SABC",s.medal,1,true))
    assert(s.job.need==0 or s.goalmet)
   else
    assert(s.failed and not s.resultSaved and not s.medal and s.score==0)
   end
   return
  end
 end
 error("race failed to terminate")
end
-- Contract navigation, selection wrapping, kit persistence and missing plate.
local s=g.new(8,4,2,1)
g.step(s,{A=true},.05)
assert(s.op==1 and s.brief and s.score==0 and s.kit==1)
for i=1,3 do
 g.step(s,{C=true},.05)
 assert(s.kit==i%3+1 and s.spec==2)
end
s.unlocked=7
g.step(s,{A=true},.05)
assert(s.op==7 and s.rev)
g.step(s,{B=true},.05)
assert(s.op==1 and not s.rev)
missing=true
s=g.new(0,4,1,3)
snap(s)
assert(s.err and s.brief and not s.done)
g.step(s,{next=true},.05)
assert(s.brief and s.err)
missing=false
race(s,.05,driver)
assert(s.result)
-- Negative controls. A fast finish alone cannot pass a quota or a speed test.
local function straight(x) return {t=1,r=0,p=0} end
local function still(x) return {t=0,r=0,p=0} end
local function lazy(x)
 local u=driver(x)
 u.t,u.C,u.b=(x.op==5 and .60 or 1),false,false
 return u
end
for _,case in ipairs({{1,still,"TIME UP"},{4,straight,"CARGO LOST"},
 {5,lazy,"OUTRUN"},{6,lazy,"MISSED QUOTA"},{8,lazy,"MISSED QUOTA"}}) do
 s=g.new(0,4,1,case[1])
 race(s,.05,case[2])
 assert(s.failed and s.why==case[3],case[1].." "..tostring(s.why))
 race(s,.05,driver)
 assert(s.result)
end
local function held(x)
 return {t=1,r=0,p=0,C=true}
end
s=g.new(0,4,1,4,2)
race(s,.05,held)
assert(s.blocks==1 and s.hits==5 and s.why=="CARGO LOST")
-- Clear every job from the menu with each chassis, at three update intervals.
-- Only the outer launcher can unlock/select jobs and write awards.
local completed=0
for _,dt in ipairs({.03,.05,.07}) do
 for kit=1,3 do
 for spec=1,3 do

  local won=0
  s=g.new(71,4,spec,1,kit)
  s.rankText="NEW"
  for n=1,15 do
   assert(s.op==n and s.spec==spec and s.kit==kit and s.unlocked==n)
   race(s,dt,driver)
   assert(s.result,string.format("op=%d spec=%d kit=%d dt=%.2f %s",n,spec,kit,dt,tostring(s.why)))
   completed=completed+1 won=won+s.score
   s.resultSaved,s.session,s.unlocked=true,spec==3,min(15,n+1)
   snap(s)
   if n<15 then
    g.step(s,{next=true},dt)
    assert(s.brief and s.score==0 and not s.result and not s.resultSaved and not s.medal)
    s.rankText="NEW"
   else
    s.rankText="RANK "..s.medal.."    "..s.score
    g.step(s,{C=true},dt)
    assert(s.brief and s.op==15 and not s.result and not s.resultSaved and s.rankText)
    snap(s)
   end
  end
  print("PASS NIGHT SHIFT",dt,spec,kit,won)
 end
end
end
print("Campaign wins",completed,"peak draw calls",peak)
