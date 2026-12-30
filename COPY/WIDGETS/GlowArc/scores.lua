-- Two alternating 500-byte snapshots. 27 arcade records use eight
-- decimal digits. 15 operations x 3 aircraft use six hex digits each.
-- The low decimal digit of a chapter holds its best rank (1..4).
-- Retain 2.1 snapshots untouched. Dead Air starts a new campaign.
local files={"arc22A.dat","arc22B.dat"}
local oldFiles={"arc21A.dat","arc21B.dat"}
local sub,fmt,find=string.sub,string.format,string.find
local function blank()
 local s={}
 for i=1,72 do s[i]=0 end
 return s
end

local function encode(gen,s)
 local parts={fmt("AG3%05d",gen)}
 local sum=gen
 for i=1,72 do
  local v=s[i]
  parts[i+1]=fmt(i<=27 and "%08d" or "%06x",v)
  sum=(sum*31+v)%65521
 end
 parts[74]=fmt("%05d!",sum)
 return table.concat(parts)
end

-- EdgeTX io functions take the handle explicitly. Read one extra byte
-- to reject trailing garbage. Close the handle on a Lua I/O exception.
local function raw(path,size)
 local f=io.open(path,"r")
 if not f then return end
 local ok,data=pcall(io.read,f,size+1)
 io.close(f)
 if not ok or type(data)~="string" then return false end
 if #data==size then return data end
end

local function slot(path,legacy)
 local data=raw(path,legacy and 374 or 500)
 if not data then return data end
 if sub(data,-1)~="!" then return end
 if legacy then
  if sub(data,1,3)~="AG2" or find(sub(data,4,-2),"%D") then return end
 elseif sub(data,1,3)~="AG3" or find(sub(data,4,224),"%D")
    or find(sub(data,225,494),"[^0-9a-f]") or find(sub(data,495,499),"%D") then return end
 local gen=tonumber(sub(data,4,8))
 if not gen or gen>=65536 then return end
 local sum,s=gen,{}
 for i=1,legacy and 45 or 72 do
  local v
  if i<=27 or legacy then
   local n=i*8
   v=tonumber(sub(data,n+1,n+8))
  else
   local n=224+(i-28)*6
   v=tonumber(sub(data,n+1,n+6),16)
  end
  s[i]=v
  sum=(sum*31+v)%65521
 end
 if sum==tonumber(sub(data,-6,-2)) then return s,gen end
end

local function pair(root,paths,legacy)
 local a,ga=slot(root..paths[1],legacy)
 local b,gb=slot(root..paths[2],legacy)
 local interrupted=a==false or b==false
 if b and (not a or ((gb-ga)%65536<32768 and gb~=ga)) then return b,gb,1,interrupted end
 if a then return a,ga,2,interrupted end
 return nil,-1,1,interrupted
end

local function latest(root)
 local s,gen,target,interrupted=pair(root,files,false)
 if s then return s,gen,target,interrupted end
 local legacy,_,_,fault=pair(root,oldFiles,true)
 s=blank()
 if legacy then
  for i=1,27 do
   if i<19 or i>21 then s[i]=legacy[i] end
  end
 end
 return s,-1,1,interrupted or fault
end

local function read(root)
 local ok,s=pcall(latest,root)
 if ok then return s end
 return blank()
end

local function save(root,s)
 local old,gen,target,interrupted=latest(root)
 if interrupted then return false end
 local changed=false
 for i=1,72 do
  local v=s[i]
  if type(v)~="number" or not (v>=0 and v<(i<=27 and 100000000 or 16777216)) then return false end
  v=math.floor(v)
  if v>old[i] then old[i],changed=v,true end
 end
 if not changed then return true end
 local path=root..files[target]
 local data=encode((gen+1)%65536,old)
 local f=io.open(path,"w")
 if not f then return false end
 local ok,written,err=pcall(io.write,f,data)
 io.close(f)
 return ok and written~=false and not err and raw(path,500)==data
end

local function write(root,s)
 if not (io and io.open and io.read and io.write and io.close and type(s)=="table") then return false end
 local ok,verified=pcall(save,root,s)
 return ok and verified==true
end
return {read=read,write=write}
