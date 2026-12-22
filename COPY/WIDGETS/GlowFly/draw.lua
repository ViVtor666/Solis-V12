-- AFTERGLOW • pinhole camera. All transforms use right/forward/up.
-- Buffers persist; no per-triangle tables and no per-pixel Lua loops.
local abs,min,max,sqrt,floor=math.abs,math.min,math.max,math.sqrt,math.floor
local tri,rect,disc=lcd.drawFilledTriangle,lcd.drawFilledRectangle,lcd.drawFilledCircle
local seg=lcd.drawLineWithClipping
local text,small=lcd.drawText,SMLSIZE
local function c(n) return lcd.RGB((n>>16)&255,(n>>8)&255,n&255) end
local cream,mango,rose,mint=c(0xfff3d9),c(0xffad62),c(0xff4875),c(0x57ffe5)
local ink,sub,lilac=c(0x100e28),c(0xb0c4ed),c(0xb17aff)
local sky={c(0x131433),c(0x211942),c(0x301f59),c(0x49246b),c(0x602a7a),c(0x7f357e),c(0x9c417e),c(0xb74e7d),c(0xd55b78),c(0xea6970),c(0xfa7e66),c(0xff995f),c(0xffbd75)}
local land,grid1,grid2,far=c(0x181431),c(0x47305c),c(0x613c72),c(0x763664)
local sun,solar=c(0xffcc70),c(0xffefa3)
local wall={c(0x20204a),c(0x361c47),c(0x21224a),c(0x432138),c(0x2c2052)}
local lit={c(0x43366f),c(0x653360),c(0x3c477e),c(0xa14c46),c(0x594078)}
local roof={c(0xa16087),c(0xb65b7a),c(0x8470ac),mango,c(0xaa5e87)}
local rim={lilac,rose,c(0x63b5fc),mango,rose}
local dark,glass=c(0x15112b),c(0x77558c)
local F=130
local warm,ice=c(0xffb06a),c(0x6bd5ff)
local sport,farWall,farLit,farTop=c(0x7fffcf),c(0x4a285f),c(0x683c78),c(0x985386)
local pale,fog,cobalt=c(0xffd799),c(0x8962b6),c(0x343b70)
-- A small sphere of fixed stars gives an orientation cue while inverted.
local stars={}
for i=1,15 do
 local h=(i*1.304)%6.283
 local z=.42+(i*7%15)^2*.022
 stars[i]={math.cos(h),math.sin(h),z}
end
local X,Y,D,P,Q={},{},{},{},{}
local cx,cy,cz,world,hx,hy,hz
local rx,ry,rz,tx,ty,tz,fx,fy,fz
local function axis(x,y,u,v,color)
  -- Use direct fills for axis-aligned streaks. The transmitter's
  -- arbitrary-line primitive can stall on each DMA/cache sync.
  local dy=y-v
  if dy<.55 and dy>-.55 then
    if y>=0 and y<240 then
      if u<x then u,x=x,u end
      if x<0 then x=0 end
      if u>319 then u=319 end
      if u>=x then rect(x,y,u-x+1,1,color) end
    end
  elseif x-u<.55 and x-u>-.55 then
    if x>=0 and x<320 then
      if v<y then v,y=y,v end
      if y<0 then y=0 end
      if v>239 then v=239 end
      if v>=y then rect(x,y,1,v-y+1,color) end
    end
  else seg(x,y,u,v,0,320,0,240,255,color) end
end
local line=axis
local function slant(x,y,u,v,color) seg(x,y,u,v,0,320,0,240,255,color) end
local function starlight()
 local fx,fy,fz,rx,ry,rz,tx,ty,tz=fx,fy,fz,rx,ry,rz,tx,ty,tz
 for j=1,#stars do
   local s=stars[j]
   local a,b,g=s[1],s[2],s[3]
   local h=fx*a+fy*b+fz*g
   if h>.51 then
     local u=160+(rx*a+ry*b+rz*g)*130/h
     local v=120+(tx*a+ty*b+tz*g)*130/h
     if u>2 and v>2 and u<318 and v<238 then
       if j%4==0 then
         rect(u-2,v,5,1,sub) rect(u,v-2,1,5,cream)
       else rect(u,v,2,1,sub) end
     end
   end
 end
end
-- A shared sequence of projected strip boundaries avoids cracks at roll.
-- Blend each alternate strip into its neighbour as the camera banks:
-- steep slants are costly on a row-based triangle rasterizer.
local chord={}
for j=3,19,5 do chord[j]=sqrt(676-j*j) end
local function skybox()
  local len=sqrt(rz*rz+tz*tz)
  if len<.001 then rect(0,0,320,240,fz>0 and sky[1] or land) if fz>0 then starlight() end return end
  local h=F*fz/len
  local a,b=rz/len,tz/len
  local x,y=160-a*h,120-b*h
  local bank=abs(a)
  local extent=160*bank+120*abs(b)+3
  local low,high=h-extent,h+extent
  if high<0 then rect(0,0,320,240,land) return end
  if low>168 then rect(0,0,320,240,sky[1]) starlight() return end
  if bank<.003 then
    -- When wings are level (even inverted), each band is one native fill.
    local start=0
    local stop=floor(h)-48
    for i=1,13 do
      if stop>0 then
        if stop>=240 then
          rect(0,b<0 and start or 0,320,240-start,sky[i])
          break
        end
        rect(0,b<0 and start or 240-stop,320,stop-start,sky[i])
        start=stop
      end
      if i==13 then rect(0,b<0 and start or 0,320,240-start,land) break end
      stop=stop+14
    end
  else
    -- The normal and tangent extents bound every corner of the panel.
    local half=120*bank+160*abs(b)+3
    if a*b>0 then half=-half end
    local dx,dy=-b*half,a*half
    local z=min(168,high)
    if high>168 then rect(0,0,320,240,sky[1]) end
    local l,m=x+a*z-dx,y+b*z-dy
    local w,h=2*dx,2*dy
    local e,r=l+w,m+h
    local skip=bank>=.16
    local steep=bank>=.37
    local merge=bank*87.5
    local blend=max(0,bank-.16)*(28/.21)
    for i=steep and 5 or (skip and 3 or 2),13,steep and 4 or (skip and 2 or 1) do
      local v=(13-i)*14
      if i%2==0 then v=v+merge
      elseif i%4==3 then v=v+blend end
      if v<z then
        local p,q=x+a*v-dx,y+b*v-dy
        local col=sky[i]
        local u,t=p+w,q+h
        tri(l,m,e,r,p,q,col)
        tri(p,q,e,r,u,t,col)
        z,l,m,e,r=v,p,q,u,t
        if z<=low then break end
      end
    end
    if low<0 then
      local p,q=x+a*low-dx,y+b*low-dy
      tri(l,m,e,r,p,q,land)
      tri(p,q,e,r,p+w,q+h,land)
    end
  end
  if h>8 then starlight() end
  -- Sunset bearing is fixed in the world.
  local depth=.19*fx+fy+.255*fz
  if depth>.44 then
    local u=160+F*(.19*rx+ry+.255*rz)/depth
    local v=120+F*(.19*tx+ty+.255*tz)/depth
    if u> -27 and u<347 and v> -27 and v<267 then
      disc(u,v,26,sun) disc(u,v,23,solar)
      for j=3,19,5 do
        local w=chord[j]
        local i,t=u-a*j,v-b*j
        if bank<.003 and i>26 and i<294 and t>0 and t<239 then
          rect(i-w,t,2*w+1,1,sky[12])
        else seg(i+b*w,t-a*w,i-b*w,t+a*w,0,320,0,240,255,sky[12]) end
      end
    end
  end
  if low<19 then
    -- Tangential wrap remains continuous across the compass seam.
    local d=math.atan(fx,fy)*3.81971863
    local first=floor(d)-3
    local t=72*(first-d)
    local l,m=x-b*t,y+a*t
    local dx,dy=-72*b,72*a
    local u,v=-34*b,34*a
    for i=first,first+6 do
      local k=8+(i*7)%12
      local p,q=l+dx,m+dy
      tri(l,m,p,q,l+u+a*k,m+v+b*k,far)
      if i%4==1 then
        local g,h=l-6*b,m+6*a
        k=k+6
        local j,z=g+k*a,h+k*b
        tri(g,h,j,z,j-7*b,z+7*a,grid1)
        tri(g,h,g-7*b,h+7*a,j-7*b,z+7*a,grid1)
      end
      l,m=p,q
    end
  end
