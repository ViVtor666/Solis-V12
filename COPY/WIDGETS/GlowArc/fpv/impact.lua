-- Afterglow  /  powered contacts and unpowered body dynamics. SI units, body X right, Y forward.
-- Collision broad phase and contact positions are shared with normal flight.
-- The swept sphere bounds the arms. A flattened arm/guard envelope supplies
-- the lever arm, with gravity and Coulomb friction after motor cut.
local sqrt,abs,min,max,sin,cos=math.sqrt,math.abs,math.min,math.max,math.sin,math.cos
local function basis(p,a,b,c,d)
  local k=2/(a*a+b*b+c*c+d*d)
  local s=sqrt(.5*k)
  p.qw=a*s p.qx=b*s p.qy=c*s p.qz=d*s
  local i,j,l=b*k,c*k,d*k
  local xx,yy,zz=b*i,c*j,d*l
  p.rx=1-yy-zz p.ry=b*j+a*l p.rz=b*l-a*j
  p.fx=b*j-a*l p.fy=1-xx-zz p.fz=c*l+a*i
  p.ux=b*l+a*j p.uy=c*l-a*i p.uz=1-xx-yy
end

-- Exact torque-free rotation of an axisymmetric body between impulses,
-- using two quaternion rotations. Yaw inertia is 1.7 times pitch inertia.
local function rotate(p,x,y,z,h)
  local a,b,c,d=p.qw,p.qx,p.qy,p.qz
  local k=z*1.7
  local len=sqrt(x*x+y*y+k*k)
  if len<.00001 then return end
  local t=.5*len*h
  local w=cos(t)
  local m=sin(t)/len
  local i,j,l=x*m,y*m,k*m
  a,b,c,d=a*w-b*i-c*j-d*l,a*i+b*w+c*l-d*j,a*j-b*l+c*w+d*i,a*l+b*j-c*i+d*w
  if abs(z)>.001 then
    t=.35*z*h
    local u,v=cos(t),sin(t)
    a,b,c,d=a*u+d*v,b*u-c*v,c*u+b*v,d*u-a*v
    local ca,sa=1-2*v*v,2*u*v
    p.wx,p.wy=ca*p.wx-sa*p.wy,sa*p.wx+ca*p.wy
  end
  basis(p,a,b,c,d)
end

-- An edge catches the arm on its side of the fuselage. Return the offset
-- to the unexpanded face, measured in craft radii.
local function edge(x,l,r,s)
  local u=1+(l-x)*s
  if u>0 then return u end
  local v=(r-x)*s-1
  return v<0 and v or 0
end
local function clamp(x)
  return x< -1 and -1 or (x>1 and 1 or x)
end

