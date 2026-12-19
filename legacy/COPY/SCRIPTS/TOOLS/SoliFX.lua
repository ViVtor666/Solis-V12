-- Solis / Sound check
-- EdgeTX colour V12 one-time tool. Keep aircraft unpowered and props off.
-- This is an audition only. It never writes model data or drives channels.
local names={"Ceramic","Boost","Arcade","Ratchet","Orbit","Low battery","Link","SIM / Model","Startup","Shutdown"}
local choice,playing,missing=1,nil,nil
-- Time in 10 ms ticks. Only local playback requests are gated.
local GAP,TAIL=30,12
local rgb,rect,txt=lcd.RGB,lcd.drawFilledRectangle,lcd.drawText
local bg,card,dim=rgb(10,15,30),rgb(23,32,52),rgb(161,183,208)
local white,gold,ice,rose=rgb(245,246,243),rgb(255,191,101),rgb(97,231,228),rgb(255,117,155)
local accents={gold,ice,rose,rgb(171,170,255),rgb(131,231,177)}
local folder="/SOUNDS/SOLIS/"
local singles={[6]="slow.wav",[8]="ssim.wav",[9]="hello.wav",[10]="bye.wav"}
local system="/SOUNDS/en/SYSTEM/"
local function paired()
  return choice<=5 or choice==7 or choice==8
end
local function file(arm)
  if choice==8 then return arm and "ssim.wav" or "smodel.wav" end
  if choice==7 then return arm and "slink.wav" or "slost.wav" end
  if choice>5 then return singles[choice] end
  return (arm and "sarm" or "sdis")..(choice==1 and "" or tostring(choice))..".wav"
end
-- Solis ships standard 44-byte-header mono 16-bit PCM, 32000 samples/s.
-- Each 10 ms holds 640 audio bytes. Round up so a partial tick is audible.
local function clip(path,name)
  if not fstat then missing="File info unavailable" return end
  local ok,stat=pcall(fstat,path..name)
  if not ok or not stat then missing="Missing "..name return end
  local size=type(stat)=="table" and stat.size or stat
  if type(size)~="number" or size<=44 then missing="Invalid "..name return end
  return {path=path..name,ticks=(size-44+639)//640}
end
local function audition()
  missing=nil
  local root=choice>=9 and system or folder
  local first=clip(root,file(true))
  if not first then return end
  local nextClip
  if paired() then
    nextClip=clip(root,file(false))
    if not nextClip then return end
  end
  local total=first.ticks+(nextClip and (GAP+nextClip.ticks) or 0)
  playFile(first.path)
  playing={index=choice,start=getTime(),total=total,ending=first.ticks,pending=nextClip}
end
-- A new selection cancels only a pending second sound. The current clip
-- finishes naturally. Repeated key presses never enqueue another preview.
local function update(now,cancel)
  local p=playing
  if not p then return 0 end
  local dt=now-p.start
  if dt<0 then playing=nil return 0 end
  if cancel and p.pending then p.pending=nil p.total=p.ending end
  if p.pending and dt>=p.ending+GAP then
    playFile(p.pending.path)
    p.total=dt+p.pending.ticks
    p.ending=p.total
    p.second=true
    p.pending=nil
  end
  if not p.pending and dt>=p.ending+TAIL then playing=nil return 0 end
  return dt
end
local function render(dt,live)
  local offset=choice>5 and 5 or 0
  local ink=accents[choice-offset]
  lcd.clear()
  rect(0,0,320,240,bg)
  rect(0,0,320,30,card)
  for i=0,6 do
    local h=5+math.min(i,6-i)*3
    rect(11+3*i,15-h//2,2,h,i<4 and gold or rose)
  end
  txt(40,5,"SOLIS",white+BOLD)
  txt(307,7,offset==5 and "ALERTS     2 / 2" or "ARM PAIRS     1 / 2",dim+RIGHT+SMLSIZE)
  for i=1,5 do
    local x,y=10,35+(i-1)*27
    local n=i+offset
    local selected=n==choice
    local fg=selected and bg or white
    if selected then rect(x,y,300,25,ink) end
    txt(22,y+3,n==10 and "10" or "0"..n,(selected and bg or dim)+SMLSIZE)
    txt(58,y+2,names[n],fg)
    if selected then
      local phase=live and "LOCK" or missing and "FILE" or not playing and "PLAY"
        or playing.index~=choice and "WAIT" or not paired() and "LISTEN"
        or choice==8 and (playing.second and "MODEL" or "SIM")
        or choice==7 and (playing.second and "LOST" or "LINK")
        or playing.second and "DISARM" or "ARM"
      txt(296,y+3,phase,fg+RIGHT+SMLSIZE)
    end
  end
  rect(10,176,300,3,card)
  if playing then
    local w=math.min(300,1+(dt*300)//playing.total)
    rect(10,176,w,3,accents[(playing.index-1)%5+1])
  end
  local msg=live and "Power off the aircraft" or missing
    or playing and playing.index~=choice and ("Playing "..names[playing.index])
    or choice<=5 and "ARM    /    DISARM" or choice==7 and "LINK   /   LOST" or choice==8 and "SIM    /    MODEL" or singles[choice]
  txt(160,185,msg,CENTER+SMLSIZE+((live or missing) and rose or ice))
  rect(0,210,320,30,card)
  txt(12,216,"Wheel: set",white+SMLSIZE)
  txt(160,216,live and "Locked" or playing and "Playing" or "Press: play",white+CENTER+SMLSIZE)
  txt(308,216,"RTN: exit",white+RIGHT+SMLSIZE)
end
local function run(event)
  if not event then return 2 end
  if event~=0 and (event==EVT_VIRTUAL_EXIT or event==EVT_EXIT_BREAK) then return 2 end
  local now=getTime()
  local live=getRSSI and (getRSSI() or 0)>0
  local dir=0
  if event~=0 then
    if event==EVT_ROT_LEFT or event==EVT_VIRTUAL_PREV or event==EVT_VIRTUAL_DEC then dir=-1
    elseif event==EVT_ROT_RIGHT or event==EVT_VIRTUAL_NEXT or event==EVT_VIRTUAL_INC then dir=1 end
  end
  if dir~=0 then
    choice=(choice-1+dir)%#names+1
    missing=nil
  end
  local dt=update(now,live or dir~=0)
  if not live and not playing and dir==0 and event~=0
     and (event==EVT_VIRTUAL_ENTER or event==EVT_ENTER_BREAK) then audition() end
  render(dt,live)
  return 0
end
return {run=run}