end

local active,route
local function road(x,y,z)
 if fz>.86 and z>1 then return end
 if z<1 then z=.52+.48*z end
 -- Each projected grid line is a segment running from one side of the
 -- camera to the other. Clip in depth before invoking the LCD line clip.
 local span=z>32 and 16 or (z<9 and 4 or 8)
 local dy,dv,dd=z*rz,z*tz,z*fz
 local banked=abs(rz)>.035
 local n=route and 2 or 3
 for i=1,2 do
   local ar,at,af,br,bt,bf,off=rx,tx,fx,ry,ty,fy,x
   if i==2 then ar,at,af,br,bt,bf,off=ry,ty,fy,rx,tx,fx,y end
   if bf<0 then br,bt,bf=-br,-bt,-bf end
   local base=floor(off/span+.5)
   local bd,bu,bv=bf*55,br*55,bt*55
   for j=-n,n do
     local lane=span*(base+j)
     local s=lane-off
     local d=af*s-dd
     local db=d+bd
     if db>.75 then
       local u=ar*s-dy
       local v=at*s-dv
       local f=-55
       if bf>0 then
         local cut=(.75-d)/bf
         if cut>f then f=cut end
       end
       local q=130/(d+bf*f)
       local h=130/db
       local color=(lane%16==0 and grid2 or grid1)
       if i==1 then
         if lane==-116 or lane==-108 then color=glass
         elseif lane==108 or lane==116 then color=fog
         elseif abs(lane)==4 then color=fog end
       elseif lane==24 or lane==36 then color=glass end
       local x0,y0,x1,y1=160+(u+br*f)*q,120+(v+bt*f)*q,160+(u+bu)*h,120+(v+bv)*h
       if banked then seg(x0,y0,x1,y1,0,320,0,240,255,color)
       else line(x0,y0,x1,y1,color) end
     end
   end
 end
end
local usage=getUsage or function() return 0 end
-- Even in Whoop mode (.056 m), the screen corner ray reaches a
-- front-facing solid at a minimum forward depth of .0305 m.
local near=.028
local function pt(i,x,y,d)
 X[i],Y[i],D[i]=x,y,d
 if d>=near then
   local s=130/d
   P[i],Q[i]=160+x*s,120+y*s
 end
end
-- Shared clipped polygon scratch (quads cut by a plane have <= 5 vertices).
local A,B,C={},{},{}
-- The transmitter fills triangles scanline by scanline. Very close, tall
-- corners would otherwise request thousands of invisible rows. Cut extreme
-- polygons to a guard band, reusing both buffers across the whole frame.
local U,V={},{}
local function cut(a,b,x,y,n,h,s)
 local j=0
 local l=n
 for i=1,n do
   local k=b[i]
   local m=b[l]
   if (k<h)~=(m<h) then
     j=j+1
     x[j],y[j]=a[l]+(a[i]-a[l])*(h-m)/(k-m),h
   end
   if s*(k-h)>=0 then j=j+1 x[j],y[j]=a[i],k end
   l=i
 end
 return j
end
local function fill(n,col)
 if n<3 then return end
 local low,high=B[1],B[1]
 for i=2,n do
   local k=B[i]
   if k<low then low=k elseif k>high then high=k end
 end
 if low>240 or high<0 then return end
 local x,y=A,B
 do
   if low< -50 then n=cut(x,y,U,V,n,-4,1) x,y=U,V end
   if high>290 then
     if x==A then n=cut(x,y,U,V,n,244,-1) x,y=U,V
     else n=cut(x,y,A,B,n,244,-1) x,y=A,B end
   end
 end
 for m=3,n do tri(x[1],y[1],x[m-1],y[m-1],x[m],y[m],col) end
end
local function face(i,j,k,l,color)
 if D[i]>=near and D[j]>=near and D[k]>=near and D[l]>=near then
   local x,y,u,v=P[i],Q[i],P[k],Q[k]
   local q,r=Q[j],Q[l]
   if y< -78 or y>318 or v< -78 or v>318 or q< -78 or q>318 or r< -78 or r>318 then
     A[1],A[2],A[3],A[4]=x,P[j],u,P[l]
     B[1],B[2],B[3],B[4]=y,Q[j],v,Q[l]
     fill(4,color) return
   end
   tri(x,y,P[j],q,u,v,color)
   tri(x,y,u,v,P[l],r,color)
   return
 end
 C[1],C[2],C[3],C[4]=i,j,k,l
 if D[i]<near and D[j]<near and D[k]<near and D[l]<near then return end
 local n=0
 local a=l
 for m=1,4 do
   local b=C[m]
   local u,v=D[a],D[b]
   if (u>=near)~=(v>=near) then
     local r=(near-u)/(v-u)
     n=n+1
     A[n]=160+(X[a]+r*(X[b]-X[a]))*(130/near)
     B[n]=120+(Y[a]+r*(Y[b]-Y[a]))*(130/near)
   end
   if v>=near then n=n+1 A[n],B[n]=P[b],Q[b] end
   a=b
 end
 fill(n,color)
end
local function edge(i,j,color)
 local a,b=D[i],D[j]
 if a>=near and b>=near then line(P[i],Q[i],P[j],Q[j],color)
 elseif a>=near or b>=near then
   if a<near then i,j=j,i a,b=b,a end
   local u=(near-a)/(b-a)
   line(P[i],Q[i],160+(X[i]+(X[j]-X[i])*u)*(130/near),120+(Y[i]+(Y[j]-Y[i])*u)*(130/near),color)
 end
