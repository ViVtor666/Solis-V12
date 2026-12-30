-- Afterglow / West harbour. One map for renderer and contact tests.
-- x east, y north, z altitude, metres. No waypoint order or hidden fences.
local abs,min,max=math.abs,math.min,math.max
local city={solids={},gates={},items={}}
local function solid(x,y,z,u,v,w)
  local s=city.solids
  s[#s+1]={x-.14,y-.14,z-.14,u+.14,v+.14,w+.14}
end
local function box(x,y,z,u,v,w,kind)
  local a=city.items
  local i=#a+1
  a[i]={x,y,z,u,v,w,kind,(x+u)*.5,(y+v)*.5,(z+w)*.5,
    .5*math.sqrt((u-x)^2+(v-y)^2+(w-z)^2)}
  local o=a[i]
  o[12],o[13],o[14]=u-x,v-y,w-z
  if kind<6 then solid(x,y,z,u,v,w) end
  return a[i]
end
-- Gate opening extends from the ground to h. Actual collision posts.
local function gate(x,y,r,h,side,base)
  local z=base or 0
  local t=.32
  local g
  if side then
    g=box(x,y-r-t,z,x,y+r+t,h+t,7)
    solid(x-.1,y-r-t,z,x+.1,y-r,h)
    solid(x-.1,y+r,z,x+.1,y+r+t,h)
    solid(x-.1,y-r-t,h,x+.1,y+r+t,h+t)
  else
    g=box(x-r-t,y,z,x+r+t,y,h+t,6)
    solid(x-r-t,y-.1,z,x-r,y+.1,h)
    solid(x+r,y-.1,z,x+r+t,y+.1,h)
    solid(x-r-t,y-.1,h,x+r+t,y+.1,h+t)
  end
  if base then solid(x-r-t,y-.1,z-t,x+r+t,y+.1,z) end
  local a=city.gates
  a[#a+1]=g
end
gate(0,-10,3.6,5.4)
gate(2,5,3.25,5)
gate(-20,12,3,5.6)
gate(20,24,3.7,5.5,true)
gate(-4,48,4,6,true)
-- The hangar is open on all sides and through its 10 x 10 centre.
box(-12,18,7.7,12,24,8.4,5)
box(-12,34,7.7,12,40,8.4,5)
box(-12,24,7.7,-5,34,8.4,5)
box(5,24,7.7,12,34,8.4,5)
for x=-10,10,20 do for y=20,38,18 do
  box(x-.76,y-.76,0,x+.76,y+.76,7.7,4)
end end
-- Orange pylons, varied heights for orbit reversals.
box(20,-1,0,22,1,14,4)
box(28,12,0,30,14,18,4)
box(-22,-10,0,-19,-7,10,4)
local function tower(x,y,w,d,h,k) box(x,y,0,x+w,y+d,h,k) end
tower(-19,-31,9,13,16,2)
tower(10,-34,10,16,13,1)
tower(-16,-5,7,11,19,1)
tower(11,-7,5,8,11,3)
tower(-36,7,9,15,26,3)
tower(-30,29,11,10,19,2)
tower(14,32,10,9,14,1)
tower(35,-14,11,16,23,2)
tower(36,26,8,11,31,3)
tower(9,55,14,11,25,2)
tower(-20,59,11,9,31,3)
tower(-8,-49,17,7,11,1)
-- RUSH. A fast northbound run with a second lane to the west.
-- Six gates 23-24 m apart. The paired pylons mark the turn.
for _,y in ipairs({-51,-28,-4,20,44,68}) do gate(-112,y,4,6) end
tower(-120,-57,2,12,9,4)
tower(-106,-57,2,12,9,4)
tower(-124,-36,6,21,13,3)
tower(-106,-34,8,16,19,1)
tower(-136,-4,18,9,9,2)
tower(-105,3,10,10,16,3)
tower(-121,17,3,7,18,4)
tower(-106,17,3,7,18,4)
box(-118,17,10,-106,24,11,5)
tower(-124,42,6,13,14,1)
tower(-106,40,9,14,10,2)
tower(-123,74,3,3,14,4)
tower(-135,71,3,3,18,4)
tower(-150,30,7,16,15,2)
tower(-150,-22,8,10,18,3)
tower(-88,-18,7,22,12,2)
tower(-85,28,6,7,14,1)
-- SPIRE. A pair of split towers carrying two cross-decks. Fly below,
-- between or over the bridges. The next plaza has two independent fins.
gate(112,-36,4,6)
gate(112,6,4,7)
gate(112,52,4,6)
gate(136,27,4,6,true)
tower(97,-43,8,12,16,2)
tower(119,-42,9,15,24,3)
tower(91,-12,15,16,36,3)
tower(118,-12,15,16,42,1)
box(106,-11,9,118,2,10,5)
box(106,-11,24,118,2,25,5)
tower(98,21,3,3,23,4)
tower(122,31,3,3,17,4)
tower(143,-12,7,18,24,2)
tower(143,41,10,13,14,3)
tower(86,43,16,15,26,1)
tower(120,48,8,12,14,2)
tower(78,-37,6,9,13,3)
tower(83,12,5,8,15,2)
-- The course is continuous through all three districts.
-- West: two adjacent gates face west. Round the striped turn post.
gate(-57,53,3.6,6,true)       -- item 70, gate 17
gate(-57,44,3.6,6,true)
tower(-58,59,2,2,16,4)
gate(-65,20,4,6)              -- 73, 19
gate(-55,-4,4,6)
gate(-68,-29,4,6)
-- North traverse, eastbound. Visible bridge markers between districts.
gate(-57,84,5,8,true)         -- 76, 22
gate(0,81,5,8,true)
gate(57,84,5,8,true)
-- East: climb through the high gate and dive back through the low one.
gate(62,-9,5,7)               -- 79, 25
gate(62,-9,5,18,false,11)     -- 80, 26
gate(30,-43,4,7,true)         -- 81, 27
city.pads={{0,-24,.18,0,"GATES"},{0,9,.18,0,"HANGAR"},{22,-15,.18,-.06,"ORBIT"},
           {-112,-68,.18,0,"RUSH"},{112,-54,.18,0,"SPIRE"}}
-- Expanded slab test. A sweep between frame endpoints avoids skipping
-- thin posts, even when the centre travels farther than their thickness.
-- Get the earliest time of entry and its outward normal.
local function slab(b,x,y,z,dx,dy,dz)
  local a,c,n=-1e9,1,0
  if dx~=0 then
    local i,j=(b[1]-x)/dx,(b[4]-x)/dx
    if i>j then i,j=j,i end
    a=i n=dx>0 and -1 or 1
    if j<c then c=j end
  end
  if dy~=0 then
    local i,j=(b[2]-y)/dy,(b[5]-y)/dy
    if i>j then i,j=j,i end
    if i>a then a=i n=dy>0 and -2 or 2 end
    if j<c then c=j end
  end
  if dz~=0 then
    local i,j=(b[3]-z)/dz,(b[6]-z)/dz
    if i>j then i,j=j,i end
    if i>a then a=i n=dz>0 and -3 or 3 end
    if j<c then c=j end
  end
  if a<=c and a>=-0.00001 then return a<0 and 0 or a,n end
end
-- Index a 32 m neighbourhood every 16 m. A single lookup covers
-- a full swept box for any displacement up to 16 m per axis.
local floor=math.floor
local bins,passages={},{}
local function index(src,dst,first)
 for i=first or 1,#src do
   local b=src[i]
   for x=floor(b[1]/16)-1,floor(b[4]/16) do
     for y=floor(b[2]/16)-1,floor(b[5]/16) do
       local k=x*128+y
       local t=dst[k]
       if not t then t={} dst[k]=t end
       t[#t+1]=b
     end
   end
 end
end
-- Spread initialisation across two widget refreshes on the radio.
-- Standalone callers (desktop geometry tests) receive a ready map.
function city.prepare()
  index(city.solids,bins)
  index(city.gates,passages)
  city.prepare=nil
end
-- South Works. Same airspace, with a clear buffer south of Meridian.
-- One unit = one metre. House parts are in BSP order within each row.
local southernStart
function city.extend()
  city.extend=nil
  southernStart=#city.solids+1
  local houses,holes,poles={},{},{}
  city.houses,city.holes,city.poles=houses,holes,poles
  local function piece(x,y,z,u,v,w,kind,role,color)
    local o=box(x,y,z,u,v,w,kind)
    o[17],o[18]=role,color
    return #city.items
  end
  -- The outer wall, opening score plane and frame all use one aperture.
  local function house(x,y,l,d,h,r,entry,base,exit,theme,slots)
    local b={x=x,y=y,l=l,d=d,h=h,r=r,theme=theme}
    local no=#houses+1
    houses[no]=b
    local function facade(at,low,high,score)
      local a=piece(x-l,at,0,x-r,at+.55,h,theme,1,theme)
      piece(x+r,at,0,x+l,at+.55,h,theme,2,theme)
      piece(x-r,at,high,x+r,at+.55,h,theme,3,theme)
      if low>0 then piece(x-r,at,0,x+r,at+.55,low,theme,4,theme) end
      holes[#holes+1]={2,at+.275,x-r,x+r,low,high,score}
      return a
    end
    b.s=facade(y-d,0,entry,29+no*2)
    b.n=facade(y+d-.55,base,exit,30+no*2)
    b.w=piece(x-l,y-d+.55,0,x-l+.55,y+d-.55,h,theme,5,theme)
    b.e=piece(x+l-.55,y-d+.55,0,x+l,y+d-.55,h,theme,5,theme)
    if base>0 then
      b.shelf=piece(x-l+.55,y+5,base-.7,x+l-.55,y+d-.55,base,5,6,theme)
    end
    b.roof=#city.items+1
    local edge=y-d
    for i=1,#slots do
      local q=slots[i]
      local lo,hi=y+q[1],y+q[2]
      local a,bx=x+q[3],x+q[4]
      piece(x-l,edge,h,x+l,lo,h+.7,5,7,theme)
      piece(x-l,lo,h,a,hi,h+.7,5,8,theme)
      piece(bx,lo,h,x+l,hi,h+.7,5,9,theme)
      holes[#holes+1]={3,h+.35,a,bx,lo,hi,q[5]}
      edge=hi
    end
    b.last=piece(x-l,edge,h,x+l,y+d,h+.7,5,10,theme)
  end
  house(-96,-172,11,18,8,3.8,5,0,5,2,{{-12,-4,-5,3,41},{4,12,-3,5,42}})
  house(0,-164,12,11,10,4.5,6.6,0,6.6,1,{{-5,5,-5,5,43}})
  house(96,-181,12,14,15,4,6.4,7.8,13.5,3,{{-6,5,-5,5,44}})
  -- Each lane is an ordered sequence of non-overlapping Y slices.
  -- A slice contains west-to-east objects separated by open vertical planes.
  local function lane(x,b,rows)
    b.rows=rows
    for i=1,#rows do
      local row=rows[i]
      row.north=row[1]+(row[2] and 0 or b.d)
      if row[2] then
        for j=2,#row do
          local a=row[j]
          local l=x+a[1]
          local at=row[1]
          local h,width=a[2],a[3]
          if width then
            row[j]=piece(l-width/2,at-a[4]/2,0,l+width/2,at+a[4]/2,h,a[5] or 1,11,b.theme)
          else
            local w=h>18 and .6 or .44
            row[j]=piece(l-w,at-w,0,l+w,at+w,h,4,12,b.theme)
            poles[#poles+1]=row[j]
          end
          row.north=max(row.north,city.items[row[j]][5])
        end
      end
    end
  end
  lane(-96,houses[1],{
    {-228,{-26,12,15,10,2},{23,9,13,10,1}},
    {-204,{-13,16},{14,11}}, {-172},
    {-140,{-23,4,18,14,2},{17,3,12,14,3}},
    {-121,{-27,10,12,18,1},{-14,6,14,18,2},{13,6,12,18,2},{25,10,12,18,3}},
    {-99,{-9,22},{13,15}}
  })
  lane(0,houses[2],{
    {-231,{-30,16,16,16,2},{32,13,14,16,3}},
    {-206,{-21,18},{23,14}},
    {-187,{-28,3,20,14,3},{24,2,14,14,1}}, {-164},
    {-142,{-23,4,15,14,1},{27,5,13,14,2}},
    {-120,{-13,13},{13,21}}, {-103,{0,28}}, {-85,{-14,22},{14,15}}
  })
  lane(96,houses[3],{
    {-233,{-20,11,18,12,2},{18,8,17,12,1}},
    {-210,{-12,24},{17,15}}, {-181},
    {-150,{-18,7,16,20,1},{19,7,18,20,2}},
    {-133,{-23,13,12,14,2},{-12,9,10,14,1},{18,9,16,14,3}},
    {-112,{-12,19},{16,26}}, {-93,{-25,7,18,13,3},{20,11,20,13,2}}
  })
  local pads=city.pads
  pads[6]={0,-135,.18,0,"POLES"}
  pads[7]={-96,-213,.18,0,"TWINS"}
  pads[8]={96,-214,.18,0,"LOFT"}
  pads[9]={0,-199,.18,0,"ATRIUM"}
end
function city.indexSouth()
  index(city.solids,bins,southernStart)
  city.indexSouth=nil
end
-- Frame-centre crossings only. Identical clearance for either direction.
local function southPass(x,y,z,u,v,w,whoop)
  local margin=whoop and .056 or .14
  local slots=city.holes
  local best,id,dir=2
  for i=1,#slots do
    local b=slots[i]
    local a,c,d,f=y,v,z,w
    if b[1]==3 then a,c,d,f=z,w,y,v end
    local plane=b[2]
    if (a<plane)~=(c<plane) then
      local t=(plane-a)/(c-a)
      local q=x+(u-x)*t
      local k=d+(f-d)*t
      if t<best and q>b[3]+margin and q<b[4]-margin and k>b[5]+margin and k<b[6]-margin then
        best,id,dir=t,b[7],c>a and 1 or -1
      end
    end
  end
  if id then return id,best,dir end
end

if ...~="defer" then city.prepare() city.extend() city.indexSouth() end
for i,b in ipairs(city.gates) do
  b[15]=i<=5 and i or i+1  -- score 6 reserved for the hangar roof
  b[16]=b[7]==6 and b[2] or b[1]
end
local function query(tab,all,x,y,u,v)
 local dx,dy=x-u,y-v
 if dx>16 or dx< -16 or dy>16 or dy< -16 then return all end
 if x>u then x=u end
 if y>v then y=v end
 return tab[floor(x*.0625)*128+floor(y*.0625)]
end
local function normal(n)
  return n==-1 and -1 or n==1 and 1 or 0,
         n==-2 and -1 or n==2 and 1 or 0,
         n==-3 and -1 or n==3 and 1 or 0
end
-- Small-hull boxes are cached only when we actually reach a surface.
function city.sweep(x,y,z,u,v,w,whoop)
  local s=query(bins,city.solids,x,y,u,v)
  if not s then return end
  local x0,x1,y0,y1,z0,z1=x,u,y,v,z,w
  if x>u then x0,x1=u,x end
  if y>v then y0,y1=v,y end
  if z>w then z0,z1=w,z end
  local best,n,box=2
  for i=1,#s do
    local b=s[i]
    if x1>=b[1] and x0<=b[4] and y1>=b[2] and y0<=b[5] and z1>=b[3] and z0<=b[6] then
      if whoop then
        if not b[7] then b[7]={b[1]+.084,b[2]+.084,b[3]+.084,b[4]-.084,b[5]-.084,b[6]-.084} end
        b=b[7]
      end
      if not whoop or (x1>=b[1] and x0<=b[4] and y1>=b[2] and y0<=b[5] and z1>=b[3] and z0<=b[6]) then
        local a,m=slab(b,x,y,z,u-x,v-y,w-z)
        if a and a<best then best,n,box=a,m,b end
      end
    end
  end
  if box then
    local nx,ny,nz=normal(n)
    return best,nx,ny,nz,box
  end
end
function city.contact(x,y,z,p)
  if x==p.x and y==p.y and z==p.z then
    local t=p.classic and .084 or 0
    local s=query(bins,city.solids,x,y,x,y)
    if not s then return end
    for i=1,#s do
      local b=s[i]
      if x>=b[1]+t and x<=b[4]-t and y>=b[2]+t and y<=b[5]-t and z>=b[3]+t and z<=b[6]-t then return true end
    end
    return
  end
  if city.sweep(x,y,z,p.x,p.y,p.z,p.classic) then return true end
end
function city.pass(x,y,z,p)
  local u,v,w=p.x,p.y,p.z
  if (y< -138 or v< -138) and (y> -207 or v> -207) then return southPass(x,y,z,u,v,w,p.classic) end
  local g=query(passages,city.gates,x,y,u,v)
  for i=1,g and #g or 0 do
    local b=g[i]
    local a,c,d,f=x,u,y,v
    if b[7]==6 then a,c,d,f=y,v,x,u end
    local plane=b[16]
    if (a<plane)~=(c<plane) then
      local t=(plane-a)/(c-a)
      local q=d+(f-d)*t
      local k=b[7]==6 and 1 or 2
      local height=z+(w-z)*t
      local m=p.classic and .376 or .46
      if q>b[k]+m and q<b[k+3]-m and height<b[6]-m and height>b[3]+m-.32 then
        return b[15],t,c>a and 1 or -1
      end
    end
  end
  if (z<8.05)~=(w<8.05) then
    local t=(8.05-z)/(w-z)
    local r=p.classic and 4.944 or 4.86
    if abs(x+(u-x)*t)<r and abs(y+(v-y)*t-29)<r then return 6,t,w>z and 1 or -1 end
  end
end
return city