local function impulse(p,x,y,z,nx,ny,nz,box,first)
  local who=p.classic
  local rad=who and .056 or .14
  local inv=1/rad
  local vx,vy,vz=p.vx,p.vy,p.vz
  local wx,wy,wz=p.wx,p.wy,p.wz
  local speed=max(0,-vx*nx-vy*ny-vz*nz)
  -- Grazes transfer less angular impulse. Ground strikes arrive here
  -- only when the powered flight integrator has rejected a soft landing.
  local severe=not first or not box or speed>(who and 4.1 or 3.4)
    or (nz==1 and p.uz<.60 and speed>.6)
  local rx,ry,rz=p.rx,p.ry,p.rz
  local fx,fy,fz=p.fx,p.fy,p.fz
  local ux,uy,uz=p.ux,p.uy,p.uz
  local a,b,c=nx*rx+ny*ry+nz*rz,nx*fx+ny*fy+nz*fz,nx*ux+ny*uy+nz*uz
  -- Rounded support, including the vertical offset of props from the CG.
  local i,j,k=-.65*clamp(3*a),-.72*clamp(3*b),-.30*clamp(5*c)+.075*(1-c*c)
  if box then
    local l=nx==0 and edge(x,box[1],box[4],inv) or 0
    local m=ny==0 and edge(y,box[2],box[5],inv) or 0
    local n=nz==0 and edge(z,box[3],box[6],inv) or 0
    i=i+rx*l+ry*m+rz*n
    j=j+fx*l+fy*m+fz*n
    k=k+ux*l+uy*m+uz*n
  end
  -- Contact-point velocity and inverse effective mass along the normal.
  local ex,ey,ez=j*c-k*b,k*a-i*c,i*b-j*a
  local closing=max(0,speed-rad*(ex*wx+ey*wy+ez*wz))
  local eff=1+3*(ex*ex+ey*ey)+1.765*ez*ez
  local bounce=speed<1.4 and 0 or (who and .32 or (nz==1 and .21 or .26))
  local normal=max(speed,(1+bounce)*closing/eff)
  -- Only use initial contact energy. A ground support cannot launch the
  -- craft by repeatedly turning residual spin into vertical velocity.
  normal=min(normal,speed*(1+bounce))
  local tx,ty,tz=wx*rad,wy*rad,wz*rad
  local u=vx*rx+vy*ry+vz*rz+ty*k-tz*j
  local v=vx*fx+vy*fy+vz*fz+tz*i-tx*k
  local w=vx*ux+vy*uy+vz*uz+tx*j-ty*i
  local d=u*a+v*b+w*c
  u=u-d*a v=v-d*b w=w-d*c
  local friction=min(.40,(nz==1 and .55 or .31)*normal/sqrt(.0001+u*u+v*v+w*w))
  u=-u*friction v=-v*friction w=-w*friction
  p.vx=vx+nx*normal+u*rx+v*fx+w*ux
  p.vy=vy+ny*normal+u*ry+v*fy+w*uy
  p.vz=vz+nz*normal+u*rz+v*fz+w*uz
  local s=inv*(severe and 3 or 1.1)
  wx=wx+s*(normal*ex+j*w-k*v)
  wy=wy+s*(normal*ey+k*u-i*w)
  wz=wz+s*.588235*(normal*ez+i*v-j*u)
  -- Compliant mounts/guards dissipate the high-frequency part of a hit.
  local limit=severe and (who and 26 or 23) or 10
  local mag=wx*wx+wy*wy+wz*wz
  if mag>limit*limit then
    s=limit/sqrt(mag)
    wx=wx*s wy=wy*s wz=wz*s
  end
  -- The separating-velocity clamp and box corners approximate multiple
  -- contacts. Keep their combined response energetically passive.
  local before=vx*vx+vy*vy+vz*vz+(tx*tx+ty*ty+1.7*tz*tz)/3
  local after=p.vx*p.vx+p.vy*p.vy+p.vz*p.vz+(wx*wx+wy*wy+1.7*wz*wz)*rad*rad/3
  if after>before then
    s=sqrt(before/after)
    p.vx=p.vx*s p.vy=p.vy*s p.vz=p.vz*s
    wx=wx*s wy=wy*s wz=wz*s
  end
  p.wx=wx p.wy=wy p.wz=wz
  local gap=box and .001 or 0
  p.x=x+nx*gap p.y=y+ny*gap p.z=box and z+nz*gap or .15
  if nz==1 and p.vz<.43 then
    p.vz=0 p.support=box or true
  elseif nz~=0 or p.vz>.1 then p.support=nil
  elseif p.support then p.vz=0 end
  -- The impact exchanges momentum, never motor power. A large kick
  -- can saturate the rate controller briefly, with no lockout on inputs.
  if first and severe then p.shock=.105 end
  return severe
end

local function strike(p,x,y,z,nx,ny,nz,box)
  p.support=nil p.kick=nil
  return impulse(p,x,y,z,nx,ny,nz,box,true)
end