end
local function gate(o,x,y,z,rich)
 local mint=o[15]==active and solar or (o[8]< -60 and warm or (o[8]>60 and ice or mint))
 local ax,ay,ad=rx,tx,fx
 local w=o[12]
 if o[7]==7 then ax,ay,ad=ry,ty,fy w=o[13] end
 local vx,vy,vd=ax*w,ay*w,ad*w
 local h=o[14]
 local hx,hy,hd=rz*h,tz*h,fz*h
 local depth=z
 if vd<0 then depth=depth+vd end
 if hd<0 then depth=depth+hd end
 if depth>(rich and 2.5 or near) and (not rich or o[3]==0) then
   local k,l,m,n=130/z,130/(z+hd),130/(z+vd+hd),130/(z+vd)
   local a,b=160+(x+hx)*l,120+(y+hy)*l
   local q,r=160+(x+vx+hx)*m,120+(y+vy+hy)*m
   local x1,y1=160+x*k,120+y*k
   local x2,y2=160+(x+vx)*n,120+(y+vy)*n
   if o[3]>0 then line(x1,y1,x2,y2,mint) end
   if not rich and line==slant then
     seg(x1,y1,a,b,0,320,0,240,255,mint)
     seg(a,b,q,r,0,320,0,240,255,mint)
     seg(q,r,x2,y2,0,320,0,240,255,mint)
   elseif not rich then
     line(x1,y1,a,b,mint)
     line(a,b,q,r,mint)
     line(q,r,x2,y2,mint)
   else
     -- Direct path for nearby gates whose entire frame is in front.
     ax,ay,ad=ax*.32,ay*.32,ad*.32
     hx,hy,hd=hx-rz*.32,hy-tz*.32,hd-fz*.32
     k,l,m,n=130/(z+ad),130/(z+vd-ad),130/(z+vd-ad+hd),130/(z+ad+hd)
     local x5,y5=160+(x+ax)*k,120+(y+ay)*k
     local x6,y6=160+(x+vx-ax)*l,120+(y+vy-ay)*l
     local x7,y7=160+(x+vx-ax+hx)*m,120+(y+vy-ay+hy)*m
     local x8,y8=160+(x+ax+hx)*n,120+(y+ay+hy)*n
     tri(x1,y1,x5,y5,x8,y8,mint) tri(x1,y1,x8,y8,a,b,mint)
     tri(x6,y6,x2,y2,q,r,mint) tri(x6,y6,q,r,x7,y7,mint)
     tri(x8,y8,x7,y7,q,r,mint) tri(x8,y8,q,r,a,b,mint)
     line(x8,y8,x7,y7,cream) line(x1,y1,x2,y2,mint)
   end
   return
 end
 pt(1,x,y,z) pt(2,x+vx,y+vy,z+vd)
 pt(3,x+vx+hx,y+vy+hy,z+vd+hd) pt(4,x+hx,y+hy,z+hd)
 ax,ay,ad=ax*.32,ay*.32,ad*.32
 hx,hy,hd=hx-rz*.32,hy-tz*.32,hd-fz*.32
 pt(5,x+ax,y+ay,z+ad) pt(6,x+vx-ax,y+vy-ay,z+vd-ad)
 pt(7,x+vx-ax+hx,y+vy-ay+hy,z+vd-ad+hd)
 pt(8,x+ax+hx,y+ay+hy,z+ad+hd)
 face(1,5,8,4,mint) face(6,2,3,7,mint) face(8,7,3,4,mint)
 edge(8,7,cream)
 if o[3]>0 then
   pt(9,x-rz*.32,y-tz*.32,z-fz*.32)
   pt(10,x+vx-rz*.32,y+vy-tz*.32,z+vd-fz*.32)
   face(1,2,10,9,mint)
 else edge(1,2,mint) end
end
-- Light cues have a fixed physical height on the selected wall.
-- Draw the two light bands in one pass per side.
local function trim(x,y,z,u,v,d,kind)
 local a,b,m,n=.42,.75,glass,rim[kind]
 if kind==4 then a,b,m,n=.33,.38,mango,cream end
 local p,q=z+hz*a,d+hz*a
 if p>near and q>near then
   local i,j=130/p,130/q
   local l,r=hx*a,hy*a
   line(160+(x+l)*i,120+(y+r)*i,160+(u+l)*j,120+(v+r)*j,m)
 end
 p,q=z+hz*b,d+hz*b
 if p>near and q>near then
   local i,j=130/p,130/q
   local l,r=hx*b,hy*b
   line(160+(x+l)*i,120+(y+r)*i,160+(u+l)*j,120+(v+r)*j,n)
 end
end
-- Physical-scale light strips. Coordinates use camera space, so painted
-- details stay pinned to the correct facade through dives and reversals.
local beacon={mint,mango,ice}
local enamel={c(0x554388),c(0x763858),c(0x30457b)}
local tile={c(0x292043),c(0x361e3c),c(0x1a294d)}
local function bar(x,y,z,u,v,w,color)
  if z<near then
    if w<near then return end
    local k=(near-z)/(w-z)
    x,y,z=x+(u-x)*k,y+(v-y)*k,near
  elseif w<near then
    local k=(near-w)/(z-w)
    u,v,w=u+(x-u)*k,v+(y-v)*k,near
  end
  local a,b=130/z,130/w
  line(160+x*a,120+y*a,160+u*b,120+v*b,color)
end
local function marks(o,x,y,z,u,v,q,r,s,t,g,i,j)
  local role=o[17]
  local glow=beacon[o[18]]
  if role==12 then
    -- Permanent bands keep one pole identifiable when looking straight up.
    if cx>o[4] then x,y,z=x+u,y+v,z+q u,v,q=-u,-v,-q end
    if cy>o[5] then x,y,z=x+r,y+s,z+t r,s,t=-r,-s,-t end
    bar(x,y,z,x+g,y+i,z+j,glow)
    for h=.70,.99,.135 do
      local a,b,d=x+g*h,y+i*h,z+j*h
      bar(a,b,d,a+u,b+v,d+q,cream)
      bar(a,b,d,a+r,b+s,d+t,cream)
    end
    return
  end
  if role>=6 then
    if role==11 then return end
    -- Rim the hole on both sides of the roof. Shelf gets a contrasting nose.
    if cz>o[6] then x,y,z=x+g,y+i,z+j
    elseif cz>=o[3] then return end
    if role==6 or role==10 then bar(x,y,z,x+u,y+v,z+q,glow)
    elseif role==7 then
      bar(x+r,y+s,z+t,x+r+u,y+s+v,z+t+q,glow)
      bar(x,y,z,x+u,y+v,z+q,glow)
    else
      if role==8 then x,y,z=x+u,y+v,z+q u,v,q=-u,-v,-q end
      bar(x,y,z,x+r,y+s,z+t,glow)
      if cz>o[6] and z<40 and usage()<57 then
        -- Painted hazard ticks follow the roof, including on a roll.
        local a,b,d=x+u*.055,y+v*.055,z+q*.055
        local k,l,m=.18*u+.08*r,.18*v+.08*s,.18*q+.08*t
        for n=0,3 do
          local f=n*.226+.11
          local h,i,j=a+r*f,b+s*f,d+t*f
          bar(h,i,j,h+k,i+l,j+m,n==0 and cream or glow)
        end
      end
    end
    return
  end
  if role==5 then
    if cx>o[4] then x,y,z=x+u,y+v,z+q elseif cx>=o[1] then return end
    local a,b,d=x+g*.24,y+i*.24,z+j*.24
    bar(a,b,d,a+r,b+s,d+t,glow)
    a,b,d=x+g*.81,y+i*.81,z+j*.81
    bar(a,b,d,a+r,b+s,d+t,glass)
    return
  end
  if cy>o[5] then x,y,z=x+r,y+s,z+t elseif cy>=o[2] then return end
  if role==1 or role==2 then
    if role==1 then x,y,z=x+u,y+v,z+q u,v,q=-u,-v,-q end
    bar(x,y,z,x+g,y+i,z+j,glow)
    local a,b,d=x+g*.14,y+i*.14,z+j*.14
    bar(a,b,d,a+u,b+v,d+q,glass)
    a,b,d=x+g*.88,y+i*.88,z+j*.88
    bar(a,b,d,a+u,b+v,d+q,glow)
    if z<34 and usage()<58 then
      -- Recessed lit transom, divided by uprights. Anchor it to the jamb.
      local h,k,l=x+u*.10+g*.53,y+v*.10+i*.53,z+q*.10+j*.53
      pt(1,h,k,l) pt(2,h+u*.8,k+v*.8,l+q*.8)
      h,k,l=h+g*.13,k+i*.13,l+j*.13
      pt(3,h+u*.8,k+v*.8,l+q*.8) pt(4,h,k,l)
      face(1,2,3,4,dark)
      for n=0,2 do
        local f=.036+n*.26
        local a,b,d=h+u*f-g*.032,k+v*f-i*.032,l+q*f-j*.032
        bar(a,b,d,a+u*.202,b+v*.202,d+q*.202,n==1 and warm or glow)
      end
      for k=.18,.84,.22 do
        a,b,d=x+u*k,y+v*k,z+q*k
        bar(a,b,d,a+g*.14,b+i*.14,d+j*.14,glow)
      end
    end
  else
    if role==4 then x,y,z=x+g,y+i,z+j end
    bar(x,y,z,x+u,y+v,z+q,glow)
    if role==3 then
      local a,b,d=x+g*.14,y+i*.14,z+j*.14
      bar(a,b,d,a+u,b+v,d+q,cream)
      a,b,d=x+g*.6,y+i*.6,z+j*.6
      bar(a+u*.36,b+v*.36,d+q*.36,a+u*.64,b+v*.64,d+q*.64,glow)
    end
  end
