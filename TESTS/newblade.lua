-- REDLINE regression suite. Run from the release root with Lua 5.3 / 5.4.
local root="COPY/WIDGETS/GlowArc/"
local draws,peak,frames=0,0,0
local function paint()draws=draws+1 end
local function text(x,y,msg)
 assert(x>=0 and y>=0 and x<320 and y<=226 and msg~=nil,tostring(msg))
 paint()
end
local function image(path)
 local f=assert(io.open(root..path,"rb"))
 assert(f:read(8)=="\137PNG\13\10\26\10")
 f:close()
 return path
end
local api={rect=paint,line=paint,text=text,bitmap=image,blit=paint,tri=paint,
 rgb=function(r,g,b)return (r*256+g)*256+b end,tone=function()end}
local game=dofile(root.."blade.lua")(api)
local function frame(s)
 draws=0
 game.draw(s)
 assert(draws>20 and draws<550,draws)
 peak=math.max(peak,draws)
 frames=frames+1
end
-- Steer against the observed lane and aim at visible beacons. Driver sends
-- sticks and switches only. Serial and button state stay outside the game.
local function clamp(x)return math.max(-1,math.min(1,x)) end
local function driver(s,u)
 local sin,abs,min,max=math.sin,math.abs,math.min,math.max
 local k,n,op,z=s.map,s.size,s.op,s.z
 local t=(z+s.shift+s.v*.135)*6.2831853/n
 local b=s.sign*s.scale*(k==1 and .57*sin(t*3)+.42*sin(t*5) or k==2 and .77*sin(t*4)+.39*sin(t*9) or .76*sin(t*5)-.55*sin(t*3)+.21*sin(t*11))
 local p=math.floor((z+6)/12)*12+6
 local pad=((p//12*7+k*2+p//48+s.offset)%3-1)*.60
 local target=pad*min(1,max(0,(11-(p-z))/6))
 local d=s.nextGate-z
 local g=s.nextGate//24
 local gate=s.nextGate<s.finish and (op==2 or op==15 or op==12 and g%2==1)
 local wall=s.nextGate<s.finish and (op==5 or op==12 and g%2==0)
 local link=(op==4 or op==13) and s.sync<4
 local meter=op==8 or op==14
 if gate and d<5.9 then target=((g*5+op)%3-1)*.47+(op==2 and .14 or .19)*sin(s.elapsed*1.3+g+.16) end
 if link then target=s.ai[1].x end
 local carve=op==6 and s.sync<6 or abs(b)>.70
 u.a=carve
 local craft=s.craft
 local gain=craft==1 and 2.82 or craft==2 and 2.63 or 3.2
 u.r=clamp((b*s.v*s.v*.088+(target-s.x)*3.55-.22*s.vx+.24*s.x-s.wind)/(gain*(carve and 1.36 or 1)))
 u.p=0 u.t=1
 u.b=not (meter or link or s.jam or op==7) and s.charge>17 and abs(b)<.55 and p-z>1
 if meter then u.b=d<4.6 or d>23.8 end
 local shield=z%24>9.4 and z%24<10.05 and not s.jam and not link and not meter
 local duel=(op==10 or op==3 or op==15) and z<2 and s.wave<=0
 local attack=(wall and d<4.9 and d>3.9) or shield or duel
 u.C=attack and not u.c u.c=attack
end
local function launch(s)
 game.step(s,{next=true},.05)
 assert(not s.brief and not s.result and not s.failed and not s.resultSaved)
 assert(s.score==0 and s.elapsed==0 and s.hp==100 and s.kit and not s.done)
 frame(s)
end
-- Progress limits, kit wrap, idle timeout, failure path, immediate retry.
local s=game.new(77,4,2,1)
assert(s.brief and s.kit==1 and s.score==0 and not s.result)
frame(s)
game.step(s,{A=true},.05)
assert(s.op==1)
s.unlocked=9
game.step(s,{A=true},.05)
assert(s.op==9)
frame(s)
game.step(s,{B=true,C=true},.05)
assert(s.op==1)
for i=1,3 do game.step(s,{C=true},.05) assert(s.kit==i%3+1) end
launch(s)
local neutral={t=0,r=0,p=-1}
for i=1,1200 do game.step(s,neutral,.05) if s.brief then break end end
assert(s.failed and not s.result and not s.done and s.time==0 and s.score==0)
frame(s)
launch(s)
-- A clean crossing without meeting the mission goal must not award a rank.
s=game.new(77,4,1,6)
launch(s)
local u={}
while not s.brief do driver(s,u) u.a=false game.step(s,u,.05) end
assert(s.failed and not s.result and not s.done and s.sync==0 and s.score==0)
frame(s)
game.step(s,{C=true},.05)
assert(s.brief and not s.failed and s.kit==2)
-- Every operation, every combination of craft and kit, multiple frame rates.
-- No changes to simulation state during the drive.
local wins=0
for _,dt in ipairs({.03,.05,.07}) do
 for spec=1,3 do
  for kit=1,3 do
   for op=1,15 do
    local r=game.new(177,4,spec,op,kit)
    assert(r.op==op and r.kit==kit and r.craft==spec and r.brief and r.mode==4)
    r.rankText="RANK S    24780"
    frame(r)
    launch(r)
    local keys={}
    local n=0
    while not r.brief and r.elapsed<135 do
     driver(r,keys)
     game.step(r,keys,dt)
     n=n+1
     if n%25==0 then frame(r) end
    end
    assert(r.result and not r.failed and not r.done,op.." "..spec.." "..kit.." "..dt.." "..tostring(r.reason))
    assert(r.event==3 and r.score>0 and r.score%1==0 and r.medal:match("^[SABC]$"))
    assert(r.z==r.finish and r.hp>0 and r.time>=0)
    if op==12 then assert(r.gates>=4 and r.walls>=3)
    elseif op==13 then assert(r.sync>=4 and r.place==1)
    elseif op==15 then assert(r.gates>=6 and r.place==1) end
    if r.medal=="S" then assert(r.tally==0 and r.combo>=3) end
    wins=wins+1
    frame(r)
    -- Launcher writes the save and unlocks the next race.
    r.resultSaved,r.unlocked=true,math.min(15,op+1)
    if kit==1 then
     game.step(r,{next=true},dt)
     if op<15 then assert(r.brief and r.op==op+1) else assert(not r.brief and r.op==15) end
    elseif kit==2 then
     game.step(r,{A=true},dt)
     assert(not r.brief and r.op==op)
    else
     game.step(r,{C=true},dt)
     assert(r.brief and r.op==op and r.kit==1)
    end
    assert(not r.result and not r.resultSaved and r.score==0)
    frame(r)
   end
  end
 end
end
print("REDLINE: "..wins.."/405 completed, "..frames.." sampled frames, peak "..peak.." draw calls")
