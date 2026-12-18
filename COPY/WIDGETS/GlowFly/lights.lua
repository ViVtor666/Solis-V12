-- Afterglow | Solis 2.4.4 SIM choreography, MIT, Solis contributors.
-- run(ticks, throttle, yaw, roll, pitch) takes the widget's raw stick
-- snapshot. The caller verifies ARCADE / RF off and calls stop on exit.
local apply,cfs=applyRGBLedColors,setCFSLedColor
local rgb=LED_STRIP_LENGTH==7 and setRGBLedColor
if not apply or not (rgb or cfs) then
  local function off() end
  return {run=off,stop=off}
end
local aux=rgb and (not BLING_LED_STRIP_LENGTH or BLING_LED_STRIP_LENGTH==1)
local keys={"SW1","SW2","SW3","SW4","SW5","SW6"}
local cos,floor,abs=math.cos,math.floor,math.abs
local gain=68*.01
local first,last,sent,prevH,prevY,prevR,prevP,intro

-- Direct RGB slots can be owned by EdgeTX. Try the individual CFS
-- override in that case. No writes to the radio's stored colour settings.
-- All palette channels are in [0,255] before the 68% brightness scale.
local function pixel(i,r,g,b)
  r=floor(.5+r*gain)
  g=floor(.5+g*gain)
  b=floor(.5+b*gain)
  if rgb and rgb(i,r,g,b) then return end
  if cfs then cfs(keys[i],r,g,b) end
end
local function stop()
  if sent then
    for i=1,6 do
      if not (rgb and rgb(i,0,0,0)) and cfs then cfs(keys[i]) end
    end
    if aux then rgb(0,0,0,0) end
    apply()
  end
  first,last,sent=nil,nil,nil
end

local function smooth(a)
  if a<=0 then return 0 end
  if a>=1 then return 1 end
  return a*a*(3-2*a)
end
-- Compute one envelope per speaker distance, shared by mirrored lights.
local function sweep(age,n)
  local a=age-15*n
  local mix=.16+.84*smooth((a-26)/59)
  local pulse=smooth(a/22)*(1-smooth((a-22)/46))
  local edge=1-.2*n
  return mix,(1-mix)*(32*edge+218*pulse),
             (1-mix)*(20*edge+155*pulse),
             (1-mix)*(92*edge+73*pulse)
end
-- Three triangular highlights without a per-pixel loop. The centre
-- light receives exactly the weight not yet transferred to an edge.
local function weights(base,g,x)
  if x<0 then return base-g*x,base+g*(1+x),base end
  return base,base+g*(1-x),base+g*x
end
local function run(t,h,y,r,p)
  if last and t>=last and t-last<5 then return end
  if not last or t<last then first,prevH,intro,sent=t,nil,true,nil end
  last=t
  local age=t-first
  if intro and age>=115 then intro,sent=false,nil end
  if not prevH or abs(h-prevH)>=8 or abs(y-prevY)>=8 or
       abs(r-prevR)>=8 or abs(p-prevP)>=8 then
    prevH,prevY,prevR,prevP=h,y,r,p
  elseif not intro and sent and t-sent<10 then
    return
  end
  sent=t
  h=(prevH+1024)/2048
  y=prevY/1024
  r=prevR/1024
  p=abs(prevP)/1024
  -- Extended limits / calibration overshoot.
  if h<0 then h=0 elseif h>1 then h=1 end
  if y< -1 then y=-1 elseif y>1 then y=1 end
  if r< -1 then r=-1 elseif r>1 then r=1 end
  if p>1 then p=1 end

  local breath=.5-.5*cos((t%170)*6.2831853/170)
  local green=92+43*h
  local l,m,n=weights(.08+.06*breath+.24*h,.62,y)
  local u,v,w=weights(.12+.09*breath*(1-p)+.24*p,.64,r)
  if intro then
    local a,b,c,d=sweep(age,2)
    local e,f,g,i=sweep(age,1)
    local j,k,o,q=sweep(age,0)
    pixel(1,255*l*a+b,green*l*a+c,119*l*a+d)
    pixel(4,57*u*j+k,173*u*j+o,255*u*j+q)
    pixel(2,255*m*e+f,green*m*e+g,119*m*e+i)
    pixel(5,57*v*e+f,173*v*e+g,255*v*e+i)
    pixel(3,255*n*j+k,green*n*j+o,119*n*j+q)
    pixel(6,57*w*a+b,173*w*a+c,255*w*a+d)
  else
    pixel(1,255*l,green*l,119*l)
    pixel(4,57*u,173*u,255*u)
    pixel(2,255*m,green*m,119*m)
    pixel(5,57*v,173*v,255*v)
    pixel(3,255*n,green*n,119*n)
    pixel(6,57*w,173*w,255*w)
  end
  if aux then
    local x=.42+.44*h+.1*breath
    rgb(0,floor(.5+(169-84*r)*x*gain),floor(.5+(99+42*r+36*h)*x*gain),
        floor(.5+(200+47*r)*x*gain))
  end
  apply()
end
return {run=run,stop=stop}