end
local function groundPoint(n,x,y)
  local a,b=x-cx,y-cy
  pt(n,rx*a+ry*b-rz*cz,tx*a+ty*b-tz*cz,fx*a+fy*b-fz*cz)
end
local function court(b)
  local x,y,l,d=b.x,b.y,b.l,b.d
  if abs(x-cx)>47 or abs(y-cy)>57 or fx*(x-cx)+fy*(y-cy)-fz*cz< -30 then return end
  groundPoint(1,x-l,y-d-4) groundPoint(2,x+l,y-d-4)
  groundPoint(3,x+l,y+d+4) groundPoint(4,x-l,y+d+4)
  face(1,2,3,4,tile[b.theme])
  local glow=beacon[b.theme]
  for k=-1,1,2 do
    local at=x+k*(b.r-.4)
    groundPoint(1,at,y-d-4) groundPoint(2,at,y+d+4)
    edge(1,2,glow)
    groundPoint(1,x-2.2,y+k*1.6) groundPoint(2,x,y+k*3.3)
    groundPoint(3,x+2.2,y+k*1.6)
    edge(1,2,glow) edge(2,3,glow)
    groundPoint(1,x-2.7,y+k*(d+3)) groundPoint(2,x+2.7,y+k*(d+3))
    edge(1,2,cream)
  end
end

-- The painter pass batches integer IDs in one persistent scratch buffer.
-- Keeping camera axes and frustum planes in registers for all solids
-- avoids the upvalue loads previously paid for every projected vertex.
local order,count,coreStart,coreEnd={},0,1,0
local function pair(a,b)
  order[count+1],order[count+2]=a,b
  count=count+2
end
local function paint(index)
  count=count+1
  order[count]=index
