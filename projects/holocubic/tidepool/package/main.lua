-- Tidepool. Layout uses 160 x 120 art pixels on a 320 x 240 canvas.
local old = rawget(_G, "TIDEPOOL")
if old then old.stop() end
local tank = {}
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local sin, cos, pi = math.sin, math.cos, math.pi
local function round(n) return floor(n + 0.5) end

local dir = app.current().entry:match("^(.*/)")
local function readReef()
  local fd = assert(file.open(dir .. "reef.rgb565", "r"), "Missing reef.rgb565")
  local left, chunks = 320*240*2, {}
  while left>0 do
    local data = fd:read(left)
    if not data or #data==0 then break end
    chunks[#chunks+1] = data
    left = left-#data
  end
  fd:close()
  assert(left==0, "Incomplete reef.rgb565")
  return #chunks==1 and chunks[1] or table.concat(chunks)
end
local root = lv_scr_act()
lv_obj_clean(root)
lv_obj_set_style_bg_color(root, 0, LV_PART_MAIN)
lv_obj_set_style_bg_opa(root, 255, LV_PART_MAIN)
lv_obj_clear_flag(root, LV_OBJ_FLAG_SCROLLABLE)
local canvas = lv_canvas_create(root, 320, 240, LV_IMG_CF_TRUE_COLOR)
lv_obj_set_pos(canvas, 0, 0)
-- The backing canvas owns the decoded pixels. Release the SD read buffer
-- after the first blit; subsequent frames can copy the image directly.
local function layer(w,h,format)
  local id = lv_canvas_create(root,w,h,format)
  assert(id and id>0,"Cannot allocate aquarium layer "..tostring(format).." "..w)
  lv_obj_add_flag(id,LV_OBJ_FLAG_HIDDEN)
  return {canvas_id=id}
end
local reef = layer(320,240,LV_IMG_CF_TRUE_COLOR)
local data = readReef()
lv_canvas_frame_begin(reef.canvas_id)
lv_canvas_blit_rgb565(reef.canvas_id,0,0,320,240,data,{byte_order="little",full_rewrite=true})
lv_canvas_frame_end(reef.canvas_id)
data = nil
local rect = lv_canvas_draw_rect
local function box(x,y,w,h,color,alpha)
  rect(canvas, round(x)*2, round(y)*2, w*2, h*2, color, alpha or 255)
end

-- Encode the pixel art as horizontal spans once. Each row can then bend
-- independently, with both ends of adjacent spans sharing a boundary.
local colors = {
  k=0x111633, n=0x203881, b=0x3262D7, c=0x35CBFF, a=0x9AFAFF, w=0xFFFFFA,
  r=0xDD3548, o=0xFF741B, t=0xFFAE2E, y=0xFFE477, f=0xFFD4BC, p=0xFF88AC,
  v=0x794BA4, i=0x848AEA, l=0xAFC9FF, s=0xE7E5FF, d=0x5264B8,
}
local function sprite(cx,cy,art)
  local spans, y = {}, -cy
  for row in art:gmatch("[^\n]+") do
    local i = 1
    while i <= #row do
      local token = row:sub(i,i)
      local j = i+1
      while row:sub(j,j) == token do j = j+1 end
      if token ~= "." then
        spans[#spans+1] = {i-1-cx, j-1-cx, y, assert(colors[token])}
      end
      i = j
    end
    y = y+1
  end
  return spans
end

local fan = sprite(24,17,[[
............sswwwws
.........sswsslllsws
........wsllliiiills
......ssllsliiddiiilw
.....wllliisliiddiiis
.....sliddiisliidiiils
...ssllidddiisliiilils
..wslsllidddiisliiills
..slilllsliidiislillls
..siiddillssliiissllls
.ssliidddiiilllllsllls
.wliiiidddiiilllssllls
slsllliiiiiiillllssllss
wliillllliiiiilllllllss
sliidddillllliillllssss
siiidddiiiiillllllsssss
wlllllliiiiillllsssssssw
wsssssssssssssssssswwwww
slliiiiiiillllllsssssssw
.wliidiiilllllllllsssss
.sllliillliiiilllllssss
..wllllliiidiiillllslss
..sslliiidddilllllsslls
..slliiddddiillllsllls
...wliiddiiillllslllis
...sllliiilllilllliiis
....ssllllliiillsliils
......wsliiiiillsllils
......sliiidillsliiis
.......wliiilllliiils
........sslilllliiis
..........wlllllllis
...........ssllliis
.............sslss
...............w
]])
local pearl = sprite(13,10,[[
.....wsswwss
......sllliiswss
.......ssilllsllss
.......wlslllslllsw
.........ssllssssssws
..........sswwwwwwwwwss
......sswwwsssssswwwwwws
..sswwwwsllllssssswwfffww
sswwsssslallllswwwswfwkfws
llsslllsllssssswwlswfkkwwss
ssllllswwwwwwwwwslwwwffwss
lllslswswwwwwwwwsswwwwwwpp
.sssllswwsswwwwwwwwwwsss
..slllslllswwwwwwwssss
.sllilsllllsssssppss
slillislllsswwss..sw
..slllsllslss
....ssslslls
.......slls
........ss
]])
local clown = sprite(12,7,[[
.........nnnnn
........nrooootn
.......nnooyyyywnn
.n....nwwnottownootn
ntn..nowwnooonwwoootn
noonnrowwnooonwwotwkon
nroonrowwnooonwwookkotn
nroonrowwnroonwwwooootn
noonnrowwnrronwwwtooorn
ntn..nrowwnoornwwffrrn
.n....nrwwnoornwwwfnn
.......nnnnnnnnnnnn
..........nron
...........nn
]])
local gold = sprite(11,7,[[
..........tyy
...........tyyt
..y.......ottyyy
..ty....ottyyyyyt
..tty..otyytttttto
...ttttoottttttwko
...yootooooooookkty
...ttttooooooooooot
..tty..orroottttoo
..ty....orrrroooy
..y........otty
..........ot
]])
local neon = sprite(8,4,[[
.......ac
.a...cbbbc
.ac.bcccccb
..cbaaaaaaka
..cbrwwwcccb
.ac.rrrrrnb
.a...nbbb
........a
]])
local function raster(target,spans,x,y,dx,phase,tail)
  local row, scale, wave = nil, dx, 0
  for _, s in ipairs(spans) do
    if phase and not tail and s[3] ~= row then
      row = s[3]
      scale = dx * (0.90 + 0.11*sin(phase+row*.18))
      wave = 0.9*sin(phase+row*.42)*dx
    end
    local a,b = s[1],s[2]
    if tail then
      a = a + min(0,a+tail)*phase
      b = b + min(0,b+tail)*phase
    end
    a,b = round(a*scale+wave), round(b*scale+wave)
    if a ~= b then
      rect(target,round(x+min(a,b))*2,round(y+s[3])*2,abs(b-a)*2,2,s[4],255)
    end
  end
end

-- Render each full-width pose once in both directions. During a turn
-- use the original spans to draw the foreshortened silhouette.
local poses, handles = {}, {}
local function cache(art,w,h,steps,tail)
  local frames = {}
  poses[art] = frames
  local id = layer(w*4,h*4,LV_IMG_CF_TRUE_COLOR_CHROMA_KEYED).canvas_id
  for dir=-1,1,2 do
    for i=0,steps-1 do
      lv_canvas_frame_begin(id)
      lv_canvas_fill_bg(id,0,255)
      local phase
      if tail then phase = (i-1)*.24
      elseif art==fan then phase = i*pi/4 end
      raster(id,art,w,h,dir,phase,tail)
      lv_canvas_frame_end(id)
      local handle = assert(lv_snapshot_take(id,LV_IMG_CF_TRUE_COLOR_ALPHA))
      handles[#handles+1] = handle
      frames[dir*(i+1)] = {handle=handle}
    end
  end
  lv_obj_del(id)
  frames.w,frames.h = w,h
end
cache(fan,26,18,8)
cache(pearl,15,11,1)
cache(neon,10,5,3,3)
cache(clown,15,8,3,6)
cache(gold,14,8,3,6)

local function paint(art,x,y,d,phase,tail)
  if abs(d)<1 then
    raster(canvas,art,x,y,d,phase,tail)
    return
  end
  local frames = poses[art]
  local pose = 1
  if tail then pose = 2+round(phase/.26)
  elseif art==fan then pose = 1+round(phase*4/pi)%8 end
  lv_canvas_draw_img(canvas,(round(x)-frames.w)*2,(round(y)-frames.h)*2,frames[d*pose])
end

local function fishArt(f)
  local x,y,d,p = f.x,f.y,f.facing*f.turn,f.phase
  if f.art == pearl then
    paint(fan, x-10*d, y+1.7*sin(p), d, p)
    -- Paired ventral streamers and a translucent, beating pectoral fin.
    for j=0,9 do
      local bend = j*.52 + sin(p+j*.4)*j*.16
      box(x+d*(6-bend), y+4+j, 1,1,0xFFBFD6)
      if j<7 then box(x+d*(3-bend), y+4+j, 1,1,0xCCDEFF) end
    end
    paint(pearl,x,y,d)
    for j=1,4 do
      box(x+d*(4-j),y+1+j*(.24+.48*sin(p)),2,2,0x98BEFE,165)
    end
  else
    paint(f.art,x,y,d,.26*sin(p),f.art==neon and 3 or 6)
  end
end

local time, night = 0, false
local drift, rise, bubbles = 0, 0, 0
local function glint(x,y,r,alpha)
  box(x-r,y,2*r+1,1,0xC5F8FF,alpha)
  box(x,y-r,1,2*r+1,0xEDFDFF,alpha)
  box(x,y,1,1,0xFFFFFF)
end

local function water()
  lv_canvas_draw_img(canvas,0,0,reef)
  if night then
    box(0,0,160,120,0x02052B,176)
    -- Luminous plankton above the reef, with a slowly pulsing halo.
    for i=1,18 do
      local x,y = (i*39)%152+4+2*sin(i+time), 84+9*cos(i*7+time*1.2)
      local light = (1+sin(time*2+i))*.5
      local c = i%2==0 and 0x31E6FF or 0xB588FF
      box(x-3,y-2,7,5,c,round(20*light))
      box(x-2,y-3,5,7,c,round(20*light))
      box(x-1,y-1,3,3,c,round(80*light))
      box(x,y,1,1,0xE4FFFF,round(255*light))
    end
  end
  for i=1,12 do
    local x = (i*43+4*sin(time+i))%160
    local y = 104+(i*13)%15+sin(time*1.3+i)
    box(x,y,4+i%7,1,night and 0x6FEAFF or 0xFFFFEE,round(48+46*cos(time*2+i)))
  end
  -- Moving glints along the surface, then plankton at different depths.
  for i=1,28 do
    local x = (i*47 + drift + 4*sin(i+time))%160
    local y = 1+sin(i*4+time*1.9)
    box(x,y,2+i%8,1,0x9CF6FF,round(135+100*sin(i*2+time*2)))
    if i%3==0 then box(x+3,y+2,4,1,0x55DDFF,85) end
  end
  for i=1,36 do
    local a = sin(i*33+time*1.3)
    local x,y = (i*71+3*sin(time*.8+i))%160, (i*37-rise*(1+i%4))%90+4
    if a>.93 and i%4==0 then
      glint(x,y,1,175)
    else
      box(x,y,1,1,0xB7FFFF,round((a+1)*(night and 110 or 78)))
    end
  end
  for i=1,16 do
    local t = (i*29+bubbles*(12+i%5))%94
    local x = (i%4==0 and 134 or 28)+sin(t*.21+i)*2+sin(i*8)*2
    local y = 95-t
    if i%3==0 then
      box(x,y,1,1,0xD5FFFF)
    else
      local r = i%2+1
      box(x-r+1,y-r,2*r-1,1,0x97E8FF,213)
      box(x-r+1,y+r,2*r-1,1,0x81DDFF,147)
      box(x-r,y-r+1,1,2*r-1,0xAAEFFF,212)
      box(x+r,y-r+1,1,2*r-1,0x91DAFF,159)
      box(x-r+1,y-r,1,1,0xF0FFFF)
    end
  end
end

-- Root, height, lean, phase. Both edges of each ribbon ride the same wave.
local kelp = {
  {8,99,29,-5,0}, {11,100,49,5,3}, {15,100,37,5,2}, {17,100,21,-5,4},
  {138,97,39,1,4}, {143,100,23,-7,3}, {148,100,53,-6,0},
  {150,101,33,5,2}, {155,101,23,3,1},
}
local function plants()
  for _, k in ipairs(kelp) do
    for j=0,k[3]-1,2 do
      local u = j/k[3]
      local wave = sin(j*.18-time*1.7+k[5])
      local x = k[1]+u*(k[4]+wave*4)
      local y = k[2]-j
      local width = round(1+3*(1-u)+sin(pi*u))
      box(x,y,width,2,night and 0x096070 or (u<.3 and 0x026458 or 0x07A46B))
      box(x,y,1,2,night and 0x30D4CC or (u>.6 and 0x9FFA73 or 0x38D779))
    end
  end
end

-- Fish steer towards independent waypoints within their preferred depth.
local function fish(art,x,y,dir,speed,depth,phase)
  return {art=art,x=x,y=y,facing=dir,turn=1,phase=phase,speed=speed,
          depth=depth,tx=x+dir*(art==neon and 44 or 68),ty=depth,vx=dir*speed,vy=0,
          mouth=art==pearl and 13 or (art==neon and 4 or 9),
          margin=art==pearl and 36 or 16,heart=0}
end
local school = {
  fish(neon,61,59,1,17,58,4), fish(neon,77,51,1,19,56,1),
  fish(neon,80,65,1,16,64,3), fish(gold,102,78,-1,13,77,4),
  fish(clown,44,26,1,14,20,2), fish(pearl,109,37,-1,10,40,0),
}
local random, sqrt = math.random, math.sqrt
local function patrol(f)
  local left = f.x>80
  local a,b = f.margin, 160-f.margin
  f.tx = left and random(a,a+29) or random(b-29,b)
  f.ty = f.depth+random(-7,7)
end

-- One pellet per fish, so even the small tetras can take a bite.
local drops = {-12, 11, 23, -27, 32, 0}
local function feed(x)
  for i,f in ipairs(school) do
    f.foodX = x + drops[i]
    f.foodY = 3-(i-1)*5
    -- Approach from inside the tank. Keep the tail clear of the glass.
    local limit = f.margin+f.mouth+2
    f.side = (f.foodX<limit or (f.foodX<160-limit and f.x>f.foodX)) and -1 or 1
    f.chasing = false
  end
end

local function swim(f,dt)
  f.heart = max(0,f.heart-dt)
  local speed = f.speed
  if f.foodY then
    f.foodY = f.foodY+dt*16
    f.foodX = f.foodX+dt*3*sin(f.phase*.5)
    if f.foodY>6 then
      f.chasing = true
      f.tx = f.foodX-f.side*f.mouth
      f.ty = max(f.art==pearl and 21 or 13,f.foodY+3)
      speed = 33+f.speed
      local gap = abs(f.x+f.facing*f.mouth-f.foodX)
      if f.foodY>89 or (gap<4 and abs(f.y-f.foodY)<4 and f.turn>.8) then
        if f.foodY<=89 then f.heart=.85 end
        f.foodY,f.chasing = nil,false
        patrol(f)
      end
    end
  end
  if not f.chasing then
    if abs(f.tx-f.x)<4 then patrol(f) end
    if f.heart>0 then speed = speed+19 end
  end
  local dx,dy = f.tx-f.x, f.ty-f.y
  -- Smaller fish swim around the betta's fan instead of vanishing behind it.
  if not f.chasing and f.art~=pearl then
    local betta = school[#school]
    local distance = abs(f.x-(betta.x-10*betta.facing))
    local clearance = 26-distance*.4
    if distance<35 and abs(f.y-betta.y)<clearance then
      local side = f.depth<betta.depth and -1 or 1
      dy = dy + side*(clearance-abs(f.y-betta.y))*4
    end
  end
  local length = max(speed*.32, sqrt(dx*dx+dy*dy))
  local ease = min(1,dt*(f.chasing and 8 or 3))
  f.vx = f.vx+(speed*dx/length-f.vx)*ease
  f.vy = f.vy+(speed*dy/length-f.vy)*ease
  local direction = f.chasing and abs(dx)<8 and f.side*2 or f.vx
  if direction*f.facing < -1 then
    f.turn = f.turn-dt*5
    if f.turn<.32 then f.facing,f.turn = -f.facing,.32 end
  else
    f.turn = min(1,f.turn+dt*5)
  end
  f.phase = (f.phase+dt*(f.speed*.38+(f.chasing and 4 or 0)))%(4*pi)
  f.x = max(f.margin,min(160-f.margin,f.x+dt*f.vx))
  f.y = min(86,max(f.art==pearl and 20 or 9,f.y+dt*(f.vy+2.3*cos(f.phase*.5))))
end

local function details(f)
  if f.foodY and f.foodY>2 then
    box(f.foodX-1,f.foodY-1,3,3,0xA74721)
    box(f.foodX-1,f.foodY-1,2,2,0xFFAB2F)
    box(f.foodX-1,f.foodY-1,1,1,0xFFF59D)
  elseif f.heart>0 then
    local x,y = f.x+f.facing*f.mouth-2, max(4,f.y-18+10*f.heart)
    box(x,y,2,2,0xFF5D89)
    box(x+3,y,2,2,0xFF5D89)
    box(x+1,y+1,3,2,0xFF5D89)
    box(x+2,y+3,1,1,0xFF5D89)
    box(x+1,y,1,1,0xFFE0EB)
  end
end

local last = millis()
local function tick()
  if TIDEPOOL ~= tank then return end
  local now = millis()
  local dt = min((now-last) & 0xffffffff,160)*.001
  last = now
  -- Wrap each oscillator at a whole cycle, even on single-precision Lua.
  time = (time+dt)%(20*pi)
  drift,rise,bubbles = (drift+dt*2)%160,(rise+dt)%90,(bubbles+dt)%94
  lv_canvas_frame_begin(canvas)
  water()
  plants()
  for _, f in ipairs(school) do
    swim(f,dt)
    fishArt(f)
    if f.art==pearl and sin(time*2)>.85 then
      glint(f.x-23*f.facing*f.turn,f.y-10,2,194)
    end
  end
  for _, f in ipairs(school) do details(f) end
  lv_canvas_frame_end(canvas)
end

local timer = tmr.create()
local controls = {[key.LEFT]=45, [key.UP]=80, [key.RIGHT]=115, [key.DOWN]=0}
function tank.stop()
  if TIDEPOOL ~= tank then return end
  TIDEPOOL = nil
  timer:stop()
  timer:unregister()
  for _,handle in ipairs(handles) do lv_snapshot_free(handle) end
  for code in pairs(controls) do key.off(code) end
end
tank.shutdown = tank.stop
TIDEPOOL = tank
for code, x in pairs(controls) do
  key.on(code, function(event)
    if event ~= key.SHORT then return end
    if x==0 then night = not night else feed(x) end
  end)
end
tick()
timer:alarm(40,tmr.ALARM_AUTO,tick)
return tank
