-- AfterGlow 1.12 | Air and Angle flight. SI units. Body axes = right, forward, up.
-- Reduced-order quad model: 5-inch freestyle or micro ducted whoop.
-- Both modes keep manual throttle and free drift.
local sqrt, abs, sin, cos = math.sqrt, math.abs, math.sin, math.cos
local rad = 0.017453292519943295
local G, idle = 9.81, 0.09
-- Approximate loaded motor speed vs. commanded throttle. Static thrust
-- is proportional to speed squared. Calibrate to the requested hover.
local span=1-idle
local function rpm(t,curve)
  return idle + span*t*(1 + curve*(1-t))
end
-- Tuning is constant for the whole flight. No state is shared by craft.
-- Shared stick rates preserve muscle memory. Each tune has its own
-- normalized thrust and drag per unit mass, rate and motor time constants.
-- The smaller ducted craft spools quickly but bleeds more speed coasting.
local function tune(hover,curve,x,y,z,up,down,base,rotor,forward,side,axial,wind,
                    extra,slow,corner)
  local r=rpm(hover,curve)
  local k=G/(r*r)
  return {trim=hover,curve=curve,hover=r,thrust=k,x=x,y=y,z=z,up=up,down=down,
          base=base,rotor=rotor,forward=forward,side=side,axial=axial,wind=wind,
          excess=.01*(1+extra),knee=.2*(1-r),slow=slow*.01,invCorner2=1/(corner*corner),
          start=r+.035,burst=.042/(1-r),
          cX=.01/(x+.005),cY=.01/(y+.005),cZ=.01/(z+.005),
          cUp=.01/(up+.005),cDown=.01/(down+.005)}
end
-- Last three values: full-scale excess thrust gain, added low-speed
-- horizontal damping (1/s), speed where that damping halves (m/s).
local whoop=tune(.32,.50,.011,.010,.018,.0135,.0135,.26,.67,.033,.029,.053,.24,
                 .33,1.40,2.8)
local sport=tune(.24,.26,.017,.014,.026,.015,.015,.075,.31,.009,.010,.024,.09,
                 .29,1.16,3.2)

-- Betaflight Actual curve shape, center/max in degrees/s, 0.30 expo.
local function rate(s, center, travel)
  if s==0 then return 0 end
  local s2 = s*s
  return s*(center + travel*abs(s)*(0.70 + 0.30*s2*s2))
end
local rpC = 140*rad
local yC, yT = 120*rad, (540-120)*rad

local function reset(p,x,y,z,heading)
  local half = -0.5*(heading or 0)
  local c,s = cos(half),sin(half)
  local a,b = 1-2*s*s, 2*c*s
  p.x,p.y,p.z = x,y,z
  p.vx,p.vy,p.vz = 0.0,0.0,0.0
  p.qw,p.qx,p.qy,p.qz = c,0.0,0.0,s
  p.rx,p.ry,p.rz = a,b,0.0
  p.fx,p.fy,p.fz = -b,a,0.0
  p.ux,p.uy,p.uz = 0.0,0.0,1.0
  p.wx,p.wy,p.wz = 0.0,0.0,0.0
  local cfg=p.classic and whoop or sport
  p.shock=nil
  p.boostCmd,p.boostGap=nil,0
  p.motor,p.hover,p.hoverRPM = idle,cfg.trim,cfg.hover
end

-- ANGLE uses world-up expressed in body coordinates. A circular stick
-- limit gives the same 45 degree maximum tilt at the corners as on axis.
-- Compute this once per stick sample. No Euler angles or gimbal singularity.
local function tilt(r,e)
  local m=r*r+e*e
  if m==0 then return 0,0,1 end
  if m>=1 then
    local s=-sqrt(.5/m)
    return r*s,e*s,.7071067811865476
  end
  local n=sqrt(m)
  local a=n*.7853981633974483
  local s=-sin(a)/n
  return r*s,e*s,cos(a)
