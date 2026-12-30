-- AfterGlow 2.5   Race campaign snapshots. Only loaded for the racers.
-- bld25A/B = REDLINE, nit25A/B = NIGHT SHIFT. No legacy paths here.
-- Each of 45 decimal fields is best points * 10 + best medal [1..4].
-- Zero means unplayed. 3 magic + 5 generation + 45*8 + 5 checksum + !
local stem={"bld25","nit25"}
local tag={"RL1","NS1"}
local n=374
local sub,fmt=string.sub,string.format
local function blank()
 local s={}
 for i=1,45 do s[i]=0 end
 return s
end

local function valid(v)
 return type(v)=="number" and (v==0 or
  (v>=1 and v<=16777214 and v==math.floor(v) and v%10>=1 and v%10<=4))
end

local function encode(id,g,s)
 local parts,sum={fmt("%s%05d",tag[id],g)},g
 for i=1,45 do
  local v=s[i]
  parts[i+1]=fmt("%08d",v)
  sum=(sum*31+v%65521)%65521
 end
 parts[47]=fmt("%05d!",sum)
 return table.concat(parts)
end

-- EdgeTX returns no value on some successful SD operations. A clean
-- readback is required. Distinguish an I/O fault from a truncated save.
local function raw(path)
 local h=io.open(path,"r")
 if not h then return end
 local ok,d,err=pcall(io.read,h,n+1)
 local closed,rv,msg=pcall(io.close,h)
 if not ok or err or not closed or rv==false or msg or type(d)~="string" then return false end
 if #d==n then return d end
end

local function slot(path,id)
 local d=raw(path)
 if not d then return d end
 if sub(d,1,3)~=tag[id] or sub(d,-1)~="!" or string.find(sub(d,4,-2),"%D") then return end
 local g=tonumber(sub(d,4,8))
 if not g or g>=65536 then return end
 local s,sum={},g
 for i=1,45 do
  local v=tonumber(sub(d,i*8+1,i*8+8))
  if not valid(v) then return end
  s[i]=v
  sum=(sum*31+v%65521)%65521
 end
 if sum==tonumber(sub(d,-6,-2)) then return s,g end
end

-- Preserve the newest valid snapshot. On a device read fault use any
-- intact partner for this session, but refuse to overwrite either slot.
local function latest(root,id)
 local a,b=root..stem[id].."A.dat",root..stem[id].."B.dat"
 local s,g=slot(a,id)
 local t,h=slot(b,id)
 local fault=s==false or t==false
 if t and (not s or (h~=g and (h-g)%65536<32768)) then return t,fault,h,a end
 if s then return s,fault,g,b end
 return blank(),fault,-1,a
end
local function read(root,id)
 local ok,s,fault=pcall(latest,root,id)
 if ok then return s,fault end
 return blank(),true
end
local function save(root,id,s)
 local old,fault,g,path=latest(root,id)
 if fault or #s~=45 then return false end
 local changed=false
 for i=1,45 do
  local v,p=s[i],old[i]
  if not valid(v) then return false end
  local best=math.max(p//10,v//10)*10+math.max(p%10,v%10)
  if best~=p then old[i],changed=best,true end
 end
 if changed then
  local data=encode(id,(g+1)%65536,old)
  local h=io.open(path,"w")
  if not h then return false end
  local ok,written,err=pcall(io.write,h,data)
  local closed,rv,msg=pcall(io.close,h)
  if not ok or written==false or err or not closed or rv==false or msg or raw(path)~=data then return false end
 end
 -- Carry forward any stronger ranks found on disk since this widget opened.
 for i=1,45 do s[i]=old[i] end
 return true
end
local function write(root,id,s)
 if type(s)~="table" or not (io and io.open and io.read and io.write and io.close) then return false end
 local ok,verified=pcall(save,root,id,s)
 return ok and verified==true
end
return {read=read,write=write}
