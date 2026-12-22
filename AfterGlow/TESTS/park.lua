-- AfterGlow 1.12 / South Works, desktop only. Run texlua ../AfterGlow/TESTS/park.lua .
-- Geometric probes are in metres. Test both the staged radio map and a
-- standalone load. The expected dimensions below are independent of city.holes.
local root=(arg[1] or "."):gsub("/+$","").."/WIDGETS/GlowFly/"
local loader=assert(loadfile(root.."city.lua"))
local checks=0
local context="initialisation"
local function check(ok,msg)
  if not ok then error(context.." / "..msg,2) end
  checks=checks+1
end
local function near(a,b)
  check(type(a)=="number" and math.abs(a-b)<1e-7,"expected "..b..", got "..tostring(a))
end
local staged=loader("defer")
check(staged.prepare and staged.extend and staged.indexSouth and not staged.houses,"early extension")
local start=#staged.items+1
local old=#staged.solids
staged.prepare()
check(not staged.prepare and not staged.houses and #staged.solids==old,"harbour index step")
check(staged.sweep(3.75,-11,2,3.75,-9,2,false),"original gate absent")
staged.extend()
check(not staged.extend and #staged.houses==3 and #staged.solids>old,"extension step")
check(not staged.sweep(0,-105,2,0,-101,2,false),"premature southern index")
staged.indexSouth()
check(not staged.indexSouth and staged.sweep(0,-105,2,0,-101,2,false),"southern index step")
check(staged.sweep(3.75,-11,2,3.75,-9,2,false),"original gate lost")
local direct=loader()
check(not direct.prepare and not direct.extend and not direct.indexSouth,"standalone map not ready")
check(#direct.items==#staged.items and #direct.solids==#staged.solids,"staged map size")
for i=1,#direct.items do
  for k=1,18 do check(direct.items[i][k]==staged.items[i][k],"staging mismatch "..i.."/"..k) end
end
print("PASS map preparation, extension, southern index and standalone parity")
local slots={
  -- ID, normal axis, centre-plane coordinate, X bounds, Z or Y bounds
  {31,2,-189.725,-99.8,-92.2,0,5},
  {32,2,-154.275,-99.8,-92.2,0,5},
  {33,2,-174.725,-4.5,4.5,0,6.6},
  {34,2,-153.275,-4.5,4.5,0,6.6},
  {35,2,-194.725,92,100,0,6.4},
  {36,2,-167.275,92,100,7.8,13.5},
  {41,3,8.35,-101,-93,-184,-176},
  {42,3,8.35,-99,-91,-168,-160},
  {43,3,10.35,-5,5,-169,-159},
  {44,3,15.35,91,101,-187,-176}
}
local pads={"POLES","TWINS","LOFT","ATRIUM"}
local function pt(x,y,z) return {x=x,y=y,z=z} end
local c,hull,radius
local function sweep(a,b)
  return c.sweep(a.x,a.y,a.z,b.x,b.y,b.z,hull)
end
local function score(a,b)
  b.classic=hull
  return c.pass(a.x,a.y,a.z,b)
end
local function clear(a,b)
  check(not sweep(a,b),"blocked passage")
  b.classic=hull
  check(not c.contact(a.x,a.y,a.z,b),"false moving contact")
end
local function hit(a,b,axis,sign,coord)
  local t,nx,ny,nz,box=sweep(a,b)
  check(box and t>=0 and t<=1,"missed surface")
  local n={nx,ny,nz}
  check(n[axis]==sign and nx*nx+ny*ny+nz*nz==1,"incorrect normal")
  local key=({"x","y","z"})[axis]
  near(a[key]+(b[key]-a[key])*t,coord+sign*radius)
end
local function passage(s)
  local id,axis,plane,x0,x1,l,u=table.unpack(s)
  local x,k=(x0+x1)*.5,(l+u)*.5
  local function position(q,v,depth)
    if axis==2 then return pt(q,plane+depth,v) end
    return pt(q,v,plane+depth)
  end
  local function through(q,v,sign)
    local a,b=position(q,v,-3*sign),position(q,v,2*sign)
    clear(a,b)
    local gate,t,dir=score(a,b)
    check(gate==id and dir==sign,"pass id or direction")
    near(t,.6)
    local mid=position(q,v,0)
    -- A sample exactly on the plane must not score twice.
    local first,second=score(a,mid),score(mid,b)
    check((first==id and not second) or (second==id and not first),"boundary scored twice")
  end
  local function jam(q,v,sign)
    local a,b=position(q,v,-3*sign),position(q,v,2*sign)
    hit(a,b,axis,-sign,plane-sign*(axis==2 and .275 or .35))
    check(not score(a,b),"wall or rim scored")
  end
  for _,dir in ipairs({-1,1}) do
    through(x,k,dir)
    for _,sign in ipairs({-1,1}) do
      local side=sign<0 and x0 or x1
      through(side-sign*(radius+.01),k,dir)
      jam(side-sign*(radius-.01),k,dir)
    end
    through(x,u-radius-.01,dir)
    jam(x,u-radius+.01,dir)
    if axis==3 or l>0 then
      through(x,l+radius+.01,dir)
      -- The Loft sill continues indoors as a horizontal landing.
      if id~=36 or dir==1 then jam(x,l+radius-.01,dir) end
    end
  end
  -- A gap just 0.10 m from the left edge fits only the Whoop.
  if hull then through(x0+.1,k,1) else jam(x0+.1,k,1) end
end
local function line(a,b,expected)
  -- First check an entire line for tunnelling, then count all plane crossings
  -- at short intervals as the widget would, including a reversed fly-through.
  for _,dir in ipairs({1,-1}) do
    local from,to=a,b
    if dir<0 then from,to=b,a end
    clear(from,to)
    local first=score(from,to)
    check(first==expected[dir>0 and 1 or #expected],"wrong first crossing")
    local prev,n=from,0
    for i=1,80 do
      local nextPoint=pt(from.x+(to.x-from.x)*i/80,from.y+(to.y-from.y)*i/80,from.z+(to.z-from.z)*i/80)
      clear(prev,nextPoint)
      local id,t,s=score(prev,nextPoint)
      if id then
        n=n+1
        check(t>=0 and t<=1 and s==dir and id==expected[dir>0 and n or #expected-n+1],"crossing order")
      end
      prev=nextPoint
    end
    check(n==#expected,"missing crossing")
  end
end
local function geometry()
  local pcount,terrain=0,0
  for i=start,#c.items do
    local b=c.items[i]
    local x,y,z=b[8],b[9],b[10]
    check(b[1]<b[4] and b[2]<b[5] and b[3]<b[6],"degenerate box "..i)
    check(c.contact(x,y,z,{x=x,y=y,z=z,classic=hull}),"missing volume "..i)
    if b[17]==12 then
      pcount=pcount+1
      for _,height in ipairs({.3,b[6]-.05}) do
        hit(pt(x-6,y,height),pt(x+6,y,height),1,-1,b[1])
        hit(pt(x+6,y,height),pt(x-6,y,height),1,1,b[4])
        hit(pt(x,y-8,height),pt(x,y+8,height),2,-1,b[2])
        hit(pt(x,y+8,height),pt(x,y-8,height),2,1,b[5])
      end
      clear(pt(x-2,y,b[6]+radius+.01),pt(x+2,y,b[6]+radius+.01))
      hit(pt(x,y,b[6]+8),pt(x,y,.4),3,1,b[6])
    elseif b[17]==11 then
      terrain=terrain+1
      hit(pt(x,y,35),pt(x,y,.25),3,1,b[6])
    end
  end
  check(pcount==#c.poles and pcount==15 and terrain==23,"terrain or pole count")
  for _,b in ipairs(c.houses) do
    for _,sign in ipairs({-1,1}) do
      local side=b.x+sign*b.l
      hit(pt(side+sign*3,b.y-b.d+.55,3),pt(b.x,b.y-b.d+.55,3),1,sign,side)
      hit(pt(side+sign*3,b.y+b.d-.55,3),pt(b.x,b.y+b.d-.55,3),1,sign,side)
      hit(pt(b.x,b.y,3),pt(side+sign*2,b.y,3),1,-sign,side-sign*.55)
    end
  end
  hit(pt(96,-172,12),pt(96,-172,1),3,1,7.8)
  hit(pt(96,-172,1),pt(96,-172,12),3,-1,7.1)
  hit(pt(96,-181,7.45),pt(96,-170,7.45),2,-1,-176)
  hit(pt(96,-172,3),pt(96,-163,3),2,-1,-167.55)
  hit(pt(96,-163,3),pt(96,-172,3),2,1,-167)
  check(not score(pt(96,-172,3),pt(96,-163,3)),"lower Loft wall scored")
  -- Single-step high-speed strikes spanning many acceleration-grid cells.
  hit(pt(0,-137,12),pt(0,-76,12),2,-1,-103.6)
  hit(pt(0,-76,12),pt(0,-137,12),2,1,-102.4)
end
for _,map in ipairs({staged,direct}) do
  c=map
  for _,micro in ipairs({false,true}) do
    hull=micro radius=micro and .056 or .14
    local label=(map==staged and "staged " or "standalone ")..(micro and "Whoop" or "Sport")
    context=label
    for n,tag in ipairs(pads) do
      local p=c.pads[n+5]
      check(p and p[5]==tag,"missing pad "..tag)
      clear(pt(p[1],p[2],p[3]),pt(p[1],p[2],8))
    end
    check(#slots==#c.holes,"aperture count")
    for _,s in ipairs(slots) do context=label.." opening "..s[1] passage(s) end
    context=label.." Twins"
    line(pt(-96,-217,2.5),pt(-96,-99,2.5),{31,32})
    line(pt(-97,-180,2),pt(-97,-180,26),{41})
    line(pt(-95,-164,2),pt(-95,-164,26),{42})
    context=label.." Atrium"
    line(pt(0,-211,3),pt(0,-112,3),{33,34})
    line(pt(0,-164,3),pt(0,-164,25),{43})
    context=label.." Loft"
    line(pt(96,-216,3),pt(96,-181,3),{35})
    line(pt(96,-181,3),pt(96,-181,25),{44})
    clear(pt(96,-186,3),pt(96,-178,11))
    line(pt(96,-178,11),pt(96,-157,11),{36})
    context=label.." collision"
    geometry()
    print("PASS "..label.." doors, roof dives, Loft shelf, walls, poles and terraces")
  end
end
print("PASS "..checks.." South Works checks")
