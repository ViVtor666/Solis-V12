debug.setmetatable('',nil)
assert(getmetatable('')==nil)
local function ignore() end
local drawing=false
local function tap(fn)
  return function(...)
    if drawing then fn(...) end
  end
end
lcd={
 RGB=function(r,g,b) if g then return (r<<16) | (g<<8) | b end return r end,
 drawFilledRectangle=tap(rect),
 drawBitmapPattern=tap(mask),
 drawFilledTriangle=tap(tri),
 drawLine=tap(line),
 drawLineWithClipping=tap(clip),
 drawBitmap=tap(bitmap),
 drawFilledCircle=tap(disc)
}
Bitmap={
  open=function(path)
    local w,h=bitmapSize(path)
    if not w then return nil end
    return {path=path,w=w,h=h}
  end,
  getSize=function(b) return b.w,b.h end
}
VALUE,BOOL,SOURCE,SOLID,SMLSIZE,LED_STRIP_LENGTH,CHOICE=0,1,2,255,0,7,8
local now,modelName,rssi,lights,applied=0,'Seeker 3',90,{},0
local keys={'FM','RQly','RxBt','Curr','Capa','1RSS','RSNR','RFMD','TPWR','Ptch','Roll','Yaw','TxBt','thr','ail','rud','ele','ch5'}
local ids={}
for i,k in ipairs(keys) do ids[k]=i end
local samples
model={getInfo=function() return {name=modelName,filename='model.yml'} end,
 getCustomFunction=function(id)return {name='',active=0,switch=0} end,
 getModule=function(id)return {Type=0} end}
function getTime()return now end
function getDateTime()return {mon=12,day=17,hour=16,min=48} end
function getRSSI()return rssi end
function getFieldInfo(key) if ids[key] then return {id=ids[key]} end end
function getValue(key) return samples[keys[key] or key] end
function getSourceValue(key)
  local v=getValue(key)
  return v,v~=nil,true
end
-- The only SD assets available to this fixture come from the supplied release.
function loadScript(path)
  local source=modules[path]
  if source then return assert(load(source,'@'..path,'t')) end
end
function dofile(path)
  local fn=assert(loadScript(path),'missing release module '..path)
  return fn()
end
function fstat()return {} end
playFile=ignore
playTone=ignore
function setRGBLedColor(i,r,g,b)
  lights[i]={r,g,b}
  return true
end
function applyRGBLedColors() applied=applied+1 end
