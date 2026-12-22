-- Calibrated throttle-response checks. Motor-speed transients are part of each measurement.
local E=dofile("WIDGETS/GlowFly/physics.lua")
local function near(a,b,eps)
  assert(math.abs(a-b)<eps,("expected %.10f got %.10f"):format(b,a))
end
local function start(micro,angle,speed)
  local p={classic=micro,angle=angle}
  E.reset(p,0,0,50,0)
  p.motor=p.hoverRPM
  p.vy=speed or 0
  return p
end
local function run(p,t,batches)
  for _=1,batches do E.integrate(p,.01,t,0,0,0,5) end
  return p.vz
end
local fields=0
for _,micro in ipairs({true,false}) do
 for _,angle in ipairs({false,true}) do
  local neutral=start(micro,angle)
  local trim=neutral.hover
  near(trim,micro and .32 or .24,1e-9)
  near(run(neutral,trim,200),0,1e-8)
  near(neutral.z,50,1e-8)
  local last=-100
  for i=0,1000 do
   local cmd=i*.001
   local p=start(micro,angle)
   local vz=run(p,cmd,1)
   assert(vz>last)
   last=vz
   -- At the requested RPM with no residual motion, the thrust margin
   -- over trim follows a smooth knee, reaching +33% or +29% at full throttle.
   if cmd>=trim then
    local q=start(micro,angle)
    q.motor=.09+.91*cmd*(1+(micro and .50 or .26)*(1-cmd))
    local excess=9.81*((q.motor/q.hoverRPM)^2-1)
    E.step(q,.01,cmd,0,0,0)
    local delta=q.motor-q.hoverRPM
    local gain=1+1.2*(micro and .33 or .29)*delta/(delta+.2*(1-q.hoverRPM))
    near(q.vz*100,gain*excess,1e-9)
    fields=fields+1
   end
  end
  near(run(start(micro,angle),1,1),micro and 1.470043 or 2.836557,1e-6)
  near(run(start(micro,angle),trim+.12,1),micro and .240182 or .310445,1e-6)
  local lo=start(micro,angle)
  run(lo,0,20)
  local vx=start(micro,angle,15)
  run(vx,0,20)
  near(50-lo.z,micro and 8.485202 or 8.329080,1e-6)
  near(50-vx.z,micro and 5.833845 or 5.297409,1e-6)
 end
end
print('Calibrated thrust and monotonic response',fields,'above-trim thrust checks')
