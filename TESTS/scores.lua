-- Run from the extracted package root. No SD card is touched.
local root="/WIDGETS/GlowArc/"
local A,B=root.."arc22A.dat",root.."arc22B.dat"
local oldA,oldB=root.."arc21A.dat",root.."arc21B.dat"
local files,writes,opened={},0,0
local cut,fault,ro,returns
local mock={
 open=function(path,mode)
  assert(path==A or path==B or (mode=="r" and (path==oldA or path==oldB)))
  if mode=="r" then
   if files[path]==nil then return end
  elseif mode=="w" then
   if ro then return end
   writes=writes+1
   files[path]=""
  else error(mode) end
  opened=opened+1
  return {path,mode}
 end,
 read=function(f,n)
  assert(f[2]=="r" and n>0 and n<=512)
  if fault=="read" or fault==f[1] then error("device removed") end
  if fault=="readNil" then return nil,"I/O error" end
  return files[f[1]]:sub(1,n)
 end,
 write=function(f,s)
  assert(f[2]=="w")
  if fault=="write" then error("SD card full") end
  if fault=="writeNil" then return nil,"I/O error" end
  files[f[1]]=s:sub(1,cut or #s)
  if returns then return f end
 end,
 close=function(f) f[2]=false opened=opened-1 end
}
local env=setmetatable({io=mock},{__index=_G})
local function boot()
 return assert(loadfile("COPY/WIDGETS/GlowArc/scores.lua","t",env))()
end
local m=boot()
local function scores(k)
 local t={}
 for i=1,72 do t[i]=k==0 and 0 or i*192973+k end
 return t
end
local function check(expected)
 local s=boot().read(root)
 assert(#s==72 and opened==0)
 for i=1,72 do assert(s[i]==expected[i],"bad slot "..i) end
end
local zero,one,two,three,four=scores(0),scores(1),scores(2),scores(3),scores(4)
one[5]=24.89
check(zero)
assert(m.write(root,one) and writes==1 and files[A] and not files[B])
assert(one[5]==24.89)
one[5]=24
check(one)
assert(m.write(root,zero) and m.write(root,one) and writes==1)
two[19]=0
assert(m.write(root,two) and files[B] and writes==2)
assert(two[19]==0)
two[19]=one[19]
check(two)
local goodB=files[B]
returns=true
-- Simulate power loss at every possible offset. Even a successful
-- io.write return does not make a short file valid.
for i=0,#goodB-1 do
 cut=i
 assert(not m.write(root,three) and files[B]==goodB)
 check(two)
end
cut=nil
assert(m.write(root,three))
check(three)
local goodA=files[A]
assert(#goodA==500)
for i=1,#goodA do
 files[A]=goodA:sub(1,i-1)..string.char((goodA:byte(i)+1)%256)..goodA:sub(i+1)
 check(two)
end
for _,junk in ipairs({"junk","\0"," "}) do
 files[A]=goodA..junk
 check(two)
end
files[A]=goodA:sub(1,8).." "..goodA:sub(10)
check(two)
files[A]=goodA
ro=true
assert(not m.write(root,four))
ro=false
for _,reason in ipairs({"write","writeNil"}) do
 fault=reason
 assert(not m.write(root,four))
 check(three)
end
files[B]=goodB
local before=writes
for _,reason in ipairs({"read","readNil",A,B}) do
 fault=reason
 check(reason==A and two or reason==B and three or zero)
 assert(not m.write(root,four) and writes==before)
end
fault=nil
for _,bad in ipairs({false,-1,16777216,100000000,0/0,math.huge,"22"}) do
 local s=scores(4)
 s[45]=bad
 assert(not m.write(root,s))
end
assert(not m.write(root,nil) and not m.write(root,{1}) and writes==before)
four[1],four[27],four[72]=99999999,99999998,16777215
assert(m.write(root,four))
check(four)
env.io=false
check(zero)
assert(not m.write(root,four))
env.io=mock
files[A],files[B]="junk","broken"
check(zero)
assert(m.write(root,one))
check(one)
local function record(g,t,legacy)
 local data=string.format(legacy and "AG2%05d" or "AG3%05d",g)
 local sum=g
 for i=1,legacy and 45 or 72 do
  data=data..string.format((legacy or i<=27) and "%08d" or "%06x",t[i])
  sum=(sum*31+t[i])%65521
 end
 return data..string.format("%05d!",sum)
end
files[A],files[B]=record(65534,one),record(65535,two)
check(two)
assert(m.write(root,three) and files[A]==record(0,three))
check(three)
assert(m.write(root,four) and files[B]==record(1,four))
check(four)
-- 2.1 to 2.2. Old saves are read-only, including when the new
-- pair is empty or corrupt. A valid new slot takes precedence.
local old1,old2=record(123,one,true),record(124,two,true)
files[oldA],files[oldB]=old1,old2
check(four)
files[A],files[B]=nil,"corrupt"
local migrated=scores(0)
for i=1,27 do if i<19 or i>21 then migrated[i]=two[i] end end
check(migrated)
fault=oldA
assert(not m.write(root,four))
fault=nil
cut=123
assert(not m.write(root,four))
check(migrated)
cut=nil
local new=scores(0)
new[28]=14103
assert(m.write(root,new))
migrated[28]=14103
check(migrated)
assert(files[oldA]==old1 and files[oldB]==old2)
assert(m.write(root,four))
check(four)
-- Count Lua VM instructions with two healthy snapshots, including mock I/O.
local function bench(fn,...)
 local n=0
 debug.sethook(function() n=n+100 end,"",100)
 local result=fn(...)
 debug.sethook()
 assert(result and opened==0 and n<13000)
 return n
end
local r=bench(m.read,root)
local w=bench(m.write,root,scores(8))
print("PASS 72 scores, legacy migration, rollback, corruption, range, sequence wrap, readback and offline SD. Approx Lua instructions read",r,"write",w)
