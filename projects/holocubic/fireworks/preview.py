"""Run the device Lua on a simulated canvas. Pipe RGB frames to ffmpeg."""
import sys
from pathlib import Path

from lupa.lua53 import LuaRuntime
from PIL import Image, ImageDraw

lua = LuaRuntime()
lua.execute("""
LV_PART_MAIN, LV_OBJ_FLAG_SCROLLABLE, LV_IMG_CF_TRUE_COLOR = 0, 1, 2
local function noop() end
lv_scr_act = function() return 1 end
lv_obj_clean, lv_obj_clear_flag, lv_obj_set_pos = noop, noop, noop
lv_obj_set_style_bg_color, lv_obj_set_style_bg_opa = noop, noop
lv_canvas_create = function(_, w, h) assert(w==320 and h==240); return 2 end
lv_canvas_frame_begin = function() assert(not drawing); drawing=true end
lv_canvas_frame_end = function() assert(drawing); drawing=false end
tmr = {ALARM_AUTO=1, create=function() return {
    alarm=function(_, ms, mode, fn) assert(mode==1); step=ms; tick=fn end,
    stop=noop, unregister=function() tick=nil end
} end}
-- Exercise the device clock wrapping during the first show.
now=0
function millis() return (now + 0xfffff000) & 0xffffffff end
math.randomseed(5)
""")
screen = Image.new("RGB", (320, 240))
draw = ImageDraw.Draw(screen, "RGBA")


def line(_, x, y, u, v, rgb, alpha, width):
    assert 0 <= alpha <= 255
    draw.line((x, y, u, v), (rgb >> 16, (rgb >> 8) & 255, rgb & 255, alpha), width)


g = lua.globals()
g.lv_canvas_fill_bg = lambda *_: screen.paste("black", (0, 0, 320, 240))
g.lv_canvas_draw_line = line
app = lua.execute(Path(__file__).with_name("package").joinpath("main.lua").read_text())
assert g.step == 40
for ms in range(0, 12000, g.step):
    g.now = ms
    if ms:
        g.tick()
    assert not g.drawing and screen.getbbox() is not None
    sys.stdout.buffer.write(screen.tobytes())
app.stop()
assert g.tick is None
