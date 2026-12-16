-- Fireworks for HoloCubic. All motion is in seconds, independent of the timer rate.
local old = rawget(_G, "FIREWORKS")
if old then old.stop() end
local show = {}
FIREWORKS = show

local W, H = 320, 240
local floor, min, max, exp = math.floor, math.min, math.max, math.exp
local random, sin, cos = math.random, math.sin, math.cos
local root = lv_scr_act()
lv_obj_clean(root)
lv_obj_set_style_bg_color(root, 0, LV_PART_MAIN)
lv_obj_set_style_bg_opa(root, 255, LV_PART_MAIN)
lv_obj_clear_flag(root, LV_OBJ_FLAG_SCROLLABLE)
local canvas = lv_canvas_create(root, W, H, LV_IMG_CF_TRUE_COLOR)
lv_obj_set_pos(canvas, 0, 0)
local draw = lv_canvas_draw_line
local function line(x, y, u, v, color, alpha, width)
  draw(canvas, floor(x), floor(y), floor(u), floor(v), color, floor(alpha), width)
end

-- Tail, body, tip. Warm tips survive the fade even on violet shells.
local gold   = {0xEE6416, 0xFFBC42, 0xFFF5BA}
local rose   = {0xD82659, 0xFF4689, 0xFFDBF7}
local lilac  = {0x6730ED, 0xA493FF, 0xF0EDFF}
local pearl  = {0xFF9562, 0xFFDB96, 0xFFFFF0}
local blue   = {0x3343EC, 0x698CFF, 0xE1FFFF}

-- Launch time, target x/y, radius, outer and inner colours, optional fan.
-- Alternating pairs, gold fountains, and a layered finale.
local score = {
  {0.00, 193, 75, 92, gold, pearl},
  {0.21, 108, 80, 71, rose, lilac},
  {0.48,  89,105, 54, blue, gold},
  {0.83, 163, 83,101, gold, pearl, true},
  {1.22, 215,106, 54, rose, pearl},
  {1.49, 110, 73, 79, lilac, rose},
  {1.80, 185, 69, 82, pearl, gold},
  {2.05, 131,119, 54, rose, gold},
  {2.38, 163, 77, 99, gold, pearl, true},
  {2.76, 219, 87, 69, rose, blue},
  {2.96,  99, 83, 67, lilac, gold},
  {3.31, 161,113, 61, blue, rose},
  {3.70, 151, 78,102, gold, rose, true},
  {4.08, 201, 78, 78, pearl, gold},
  {4.32, 111, 72, 76, lilac, blue},
  {4.65, 151,125, 57, rose, pearl},
  {5.00, 215, 93, 64, gold, rose},
  {5.38, 141, 76, 98, rose, pearl, true},
  {5.72, 207, 75, 78, gold, lilac},
  {6.04, 106,103, 65, pearl, gold},
  {6.28, 164, 68, 78, lilac, rose},
  {6.66, 212, 99, 73, rose, gold},
  {6.87, 114, 81, 76, gold, pearl},
  {7.27, 160, 83,105, pearl, gold, true},
  -- Two volleys at the sides build up to a central gold curtain.
  {7.69,  95, 86, 65, blue, lilac},
  {7.77, 222, 90, 69, rose, pearl},
  {8.08, 156, 69, 90, gold, rose},
  {8.39, 109,113, 58, rose, gold},
  {8.48, 211,116, 57, lilac, pearl},
  {8.79, 163, 78,101, gold, pearl, true},
  {9.14, 100, 79, 69, lilac, gold},
  {9.26, 219, 77, 70, rose, gold},
  {9.59, 156, 93,100, pearl, gold},
}

-- Give the outer shell and delayed core separate golden-angle sequences.
-- Even a small burst gets an evenly spaced set of both kinds of stars.
local rays = {}
for i = 1, 64 do
  local inner = i%4 == 0
  local n = inner and i/4 or i-floor(i/4)
  local a = n*2.399963+random()*0.05
  local z = inner and (0.76+random()*0.21) or random()*0.74
  local r = math.sqrt(1-z*z)*(0.91+0.15*random())
  rays[i] = {x = r*cos(a), y = r*sin(a), life = 1.27+0.58*random(),
             inner = inner, phase = random()*6.28, length = 0.55+0.45*random()}
end

local flight, fanCount, fanDelay = 0.82, 19, 0.025
local function launch(s, time)
  local a = random()*6.28
  local radius = s[4] + random(-5, 5)
  return {start = time, x = s[2]+random(-8,8), y = s[3]+random(-5,5),
          sx = s[7] and 160 or 160+(s[2]-160)*0.55+random(-16,16),
          count = s[4] >= 85 and 64 or (s[4] >= 65 and 48 or 32),
          outer = s[5], inner = s[6], fan = s[7],
          c = cos(a)*radius, s = sin(a)*radius}
end

