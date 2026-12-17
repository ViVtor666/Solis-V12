-- Solis / Light check
-- Bench tool. Keep aircraft unpowered. LED colors only, no writes to model.
local rgb,rect,txt=lcd.RGB,lcd.drawFilledRectangle,lcd.drawText
local bg,card,dim=rgb(10,15,30),rgb(23,32,52),rgb(161,183,208)
local white,gold,ice,rose=rgb(245,246,243),rgb(255,191,101),rgb(97,231,228),rgb(255,117,155)
local ver,radio=getVersion()
local n=LED_STRIP_LENGTH or 0
local apply=applyRGBLedColors
local direct=n==7 and setRGBLedColor
local cfs=setCFSLedColor
local keys={"SW1","SW2","SW3","SW4","SW5","SW6"}
local used,raw,custom,logo={},0,0,false
local active,started,last=false,nil,nil
local hasFX,hasTest
local function present(name)
  if not fstat then return "?" end
  return fstat("/SCRIPTS/RGBLED/"..name..".lua") and "OK" or "MISSING"
end
local function init()
  hasFX=present("solis")
  hasTest=present("locate")
end
local function stop()
  if not active then return end
  for i=1,6 do
    if used[i]==1 then direct(i,0,0,0)
    elseif used[i]==2 then cfs(keys[i]) end
    used[i]=nil
  end
  if logo then direct(0,0,0,0) end
  apply()
  active,started,last=false,nil,nil
  raw,custom,logo=0,0,false
end
local function update(t,step)
  if last and t>=last and t-last<5 then return end
  last=t
  active=true
  raw,custom=0,0
  local pulse=step==8 and math.floor(100-80*math.cos((t%100)*.06283185)) or 0
  for i=1,6 do
    local v=step==i and 187 or pulse
    local r,g,b
    if i<=3 then r,g,b=v,v//3,v//13 else r,g,b=v//10,v*4//5,v end
    if direct and direct(i,r,g,b) then used[i]=1 raw=raw+1
    elseif cfs and cfs(keys[i],r,g,b) then used[i]=2 custom=custom+1 end
  end
  local l=step==7 and 174 or pulse
  logo=direct and direct(0,l,l//3,l//2)
  apply()
end
local function item(x,y,name,value,ink)
  txt(x,y,name,dim+SMLSIZE)
  txt(x+135,y,value,RIGHT+SMLSIZE+ink)
end
local function run(event)
  if not event or (event~=0 and (event==EVT_VIRTUAL_EXIT or event==EVT_EXIT_BREAK)) then stop() return 2 end
  if not hasFX then init() end
  local locked=getRSSI and (getRSSI() or 0)>0
  local now=getTime()
  if locked then started=now end
  if not started or now<started then started=now end
  local t=now-started
  local step=math.min(8,1+(t%1000)//100)
  local ready=apply and (direct or cfs)
  if ready and not locked then update(t,step) else stop() end
  lcd.clear()
  rect(0,0,320,240,bg)
  rect(0,0,320,30,card)
  txt(10,5,"SOLIS",white+BOLD)
  txt(309,7,tostring(radio).."  "..tostring(ver),dim+RIGHT+SMLSIZE)
  item(11,36,"solis.lua",hasFX,hasFX=="OK" and ice or rose)
  item(170,36,"locate.lua",hasTest,hasTest=="OK" and ice or rose)
  for i=1,6 do
    local x=17+(i-1)*40+(i>3 and 66 or 0)
    local on=active and (step==i or step==8)
    rect(x,67,20,34,on and (i<4 and gold or ice) or card)
    txt(x+10,74,tostring(i),SMLSIZE+CENTER+(on and bg or dim))
  end
  txt(160,69,"AUX",CENTER+BOLD+((active and (step==7 or step==8)) and rose or dim))
  txt(160,108,"Commands accepted",CENTER+dim+SMLSIZE)
  txt(10,130,"RAW  "..raw,ice+SMLSIZE)
  txt(104,130,"CFS  "..custom,gold+SMLSIZE)
  txt(308,130,"AUX 0  "..(logo and "OK" or "--"),RIGHT+SMLSIZE+white)
  local state=locked and "Power off the aircraft" or not ready and "No LED API" or
    (step==8 and "Pulse / all" or step==7 and "AUX 0 / strip" or "Switch / "..step)
  txt(160,157,state,CENTER+BOLD+((locked or not ready) and rose or white))
  txt(160,183,step==7 and "Power LED belongs to EdgeTX" or
    "Enable Lua Override for ON + OFF",CENTER+SMLSIZE+gold)
  rect(0,210,320,30,card)
  txt(10,216,"LED API  "..(ready and "OK" or "--").."   /   "..n,dim+SMLSIZE)
  txt(308,216,"RTN: exit",RIGHT+SMLSIZE+white)
  return 0
end
return {init=init,run=run}
