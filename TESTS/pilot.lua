-- Stick-only replay, no access to auto-aim or state mutation.
local abs,atan,min,max=math.abs,math.atan,math.min,math.max
local function clip(x)return min(1,max(-1,x))end
local extend=0
return function(s,u,i)
 if i==1 or s.brief then extend=0 end
 u.A=s.brief and not s.result and i>4 u.B=false u.C=s.incoming>0 and s.flare<=0
 u.b=true u.a=false u.level=false u.y=0
 u.p=0 u.r=0 u.slow=false u.fast=false
 if s.brief then return end
 if s.canyon then
  -- Follow centre line with a 0.65-second look ahead.
  local function path(y)return (s.op==6 and 1 or 1.2)*(310*(1-math.cos(y*.00123))+175*math.sin(y*.00215)) end
  local dy=s.v*.65
  local desired=atan(path(s.y+dy)-s.x,dy)
  local heading=atan(s.fx,s.fy)
  u.r=clip((desired-heading)*2.65)
  u.p=clip((s.fz+(s.z-143)*.004)*2.7)
  u.fast=true
  return
 end
 local e=s.target
 if s.mode==3 then e=s.gates[1] end
 if e and s.next<=0 and s.cameo<=0 then
  local x,y=e.right/e.d,e.up/e.d
  local near=e.d<744
  u.slow=near and e.aim<.79 and s.v>135
  u.fast=e.d>1920 and e.aim>.92
  if s.mode==3 then u.slow=false end
  if e.front<0 or e.aim<.77 then
   u.r=clip(atan(x,y)*1.07)
   u.p=-clip(1.58*y+.56)
   if e.front<0 then u.p=-1 end
  elseif s.mode==3 or e.aim<.96 then
   local tilt=atan(x,y)
   if abs(tilt)>1.64 then tilt=atan(-x,-y) end
   u.r=clip(tilt*1.27)
   u.p=-clip(3.4*y)
  else
   u.r=clip(atan(s.rz,s.uz)*.94)
   u.p=-clip(2.83*y)
  end
  u.a=e.aim>.971 and near
 else u.level=true end
 if s.z<92+max(0,-s.fz)*s.v*1.10 or (s.z<194 and s.uz<0) then
  if s.uz<.7 then u.level=true else u.p=-1 u.r=clip(s.rz) u.slow=false end
 end
 if s.op==11 and s.z>393 and s.fz>-.08 and s.uz>.81 then u.p=.51 end
 if e and e.ground and (e.d<475 and e.aim<.83 or e.d<220) then extend=max(extend,i+62) end
 if i<extend then u.level=true u.fast=true u.slow=false u.a=false u.b=false end
end