local function ascend(b, t)
  local count = b.fan and fanCount or 1
  for i = 1, count do
    local u = (t - (i-1)*fanDelay) / flight
    if u > 0 and u < 1 then
      local drift = i == 1 and 0 or 36*sin(i*2.4)
      local rise = H-b.y-((i-1)%5)*9
      local x = b.sx+(b.x-b.sx+drift)*u
      local y = H-rise*u*(1.45-0.45*u)
      local dx, dy = (b.sx-b.x-drift)*0.27, rise*(1.45-0.90*u)*0.27
      local c = b.fan and gold or b.outer
      line(x+dx, y+dy, x, y, c[2], b.fan and 102 or 50, 5)
      line(x+dx, y+dy, x, y, b.fan and pearl[2] or c[1], 219, 1)
      line(x+dx*0.5, y+dy*0.5, x, y, c[2], 255, 2)
      line(x, y+9, x, y, c[3], 255, b.fan and 4 or 3)
      for j = 1, (b.fan and 4 or 7) do
        local k = random()*1.85
        local px, py = x+dx*k+(random()-0.5)*k*13, y+dy*k
        line(px, py, px, py+random(1,3), c[3], random(100,250), 1)
      end
    end
  end
end

local function bloom(b, t)
  -- The gold fountain sheds sparks along the column after its heads burst.
  if b.fan and t < 0.84 then
    for i = 1, 32 do
      local p = rays[i]
      local y = b.y+30+i*3+86*t*t
      local x = b.x+p.x*(10+17*t)
      local alpha = (1-t/0.84)*random(90,250)
      line(x, y, x+p.x, y+2+p.y, gold[2], alpha, 1)
    end
  end
  -- The inner core opens a beat later, filling the gap behind the outer stars.
  local past = max(0, t-0.32)
  local r, tail = 1-exp(-2.65*t), 1-exp(-2.65*past)
  local bend = min(1, t*t)*1.6
  local core = 1-exp(-3.0*max(0, t-0.15))
  local coreTail = 1-exp(-3.0*max(0, past-0.15))
  local cy, ty = b.y+30*t*t, b.y+30*past*past
  if t < 0.16 then
    local flash = 1-t/0.16
    local size = 2+flash*9
    for i = 1, 8 do
      local a = i*0.785398
      line(b.x, cy, b.x+size*cos(a), cy+size*sin(a), b.outer[2], flash*162, 2)
    end
    line(b.x-3, cy, b.x+3, cy, 0xFFFFED, flash*255, 2)
    line(b.x, cy-3, b.x, cy+3, 0xFFFFED, flash*255, 2)
  end
  -- Draw each streak in two passes. Older stars break into single glints,
  -- keeping the cost bounded during the overlapping finale.
  for i = 1, b.count do
    local p = rays[i]
    local remaining = p.life-t
    local hot = t < p.life*0.71
    if remaining > 0 and (hot or random() < 0.60) then
      local vx, vy = b.c*p.x-b.s*p.y, b.s*p.x+b.c*p.y
      local head = p.inner and core or r
      local x, y = b.x+vx*head, cy+vy*head
      local c = p.inner and b.inner or b.outer
      if hot then
        local back = p.inner and coreTail or tail
        local dx, dy = vx*(back-head), ty-cy+vy*(back-head)
        local tx, trailY = x+dx*p.length, y+dy*p.length
        local a = t < 0.61 and 1 or 0.75+0.25*sin(p.phase+t*32)
        local wide = t < 0.63 and i%3 ~= 0
        -- The bright tip follows a shorter arc than the coloured tail.
        line(tx, trailY, x, y, c[2], a*212, wide and 2 or 1)
        line(x+dx*0.29, y+dy*0.29-bend, x, y+0.5, c[3], a*255, 2)
        if t > 0.27 and i%3 == 0 then
          local k = random()*0.9+0.25
          local sx, sy = x+dx*k+random(-2,2), y+dy*k+random(-1,3)
          line(sx, sy, sx, sy+2, gold[3], a*random(140,255), 1)
        end
      else
        local a = min(1, remaining*2.5)
        line(x, y, x, y+random(1,3), gold[3], a*random(150,255), 1)
      end
    end
  end
end

-- Keep times small for single-precision Lua. Carry live shells over each
-- boundary, including the finale's trails, without replaying missed cycles.
local active, index, now, last = {}, 1, 0.90, millis()
local function tick()
  local ms = millis()
  local delta = (ms-last) & 0xffffffff
  last = ms
  now = now + min(delta, 250)*0.001
  if now >= 10 then
    now, index = now-10, 1
    for _, b in ipairs(active) do b.start = b.start-10 end
  end
  while index <= #score and score[index][1] <= now do
    local cue = score[index]
    active[#active+1] = launch(cue, cue[1])
    index = index+1
  end
  lv_canvas_frame_begin(canvas)
  lv_canvas_fill_bg(canvas, 0, 255)
  for i = #active, 1, -1 do
    local b = active[i]
    local age = now-b.start
    if age > flight+1.85 then
      table.remove(active, i)
    else
      if age < flight or (b.fan and age < flight+(fanCount-1)*fanDelay) then
        ascend(b, age)
      end
      if age >= flight then bloom(b, age-flight) end
    end
  end
  lv_canvas_frame_end(canvas)
end

local timer = tmr.create()
function show.stop()
  if FIREWORKS ~= show then return end
  timer:stop()
  timer:unregister()
  FIREWORKS = nil
end
show.shutdown = show.stop

tick()
timer:alarm(40, tmr.ALARM_AUTO, tick)
return show
