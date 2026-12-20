-- SOLIS 4.1.3 / first-person radio stick display. This is a read-only renderer.
-- Time is measured in 10 ms ticks. World units and camera angles are local to SIM.
local open,glow=...
local rgb,blit,rect,tri,clip,mask=lcd.RGB,lcd.drawBitmap,lcd.drawFilledRectangle,lcd.drawFilledTriangle,lcd.drawLineWithClipping,lcd.drawBitmapPattern
local floor,sin,cos,max,min,abs=math.floor,math.sin,math.cos,math.max,math.min,math.abs
local function R(x) return floor(x+.5) end
local function clamp(x,a,b) return max(a,min(x,b)) end
local function line(x,y,u,v,c)
  clip(R(x),R(y),R(u),R(v),0,319,0,239,SOLID,c)
end
local function halo(x,y,c)
  if x>-9 and x<329 and y>-9 and y<249 then mask(glow,R(x)-9,R(y)-9,c) end
end
local pale,black,scarlet=rgb(0xfffcf0),rgb(0x061225),rgb(0xff3e25)
local props={
 [0]={{'asteroid',72,66},{'sat6',74,45}},
 [1]={{'island',104,66}}, -- Aurora lake. The floe sprites are Cassini crystals.
 [2]={{'isleg',104,66}},
 [3]={{'pinebank',140,80},{'boat6',51,55}},
 [5]={{'apexPine',94,82},{'apexRock',78,56}},
 [6]={{'wood',95,178},{'jungle',120,54}},
 [7]={{'lampSide',134,117},{'lamp6',40,56}},
 [8]={{'blossom',124,104}},
 [9]={{'station',128,70},{'mile',34,68}},
 [11]={{'floe',91,53},{'asteroid',72,66}},
 [12]={{'alpine',84,124},{'cable6',48,57}},
 [13]={{'sandstone',92,118},{'balloon6',70,86}}
}
-- Atmosphere: surface glint, surface shadow, airborne particle, highlight.
local tint={
 [0]={0x86eaff,0x447bd4,0xb2eaff,0xffde99},
 [1]={0x89ffdd,0x124d63,0xddfffa,0x57e7dd},
 [2]={0xffdf56,0x493d1c,0xfff2a7,0xffed88},
 [3]={0xffcc75,0x264472,0xffe7ad,0xffdd88},
 [5]={0x884369,0x382345,0xffaf91,0xf8836c},
 [6]={0x97b438,0x253c1a,0xeafa76,0xf4ff6a},
 [7]={0xffba64,0x2d5291,0xffc567,0xff8b2c},
 [8]={0xcff8ff,0x3c94ed,0xffacd3,0xffdeed},
 [9]={0xeb5b45,0x501735,0xffbd86,0xffbc50},
 [11]={0xfce0ff,0x644d99,0xffdfec,0xcd9cff},
 [12]={0xffffff,0xa4cafe,0xf8ffff,0x8cbafd},
 [13]={0xfaac6e,0xa95749,0xffde92,0xffba5e}
}
local water={[1]=.31,[2]=.46,[3]=.16,[6]=.21,[7]=.18,[8]=.53,[11]=.06}
-- Pack only the rotated extent, keeping the pivot at the image centre.
local function extent(w,h,sn,dc)
  return w+2*math.ceil(sn*h-dc*w),h+2*math.ceil(sn*w-dc*h)
end
local function loadView(id)
  local v={sky={},art=props[id],ink={},id=id}
  for i=1,4 do v.ink[i]=rgb(tint[id][i]) end
  v.root='Sky/'..id..'/'
  v.step,v.total=0,7+#v.art
  for i=1,#v.art do
    local p=v.art[i]
    local w,h=p[2],p[3]
    local g={}
    g[5],g[6]=extent(w,h,0.086824088833,0.007596123494)
    g[7],g[8]=math.ceil(.42*w),math.ceil(.42*h)
    g[13],g[14]=extent(w,h,0.043577871374,0.001902650954)
    g[22],g[23]=extent(w,h,0.129409522551,0.017037086855)
    g[16],g[17]=math.ceil(.17*w),math.ceil(.17*h)
    g[20],g[21]=g[7]+2*math.ceil(.09*g[8]),g[8]+2*math.ceil(.09*g[7])
    v[i]=g
  end
  return v
end
-- Keep 0, both limits, and intermediate banks before any optional assets.
-- At full capacity every one of the original 25 bank positions is exact.
local angles={12,6,3,9,1,2,4,5,7,8,10,11}
local function banks(v,k)
  local a=v.sky
  local complete=true
  for j=k,k+1 do
    local n=angles[j]
    a[-n]=a[-n] or open(v.root..(12-n),202,146)
    a[n]=a[n] or open(v.root..(12+n),202,146)
    if not a[-n] or not a[n] then complete=false end
  end
  return complete
end
local function detail(v,i)
  local g,path=v[i],'Art/'..v.art[i][1]
  g[4]=g[4] or open(path..1,g[7],g[8])
  g[15]=g[15] or open(path..7,g[16],g[17])
  g[2]=g[2] or open(path..0,g[5],g[6])
  g[3]=g[3] or open(path..2,g[5],g[6])
  g[9]=g[9] or open(path..3,g[13],g[14])
  g[10]=g[10] or open(path..4,g[13],g[14])
  g[11]=g[11] or open(path..5,g[22],g[23])
  g[12]=g[12] or open(path..6,g[22],g[23])
  g[18]=g[18] or open(path..8,g[20],g[21])
  g[19]=g[19] or open(path..9,g[20],g[21])
  return g[2] and g[3] and g[4] and g[9] and g[10] and g[11] and g[12] and g[15] and g[18] and g[19]
end
local function advance(s,v)
  if v.wait then
    v.wait=v.wait-1
    if v.wait<=0 then v.wait=nil end
    return
  end
  local i,count=v.step+1,#v.art
  if i>v.total then
    -- Every optional index has an adjacent, verified anchor. Never cascade
    -- an empty side back to the level image. No I/O after committing.
    for n=-12,12 do
      if not v.sky[n] then
        v.sky[n]=v.sky[n%3==1 and n-1 or n+1]
      end
    end
    s.ready=true
    return
  end
  local ok,reason=true,"CHECK SKY"
  if i==1 then
    v.sky[0]=v.sky[0] or open(v.root..12,202,146)
    for j=1,count do
      local p,g=v.art[j],v[j]
      g[1]=g[1] or open(p[1],p[2],p[3])
      if not g[1] then ok,reason=false,"CHECK ART" end
    end
    if not v.sky[0] then ok,reason=false,"CHECK SKY" end
  elseif i<=3 then
    ok=banks(v,2*i-3)
  elseif i<=count+3 then
    ok=detail(v,i-3)
  else
    ok=banks(v,5+2*(i-count-4))
  end
  if not ok then
    -- Only re-open missing files. Bound both the SD work and the wait.
    -- A rejected Bitmap.open may yield a zero-size handle (checked by main).
    v.tries=(v.tries or 0)+1
    if v.tries==1 and not v.collected and collectgarbage then
      v.collected=true
      pcall(collectgarbage,"collect")
    end
    if i<=3 then
      if v.tries>=4 then
        s.assetError=reason
        v.sky={}
        for j=1,count do v[j]=nil end
      else
        v.wait=v.tries==1 and 1 or v.tries==2 and 4 or (collectgarbage and 8 or 38)
      end
      return
    elseif v.tries==1 then return end
  end
  v.tries,v.step=nil,i
end
local usage=getUsage or function() return 0 end
-- Projection basis. X and Y point right and down in the unbanked camera.
-- vx,vy is the terrain's vanishing point. near objects translate by 1/depth.
local vx,vy,cs,sn,height,side,travel,pace,clock
local function project(x,y)
  return vx+x*cs-y*sn,vy+x*sn+y*cs
