-- Meridian / a closed ribbon through the harbour. Waypoints are suggestions.
-- {east, north, height, opening ID or 0, direction, pilot cue}
local path={
 {0,-10,2.6,1,1,"LINE"},
 {2,5,2.5,2,1,"GATE"},
 {0,19,12,0,0,"CLIMB"},{0,29,8.05,6,-1,"DIVE"},
 {2,40,3.3,0,0,"EXIT"},{-4,48,3,5,-1,"LEFT"},
 {-57,53,3,17,-1,"TWIN A"},
 {-68,56,3,0,0,"ORBIT"},{-66,66,3,0,0,"ORBIT"},
 {-57,69,3,28,1,"ORBIT"},
 {-47,66,3,0,0,"HOOK"},{-44,55,3,0,0,"HOOK"},{-48,46,3,0,0,"HOOK"},
 {-57,44,3,18,-1,"TWIN B"},
 {-65,20,3,19,-1,"WEAVE"},{-55,-4,3,20,-1,"WEAVE"},{-68,-29,3,21,-1,"WEAVE"},
 {-78,-53,3,0,0,"BANK"},{-93,-68,3,0,0,"BANK"},{-106,-67,3,0,0,"BANK"},{-112,-61,3,0,0,"BANK"},
 {-112,-51,3,7,1,"RUSH"},{-112,-28,3,8,1,"RUSH"},{-112,-4,3,9,1,"RUSH"},
 {-112,20,3,10,1,"RUSH"},{-112,44,3,11,1,"RUSH"},{-112,68,3,12,1,"RUSH"},
 {-110,79,4,0,0,"RIGHT"},{-98,84,4,0,0,"RIGHT"},
 {-57,84,4,22,1,"NORTH"},{0,81,4,23,1,"NORTH"},{57,84,4,24,1,"NORTH"},
 {98,81,4,0,0,"RIGHT"},{110,71,3.5,0,0,"RIGHT"},
 {112,52,3,15,-1,"SPIRE"},{112,6,3.5,14,-1,"BRIDGE"},{112,-36,3,13,-1,"EXIT"},
 {110,-48,4,0,0,"HAIRPIN"},{100,-54,4,0,0,"HAIRPIN"},{76,-54,5,0,0,"HAIRPIN"},{63,-45,7,0,0,"CLIMB"},
 {62,-9,14.5,26,1,"HIGH"},{62,0,10,0,0,"SPLIT S"},{62,-9,3.5,25,-1,"LOW"},
 {62,-27,3.5,0,0,"BANK"},{52,-42,3.5,0,0,"BANK"},
 {30,-43,3.5,27,-1,"HOME"},
 {15,-39,3,0,0,"LEFT"},{4,-38,3,0,0,"LINE"},{0,-34,3,0,0,"LINE"}
}
local race={path=path}
local total=0
local lookup={}
for i,a in ipairs(path) do
  if a[4]>0 then
    total=total+1
    lookup[a[4]]=i
    a[7]=total
  end
  local b=path[i==1 and #path or i-1]
  a[8],a[9]=a[1]-b[1],a[2]-b[2]
end
race.total=total
local function target(w,i)
  w.to=i
  while path[i][4]==0 do i=i%#path+1 end
  w.cp=i
end
local function clock(t)
  t=math.floor(t+.5)
  return string.format("%d:%02d.%02d",t//6000,t//100%60,t%100)
end
race.clock=clock
function race.reset(w)
  w.racing=false
  w.start,w.lap,w.notice,w.noticeEnd,w.lastTime=0,0,nil,0,nil
  w.records=w.records or {{},{}}
  w.best=w.records[w.p.classic and 2 or 1]
  w.splits=w.splits or {}
  w.to,w.cp=nil,nil
  if not w.free and w.pad==1 then target(w,1) end
end
-- The two opening planes on the west side are close. Require a clockwise
-- pass on the far side of the pylon before the second door will count.
function race.move(w,x,y,z,p,g,f,dir,time,dt)
  if w.free then return end
  if not w.racing then
    if g~=1 or dir~=1 then return end
  else
    local a=path[w.to]
    if w.to~=w.cp then
      local dx,dy=p.x-a[1],p.y-a[2]
      local d=dx*dx+dy*dy
      local near=d<30 or dx*a[8]+dy*a[9]>0 and d<225
      -- Retain vertical cues until the pilot has climbed or inverted.
      if w.to==43 then near=p.z<10 or (p.uz<-.45 and p.fz<-.45)
      elseif w.to==3 then near=(near and p.z>8.8) or p.y>23 end
      if near then
        w.to=w.to%#path+1
      end
    end
    local b=path[w.cp]
    if b[4]==28 and x< -57 and p.x>=-57 then
      f=(-57-x)/(p.x-x)
      local north=y+(p.y-y)*f
      if north>61.15 and north<=76 and z+(p.z-z)*f<=17 then g,dir=28,1 end
    end
    if g~=b[4] then return end
    if dir~=b[5] then
      w.notice,w.noticeEnd,w.alert="WRONG WAY",time+115,true
      return
    end
  end
  local cross=time+dt*f
  local best=w.best
  local elapsed=cross-w.start
  w.alert,w.notice=false,nil
  if g==1 then
    if w.racing then
      w.lastTime=elapsed
      local pb=not best.time or elapsed<best.time
      if pb then
        best.time,best.label=elapsed,clock(elapsed)
        for i=2,total do best[i]=w.splits[i] end
      end
      w.notice=(pb and "PB  " or "LAP  ")..clock(elapsed)
      w.noticeEnd=cross+300
    else w.racing=true end
    w.start,w.lap=cross,w.lap+1
  else
    local n=path[w.cp][7]
    w.splits[n]=elapsed
    if best[n] then
      local d=elapsed-best[n]
      w.notice=string.format("%+.2f s",d*.01)
      w.alert=d>0
      w.noticeEnd=cross+140
    end
  end
  target(w,lookup[g]%#path+1)
end
return race
