-- Afterglow 1.00 | one phase-continuous EdgeTX background voice.
-- PLAY_NOW refreshes this voice's lifetime while keeping its sample phase.
-- No PCM fragments, foreground queue, beating, LFO or global audio flush.
local tone=playTone
local flags=(PLAY_BACKGROUND or 32)+(PLAY_NOW or 16)
local sqrt,abs,floor,min=math.sqrt,math.abs,math.floor,math.min
local sim=false
if getVersion then
  local _,id=getVersion()
  sim=id and string.find(id,"simu",1,true)
end
local last,hz
local function stop()
  if hz then tone(hz,0,0,flags,0,1) end
  last,hz=nil,nil
end
local function run(w,now)
  if not tone then return end
  local rev=w.arm==2
  local who=w.p.classic
  local speed=rev and w.drive or w.p.motor
  if w.arm==0 or not speed or speed<=.001 then stop() return end
  local dt=last and now-last or 5
  if dt<=0 then return end
  last=now
  -- Undo the two different thrust curves, preserving the integrator's
  -- spool time. In level flight pitch is linear in throttle at equilibrium.
  local u=speed
  if not rev then
    local c=who and .50 or .26
    local a=1+c
    local q=(speed-.09)/.91
    u=q<=.0001 and 0 or (q>=.9999 and 1 or 2*q/(a+sqrt(a*a-4*c*q)))
  end
  -- Avoid the mixer's bass boost below 330 Hz. LiteSnd narrows the sweep.
  local low=who and 452 or 338
  local span=who and 930 or 740
  if w.lite then low=who and 395 or 330 span=who and 610 or 485 end
  local target=low+span*u
  -- Sub-Hz ADC wander should not produce alternating notes on a steady
  -- stick. For larger motion, follow this frame's motor speed immediately.
  if not hz or abs(hz-target)>1.2 or u==0 or u==1 then hz=floor(target+.5) end
  -- Refresh ahead of expiry on the radio, including late frames. Desktop
  -- Companion consumes fragments ahead of the clock in its SDL queue.
  local duration=sim and min(79,dt*10-1) or 169
  tone(hz,duration,1,flags,0,1)
end
return {run=run,stop=stop}