local function advance(p,h,city)
  local who=p.classic
  p.motor=0
  -- Continuous sweeps prevent tunnelling even after a long frame.
  -- Never spend an unbounded number of solves in a corner.
  for iter=1,2 do
    local x,y,z=p.x,p.y,p.z
    local vx,vy,vz=p.vx,p.vy,p.vz
    local ground=p.support
    local speed=sqrt(vx*vx+vy*vy+vz*vz)
    local drag=who and .16+.045*speed or .08+.019*speed
    local scale=1/(1+h*drag)
    if ground then
      scale=max(0,scale*(1-h*(who and 6.8 or 5.8)/max(.001,speed)))
    end
    local u,v,w=scale*vx,scale*vy,ground and 0 or (vz-9.81*h)*scale
    -- If a short bounce would return below its launch point within one
    -- frame, split at the apex. A single chord would hit again at t=0.
    local after
    if not ground and vz>0 and vz+w<0 then
      local rise=h*vz/(vz-w)
      after=h-rise
      u=vx+(u-vx)*rise/h v=vy+(v-vy)*rise/h
      h=rise w=0
    end
    local a,b,c=x+.5*h*(vx+u),y+.5*h*(vy+v),z+.5*h*(vz+w)
    local t,i,j,k,box=city.sweep(x,y,z,a,b,c,who)
    if c<.15 then
      local g=max(0,(z-.15)/(z-c))
      if not t or g<=t then t,i,j,k,box=g,0,0,1,nil end
    end
    local frac=t or 1
    local dt=h*frac
    local wx,wy,wz=p.wx,p.wy,p.wz
    if ground then
      -- Gravity rolls the resting hull toward the nearer stable face.
      -- Implicit damping allows large timesteps without a spring explosion.
      local fast=wx*wx+wy*wy>49 or speed>3
      local stiffness=fast and 27 or 134
      local sign=p.uz>=0 and 1 or -1
      local torque=sign*stiffness*dt
      local f=1/(1+dt*((fast and 3.5 or 15)+stiffness*dt))
      p.wx=(wx-p.fz*torque)*f p.wy=(wy+p.rz*torque)*f
      p.wz=wz/(1+dt*(fast and 3 or 8))
    else
      local f=1/(1+dt*((who and 1 or .45)+.031*sqrt(wx*wx+wy*wy+wz*wz)))
      p.wx=wx*f p.wy=wy*f p.wz=wz*f
    end
    if ground then rotate(p,p.wx,p.wy,p.wz,dt)
    else rotate(p,.5*(wx+p.wx),.5*(wy+p.wy),.5*(wz+p.wz),dt) end
    if t then
      p.vx=vx+(u-vx)*t p.vy=vy+(v-vy)*t p.vz=vz+(w-vz)*t
      impulse(p,x+(a-x)*t,y+(b-y)*t,z+(c-z)*t,i,j,k,box,false)
      h=h+(after or 0)-dt
      if h<.0001 then return false end
    else
      p.x=a p.y=b p.z=c
      p.vx=u p.vy=v p.vz=w
      if ground then
        if ground~=true and (a<ground[1] or a>ground[4] or b<ground[2] or b>ground[5]) then
          p.support=nil
        elseif u==0 and v==0 and abs(p.uz)>.999 and p.wx*p.wx+p.wy*p.wy+p.wz*p.wz<.029 then
          if p.uz>0 then basis(p,p.qw,0,0,p.qz)
          else basis(p,0,p.qx,p.qy,0) end
          p.wx=0 p.wy=0 p.wz=0
          return true
        end
      end
      if not after then return false end
      h=after
    end
  end
  return false
end

-- Turtle mode. Feed in the net linear and angular impulse of one pair
-- of reversed motors pivoting the frame off its lower pair of guards.
-- The right stick selects one side. The first impulse is sufficient even
-- if released immediately. Gravity, drag and contacts decide the outcome.
local function cancel(p)
  p.kick=nil  -- a disarm never clears momentum or moves the vehicle
end
local function flip(p,h,city,roll,pitch)
  local t=p.kick
  if not t or t<0 then
    if not p.support then return advance(p,h,city),0 end
    local r,e=abs(roll),abs(pitch)
    if max(r,e)<.35 then p.kick=nil return true,0 end
    if t or p.uz>-.99 or h<=0 then return true,0 end
    local who=p.classic
    local spin=who and 16.78 or 11.95
    local slip=who and .12 or .36
    if r>=e then
      local s=roll>0 and 1 or -1
      p.wy=spin*s p.vx=-p.rx*slip*s p.vy=-p.ry*slip*s
    else
      local s=pitch>0 and 1 or -1
      p.wx=-spin*s p.vx=-p.fx*slip*s p.vy=-p.fy*slip*s
    end
    p.vz=who and 1.13 or 1.54
    p.motor=0 p.support=nil
    t=0
  end
  -- Split a slow frame to resolve the short hop under gravity. As in
  -- normal flight, at most three segments of up to 80 ms apiece.
  local n=h<=.05 and 1 or (h<=.10 and 2 or 3)
  for i=1,n do
    if advance(p,h/n,city) then
      p.kick=-1  -- require centre before retrying a blocked attempt
      return true,0
    end
  end
  p.kick=t+h
  -- Audio reports just the brief motor pulse, never the landing or roll.
  return false,max(0,.86-5*t)
end
return {strike=strike,advance=advance,flip=flip,cancel=cancel}