end
local function render()
 local cx,cy,cz,world=cx,cy,cz,world
 local fx,fy,fz,rx,ry,rz,tx,ty,tz=fx,fy,fz,rx,ry,rz,tx,ty,tz
 -- Project from the lower corner. On each frustum plane, only the
 -- positive offsets of the other corners can bring an object into view.
 local nx,ny,nz=min(fx,0),min(fy,0),min(fz,0)
 local px,py,pz=fx-nx,fy-ny,fz-nz
 local lx,ly,lz=max(0,1.24*fx+rx),max(0,1.24*fy+ry),max(0,1.24*fz+rz)
 local sx,sy,sz=max(0,1.24*fx-rx),max(0,1.24*fy-ry),max(0,1.24*fz-rz)
 local ux,uy,uz=max(0,.94*fx+tx),max(0,.94*fy+ty),max(0,.94*fz+tz)
 local bx,by,bz=max(0,.94*fx-tx),max(0,.94*fy-ty),max(0,.94*fz-tz)
 local first,last=coreStart,coreEnd
 local tri,line,near,usage=tri,line,near,usage
 local order=order
 for ii=1,count do
   local index=order[ii]
   local o=world[index]
   local dx,dy
   if (ii<first or ii>last) and (not o[17] or o[17]>10) then
     dx=o[8]-cx
     if dx>74 or dx< -74 then goto skip end
     dy=o[9]-cy
     if dy>91 or dy< -91 then goto skip end
   end
   local a=o[1]-cx
   local b=o[2]-cy
   local d=o[3]-cz
   local z=fx*a+fy*b+fz*d
   local w,h,l=o[12],o[13],o[14]
   if z<0 and z+px*w+py*h+pz*l<near then goto skip end
   local x=rx*a+ry*b+rz*d
   if x<0 then
     if -x>1.24*z+lx*w+ly*h+lz*l then goto skip end
   elseif x>1.24*z+sx*w+sy*h+sz*l then goto skip end
   local y=tx*a+ty*b+tz*d
   if y<0 then
     if -y>.94*z+ux*w+uy*h+uz*l then goto skip end
   elseif y>.94*z+bx*w+by*h+bz*l then goto skip end
   local kind=o[7]
   if kind>5 then
     gate(o,x,y,z,z<15 and usage()<55)
     goto skip
   end
   local u,v,q=rx*w,tx*w,fx*w
   local r,s,t=ry*h,ty*h,fy*h
   local g,i,j=rz*l,tz*l,fz*l
   local role=o[17]
   local accent=role or kind==5 or (kind<4 and z<21 and usage()<55)
   local col
   if accent then
     col=role and beacon[o[18]] or (active==6 and index>=6 and index<=9 or active==28 and index==72) and solar or rim[kind]
   end
   -- The fast path is still an exact perspective box, not a billboard.
   -- Only send triangles well away from the eye plane down this path.
   local wc,lc,tc=wall[kind],lit[kind],roof[kind]
   if role then
     if role>=6 and role<=10 then tc=enamel[o[18]] wc=lit[o[18]] lc=wall[o[18]]
     elseif role==3 or role==4 then wc=lit[kind]
     elseif role==11 then tc=enamel[o[18]]
     elseif role==12 then tc=col end
   end
   if dx and (dx>56 or dx< -56 or dy>70 or dy< -70) then wc,lc,tc=farWall,farLit,farTop end
   local front=z+nx*w+ny*h+nz*l
   if front>.42*o[11] then
     local k=130/z
     local x1,y1=160+x*k,120+y*k
     k=130/(z+q)
     local x2,y2=160+(x+u)*k,120+(y+v)*k
     k=130/(z+q+t)
     local x3,y3=160+(x+u+r)*k,120+(y+v+s)*k
     k=130/(z+t)
     local x4,y4=160+(x+r)*k,120+(y+s)*k
     local X0,Y0,Z0=x+g,y+i,z+j
     k=130/Z0
     local x5,y5=160+X0*k,120+Y0*k
     k=130/(Z0+q)
     local x6,y6=160+(X0+u)*k,120+(Y0+v)*k
     k=130/(Z0+q+t)
     local x7,y7=160+(X0+u+r)*k,120+(Y0+v+s)*k
     k=130/(Z0+t)
     local x8,y8=160+(X0+r)*k,120+(Y0+s)*k
     if cz>o[6] then
       tri(x5,y5,x6,y6,x7,y7,tc)
       tri(x5,y5,x7,y7,x8,y8,tc)
     elseif d>0 then
       tri(x1,y1,x2,y2,x3,y3,dark)
       tri(x1,y1,x3,y3,x4,y4,dark)
     end
     if a>0 then
       tri(x1,y1,x4,y4,x8,y8,lc) tri(x1,y1,x8,y8,x5,y5,lc)
       if accent then line(x5,y5,x8,y8,col) end
     elseif o[4]<cx then
       tri(x3,y3,x2,y2,x6,y6,lc) tri(x3,y3,x6,y6,x7,y7,lc)
       if accent then line(x7,y7,x6,y6,col) end
     end
     if b>0 then
       tri(x2,y2,x1,y1,x5,y5,wc) tri(x2,y2,x5,y5,x6,y6,wc)
       if accent then line(x6,y6,x5,y5,col) end
     elseif o[5]<cy then
       tri(x4,y4,x3,y3,x7,y7,wc) tri(x4,y4,x7,y7,x8,y8,wc)
       if accent then line(x8,y8,x7,y7,col) end
     end
   else
     pt(1,x,y,z) pt(2,x+u,y+v,z+q) pt(3,x+u+r,y+v+s,z+q+t) pt(4,x+r,y+s,z+t)
     local X0,Y0,Z0=x+g,y+i,z+j
     pt(5,X0,Y0,Z0) pt(6,X0+u,Y0+v,Z0+q) pt(7,X0+u+r,Y0+v+s,Z0+q+t) pt(8,X0+r,Y0+s,Z0+t)
     if cz>o[6] then face(5,6,7,8,tc) elseif d>0 then face(1,2,3,4,dark) end
     if a>0 then face(1,4,8,5,lc) if accent then edge(5,8,col) end
     elseif o[4]<cx then face(3,2,6,7,lc) if accent then edge(7,6,col) end end
     if b>0 then face(2,1,5,6,wc) if accent then edge(6,5,col) end
     elseif o[5]<cy then face(4,3,7,8,wc) if accent then edge(8,7,col) end end
   end
   if role then
     if z<53 and role~=11 and usage()<68 then marks(o,x,y,z,u,v,q,r,s,t,g,i,j) end
   elseif kind<=4 and z<18 and z+.5*(q+t+j)<(kind==4 and 12 or 17) and usage()<55 then
     hx,hy,hz=g,i,j
     if kind==4 then
       if a>0 then trim(x,y,z,x+r,y+s,z+t,kind)
       elseif o[4]<cx then trim(x+u,y+v,z+q,x+u+r,y+v+s,z+q+t,kind) end
     end
     do
       if b>0 then trim(x,y,z,x+u,y+v,z+q,kind)
       elseif o[5]<cy then trim(x+r,y+s,z+t,x+u+r,y+v+s,z+q+t,kind) end
     end
   end
   ::skip::
 end
end

-- Axis-aligned binary space partition. The split planes lie in empty
-- streets or on shared roof seams. Emit the opposite half first. This
-- painter's order stays correct through rolls, dives and roof crossings.
local function southWest()
 if cy< -14 then
   if cx< -17.5 then pair(19,16) else pair(16,19) end
   paint(17)
 else
   paint(17)
   if cx< -17.5 then pair(19,16) else pair(16,19) end
 end
end
local function runway()
 if cy>=-26 then paint(28) end
 if cy< -2.5 then pair(2,1) else pair(1,2) end
 if cy< -26 then paint(28) end
end
local function southEast()
 if cy>=-38 and cy<0 and cx>-20 and cx<80 then paint(81) end
 if cx>=20 then
   if cy< -12.5 then pair(20,18) else pair(18,20) end
 end
 if cx<28.5 then pair(24,14) else pair(14,24) end
 if cx<20 then
   if cy< -12.5 then pair(20,18) else pair(18,20) end
 end
 if cy< -38 and cx>-20 and cx<80 then paint(81) end
end
local function south()
 if cx<9.5 then southEast() end
 if cx< -8.5 then runway() southWest() else southWest() runway() end
 if cx>=9.5 then southEast() end
end
local function front()
 if cx>=-14 then
   pair(21,3)
 end
 if cz<7.7 then paint(6) end
 if cx<0 then pair(12,10) else pair(10,12) end
 if cz>=7.7 then paint(6) end
 if cx< -14 then
   if cx< -25 then pair(3,21) else pair(21,3) end
 end
end
local function back()
 if cx>=-15.5 then paint(22) end
 if cy>=34 then
   if cx<0 then pair(9,8) else pair(8,9) end
 end
 if cz<7.7 then paint(7) end
 if cx<0 then pair(13,11) else pair(11,13) end
 if cz>=7.7 then paint(7) end
 if cy<34 then
   if cx<0 then pair(9,8) else pair(8,9) end
 end
 if cx< -15.5 then paint(22) end
end
local function docks()
 if cx>=26 then
   if cy<30 then pair(23,4) else pair(4,23) end
 end
 if cy<20 then pair(25,15) else pair(15,25) end
 if cx<26 then
   if cy<30 then pair(23,4) else pair(4,23) end
 end
end
local function north()
 if cy<=72 and cy>29 and cx>-55 and cx<55 then paint(77) end
 if cx<2.5 then paint(26) end
 if cy<55 then pair(27,5) else pair(5,27) end
 if cx>=2.5 then paint(26) end
 if cy>72 and cx>-55 and cx<55 then paint(77) end
end
local function centre()
 if cx< -110 or cx>120 then return end
 if cx>= -33.5 and cx<=42.5 and cy>= -27.5 and cy<=45.5 then coreStart=count+1 end
 if cy<6.5 then
   north()
 else
   south()
   if cy<42 then north() end
 end
 if cx<13 then docks() end
 if cy<24 then back() front() else front() back() end
 if cx>=13 then docks() end
 if cy>=42 then north() end
 if cy<6.5 then south() end
end