end
local function stroke(x,y,u,v,c)
  clip(((vx+x*cs-y*sn+.5)//1),((vy+x*sn+y*cs+.5)//1),((vx+u*cs-v*sn+.5)//1),((vy+u*sn+v*cs+.5)//1),0,319,0,239,SOLID,c)
end
local function quad(x,y,u,v,i,j,k,l,c)
  local a,b=((vx+x*cs-y*sn+.5)//1),((vy+x*sn+y*cs+.5)//1)
  local d,e=((vx+u*cs-v*sn+.5)//1),((vy+u*sn+v*cs+.5)//1)
  local g,h=((vx+i*cs-j*sn+.5)//1),((vy+i*sn+j*cs+.5)//1)
  local m,n=((vx+k*cs-l*sn+.5)//1),((vy+k*sn+l*cs+.5)//1)
  -- Discard only faces fully beyond one edge, including the valley walls
  -- after they pass the eye. Never retire an object by its centre alone.
  if (a<0 and d<0 and g<0 and m<0) or (a>319 and d>319 and g>319 and m>319)
     or (b<0 and e<0 and h<0 and n<0) or (b>239 and e>239 and h>239 and n>239) then return end
  tri(a,b,d,e,g,h,c) tri(a,b,g,h,m,n,c)
end
local function strip(x,y,w,u,v,r,c)
  quad(x-w,y,x+w,y,u+r,v,u-r,v,c)
end
-- Feet and suspension eyes stay fixed on the same point through a LOD change.
-- Tilted images have transparent padding. Rotate around the anchor, not the centre.
local function sprite(v,i,x,y,w,hang)
  local group,a=v[i],v.art[i]
  if w<1.7 or abs(x)>280+w*.94 then return end
  local b,rw,rh=group[1],a[2],a[3]
  local k=min(580,(100*w/rw+.5)//1)
  local tilt,lean,ca=0,abs(v.lean),1
  -- Resolution depends on projected size only. Changing the bank cannot
  -- replace a distant filtered tree or roof with the full-detail sprite.
  local ref=rh
  if k<17 and group[15] then
    b,rw,rh=group[15],group[16],group[17]
    k=(100*w/rw+.5)//1
  elseif k<43 and group[4] then
    b,rw,rh=group[4],group[7],group[8]
    k=(100*w/rw+.5)//1
    local mid=group[sn<0 and 18 or 19]
    if lean>=5 and mid then
      ref=rh
      b,rw,rh=mid,group[20],group[21]
      tilt,ca=sn<0 and -.173648 or .173648,.984808
    end
  elseif lean>=3 then
    local neg=sn<0
    local key=lean>=10 and 11 or lean<6 and 9 or 2
    local img=group[neg and key or key+1]
    if not img and key~=2 then
      key=2
      img=group[neg and 2 or 3]
    end
    if img then
      b=img
      if key==2 then rw,rh,tilt,ca=group[5],group[6],.173648,.984808
      elseif key==9 then rw,rh,tilt,ca=group[13],group[14],.087156,.996195
      else rw,rh,tilt,ca=group[22],group[23],.258819,.965926 end
      if neg then tilt=-tilt end
    end
  end
  if not b or k<2 then return end
  local sw,sh=(rw*k*.01)//1,(rh*k*.01)//1
  if sw<1 or sh<1 then return end
  local arm=(tilt==0 and sh or ref*k*.01)*(hang and -.5 or .5)
  local u,h=vx+x*cs-y*sn,vy+x*sn+y*cs
  local xx=(u+arm*tilt-sw*.5+.5)//1
  local yy=(h-arm*ca-sh*.5+.5)//1
  if xx>=320 or yy>=240 or xx+sw<1 or yy+sh<1 then return end
  if k==100 then blit(b,xx,yy) else blit(b,xx,yy,k) end
end
-- World-space seeds. No allocation or random-number calls while flying.
local seed={}
for i=1,60 do
  local x=((i*89)%211-105)*.083
  seed[i]={x,(i*29.213)%53,(i*63%103)/103,(i*131%97)/97,(i%2==0 and 1 or -1)}
end
-- Fixed map coordinates. An undulating road is scenery, not a steering input.
-- Consecutive samples of a given world row always use the same lateral position.
local function bend(z)
  local t=travel+z
  return .83*sin(t*.052)+.29*sin(t*.086+.7)
end

-- Use one projected midpoint and two basis offsets for a whole wave.
local ripples={[1]=56,[2]=60,[3]=60,[6]=21,[7]=26,[8]=24,[11]=27}
local function ground(v)
  local lake=water[v.id]
  if not lake then return end
  local beamx=lake*147
  local light,dark,glint=v.ink[1],v.ink[2],v.ink[4]
  local c,s=cs,sn
  local ox,oy=vx+.5,vy+.5
  local T=travel%32
  local motion=pace*.016
  local altitude,offset=height,side
  for i=1,ripples[v.id] do
    local p=seed[i]
    local z=.78+(p[2]-T)%32
    local k=144/z
    local u,h=(p[1]-offset)*k,altitude*k
    local x,y=ox+u*c-h*s,oy+u*s+h*c
    if x>-27.5 and x<348.5 and y<233.5 and u<250 and u>-250 then
      local l=(.07+p[3]*.37)*k
      local dx,dy=l*c,l*s
      local beam=abs(u-beamx)<14+h*.34
      local col=(beam and p[4]>.16 or p[4]>.87) and light or dark
      clip((x-dx)//1,(y-dy)//1,(x+dx)//1,(y+dy)//1,0,319,0,239,SOLID,col)
      if z<10 and i%3==1 and abs(u)>35 then
        local tail=motion/(z+motion)
        clip(x//1,y//1,(x+(ox-x)*tail)//1,(y+(oy-y)*tail)//1,0,319,0,239,SOLID,col)
      end
      if beam and l>2.7 then
        x,y=x-2*s,y+2*c
        clip((x-.3*dx)//1,(y-.3*dy)//1,(x+.6*dx)//1,(y+.6*dy)//1,0,319,0,239,SOLID,glint)
      end
    end
  end
end

local ring={}
for j=0,16 do ring[j]={cos(j*.39269908),sin(j*.39269908)} end
local panel,alloy,aqua=rgb(0x101c40),rgb(0x354773),rgb(0x69ecff)

local function portal(x,y,k)
  local ox,oy=project(x,y)
  ox,oy=ox+.5,oy+.5
  local c,s=cs*5.1*k,sn*5.1*k
  local a,b=(ox+c)//1,(oy+s)//1
  local e,f=(ox+1.106*c)//1,(oy+1.106*s)//1
  for j=1,16 do
    local p=ring[j]
    local m,n=p[1],p[2]
    local u,v=m*c-n*s,m*s+n*c
    local g,h=(ox+u)//1,(oy+v)//1
    local i,l=(ox+u*1.106)//1,(oy+v*1.106)//1
    local col=j%2==0 and alloy or panel
    if not ((a<0 and g<0 and i<0 and e<0) or (a>319 and g>319 and i>319 and e>319)
       or (b<0 and h<0 and l<0 and f<0) or (b>239 and h>239 and l>239 and f>239)) then
      tri(a,b,g,h,i,l,col) tri(a,b,i,l,e,f,col)
      clip(a,b,g,h,0,319,0,239,SOLID,j%4==2 and pale or aqua)
    end
    if j%4==1 and k>6 then halo(a,b,aqua) end
    a,b,e,f=g,h,i,l
  end
end

-- Lacquered gates. Posts, stone shoes, lintel and rope are separate geometry.
local verm,red,under,gilt,sun,post=rgb(0xe93322),rgb(0x9b1422),rgb(0x3c1223),rgb(0xffbe4b),rgb(0xff6f3e),rgb(0x0b1a32)
local function gate(x,y,k)
  local w=4.54*k
  local top=y-7.75*k
  if k<5.4 then
    stroke(x-w,top,x-w,y,red) stroke(x+w,top,x+w,y,red)
    stroke(x-w*1.3,top,x+w*1.3,top,red)
    stroke(x-w,top+k,x+w,top+k,verm)
    return
  end
  for sign=-1,1,2 do
    local a=x+sign*w
    local b=a-sign*k*.43
    local lo=y-k*.92
    if abs(a)<305+.72*k then
      strip(b,top,k*.30,a,y,k*.36,under)
      strip(b,top,k*.24,a,y,k*.27,verm)
      stroke(b+.16*k,top,a+.21*k,lo,sun)
      strip(a,lo,k*.38,a,y,k*.42,post)
      stroke(a-.4*k,lo,a+.4*k,lo,gilt)
      stroke(a-.24*k,y+.39*k,a+.32*k,y+.39*k,red)
      stroke(a-.19*k,y+.71*k,a+.18*k,y+.71*k,sun)
    end
  end
  if k>112 then return end
  strip(x,top+.96*k,4.54*k,x,top+1.34*k,4.54*k,verm)
  stroke(x-4.54*k,top+.96*k,x+4.54*k,top+.96*k,sun)
  strip(x,top-.08*k,5.19*k,x,top+.47*k,5.15*k,verm)
  strip(x,top-.38*k,5.35*k,x,top-.08*k,5.26*k,post)
  for s=-1,1,2 do
    local a,b=x+s*5.26*k,x+s*5.91*k
    quad(a,top-.38*k,b,top-.67*k,b-s*.13*k,top-.20*k,a,top+.08*k,post)
    stroke(x,top+.23*k,a,top+.23*k,gilt)
    if k>6 then
      stroke(x,top+1.96*k,x+3.6*k*s,top+1.35*k,gilt)
      for j=1,2 do
        local u=x+s*1.22*j*k
        stroke(u,top+(1.96-j*.20)*k,u+.09*k,top+(2.31-j*.20)*k,pale)
      end
    end
  end
  strip(x,top+.15*k,k*.33,x,top+1.12*k,k*.33,under)
  stroke(x,top+.38*k,x,top+.89*k,gilt)
end
-- Sakura. Gently staggered islets, torii and their reflections share one plane.
local sakDeep,sakFoam,sakReflection,sakRim=rgb(0x061e46),rgb(0x52c9f6),rgb(0xbc73ba),rgb(0x123b79)
local function blossomBay(v)
  local row=floor(travel/8)
  for i=11,1,-1 do
    local n=row+i
    local z=i*8-travel%8
    if z>.46 then
      local k=144/z
      local x,y=(bend(z)-side)*k,height*k
      if n%5==2 then
        gate((.63*bend(z)-side)*k,y,k)
      elseif z>.63 then
        local d=n%2==0 and 1 or -1
        local w=(6.5+(n*7%17)*.31)*k*min(1,(88-z)*.066)
        local u=x+d*max(8.7+(n*11%17)*.33,4.55+.5*w/k)*k
        if abs(u)<250+w then
          strip(u-.052*w,y-.037*w,.46*w,u+.036*w,y+.028*w,.53*w,sakDeep)
          if w>24 then
            stroke(u-.52*w,y+.03*w,u+.51*w,y+.03*w,sakFoam)
            stroke(u-.31*w,y+.075*w,u+.27*w,y+.075*w,sakRim)
            stroke(u-.23*w,y+.128*w,u+.10*w,y+.128*w,sakReflection)
          end
          if n%4<=1 then
            sprite(v,1,u+d*.31*w,y-.014*w,(.53+.12*(n%3))*w)
          end
          sprite(v,1,u-d*.075*w,y+.024*w,.83*w)
        end
      end
    end
  end
end
-- Canopy. Each river bend is part of one uninterrupted ribbon. Paired vertices
-- serve the ledge, roots and waterline. Plants grow from the high side.
local jungleBed,jungleMoss,jungleSeam,jungleShade=rgb(0x09271e),rgb(0x13331e),rgb(0x53863e),rgb(0x051c19)
local function rainforest(v)
  local row=floor(travel/10)
  local phase=travel%10
  for dir=-1,1,2 do
    local px,ph=0,0
    local A,B,C,D,E,F
    local c,s,ox,oy=cs,sn,vx+.5,vy+.5
    for i=7,0,-1 do
      local z=i*10-phase
      local n=row+i
      local k=144/max(z,1.1)
      local t=n*10
      local shift=1.23*sin(.082*t)+.66*sin(.21*t+.55)
      local edge=7.35+1.44*sin(.147*t+dir)+1.06*cos(.072*t+2*dir)
      local x=(shift+dir*edge-side)*k
      local y=height*k
      local h=y-(.38+.17*sin(t*.38+dir))*k
      if z<1.1 then
        local f=(1.1-z)/10
        local ratio=f*(z+10)/1.1
        x=x*(1-f)+px*ratio
        h=h*(1-f)+ph*ratio
      end
      -- Only three projected vertices per side and row. Adjacent faces
      -- share the same rounded waterline, bank and outer edge coordinates.
      local l,m=ox+x*c-h*s,oy+x*s+h*c
      local a,b=(l-(y-h)*s)//1,(m+(y-h)*c)//1
      local d,e=l//1,m//1
      local g,j=(l+dir*12*k*c)//1,(m+dir*12*k*s)//1
      if i<7 and not ((a<0 and A<0 and d<0 and C<0 and g<0 and E<0)
        or (a>319 and A>319 and d>319 and C>319 and g>319 and E>319)) then
        tri(A,B,C,D,d,e,jungleBed) tri(A,B,d,e,a,b,jungleBed)
        tri(C,D,E,F,g,j,jungleMoss) tri(C,D,g,j,d,e,jungleMoss)
        if z<31 then
          clip(A,B,a,b,0,319,0,239,SOLID,jungleShade)
          clip(C,D,d,e,0,319,0,239,SOLID,jungleSeam)
        end
      end
      A,B,C,D,E,F=a,b,d,e,g,j
      if z>1.1 then
        local q=((n*17+dir*8)%31)/31
        local f=((n*7+dir*9)%23)/23
        local fade=min(1,(70-z)*.076)
        local w=(8.2+8.2*q)*k*fade
        local u=x+dir*w*.355
        if abs(u)<244+w then
          if f<.48 then
            local span=(3.65+3.52*q)*k*fade
            sprite(v,1,x+dir*(1.75+4.65*f)*k,h+.18*k,span)
          end
          sprite(v,2,u,h+.21*k,w)
          if z<32 then
            local a=x-dir*.36*k
            stroke(a-1.85*k,y+.24*k,a+1.27*k,y+.24*k,jungleShade)
            stroke(a-1.21*k,y+.43*k,a+.9*k,y+.43*k,jungleMoss)
          end
        end
      end
      px,ph=x,h
      if z<=1.1 then break end
    end
  end
end

local packEdge,packLight,packWhite=rgb(0x565898),rgb(0x9996d7),rgb(0xe5ceff)

-- Project an ice shelf once, reuse its front edge for the coloured rim.
local function raft(x,z,w,d,bright)
  local k=144/(z+d)
  local l=144/max(.85,z-d)
  local u,a=x*k,height*k
  local b,e=x*l,height*l
  local r,t=k*w,l*w*.79
  if abs(u)>260+r and abs(b)>260+t then return end
  strip(u,a,r,b,e,t,bright and packWhite or packLight)
  if z<27 then
    strip(b,e,t,b,e+.14*l,t*.92,packEdge)
    stroke(u-r,a,u+r,a,packWhite)
  end
end
local function glacier(v)
  local row=floor(travel/8)
  local phase=travel%8
  for i=10,0,-1 do
    local z=8*i-phase
    local n=row+i
    local dir=n%2==0 and 1 or -1
    local f=(n*29%17)*.0625
    if z>.38 then
      local k=144/z
      local q=bend(z)-side
      local x=q+dir*(7.7+f*5.65+1.25*sin(n*2.63))
      local fade=min(1,(80-z)*.06)
      local span=(5.9+f*4.6+1.18*sin(n*1.55))*fade
      if abs(x*k)<245+span*k and n%7~=4 then
        if z<55 then raft(x,z,span*.62,1.08+.33*f,false) end
        if n%5==3 then
          sprite(v,1,(x+.34*span*dir)*k,(height-.07)*k,.65*span*k)
        end
        sprite(v,1,x*k,(height+.10)*k,span*k)
        if z<43 then
          local u,b=x*k,(height+.56)*k
          stroke(u-.22*span*k,b,u+.17*span*k,b,packLight)
          stroke(u-.12*span*k,b+.38*k,u+.26*span*k,b+.38*k,packEdge)
        end
      end
      if n%5==0 then sprite(v,2,(q-dir*6.7)*k,(height-9-f*4)*k,2.7*fade*k) end
    end
    -- Separate patches in the open channel. Rows pass below the near plane.
    if i<5 then
      local t=z+3.7
      local x=dir*(.55+(n*13%11)*.39)-side
      if t>.85 and abs(x*144/t)<310+f*85 then raft(x,t,.37+f*.94,.39+.53*f,n%4==0) end
      if z>.62 and n%3~=1 then raft(-dir*(4+f*4.7)-side,z,.68+f,.64+f*.52,false) end
    end
  end
end


-- Shared surveyed road and ski course. Each section reuses the exact integer
-- vertices of its neighbour. All marks are anchored to world rows.
local rdAsphalt,rdPaint,rdDiv,rdRim=rgb(0x1a0c20),rgb(0xf7865c),rgb(0xffab39),rgb(0x491124)
local rdIce,rdMist,rdBlue,rdSteel=rgb(0xdff0ff),rgb(0xccdffc),rgb(0x92bcfa),rgb(0x183663)
local rdTar,rdPatina,rdScarlet=rgb(0x271323),rgb(0x95202a),rgb(0xff3e25)
local rdRock,rdShale,rdSun=rgb(0x651529),rgb(0x370e28),rgb(0xea4030)
local rdGlass=rgb(0x7faeff)
local function fastRoad(v)
  local snow=v.id==12
  local fill,edge,w,step=rdAsphalt,rdPaint,4.12,3.5
  if snow then fill,edge,w,step=rdMist,rdGlass,.23,4.5 end
  local row=travel//step
  local z=step*11-travel%step
  local X,Y=(vx+.5)//1,(vy+.5)//1
  local l,t,r,b=X,Y,X,Y
  local L,T,U,V=l,t,r,b
  local dx,dy=0,0
  for i=11,0,-1 do
    if z<1.45 then z=1.45 end
    local q=travel+z
    local k=144/z
    local u=(.83*sin(q*.052)+.29*sin(q*.086+.7)-side)
    if snow then u=u+.76*sin(q*.14)+.22*sin(q*.24) end
    local h,j=cs*k,sn*k
    local x,y=vx+u*h-height*j+.5,vy+u*j+height*h+.5
    local a,c,d,e=(x-w*h)//1,(y-w*j)//1,(x+w*h)//1,(y+w*j)//1
    if not snow then
      -- Narrow rust-red shoulders remain continuous through every bend.
      local A,B,C,D=(x-4.56*h)//1,(y-4.56*j)//1,(x+4.56*h)//1,(y+4.56*j)//1
      tri(L,T,l,t,a,c,rdRim) tri(L,T,a,c,A,B,rdRim)
      tri(U,V,r,b,d,e,rdRim) tri(U,V,d,e,C,D,rdRim)
      L,T,U,V=A,B,C,D
      fill=(row+i)%2==0 and rdTar or rdAsphalt
    end
    tri(l,t,r,b,d,e,fill) tri(l,t,d,e,a,c,fill)
    clip(l,t,a,c,0,319,0,239,SOLID,edge)
    clip(r,b,d,e,0,319,0,239,SOLID,edge)
    if not snow then
      if (row+i)%2==0 then
        local m,n=.091*h,.091*j
        local A,B,C,D=(x-m)//1,(y-n)//1,(x+m)//1,(y+n)//1
        local E,F,G,H=(X-dx)//1,(Y-dy)//1,(X+dx)//1,(Y+dy)//1
        tri(E,F,G,H,C,D,rdDiv) tri(E,F,C,D,A,B,rdDiv)
      end
      X,Y,dx,dy=x,y,.091*h,.091*j
      if i<8 then
        local s=(row+i)%2==0 and 1 or -1
        local p=s*(1.1+(row+i)*7%13*.16)
        local f,g=(u+p)*k,height*k
        local m=z/(z+.55)
        stroke(f,g,f*m,g*m,rdRim)
        if L>1 and L<317 and T<237 then rect(L-1,T,2,1,rdPaint) end
        if U>1 and U<317 and V<237 then rect(U-1,V,2,1,rdPaint) end
      end
    end
    l,t,r,b=a,c,d,e
    if z<=1.45 or height*k>199 then break end
    z=z-step
  end
  if snow then
    -- Far trees form the left ridge beyond the lift corridor.
    local phase=travel%5
    row=travel//5
    for i=14,1,-1 do
      local z=i*5-phase
      if z>1.2 then
        local n=row+i
        local k=144/z
        local var=n*11%17*.0625
        local y=height*k
        local u=.83*sin(n*.26)+.29*sin(n*.43+.7)-side
        local s=n%2==1 and -1 or 1
        local x=(s<0 and -14-var*4-side or u+5.45+var*4.3)*k
        local w=(3.35+var*2.35)*k*min(1,(70-z)*.08)
        if i<=8 and y<190 then
          local a=(u+s*(1.63+var))*k
          local b=a+s*(6+var*3)*k
          local p,q=cs*k,sn*k
          local ox,oy=vx-y*sn+.5,vy+y*cs+.5
          local A,B=(ox+a*cs)//1,(oy+a*sn)//1
          local C,D=(ox+b*cs+(.88+var)*q)//1,(oy+b*sn-(.88+var)*p)//1
          local E,F=ox+b*cs+s*4*p+1.04*q,oy+b*sn+s*4*q-1.04*p
          tri(A,B,C,D,E//1,F//1,rdBlue)
          tri(A,B,E//1,F//1,(E-.42*s*p-.61*q)//1,(F+.61*p-.42*s*q)//1,rdMist)
          clip(A,B,C,D,0,319,0,239,SOLID,rdIce)
        end
        if abs(x)<248+w*.74 then
          if i<=7 then
            local a,b=vx+x*cs-y*sn+.5,vy+x*sn+y*cs+.5
            local p,q=w*cs,w*sn
            tri((a-.23*p)//1,(b-.23*q)//1,(a+.22*p)//1,(b+.22*q)//1,
                (a+.89*p-.17*q)//1,(b+.89*q+.17*p)//1,rdMist)
          end
          sprite(v,1,x,y,w)
        end
        if n%5==2 then
          local p,q=cs*k,sn*k
          local ox,oy=vx+u*p-height*q+.5,vy+u*q+height*p+.5
          for d=-1,1,2 do
            local a,b=ox+d*3.55*p,oy+d*3.55*q
            local x,y=a+2.17*q,b-2.17*p
            local A,B=x//1,y//1
            local C,D=(x+d*.76*p-.09*q)//1,(y+d*.76*q+.09*p)//1
            local E,F=(x+d*.76*p-.9*q)//1,(y+d*.76*q+.9*p)//1
            local col=d<0 and rdScarlet or rdSteel
            clip(a//1,b//1,A,B,0,319,0,239,SOLID,black)
            tri(A,B,C,D,E,F,col)
            tri(A,B,E,F,(x-.83*q)//1,(y+.83*p)//1,col)
          end
        end
      end
    end
    -- Parallel haul ropes and hanger eyes share the same straight world axes.
    local rail,top=-8.15-side,height-10.4
    local nearArm,farArm=rail+1.65,rail-1.65
    stroke(0,0,nearArm*72,top*72,rdSteel)
    stroke(0,0,farArm*72,top*72,rdSteel)
    -- Merge the tower and cabin rows far to near, so a cabin passing
    -- a mast always occludes the correct side of it.
    local left=58+(3-clock*2.15-travel)%29
    local right=58+(13+clock*2.15-travel)%29
    local pole=75-travel%25
    for i=1,9 do
      if left>pole or right>pole then
        local z,arm
        if left>right then z,arm=left,farArm left=left-29
        else z,arm=right,nearArm right=right-29 end
        if z<3 then break end
        local k=144/z
        sprite(v,2,arm*k,top*k,2.72*k*min(1,(87-z)*.10),true)
      else
        local z=pole
        if z<3 then break end
        pole=pole-25
        local k=144/z
        local x,y,t=rail*k,height*k,top*k
        strip(x,y,.21*k,x,t+.24*k,.12*k,rdSteel)
        strip(x,t,1.87*k,x,t+.37*k,1.82*k,rdSteel)
        if z<44 then
          stroke(x+.095*k,y,x+.075*k,t+.38*k,rdBlue)
          stroke(x-1.65*k,t,x-1.65*k,t+.44*k,black)
          stroke(x+1.65*k,t,x+1.65*k,t+.44*k,black)
          stroke(x,t+1.64*k,x-1.65*k,t+.26*k,rdSteel)
          stroke(x,t+1.64*k,x+1.65*k,t+.26*k,rdSteel)
          strip(x,y,.46*k,x,y-.48*k,.42*k,rdBlue)
        end
      end
    end
  else
    -- Outcrops recede on the far side of both verges. Four shared corners
    -- define each return wall so a bank cannot separate the lit face.
    local row=travel//30
    for i=4,1,-1 do
      local z=i*30-travel%30
      if z>1 then
        local n=row+i
        local s=n%2==0 and 1 or -1
        local var=n*7%13*.08
        local u=(13.1+4*var)*s-side
        local k,j=144/z,144/(z+5+var)
        local a,c=u+1.85*s,u+(6.2+var*3.4)*s
        local top=height-(2.9+3.2*var)*min(1,(120-z)*.05)
        if abs(u*j)<266 then
          quad(u*k,height*k,a*k,top*k,c*k,top*k,(c+1.8*s)*k,height*k,rdShale)
          quad(u*j,height*j,a*j,top*j,a*k,top*k,u*k,height*k,s<0 and rdPatina or rdRim)
          if top>0 then quad(a*k,top*k,c*k,top*k,c*j,top*j,a*j,top*j,rdRock) end
          stroke(a*k,top*k,c*k,top*k,rdRock)
          stroke(a*k,top*k,a*j,top*j,rdSun)
          if z<61 then
            local p,h=(a+u)*.5,(height+top)*.5
            stroke(p*k,h*k,p*j,h*j,rdSun)
            stroke(p*k,h*k,(c+.9*s)*k,h*k,rdRock)
            stroke(a*k,top*k,u*k,height*k,rdRock)
            local f,g=a*.75+u*.25,top*.75+height*.25
            stroke(f*k,g*k,(c+.45*s)*k,g*k,rdRock)
            stroke(f*k,g*k,f*j,g*j,s<0 and rdPatina or rdRock)
            local notch=a+s*(.88+var)
            quad(notch*k,top*k,(notch+.43*s)*k,top*k,(notch-.6*s)*k,h*k,(notch-1.18*s)*k,h*k,rdRim)
            stroke(notch*k,top*k,(notch-1.18*s)*k,h*k,rdPatina)
          end
        end
      end
    end
    for i=1,8 do
      local z=1.5+(i*4.85-travel)%38.8
      local k=144/z
      local s=i%2==0 and 1 or -1
      local x=(s*(5.45+i*5%9*.61)-side)*k
      if abs(x)<245 then
        stroke(x,height*k,x+s*.31*k,height*k-1,i%3==0 and rdPatina or rdRim)
      end
    end
    local z=(64-travel)%128
    if z>1.2 then
      local k=144/z
      local q=travel+z
      local x=(.83*sin(q*.052)+.29*sin(q*.086+.7)-side-10.3)*k
      sprite(v,1,x,height*k,9.4*k*min(1,(128-z)*.05))
    end
    local x,y,last=0,0,nil
    local h=height-5.7
    for i=7,0,-1 do
      local z=i*16-travel%16
      local q=travel+z
      local u=.83*sin(q*.052)+.29*sin(q*.086+.7)-side+6.72
      if z<=.8 then
        stroke(x,y,(u+(last-u)*(.8-z)/16)*180,h*180,black)
        break
      end
      local k=144/z
      stroke(x,y,u*k,h*k,black)
      x,y,last=u*k,h*k,u
      if x<258+.84*k then
        stroke(x,height*k,x,y,black)
        stroke(x-.84*k,y+.25*k,x+.84*k,y+.25*k,black)
        if k>8 then
          stroke(x+1,height*k,x+1,y,black)
          stroke(x+.55*k,y+.27*k,x+.55*k,y,rdPaint)
          stroke(x-.55*k,y+.27*k,x-.55*k,y,rdPaint)
        end
      end
    end
    for i=1,0,-1 do
      local z=i*72+(24-travel)%72
      if z>1 then
        local q=travel+z
        local k=144/z
        local x=(.83*sin(q*.052)+.29*sin(q*.086+.7)-side+4.99)*k
        sprite(v,2,x,height*k,1.65*k)
      end
    end
  end
end


-- The stream, banks and skyline share each projected cross-section.
-- Anchor the samples in world space; only the cut at the eye is interpolated.
local vaSun={rgb(0x231335),rgb(0x281638),rgb(0x2d1a3c),rgb(0x321d40),rgb(0x372043),rgb(0x3e2348),rgb(0x44264c),rgb(0x4b2951),rgb(0x522c56),rgb(0x582e5a),rgb(0x5e305e),rgb(0x633261),rgb(0x693465),rgb(0x6f3868),rgb(0x743c6a),rgb(0x7a3f6d),rgb(0x804370),rgb(0x864673),rgb(0x8b4a76),rgb(0x904e7a),rgb(0x96517d)}
local vaShade={rgb(0x0d1029),rgb(0x10112b),rgb(0x12122e),rgb(0x151230),rgb(0x181332),rgb(0x1c1536),rgb(0x20163a),rgb(0x25183e),rgb(0x291a42),rgb(0x2f1c47),rgb(0x361f4c),rgb(0x3c2251),rgb(0x422456),rgb(0x48265a),rgb(0x4d295e),rgb(0x522c62),rgb(0x582e66),rgb(0x5f3269),rgb(0x66356c),rgb(0x6c3870),rgb(0x733c73)}
local vaBank={rgb(0x33163c),rgb(0x3c193e),rgb(0x441c40),rgb(0x4c2043),rgb(0x552345),rgb(0x5d2645),rgb(0x652846),rgb(0x6d2a46),rgb(0x752d46),rgb(0x792f46),rgb(0x7d3046),rgb(0x813245),rgb(0x853445),rgb(0x893546),rgb(0x8e3648),rgb(0x92384a),rgb(0x96394b),rgb(0x9c3f4c),rgb(0xa2454e),rgb(0xa94b50),rgb(0xaf5151)}
local vaShelf={rgb(0x180f2a),rgb(0x1c102e),rgb(0x201231),rgb(0x241334),rgb(0x281438),rgb(0x2b1439),rgb(0x2e153a),rgb(0x30163b),rgb(0x33163c),rgb(0x3c193e),rgb(0x441c40),rgb(0x4c2043),rgb(0x552345),rgb(0x5d2645),rgb(0x652846),rgb(0x6d2a46),rgb(0x752d46),rgb(0x792f46),rgb(0x7d3046),rgb(0x813245),rgb(0x853445)}
local vaIce,vaRose,vaDust,vaGold,vaGlow=rgb(0xffb0bd),rgb(0xe76384),rgb(0xe37352),rgb(0xff9652),rgb(0xffda75)
local function vaWater()
  local h,b=height,side
  for i=1,10 do
    local k=144/(2+(i*8.43-travel)%22)
    local x,y=(i*7%9-4-b)*k,h*k
    local w=.78+k*.14
    stroke(x-w,y,x+w,y,i%3==1 and vaRose or vaIce)
  end
end
local function vaRiver()
  local ox,oy,co,si,h,b=vx+.5,vy+.5,cs,sn,height,side
  local row,ph=travel//4.5,travel%4.5
  local l,t,r,u,X,W
  for i=11,0,-1 do
    local z,n=i*4.5-ph,(row+i)*4.5
    local x=(1.36*sin(n*.18)+.81*sin(n*.37+1)+.52*sin(n*.087))*min(1,(49.5-z)*.056)-b
    local w=.36+.12*sin(n*.51)
    if z<=1 then
      local f=(1-z)/4.5
      x,w,z=x+(X-x)*f,w+(W-w)*f,1
    end
    local k=144/z
    local c,s=co*k,si*k
    local a,d=ox+c*x-s*h,oy+s*x+c*h
    local L,T,R,U=(a-c*w)//1,(d-s*w)//1,(a+c*w)//1,(d+s*w)//1
    if l then
      tri(l,t,r,u,L,T,vaGold) tri(r,u,L,T,R,U,vaGold)
      clip(l,t,L,T,0,319,0,239,SOLID,vaGlow)
    else
      clip(ox//1,oy//1,L,T,0,319,0,239,SOLID,vaGold)
    end
    if z==1 then break end
    l,t,r,u,X,W=L,T,R,U,x,w
  end
end
local function vaHoodoos(v)
  local row,ph,h,b=travel//8,travel%8,height,side
  for i=11,1,-1 do
    local n,z=row+i,i*8-ph
    if z>1 then
      local dir=n%2==0 and 1 or -1
      local k=144/z
      local g=min(1,(88-z)*.058)*k
      local m=n*13%37/37
      do
        local x=(dir*(6.9+11.6*(n*41%67)/67)-b)*k
        local y,w=(h-.74)*k,(5.8+5.1*m)*g
        if abs(x)<235+w*.62 then
          if z<38 then
            strip(x,y-.075*w,.4*w,x-.28*w,y+.047*w,.46*w,vaShelf[5])
          end
          if n%4~=1 then sprite(v,1,x+dir*.56*w,y-.07*w,.69*w) end
          sprite(v,1,x,y,w)
        end
      end
      if n%3~=2 then
        local x=(-dir*(4+14*((n*18+41)%61)/61)-b)*k
        local y=(h-10.5-14*((n*29+6)%41)/41)*k
        if y>-185 then sprite(v,2,x,y,(4.2+1.8*m)*g) end
      end
    end
  end
end
local function fastValley(v)
  local apex=v.id==5
  if apex then vaWater() else vaRiver() end
  local ox,oy,co,si,h,b=vx+.5,vy+.5,cs,sn,height,side
  local step=apex and 9.5 or 9
  local row,ph=travel//step,travel%step
  for dir=-1,1,2 do
    local l,t,r,u,p,q,X,A,B,D,E
    local low=apex and vaShade or vaBank
    local high=apex and vaSun or vaShelf
    local rim=apex and vaRose or vaDust
    for i=6,0,-1 do
      local n,z=row+i,i*step-ph
      local a=sin(n*1.27+dir*.91)
      local m=sin(n*.79+dir*1.2)
      local j=sin(n*2.64+dir)
      local bend=1.68*sin(n*.41)+.75*sin(n*.73+.71)
      local x,y,d,e,f
      if apex then
        x=dir*max(4.72,dir*bend+4.52+1.01*a+.77*m+.42*j)-b
        y=x+dir*(5.18-.83*a)
        d=h-4.45-1.4*m-1.2*a-.77*j
        e=x+dir*(14.5+4*m)
        f=d-3.97-2.3*j
      else
        x=dir*max(4.48,5.6+1.01*a+.77*m+.42*j+.41*bend*dir)-b
        y=x+dir*.85
        d=h-.61-.19*m
        e=x+dir*(17+2.2*m)
        f=h-1.5-.51*j
      end
      local x0,y0,d0,z0=x,y,d,z
      -- Only clip where even the most banked corner cannot see the bank.
      -- Interpolate in world space to keep the last segment motionless.
      local cut=z<=dir*x*.53
      if cut then
        local w=(dir*x*.53-z)/(step+(x-X)*dir*.53)
        x,y,d,e,f=x+(X-x)*w,y+(A-y)*w,d+(B-d)*w,e+(D-e)*w,f+(E-f)*w
        z=z+w*step
      end
      local k=144/z
      local c,s=co*k,si*k
      local L,T=(ox+c*x-s*h)//1,(oy+s*x+c*h)//1
      local R,U=(ox+c*y-s*d)//1,(oy+s*y+c*d)//1
      local P,Q=(ox+c*e-s*f)//1,(oy+s*e+c*f)//1
      if l then
        local depth=1+((z+1)*.4)//1
        local col=low[depth]
        tri(l,t,r,u,L,T,col) tri(r,u,L,T,R,U,col)
        col=high[depth]
        tri(r,u,p,q,R,U,col) tri(p,q,R,U,P,Q,col)
        if not apex or dir==1 and a+m>-.25 then clip(r,u,R,U,0,319,0,239,SOLID,rim) end
        if z<31 then
          if apex then
            local jx,jy=(r*2+l)//3,(u*2+t)//3
            -- Secondary facets and plants are pinned half way between the same knots.
            tri(jx,jy,(R*3+r)//4,(U*3+u)//4,r,u,high[depth+4])
            local dz=z0+.5*step
            if dz>1 then
              local g=144/dz
              local w=g*min(1,(36-dz)*.13)
              sprite(v,1,(y0+A)*.5*g,(B+d0+2.7)*.5*g,(5+.9*m)*w)
              sprite(v,2,((X+x0)*.5+dir*2.8)*g,(h-.55)*g,(5.4+.7*j)*w)
            end
          else
            tri(l,t,r,u,(L+l)//2,(T+t)//2,low[depth+4])
            clip(l,t,L,T,0,319,0,239,SOLID,vaShelf[depth])
          end
        end
      end
      if cut then break end
      if apex then
        local grow=min(1,(57-z)*.11)*k
        if abs(y*k)<235+3*k then
          sprite(v,1,y*k,(d+1.22)*k,(5.6+.9*a+.8*m)*grow)
          if z<31 then sprite(v,2,(x+dir*2.7)*k,(h-.39)*k,(5+.7*j)*min(1,(31-z)*.14)*k) end
        end
        if n%3~=1 then sprite(v,1,(e*.69+y*.31)*k,(f*.69+d*.31+1.57)*k,(6+.9*j)*grow) end
      end
      l,t,r,u,p,q,X,A,B,D,E=L,T,R,U,P,Q,x,y,d,e,f
    end
  end
  if not apex then vaHoodoos(v) end
end


local cnRoof,cnStone,cnRim,cnTimber,cnFire,cnBlue=rgb(0x081230),rgb(0x141633),rgb(0x475386),rgb(0x621e2e),rgb(0xff7425),rgb(0x213573)
-- Project the six wire vertices once. Every pendant hangs from a shared vertex.
local function cnSpan(v,x,y,k)
  local top=y-9.4*k
  for d=-1,1,2 do
    local t=x+d*8*k
    if abs(t)<261 then
      if k>5 then
        strip(t,y,.19*k,t,top-.28*k,.098*k,under)
        stroke(t,y,t,top,red)
        stroke(t-.31*k,top,t+.31*k,top,black)
        stroke(t-.14*k,top-.28*k,t+.14*k,top-.28*k,gilt)
      else stroke(t,y,t,top,under) end
    end
  end
  local a,b=project(x-8*k,top)
  a,b=(a+.5)//1,(b+.5)//1
  for j=-3,3,2 do
    local t,f=x+j*2*k,y-(7.7+.10625*j*j)*k
    local u,r=project(t,f)
    u,r=(u+.5)//1,(r+.5)//1
    clip(a,b,u,r,0,319,0,239,SOLID,black)
    a,b=u,r
    if u>=-k and u<320+k and r>-2.5*k then
      local l,m=u-.51*k*sn,r+.51*k*cs
      clip(u,r,(l+.5)//1,(m+.5)//1,0,319,0,239,SOLID,black)
      if k<3.25 then
        rect((l-1.5)//1,m//1,3,5,red)
        rect((l-.5)//1,(m+1)//1,2,3,gilt)
      else
        if k>6 then halo(l-.87*k*sn,m+.87*k*cs,v.ink[4]) end
        sprite(v,2,t,f+.51*k,1.26*k,true)
      end
    end
  end
  local u,r=project(x+8*k,top)
  clip(a,b,(u+.5)//1,(r+.5)//1,0,319,0,239,SOLID,black)
end
-- The sampan's bow stays tied to the same dock at every depth.
local function cnBoat(v,x,y,q,d)
  local k=q*d
  strip(x,y,1.54*q,x,y-.44*q,2.16*q,cnRoof)
  stroke(x-2.16*k,y-.44*q,x+2.16*k,y-.44*q,cnFire)
  strip(x+.31*k,y-.45*q,.97*q,x+.31*k,y-1.44*q,.85*q,under)
  strip(x+.24*k,y-.61*q,.66*q,x+.24*k,y-1.26*q,.64*q,cnFire)
  stroke(x+.26*k,y-.51*q,x+.26*k,y-1.4*q,cnRoof)
  strip(x+.31*k,y-1.3*q,1.15*q,x+.31*k,y-1.74*q,.73*q,cnRoof)
  stroke(x-1.6*k,y-.4*q,x-1.6*k,y-1.84*q,under)
  sprite(v,2,x-1.6*k,y-1.74*q,.61*q,true)
  if q>6 then
    stroke(x-.42*k,y-1.74*q,x+1.04*k,y-1.74*q,cnRim)
    stroke(x-.56*k,y-1.03*q,x+1.16*k,y-1.03*q,gilt)
    stroke(x-2.16*k,y-.44*q,x-2.41*k,y-.73*q,cnFire)
    stroke(x-1.89*k,y+.24*q,x-1.38*k,y+.24*q,cnFire)
    stroke(x-1.75*k,y+.52*q,x-1.27*k,y+.52*q,red)
  end
end
local function fastCanal(v)
  local row,phase=travel//12,travel%12
  local dx,dy=(vx+.5)//1,(vy+.5)//1
  local a,b,c,e,f,g=dx,dy,dx,dy,dx,dy
  local A,B,C,E,F,G=dx,dy,dx,dy,dx,dy
  -- The next span comes up over the horizon before the near one leaves.
  if row%5==0 then
    local z=72-phase
    local k=144/z
    local y=height*k
    local top=y-9.4*k
    local x=(bend(z)-side)*k
    local ink=phase<4 and cnBlue or phase<8 and cnRoof or under
    local bulb=phase<3 and cnRim or phase<6 and cnTimber or phase<9 and red or cnFire
    stroke(x-8*k,y,x-8*k,top,ink)
    stroke(x+8*k,y,x+8*k,top,ink)
    stroke(x-8*k,top,x,top+1.7*k,ink)
    stroke(x+8*k,top,x,top+1.7*k,ink)
    for j=-3,3,2 do
      local u,r=project(x+j*2*k,top+(2.2-.10625*j*j)*k)
      rect((u-1.5)//1,r//1,3,4,bulb)
    end
  end
  -- Reuse all three projected endpoints from each quay. Only the two
  -- inner edges remain distinct at the far end; the deck is subpixel.
  for i=5,0,-1 do
    local n,z=row+i,12*i-phase
    local t=z>.9 and z or .9
    local k=144/t
    local off,y=(bend(t)-side)*k,height*k
    local width=k*(z>48 and (60-z)/12 or 1)
    local mood=n%6
    local dock=n%12<6 and 1 or -1
    for d=-1,1,2 do
      local x=off+8*d*k
      local u,r=vx+x*cs-y*sn+.5,vy+x*sn+y*cs+.5
      local h,j=u+.65*k*sn,r-.65*k*cs
      local l,m=(h+4*d*k*cs)//1,(j+4*d*k*sn)//1
      u,r,h,j=u//1,r//1,h//1,j//1
      if z>37 then
        clip(h,j,c,e,0,319,0,239,SOLID,cnTimber)
      elseif not ((u<0 and a<0 and d<0) or (u>319 and a>319 and d>0)) then
        tri(u,r,a,b,c,e,cnStone) tri(u,r,c,e,h,j,cnStone)
        tri(h,j,c,e,f,g,under) tri(h,j,f,g,l,m,under)
        clip(h,j,c,e,0,319,0,239,SOLID,cnFire)
        if z<21 then
          clip(u,r,a,b,0,319,0,239,SOLID,cnBlue)
          clip(l,m,f,g,0,319,0,239,SOLID,red)
          clip((h*3+l)//4,(j*3+m)//4,(c*3+f)//4,(e*3+g)//4,0,319,0,239,SOLID,cnTimber)
          clip(h,j,l,m,0,319,0,239,SOLID,cnTimber)
        end
      end
      a,b,c,e,f,g,A,B,C,E,F,G=A,B,C,E,F,G,u,r,h,j,l,m
      if z>1.4 and abs(x)<247+3*k then
        local w=(5.7+((n*7+5*d)%11)*.33)*width
        sprite(v,1,x+d*((n+d)%3==0 and 4.65*k or .23*w),y+.11*w,w)
      end
      if d==dock and (mood==2 or mood==5) and z>.52 and abs(x)<260+6.8*k then
        if z<.9 then
          if mood==2 then
            local q=144/z
            cnBoat(v,(bend(z)-side+4.6*d)*q,height*q,q,d)
          end
        else
          local p=x-2.7*d*k
          if k>7 then
            quad(x,y-.51*k,p,y-.51*k,p,y-.22*k,x,y-.22*k,under)
            strip(p,y,.11*k,p,y-.94*k,.11*k,cnRoof)
          end
          stroke(x,y-.51*k,p,y-.51*k,cnFire)
          stroke(x,y-.31*k,p,y-.31*k,under)
          stroke(p,y,p,y-.94*k,cnRoof)
          if mood==2 then
            if k>3.3 then cnBoat(v,p-.7*d*k,y,k,d)
            else
              stroke(p-2.86*d*k,y-.3*k,p,y-.3*k,cnRoof)
              stroke(p-1.22*d*k,y-.91*k,p,y-.91*k,cnFire)
            end
          else
            stroke(p,y-.9*k,p,y-2.7*k,under)
            sprite(v,2,p,y-2.7*k,.82*k,true)
            if k>5 then stroke(p-.32*k,y+.24*k,p+.17*k,y+.24*k,cnFire) end
          end
        end
      end
    end
    if z>.9 and n%5==1 then cnSpan(v,off,y,k) end
  end
end

local spacing={[0]=10,8,9,8,0,8,5,8,8,8,0,8,5,9}
local function scenery(v)
  local id=v.id
  if id==5 or id==13 then return fastValley(v)
  elseif id==6 then return rainforest(v)
  elseif id==7 then return fastCanal(v)
  elseif id==8 then return blossomBay(v)
  elseif id==11 then return glacier(v)
  elseif id==9 or id==12 then return fastRoad(v) end
  local step=spacing[id]
  local row=floor(travel/step)
  local phase=travel%step
  local count=11
  for i=count,1,-1 do
    local n=row+i
    local z=i*step-phase
    if z>.8 then
      local k=144/z
      local grow=min(1,(count-z/step)*.42)
      local dir=n%2==0 and 1 or -1
      local var=(n*29%17)*.0625
      local base=bend(z)-side
      local x,y=base*k,height*k
      if id~=0 then
        -- Only Daybreak places boats in the channel. Keep Aurora's original
        -- shore rows fixed and leave the gaps open for the lake reflections.
        if id==3 and n%3==1 then
          local u=(base+dir*(3.65+var*2.7))*k
          sprite(v,2,u,y+.33*k,k*2.95*grow)
        elseif (id~=1 or n%3~=1) and (id~=2 or n%3~=0) then
          local u=x+dir*(8.65+var*6)*k
          local w=k*(6.1+var*4.8)*grow
          sprite(v,1,u,y+.37*k,w)
          if abs(u)<195 and w>12 then
            stroke(u-.36*w,y+.31*k,u+.32*w,y+.31*k,v.ink[2])
            stroke(u-.22*w,y+.5*k,u+.18*w,y+.5*k,v.ink[2])
          end
        end
      else
        if n%5==2 then portal(x,(height-4.9)*k,k)
        else
          local u=x+dir*(4.75+var*6)*k
          local b=y-(9.75*var-1.6)*k
          sprite(v,n%4==1 and 2 or 1,u,b,(3.4+var*2.4)*grow*k)
        end
      end
    end
  end
end

-- Near-field particles. Each point has a persistent position in the volume.
-- The projected tail is the distance covered during its exposure.
local function atmosphere(v)
  local id=v.id
  local petals=id==8
  local snow=id==12 or id==1
  local orbit=id==0
  local forest=id==6
  local n=orbit and 38 or (id==1 and 26) or (snow and 17) or (petals and 19) or (forest and 18) or 16
  local col=v.ink[3]
  local scroll=(travel+clock*.39)%24
  local limit=pace*.00066
  for i=1,n do
    local p=seed[i]
    local z=.38+(p[2]-scroll)%24
    local k=144/z
    local u=(p[1]-side)*k
    local v0=(height+(p[3]*10.1-10.7))*k
    if petals or snow or forest then
      local a=clock*(petals and 1.7 or 1.24)+i*3.711
      v0=v0+.56*k*sin(a)
      u=u+.45*k*cos(a)
    end
    local x,y=vx+cs*u-sn*v0,vy+sn*u+cs*v0
    if x>0 and x<319 and y>17 and y<222 then
      x,y=(x+.5)//1,(y+.5)//1
      local a=k*limit
      if petals then
        local w=min(6,1+floor(.11*k))
        local c=i%3==0 and pale or col
        rect(x,y,w,1,c)
        if w>1 then rect(x+w//2,y+1,w//2,1,pale) end
        if w>2 then rect(x-1,y-1,w-1,1,col) end
      elseif forest then
        if k>10 then halo(x,y,v.ink[4]) end
        rect(x,y,min(3,1+floor(k*.06)),1,pale)
      elseif snow then
        if z<6 then line(x,y,x+(x-vx)*.17*a,y+(y-vy)*.17*a,col)
        else rect(x,y,i%4==0 and 2 or 1,1,col) end
      elseif orbit or (abs(x-160)>85 and k>11) then
        local len=min(.37,a*(orbit and .45 or .24))
        clip(x,y,(x+(x-vx)*len+.5)//1,(y+(y-vy)*len+.5)//1,0,319,0,239,SOLID,i%3==1 and pale or col)
      end
    end
  end
end

local smooth0={[0]=0,0.1203271,0.2261756,0.3192876,0.4011957,0.4732481,0.5366306,0.5923865,0.6414335,0.6845787,0.7225324,0.7559193,0.7852888}
local smooth1={[0]=0,0.0832830,0.1596300,0.2296186,0.2937783,0.3525946,0.4065125,0.4559399,0.5012509,0.5427883,0.5808663,0.6157730,0.6477726}
local smooth2={[0]=0,0.0644930,0.1248267,0.1812692,0.2340717,0.2834687,0.3296800,0.3729109,0.4133538,0.4511884,0.4865829,0.5196947,0.5506710}
local smooth3={[0]=0,0.0628717,0.1217905,0.1770050,0.2287481,0.2772380,0.3226793,0.3652636,0.4051705,0.4425685,0.4776151,0.5104583,0.5412367}
-- This response curve is local to SIM. The centre band suppresses noise.
-- The curve rejoins the unmodified stick at 12 percent travel.
local function axis(v)
  local u=abs(v)
  if u<=.018 then return 0 end
  if u>=.12 then return v end
  local r=(u-.018)*(.12/.102)
  return v<0 and -r or r
end
local function velocity(throttle,pitch)
  return max(1.8,3.2+throttle*(22.2+3.2*throttle)+5.2*pitch)
end
-- Bank frames and sky translations retain the last bin across small reversals.
-- Every texel occupies two LCD pixels. Keeping the crop even avoids odd-pixel
-- re-rounding at the hardware clip edge.
local function stable(prev,x)
  if prev and abs(x-prev)<.67 then return prev end
  return R(x)
end
local pitchGain={[0]=26,19,12,19,0,16,26,19,16,26,0,12,16,16}
local horizon={[0]=0,10,20,10,0,14,0,10,14,0,0,20,14,14}
-- Velocity controls forward motion. Only intentional lateral controls change
-- camera X. Throttle changes clearance without pitching the camera.
return function(s,moving,h,a,e,r,dt,C)
  local id=s.style
  a,e,r=axis(a),axis(e),axis(r)
  if not s.view then
    s.view=loadView(id)
    s.ready,s.assetError=false,nil
    advance(s,s.view)
    if not s.dist then
      s.bank,s.pitch,s.yaw,s.lift=a,e,r,h
      s.dist,s.time,s.drift,s.speed=0,0,0,velocity(h,e)
    end
    s.pan,s.tilt,s.frame=nil,nil,nil
  elseif not s.ready then
    advance(s,s.view)
  end
  if moving and dt>0 then
    local f=smooth0[dt]
    s.bank=s.bank+(a-s.bank)*f
    s.pitch=s.pitch+(e-s.pitch)*f
    s.yaw=s.yaw+(r-s.yaw)*f
    s.lift=s.lift+(h-s.lift)*smooth1[dt]
    local speed=velocity(s.lift,s.pitch)
    s.speed=s.speed+(speed-s.speed)*smooth2[dt]
    s.drift=s.drift+(s.bank*1.48+s.yaw*.64-s.drift)*smooth3[dt]
    s.dist=s.dist+s.speed*dt*.01
    s.time=s.time+dt*.01
  end
  local v=s.view
  travel,clock,side,pace=s.dist,s.time,s.drift,s.speed
  height=2.7+1.04*s.lift
  local turn=s.bank
  local ox,oy=clamp(-34*s.yaw-10*s.bank,-42,42),-pitchGain[id]*s.pitch
  local bank=stable(s.frame,turn*12)
  local dx,dy=stable(s.pan,ox*.5),stable(s.tilt,oy*.5)
  s.pan,s.tilt,s.frame=dx,dy,bank
  local base=horizon[id]
  vx,vy=160+ox,120+base+oy
  local angle=-turn*.2617993878
  cs,sn=cos(angle),sin(angle)
  v.lean=bank
  local sky=v.sky[bank] or v.sky[0]
  if sky then
    blit(sky,2*dx-42,2*dy-26,200)
  else rect(0,0,320,240,C.base) end
  if s.ready then
    ground(v)
    scenery(v)
    -- Reserve instructions for the gauges on firmware with usage reporting.
    if usage()<69 then atmosphere(v) end
  else
    rect(134,138,52,3,black,3)
    rect(135,139,max(1,50*v.step//v.total),1,pale)
  end
  -- Hollow boresight. Camera moves underneath it.
  rect(150,119,7,3,black,4) rect(164,119,7,3,black,4)
  rect(151,120,5,1,pale) rect(165,120,5,1,pale)
  rect(159,119,3,3,black,3) rect(160,120,1,1,pale)
end
