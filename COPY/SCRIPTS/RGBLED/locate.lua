-- V12 seven slots: try free switch LEDs, otherwise respect their Lua Override.
local rawCFS=setCFSLedColor
local slots={SW1=1,SW2=2,SW3=3,SW4=4,SW5=5,SW6=6}
local function setCFSLedColor(key,r,g,b)
  local i=slots[key]
  if setRGBLedColor and i and LED_STRIP_LENGTH==7 and setRGBLedColor(i,r or 0,g or 0,b or 0) then return true end
  if rawCFS then
    if r==nil then return rawCFS(key) end
    return rawCFS(key,r,g,b)
  end
end
-- Ground test only. One cyan switch per second, then optional slot 0
-- in amber for two seconds, then all dark for one. Repeats every 9 s.
local AUX=0 -- Optional decorative slot, not the power indicator. Set -1 to skip.
local keys={'SW1','SW2','SW3','SW4','SW5','SW6'}
local start,prev,aux
local function init()
  start=getTime()
  prev=nil
  aux=AUX>=0 and setRGBLedColor and LED_STRIP_LENGTH==7 and (not BLING_LED_STRIP_LENGTH or BLING_LED_STRIP_LENGTH==1)
end
local function run()
  if not applyRGBLedColors or not (rawCFS or (setRGBLedColor and LED_STRIP_LENGTH==7)) then return end
  local t=getTime()
  if not start or t<start then init() end
  local step=((t-start)%900)//100+1
  if step==prev then return end
  prev=step
  if aux then
    if step==7 or step==8 then setRGBLedColor(AUX,188,74,4)
    else setRGBLedColor(AUX,0,0,0) end
  end
  for i=1,6 do
    if step==i then setCFSLedColor(keys[i],4,153,193)
    else setCFSLedColor(keys[i],0,0,0) end
  end
  applyRGBLedColors()
end
local function background()
  if prev then
    for i=1,6 do setCFSLedColor(keys[i]) end
    if aux then setRGBLedColor(AUX,0,0,0) end
    applyRGBLedColors()
    prev,start=nil,nil
  end
end
return {init=init,run=run,background=background}