local function rush()
 if cy>=15 then
  if cx>=-117.16 then
   if cy>=-40.5 then paint(35) end
   if cy<-8 then paint(39) end
   if cx<-133 then pair(37,49) else pair(49,37) end
   if cy>=-8 then paint(39) end
   if cy<-40.5 then paint(35) end
  end
  if cx>=-106.84 then
   if cy<-16 then paint(31) end
   if cy<-39.5 then pair(30,29) else pair(29,30) end
   if cy>=-16 then paint(31) end
  end
  if cy<-18 then
   if cx<-91.5 then pair(50,40) else pair(40,50) end
  end
  if cy<-39.5 then pair(38,36) else pair(36,38) end
  if cy>=-18 then
   if cx<-91.5 then pair(50,40) else pair(40,50) end
  end
  if cx<-106.84 then
   if cy<-16 then paint(31) end
   if cy<-39.5 then pair(30,29) else pair(29,30) end
   if cy>=-16 then paint(31) end
  end
  if cx<-117.16 then
   if cy>=-40.5 then paint(35) end
   if cy<-8 then paint(39) end
   if cx<-133 then pair(37,49) else pair(49,37) end
   if cy>=-8 then paint(39) end
   if cy<-40.5 then paint(35) end
  end
 end
 if cx>=-118 then
  if cy<63 then
   if cx<-127.5 then pair(46,47) else pair(47,46) end
  end
  if cx>=-133.5 then paint(48) end
  if cy<33 then pair(44,41) else pair(41,44) end
  if cx<-133.5 then paint(48) end
  if cy>=63 then
   if cx<-127.5 then pair(46,47) else pair(47,46) end
  end
 end
 if cy<37.5 then
  if cy<61 then paint(34) end
  if cx<-106.84 then pair(45,33) else pair(33,45) end
  if cy>=61 then paint(34) end
 end
 if cx>=-106 then
  if cz<8.16 then pair(43,32) else pair(32,43) end
 end
 if cx<-94 then pair(51,42) else pair(42,51) end
 if cx<-106 then
  if cz<8.16 then pair(43,32) else pair(32,43) end
 end
 if cy>=37.5 then
  if cy<61 then paint(34) end
  if cx<-106.84 then pair(45,33) else pair(33,45) end
  if cy>=61 then paint(34) end
 end
 if cx<-118 then
  if cy<63 then
   if cx<-127.5 then pair(46,47) else pair(47,46) end
  end
  if cx>=-133.5 then paint(48) end
  if cy<33 then pair(44,41) else pair(41,44) end
  if cx<-133.5 then paint(48) end
  if cy>=63 then
   if cx<-127.5 then pair(46,47) else pair(47,46) end
  end
 end
 if cy<15 then
  if cx>=-117.16 then
   if cy>=-40.5 then paint(35) end
   if cy<-8 then paint(39) end
   if cx<-133 then pair(37,49) else pair(49,37) end
   if cy>=-8 then paint(39) end
   if cy<-40.5 then paint(35) end
  end
  if cx>=-106.84 then
   if cy<-16 then paint(31) end
   if cy<-39.5 then pair(30,29) else pair(29,30) end
   if cy>=-16 then paint(31) end
  end
  if cy<-18 then
   if cx<-91.5 then pair(50,40) else pair(40,50) end
  end
  if cy<-39.5 then pair(38,36) else pair(36,38) end
  if cy>=-18 then
   if cx<-91.5 then pair(50,40) else pair(40,50) end
  end
  if cx<-106.84 then
   if cy<-16 then paint(31) end
   if cy<-39.5 then pair(30,29) else pair(29,30) end
   if cy>=-16 then paint(31) end
  end
  if cx<-117.16 then
   if cy>=-40.5 then paint(35) end
   if cy<-8 then paint(39) end
   if cx<-133 then pair(37,49) else pair(49,37) end
   if cy>=-8 then paint(39) end
   if cy<-40.5 then paint(35) end
  end
 end
end
local function spire()
 if cy>=6 then
  if cy>=-19.5 then
   if cx>=106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
   if cx<117.66 then pair(57,52) else pair(52,57) end
   if cx<106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
  end
  if cx<118 then
   if cx<138 then pair(64,59) else pair(59,64) end
  end
  if cx>=106 then paint(58) end
  if cz<17 then pair(61,60) else pair(60,61) end
  if cx<106 then paint(58) end
  if cx>=118 then
   if cx<138 then pair(64,59) else pair(59,64) end
  end
  if cy<-19.5 then
   if cx>=106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
   if cx<117.66 then pair(57,52) else pair(52,57) end
   if cx<106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
  end
 end
 if cy<37.5 then
  if cx<118.16 then
   if cx<135.5 then pair(65,67) else pair(67,65) end
  end
  if cx<104.84 then pair(54,66) else pair(66,54) end
  if cx>=118.16 then
   if cx<135.5 then pair(65,67) else pair(67,65) end
  end
 end
 if cx>=104.34 then
  if cx<93 then pair(62,69) else pair(69,62) end
 end
 if cy>=14.34 then paint(53) end
 if cx<130.5 then pair(55,63) else pair(63,55) end
 if cy<14.34 then paint(53) end
 if cx<104.34 then
  if cx<93 then pair(62,69) else pair(69,62) end
 end
 if cy>=37.5 then
  if cx<118.16 then
   if cx<135.5 then pair(65,67) else pair(67,65) end
  end
  if cx<104.84 then pair(54,66) else pair(66,54) end
  if cx>=118.16 then
   if cx<135.5 then pair(65,67) else pair(67,65) end
  end
 end
 if cy<6 then
  if cy>=-19.5 then
   if cx>=106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
   if cx<117.66 then pair(57,52) else pair(52,57) end
   if cx<106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
  end
  if cx<118 then
   if cx<138 then pair(64,59) else pair(59,64) end
  end
  if cx>=106 then paint(58) end
  if cz<17 then pair(61,60) else pair(60,61) end
  if cx<106 then paint(58) end
  if cx>=118 then
   if cx<138 then pair(64,59) else pair(59,64) end
  end
  if cy<-19.5 then
   if cx>=106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
   if cx<117.66 then pair(57,52) else pair(52,57) end
   if cx<106.34 then
    if cx<90.5 then pair(56,68) else pair(68,56) end
   end
  end
 end
end
-- Draw west slalom / orange turning post in far-to-near street order.
local westOrder={75,74,73,71,70,72,76}
local function twin()
 if cx< -120 or cx> -6 or cy< -85 then
   if cx>=-131 and cx<=17 and cy>=-31 and cy<=151 then paint(72) end
   return
 end
 local i=1
 while i<=7 do
   local id=westOrder[i]
   local d=cy-world[id][9]
   if d<0 then break end
   if d<52 or id==72 then paint(id) end
   i=i+1
 end
 for j=7,i,-1 do
   local id=westOrder[j]
   if world[id][9]-cy<52 or id==72 then paint(id) end
 end
end
local function split()
 if cx<7 or cx>117 then return end
 if cy>=37 then
   if cy<46 then if cz<9 then pair(80,79) else pair(79,80) end end
   paint(78)
 elseif cy> -61 then
   if cz<9 then pair(80,79) else pair(79,80) end
 end
