-- AfterGlow 1.12 | desk-only FPV lines. Run from the COPY/:
-- texlua ../AfterGlow/TESTS/lines.lua . [existing-output-directory]
-- These are scripted stick inputs, not telemetry or a camera spline.
-- Start from one in-flight state. No corrections or teleporting on the way.
-- AIR, Sport. Each step holds a normalized pilot input for 50 ms (20 Hz)
-- with the same five 10 ms substeps and full-frame hull sweep as the widget.
local root=(arg[1] or ".").."/WIDGETS/GlowFly/"
local physics=assert(loadfile(root.."physics.lua"))()
local city=assert(loadfile(root.."city.lua"))()
local output=arg[2]
local sin,cos,rad=math.sin,math.cos,math.rad
local function fly(name,initial,inputs,events,spin)
  local x,y,z,vy,tilt,motor=table.unpack(initial)
  local p={classic=false,angle=false,power=100,boost=10,grip=100,maxRate=680}
  physics.reset(p,x,y,z,0)
  p.motor,p.vy=motor,vy
  tilt=rad(tilt)
  p.qw,p.qx=cos(tilt*.5),sin(tilt*.5)
  p.fy,p.fz,p.uy,p.uz=cos(tilt),sin(tilt),-sin(tilt),cos(tilt)
  -- An orbit starts mid-turn at the measured body rates. All four sticks
  -- are held constant for the entire orbit. Only the physics evolves it.
  if spin then
    local a,b,c,d,wx,wy,wz,vx=table.unpack(spin)
    p.qw,p.qx,p.qy,p.qz=a,b,c,d
    p.rx,p.ry,p.rz=1-2*(c*c+d*d),2*(b*c+a*d),2*(b*d-a*c)
    p.fx,p.fy,p.fz=2*(b*c-a*d),1-2*(b*b+d*d),2*(c*d+a*b)
    p.ux,p.uy,p.uz=2*(b*d+a*c),2*(c*d-a*b),1-2*(b*b+c*c)
    p.wx,p.wy,p.wz,p.vx=wx,wy,wz,vx
  end
  if pilot then pilot.start(name,p) end
  local file=output and assert(io.open(output.."/"..name..".txt","w"))
  local n,hits,tag,last,score=0,0,0,0,0
  local low,high,peak=z,z,0
  for _,cmd in ipairs(inputs) do
    local frames,t,e,a,r=table.unpack(cmd)
    for j=1,frames do
      n=n+1
      if pilot then pilot.move(name,t,e,a or 0,r or 0) end
      local x,y,z=p.x,p.y,p.z
      local impact=physics.integrate(p,.01,t,a or 0,e,r or 0,5,1)
      assert(not impact and p.z>.15 and not city.sweep(x,y,z,p.x,p.y,p.z,p.classic),
        ("%s hit at frame %d at %.2f,%.2f,%.2f"):format(name,n,p.x,p.y,p.z))
      local g,f,dir=city.pass(x,y,z,p)
      if g then
        hits=hits+1
        assert(g*dir==events[hits],name.." unexpected passage "..g.." at frame "..n)
        local now=n*5
        if g~=last or now-tag>90 then score,last,tag=score+1,g,now end
        print(("%s  %.2f s  crossing %+d  %.2f, %.2f, %.2f m"):format(
          name,(n-1+f)*.05,g*dir,x+f*(p.x-x),y+f*(p.y-y),z+f*(p.z-z)))
      end
      low,high=math.min(low,p.z),math.max(high,p.z)
      peak=math.max(peak,math.sqrt(p.vx*p.vx+p.vy*p.vy+p.vz*p.vz))
      if spin then
        local distance=math.sqrt(p.x*p.x+(p.y+103)^2)
        assert(math.abs(distance+initial[2]+103)<.20 and math.abs(p.z-initial[3])<.20, name.." failed to hold orbit")
      end
      if file then
        file:write("Q ",table.concat({p.x,p.y,p.z,p.qw,p.qx,p.qy,p.qz,t,p.vx,p.vy,p.vz,0,score,0,0,0,last,e,a or 0,r or 0}," "),"\n")
      end
    end
  end
  if file then file:close() end
  if pilot then pilot.finish(name,score,last) end
  assert(hits==#events,name.." missed an opening")
  print(("PASS %-8s %3d frames  altitude %.2f .. %.2f m  peak %.1f km/h"):format(name,n,low,high,peak*3.6))
end
-- Initial state = x, y, z, northward speed, nose elevation (deg), normalized RPM.
-- Commands = frame count, throttle, pitch, optional roll and yaw.
-- Default FALL 160 and CUT 100. Identical starting states and targets to 1.11.
-- Carry some throttle through the roof, then recover out of the steeper dive.
fly("atrium",{0,-195,3.2,14,-30,.408},{
  {40,.294,0},{5,.35,-.72},{6,.83,-.06},{4,.8,.25},{5,.24,.85},{10,.22,-.035},
  {10,.410,-.025},{16,.14,.17},{19,0,.095},{4,.04,-.55},{7,.942,-.395},{45,.354,0}
},{33,43,-43,34})
fly("speed",{0,-207,3.2,22,-30,.42},{
  {20,.33,0},{20,.30,0},{36,.303,0}
},{33,34})
fly("loft",{96,-219,3,14,-30,.408},{
  {35,.294,0},{4,.635,-.31},{10,.33,0},{6,.184,.21},{25,.218,0},{25,.30,0}
},{35,36})
fly("twins",{-97,-189,20.5,7.5,-78,.25},{
  {20,0,.108},{6,0,-.15},{3,.1,-.57},{6,.980,-.318},{29,.345,0},{24,.321,0}
},{-41,32})

-- Orbit with a 9 m radius at 10 m/s. The pole is 28 m high.
fly("orbit",{0,-112,22,0,0,.438139994894},{
  {113,.325489446,.121604289,-.205224491,-.214690924}
},{},{.899129843,-.394507491,.188402173,.020832324,-.394703387,-.77953023,.686374357,10})
-- Upward-facing trippy spin. Camera angle stays at the default 30 deg.
fly("trippy",{0,-108,2.8,0,0,.627593418997},{
  {97,.525936907,.055180797,.453866816,-.223038222}
},{},{.112423588,.047442937,.598979016,.791412814,-.154920593,2.492741546,.722661189,13})
-- Dive the skylight, pitch forward through inverted, thrust backward,
-- clear the south portal in reverse and coast with the doorway in view.
fly("matty",{0,-176,17.5,9,-54,.33},{
 {12,.08,.18},{5,0,.27},{9,0,.85},{7,.930,.215},{6,.15,.62},{40,.258,0}
},{-43,-33})
