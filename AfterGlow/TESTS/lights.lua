-- From COPY/: lua ../AfterGlow/TESTS/lights.lua
-- Expected 68% RGB vectors sampled from Solis 2.4.4 in SIM.
-- Column order after tick + sticks is AUX, SW1, SW2, SW3, SW4, SW5, SW6.
local path="WIDGETS/GlowFly/lights.lua"
local samples={
 {0,-1024,0,0,0, "301c39 0d0821 221033 140c36 130e38 13173f 0c0923"},
 {20,-1024,0,0,0, "321d3b 0d0821 331c39 8e635e 8d6461 242345 0c0923"},
 {35,1024,0,0,0, "67527a 251829 a36e5f 7c5457 705156 8d6f69 1c1529"},
 {55,650,-960,874,50, "385f8b 9f6b54 644344 351e2e 1a1c32 56434a 8b6c5d"},
 {105,-850,643,-991,-300, "5d1739 1a0a0e 42191f 5e232c 226696 0a1f2e 0a1c2a"},
 {115,0,0,0,0, "523961 2a1314 964346 2a1314 071620 20618f 071620"},
 {125,1024,-1024,1024,1024, "356e9a a9594f 3d201d 3d201d 0e2a3e 0e2a3e 2776ad"},
 {135,1024,1024,-1024,-1024, "9a395d 3b1f1c 3b1f1c a7584e 2776ad 0e2a3e 0e2a3e"}
}
local function exercise(mask,strip,aux)
 local pixels,frames,released={},0,0
 local function set(i,r,g,b)
   assert(i>=0 and i<=6)
   pixels[i+1]=("%02x%02x%02x"):format(r,g,b)
 end
 LED_STRIP_LENGTH,BLING_LED_STRIP_LENGTH=strip,aux
 function setRGBLedColor(i,r,g,b)
   assert(strip==7)
   if i==0 then assert(aux==1) elseif mask[i] then return false end
   set(i,r,g,b)
   return true
 end
 function setCFSLedColor(key,...)
   local i=tonumber(key:match("^SW([1-6])$"))
   assert(mask[i])
   if select("#",...)==0 then released=released+1 pixels[i+1]="off"
   else set(i,...) end
   return true
 end
 function applyRGBLedColors() frames=frames+1 end
 local lights=dofile(path)
 lights.stop()
 assert(frames==0)
 for i,a in ipairs(samples) do
   pixels={}
   lights.run(a[1],a[2],a[3],a[4],a[5])
   assert(frames==i)
   if aux==1 then assert(table.concat(pixels," ")==a[6])
   else assert(not pixels[1] and table.concat(pixels," ",2,7)==a[6]:sub(8)) end
 end
 -- Subframe and idle gating. Ignore changes under 8 raw units.
 local n=#samples
 lights.run(138,0,0,0,0)
 lights.run(140,1017,1024,-1024,-1024)
 assert(frames==n)
 lights.run(145,1017,1024,-1024,-1024)
 lights.run(150,1016,1024,-1024,-1024)
 assert(frames==n+2)
 lights.stop()
 lights.stop()
 assert(frames==n+3 and (aux~=1 or pixels[1]=="000000"))
 local count=0
 for i=1,6 do
   if mask[i] then count=count+1 end
   assert(pixels[i+1]==(mask[i] and "off" or "000000"))
 end
 assert(released==count)
 -- Restart at the same breathing phase after a stop or timer wrap.
 lights.run(170,-1024,0,0,0)
 lights.run(0,-1024,0,0,0)
 assert(frames==n+5 and table.concat(pixels," ",2,7)==samples[1][6]:sub(8))
end
exercise({},7,1)
exercise({true,false,true,true,false,false},7,1)
exercise({true,true,true,true,true,true},6,0)
exercise({},7,0)
applyRGBLedColors=nil
local unavailable=dofile(path)
unavailable.run(0,-1024,0,0,0)
unavailable.stop()
print("PASS - Solis colour vectors, sweep, mixed CFS, idle, release, timer wrap")
