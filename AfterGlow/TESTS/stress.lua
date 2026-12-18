-- Standalone randomized checks with the real map. Call from COPY/.
local C=dofile('WIDGETS/GlowFly/city.lua')
local E=dofile('WIDGETS/GlowFly/physics.lua')
local I=dofile('WIDGETS/GlowFly/impact.lua')
math.randomseed(29456)
local rnd=math.random
local function r() return rnd()*2-1 end
local count,peak,tot,longest,steps,embedded,errs,timeout=0,0,0,0,0,0,0,0
local hist={}
local function report(p)
 print('check',count,p.x,p.y,p.z,p.vx,p.vy,p.vz,p.uz,p.support,p.classic)
end
local inst=0
local function hook() inst=inst+100 end
local function test(N,profile,slow)
 for i=1,N do
  local box=C.solids[rnd(#C.solids)]
  local X,Y,Z=(box[1]+box[4])*.5,(box[2]+box[5])*.5,(box[3]+box[6])*.5
  local x,y,z=X+r()*15,Y+r()*15,Z+r()*10
  if z>.4 then
   local p={classic=rnd()<.5}
   E.reset(p,x,y,z,0)
   if not C.contact(x,y,z,p) then
    local a,b,c=X+r()*.5,Y+r()*.5,math.max(.3,Z+r()*.5)
    local t,n,m,l,box=C.sweep(x,y,z,a,b,c,p.classic)
    if t then
     local hitx,hity,hitz=x+t*(a-x),y+t*(b-y),z+t*(c-z)
     E.integrate(p,.01,.3,r(),r(),r(),6)
     local speed=.5+rnd()*2.5
     p.vx,p.vy,p.vz=(a-x)*speed,(b-y)*speed,(c-z)*speed
     if I.strike(p,hitx,hity,hitz,n,m,l,box) then
      count=count+1
      local h=slow and .027+rnd()*.18 or .05
      for j=1,500 do
       inst=0
       if profile then debug.sethook(hook,'',100) end
       local settled=I.advance(p,h,C)
       if profile then debug.sethook() end
       steps=steps+1
       tot=tot+inst peak=math.max(peak,inst)
       hist[inst]=(hist[inst] or 0)+1
       if p.z<.149 or math.abs(p.qw)>1.0001 or p.x~=p.x or p.y~=p.y or p.z~=p.z then errs=errs+1 break end
       if C.contact(p.x,p.y,p.z,p) then
        embedded=embedded+1 if embedded<=2 then report(p) end break
       end
       if settled then longest=math.max(longest,j) break end
       if j==500 then timeout=timeout+1 if timeout<=2 then report(p) end end
      end
     end
    end
   end
  end
 end
end
test(3500,true,false)
local c=0
for j=0,peak,100 do
 c=c+(hist[j] or 0)
 if c>=steps*.99 then print('avg/p99/peak instructions',tot/steps,j,peak) break end
end
test(20000,false,true)
print('trajectories/steps/longest/embedded/errors/timeout',count,steps,longest,embedded,errs,timeout)
assert(embedded+errs+timeout==0)
