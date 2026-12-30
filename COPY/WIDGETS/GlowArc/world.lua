-- Sky Lance / Dead Air. East, north, up. Geometry and
-- the colours of the sky both travel with the world, including inverted.
return function(a)
 local sin,cos,floor,abs,sqrt,min,max,atan=math.sin,math.cos,math.floor,math.abs,math.sqrt,math.min,math.max,math.atan
 local triangle=lcd and lcd.drawFilledTriangle or a.tri
 local dot=lcd and lcd.drawFilledCircle
 local fill=lcd and lcd.drawFilledRectangle or a.rect
 local line=lcd and lcd.drawLineWithClipping
 -- Only submit integer coordinates. Skip primitives entirely off screen.
 local function T(x,y,u,v,m,n,c)
  if (x<0 and u<0 and m<0) or (x>=320 and u>=320 and m>=320) or
     (y<0 and v<0 and n<0) or (y>=240 and v>=240 and n>=240) then return end
  triangle(floor(x),floor(y),floor(u),floor(v),floor(m),floor(n),c)
 end
 local function seg(x,y,u,v,c)
  if (x<0 and u<0) or (x>=320 and u>=320) or (y<0 and v<0) or (y>=240 and v>=240) then return end
  if line then line(floor(x),floor(y),floor(u),floor(v),0,320,0,240,255,c)
  else a.line(x,y,u,v,c) end
 end
 -- Band limits in camera space. The waterline is independent of heading.
 local bounds={151,113,94,80,68,58,50,42,35,28,21,15,10,6,3,0,-4,-9,-15,-23,-33,-47,-65,-89,-125,-154,-500}
 -- 1..16 sky, 17..27 earth, 28..29 sun, 30..31 clouds, 32..35 ridges,
 -- 36 dark, 37 light, 38 signal lamp, 39 foam, 40 shoals, 41 shadow.
 -- Packed RGB triplets. Only the active atmosphere expands to LCD flags.
 local palettes={
  -- Breakwater
  "\016\019\054\025\028\072\035\036\090\044\045\107\053\053\125\077\063\137\101\074\150\124\084\162\148\094\174\182\112\155\217\129\137\251\147\118\253\168\119\255\188\119\255\215\147\255\241\175\248\162\119\203\131\123\157\101\127\112\070\131\094\061\120\076\052\109\057\043\098\039\034\087\033\031\079\028\028\072\022\025\064\255\239\164\255\186\107\248\179\149\172\105\154\249\147\121\184\084\114\140\064\102\082\037\083\039\021\049\235\207\207\119\231\255\255\199\138\151\088\138\077\043\096",
  -- WhiteWake
  "\018\043\100\020\056\118\022\068\136\023\081\153\025\093\171\033\109\183\041\125\196\049\141\208\057\157\220\084\174\229\110\192\239\137\209\248\168\225\250\198\240\251\227\246\239\255\252\227\148\223\237\106\195\221\063\168\204\021\140\188\019\119\170\016\098\152\014\077\134\011\056\116\010\051\108\010\046\099\009\041\091\255\254\216\189\234\254\238\248\255\172\221\247\136\201\203\098\166\190\098\164\162\039\085\101\016\041\084\255\252\230\255\093\072\220\236\242\046\171\204\011\085\097",
  -- ColdEcho
  "\011\030\072\016\039\087\020\048\101\025\057\116\029\066\130\040\079\144\050\091\159\061\104\173\071\116\187\099\140\202\128\165\216\156\189\231\195\213\241\233\237\250\244\246\253\255\255\255\208\228\255\188\215\246\168\202\237\148\189\228\133\175\217\119\161\206\104\147\195\089\133\184\072\110\158\054\087\132\037\064\106\255\255\255\184\206\250\229\237\255\144\174\226\162\180\214\100\121\172\115\133\174\070\081\128\038\052\087\255\233\213\255\176\083\255\255\255\169\211\255\074\096\136",
  -- BlackReef
  "\017\015\039\025\019\048\033\024\058\041\028\067\049\032\076\065\042\083\081\052\089\097\061\096\113\071\102\154\076\092\194\082\081\235\087\071\242\117\072\248\147\072\252\174\102\255\201\131\229\115\054\195\099\063\162\082\071\128\066\080\109\055\073\089\045\066\070\034\058\050\023\051\039\019\045\029\015\040\018\011\034\255\232\133\255\157\055\224\129\101\114\052\076\189\081\073\145\049\067\129\055\081\084\032\061\027\016\043\255\213\128\255\091\038\245\172\082\135\056\079\065\036\061",
  -- Switchyard
  "\002\004\026\004\007\031\005\009\036\007\012\041\008\014\046\014\019\057\019\025\068\025\030\078\030\035\089\044\042\100\058\050\110\072\057\121\119\058\128\165\059\135\210\105\143\254\151\151\144\075\136\115\065\125\085\054\113\056\044\102\049\039\091\041\034\079\034\028\068\026\023\056\020\019\049\014\014\041\008\010\034\255\214\175\249\158\162\109\070\130\054\035\079\173\074\138\127\052\123\092\063\147\049\031\082\012\009\034\099\232\255\255\067\132\255\165\104\064\052\115\019\013\037",
  -- NeedleRun
  "\020\051\101\028\062\119\036\072\138\043\083\156\051\093\174\064\110\184\076\126\194\089\143\204\101\159\214\135\178\219\169\198\225\203\217\230\226\218\204\249\219\177\252\216\157\255\213\137\244\182\101\228\156\089\213\130\076\197\104\064\182\092\062\168\080\059\153\068\057\138\056\054\121\049\057\103\042\061\086\035\064\255\239\165\255\227\133\255\233\155\226\191\174\233\144\101\206\091\073\218\106\058\142\054\054\066\032\058\255\192\116\255\173\049\255\215\137\172\074\062\124\051\053",
  -- BlueHour
  "\006\015\046\010\020\055\014\026\064\018\031\072\022\036\081\028\045\091\034\054\100\040\063\110\046\072\119\066\092\136\087\112\154\107\132\171\143\158\193\178\184\214\217\208\207\255\232\200\142\159\196\115\139\180\087\120\164\060\100\148\050\086\132\040\072\116\029\057\100\019\043\084\016\035\075\013\026\065\010\018\056\255\246\230\197\188\189\185\159\174\072\066\103\117\128\167\062\071\123\064\082\121\036\046\083\018\024\050\233\235\255\255\185\089\179\200\229\096\140\179\032\060\103",
  -- IronTide
  "\013\023\046\016\033\060\018\042\074\021\052\087\023\061\101\035\073\109\047\084\117\059\096\125\071\107\133\093\132\151\116\157\168\138\182\186\171\204\204\203\226\221\229\238\218\255\249\215\168\203\200\130\180\184\093\156\167\055\133\151\046\120\141\037\107\132\028\094\122\019\081\112\016\067\096\014\054\079\011\040\063\255\226\154\212\200\147\219\216\207\116\142\161\131\166\167\092\132\134\077\133\128\035\067\085\020\043\066\241\241\232\255\154\085\208\238\234\095\171\184\025\062\088",
  -- SunMirror
  "\048\077\110\057\087\120\065\096\131\074\106\141\082\115\151\092\130\165\101\145\179\111\159\192\120\174\206\148\190\210\175\207\215\203\223\219\225\227\200\246\230\181\251\241\194\255\251\206\253\227\164\246\218\157\238\209\151\231\200\144\224\187\137\216\175\130\209\162\123\201\149\116\187\131\105\172\114\094\158\096\083\255\255\249\255\250\221\255\234\181\219\195\160\225\169\117\194\124\097\171\103\073\131\070\075\068\041\057\252\255\230\074\255\253\255\252\219\180\213\204\144\101\084",
  -- FalseNorth
  "\003\010\034\006\013\042\009\017\050\011\020\057\014\023\065\024\029\077\034\035\089\043\041\100\053\047\112\070\059\126\088\072\139\105\084\153\144\108\181\183\131\208\216\169\218\249\206\227\134\149\207\114\133\195\095\117\183\075\101\171\064\088\154\053\075\137\042\061\119\031\048\102\024\039\086\017\031\070\010\022\054\225\255\245\128\242\207\125\251\218\055\116\162\099\092\166\066\069\137\088\089\149\037\036\084\014\024\056\181\252\255\255\139\163\150\229\255\065\088\139\026\041\086",
  -- LongShadow
  "\020\039\069\027\053\080\034\067\092\040\081\103\047\095\114\063\108\119\078\122\124\094\135\128\109\148\133\140\171\143\171\193\153\202\216\163\229\219\147\255\222\131\255\235\169\255\247\207\189\188\100\150\162\096\110\135\093\071\109\089\063\098\082\056\087\075\048\076\067\040\065\060\033\054\057\027\044\055\020\033\052\255\255\241\255\231\140\246\222\153\158\185\127\172\180\114\126\149\095\101\134\080\052\082\062\026\041\055\248\222\192\255\192\080\225\213\146\116\144\074\044\068\062",
  -- Undertow
  "\020\014\039\027\016\043\033\018\047\040\019\050\046\021\054\057\025\058\068\029\062\078\033\065\089\037\069\116\045\072\142\053\074\169\061\077\206\072\063\242\083\049\249\128\062\255\172\074\177\063\064\155\054\065\133\044\066\111\035\067\097\031\062\084\027\057\070\022\051\056\018\046\043\016\040\031\014\034\018\012\028\255\178\073\242\057\038\209\081\059\118\048\070\153\064\072\099\034\060\122\041\064\052\019\045\025\013\036\255\206\092\255\076\031\245\130\058\146\048\064\067\020\044",
  -- GhostLine
  "\002\005\026\003\007\029\004\008\032\005\010\035\006\011\038\011\018\052\016\026\066\020\033\079\025\040\093\039\061\120\054\083\146\068\104\173\115\152\206\162\200\239\189\226\247\216\251\255\086\126\194\070\106\169\055\087\144\039\067\119\033\056\107\028\046\095\022\035\083\016\024\071\013\019\058\010\013\045\007\008\032\225\249\255\102\175\254\105\146\213\045\069\135\074\112\172\038\057\103\059\077\147\023\038\082\007\013\033\112\250\250\167\093\255\105\195\253\036\068\119\020\014\052",
  -- OpenCircuit
  "\011\017\038\015\022\046\020\026\054\024\031\062\028\035\070\035\041\078\041\048\086\048\054\094\054\060\102\084\083\116\113\107\130\143\130\144\181\161\166\219\192\187\237\209\184\255\226\180\172\133\141\148\114\132\125\096\124\101\077\115\085\068\105\069\059\096\053\050\086\037\041\076\031\033\064\024\025\052\018\017\040\255\245\236\217\182\150\133\133\166\066\063\108\140\101\133\086\060\108\076\071\107\047\036\071\024\019\043\255\224\130\255\071\073\199\165\193\093\080\105\050\037\068",
  -- LastLight
  "\011\007\029\018\009\036\026\011\043\033\013\050\040\015\057\057\019\065\075\023\072\092\026\080\109\030\087\150\039\081\191\049\075\232\058\069\244\088\076\255\117\082\255\147\102\255\176\122\244\087\060\213\073\067\183\058\074\152\044\081\130\039\077\107\033\073\085\028\069\062\022\065\049\018\054\035\013\044\022\009\033\255\213\130\255\091\039\255\142\092\140\033\073\228\074\072\140\037\064\137\034\070\055\016\042\023\011\033\255\255\190\227\045\068\255\153\094\166\039\060\066\017\051",
  -- PacificDusk
  "\037\032\083\043\042\095\049\053\108\054\063\120\060\073\132\073\087\152\086\101\172\098\115\192\111\129\212\140\131\214\168\134\215\197\136\217\226\164\200\255\192\183\255\223\212\255\253\240\249\179\199\212\154\189\174\128\179\137\103\169\117\091\159\097\080\149\076\068\138\056\056\128\046\048\110\037\041\091\027\033\073\255\253\236\255\193\151\255\198\217\195\143\203\182\131\182\231\171\199\136\106\154\100\079\152\040\034\083\226\158\223\255\191\131\253\218\187\178\167\223\073\055\118",
 }
 local rgb=a.rgb
 local skies={1,2,13,16}
 local function bands(p,dx,dy,q,f)
  if abs(dx)<.0015 and q>.01 then
   local start=dy>0 and 0 or 240
   for i=1,27 do
    local y=floor(113+dy*(f-bounds[i])/q)
    if dy>0 and y>start then
     if y>=240 then fill(0,start,320,240-start,p[i]) return end
     fill(0,start,320,y-start,p[i]) start=y
    elseif dy<0 and y<start then
     if y<=0 then fill(0,0,320,start,p[i]) return end
     fill(0,y,320,start-y,p[i]) start=y
    end
   end
   return
  end
  local dist=160*abs(dx)+127*abs(dy)+3
  local wing=160*abs(dy)+127*abs(dx)+3
  local x0,y0=160-wing*dy,113+wing*dx
  local wx,wy=2*wing*dy,-2*wing*dx
  local x,y=x0-dist*dx,y0-dist*dy
  -- Adjacent sky strips share both projected vertices. Convert each
  -- edge once, not six times across the two triangles and next strip.
  local x1,y1,x2,y2=floor(x),floor(y),floor(x+wx),floor(y+wy)
  local last=-dist
  local low=f-q*dist
  for i=1,27 do
   local edge=bounds[i]
   if edge<=low then
    if last<=-dist then fill(0,0,320,240,p[i])
    else
     local u,v=x0+dist*dx,y0+dist*dy
     local x3,y3=floor(u),floor(v)
     triangle(x1,y1,x2,y2,x3,y3,p[i])
     triangle(x3,y3,x2,y2,floor(u+wx),floor(v+wy),p[i])
    end
    break
   end
   if edge<f-q*last then
    local d=(f-edge)/q
    local u,v=x0+d*dx,y0+d*dy
    local x3,y3,x4,y4=floor(u),floor(v),floor(u+wx),floor(v+wy)
    triangle(x1,y1,x2,y2,x3,y3,p[i])
    triangle(x3,y3,x2,y2,x4,y4,p[i])
    last,x1,y1,x2,y2=d,x3,y3,x4,y4
   end
  end
 end
 -- Polygonal sun for firmware without a filled circle primitive.
 local function disc(x,y,r,c)
  local a,b=floor(r*.5+.5),floor(r*.866+.5)
  triangle(x-r,y,x-b,y-a,x-b,y+a,c)
  triangle(x-b,y-a,x-b,y+a,x-a,y-b,c)
  triangle(x-b,y+a,x-a,y-b,x-a,y+b,c)
  triangle(x-a,y-b,x-a,y+b,x+a,y-b,c)
  triangle(x+a,y-b,x-a,y+b,x+a,y+b,c)
  triangle(x-a,y-b,x,y-r,x+a,y-b,c)
  triangle(x-a,y+b,x,y+r,x+a,y+b,c)
  triangle(x+a,y-b,x+a,y+b,x+b,y-a,c)
  triangle(x+b,y-a,x+a,y+b,x+b,y+a,c)
  triangle(x+b,y-a,x+b,y+a,x+r,y,c)
 end
 local sunX={-.39,.46,-.30,.38,-.42,-.27,.43,-.32,-.42,.37,.38,-.37,.46,-.44,.24,.27}
 local sunZ={.23,.39,.48,.13,.31,.30,.12,.28,.33,.35,.21,.25,.30,.18,.17,.16}
 local radius={21,16,14,27,14,19,18,13,23,12,20,14,17,19,39,20}
 local function orb(s,p,dx,dy,h,id,focal,zoom)
  local u,v=sunX[id],sunZ[id]
  local z=u*s.fx+s.fy+v*s.fz
  if z<=.45 then return end
  local x=floor(160+(u*s.rx+s.ry+v*s.rz)*focal/z)
  local y=floor(113-(u*s.ux+s.uy+v*s.uz)*focal/z)
  local r=floor(radius[id]*zoom+.5)
  if x> -r and x<320+r and y> -r and y<240+r then
   if dot then
    dot(x,y,r,p[29]) dot(x,y,r-3,p[28])
    if id==10 or id==13 or id==5 then
     dot(floor(x+4*dy-3*dx),floor(y-4*dx-3*dy),r-4,p[5])
    else
     for i=1,3 do
      local j=i*(r-3)*.29
      local w=sqrt((r-3)^2-j*j)
      local a,b=x+j*dx,y+j*dy
      seg(a-w*dy,b+w*dx,a+w*dy,b-w*dx,p[29])
     end
    end
   else
    disc(x,y,r,p[28])
    if id==10 or id==13 or id==5 then
     disc(floor(x+4*dy-3*dx),floor(y-4*dx-3*dy),r-2,p[5])
    end
   end
  end
  if h<135 and h> -189 then
   local d=(x-160)*dy-(y-113)*dx
   if d> -191 and d<191 then
    local a,b=160+dx*h+d*dy,113+dy*h-d*dx
    dx,dy=dx*zoom,dy*zoom
    for i=1,5 do
     local k=i*i*3.96
     local off=(i*7%11-5)*(.82+i*.26)
     local w=1+(i*13)%10
     local l,t=a+dx*k+dy*off,b+dy*k-dx*off
     seg(l-w*dy,t+w*dx,l+w*dy,t-w*dx,i%3==0 and p[28] or p[29])
    end
   end
  end
 end
 -- A continuous compass ring of shore, mountains, weather and city shapes.
 -- Its seam is hidden in the periodic index. Tilted camera axes preserve
 -- the vertical direction of large structures when the player banks.
 local height={21,13,71,15,34,51,10,55,11,32,46,36,46,30,12,24}
 local function ridge(s,p,dx,dy,h,q,id,zoom)
  local x,y=160+h*dx,113+h*dy
  local u,v=dy,-dx
  local phase=atan(s.fx,s.fy)*1.90985932
  local d=105*zoom/q
  local w=(160*abs(dy)+127*abs(dx)+2)/d
  local first,last=floor(phase-w-.85)+1,floor(phase+w+.83)
  local du,dv=d*u,d*v
  -- The compass uses unit tangents. Only its world offsets change size.
  dx,dy=dx*zoom,dy*zoom
  local peak=height[id]
  local snow=id==3 or id==8 or id==10
  local city=id==5 or id==14 or id==1
  local storm=id==7 or id==14
  local cliff=id==6 or id==13 or id==8
  for i=first,last do
   local k=(i+id*11)%12
   local l=(i-phase)*d
   local a,b=x+u*l,y+v*l
   if id==10 then
    -- A ribbon of northern lights behind the mountains.
    local j,f=52+sin(i*1.570796)*22,52+sin((i+1)*1.570796)*22
    local m,n=a-dx*j,b-dy*j
    local e,g=a+du-dx*f,b+dv-dy*f
    local l,t=floor(e-du*.24-dx*24),floor(g-dv*.24-dy*24)
    local j,k,u,v=floor(m),floor(n),floor(e),floor(g)
    triangle(j,k,u,v,l,t,p[31])
    triangle(j,k,floor(m-du*.24-dx*24),floor(n-dv*.24-dy*24),l,t,p[31])
    triangle(j,k,u,v,floor(e-dx*9),floor(g-dy*9),p[30])
    if line then line(j,k,u,v,0,320,0,240,255,p[37]) end
   elseif k%2==1 or storm then
    local ht=storm and 19+k*11%33 or peak*.57+19+(k*17%32)
    local m,n=a-dx*ht,b-dy*ht
    local j,t=m+du*.5,n+dv*.5
    local extra=storm and 24 or 5
    local g,e=m-extra*dx,n-extra*dy
    local r,f=j-(extra+k%13)*dx,t-(extra+k%13)*dy
    local l1,l2,j1,j2=floor(m-du*.8),floor(n-dv*.8),floor(j),floor(t)
    g,e,r,f=floor(g),floor(e),floor(r),floor(f)
    triangle(l1,l2,g,e,j1,j2,p[31])
    triangle(g,e,r,f,j1,j2,p[31])
    triangle(r,f,j1,j2,floor(j+du*.58),floor(t+dv*.58),p[31])
    triangle(l1,l2,floor(j+dx*3),floor(t+dy*3),floor(j+du*.36),floor(t+dv*.36),p[30])
   end
   local ht=peak*(.42+(k*13%21)*.035)
   local j,t=a-dx*ht,b-dy*ht
   local z=k%2==1 and .10 or .34
   local ex,ey=a+du*(z+.07),b+dv*(z+.07)
   local m,n=ex-dx*(ht*.62+7),ey-dy*(ht*.62+7)
   local a1,b1,j1,t1=floor(a-du*.77),floor(b-dv*.77),floor(j),floor(t)
   local c,e,g,f=floor(a+du*.83),floor(b+dv*.83),floor(m),floor(n)
   triangle(a1,b1,j1,t1,c,e,p[32])
   triangle(j1,t1,floor(a-du*.05),floor(b-dv*.05),c,e,p[33])
   triangle(a1,b1,g,f,c,e,p[35])
   triangle(a1,b1,g,f,floor(ex),floor(ey),p[34])
   if cliff then
    local l,h=floor(j-du*.42),floor(t-dv*.42)
    triangle(l,h,j1,t1,a1,b1,p[32])
    triangle(g,f,c,e,floor(m+du*.37),floor(n+dv*.37),p[35])
   end
   if snow then
    local d=ht*.23
    T(j,t,j-du*.17+dx*d,t-dv*.17+dy*d,j+du*.21+dx*d,t+dv*.21+dy*d,p[37])
    T(j,t,j+du*.08+dx*d*1.5,t+dv*.08+dy*d*1.5,j+du*.22+dx*d,t+dv*.22+dy*d,p[39])
   elseif id==12 then
    seg(j,t,j+du*.21+dx*ht*.4,t+dv*.21+dy*ht*.4,p[38])
   elseif city and k%2==0 then
    local u,v=u*zoom,v*zoom
    for j=1,2 do
     local off=j*14-21
     local ox,oy=a+off*u,b+off*v
     local size=peak*(.52+(k*7+j*11)%17*.057)
     local ex,ey=ox-dx*size,oy-dy*size
     local l,m=floor(ex),floor(ey)
     local c,e=floor(ox+7*u),floor(oy+7*v)
     triangle(floor(ox),floor(oy),l,m,c,e,p[36])
     triangle(c,e,l,m,floor(ex+7*u),floor(ey+7*v),p[36])
     if line then line(l,m,floor(ex+5*u),floor(ey+5*v),0,320,0,240,255,p[38]) end
     if j==2 and line then line(l,m,floor(ex-12*dx),floor(ey-12*dy),0,320,0,240,255,p[36]) end
    end
   end
  end
 end
 -- Coastline landmarks are bounded meshes scaled in world space. Horizontal
 -- faces run parallel to the terrain. Vertical faces tilt as the view turns.
 local X,Y,A,B,C,D
 local function face(l,m,j,k,g,h,col)
  triangle(floor(X+l*A+m*C),floor(Y+l*B+m*D),floor(X+j*A+k*C),floor(Y+j*B+k*D),
           floor(X+g*A+h*C),floor(Y+g*B+h*D),col)
 end
 local function edge(l,m,j,k,col)
  local q,b,c,d=floor(X+l*A+m*C),floor(Y+l*B+m*D),floor(X+j*A+k*C),floor(Y+j*B+k*D)
  if line then line(q,b,c,d,0,320,0,240,255,col)
  else a.line(q,b,c,d,col) end
 end
 local function block(l,m,j,k,col)
  local x,y=X+l*A+m*C,Y+l*B+m*D
  local w,h=(j-l)*A,(j-l)*B
  local u,v=(k-m)*C,(k-m)*D
  local x1,y1,x2,y2=floor(x+w),floor(y+h),floor(x+u),floor(y+v)
  triangle(floor(x),floor(y),x1,y1,x2,y2,col)
  triangle(x1,y1,x2,y2,floor(x+w+u),floor(y+h+v),col)
 end
 local function lamp(l,m,col)
  local x,y=floor(X+l*A+m*C),floor(Y+l*B+m*D)
  if x>0 and x<319 and y>0 and y<239 and A*A+B*B>64 then fill(x-1,y-1,3,3,col) end
 end
 local function landmark(id,p)
  local lit,shade,dark,white,red,foam=p[34],p[35],p[36],p[37],p[38],p[39]
  if id==1 then
   -- Breakwater, container stacks and the jib of a wharf crane.
   block(-1.8,0,1.78,.12,dark)
   edge(-1.8,.02,1.78,.02,foam)
   for j=0,2 do
    local o=j*.48
    block(o,.12,o+.4,j==1 and .42 or .29,shade)
    edge(o,.31,o+.39,.31,lit)
   end
   block(-.57,.12,-.4,1.05,dark)
   block(-.86,.99,.72,1.1,dark)
   edge(-.86,1.1,-.48,1.54,lit)
   edge(-.48,1.54,.7,1.1,dark)
   edge(-.48,1.54,-.48,1.03,dark)
   edge(.41,1,.41,.63,dark)
   block(.24,.55,.57,.68,lit)
   lamp(-.48,1.54,red)
  elseif id==2 then
   face(-1.2,0,.93,0,0,.54,lit)
   face(-.53,0,.93,0,0,.54,shade)
   edge(-1.22,0,.93,0,white)
   block(-.17,.43,.15,1.22,white)
   block(-.17,.61,.15,.77,red)
   block(-.17,.89,.15,1.06,red)
   block(-.24,1.21,.23,1.29,dark)
   block(-.13,1.29,.13,1.44,white)
   face(-.26,1.43,0,1.65,.26,1.43,red)
   lamp(.05,1.36,p[28])
  elseif id==3 or id==8 then
   face(-1.78,0,-.33,1.54,1.36,0,shade)
   face(-1.78,0,-.33,1.54,-.41,0,lit)
   face(-.33,1.54,-.68,1.14,.18,1.06,white)
   face(-.33,1.54,-.18,.84,.31,.96,foam)
   face(-.8,0,.72,1,2,0,dark)
   face(.27,0,.72,1,2,0,shade)
   face(.72,1,.48,.79,1.1,.69,white)
   if id==8 then
    block(-1.38,.01,-.83,.11,dark)
    edge(-1.3,.06,-1.05,.06,red)
    edge(-1.8,0,2,0,p[39])
   end
  elseif id==4 then
   -- Offshore drilling deck with trussed derrick, nav lights and flare.
   for i=-1,1,2 do
    local o=i*.65
    block(o-.07,0,o+.07,.38,dark)
    edge(0,.4,o,0,lit)
    edge(o,.4,0,0,dark)
   end
   block(-1,.37,.95,.52,dark)
   block(-.45,.52,.64,.83,shade)
   face(-.78,.51,-.31,.51,-.59,1.68,dark)
   edge(-.78,.51,-.59,1.68,lit)
   edge(.72,.52,.72,1.5,dark)
   edge(-.97,.53,.9,.53,white)
   face(.62,1.45,.93,1.89,.82,1.43,red)
   lamp(.74,1.5,p[28])
   lamp(-.59,1.69,white)
  elseif id==5 then
   -- Rail gantry and station behind tracks.
   block(-1.28,0,.86,.36,shade)
   block(-1.1,.36,.32,.62,dark)
   block(.35,.35,.69,.98,dark)
   edge(.35,.98,.69,.98,red)
   edge(-1.03,.52,.24,.52,white)
   edge(-1.26,.28,.8,.28,red)
   for i=-1,1,2 do
    local o=i*.95
    edge(o,0,o,.94,white)
    edge(o,.94,o+1.25,.94,dark)
    edge(o,0,o+1.02,.88,dark)
    lamp(o,.94,red)
   end
  elseif id==6 or id==13 then
   -- Sandstone buttes and the last approach pylons.
   face(-1.34,0,-.56,1.1,.72,0,lit)
   block(-.56,0,.3,1.1,shade)
   face(.26,0,.3,1.1,1.2,0,dark)
   edge(-.56,.71,.29,.71,lit)
   edge(-.56,.19,.29,.19,lit)
   edge(-.13,1.1,-.13,1.65,dark)
   lamp(-.13,1.65,red)
  elseif id==7 then
   -- Coastguard tender.
   face(-1.23,.22,-1.04,0,.95,0,dark)
   face(-1.23,.22,.95,0,1.3,.22,dark)
   block(-.75,.22,.29,.4,white)
   block(-.42,.4,-.1,.56,shade)
   edge(-.28,.53,-.28,.93,dark)
   lamp(-.28,.93,red)
   edge(-1.01,0,-2.4,-.13,foam)
   edge(-1.01,0,-2.76,.07,foam)
  elseif id==9 then
   -- Mirrored helio-stat field and its central receiver.
   for i=-2,2 do
    local o=i*.56
    face(o-.23,.17,o+.27,.17,o+.19,0,p[40])
    face(o-.23,.17,o+.19,0,o-.32,0,dark)
    edge(o-.23,.17,o+.27,.17,white)
   end
   block(-.11,.12,.08,1.52,shade)
   block(-.03,.12,.08,1.52,lit)
   block(-.18,1.4,.18,1.62,white)
   edge(-1.03,.2,-.09,1.56,white)
   edge(1.21,.18,.07,1.56,white)
   lamp(0,1.55,red)
  elseif id==10 then
   block(-.12,0,.08,.78,shade)
   block(-.25,.71,.22,.94,dark)
   edge(-.25,.84,.22,.84,white)
   edge(-.08,.94,-.08,1.31,dark)
   lamp(-.08,1.31,red)
   block(.27,0,1.31,.28,dark)
   face(.21,.28,.78,.55,1.37,.28,lit)
   edge(.36,.21,1.19,.21,white)
   edge(-1.5,0,1.6,0,white)
  elseif id==11 then
   -- Dam and spillways.
   block(-1.7,0,1.6,.71,shade)
   edge(-1.68,.71,1.65,.71,white)
   for j=-1,1 do
    local o=j*.48
    face(o-.17,0,o,.6,o+.16,0,p[39])
    edge(o,.63,o-.15,0,p[37])
   end
   face(-2,0,-1.48,1.25,-.77,0,dark)
   face(2,0,1.39,1.28,.8,0,dark)
   lamp(1,.76,red)
  elseif id==12 then
   face(-1.7,0,-.15,1.18,1.71,0,shade)
   face(.16,1.18,-.63,0,1.71,0,dark)
   face(-.18,1.18,.17,1.18,-.65,.46,red)
   edge(-.6,.51,-1.07,0,red)
   edge(-.07,1.14,.29,.45,p[29])
   edge(.29,.45,.95,0,red)
   face(-.19,1.14,.31,1.91,.18,1.15,red)
   face(-.11,1.15,.14,1.65,.05,1.16,white)
   lamp(.22,1.83,white)
   edge(-.94,0,1.13,0,p[29])
  elseif id==14 then
   -- Cable-stayed causeway.
   block(-2.13,.37,2.15,.45,dark)
   edge(-2,.45,2,.45,white)
   for i=-1,1,2 do
    local o=i*.97
    block(o-.06,0,o+.05,1.44,shade)
    edge(o,1.3,o-i*.78,.45,p[31])
    edge(o,1.3,o+i*.81,.45,p[31])
    edge(o,.94,o-i*.5,.45,p[31])
    lamp(o,1.44,red)
   end
  else
   -- The broken coastal repeaters.
   face(-1,0,-.38,.32,.7,0,dark)
   block(-.48,.16,-.12,1.52,dark)
   face(-.47,1.42,-.46,1.91,-.22,1.41,dark)
   edge(-.48,.26,-.48,1.91,lit)
   edge(-.42,1.36,-.15,1.36,red)
   block(.14,0,.41,.72,shade)
   face(.11,.72,.36,1.21,.44,.72,shade)
   edge(-1,0,.94,0,p[29])
   lamp(-.36,1.58,white)
  end
 end
 -- Landmarks have fixed ground positions. Only one primary landmark per
 -- district, plus shoals, breakwaters or a second ridge on the far side.
 local px={-1230,2640,530}
 local py={2890,4170,-1600}
 local function fixtures(s,p,dx,dy,id,focal,zoom)
  local fx,fy,fz,rx,ry,rz,ux,uy,uz=s.fx,s.fy,s.fz,s.rx,s.ry,s.rz,s.ux,s.uy,s.uz
  local dz=-s.z
  local top=min(1,(1-abs(fz))*3)
  for j=1,3 do
   local x=(px[j]-s.x+4600)%9200-4600
   local y=(py[j]-s.y+4600)%9200-4600
   local dep=x*fx+y*fy+dz*fz
   if dep>60 then
    local k=focal/dep
    local a,b=(x*rx+y*ry+dz*rz)*k,-(x*ux+y*uy+dz*uz)*k
    if abs(a)<365 and abs(b)<334 then
     local w=j==1 and (id==8 and 795 or 528) or 360
     local r=min(81*zoom,w*k)*min(top,(4600-max(abs(x),abs(y)))*.0017,(dep-60)*.002)
     if r>1 and abs(a)<160+2.65*r and abs(b-7)<120+2.65*r then
      X,Y,A,B=a+160,b+113,r*dy,-r*dx
      C,D=r*(rz-a*fz/focal),r*(-uz-b*fz/focal)
      if j==1 then
       landmark(id,p)
      elseif id==5 or id==10 or id==14 or id==1 then
       block(-1.8,0,.9,.18,p[36])
       edge(-1.8,.18,.9,.18,p[38])
       edge(.7,0,.7,.75,p[36])
       lamp(.7,.75,p[37])
      else
       local h=(id==3 or id==8 or id==11) and 1.78 or .51
       face(-1.7,0,-.34,h,1.45,0,p[34])
       face(-.37,0,-.34,h,1.45,0,p[35])
       edge(-1.85,0,1.45,0,p[39])
      end
     end
    end
   end
  end
 end
 -- Piecewise survey of the river's two walls in ENU coordinates. The
 -- playable cross section and the radar gate guides share this centreline.
 local function canyon(s,p,id,focal)
  local nearScale=focal/20
  local scale=id==6 and 1 or 1.2
  local width=id==6 and 245 or 211
  local limit=id==6 and 8800 or 11000
  local fx,fy,fz,rx,ry,rz,ux,uy,uz=s.fx,s.fy,s.fz,s.rx,s.ry,s.rz,s.ux,s.uy,s.uz
  local z=-s.z
  local base=floor(s.y/275)
  local sign=fy>0 and 1 or -1
  local far=abs(fy)>.64 and 7 or abs(fy)>.27 and 5 or 3
  local near=8-far
  for half=1,2 do
   local dir=half==1 and -sign or sign
   local count=half==1 and near or far
   local l,r,lx,ly,lt,lu,rx1,ry1,rt,ru
   for step=count,0,-1 do
    local index=base+dir*step
    local y=index*275
    if y>= -275 and y<=limit then
     local x=scale*(310*(1-cos(y*.00123))+175*sin(y*.00215))-s.x
     y=y-s.y
     local depth=x*fx+y*fy+z*fz
     local h=x*rx+y*ry+z*rz
     local v=x*ux+y*uy+z*uz
     for side=-1,1,2 do
      local w=side*width
      local d=depth+w*fx
      local a,b=h+w*rx,v+w*ux
      local m=d+fz*480
      local k=d>20 and focal/d or nearScale
      local u=m>20 and focal/m or nearScale
      local x0,y0=floor(160+a*k),floor(113-b*k)
      local x1,y1=floor(160+(a+480*rz)*u),floor(113-(b+480*uz)*u)
      local j,t,g,f,ok
      if side<0 then j,t,g,f,ok=lx,ly,lt,lu,l lx,ly,lt,lu,l=x0,y0,x1,y1,(d>10 or m>10)
      else j,t,g,f,ok=rx1,ry1,rt,ru,r rx1,ry1,rt,ru,r=x0,y0,x1,y1,(d>10 or m>10) end
      if j and (ok or d>10 or m>10) and not (
       (x0<0 and j<0 and x1<0 and g<0) or (x0>319 and j>319 and x1>319 and g>319)
       or (y0<0 and t<0 and y1<0 and f<0) or (y0>239 and t>239 and y1>239 and f>239)
      ) then
       -- The colour and diagonal belong to this wall segment, even
       -- when seen from behind in free look.
       local n=(index+side)%4
       if dir<0 then
        n=(n-1)%4
        x0,y0,x1,y1,j,t,g,f=j,t,g,f,x0,y0,x1,y1
       end
       local col=side<0 and p[35] or p[33]
       triangle(j,t,x0,y0,g,f,col)
       triangle(x0,y0,x1,y1,g,f,(n==1 or side==1 and n==3) and p[32] or side<0 and p[34] or p[33])
       local a,b=(x0*7+x1)//8,(y0*7+y1)//8
       triangle(j,t,x0,y0,a,b,p[36])
       if line then
        line(x0,y0,j,t,0,320,0,240,255,p[39])
        line(a,b,(j*7+g)//8,(t*7+f)//8,0,320,0,240,255,n<2 and p[31] or p[34])
        if n%2==0 then
         line(a,b,(x0*5+x1*3)//8,(y0*5+y1*3)//8,0,320,0,240,255,p[38])
        end
       end
      end
     end
    end
   end
  end
 end
 local function mesas(s,p,dx,dy,h,q,zoom)
  local phase=atan(s.fx,s.fy)*1.27323954
  local x,y=160+h*dx,113+h*dy
  local u,v=dy*162*zoom/q,-dx*162*zoom/q
  dx,dy=dx*zoom,dy*zoom
  local center=floor(phase+.5)
  for i=center-1,center+1 do
   local a,b=x+(i-phase)*u,y+(i-phase)*v
   local w=14+(i%8*13)%22
   local l,m=floor(a-w*dx),floor(b-w*dy)
   local c,d=floor(a+u*.86),floor(b+v*.86)
   triangle(floor(a-u*.86),floor(b-v*.86),l,m,c,d,p[32])
   triangle(l,m,floor(a+u*.3-w*dx),floor(b+v*.3-w*dy),c,d,p[33])
  end
 end
 -- Scale changes are made by cross-fading two sets of stationary decals.
 -- This keeps the motion cues small on the deck and legible from 3500 m.
 local function ground(s,p,id,focal,zoom)
  local dx,dy,dz=s.x,s.y,s.z
  local fx,fy,fz,rx,ry,rz,ux,uy,uz=s.fx,s.fy,s.fz,s.rx,s.ry,s.rz,s.ux,s.uy,s.uz
  local span=48
  while span<dz*1.6 do span=span*2 end
  local mix=min(1,max(0,(dz*3.2/span)-1))
  local street=id==1 or id==5 or id==10 or id==14
  local hot=id==12
  local lod=min(1,(-fz-.59)*4)
  local n=fz<-.81 and 14 or fz<-.63 and 10 or 6
  for layer=0,1 do
   local strength=lod*(layer==0 and 1-mix or mix)
   if strength>.03 then
    local kx,ky=dx/span,dy/span
    for i=1,n do
     local x=((.38196*i-kx)%1-.5)*span
     local y=((.27864*i-ky)%1-.5)*span
     local depth=x*fx+y*fy-dz*fz
     if depth>3 then
      local k=focal/depth
      local a=(x*rx+y*ry-dz*rz)*k
      local b=-(x*ux+y*uy-dz*uz)*k
      if abs(a)<203 and abs(b-7)<159 then
       local w=min(69*zoom,k*span*(i%2==1 and .085 or .042))*min(strength,(.5-max(abs(x),abs(y))/span)*8)
       local r,t=w*(rx-a*fx/focal),w*(-ux-b*fx/focal)
       local u,v=w*(ry-a*fy/focal),w*(-uy-b*fy/focal)
       a,b=a+160,b+113
       if street then
        local l,m,g,h=floor(a-u),floor(b-v),floor(a+u),floor(b+v)
        local o,q=floor(a+u+r*.3),floor(b+v+t*.3)
        triangle(l,m,g,h,o,q,p[41])
        triangle(l,m,floor(a-u+r*.3),floor(b-v+t*.3),o,q,p[41])
        if line then
         line(l,m,g,h,0,320,0,240,255,p[39])
         line(o,q,floor(a+r*.3),floor(b+t*.3),0,320,0,240,255,p[38])
        end
       elseif i%3==1 then
        local l,m,g,h=floor(a-r),floor(b-t),floor(a+r),floor(b+t)
        triangle(l,m,floor(a-.49*u),floor(b-.49*v),g,h,p[40])
        triangle(l,m,floor(a+.85*u-.33*r),floor(b+.85*v-.33*t),g,h,p[41])
        if line then line(l,m,g,h,0,320,0,240,255,hot and p[38] or p[34]) end
       else
        seg(a-r,b-t,a+r,b+t,hot and p[38] or p[39])
        seg(a+u*.29,b+v*.29,a+r*.48+u*.29,b+t*.48+v*.29,p[40])
       end
      end
     end
    end
   end
   span=span*2
  end
 end
 -- Small reflective patches are fixed on the floor / surface, not in
 -- screen space. Vertical views reveal another tighter spatial frequency.
 local function flow(s,p,id,inside,focal,zoom)
  local dx,dy,dz=s.x,s.y,s.z
  local fx,fy,fz,rx,ry,rz,ux,uy,uz=s.fx,s.fy,s.fz,s.rx,s.ry,s.rz,s.ux,s.uy,s.uz
  if fz>.12 and (id==5 or id==10 or id==13 or id==15 or id==16) then
   local n=fz>.77 and 38 or (fz>.51 and 18 or 8)
   for i=1,n do
    local x=(i*43%83-41)*.037
    local y=(i*17%47-23)*.072
    local depth=fx*x+fy*y+fz
    if depth>.65 then
     local a=floor(160+focal*(x*rx+y*ry+rz)/depth)
     local b=floor(113-focal*(x*ux+y*uy+uz)/depth)
     if a>1 and b>1 and a<318 and b<238 then
      fill(a,b,1,1,p[37])
      if i%5==0 then fill(a-1,b,3,1,p[37]) fill(a,b-1,1,3,p[37]) end
     end
    end
   end
  end
  local fast=id==5 or id==10 or id==14
  local lava=id==12
  local ice=id==3 or id==8 or id==9
  local n=inside and 9 or fz<-.58 and 9 or 13
  local span=inside and 1100 or 7600
  local half=span*.5
  for i=1,n do
   local x=(i*2861-dx+1280)%span-half
   local y=(i*4477-dy+3100)%span-half
   local z=(not inside and i<5 and 4560+(i%3)*510 or 0)-dz
   local dep=fx*x+fy*y+fz*z
   if dep>55 then
    local k=focal/dep
    local a=160+(x*rx+y*ry+z*rz)*k
    local b=113-(x*ux+y*uy+z*uz)*k
    if a> -62 and a<382 and b> -62 and b<302 then
     local fade=min(1,(half-max(abs(x),abs(y)))*7/span)
     if z>0 or (ice and i%2==0) then
      local w=min(84*zoom,k*(z>0 and 940 or 353))*fade
      local r,t=w*rx,-w*ux
      local u,v=w*ry*.49,-w*uy*.49
      local h,j=w*rz*.31,-w*uz*.31
      local l,m,g,f=floor(a-r),floor(b-t),floor(a+r),floor(b+t)
      triangle(l,m,floor(a+u),floor(b+v),g,f,z>0 and p[31] or p[40])
      triangle(l,m,floor(a-u),floor(b-v),g,f,z>0 and p[30] or p[41])
      if z<0 then
       triangle(l,m,floor(a+h),floor(b+j),g,f,lava and p[38] or p[34])
       if line then line(l,m,g,f,0,320,0,240,255,p[39]) end
      end
     else
      local w=min(32*zoom,k*(fast and 438 or 149))*fade
      local r,t=w*rx,-w*ux
      if fast then r,t=w*ry,-w*uy end
      seg(a-r,b-t,a+r,b+t,lava and p[38] or p[39])
      if i%2==0 then
       local m,n=a+w*.36*ry,b-w*.36*uy
       seg(m,n,m+r*.57,n+t*.57,p[40])
      end
     end
    end
   end
  end
 end
 local p,active={},0
 return function(s)
  local id=s.mode==1 and s.op or skies[s.scene or 1]
  if id~=active then
   local palette,byte=palettes[id],string.byte
   for i=1,41 do
    local j=i*3
    p[i]=rgb(byte(palette,j-2,j))
   end
   active=id
  end
  local q=sqrt(s.rz*s.rz+s.uz*s.uz)
  local dx,dy=0,1
  if q>.0001 then dx,dy=-s.rz/q,s.uz/q end
  -- One lens for the scene and its projected contacts. Keep the colour
  -- stops in their original 185-pixel space by scaling the band slope.
  local focal=s.focal or 185
  local zoom=focal/185
  local h=focal*s.fz/max(.0001,q)
  local span=160*abs(dx)+127*abs(dy)
  local channel=(id==6 or id==13) and s.mode==1
  local inside=channel and s.canyon
  -- The approach gates disappear at the last hoop but the rock remains
  -- visible in the mirror as the player banks back over the mouth.
  local walls=inside or channel and s.y>0 and s.y<(id==6 and 10600 or 12800)
              and abs(s.x-350)<1800 and (s.y<(id==6 and 8800 or 11000) or s.fy<.58)
  bands(p,dx,dy,q/zoom,185*s.fz)
  orb(s,p,dx,dy,h,id,focal,zoom)
  if h<span+92*zoom and h> -span-10*zoom then
   if channel then mesas(s,p,dx,dy,h,q,zoom)
   else ridge(s,p,dx,dy,h,q,id,zoom) end
  end
  flow(s,p,id,walls,focal,zoom)
  if not walls and s.fz<-.59 then ground(s,p,id,focal,zoom) end
  if walls then canyon(s,p,id,focal)
  elseif s.fz<.59 then fixtures(s,p,dx,dy,id,focal,zoom) end
 end
end
