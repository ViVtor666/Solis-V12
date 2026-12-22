-- SOLIS 4.3.1 | Read-only instrument pages. No writes to model, radio or SD.
local text,width,ui,bounded,folder=...
folder=folder or "/WIDGETS/Solis3/"
local abs,min,max,floor,sqrt,cos,sin,rad,deg=math.abs,math.min,math.max,math.floor,math.sqrt,math.cos,math.sin,math.rad,math.deg
local fmt,byte=string.format,string.byte
local function round(n) return floor(n+.5) end
local function number(n) return type(n)=="number" and n==n and abs(n)<1e8 end
local rect,mask,tri,rgb=lcd.drawFilledRectangle,lcd.drawBitmapPattern,lcd.drawFilledTriangle,lcd.RGB
local function sensor(name)
  local f=getFieldInfo(name)
  if f and f.id and f.id>0 then return f.id,f.unit end
end
local function resolve(n,t)
  local g,k,h,b,v=n.gps,n.sats,n.alt,n.baro,n.spd
  n.ele=sensor("ele")
  n.gps=sensor("GPS")
  n.sats=sensor("Sats")
  n.spd,n.su=sensor("GSpd")
  n.hdg=sensor("Hdg")
  n.alt,n.au=sensor("GAlt")
  n.baro,n.bu=sensor("Alt")
  if g~=n.gps or k~=n.sats then
    n.pre,n.valid,n.fixTime,n.sat,n.parkFM=nil,false,nil,nil,nil
    n.gAt,n.bAt,n.speed,n.satAt=nil,nil,nil,nil
    if n.active then n.run.breakPath,n.run.gpsGap=true,true end
    if n.pack then n.pack.breakPath=true end
  end
  if v~=n.spd then n.speed,n.speedAt=nil,nil end
  if h~=n.alt then n.gAt=nil end
  if b~=n.baro then n.bAt=nil end
  n.lookup=t+((n.gps and n.sats and n.spd and (n.alt or n.baro)) and 340 or 100)
end
local function init(w)
  local n={seq=0,lookup=0}
  resolve(n,getTime())
  return n
end
local function get(id)
  if not id then return end
  if getSourceValue then
    local v,cur,fresh=getSourceValue(id)
    if cur~=false and fresh~=false then return v end
  else return getValue(id) end
end
local function velocity(v,u)
  if not number(v) or v<0 then return end
  if u then
    if u==(UNIT_MPH or 8) then v=v*1.609344
    elseif u==(UNIT_KTS or 4) then v=v*1.852
    elseif u==(UNIT_METERS_PER_SECOND or 5) then v=v*3.6
    elseif u==(UNIT_FEET_PER_SECOND or 6) then v=v*1.09728
    elseif u~=(UNIT_KMH or 7) then return end
  end
  if v<900 then return v end
end
local function elevation(v,u)
  if not number(v) then return end
  if u and u==(UNIT_FEET or 10) then v=v*.3048
  elseif u and u~=(UNIT_METERS or 9) then return end
  if v>=-1000 and v<30000 then return v end
end
-- North up, local tangent plane for short-range FPV. The reference may
-- be the first late fix. Only a confirmed takeoff fix gets a home marker.
local function project(r,lat,lon)
  local dl=lon-r.lon0
  if dl>180 then dl=dl-360 elseif dl< -180 then dl=dl+360 end
  local x=dl*r.cosLat
  local y=(lat-r.lat0)*111195
  return x,y
end
local LIMIT=48
local function point(r,t,x,y)
  local i=r.tail
  local join=i>0 and not r.breakPath
  if join then
    local dx,dy=x-r.xs[i],y-r.ys[i]
    if t-r.lastpt<r.stride or dx*dx+dy*dy<4 then return end
  end
  -- Keep takeoff and the shape of the entire flight on a fixed memory budget.
  -- A compacted segment is connected only when both parents were connected.
  if i==LIMIT then
    join=join and r.joins[LIMIT]
    for k=2,LIMIT//2 do
      local j=k*2-1
      r.xs[k],r.ys[k],r.joins[k]=r.xs[j],r.ys[j],r.joins[j] and r.joins[j-1]
    end
    r.stride=min(12000,r.stride*2)
    i=LIMIT//2
  end
  i=i+1
  r.tail,r.count,r.lastpt=i,i,t
  r.xs[i],r.ys[i],r.joins[i]=x,y,join
  r.breakPath=false
end
-- GPS and FM are separate CRSF frames. Keep a short, disarmed-only
-- reference. No pilot-lat, assumed takeoff at reconnect or midair rebase.
local function forget(n)
  n.parkFM,n.pre,n.gAt,n.bAt=nil,nil,nil,nil
end
local function parked(n,t)
  return n.parkFM and t-n.parkFM<=150
end
local function readyHome(n,t)
  return parked(n,t) and n.pre and t-n.pre<=150 and n.pLevel==n.parkLevel
end
local function takeoff(n,r,t)
  -- Either GPS or FM can arrive first. Both must precede this ARM.
  if readyHome(n,t) then
    r.homeLat,r.homeLon=n.pLat,n.pLon
    r.lat0,r.lon0,r.cosLat=n.pLat,n.pLon,111195*cos(rad(n.pLat))
    if n.gAt and t-n.gAt<=150 then r.base,r.altID=n.gRef,n.alt
    elseif n.gHeight then r.base,r.altID=n.gHeight,n.alt end
    point(r,t,0,0)
  end
  -- A barometer has its own reference and does not need a horizontal fix.
  -- Require a preflight DISARM, even when Alt is fresh on connection.
  if not r.base and parked(n,t) then
    if n.bAt and t-n.bAt<=150 and n.bLevel==n.parkLevel then
      r.base,r.altID=n.bRef,n.baro
    elseif n.bHeight then r.base,r.altID=n.bHeight,n.baro end
  end
end
local function height(r,t,alt)
  if alt then
    r.height,r.heightAt=alt-r.base,t
    r.maxAlt=max(r.maxAlt or 0,r.height)
  elseif r.heightAt and t-r.heightAt>100 then r.height=nil end
end
local function capture(n,r,t)
  if not r.lat0 then
    r.lat0,r.lon0,r.cosLat=n.lat,n.lon,111195*cos(rad(n.lat))
  end
  local x,y=project(r,n.lat,n.lon)
  local distance=sqrt(x*x+y*y)
  if r.fixTime and t-r.fixTime>160 then r.breakPath=true r.gpsGap=true end
  r.x,r.y,r.lat,r.lon,r.fixTime=x,y,n.lat,n.lon,t
  r.course,r.sats=n.course,n.sat
  if r.homeLat then
    r.dist=distance
    if not r.pack then r.maxDist=max(r.maxDist or 0,distance) end
    r.bearing=distance>=3 and (deg(math.atan(-x,-y))+360)%360 or nil
  end
  r.span=max(r.span or 0,distance)
  point(r,t,x,y)
end
local function fix(n,t)
  local p,s=get(n.gps),get(n.sats)
  -- nil = no fresh observation this poll. false = explicit invalid fix.
  if s~=nil then
    n.sat=(number(s) and s>=0 and s<=99) and floor(s) or nil
    n.satAt=t
    if not n.sat or n.sat<6 then return false end
  elseif n.satAt and t-n.satAt>100 then n.sat=nil end
  if p==nil then return nil end
  if type(p)~="table" then return false end
  local a,b=p.lat,p.lon
  if not number(a) or not number(b) or abs(a)>=89.9 or abs(b)>180 or (a==0 and b==0) then return false end
  if s==nil and (not n.sat or n.sat<6 or not n.satAt or t-n.satAt>50) then return nil end
  -- Quarantine a single syntactically valid but impossible coordinate jump.
  -- Do not connect across a telemetry gap or invent a substitute position.
  local r=n.active and n.run
  if r and r.fixTime and t-r.fixTime<150 then
    local x,y=project(r,a,b)
    local dx,dy=x-r.x,y-r.y
    local lim=160+2*(t-r.fixTime)
    if dx*dx+dy*dy>lim*lim then return false end
  end
  n.lat,n.lon,n.fixTime=a,b,t
  return true
end
local function begin(n,t)
  n.seq=n.seq+1
  n.run={t0=t,seq=n.seq,seconds=0,xs={},ys={},joins={},tail=0,count=0,
         stride=50}
  if n.summary or n.partial then n.map=false end
  n.partial,n.footer,n.stats=nil,nil,nil
  n.rep=nil
  n.summary,n.active,n.finished,n.prepared=false,true,nil,nil
  n.fixTime,n.valid,n.speed,n.speedAt=nil,false,nil,nil
end
local function sampleLQ(r,d,t)
  -- One fresh sample per 100 ms bin. Drop missing bins, never fill them
  -- with stale data or zero. Live alarms still consume the raw link data.
  local bin=(t-r.t0)//10
  if bin~=r.lqBin and d.lq and d.lqFresh~=false and d.lq>0 and d.lq<=100 then
    r.lqBin=bin
    r.lqCount=(r.lqCount or 0)+1
    r.lqSum=(r.lqSum or 0)+d.lq
    r.avgLQ=r.lqSum/r.lqCount
  end
end
local function sample(r,d,t)
  local v=d.v
  if v and d.vFresh and v>=.5 and v<80 then
    if r.vAt and t-r.vAt>150 then r.voltGap,r.skipV=true,true end
    r.vAt=t
    if not r.minV or v<r.minV then r.minV=v end
    if d.cv and (not r.minCV or d.cv<r.minCV) then r.minCV=d.cv end
    if t>=r.nextV then
      if r.vc>=80 then
        for i=1,40 do
          local j=i*2
          r.volt[i]=min(r.volt[j-1],r.volt[j])
          r.cuts[i]=r.cuts[j-1] or r.cuts[j]
        end
        r.vc,r.vs=40,r.vs*2
      end
      r.vc=r.vc+1 r.volt[r.vc]=v r.nextV=t+r.vs
      r.cuts[r.vc],r.skipV=r.skipV,nil
    end
  end
  if d.amps and d.ampsFresh~=false and d.amps>=0 and (not r.peak or d.amps>r.peak) then r.peak=d.amps end
  sampleLQ(r,d,t)
  if d.rxFresh and (not r.minRSSI or d.rxFresh<r.minRSSI) then r.minRSSI=d.rxFresh end
end
-- Pack time is elapsed time from first telemetry to the last observed sample.
-- Keep this independent of the FC arm latch. A loss is never a disarm.
local function capacity(p,x)
  -- A confirmed counter restart (e.g. at re-arm) starts another delta.
  -- Ignore a lone low reading, and don't charge an existing counter to us.
  local old=p.lastMah
  if not old then
    p.lastMah,p.used=x,0
  elseif x>=old then
    p.used,p.lastMah,p.lower=p.used+x-old,x,nil
  elseif x>2 and x>old*.40 then
    p.lower=nil -- rounding jitter or a transient counter correction
  elseif p.lower and x>=p.lower then
    p.used,p.lastMah,p.lower=p.used+x,x,nil
  else
    p.lower=x
  end
end
local function packTick(n,d,t,stalled)
  local p=n.pack
  local empty=d.zeroPack and not n.active and not d.armed
  if d.lost or d.fs or empty or (d.lqFresh==false and not d.fmFresh and not (d.v and d.vFresh)) then
    if p then
      p.skipV=true
      p.missing=p.missing or t
      if empty then p.zeroAt=p.zeroAt or t end
      if n.active then p.gap,p.breakPath,p.armedAt=true,true,nil end
    end
    return
  end
  local mah=d.mahFresh~=false and d.mah
  local volts=d.vFresh and d.v
  local new=not p
  if p and p.recheck and t>p.recheck then p.recheck=nil end
  if p and (p.missing or p.recheck) then
    local dt=t-p.endAt
    local baseM=p.missing and p.lastMah or p.refM
    local baseV=p.missing and p.lastV or p.refV
    local reset=mah and baseM and mah<baseM and (mah<=2 or mah<baseM*.20)
    local rise=volts and baseV and volts>baseV*1.07
    local usb=p.zeroAt and t-p.zeroAt>=50
    -- A short ground dropout is not a fresh pack. On a long in-flight
    -- outage, require a confirmed disarm and evidence of a power cycle.
    if n.active then
      new=d.fmDisarmed and dt>=800 and (reset or (rise and not mah))
    elseif not d.armed and not d.txArmOn then
      local long=p.missing and dt>=800
      local continuing=mah and baseM and baseM>0 and mah>=baseM
      new=usb or (reset and rise) or (long and not continuing)
    end
    if p.missing then
      p.recheck,p.refM,p.refV=t+180,p.lastMah,p.lastV
      p.missing,p.zeroAt=nil,nil
      if not new then p.breakPath,p.gap=true,true end
    end
  end
  if new then
    p={t0=t,endAt=t,seconds=0,armCS=0,arms=0,xs={},ys={},joins={},tail=0,count=0,
       stride=50,volt={},cuts={},vc=0,vs=50,nextV=t,pack=true}
    if n.pack then
      n.run,n.finished,n.active,n.summary,n.stats,n.partial=nil,nil,false,false,nil,nil
      n.map,n.centered,n.footer=false,false,nil
      forget(n)
    end
    n.pack=p
  end
  if stalled then p.breakPath,p.gap,p.skipV=true,true,true end
  if n.active then
    if p.armedAt and not stalled and d.fmFresh then p.armCS=p.armCS+(t-p.armedAt) end
    p.armedAt=d.fmFresh and t or nil
  end
  p.endAt,p.seconds=t,(t-p.t0)//100
  if volts then p.lastV=volts end
  if mah then capacity(p,mah) end
  sample(p,d,t)