end

-- Rate loop input from the shortest rotation of the thrust axis.
-- Limit the levelling component to about 350 deg/s. At the exact
-- antipode there is no unique path, so prefer the existing spin.
local function level(x,y,z,tx,ty,tz,yaw,wx,wy)
  local u,v,w=ty*z-tz*y,tz*x-tx*z,tx*y-ty*x
  local k=14
  if tx*x+ty*y+tz*z<.9 then
    local n=u*u+v*v+w*w
    if n<1e-9 then
      if abs(wx)>abs(wy) then u=wx>0 and 1 or -1
      else v=wy>=0 and 1 or -1 end
      n=1
    end
    k=6.1/sqrt(n)
  end
  -- Yaw about earth vertical to preserve bank while steering.
  return u*k+x*yaw,v*k+y*yaw,w*k+z*yaw
end

-- Keep the stick sample fixed over the substeps.
-- Batch all substeps in registers, materialising the basis only for display.
-- Return codes: 1 hard impact, 2 grounded with low throttle.
local lowRail=idle+.125
local function integrate(p,dt,throttle,roll,pitch,yaw,steps,ground)
  local cmdX,cmdY,cmdZ
  local tx,ty,tz
  if p.angle then
    tx,ty,tz=tilt(roll,pitch)
  else
    local rpT=((p.maxRate or 680)-140)*rad
    cmdX=-rate(pitch,rpC,rpT)
    cmdY=rate(roll,rpC,rpT)
  end
  yaw=-rate(yaw,yC,yT)
  cmdZ=yaw
  local cfg=p.classic and whoop or sport
  local cmdM = rpm(throttle,cfg.curve)
  -- Arcade descent bias in world Z. The pilot can cancel it immediately by
  -- returning to trim. A smooth knee keeps fine hover inputs unmodified.
  local fall,climbBrake=0,0
  if throttle<cfg.trim then
    local u=throttle/cfg.trim
    local cut=1-u*u
    cut=cut*cut
    fall=.068*(p.fall or 160)*cut
    -- A reversible arcade control. No timer, stick-rate threshold or
    -- velocity reset. This coefficient is in 1/s, not an RPM reduction.
    climbBrake=.044*(p.cut or 100)*cut
  end
  -- Power scales the excess above weight at full collective. Blend that
  -- adjustment in over the post-trim part of the thrust curve.
  local punch=1.2*cfg.thrust*((p.power or 100)*cfg.excess-1)
  local knee,slow,invCorner2=cfg.knee,cfg.slow*(p.grip or 100),cfg.invCorner2
  -- Positive high-pass on requested RPM. Treat the whole trim region as
  -- one level, seed from the first actual sample and cancel on a decrease.
  -- Available headroom bounds the boost. Motor lag still follows it.
  local ref=cmdM>cfg.start and cmdM or cfg.start
  local prev=p.boostCmd
  p.boostCmd=ref
  local gap,decay,mean,gain=0
  local boost=p.boost or 10
  if boost>0 and prev and ref>cfg.start and ref>=prev then
    gap=(p.boostGap or 0)+(ref-prev)
    if gap>0 then
      -- 75 ms high-pass, averaged over each substep. [2/2] Pade of
      -- exp(-dt/tau) avoids relying on the firmware math library.
      local q=dt/.075
      mean=1/(1+.5*q+q*q/12)
      decay=1-q*mean
      gain=boost*cfg.burst*(1-cmdM)
    end
  end
  local h = dt*.5
  local hh = h*.5
  local cX,cY,cZ,cUp,cDown
  if dt==.01 then
    cX=cfg.cX  cY=cfg.cY  cZ=cfg.cZ  cUp=cfg.cUp  cDown=cfg.cDown
  else
    cX=dt/(cfg.x+h)  cY=dt/(cfg.y+h)  cZ=dt/(cfg.z+h)
    -- Bound catch-up rates after a slow display frame.
    if h>.010 and p.classic then cY=1 if cX>1 then cX=1 end end
    cUp=dt/(cfg.up+h)  cDown=dt/(cfg.down+h)
  end
  local thrust,base,rotor=cfg.thrust,cfg.base,cfg.rotor
  local forward,lateral,axial,wind=cfg.forward,cfg.side,cfg.axial,cfg.wind
  local x,y,z=p.x,p.y,p.z
  local vx,vy,vz=p.vx,p.vy,p.vz
  local wx,wy,wz=p.wx,p.wy,p.wz
  local a,b,c,d=p.qw,p.qx,p.qy,p.qz
  local ux,uy,uz=p.ux,p.uy,p.uz
  local m=p.motor
  local hover=cfg.hover
  local micro=p.classic
  local shock=p.shock
  -- On repeated floor contact integrate the whole frame so a tipped
  -- quad still responds to the pilot. Only the first blow needs a sweep.
  local resting=ground==1 and z<=.1501 and vz<=0 and vz>-.30
  local rx,ry,rz,xx,zz,xy,yz,wi,wl
  local hit,fz
  if tz then rz,fz=p.rz,p.fz end
  -- Independent assignments keep temporaries and VM instructions down.
  for sub=1,steps do
    if tz then cmdX,cmdY,cmdZ=level(rz,fz,uz,tx,ty,tz,yaw,wx,wy) end
    -- Attitude control remains active at idle. Yaw inertia is larger.
    local ex,ey,ez=cmdX-wx,cmdY-wy,cmdZ-wz
    local nx,ny,nz=wx+ex*cX,wy+ey*cY,wz+ez*cZ
    if shock then
      -- Bound available motor torque after an impact. Scale only the
      -- rate correction, preserving both the hit and stick direction.
      local dx,dy,dz=nx-wx,ny-wy,nz-wz
      local sq=dx*dx+dy*dy+dz*dz
      local limit=dt*(p.classic and 330 or 235)
      if sq>limit*limit then
        local k=limit/sqrt(sq)
        nx=wx+dx*k ny=wy+dy*k nz=wz+dz*k
      end
      shock=shock-dt
      if shock<=0 then shock=nil end
    end
    local i,j,l=(wx+nx)*hh,(wy+ny)*hh,(wz+nz)*hh
    wx=nx  wy=ny  wz=nz
    -- Mid-step body quaternion. The half-angle approximation avoids
    -- trig and a normalization every step bounds drift on the radio.
    local w=1-(i*i+j*j+l*l)/3
    local na,nb,nc=a*w-b*i-c*j-d*l,a*i+b*w+c*l-d*j,a*j-b*l+c*w+d*i
    d=a*l+b*j-c*i+d*w
    a=na  b=nb  c=nc
    local k=2/(a*a+b*b+c*c+d*d)
    local n=sqrt(.5*k)
    i=b*k  j=c*k  l=d*k
    xx=b*i  zz=d*l  xy=b*j  yz=c*l  wi=a*i  wl=a*l
    local yy,xz,wj=c*j,b*l,a*j
    rx=1-yy-zz  ry=xy+wl  rz=xz-wj
    fz=yz+wi
    nx=xz+wj  ny=yz-wi  nz=1-xx-yy
    local ax,ay,az=(ux+nx)*.5,(uy+ny)*.5,(uz+nz)*.5
    ux=nx  uy=ny  uz=nz
    a=a*n  b=b*n  c=c*n  d=d*n
    local target=cmdM
    if gap>0 then
      local high=gap*mean-.020
      if high>0 then target=target+gain*high end
      gap=gap*decay
      if gap<.00001 then gap=0 end
    end
    -- Only a command near the rails can run out of collective headroom.
    if target<lowRail or target>.875 then
      local demand=(abs(ex)+abs(ey)+abs(ez))*.005
      if demand>.125 then demand=.125 end
      if target<idle+demand then target=idle+demand
      elseif target>1-demand then target=1-demand end
    end
    local dm=target-m
    if dm>0 then dm=dm*cUp else dm=dm*cDown end
    local mid=m+.5*dm
    m=m+dm
    -- Anisotropic quadratic air drag plus rotor-speed-dependent drag.
    local planar=vx*vx+vy*vy
    local speed=sqrt(planar+vz*vz)
    local drag=forward*speed+base+rotor*mid
    local side=lateral*speed*(vx*rx+vy*ry+vz*rz)
    local lift=thrust*mid*mid-(axial*speed-wind*mid)*(vx*ax+vy*ay+vz*az)
    -- Smooth excess thrust from actual rotor speed, including spool-down.
    -- Both value and slope meet the ordinary thrust curve at hover.
    if mid>hover then
      local extra=mid-hover
      lift=lift+punch*extra*extra*(mid+hover)/(extra+knee)
    end
    -- Dampen slow drift equally in any horizontal direction. Fade out
    -- continuously at speed so a fast pass still carries through a turn.
    -- This never damps vertical motion or levels the craft in AIR.
    local coast=drag+slow/(1+invCorner2*planar)
    local du=dt*(lift*ax-coast*vx-side*rx)
    local dv=dt*(lift*ay-coast*vy-side*ry)
    -- Base vertical forces from the 1.10 model.
    local vertical=lift*az-drag*vz-side*rz-G
    if micro and vz<0 then
      -- Reduce only the damping due to sink. Retain tilted prop forces,
      -- sideways drag and spool-up.
      local zdrag=drag+lateral*speed*rz*rz+(axial*speed-wind*mid)*az*az
      vertical=vertical+.65*vz*zdrag
    end
    -- Blend in over the last 0.8 m/s of climb. Retain forward momentum
    -- on fast passes and ease off in long dives. No change to XY forces,
    -- motor response, attitude or gravity during a powered recovery.
    if fall>0 and vz<.8 then
      local extra=fall
      if vz>0 then
        local a=vz*1.25
        extra=extra*(1-a*a*(3-2*a))
      end
      local carry=.18+.82/(1+planar/49)
      vertical=vertical-extra*carry/(1+.0025*vz*vz)
    end
    -- Bleed only *positive* vertical velocity below trim. The extra
    -- damping goes to zero at the apex, leaving the 1.11 sink law intact.
    -- A fast entry keeps more of the arc. Midpoint integration reduces
    -- frame-rate dependence during rapid stick changes.
    if vz>0 and climbBrake>0 then
      local k=climbBrake*(.60+.40/(1+planar*.01))
      vertical=vertical-k*vz/(1+k*h)
    end
    local dr=dt*vertical
    x=x+dt*(vx+.5*du)  y=y+dt*(vy+.5*dv)  z=z+dt*(vz+.5*dr)
    vx=vx+du  vy=vy+dv  vz=vz+dr
    if ground and z<.15 then
      z=.15
      if vz< -3.3 or (not resting and (uz<.72 or vx*vx+vy*vy>45)) then hit=1 break end
      if ground==2 then hit=2 break end
      vz,vx,vy=0,vx*.81,vy*.81
    end
  end
  p.x=x  p.y=y  p.z=z
  p.vx=vx  p.vy=vy  p.vz=vz
  p.wx=wx  p.wy=wy  p.wz=wz
  p.qw=a  p.qx=b  p.qy=c  p.qz=d
  p.rx=rx  p.ry=ry  p.rz=rz
  p.fx=xy-wl  p.fy=1-xx-zz  p.fz=fz
  p.ux=ux  p.uy=uy  p.uz=uz
  p.shock=shock
  p.boostGap=gap
  p.motor=m
  return hit
end
local function step(p,dt,t,r,e,y) integrate(p,dt,t,r,e,y,1) end
return {reset=reset,step=step,integrate=integrate}