end
-- Project a moving window of the course onto the ground. Only the first
-- segment clips in the common case. Draw the stripe before the solids.
local accent=c(0x168c94)
local function ribbon(path,i)
 local cx,cy,rx,ry,rz,fx,fy,fz,tx,ty,tz=cx,cy,rx,ry,rz,fx,fy,fz,tx,ty,tz
 local a=path[i==1 and #path or i-1]
 local dx,dy=a[1]-cx,a[2]-cy
 local z=.035-cz
 local s=rx*dx+ry*dy+rz*z
 local t=tx*dx+ty*dy+tz*z
 local f=fx*dx+fy*dy+fz*z
 for j=1,5 do
   if i==44 and j>1 then break end
   a=path[i]
   dx,dy=a[1]-cx,a[2]-cy
   local x=rx*dx+ry*dy+rz*z
   local y=tx*dx+ty*dy+tz*z
   local d=fx*dx+fy*dy+fz*z
   if (f>.28 or d>.28) and (f<70 or d<70) then
     local u,v,q=x,y,d
     if f<.28 then
       local k=(.28-f)/(d-f)
       s,t,f=s+k*(x-s),t+k*(y-t),.28
     elseif q<.28 then
       local k=(.28-q)/(f-q)
       u,v,q=u+k*(s-u),v+k*(t-v),.28
     end
     local k,l=130/f,130/q
     local x1,y1,x2,y2=160+s*k,120+t*k,160+u*l,120+v*l
     if (x1>=0 or x2>=0) and (x1<320 or x2<320) and (y1>=0 or y2>=0) and (y1<240 or y2<240) then
       local a,b=x2-x1,y2-y1
       if j<4 and (q<40 or f<40) then
         local h=abs(a)>abs(b) and 0 or 1
         seg(x1+h,y1+1-h,x2+h,y2+1-h,0,320,0,240,255,accent)
         if j<3 then
           seg(x1-h,y1-1+h,x2-h,y2-1+h,0,320,0,240,255,accent)
         end
       end
       seg(x1,y1,x2,y2,0,320,0,240,255,j<4 and mint or accent)
       if j<3 and a*a+b*b>400 and i~=43 then
         local f=6/sqrt(a*a+b*b)
         a,b=a*f,b*f
         -- Choose a visible arrow position for long clipped legs.
         local m=.5
         if x1<0 or y1<0 or x1>319 or y1>239 then
           m=min(1,max(0,((160-x1)*a+(160-y1)*b)*f/36))
           m=.5+.5*m
         end
         local u,v=x1+(x2-x1)*m,y1+(y2-y1)*m
         if u>3 and u<317 and v>3 and v<237 then
           tri(u+a,v+b,u-a+b*.69,v-b-a*.69,u-a-b*.69,v-b+a*.69,solar)
         end
       end
     end
   end
   s,t,f=x,y,d
   i=i==#path and 1 or i+1
 end
end
-- Sky courts are slices of shared physical geometry. Each split plane is
-- in an empty street or on a wall seam. Emit the far side first in all poses.
local function portals(i,x)
  if cx<x then paint(i+1) else paint(i) end
  paint(i+2)
  if world[i+3][17]==4 then paint(i+3) end
  if cx<x then paint(i) else paint(i+1) end
end
local function lid(b)
  -- In y order: sill, pair of returns, sill, possible second pair, sill.
  local i,last=b.roof,b.last
  local k=i
  while k<=last and cy>=world[k][5] do
    if (k-i)%3==0 then paint(k) k=k+1
    else
      if cx<world[k][4] then pair(k+1,k) else pair(k,k+1) end
      k=k+2
    end
  end
  for j=last,k,-3 do
    paint(j)
    if j-1>=k then
      if cx<world[j-2][4] then pair(j-1,j-2) else pair(j-2,j-1) end
    end
  end
end
local function house(b)
  local x,y,d=b.x,b.y,b.d
  if cz<b.h then lid(b) end
  if cy>=y-d+.55 then portals(b.s,x) end
  if cy<=y+d-.55 then portals(b.n,x) end
  if cx<x then paint(b.e) else paint(b.w) end
  if b.shelf then paint(b.shelf) end
  if cx<x then paint(b.w) else paint(b.e) end
  if cy<y-d+.55 then portals(b.s,x) end
  if cy>y+d-.55 then portals(b.n,x) end
  if cz>=b.h then lid(b) end
end
local function row(b,t)
  if not t[2] then
    local a,c=b.x-cx,b.y-cy
    if abs(a)>73 or abs(c)>86 then return end
    local r=b.h*.5-cz
    local depth=fx*a+fy*c+fz*r
    local rad=b.d+7
    if depth< -rad or abs(rx*a+ry*c+rz*r)>depth*1.24+1.6*rad
       or abs(tx*a+ty*c+tz*r)>depth*.94+1.38*rad then return end
    house(b)
  else
    local j=2
    while j<=#t and world[t[j]][4]<cx do paint(t[j]) j=j+1 end
    for i=#t,j,-1 do paint(t[i]) end
  end
end
local function yard(b)
  if abs(b.x-cx)>111 then return end
  local a=b.rows
  local j=1
  while j<=#a and a[j].north<cy do
    if cy-a[j][1]<=91 then row(b,a[j]) end
    j=j+1
  end
  for i=#a,j,-1 do if a[i][1]-cy<=91 then row(b,a[i]) end end
end
local function works(blocks)
  if cx>=-48 then yard(blocks[1]) end
  if cx<48 then yard(blocks[3]) end
  yard(blocks[2])
  if cx>=48 then yard(blocks[3]) end
  if cx< -48 then yard(blocks[1]) end
end

local function scene(p,city,w)
 route=w and w.to
 active=route and w.course.path[w.cp][4]
 cx,cy,cz=p.x,p.y,p.z
 rx,ry,rz=p.rx,p.ry,p.rz
 local co,si=.866025404,.500000000 -- Sport 30 degrees
 if p.camCos then co,si=p.camCos,p.camSin
 elseif p.classic then co,si=.906307787,.422618262 end
 fx,fy,fz=co*p.fx+si*p.ux,co*p.fy+si*p.uy,co*p.fz+si*p.uz
 tx,ty,tz=si*p.fx-co*p.ux,si*p.fy-co*p.uy,si*p.fz-co*p.uz
 skybox()
 line=axis
 road(cx,cy,cz)
 if cy< -100 and fz<.86 then court(city.houses[cx< -48 and 1 or cx>48 and 3 or 2]) end
 if route and fz<.86 then ribbon(w.course.path,route) end
 local objs=city.items
 line=(rz>.07 or rz<-.07) and slant or axis
 world=objs
 -- District boundaries run through empty boulevards. The old city
 -- remains a single pass while the new blocks are outside draw range.
 count,coreStart=0,#objs+1
 if cy>= -77 and cy<7 then works(city.houses) end
 if cy> -149 then
 if cx>= -76 and cx<=-8 then
   if cx> -25.5 then
     if cy<16 then pair(51,50) else pair(50,51) end
   else rush() end
 end
 if cx>= -43 then twin() end
 if cx<73 and cx>=7 then
   if cx<24.5 then
     if cy>=-8 then paint(68) end
     if cx>=20 and cy<31 then paint(66) end
     paint(69)
     if cx>=20 and cy>=31 then paint(66) end
     if cy< -8 then paint(68) end
   else spire() end
 end
 if cx<51 then split() end
 centre()
 coreEnd=count
 if cx>=51 then split() end
 if cx< -43 then twin() end
 if cx< -76 then rush() end
 if cx>=73 then spire() end
 end
 if cy< -77 then coreEnd=0 works(city.houses) end
 render()
end

-- A hollow chevron sits just above the target, including climb waypoints.
-- When the target leaves the FOV it follows the bearing along the screen edge.
local function compass(node)
 local a,b,d=node[1]-cx,node[2]-cy,node[3]-cz
 local x,y=rx*a+ry*b+rz*d,tx*a+ty*b+tz*d
 local z=fx*a+fy*b+fz*d
 local dist=sqrt(a*a+b*b+d*d)
 if dist>2 then
   if z>0 and abs(x)<1.09*z and abs(y)<.56*z then
     local u,v=160+130*x/z,108+130*y/z
     tri(u-7,v-4,u,v-1,u,v+3,ink) tri(u+7,v-4,u,v-1,u,v+3,ink)
     tri(u-6,v-5,u+6,v-5,u,v+1,solar)
     tri(u-3,v-5,u+3,v-5,u,v-3,ink)
   else
     if z<0 then
       if abs(x)<.06*dist then x=dist end
       y=y*.28
     end
     local s=1/max(.0001,abs(x)/144,abs(y)/75)
     local u,v=160+x*s,120+y*s
     s=6/sqrt(x*x+y*y+.0001)
     x,y=x*s,y*s
     tri(u+1.4*x,v+1.4*y,u-x+y,v-y-x,u-x-y,v-y+x,ink)
     tri(u+x,v+y,u-.74*x+.66*y,v-.74*y-.66*x,u-.74*x-.66*y,v-.74*y+.66*x,solar)
   end
 end
 return floor(dist+.5)
end
local function hud(w,now)
 local p=w.p
 local flying=w.state==2
 -- Horizon-independent, fixed pilot reference.
 rect(151,119,6,3,ink) rect(164,119,6,3,ink)
 rect(152,120,5,1,cream) rect(164,120,5,1,cream)
 rect(159,119,3,3,ink) rect(160,120,1,1,cream)
 -- Radio-sized identifiers. No constant menus over the centre of view.
 if w.racing or w.resume then
   local node=w.course.path[w.to]
   local goal=w.course.path[w.cp]
   local dist=compass(node)
   rect(6,5,110,19,ink) tri(116,5,124,5,116,23,ink)
   rect(6,5,3,19,mint)
   text(13,7,w.course.clock(w.elapsed-w.start),small+cream)
   text(79,7,(goal[7]==1 and "LAP" or goal[7].."/"..w.course.total),small+mint)
   rect(204,5,110,19,ink) tri(196,5,204,5,204,23,ink)
   text(208,7,node[6],small+solar)
   text(279,7,(dist>99 and "99+" or dist.."m"),small+cream)
   if w.notice and w.elapsed<w.noticeEnd then
     rect(6,25,97,17,ink)
     text(12,26,w.notice,small+(w.alert and rose or mint))
   elseif w.best.label then
     rect(6,25,97,17,ink)
     text(12,26,"PB  "..w.best.label,small+sub)
   end
 else
 rect(6,5,106,19,ink) tri(111,5,121,5,111,23,ink)
 disc(18,14,6,mango) rect(11,14,14,1,ink) rect(11,17,14,1,ink)
 text(29,7,"AFTERGLOW",small+cream)
 rect(214,5,100,19,ink) tri(204,5,214,5,214,23,ink)
 text(p.classic and 215 or 223,7,p.classic and "WHOOP" or "SPORT",small+(p.classic and lilac or sport))
 rect(271,9,1,11,grid2)
 text(279,7,"x"..w.score,small+mango)
   if route and flying then compass(w.course.path[route]) end
 end
 local turtle=w.selected and w.arm~=1
 rect(130,5,60,19,ink)
 if turtle then text(140,7,"TURTLE",small+rose)
 elseif p.angle then text(144,7,"ANGLE",small+solar)
 else text(151,7,"AIR",small+mint) end
 if w.meter then
   -- Peak frame time helps distinguish a real 20 Hz cadence from an average.
   rect(213,26,101,18,ink)
   text(219,27,w.rate,small+cream)
   text(268,27,w.worst or "-- ms",small+((w.showSlow and mango) or sub))
 end
 if w.paused then
   rect(104,146,112,25,ink)
   rect(109,152,3,12,mango) rect(115,152,3,12,mango)
   text(132,151,"PAUSED",small+cream)
 elseif w.state==3 then
   local hot=w.arm==2
   local c=hot and solar or (w.settled and p.uz>0 and mint or rose)
   local title=w.blocked or (hot and "FLIP" or
      (w.settled and (p.uz<0 and "INVERTED" or "UPRIGHT") or (w.manual and "COAST" or "IMPACT")))
   rect(51,173,218,24,ink)
   tri(39,196,51,173,51,196,ink) tri(268,173,280,173,268,196,ink)
   rect(51,173,218,2,c)
   text(57,178,title,small+c)
   rect(143,180,1,11,grid2)
   text(154,178,w.hint,small+cream)
 elseif not flying then
   rect(44,173,232,24,ink)
   tri(32,196,44,173,44,196,ink) tri(275,173,287,173,275,196,ink)
   local c=w.blocked and rose or (w.arm==1 and solar or mint)
   rect(44,173,232,2,c)
   text(49,178,w.blocked or (w.localPad and "RESUME" or "< "..w.city.pads[w.pad][5].." >"),small+(w.blocked and rose or mango))
   text(143,178,w.hint,small+c)
   if w.hasPause and w.arm==0 and not w.armHeld and not w.selected and not w.localPad and (w.thr or 0)<.05 then
     rect(101,148,118,18,ink)
     text(108,150,"PAUSE  /  TUNING",small+sub)
   end
   if route and not w.resume then
     rect(88,26,120,18,ink)
     text(96,27,w.best.label and ("BEST   "..w.best.label) or "MERIDIAN  /  GATE 1",small+solar)
   end
 elseif w.selected then
   rect(112,36,96,18,ink)
   text(120,38,"FLIP LOCKED",small+solar)
 elseif w.hit and w.hit>0 and now-w.hit<42 then
   rect(103,36,114,18,ink)
   rect(103,36,3,18,mango)
   text(111,38,"HIT",small+mango)
   text(147,38,"ARMED",small+mint)
 elseif p.x< -178 or p.x>180 or p.y>110 or p.y< -253 or p.z>68 then
   rect(56,35,208,18,ink)
   text(64,37,"CITY LIMIT    /    TURN BACK",small+mango)
 elseif not w.racing and w.score>0 and now-w.tag<68 then
   rect(124,38,72,18,ink)
   text(131,40,(w.lastGate==6 or w.lastGate>=41) and "ROOF +1" or w.lastGate>=31 and "DOOR +1" or "GATE +1",small+mint)
 end
 local sp=sqrt(p.vx*p.vx+p.vy*p.vy+p.vz*p.vz)
 local t=floor((w.thr or 0)*100+.5)
 rect(6,213,91,21,ink) rect(109,213,102,21,ink) rect(223,213,91,21,ink)
 text(13,216,"ALT",small+sub) text(42,216,string.format("%.1fm",p.z),small+cream)
 text(116,216,"THR",small+sub) text(146,216,t.."%",small+cream)
 rect(182,221,22,4,grid1) if t>0 then rect(182,221,max(1,t*.22),4,mango) end
 text(230,216,"SPD",small+sub) text(258,216,floor(sp*3.6+.5).." km/h",small+cream)
end
local function draw(w,now)
 scene(w.p,w.city,w)
 hud(w,now)
end
return draw
