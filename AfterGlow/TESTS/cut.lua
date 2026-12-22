-- From COPY/: texlua ../AfterGlow/TESTS/cut.lua . [existing trajectory directory]
-- Paired profiles: FALL 160 on 1.11 and on 1.12. Each frame is 10 ms.
local base=(arg[1] or ".").."/WIDGETS/GlowFly/"
local physics=assert(loadfile(base.."physics.lua"))()
local city=assert(loadfile(base.."city.lua"))()
local function trial(name,x,y,z,v,t,len)
  local p={classic=false,angle=false,fall=160}
  physics.reset(p,x,y,z,0)
  p.motor=p.hoverRPM
  physics.step(p,.01,p.hover,0,0,0)
  p.vy=v
  local log=arg[2] and assert(io.open(arg[2].."/"..name..".txt","w"))
  local initial,apex,rise,cutV
  for i=0,15+len do
    local input=i<15 and t or 0
    if i==15 then initial,cutV=p.z,p.vz end
    if i>15 and not apex and p.vz<=0 then
      apex,rise=(i-15)/100,p.z-initial
    end
    if log then
      log:write("Q ",table.concat({p.x,p.y,p.z,p.qw,p.qx,p.qy,p.qz,input,p.vx,p.vy,p.vz}," "),"\n")
    end
    if i<15+len then
      local a,b,c=p.x,p.y,p.z
      local hit=physics.integrate(p,.01,input,0,0,0,1,1)
      assert(not hit and p.z>.15 and not city.sweep(a,b,c,p.x,p.y,p.z,false),name.." hit at "..i)
    end
  end
  if log then log:close() end
  assert(apex and rise>0 and p.vz<0,"incomplete turnover")
  print(("%-8s  %.0f%% 150 ms | release %.3f m/s | apex %.2f s | rise %.3f m"):format(name,t*100,cutV,apex,rise))
end
trial("short",0,-183,3.0,0,.65,80)
trial("full",96,-204,3.8,0,1,110)
trial("pass",-4,-130,4.4,15,.65,87)
