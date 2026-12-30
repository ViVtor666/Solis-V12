-- Native 320 x 240 draw helpers. The host owns the sound queue.
return function(root,tone)
 local f=math.floor
 local box,poly,seg,label,blit=lcd.drawFilledRectangle,lcd.drawFilledTriangle,lcd.drawLineWithClipping,lcd.drawText,lcd.drawBitmap
 local sm=SMLSIZE
 local function rect(x,y,w,h,c)
  x,y,w,h=f(x),f(y),f(w),f(h)
  if x<0 then w=w+x x=0 end
  if y<0 then h=h+y y=0 end
  if x+w>320 then w=320-x end
  if y+h>240 then h=240-y end
  if w>0 and h>0 then box(x,y,w,h,c) end
 end
 local function line(x,y,i,j,c)
  if (x<0 and i<0) or (y<0 and j<0) or (x>=320 and i>=320) or (y>=240 and j>=240) then return end
  seg(f(x),f(y),f(i),f(j),0,320,0,240,255,c)
 end
 local function tri(x,y,i,j,u,v,c)
  if (x<0 and i<0 and u<0) or (y<0 and j<0 and v<0) or (x>=320 and i>=320 and u>=320) or (y>=240 and j>=240 and v>=240) then return end
  poly(f(x),f(y),f(i),f(j),f(u),f(v),c)
 end
 local function text(x,y,s,c) label(f(x),f(y),s,sm+c) end
 local a
 local function bitmap(n)
  local b=Bitmap and Bitmap.open and Bitmap.open(root..n)
  if b and (not Bitmap.getSize or (Bitmap.getSize(b) or 0)>0) then return b end
  a.missing=n
 end
 local function show(b,x,y) if b then blit(b,f(x),f(y)) end end
 a={rect=rect,line=line,tri=tri,text=text,rgb=lcd.RGB,bitmap=bitmap,blit=show,tone=tone}
 return a
end