end
local function packPosition(p,n,r,t,result,speed)
  -- Navigation uses the current takeoff. Review uses one map projection
  -- across the pack. Insert a path break between launches.
  if result then
    if not p.lat0 and r.homeLat then
      p.homeLat,p.homeLon=r.homeLat,r.homeLon
      p.lat0,p.lon0,p.cosLat=r.lat0,r.lon0,r.cosLat
      point(p,t,0,0)
    end
    capture(n,p,t)
    p.oldFix=false
  elseif p.fixTime and t-p.fixTime>150 then
    p.breakPath,p.gpsGap=true,true
  end
  if r.maxDist then p.maxDist=max(p.maxDist or 0,r.maxDist) end
  if r.maxAlt then p.maxAlt=max(p.maxAlt or 0,r.maxAlt) end
  if speed then p.maxSpeed=max(p.maxSpeed or 0,speed) end
end

local function poll(w,d)
  local n,t=w.nav,d.now
  if n.model and (n.model~=d.modelKey or t<n.tick) then n=init(w) w.nav=n end
  local stalled=n.tick and t-n.tick>200
  n.model,n.tick=d.modelKey,t
  if t>=n.lookup then resolve(n,t) end
  if stalled or d.lost or d.fs or d.test or d.name=="SIM" then
    forget(n)
    n.speed,n.speedAt,n.satAt,n.sat,n.bHeight,n.gHeight=nil,nil,nil,nil,nil,nil
  end
  -- The sign of a transmitter output does not prove the aircraft is armed.
  -- Only an explicit FC disarm can establish the parked switch level.
  local source=w.ids.armOut
  local readable=not source or d.armReadable
  if n.offID~=source then
    n.offID,n.offLevel,n.restOK,n.confirm,n.parkAt=source,nil,false,nil,nil
  end
  if not d.lost then
    n.hadLink=true
    if d.fs then n.hazard=true end
    local parked=d.fmDisarmed and readable and not d.test and not d.thrHigh
        and not (d.txArmOn and d.blocked)
    if parked and n.offLevel==nil then n.offLevel=d.txArmOn end
    if parked and n.offLevel==d.txArmOn then
      if not n.confirm or stalled then n.confirm=t end
      if t-n.confirm>=25 then n.hazard=nil end
      n.parkAt,n.restOK=t,not n.hazard
    else
      -- FM can stop before link statistics when the pack comes out.
      -- A brief quiet tail can preserve a stable confirmation, never grant
      -- one or refresh its timestamp. Any switch change cancels it.
      local quiet=d.fmQuiet and not n.active and not n.hazard
          and not d.test and source and readable and n.offLevel==d.txArmOn
          and n.confirm and n.parkAt and t-n.parkAt<=90
      -- A short gap between two matching disarm samples must not restart
      -- the observation window. Only those fresh samples count toward it.
      if not quiet then n.confirm,n.restOK=nil,false
      elseif n.parkAt-n.confirm<25 then n.restOK=false end
    end
  else
    if not readable or n.offLevel~=d.txArmOn or d.test or
        (not n.prevLost and (stalled or not n.parkAt or t-n.parkAt>90)) then
      n.restOK=false
    end
    if n.hadLink and (n.active or not n.restOK) then n.hazard=true end
    n.confirm=nil
  end
  -- A link transition selects HOME exactly once. Closing a view does
  -- not commit a disarm or release any flight, history or warning state.
  if n.prevLost~=nil and n.prevLost~=d.lost then
    n.map,n.summary,n.partial,n.stats,n.centered=false,false,nil,nil,false
    n.rep,n.footer,n.nav=nil,nil,nil
    n.linkEdge=t
    d.noteUntil,d.helpUntil=nil,nil
  end
  if d.test or d.fs or d.name=="SIM" then
    n.stats=nil
    if n.partial then n.partial,n.map,n.rep,n.centered=nil,false,nil,false end
  end
  if not n.map or d.lost or d.fs or d.test or d.name=="SIM" then n.footer=nil end
  n.prevLost=d.lost
  if d.test or d.name=="SIM" then
    n.sat,n.valid=nil,false
    if n.active then n.run.gap=true n.run.breakPath=true end
    if n.pack then n.pack.armedAt,n.pack.breakPath=nil,true end
    n.fixTime=nil
    return
  end
  packTick(n,d,t,stalled)
  local p=n.pack
  local ready=not d.lost and d.fmFresh and not d.fs
  local start=ready and d.armed and not n.active
  if start then
    begin(n,t)
    p.arms,p.armedAt,p.breakPath=p.arms+1,t,true
    p.recheck=nil
  end
  local r=n.run
  if n.active and (stalled or d.lost or d.fs or (not ready and t-(n.seen or t)>150)) then
    r.gap,r.breakPath=true,true
  end
  if ready and d.armed then n.seen=t end
  if n.active and ready and d.fmDisarmed then
    r.seconds=max(0,(t-r.t0)//100)
    r.endAt=t
    r.oldFix=not r.fixTime or not n.valid or t-r.fixTime>150
    n.summary,n.map,n.active,n.centered=true,false,false,false
    n.finished,n.stats=t,nil
    p.armedAt,p.breakPath=nil,true
    p.oldFix=not p.fixTime or not n.valid or t-p.fixTime>150 or p.fixTime<r.t0
  elseif n.active and not d.lost and not d.fs and d.armed then
    sampleLQ(r,d,t)
    r.seconds=(t-r.t0)//100
  end
  if d.lost or d.fs then
    n.fixTime,n.sat,n.valid=nil,nil,false
    return
  end
  if d.fmDisarmed and not n.active then
    -- The transmitter switch can change before the next FC mode frame.
    -- Keep the old reference briefly without renewing it across that edge.
    if not parked(n,t) or n.parkLevel==d.txArmOn then
      if n.pre and n.pLevel~=d.txArmOn then n.pre,n.gAt=nil,nil end
      if n.bAt and n.bLevel~=d.txArmOn then n.bAt=nil end
      n.parkFM,n.parkLevel=t,d.txArmOn
    end
  elseif not n.active and not d.fmQuiet then
    forget(n)
  end
  if not start and n.check and t-n.check<10 then return end
  n.check=t
  local result
  if n.gps or n.sats then result=fix(n,t) end
  if result==false then
    n.valid,n.pre,n.gAt=false,nil,nil
  elseif result then n.valid=true
  elseif not n.fixTime or t-n.fixTime>100 then n.valid=false end
  -- GPS components need not be fresh in the same poll. A short valid
  -- fix window permits late readings, never a new coordinate or a new Home.
  local speed=n.valid and velocity(get(n.spd),n.su)
  if speed then n.speed,n.speedAt=speed,t
  elseif not n.valid or not n.speedAt or t-n.speedAt>50 then n.speed=nil end
  n.gHeight=n.valid and elevation(get(n.alt),n.au)
  n.bHeight=n.baro and elevation(get(n.baro),n.bu)
  if start then
    takeoff(n,r,t)
    forget(n)
  end
  if n.active then
    if result then
      local h=get(n.hdg)
      n.course=(number(h) and h>=0 and h<=360 and n.speed and n.speed>=5) and h%360 or nil
      capture(n,r,t)
    elseif r.fixTime and t-r.fixTime>150 then
      r.breakPath,r.gpsGap=true,true
    end
    r.speed=n.speed
    if speed then r.maxSpeed=max(r.maxSpeed or 0,speed) end
    if r.base then
      local alt
      if r.altID==n.alt then alt=n.gHeight
      elseif r.altID==n.baro then alt=n.bHeight end
      height(r,t,alt)
    end
    packPosition(p,n,r,t,result,speed)
  elseif (d.fmDisarmed or d.fmQuiet) and (not parked(n,t) or n.parkLevel==d.txArmOn) then
    -- A pending fix cannot be used until a matching disarm is observed.
    if result then
      if n.pLevel~=d.txArmOn then n.gAt=nil end
      n.pre,n.pLat,n.pLon,n.pLevel=t,n.lat,n.lon,d.txArmOn
    end
    if n.gHeight and n.pre and n.pLevel==d.txArmOn then n.gAt,n.gRef=t,n.gHeight end
    if n.bHeight then n.bAt,n.bRef,n.bLevel=t,n.bHeight,d.txArmOn end
  end
end

local digits={[48]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\100\199\245\253\224\148\26\0\0\0\2\173\255\255\255\255\255\255\234\43\0\0\102\255\255\181\75\59\126\248\255\204\0\0\199\255\202\3\0\0\0\102\255\255\43\0\244\255\118\0\0\0\0\18\255\255\88\0\255\255\100\0\0\0\0\0\255\255\100\0\255\255\100\0\0\0\0\0\255\255\100\0\255\255\100\0\0\0\0\0\255\255\100\0\255\255\100\0\0\0\0\0\255\255\100\0\245\255\116\0\0\0\0\16\255\255\89\0\202\255\194\1\0\0\0\97\255\255\46\0\109\255\255\170\72\59\117\244\255\209\1\0\4\181\255\255\255\255\255\255\238\49\0\0\0\3\104\202\246\253\224\152\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[49]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\45\255\255\255\255\100\0\0\0\0\0\0\151\255\255\255\255\100\0\0\0\0\0\14\243\255\152\255\255\100\0\0\0\0\0\107\255\254\34\255\255\100\0\0\0\0\0\213\255\182\0\255\255\100\0\0\0\0\63\255\255\76\0\255\255\100\0\0\0\0\76\136\131\3\0\255\255\100\0\0\0\0\0\0\0\0\0\255\255\100\0\0\0\0\0\0\0\0\0\255\255\100\0\0\0\0\0\0\0\0\0\255\255\100\0\0\0\0\0\0\0\0\0\255\255\100\0\0\0\0\0\0\0\0\0\255\255\100\0\0\0\0\0\0\0\0\0\255\255\100\0\0\0\0\0\0\0\0\0\255\255\100\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[50]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\7\117\207\249\249\210\120\9\0\0\0\11\199\255\255\255\255\255\255\205\14\0\0\134\255\255\151\66\62\138\254\255\146\0\0\223\255\165\0\0\0\0\149\255\232\0\0\249\252\102\0\0\0\0\105\255\254\0\0\0\0\0\0\0\0\0\169\255\233\0\0\0\0\0\0\0\24\149\255\255\154\0\0\0\0\16\111\195\253\255\255\219\20\0\0\0\88\239\255\255\255\249\151\18\0\0\0\65\254\255\252\184\102\20\0\0\0\0\0\187\255\219\37\0\0\0\0\0\0\0\0\242\255\146\52\52\52\52\52\52\52\0\0\255\255\255\255\255\255\255\255\255\255\0\0\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[51]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\168\255\255\255\255\255\255\255\255\100\0\0\168\255\255\255\255\255\255\255\255\100\0\0\34\52\52\52\52\52\103\255\255\100\0\0\0\0\0\0\21\155\254\255\201\40\0\0\0\0\0\110\239\255\219\86\1\0\0\0\0\0\0\255\255\182\50\8\0\0\0\0\0\0\0\255\255\255\255\244\131\2\0\0\0\0\0\255\255\255\255\255\255\127\0\0\0\0\0\0\0\3\46\210\255\231\0\0\171\172\69\0\0\0\0\106\255\254\0\0\233\255\159\0\0\0\0\141\255\232\0\0\152\255\255\151\67\60\131\252\255\148\0\0\18\211\255\255\255\255\255\255\213\18\0\0\0\12\124\211\249\250\213\130\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[52]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\156\255\255\255\255\0\0\0\0\0\0\45\253\255\255\255\255\0\0\0\0\0\0\186\255\246\147\255\255\0\0\0\0\0\73\255\255\125\100\255\255\0\0\0\0\3\213\255\222\8\100\255\255\0\0\0\0\102\255\255\77\0\100\255\255\0\0\0\13\233\255\180\0\0\100\255\255\0\0\0\134\255\249\35\0\0\100\255\255\0\0\0\247\255\137\0\0\0\100\255\255\0\0\0\255\255\255\255\255\255\255\255\255\255\255\0\255\255\255\255\255\255\255\255\255\255\255\0\52\52\52\52\52\52\132\255\255\52\52\0\0\0\0\0\0\0\100\255\255\0\0\0\0\0\0\0\0\0\100\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[53]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\100\255\255\255\255\255\255\255\255\120\0\0\100\255\255\255\255\255\255\255\255\120\0\0\100\255\255\52\52\52\52\52\52\24\0\0\100\255\255\0\0\0\0\0\0\0\0\0\100\255\255\0\9\46\38\2\0\0\0\0\100\255\255\106\243\255\255\225\82\0\0\0\100\255\255\255\255\255\255\255\253\67\0\0\100\255\255\218\45\7\81\244\255\191\0\0\0\0\0\0\0\0\0\134\255\244\0\0\147\148\60\0\0\0\0\105\255\253\0\0\232\255\157\0\0\0\0\166\255\225\0\0\151\255\255\141\62\66\151\255\255\142\0\0\19\216\255\255\255\255\255\255\212\16\0\0\0\14\130\213\250\250\213\131\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[54]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\117\206\245\252\224\151\30\0\0\0\9\198\255\255\255\255\255\255\237\42\0\0\129\255\255\158\68\59\115\247\255\181\0\0\216\255\171\0\0\0\0\130\255\244\0\0\250\255\105\0\21\48\30\2\4\4\0\0\255\255\109\166\255\255\255\211\61\0\0\0\255\255\255\255\255\255\255\255\248\51\0\0\255\255\247\96\12\10\93\247\255\183\0\0\255\255\139\0\0\0\0\138\255\242\0\0\255\255\104\0\0\0\0\104\255\253\0\0\226\255\161\0\0\0\0\161\255\224\0\0\138\255\255\149\66\65\148\255\255\131\0\0\12\203\255\255\255\255\255\255\198\10\0\0\0\9\124\212\250\249\208\117\7\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[55]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\100\0\0\255\255\255\255\255\255\255\255\255\100\0\0\52\52\52\52\52\52\67\255\255\100\0\0\0\0\0\0\0\0\130\255\251\35\0\0\0\0\0\0\0\23\244\255\155\0\0\0\0\0\0\0\0\146\255\250\30\0\0\0\0\0\0\0\31\249\255\149\0\0\0\0\0\0\0\0\160\255\247\25\0\0\0\0\0\0\0\42\253\255\142\0\0\0\0\0\0\0\0\174\255\244\22\0\0\0\0\0\0\0\54\255\255\134\0\0\0\0\0\0\0\0\173\255\242\18\0\0\0\0\0\0\0\0\239\255\145\0\0\0\0\0\0\0\0\0\255\255\103\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[56]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\25\138\213\248\253\231\173\68\0\0\0\49\238\255\255\255\255\255\255\255\131\0\0\200\255\247\129\65\56\95\212\255\255\44\0\253\255\125\0\0\0\0\26\255\255\97\0\237\255\126\0\0\0\0\25\255\255\81\0\130\255\247\128\65\56\93\209\255\223\11\0\1\106\255\255\255\255\255\255\187\29\0\0\25\187\255\255\255\255\255\255\233\83\0\0\179\255\233\78\14\4\43\178\255\249\28\0\248\255\115\0\0\0\0\15\255\255\92\0\248\255\131\0\0\0\0\32\255\255\92\0\187\255\250\132\65\56\97\215\255\253\34\0\39\233\255\255\255\255\255\255\255\117\0\0\0\22\136\211\248\253\230\171\61\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[57]="\12\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\8\120\209\248\250\211\124\10\0\0\0\13\204\255\255\255\255\255\255\205\14\0\0\141\255\255\143\66\64\143\255\255\141\0\0\228\255\155\0\0\0\0\155\255\227\0\0\254\255\103\0\0\0\0\103\255\253\0\0\239\255\156\0\0\0\0\156\255\255\0\0\167\255\255\148\64\62\143\255\255\255\0\0\31\232\255\255\255\255\255\231\255\255\0\0\0\27\159\234\253\226\115\101\255\255\0\0\44\44\18\0\0\0\0\108\255\250\0\0\241\255\138\0\0\0\0\180\255\216\0\0\172\255\249\119\59\69\162\255\255\127\0\0\35\233\255\255\255\255\255\255\197\8\0\0\0\26\146\221\252\246\206\114\7\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[58]="\6\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\86\235\235\88\0\0\235\255\255\235\0\0\235\255\255\235\0\0\87\235\235\88\0\0\0\0\0\0\0\0\0\0\0\0\0\0\85\235\235\85\0\0\235\255\255\235\0\0\235\255\255\235\0\0\85\235\235\85\0\0\0\0\0\0\0\0\0\0\0\0\0",[43]="\11\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\100\255\255\0\0\0\0\0\0\0\0\100\255\255\0\0\0\0\0\0\52\52\132\255\255\52\52\52\0\0\0\255\255\255\255\255\255\255\255\0\0\0\255\255\255\255\255\255\255\255\0\0\0\0\0\100\255\255\0\0\0\0\0\0\0\0\100\255\255\0\0\0\0\0\0\0\0\100\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[45]="\11\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\52\52\52\52\52\52\0\0\0\0\0\255\255\255\255\255\255\0\0\0\0\0\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[46]="\6\0\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\85\235\235\85\0\0\235\255\255\235\0\0\235\255\255\235\0\0\85\235\235\85\0\0\0\0\0\0\0\0\0\0\0\0\0"}
local clockDigits={[48]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\25\118\186\228\250\252\237\202\141\52\0\0\0\0\0\0\0\0\0\0\5\131\248\255\255\255\255\255\255\255\255\255\180\27\0\0\0\0\0\0\0\8\186\255\255\255\255\255\255\255\255\255\255\255\255\231\41\0\0\0\0\0\0\152\255\255\255\255\255\238\198\193\224\255\255\255\255\255\218\9\0\0\0\0\43\254\255\255\255\235\85\3\0\0\0\51\199\255\255\255\255\114\0\0\0\0\140\255\255\255\250\49\0\0\0\0\0\0\10\212\255\255\255\214\0\0\0\0\203\255\255\255\162\0\0\0\0\0\0\0\0\85\255\255\255\255\19\0\0\0\239\255\255\255\95\0\0\0\0\0\0\0\0\22\255\255\255\255\55\0\0\0\254\255\255\255\73\0\0\0\0\0\0\0\0\1\255\255\255\255\70\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\254\255\255\255\74\0\0\0\0\0\0\0\0\2\255\255\255\255\70\0\0\0\240\255\255\255\93\0\0\0\0\0\0\0\0\24\255\255\255\255\56\0\0\0\206\255\255\255\152\0\0\0\0\0\0\0\0\84\255\255\255\255\22\0\0\0\145\255\255\255\244\33\0\0\0\0\0\0\6\206\255\255\255\217\0\0\0\0\51\255\255\255\255\222\67\1\0\0\0\38\185\255\255\255\255\125\0\0\0\0\0\166\255\255\255\255\255\233\196\191\219\255\255\255\255\255\227\13\0\0\0\0\0\13\200\255\255\255\255\255\255\255\255\255\255\255\255\237\49\0\0\0\0\0\0\0\8\144\251\255\255\255\255\255\255\255\255\255\188\35\0\0\0\0\0\0\0\0\0\0\29\122\189\230\250\254\238\202\146\58\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[49]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\186\255\255\255\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\45\255\255\255\255\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\160\255\255\255\255\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\26\250\255\255\255\211\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\134\255\255\255\247\21\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\11\239\255\255\255\151\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\108\255\255\255\254\38\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\3\221\255\255\255\178\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\84\255\255\255\255\61\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\198\255\255\255\201\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\37\204\204\204\204\78\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[50]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\44\138\200\239\252\246\218\164\84\5\0\0\0\0\0\0\0\0\0\0\19\168\255\255\255\255\255\255\255\255\255\222\71\0\0\0\0\0\0\0\0\29\221\255\255\255\255\255\255\255\255\255\255\255\254\100\0\0\0\0\0\0\4\203\255\255\255\255\255\216\192\204\246\255\255\255\255\252\58\0\0\0\0\0\93\255\255\255\255\192\41\0\0\0\10\120\252\255\255\255\195\0\0\0\0\0\184\255\255\255\213\8\0\0\0\0\0\0\119\255\255\255\255\23\0\0\0\0\235\255\255\255\110\0\0\0\0\0\0\0\21\255\255\255\255\63\0\0\0\0\254\255\255\255\75\0\0\0\0\0\0\0\3\255\255\255\255\70\0\0\0\0\60\60\60\60\17\0\0\0\0\0\0\0\45\255\255\255\255\54\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\169\255\255\255\249\12\0\0\0\0\0\0\0\0\0\0\0\0\0\0\18\161\255\255\255\255\171\0\0\0\0\0\0\0\0\0\0\0\0\10\78\158\243\255\255\255\255\243\34\0\0\0\0\0\0\0\0\0\6\87\178\247\255\255\255\255\255\255\244\68\0\0\0\0\0\0\0\0\0\94\226\255\255\255\255\255\255\255\255\197\42\0\0\0\0\0\0\0\0\6\168\255\255\255\255\255\255\255\252\180\72\1\0\0\0\0\0\0\0\0\0\154\255\255\255\255\255\243\170\93\18\0\0\0\0\0\0\0\0\0\0\0\56\255\255\255\255\222\92\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\157\255\255\255\210\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\217\255\255\255\97\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\246\255\255\255\207\188\188\188\188\188\188\188\188\188\188\188\188\53\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[51]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\104\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\104\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\104\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\76\188\188\188\188\188\188\188\188\188\188\188\188\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\43\153\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\3\78\190\255\255\255\255\254\178\29\0\0\0\0\0\0\0\0\0\0\17\114\223\255\255\255\255\243\144\36\0\0\0\0\0\0\0\0\0\0\0\150\245\255\255\255\255\223\114\15\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\84\3\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\253\230\174\83\2\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\199\26\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\215\12\0\0\0\0\0\0\0\0\0\0\0\0\0\0\14\68\188\255\255\255\255\126\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\190\255\255\255\210\0\0\0\0\120\120\120\120\34\0\0\0\0\0\0\0\0\89\255\255\255\246\0\0\0\0\253\255\255\255\81\0\0\0\0\0\0\0\0\73\255\255\255\255\0\0\0\0\229\255\255\255\135\0\0\0\0\0\0\0\0\111\255\255\255\238\0\0\0\0\173\255\255\255\240\32\0\0\0\0\0\0\12\218\255\255\255\190\0\0\0\0\75\255\255\255\255\227\77\2\0\0\0\47\200\255\255\255\255\100\0\0\0\0\0\178\255\255\255\255\255\236\195\193\223\255\255\255\255\255\208\5\0\0\0\0\0\15\200\255\255\255\255\255\255\255\255\255\255\255\255\225\33\0\0\0\0\0\0\0\8\142\250\255\255\255\255\255\255\255\255\255\171\22\0\0\0\0\0\0\0\0\0\0\27\120\186\228\249\252\235\199\137\45\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[52]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\22\238\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\166\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\71\255\255\255\255\229\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\10\222\255\255\255\178\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\136\255\255\255\245\31\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\46\251\255\255\255\114\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\2\200\255\255\255\208\4\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\108\255\255\255\253\53\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\28\242\255\255\255\148\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\175\255\255\255\228\14\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\80\255\255\255\255\84\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\13\227\255\255\255\178\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\145\255\255\255\245\31\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\253\255\255\255\119\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\255\255\255\255\207\188\188\188\188\188\188\207\255\255\255\255\188\188\188\188\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[53]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\16\0\0\0\0\72\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\16\0\0\0\0\72\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\16\0\0\0\0\72\255\255\255\255\188\188\188\188\188\188\188\188\188\188\188\188\12\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\72\255\255\255\255\0\11\120\206\245\253\233\185\103\10\0\0\0\0\0\0\0\72\255\255\255\255\21\213\255\255\255\255\255\255\255\227\65\0\0\0\0\0\0\72\255\255\255\255\255\255\255\255\255\255\255\255\255\255\250\69\0\0\0\0\0\72\255\255\255\255\255\255\254\210\191\219\255\255\255\255\255\234\18\0\0\0\0\72\255\255\255\255\255\219\45\0\0\0\50\206\255\255\255\255\122\0\0\0\0\53\188\188\188\188\187\36\0\0\0\0\0\16\226\255\255\255\200\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\118\255\255\255\240\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\76\255\255\255\255\0\0\0\0\211\212\212\212\61\0\0\0\0\0\0\0\0\79\255\255\255\251\0\0\0\0\239\255\255\255\113\0\0\0\0\0\0\0\0\133\255\255\255\225\0\0\0\0\191\255\255\255\221\13\0\0\0\0\0\0\26\237\255\255\255\169\0\0\0\0\102\255\255\255\255\200\46\0\0\0\1\65\218\255\255\255\255\76\0\0\0\0\6\212\255\255\255\255\255\223\193\195\231\255\255\255\255\255\189\1\0\0\0\0\0\37\229\255\255\255\255\255\255\255\255\255\255\255\255\216\22\0\0\0\0\0\0\0\25\175\255\255\255\255\255\255\255\255\255\255\162\16\0\0\0\0\0\0\0\0\0\0\47\136\197\234\251\251\234\196\133\41\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[54]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\33\123\187\228\248\253\241\214\166\94\11\0\0\0\0\0\0\0\0\0\14\155\253\255\255\255\255\255\255\255\255\255\238\105\0\0\0\0\0\0\0\22\212\255\255\255\255\255\255\255\255\255\255\255\255\255\145\0\0\0\0\0\1\190\255\255\255\255\255\231\197\190\205\244\255\255\255\255\255\79\0\0\0\0\80\255\255\255\255\194\52\0\0\0\0\5\97\247\255\255\255\191\0\0\0\0\172\255\255\255\206\7\0\0\0\0\0\0\0\118\255\255\255\243\0\0\0\0\227\255\255\255\99\0\0\0\0\0\0\0\0\16\56\56\56\56\0\0\0\0\251\255\255\255\73\0\12\100\158\182\184\161\109\26\0\0\0\0\0\0\0\0\255\255\255\255\72\68\230\255\255\255\255\255\255\251\150\12\0\0\0\0\0\0\255\255\255\255\200\250\255\255\255\255\255\255\255\255\255\210\21\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\190\2\0\0\0\0\255\255\255\255\255\245\130\45\7\7\43\129\245\255\255\255\255\86\0\0\0\0\255\255\255\255\247\52\0\0\0\0\0\0\51\247\255\255\255\180\0\0\0\0\255\255\255\255\144\0\0\0\0\0\0\0\0\144\255\255\255\233\0\0\0\0\255\255\255\255\83\0\0\0\0\0\0\0\0\84\255\255\255\254\0\0\0\0\255\255\255\255\76\0\0\0\0\0\0\0\0\76\255\255\255\253\0\0\0\0\241\255\255\255\120\0\0\0\0\0\0\0\0\120\255\255\255\227\0\0\0\0\193\255\255\255\227\19\0\0\0\0\0\0\19\227\255\255\255\168\0\0\0\0\104\255\255\255\255\212\60\0\0\0\0\60\212\255\255\255\255\67\0\0\0\0\6\210\255\255\255\255\255\229\194\194\229\255\255\255\255\255\171\0\0\0\0\0\0\35\227\255\255\255\255\255\255\255\255\255\255\255\255\197\13\0\0\0\0\0\0\0\23\173\255\255\255\255\255\255\255\255\255\250\139\7\0\0\0\0\0\0\0\0\0\0\45\137\199\235\251\249\229\188\120\26\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[55]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\128\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\128\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\128\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\72\0\0\0\0\94\188\188\188\188\188\188\188\188\188\188\188\188\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\40\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\184\255\255\255\237\17\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\76\255\255\255\255\109\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\6\219\255\255\255\215\5\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\118\255\255\255\255\74\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\23\243\255\255\255\186\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\159\255\255\255\253\45\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\53\254\255\255\255\154\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\199\255\255\255\241\23\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\93\255\255\255\255\119\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\12\230\255\255\255\223\7\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\135\255\255\255\255\86\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\34\249\255\255\255\197\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\175\255\255\255\255\55\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\60\255\255\255\255\162\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\169\255\255\255\246\29\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\227\255\255\255\151\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\251\255\255\255\86\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[56]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\39\126\188\227\248\253\244\218\174\105\17\0\0\0\0\0\0\0\0\0\22\170\255\255\255\255\255\255\255\255\255\255\245\124\4\0\0\0\0\0\0\31\226\255\255\255\255\255\255\255\255\255\255\255\255\255\178\4\0\0\0\0\0\189\255\255\255\255\255\237\199\191\206\246\255\255\255\255\255\115\0\0\0\0\34\255\255\255\255\214\64\1\0\0\0\8\100\245\255\255\255\218\0\0\0\0\69\255\255\255\255\42\0\0\0\0\0\0\0\114\255\255\255\253\0\0\0\0\65\255\255\255\255\3\0\0\0\0\0\0\0\76\255\255\255\248\0\0\0\0\24\254\255\255\255\74\0\0\0\0\0\0\0\147\255\255\255\201\0\0\0\0\0\173\255\255\255\244\128\46\11\3\17\63\163\255\255\255\255\82\0\0\0\0\0\20\204\255\255\255\255\255\255\255\255\255\255\255\255\251\115\0\0\0\0\0\0\0\5\139\255\255\255\255\255\255\255\255\255\255\206\35\0\0\0\0\0\0\0\2\104\223\255\255\255\255\255\255\255\255\255\255\245\151\19\0\0\0\0\0\2\171\255\255\255\255\255\223\194\191\211\250\255\255\255\255\223\27\0\0\0\0\102\255\255\255\255\165\33\0\0\0\0\13\114\249\255\255\255\179\0\0\0\0\206\255\255\255\173\0\0\0\0\0\0\0\0\100\255\255\255\255\23\0\0\0\248\255\255\255\83\0\0\0\0\0\0\0\0\10\255\255\255\255\64\0\0\0\255\255\255\255\83\0\0\0\0\0\0\0\0\11\255\255\255\255\71\0\0\0\233\255\255\255\175\0\0\0\0\0\0\0\0\103\255\255\255\255\48\0\0\0\163\255\255\255\255\168\35\0\0\0\0\14\118\250\255\255\255\232\3\0\0\0\44\249\255\255\255\255\255\223\194\191\212\251\255\255\255\255\255\109\0\0\0\0\0\87\250\255\255\255\255\255\255\255\255\255\255\255\255\255\153\1\0\0\0\0\0\0\55\206\255\255\255\255\255\255\255\255\255\255\233\99\0\0\0\0\0\0\0\0\0\0\62\142\198\232\250\252\241\211\160\86\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[57]="\22\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\36\127\192\232\249\251\235\198\136\45\0\0\0\0\0\0\0\0\0\0\19\162\254\255\255\255\255\255\255\255\255\255\173\23\0\0\0\0\0\0\0\31\221\255\255\255\255\255\255\255\255\255\255\255\255\227\35\0\0\0\0\0\6\209\255\255\255\255\255\226\195\194\226\255\255\255\255\255\210\6\0\0\0\0\106\255\255\255\255\187\45\0\0\0\0\45\187\255\255\255\255\103\0\0\0\0\195\255\255\255\199\4\0\0\0\0\0\0\4\199\255\255\255\192\0\0\0\0\243\255\255\255\96\0\0\0\0\0\0\0\0\96\255\255\255\241\0\0\0\0\255\255\255\255\75\0\0\0\0\0\0\0\0\75\255\255\255\255\0\0\0\0\245\255\255\255\114\0\0\0\0\0\0\0\0\115\255\255\255\255\0\0\0\0\203\255\255\255\229\27\0\0\0\0\0\0\27\229\255\255\255\255\0\0\0\0\120\255\255\255\255\233\115\39\6\5\36\111\232\255\255\255\255\255\0\0\0\0\12\220\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\41\229\255\255\255\255\255\255\255\255\255\251\202\255\255\255\255\0\0\0\0\0\0\23\168\254\255\255\255\255\255\255\232\71\72\255\255\255\255\0\0\0\0\0\0\0\0\33\112\162\184\182\159\104\14\0\72\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\80\255\255\255\251\0\0\0\0\231\236\236\236\78\0\0\0\0\0\0\0\0\133\255\255\255\227\0\0\0\0\221\255\255\255\174\0\0\0\0\0\0\0\28\237\255\255\255\172\0\0\0\0\150\255\255\255\255\148\18\0\0\0\1\70\221\255\255\255\255\80\0\0\0\0\34\246\255\255\255\255\251\210\190\198\236\255\255\255\255\255\190\1\0\0\0\0\0\84\251\255\255\255\255\255\255\255\255\255\255\255\255\212\22\0\0\0\0\0\0\0\62\216\255\255\255\255\255\255\255\255\255\252\155\14\0\0\0\0\0\0\0\0\0\3\78\156\210\241\253\248\228\187\124\33\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[58]="\11\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\10\154\241\241\155\11\0\0\0\0\0\156\255\255\255\255\156\0\0\0\0\0\241\255\255\255\255\241\0\0\0\0\0\241\255\255\255\255\241\0\0\0\0\0\156\255\255\255\255\157\0\0\0\0\0\10\154\241\241\155\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\10\154\241\241\155\11\0\0\0\0\0\156\255\255\255\255\156\0\0\0\0\0\241\255\255\255\255\241\0\0\0\0\0\241\255\255\255\255\241\0\0\0\0\0\156\255\255\255\255\157\0\0\0\0\0\10\154\241\241\155\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[43]="\20\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\188\188\188\188\188\255\255\255\255\207\188\188\188\188\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\255\255\255\255\72\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[45]="\20\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\188\188\188\188\188\188\188\188\188\188\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\255\255\255\255\255\255\255\255\255\255\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",[46]="\11\0\28\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\10\154\241\241\155\11\0\0\0\0\0\156\255\255\255\255\156\0\0\0\0\0\241\255\255\255\255\241\0\0\0\0\0\241\255\255\255\255\241\0\0\0\0\0\156\255\255\255\255\157\0\0\0\0\0\10\154\241\241\155\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"}

local function openPage(key,id,w,h)
  local b=Bitmap.open(folder..key..id..".png")
  if b then
    local x,y=Bitmap.getSize(b)
    if x==w and y==h then return b end
  end
end
local function picture(n,id,k,x,y,w,h)
  if n.skin~=id then
    n.skin,n.rep,n.nav=id,nil,nil
    n.repRetry,n.navRetry,n.repTries,n.navTries=nil,nil,nil,nil
  end
  if not n[k] then
    local retry,tries=k.."Retry",k.."Tries"
    local now=getTime()
    if n[k]==nil then n[tries]=0 end
    if n[k]==nil or (n[retry] and now>=n[retry]) then
      local ok,b=pcall(openPage,k,id,w,h)
      n[k]=ok and b or false
      n[tries]=(n[tries] or 0)+1
      n[retry]=not n[k] and n[tries]<3 and now+100*n[tries] or nil
    end
  end
  if n[k] and lcd.drawBitmap then if x then lcd.drawBitmap(n[k],x,y) end return true end
end
local function right(x,y,s,col)
  text(x-width(s,ui),y,s,col,ui)
end
local function timer(sec)
  if sec>=6000 then return fmt("%d:%02d:%02d",sec//3600,sec//60%60,sec%60) end
  return fmt("%02d:%02d",sec//60,sec%60)
end
local function metric(x,y,num,col,form)
  local s=num and (form and fmt(form,num) or tostring(round(num))) or "--"
  if #s>7 then s="--" end
  text(x,y,s,col,digits)
end
local function coordinates(a,b,label,col,muted)
  text(9,200,fmt("%.5f",abs(a))..(a<0 and "S" or "N"),col,ui)
  text(111,200,fmt("%.5f",abs(b))..(b<0 and "W" or "E"),col,ui)
  right(310,200,label,muted)
end
local function armLabel(d,C)
  if d.displayArm==nil then return "ARM --",C.amber end
  return d.displayArm and "ARMED" or "DISARMED",C.accent
end
local function status(d,C,battery,link)
  battery,link=battery or d.batt,link or d.low
  if d.lost then return d.beforeLink and "NO LINK" or "TELEM LOST",d.beforeLink and C.amber or C.red end
  if d.thrHigh then return "THR HIGH",C.red end
  if battery==2 then return "CRITICAL BAT",C.red end
  if link==2 then return "LOW LINK",C.red end
  if battery==1 then return "LOW BAT",C.amber end
  if link==1 then return "LOW LINK",C.amber end
  if d.noRescue then return "NO RESCUE",C.amber end
  if d.blocked then return "ARM BLOCK",C.amber end
end
local labels={"MIN PACK  V","MIN CELL  V","PEAK  A","AVG LQ  %","RSSI  dBm","USED  mAh","RANGE  m","MAX ALT  m","TOP  KM/H"}
-- Replace only the baked LQ caption on 4.1.3 report bitmaps.
local inkLQ={[0]=rgb(0x06121d),[1]=rgb(0x03181f),[2]=rgb(0x16150e),
  [3]=rgb(0x091c33),[5]=rgb(0x160e12),[6]=rgb(0x0b150d),[7]=rgb(0x071a23),
  [8]=rgb(0x151a2f),[9]=rgb(0x200d1a),[11]=rgb(0x17132e),[12]=rgb(0x0e2138),
  [13]=rgb(0x251528)}
local function report(n,d,C)
  local r=n.pack or n.run
  if not picture(n,d.theme,"rep",0,0,320,240) then
    rect(0,0,320,240,C.base)
    text(10,7,"FLIGHT SUMMARY",C.accent,ui)
    for i=0,8 do text(10+i%3*106,78+i//3*40,labels[i+1],C.muted,ui) end
    text(10,224,"PITCH UP / CLOSE",C.accent,ui)
  else
    rect(9,117,82,15,inkLQ[d.theme] or C.panel)
    text(10,119,labels[4],C.muted,ui)
  end
  if n.stats then
    -- Replace labels baked into the report bitmap while the clock is running.
    rect(0,0,132,22,C.head)
    text(10,7,"FLIGHT DATA",C.accent,ui)
    rect(0,217,320,23,C.head)
    text(10,224,"1  HOME",C.accent,ui)
  end
  local clock=timer(r.seconds)
  text(9,#clock<=5 and 23 or 30,clock,C.text,#clock<=5 and clockDigits or digits)
  if #clock<=5 then text(113,38,"PACK",C.accent,ui) end
  local label=bounded(d.name,97)
  local at=310-width(label,ui)
  rect(at-5,5,315-at,19,C.head)
  rect(at-5,5,2,19,C.gold)
  text(at,9,label,C.muted,ui)
  local sub=min(999,r.arms or 0)..(r.arms==1 and " ARM  " or " ARMS  ")..timer((r.armCS or 0)//100)
  text(10,55,sub,C.pale,ui)
  metric(10,93,r.minV,C.text,"%.2f")
  metric(116,93,r.minCV,C.text,"%.2f")
  metric(222,93,r.peak,C.text,"%.1f")
  metric(10,133,r.avgLQ,C.text)
  metric(116,133,r.minRSSI,C.text)
  metric(222,133,r.used,C.text)
  if r.lat then
    metric(10,173,r.maxDist,C.accent)
    metric(116,173,r.maxAlt,C.accent)
    metric(222,173,r.maxSpeed,C.accent,"%.1f")
    coordinates(r.lat,r.lon,"FIX "..timer((r.fixTime-r.t0)//100),C.muted,C.accent)
  else
    -- Without GPS, use the same region for a bounded history of real pack readings.
    rect(0,156,320,59,C.head)
    text(10,161,"PACK  V",C.accent,ui)
    if r.maxAlt then right(310,161,"MAX ALT "..round(r.maxAlt).."m",C.accent)
    else right(310,161,"NO GPS",C.dim) end
    if r.vc>1 then
      local lo,hi=r.volt[1],r.volt[1]
      for j=2,r.vc do lo=min(lo,r.volt[j]) hi=max(hi,r.volt[j]) end
      text(10,179,fmt("%.2f",hi),C.pale,ui)
      text(10,197,fmt("%.2f",lo),C.muted,ui)
      local g=28/max(.05,hi-lo)
      local x,y
      for j=1,r.vc do
        local u=66+round(242*(j-1)/(r.vc-1))
        local v=207-round((r.volt[j]-lo)*g)
        rect(u,v,2,209-v,C.rail)
        if x and not r.cuts[j] then lcd.drawLine(x,y,u,v,SOLID,C.accent) end
        x,y=u,v
      end
    else
      text(10,188,(r.gap or r.voltGap) and "TELEMETRY GAP" or "NO VOLTAGE HISTORY",C.muted,ui)
    end
  end
  local s,c=status(d,C)
  if not s and (r.gap or r.gpsGap) then s,c=r.gap and "LINK GAP" or "GPS GAP",C.amber end
  -- The completed record describes its end, not the freshness of live FM.
  -- Real warnings always take priority, including a lost telemetry link.
  if n.partial then
    text(146,224,"PARTIAL",C.amber,ui)
    right(310,224,"TELEM LOST",C.red)
  elseif n.stats then
    text(145,224,"LIVE",C.accent,ui)
    local a,ink=armLabel(d,C)
    right(310,224,s or a,c or ink)
  else
    right(310,224,s or (d.zeroPack and "PACK OFF" or "PACK LIVE"),c or C.muted)
  end
end
local function arrow(x,y,angle,r,col,outline)
  local a=rad(angle)
  local u,v=sin(a),-cos(a)
  local function shape(l,c)
    tri(round(x+u*l),round(y+v*l),
        round(x-(u+v)*l*.65),round(y+(u-v)*l*.65),
        round(x+(v-u)*l*.65),round(y-(u+v)*l*.65),c)
  end
  shape(r+2,outline)
  shape(r,col)
end
local scales={10,15,20,25,30,40,50,60,75,100,125,150,200,250,300,400,500,600,750}
local function scale(span)
  for i=1,#scales do if span<=scales[i]*2 then return scales[i] end end
  local b=1000
  while span>b*2 do b=b*2 end
  return b
end
local function trail(r,C,live)
  local m=scale(r.span)
  local f=32/m
  local x,y=103+round(r.x*f),110-round(r.y*f)
  local color=live and C.gold or C.muted
  if r.homeLat and r.dist>3 then
    for j=1,15,2 do
      lcd.drawLine(103+round((x-103)*j/16),110+round((y-110)*j/16),
        103+round((x-103)*(j+1)/16),110+round((y-110)*(j+1)/16),SOLID,color)
    end
  end
  local a,b
  local line=lcd.drawLine
  for i=1,r.tail do
    local u,v=103+floor(r.xs[i]*f+.5),110-floor(r.ys[i]*f+.5)
    if r.joins[i] then
      line(a,b+1,u,v+1,SOLID,C.edge)
      line(a,b,u,v,SOLID,C.accent)
    end
    a,b=u,v
  end
  if a and not r.breakPath then line(a,b,x,y,SOLID,C.accent) end
  if r.homeLat then
    -- Anchor the H with a leader when both symbols would occupy the same pixels.
    local hx=103
    if abs(x-103)<17 and abs(y-110)<17 then
      hx=x>=103 and 80 or 126
      line(103,110,hx,110,SOLID,C.gold)
      rect(100,107,7,7,C.gold)
      rect(101,108,5,5,C.black)
    end
    rect(hx-7,103,15,15,C.black)
    rect(hx-6,104,13,13,C.gold)
    text(hx-4,104,"H",C.black,ui)
  end
  if live and r.course then arrow(x,y,r.course,7,C.text,C.black)
  else
    rect(x-4,y-4,9,9,C.black)
    rect(x-2,y-2,5,5,live and C.text or C.amber)
  end
  text(12,165,m<1000 and (m.."m") or ((m//1000).."KM"),C.muted,ui)
end
local function side(y,s,v,col,C,form)
  rect(206,y,110,39,C.panel)
  text(213,y+4,s,C.muted,ui)
  metric(213,y+18,v,col,form)
end
-- GPS only. Escalate immediately. Require 60 ticks of recovery before
-- dropping the colour of a warning that straddles a threshold.
local function level(raw,last,since,t)
  if not last or raw>=last then return raw,nil end
  if not since then return last,t end
  if t-since<60 then return last,since end
  return raw,nil
end
local function navFooter(n,d,C,frozen)
  -- Recalled tracks must not mix live values from another battery into
  -- a flight record. Label the recorded statistics and retain the live warning.
  if frozen then
    local r=n.pack or n.run
    local s,c=status(d,C)
    local v=r.minCV and fmt("%.2fV/c",r.minCV) or r.minV and fmt("%.2fV",r.minV) or "--"
    local q=r.avgLQ and (round(r.avgLQ).."%") or "--"
    rect(0,216,320,1,C.edge)
    rect(0,217,320,23,C.head)
    text(8,223,"MIN "..v,C.text,ui)
    text(104,223,"AVG LQ "..q,C.muted,ui)
    right(311,223,s or (d.zeroPack and "PACK OFF" or "PACK LIVE"),c or C.accent)
    return
  end
  local t=d.now
  local f=n.footer
  if not f or t<f.tick or t-f.tick>90 then
    f={}
    n.footer=f
  end
  f.tick=t
  -- The display has its own short freshness window. It supplies no inputs
  -- to flight state, voice, lights, stored data, or home/fix acquisition.
  local pack=d.v and (d.v>=.5 or d.armed or n.active)
  if d.lost or not pack or not number(d.v) then
    f.vAt,f.volts=nil,nil
  elseif d.vFresh then
    local v=d.cv or d.v
    if not f.volts or v~=f.value or d.cv~=f.cell then
      f.volts=fmt(d.cv and "%.2fV/c" or "%.2fV",v)
      f.value,f.cell=v,d.cv
    end
    f.vAt=t
  elseif not f.vAt or t-f.vAt>75 then
    f.volts=nil
  end
  if d.lost or not d.lq then
    f.lqAt,f.quality=nil,nil
  elseif d.lqFresh~=false then
    if f.quality~=d.lq then
      f.quality=d.lq
      f.label="LQ "..round(d.lq).."%"
    end
    f.lqAt=t
  elseif not f.lqAt or t-f.lqAt>75 then
    f.quality=nil
  end
  local batt=pack and d.batt or 0
  f.batt,f.bSince=level(batt,f.batt,f.bSince,t)
  f.low,f.lSince=level(d.low,f.low,f.lSince,t)
  -- Never let a held battery colour take priority over a new critical link.
  local grade=d.low==2 and batt or f.batt
  local s,c=status(d,C,grade,f.low)
  -- A fixed theme rail and a single opaque pass over the footer. No red
  -- full-width flash, even on a new critical event or a change of severity.
  rect(0,216,320,1,C.edge)
  rect(0,217,320,23,C.head)
  local vc=f.batt==2 and C.red or f.batt==1 and C.amber or C.text
  local qc=f.low==2 and C.red or f.low==1 and C.amber or C.muted
  text(8,223,f.volts or "-- V",vc,ui)
  text(98,223,f.quality and f.label or "LQ --",qc,ui)
  local a,ink=armLabel(d,C)
  right(311,223,s or a,c or ink)
end
local function map(n,d,C)
  -- Includes offline MapKey/ENTER recall, even without the report open.
  local frozen=n.summary or (d.lost and not n.active and n.pack~=nil)
  local r=frozen and (n.pack or n.run) or n.active and n.run or nil
  local p=r or n
  local age=p.fixTime and max(0,((frozen and r.endAt or d.now)-p.fixTime)//100)
  local valid=age and not d.lost and n.valid and d.now-p.fixTime<=150 and not frozen
  local sats=frozen and r.sats or (not frozen and not d.lost and n.sat or nil)
  rect(0,24,320,192,C.base)
  rect(0,0,320,24,C.head)
  rect(0,23,320,1,C.edge)
  arrow(14,11,27,6,C.accent,C.head)
  text(26,6,frozen and "FLIGHT MAP" or "GPS NAV",C.accent,ui)
  text(131,6,"SAT "..(sats or "--"),C.muted,ui)
  right(311,6,r and timer(r.seconds) or "STANDBY",C.text)
  if not picture(n,d.theme,"nav",4,28,198,164) then
    rect(4,28,198,164,C.panel)
    rect(103,47,1,127,C.edge) rect(39,110,128,1,C.edge)
    text(99,31,"N",C.text,ui)
    rect(13,183,33,1,C.muted)
  end
  local ok=valid or (frozen and not r.oldFix)
  if r and r.lat then
    trail(r,C,ok)
    if not ok then text(11,34,"LAST FIX",C.amber,ui)
    elseif not r.homeLat then text(11,34,"NO HOME",C.amber,ui)
    elseif frozen then text(11,34,"FINAL",C.muted,ui) end
  else
    local msg=(frozen and "NO FIX") or (not n.gps and "NO GPS") or
      (not n.sats and "NO SAT SRC") or (not r and readyHome(n,d.now) and "HOME READY")
      or (valid and "GPS READY") or "WAIT FIX"
    rect(45,99,116,23,C.head)
    text(103-width(msg,ui)//2,105,msg,valid and C.accent or C.muted,ui)
    if not r and valid then
      local alt=(n.gAt and d.now-n.gAt<=150) or (n.bAt and d.now-n.bAt<=150)
      local note=not parked(n,d.now) and "CHECK FM" or not alt and not n.speed and "NO ALT/SPD"
          or not alt and "NO ALT" or not n.speed and "NO GSPD" or "ALT + SPD OK"
      rect(45,125,116,19,C.head)
      text(103-width(note,ui)//2,129,note,note=="ALT + SPD OK" and C.accent or C.amber,ui)
    end
  end
  if not r then
    -- Preflight diagnostics use actual samples, not dummy Home metrics.
    side(28,"RSSI  dBm",d.rxFresh,C.text,C)
    local g=valid and n.gAt and d.now-n.gAt<=150 and n.gRef
    local b=n.bAt and d.now-n.bAt<=150 and n.bRef
    side(70,g and "GALT  m" or "ALT  m",g or b,C.text,C)
    side(112,"SPEED KM/H",valid and n.speed,C.text,C,"%.1f")
    side(154,"FIX AGE  s",age,C.gold,C)
  else
    if frozen then
      side(28,"RANGE  m",r.maxDist,C.text,C)
      side(70,"MAX ALT  m",r.maxAlt,C.text,C)
      side(112,"TOP KM/H",r.maxSpeed,C.text,C,"%.1f")
    else
      side(28,"HOME  m",ok and r.dist,C.text,C)
      local ht=not d.lost and r.heightAt and d.now-r.heightAt<=100
          and (ok or r.altID==n.baro) and r.height
      side(70,"REL ALT  m",ht,C.text,C)
      side(112,"SPEED KM/H",ok and r.speed,C.text,C,"%.1f")
    end
    local multi=frozen and (r.arms or 0)>1
    local br=(ok or frozen) and r.bearing
    if (ok or frozen) and r.dist and r.dist<3 then
      -- Near the origin, a tiny GPS error can flip a bearing by 180 degrees.
      side(154,frozen and "LAST DIST m" or "NEAR H  m",r.dist,C.gold,C,"%.1f")
    else
      side(154,(frozen and not ok) and "LAST BRG" or multi and "TO START" or "TO HOME",br and round(br)%360,C.gold,C)
      if br then
        local x=213+12*#tostring(round(br)%360)+2
        rect(x,173,5,5,C.gold) rect(x+1,174,3,3,C.panel)
        if ok then arrow(295,176,br,10,C.gold,C.black) end
      end
    end
  end
  if age then
    local lbl=frozen and ("FIX "..timer((r.fixTime-r.t0)//100)) or valid and "GPS" or (min(99999,age).."s AGO")
    coordinates(p.lat,p.lon,lbl,C.muted,ok and C.accent or C.amber)
  else text(9,200,"NO POSITION",C.dim,ui) end
  navFooter(n,d,C,frozen)
end
-- Resting landscape. Precomputed A8 brushes, no per-frame allocation.
local sparkle35={
  "\5\0\5\0\0\1\2\1\0\1\6\15\6\1\2\15\40\15\2\1\6\15\6\1\0\1\2\1\0",
  "\5\0\5\0\1\2\5\2\1\2\11\31\11\2\5\31\83\31\5\2\11\31\11\2\1\2\5\2\1",
  "\5\0\5\0\1\3\9\3\1\3\17\50\17\3\9\50\129\50\9\3\17\50\17\3\1\3\9\3\1",
  "\5\0\5\0\1\4\13\4\1\4\23\72\23\4\13\72\179\72\13\4\23\72\23\4\1\4\13\4\1",
  "\5\0\5\0\2\6\18\6\2\6\28\95\28\6\18\95\232\95\18\6\28\95\28\6\2\6\18\6\2",
  "\5\0\5\0\2\7\24\7\2\7\34\121\34\7\24\121\255\121\24\7\34\121\34\7\2\7\24\7\2"
}
local caustic35={
  "\15\0\3\0\0\0\1\1\1\2\2\2\2\2\1\1\1\0\0\0\1\2\3\7\15\25\30\25\15\7\3\2\1\0\0\0\1\1\1\2\2\2\2\2\1\1\1\0\0",
  "\15\0\3\0\0\1\1\2\3\4\4\5\4\4\3\2\1\1\0\1\2\4\9\20\36\52\59\52\36\20\9\4\2\1\0\1\1\2\3\4\4\5\4\4\3\2\1\1\0",
  "\15\0\3\0\1\1\2\3\4\5\6\7\6\5\4\3\2\1\1\2\4\9\19\36\59\80\89\80\59\36\19\9\4\2\1\1\2\3\4\5\6\7\6\5\4\3\2\1\1",
  "\15\0\3\0\1\1\2\4\6\7\9\9\9\7\6\4\2\1\1\3\7\15\31\55\84\109\119\109\84\55\31\15\7\3\1\1\2\4\6\7\9\9\9\7\6\4\2\1\1",
  "\15\0\3\0\1\2\3\5\7\9\11\11\11\9\7\5\3\2\1\5\11\23\45\75\110\138\149\138\110\75\45\23\11\5\1\2\3\5\7\9\11\11\11\9\7\5\3\2\1",
  "\15\0\3\0\1\2\4\6\9\11\13\14\13\11\9\6\4\2\1\7\17\34\61\98\136\167\178\167\136\98\61\34\17\7\1\2\4\6\9\11\13\14\13\11\9\6\4\2\1"
}
local iceArc35={
  {5,"\10\0\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\2\1\1\1\0\0\0\2\4\6\6\5\5\6\3\0\0\4\12\26\25\24\14\4\1\0\0\6\25\42\40\12\4\1\0\0\0\6\16\27\13\5\2\0\0\0\0\3\6\7\5\2\1\0\0\0\0"},
  {6,"\14\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\0\1\1\1\2\2\3\2\0\0\1\2\3\3\3\3\4\7\13\13\6\1\0\0\4\9\13\12\11\18\30\27\13\4\1\0\0\0\9\25\52\54\59\42\17\5\2\1\0\0\0\0\13\51\85\85\27\9\3\1\0\0\0\0\0\0\11\32\53\27\11\4\1\0\0\0\0\0\0\0\6\12\13\9\4\1\0\0\0\0\0\0\0\0"},
  {8,"\18\0\11\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\0\0\0\0\0\0\0\0\0\0\1\1\2\3\6\9\7\2\0\0\0\1\1\1\1\1\2\3\4\7\16\23\17\6\2\0\0\0\2\4\5\5\5\5\8\16\33\41\26\9\3\1\0\0\0\0\6\13\20\19\19\32\57\59\31\10\4\2\1\0\0\0\0\0\13\37\79\84\97\74\31\11\5\2\1\0\0\0\0\0\0\0\19\76\128\128\43\15\6\3\1\0\0\0\0\0\0\0\0\0\17\47\80\41\17\6\2\0\0\0\0\0\0\0\0\0\0\0\9\18\20\14\7\2\0\0\0\0\0\0\0\0\0\0\0\0"},
  {10,"\22\0\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\3\5\5\2\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\7\14\17\10\3\1\0\0\0\0\0\0\0\0\0\1\2\3\4\7\16\30\31\16\5\2\1\0\0\0\0\1\1\1\1\1\3\4\7\14\32\51\43\19\6\2\1\0\0\0\0\0\2\5\7\7\6\8\12\25\55\74\50\19\7\3\1\1\0\0\0\0\0\0\8\18\26\26\26\46\87\92\50\18\7\4\2\1\0\0\0\0\0\0\0\0\18\50\106\114\136\106\47\16\7\4\2\1\0\0\0\0\0\0\0\0\0\0\25\101\170\170\59\21\9\4\2\1\0\0\0\0\0\0\0\0\0\0\0\0\22\63\106\54\23\8\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\12\24\27\19\9\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"},
  {11,"\26\0\14\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\2\3\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\3\7\12\11\5\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\7\16\26\21\9\2\1\0\0\0\0\0\0\0\0\0\0\0\0\1\1\3\4\7\15\32\43\30\11\4\1\1\0\0\0\0\0\0\0\0\0\0\0\1\2\4\7\12\27\54\60\34\12\4\2\1\0\0\0\0\0\0\1\1\2\1\1\2\4\6\10\20\48\81\72\33\11\5\2\1\0\0\0\0\0\0\0\0\3\6\9\9\8\10\16\35\79\108\75\30\11\5\3\1\0\0\0\0\0\0\0\0\0\0\10\22\33\33\34\61\117\127\71\26\11\5\3\1\0\0\0\0\0\0\0\0\0\0\0\0\22\62\132\145\175\139\62\22\10\5\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\32\126\212\212\76\27\11\5\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\28\79\133\68\29\11\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\15\29\33\24\11\4\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"},
  {13,"\30\0\16\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\1\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\3\6\8\6\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\7\15\20\13\5\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\3\4\7\15\31\34\19\6\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\2\4\7\13\30\51\46\22\7\3\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\4\6\11\23\51\73\53\22\7\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\3\6\9\17\39\80\92\54\20\8\4\2\1\0\0\0\0\0\0\0\0\0\1\1\2\2\2\2\5\8\14\27\66\113\102\49\17\8\4\2\1\0\0\0\0\0\0\0\0\0\0\0\4\8\11\10\10\13\20\45\102\143\102\41\15\8\4\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\12\27\40\39\41\76\147\162\92\34\14\7\4\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\26\75\159\175\214\172\78\28\13\7\3\1\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\38\152\255\255\92\33\14\7\3\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\33\95\160\82\35\13\4\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\17\35\40\28\14\4\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"}
}
local tern35={
  "\13\0\9\0\0\0\1\1\0\0\0\0\0\1\1\0\0\0\100\94\90\35\1\0\1\35\90\94\100\0\0\35\87\145\210\60\4\60\210\145\87\35\0\0\0\0\5\57\233\91\233\57\5\0\0\0\0\0\0\0\1\100\255\100\1\0\0\0\0\0\0\0\0\1\62\255\62\1\0\0\0\0\0\0\0\0\0\6\24\6\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  "\13\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\10\18\9\0\0\0\9\18\10\4\0\0\152\171\189\161\37\4\37\161\189\171\152\0\0\5\18\38\126\220\91\220\126\38\18\5\0\0\0\0\0\5\134\255\134\5\0\0\0\0\0\0\0\0\1\65\255\65\1\0\0\0\0\0\0\0\0\0\6\24\6\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  "\13\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\1\0\0\0\1\1\0\0\0\0\18\48\88\76\19\4\19\76\88\48\18\0\0\130\138\147\201\189\91\189\201\147\138\130\0\0\1\2\5\25\177\255\177\25\5\2\1\0\0\0\0\0\2\70\255\70\2\0\0\0\0\0\0\0\0\0\6\24\6\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  "\13\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\15\24\10\4\10\24\15\2\0\0\0\64\133\186\202\150\91\150\202\186\133\64\0\0\64\53\44\76\216\255\216\76\44\53\64\0\0\0\0\0\3\80\255\80\3\0\0\0\0\0\0\0\0\0\6\24\6\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  "\13\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\5\4\4\4\5\1\0\0\0\0\1\19\86\133\110\91\110\133\86\19\1\0\0\129\170\149\156\246\255\246\156\149\170\129\0\0\18\9\5\10\96\255\96\10\5\9\18\0\0\0\0\0\0\6\24\6\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  "\13\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\4\2\0\0\0\0\0\0\0\0\9\46\67\91\67\46\9\0\0\0\0\3\56\171\213\255\255\255\213\171\56\3\0\0\149\129\63\45\126\255\126\45\63\129\149\0\0\8\2\0\1\7\24\7\1\0\2\8\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0",
  "\13\0\9\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\4\1\0\0\0\0\0\0\0\0\0\11\40\91\40\11\0\0\0\0\0\0\2\58\170\250\255\250\170\58\2\0\0\0\13\134\176\119\163\255\163\119\176\134\13\0\0\140\52\11\4\10\24\10\4\11\52\140\0\0\2\0\0\0\0\0\0\0\0\0\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
}
-- The page draws the landscape before this function. All coordinates are
-- display coordinates, strictly below y=23 and above the y=213 status line.
local waters35={
 {188,187,rgb(0xc2fff2),rgb(0x3deac2),rgb(0xdbfff9)},
 {166,178,rgb(0xffe873),rgb(0xe4c944),rgb(0xfffaca)},
 {210,188,rgb(0xffedbf),rgb(0xffab55),rgb(0x0e2649)},
 {224,179,rgb(0xffeaff),rgb(0xc9a0ff),rgb(0xe3d4ff)}
}
local stars35={
 {179,36,261,34,184,55,229,34,207,60,272,81,36,81},
 [2]={23,29,57,53,76,74,246,33,297,57,278,69},
 [4]={295,43,207,45,238,48,155,67,293,68,20,87,109,77,149,92,289,96}
}
local lamps35={78,107,242}
local amber35=rgb(0xffb663)
local beacon35=rgb(0xff8bbb)

-- Anchor the pinpricks to the original sky, cities and sunlit snow.
local orbitSky={20,41,81,37,100,67,45,68,74,83,150,81,311,44,204,51,276,74}
local cities={36,190,101,194,156,174,162,167,191,163,189,152,203,150,253,194,289,154,315,165,93,219,122,216,140,195}
local apexSky={45,66,111,41,156,66,38,43,257,36,220,30,178,49,151,54,289,58}
local ridge={225,43,201,62,194,83,167,84,141,101,153,116,212,57}
local cold,blush,ice=rgb(0xc5f1ff),rgb(0xffeddc),rgb(0xe2dcff)
local leaf,cream=rgb(0xd7fa6a),rgb(0xfffbc2)
local wing=rgb(0x15162a)
local function shimmer(pts,t,b,color,strength)
  for i=1,#pts,2 do
    local period=353+i*17
    local v=sin(t%period*6.283185/period+i*1.16)+.35*sin(b*2+i*2.1)
    local level=((1+v)*strength)//1
    if level>0 then mask(sparkle35[level],pts[i]-2,pts[i+1]-2,color) end
  end
end

-- Paired coordinates follow the banks as the stream narrows in the distance.
local brook={172,159,175,163,173,166,164,170,155,174,152,178,146,182,153,186,158,191,164,198}
local motes={51,158,213,132,103,172,248,164,81,134,138,168,284,150,197,183,63,196,228,199,114,131}
local function woodland(t,a,b)
  for i=1,#brook,2 do
    local phase=a*3+i*1.75
    local amp=(2.7+2.2*sin(phase)+1.2*sin(b-i*.84))//1
    if amp>0 then
      local x=brook[i]+(sin(phase+1.1)*4+sin(b*2-i)*(1+i*.31))//1
      mask(caustic35[amp],x-7,brook[i+1]-1,cream)
    end
  end
  -- Each firefly fades fully before returning to the moss.
  for i=1,#motes,2 do
    local period=455+9*i
    local u=(t%period+93*i)%period/period
    local glow=(sin(u*3.141593)*(3.73+1.89*sin(a*2+i)))//1
    if glow>0 then
      local x=motes[i]+(8*sin(a+i*1.87)+u*6)//1
      local y=motes[i+1]+(3*sin(b+i)-u*28)//1
      mask(sparkle35[glow],x-2,y-2,i%4==1 and leaf or cream)
    end
  end
end

-- Shared A8 brushes, with effects anchored to the native 320x240 illustrations.
-- Times are in 10 ms ticks. All animation is absolute, even if frames are skipped.
local coastStars={153,35,205,48,260,36,241,52,283,41,300,63}
local quay={129,163,137,162,148,166,198,151,206,154,242,155,285,151,191,209,205,214}
local mirror={145,169,131,175,154,171,191,155,196,162,243,160,243,165,283,156,294,161,298,169,293,180}
local shades={44,78,78,95,100,112}
local lampGold,lampRed=rgb(0xffdd8d),rgb(0xff8137)
-- The two larger lanterns use feathered lifts that retain the paper ribs.
local warmLight={rgb(0xff6b09),rgb(0xff8614),rgb(0xffa123),rgb(0xffb62c),rgb(0xffc73e),rgb(0xffd85c),rgb(0xffec88)}
local silk="\25\0\25\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\5\7\9\9\9\7\5\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\2\4\6\8\9\10\11\10\9\8\6\4\2\0\0\0\0\0\0\0\0\0\0\2\8\15\22\28\34\38\41\41\41\38\34\28\22\15\8\2\0\0\0\0\0\0\0\2\10\19\28\37\44\51\55\58\59\58\55\51\44\37\28\19\10\2\0\0\0\0\0\1\4\9\14\19\23\27\30\32\33\34\33\32\30\27\23\19\14\9\4\1\0\0\0\0\8\19\31\44\56\66\76\83\88\92\93\92\88\83\76\66\56\44\31\19\8\0\0\0\4\15\28\42\55\68\79\89\97\103\106\107\106\103\97\89\79\68\55\42\28\15\4\0\0\4\10\16\22\29\35\40\44\48\51\52\53\52\51\48\44\40\35\29\22\16\10\4\0\3\13\28\43\58\73\87\100\110\119\125\129\130\129\125\119\110\100\87\73\58\43\28\13\3\5\17\32\48\64\80\94\106\117\126\132\136\137\136\132\126\117\106\94\80\64\48\32\17\5\3\8\15\22\30\37\43\49\53\57\60\62\62\62\60\57\53\49\43\37\30\22\15\8\3\7\20\36\52\69\84\99\112\123\131\138\142\143\142\138\131\123\112\99\84\69\52\36\20\7\6\19\35\51\68\83\98\110\121\130\136\140\142\140\136\130\121\110\98\83\68\51\35\19\6\2\7\14\21\28\35\41\47\52\55\58\60\60\60\58\55\52\47\41\35\28\21\14\7\2\3\13\28\43\58\73\87\100\110\119\125\129\130\129\125\119\110\100\87\73\58\43\28\13\3\0\9\22\36\51\65\79\91\101\109\115\119\120\119\115\109\101\91\79\65\51\36\22\9\0\0\2\7\12\18\24\30\35\39\43\45\47\47\47\45\43\39\35\30\24\18\12\7\2\0\0\0\8\19\31\44\56\66\76\83\88\92\93\92\88\83\76\66\56\44\31\19\8\0\0\0\0\2\10\20\31\42\52\60\67\72\76\77\76\72\67\60\52\42\31\20\10\2\0\0\0\0\0\1\4\8\12\16\20\22\24\26\26\26\24\22\20\16\12\8\4\1\0\0\0\0\0\0\0\2\8\15\22\28\34\38\41\41\41\38\34\28\22\15\8\2\0\0\0\0\0\0\0\0\0\0\4\9\14\18\21\23\24\23\21\18\14\9\4\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\2\3\4\4\4\3\2\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local silkSmall="\13\0\13\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\4\14\21\24\21\14\4\0\0\0\0\0\4\12\20\24\26\24\20\12\4\0\0\0\8\31\56\76\88\93\88\76\56\31\8\0\0\22\51\79\101\115\120\115\101\79\51\22\0\2\14\28\41\52\58\60\58\52\41\28\14\2\7\36\69\99\123\138\143\138\123\99\69\36\7\5\32\64\94\117\132\137\132\117\94\64\32\5\0\10\22\35\44\51\53\51\44\35\22\10\0\0\8\31\56\76\88\93\88\76\56\31\8\0\0\0\10\28\44\55\59\55\44\28\10\0\0\0\0\0\2\6\9\11\9\6\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0"
local function lantern(t,a,b)
  mask(silk,32,66,warmLight[(4.5+2.50*sin(a*2)+.69*sin(b*3))//1])
  mask(silkSmall,72,89,warmLight[(4.5+2.59*sin(a+1)+.63*sin(b*2))//1])
  shimmer(coastStars,t,b,cold,1.62)
  shimmer(quay,t,a,lampGold,2.40)
  -- The glow sits inside the ribbed paper. Start each lamp at a different phase.
  for i=1,#shades,2 do
    local level=(3.35+2.14*sin(a*2+i)+.87*sin(b*2-i*.8))//1
    if level>0 then
      local x,y=shades[i],shades[i+1]
      mask(caustic35[level],x-7,y-1,lampGold)
      mask(sparkle35[level],x-2,y-2,cream)
      if i==1 then
        mask(caustic35[level],x-7,y-5,lampRed)
        mask(caustic35[level],x-7,y+3,lampRed)
      end
    end
  end
  for i=1,#mirror,2 do
    local f=3*a+i*2.1
    local level=(2.72+1.74*sin(f)+1.36*sin(b*2+i))//1
    if level>0 then
      mask(caustic35[level],mirror[i]-7+round(2*sin(f+.7)),mirror[i+1]-1,lampGold)
    end
  end
  -- Reflections on the lower quay.
  mask(caustic35[(2.6+1.5*sin(a*2))//1],190,214,lampGold)
  mask(caustic35[(2.6+1.5*sin(a*2+2))//1],209,212,lampRed)
end

-- Five orientations of a turning petal, including the almost edge-on pass.
local petals={
  "\4\0\3\0\0\0\86\22\0\172\248\87\70\214\72\0",
  "\4\0\3\0\0\0\0\0\25\200\242\120\0\50\16\0",
  "\4\0\3\0\84\165\0\0\0\247\206\0\0\31\182\18",
  "\4\0\3\0\0\64\0\0\0\208\0\0\0\100\0\0",
  "\4\0\3\0\0\46\177\0\0\171\218\0\0\117\0\0"
}
local spray={14,57,89,120,165,95,59,40,103,137,182,61,79,23}
local pink,whitePink=rgb(0xff8dbd),rgb(0xffe5f2)
local function sakura(t,a,b)
  -- Each petal detaches inside the canopy, then drifts downwind over the lake.
  for i=1,#spray do
    local period=802+(i*181)%533
    local u=((t+331*i)%period)/period
    local theta=u*13.5+i*2.31
    local x=spray[i]+round(76*u+10*sin(theta)+4*sin(b+i))
    local y=round(43+156*u+6*sin(theta*1.5)+4*sin(a+i))
    local face=(t//(11+i%7)+i)%5+1
    if u<.08 or u>.94 then face=4 end
    mask(petals[face],x-2,y-1,i%3==0 and pink or whitePink)
  end
  for i=1,8 do
    local f=a*2+i*2.65
    mask(caustic35[(3.50+1.45*sin(f)+.9*sin(b-i))//1],
          241+round(sin(f+.8)*9),177+i*3,cold)
  end
end

local station={38,153,55,152,74,144,88,145,91,164}
local desertSky={36,47,128,56,202,34,270,50,80,69,185,72}
local headlight,tail=rgb(0xffebac),rgb(0xff6036)
-- Two sparks approaching the distant curve from the foreground, then fading
-- into the mesa. The perspective compression is strongest at the far end.
local function highway(t,a,b)
  shimmer(station,t,b,headlight,2.18)
  shimmer(desertSky,t,b,blush,1.12)
  local u=(t+225)%1590
  if u<935 then
    local k=u/935
    local v=(1-k)^3
    local y=154+round(54*v)
    local x=round(222+81*(1-k)-83*v)
    local spread=1+round(v*5)
    local level=math.min(6,1+u//10,1+(935-u)//15,3+round(v*9))
    mask(sparkle35[level],x-spread-2,y-2,tail)
    mask(sparkle35[level],x+spread-2,y-2,tail)
    if v>.18 and level>2 then mask(caustic35[level-2],x-7,y+1,tail) end
  end
  local n=(3.4+1.87*sin(a*2)+1.2*sin(b))//1
  if n>0 then
    mask(sparkle35[n],208,150,headlight)
    mask(sparkle35[n],211,150,headlight)
  end
end

-- Standby only. These native-coordinate A8 accents share the existing brushes.
local voyage
do
  local foam=rgb(0xeaffff)
  local sky={32,52,77,36,63,69,110,37,203,37,269,35,302,86,287,124}
  local rings={36,114,61,106,84,102,121,92,183,76,204,69,251,57,277,52}
  local firs={14,99,22,176,60,156,97,65,107,89,169,191,192,202,213,105,249,40,278,155,302,127}
  local flake="\5\0\5\0\2\22\42\22\2\22\126\184\126\22\42\184\255\184\42\22\126\184\126\22\2\22\42\22\2"
  local windows={36,114,36,152,280,158,300,127,230,199}
  local plum=rgb(0x722c4d)
  local balloon="\7\0\10\0\0\17\119\156\119\17\0\14\152\203\209\200\130\12\104\218\220\213\199\145\66\146\223\228\209\190\119\84\112\210\222\219\209\169\64\22\163\217\200\166\110\12\0\22\162\202\138\14\0\0\0\36\134\32\0\0\0\0\0\45\0\0\0\0\0\34\184\37\0\0"
  function voyage(id,t,a,b)
    if id==11 then
      shimmer(sky,t,b,cold,2.28)
      shimmer(rings,t,a,ice,2.12)
      local pulse=t%270
      if pulse<32 then mask(sparkle35[6-abs(16-pulse)//3],219,64,ice) end
      for i=1,6 do
        local f=a*2+i*2.82
        mask(caustic35[(4.0+1.94*sin(f)+.99*sin(b-i))//1],162+round(8*sin(f+.6)),177+4*i,blush)
      end
      -- Shooting star to the left of the planet. Leave the painted rings clear.
      local u=t%1370-188
      if u>=0 and u<110 then
        local dx=(u*93)//109
        local tail=iceArc35[1+min(5,u//4,(109-u)//5)]
        mask(tail[2],119-dx,43+(dx*11)//26-tail[1],cold)
      end
    elseif id==12 then
      shimmer(firs,t,b,foam,2.4)
      -- A narrow sweep of reflected sunlight crosses the gondola windows.
      local pass=(t+42)%482
      if pass<63 then
        local x=94+pass//4
        if x~=97 and x~=106 then mask(sparkle35[6-abs(pass-31)//6],x-2,89+pass//22,cream) end
      end
      -- Vary depth, speed and drift. Fade at both ends before recycling a flake.
      for i=1,17 do
        local period=1190-313*(i%3)+(i*67)%196
        local u=(t%period+431*i)%period/period
        local v=sin(12*u+i*2.13)
        local n=min(6,1+floor(56*u),floor(56*(1-u)),4+i%3+floor(v))
        if n>0 then
          local x=17+(i*151)%257+round(24*u+8*v+5*sin(b+i))
          mask(n>=5 and i%3==2 and flake or sparkle35[n],x-2,28+round(178*u),foam)
        end
      end
    elseif id==13 then
      -- Warm the fabric from inside the lower envelope, with a quicker pilot flame.
      local heat=4.35+2.52*sin(a*2)+.69*sin(b*3)
      mask(silk,84,76,warmLight[heat//1])
      mask(silkSmall,90,89,warmLight[(4.4+2.38*sin(a*2+.42)+.76*sin(b*6))//1])
      mask(sparkle35[(4.3+1.4*sin(b*8)+.83*sin(a*13))//1],94,100,cream)
      shimmer(windows,t,b,lampGold,2.42)
      local f=t%2971*(6.283185/2971)
      local x,y=141+round(22*sin(f)),72+round(9*sin(f*2+1.2)+2*sin(a))
      mask(balloon,x,y,plum)
      mask(sparkle35[(3.2+1.8*sin(a+1.7))//1],x+3,y+1,lampRed)
      mask(caustic35[(3.5+2.45*sin(b))//1],216,125,cream)
    end
  end
end


local function breathe(d,C)
  if not d.motion then return end
  local t,id=d.phase,d.theme
  local sin,mask=math.sin,lcd.drawBitmapPattern
  local a,b=(t%643)*.009771671,(t%379)*.016578325
  if id>=11 then return voyage(id,t,a,b) end
  if id==7 then return lantern(t,a,b)
  elseif id==8 then return sakura(t,a,b)
  elseif id==9 then return highway(t,a,b) end
  if id==0 then
    shimmer(orbitSky,t,b,cold,2.2)
    shimmer(cities,t,a,amber35,1.95)
    -- Specular glint on a satellite crossing the night side, above the limb.
    local u=(t%1460+540)%1460
    if u<835 then
      local k=u/835
      local x,y=17+(210*k)//1,116-(109*k-26*k*k)//1
      local f=sin(k*3.141593)
      local n=(f*(2.7+3.8*f^8))//1
      if n>0 then mask(sparkle35[n],x-2,y-2,cold) end
      if n>=5 then mask(caustic35[n-3],x-7,y-1,cold) end
    end
    local n=(2.74+1.98*sin(a)+1.2*sin(b))//1
    if n>0 then mask(caustic35[n],257,108,cold) end
    return
  elseif id==5 then
    shimmer(apexSky,t,b,ice,2.23)
    shimmer(ridge,t,a,blush,2.05)
    -- A solitary bird rides a thermal, with short flaps between glides.
    local u=(t%1940+1160)%1940
    local x=(u*337)//1940-8
    if x>=6 and x<=313 then
      local y=114-(u*36)//1940+(sin(a)*2.8+sin(b)*1.1)//1
      local f=t%531
      local beat=f<156 and sin(f*.080554)*sin(f*.020138) or 0
      mask(tern35[(4.0+sin(b)*.49+beat*2.45)//1],x-6,y-4,wing)
    end
    return
  elseif id==6 then
    woodland(t,a,b)
    return
  end
  local p=waters35[id]
  if not p then return end
  local center,water=p[1],p[2]
  -- Stagger crest positions and intensities along the specular column.
  -- Different periods avoid synchronising the near and distant waves.
  for i=1,12 do
    local f=a*(2+i%2)+i*2.41
    local offset=sin(f)*7+sin(b*2-i*1.61)*8+(i%3-1)*6
    local amp=3.6+1.87*sin(f+.47)+1.11*sin(b+i*2.97)
    local row=water+i*2-1
    if row<212 and amp>=1 then
      mask(caustic35[amp//1],center+(offset+.5)//1-7,row-1,i%3==0 and p[4] or p[3])
    end
  end
  local pts=stars35[id]
  if pts then
    -- Point sources are fixed and only their fractional luminance varies.
    for i=1,#pts,2 do
      local f=sin((t%(235+i*13))*6.283185/(235+i*13)+i*1.77)
      local n=(2.62+f*2.44+sin(a*3+i*2.34)*1.14)//1
      if n>0 then mask(sparkle35[n],pts[i]-2,pts[i+1]-2,p[5]) end
    end
  end
  if id==1 then
    for i=1,#lamps35 do
      local x=lamps35[i]
      local glow=3.4+2.4*sin(a*2+i*2.11)
      if glow>=1 then mask(sparkle35[glow//1],x-2,water-7,amber35) end
      mask(caustic35[(2.72+1.66*sin(b*3+i*3.95))//1],
        x+(2.9*sin(a*3+i))//1-7,water+3+i%3*3,amber35)
    end
    -- A 1.15 second, ice-blue meteor crossing an empty part of the sky.
    local u=t%1120-160
    if u>=0 and u<115 then
      local dx=(u*105+57)//114
      local sprite=iceArc35[1+math.min(5,u//4,(114-u)//5)]
      mask(sprite[2],260-dx,34+(dx*11+13)//26-sprite[1],p[5])
    end
  elseif id==2 then
    -- Eclipse: upper-right bead and the lamp on the left headland.
    local i=(3.6+2.1*sin(a)+1.0*sin(b*2))//1
    if i>=1 then
      mask(caustic35[i],178,48,p[5])
    end
    local n=(3+2.48*sin(b-1.3))//1
    if n>0 then mask(sparkle35[n],45,127,p[5]) end
  elseif id==3 then
    -- A small flock glides over the bay. Wing phases have independent periods.
    for i=1,3 do
      local u=(t+1000-i*102)%1690
      local x=(u*339)//1690-9
      if x>=6 and x<=313 then
        local y=118-i%2*10-(u*43)//1690+(sin(b+i)*1.25)//1
        local flap=sin((t%(88+4*i))*6.283185/(88+4*i)+i*2.17)
        local amp=1.9+1.05*sin(a*2+i*1.2)
        mask(tern35[(4+flap*amp)//1],x-6,y-4,p[5])
      end
    end
    local i=(3.5+2.19*sin(b*3+.55))//1
    mask(caustic35[i],121+(sin(a*5)*2)//1,192,p[4])
  else
    local f=sin(a*3-.57)
    if f>-.2 then mask(sparkle35[(1.95+4.7*f)//1],83,67,beacon35) end
    for i=1,6 do
      mask(caustic35[(3+1.93*sin(a*3+i*1.91))//1],
        76+(sin(b*2+i)*5)//1,water+i*4,beacon35)
    end
  end
end

local function paint(w,d,C,event,touch,canRest,action)
  local n=w.nav
  if d.test or d.fs then return false end
  local tap=event and ((EVT_TOUCH_TAP and event==EVT_TOUCH_TAP) or
    (EVT_VIRTUAL_ENTER and event==EVT_VIRTUAL_ENTER) or (EVT_ENTER_BREAK and event==EVT_ENTER_BREAK))
  if canRest and tap and not action and n.linkEdge~=d.now and n.pack and not n.active and not n.map and not n.summary then
    n.summary,n.centered,tap=true,false,false
  end
  local sw=not w.padMapBound and w.options and w.options.MapKey or 0
  if sw~=0 then
    local val
    if SWITCH and getSwitchValue then val=getSwitchValue(sw) else val=getValue(sw) end
    -- Invalid readings are not a release. A held key must not retrigger.
    if type(val)=="boolean" or type(val)=="number" then
      local down=val==true or (type(val)=="number" and val>0)
      if sw==n.key and down and n.down==false then tap=true end
      n.down=down
    else n.down=nil end
  end
  n.key=sw
  -- Rebase held keys across connections and prefer deliberate pad actions.
  if d.beforeLink or n.linkEdge==d.now or action then tap=false end
  if action==1 then
    n.summary,n.map,n.partial,n.stats,n.rep,n.centered=false,false,nil,nil,nil,false
    return false
  elseif action==2 then
    n.map,n.stats,n.partial=true,nil,nil
    if d.lost and n.pack and not n.active then
      n.summary,n.centered=true,false
    elseif n.pack and n.pack.arms==0 then
      n.summary=false
    end
  elseif action==3 and (n.pack or n.run) then
    n.map,n.centered=false,false
    if not n.active then
      n.summary,n.stats,n.partial=true,nil,nil
    elseif n.active then
      -- Viewing live or interrupted samples must never finish the run.
      n.summary,n.stats,n.partial=false,not d.lost,d.lost
    end
  end
  if n.summary or n.partial then
    local e=getValue(n.ele or "ele")
    if number(e) then
      if abs(e)<280 then n.centered=true
      elseif e>700 and n.centered and d.now~=n.finished then
        n.summary,n.map,n.partial,n.rep=false,false,nil,nil
        return false
      end
    end
  end
  if tap and d.now~=n.finished then n.map=not n.map end
  if n.map then map(n,d,C) return true end
  if n.partial or n.stats then report(n,d,C) return true end
  -- Prepare the small north-up grid on the ground, one frame after standby.
  if not canRest and not n.active and not n.summary and d.scene and (n.skin~=d.theme or n.nav==nil) then
    picture(n,d.theme,"nav",nil,nil,198,164)
  end
  if n.summary then report(n,d,C) return true end
  return false
end
local logLink
do
-- Link Check. Reuse two rings, swapping ownership on a confirmed landing.
local L={}
do
  local function ring()
    return {lq={},rssi={},pwr={},loss={},gap={},events={},weak={},carry={}}
  end
  local function advance(r)
    local i=r.head%60+1
    if r.count==60 then
      r.lossCS=r.lossCS-r.loss[i]
      r.lowCS=r.lowCS-r.weak[i]
      r.gapCS=r.gapCS-r.gap[i]
      r.drops=r.drops-r.events[i]
    else r.count=r.count+1 end
    r.head=i
    r.carry[i]=r.down
    r.lq[i],r.rssi[i],r.pwr[i]=nil,nil,nil
    r.loss[i],r.gap[i],r.events[i],r.weak[i]=0,0,0,0
  end
  local function start(r,t)
    r.tick,r.edge,r.head,r.count=t,t+50,0,0
    r.lossCS,r.gapCS,r.drops=0,0,0
    r.down,r.unknown,r.low,r.lowCS=false,false,false,0
    advance(r)
  end
  -- Intervals are charged to the state at their start. A scheduling pause
  -- over 0.5 s has no measured state. Never turn it into a link outage.
  local function elapsed(r,t)
    local a=r.tick
    local stall=t-a>50
    if t-a>=3000 then
      start(r,t-2950)
      a=r.tick
    end
    while a<t do
      local b=t<r.edge and t or r.edge
      local i,dt=r.head,b-a
      if stall or r.unknown then
        r.gap[i],r.gapCS=r.gap[i]+dt,r.gapCS+dt
      elseif r.down then
        r.loss[i],r.lossCS=r.loss[i]+dt,r.lossCS+dt
      elseif r.low then
        r.weak[i],r.lowCS=r.weak[i]+dt,r.lowCS+dt
      end
      if b==r.edge then
        advance(r)
        r.edge=b+50
      end
      a=b
    end
    r.tick=t
  end
  local function sample(r,d,q)
    local i=r.head
    local down=d.lost and (d.stream==0 or (d.lqFresh and d.lq==0)) or false
    if down and not r.down then
      r.events[i],r.drops=r.events[i]+1,r.drops+1
    end
    r.down,r.unknown=down,not down and not q
    r.low=q and (d.low or 0)>0
    local a,p=d.rxFresh,d.pwr
    if d.lost or not a or not (a>=-128 and a<0) then a=nil end
    -- A zero TPWR can also mean a power unsupported by CRSF.
    if d.lost or not d.pwrFresh or not p or not (p>0 and p<=10000) then p=nil end
    r.lastLQ,r.lastRSSI,r.lastPwr=q,a,p
    if q and (not r.lq[i] or q<r.lq[i]) then r.lq[i]=q end
    if a and (not r.rssi[i] or a<r.rssi[i]) then r.rssi[i]=a end
    if p and (not r.pwr[i] or r.pwr[i]<p) then r.pwr[i]=p end
  end
  function L.poll(w,d)
    local h,n,t=w.linkLog,w.nav,d.now
    if d.test or d.name=="SIM" then w.linkLog=nil return end
    if h and (h.model~=d.modelKey or t<h.live.tick) then w.linkLog=nil h=nil end
    local q=not d.lost and d.lqFresh and d.lq
    if not q or not (q>0 and q<=100) then q=nil end
    local flying=n and n.active
    if not h then
      if not q then return end
      h={model=d.modelKey,live=ring(),spare=ring()}
      w.linkLog=h
      start(h.live,t)
    elseif flying and not h.flying then
      h.last=nil
      start(h.live,t)
    end
    elapsed(h.live,t)
    -- Freeze the flight before adding the disarmed sample. Resume LIVE in
    -- the second ring. Disconnection alone cannot end or freeze a flight.
    if h.flying and not flying and n and n.finished and d.fmDisarmed then
      h.last,h.live,h.spare=h.live,h.spare,h.live
      start(h.live,t)
    end
    h.flying=flying
    sample(h.live,d,q)
  end
end

logLink=L.poll
end
return {logLink=logLink,init=init,poll=poll,paint=paint,breathe=breathe,timer=timer,clockDigits=clockDigits,fixDigits=digits,lastArt=13}
