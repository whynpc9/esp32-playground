"""Simulate the Lua app and emit raw RGB frames suitable for FFmpeg."""
import sys
from pathlib import Path

from lupa.lua53 import LuaRuntime
from PIL import Image, ImageDraw

PACKAGE = Path(__file__).parent / "package"
lua = LuaRuntime(encoding=None)
lua.execute(b"""
LV_PART_MAIN, LV_OBJ_FLAG_SCROLLABLE, LV_IMG_CF_TRUE_COLOR = 0, 1, 2
local function noop() end
app = {current=function() return {entry="/sd/apps/tidepool/main.lua"} end}
file = {open=function(path, mode)
    assert(path=="/sd/apps/tidepool/reef.rgb565" and mode=="r")
    local offset = 0
    return {read=function(_, n)
        local chunk = bg:sub(offset+1,offset+math.min(n,4096))
        offset = offset+#chunk
        return chunk
    end, close=noop}
end}
lv_scr_act = function() return 1 end
lv_obj_clean, lv_obj_clear_flag, lv_obj_set_pos = noop, noop, noop
lv_obj_set_style_bg_color, lv_obj_set_style_bg_opa = noop, noop
LV_IMG_CF_TRUE_COLOR_CHROMA_KEYED, LV_IMG_CF_TRUE_COLOR_ALPHA, LV_OBJ_FLAG_HIDDEN = 3,4,5
lv_obj_add_flag, lv_obj_del = noop, noop
local nextId, width, height = 1,0,0
lv_obj_clean = function() nextId=1 end
function lv_canvas_create(_, w, h, fmt)
    nextId=nextId+1
    if nextId<=3 then assert(w==320 and h==240 and fmt==2)
    else assert(fmt==3); width,height=w,h end
    return nextId
end
lv_canvas_frame_begin = function(id) assert(not drawing); drawing=id; cleared=false end
lv_canvas_blit_rgb565 = function(id,x,y,w,h,data,opts)
    assert(drawing==id and not cleared and id==3 and x==0 and y==0)
    assert(w==320 and h==240 and data==bg and opts.byte_order=="little" and opts.full_rewrite)
    cleared=true
end
function lv_canvas_fill_bg(id,c,a)
    assert(drawing==id and id>3 and c==0 and a==255)
    cleared=true
    tile={}
end
function lv_canvas_draw_rect(id,x,y,w,h,c,a)
    assert(drawing==id and cleared and a>=0 and a<=255)
    assert(w>0 and h>0 and x%1==0 and y%1==0 and w%1==0 and h%1==0)
    if id==2 then rect(x,y,w,h,c,a)
    else
        assert(x>=0 and x+w<=width and y>=0 and y+h<=height)
        tile[#tile+1]={x,y,w,h,c,a}
    end
end
live={}
function lv_snapshot_take(id,fmt)
    assert(not drawing and id==nextId and fmt==4)
    live[tile]=true
    return tile
end
function lv_snapshot_free(handle)
    assert(live[handle])
    live[handle]=nil
end
function lv_canvas_draw_img(id,x,y,src)
    assert(id==2 and drawing==2)
    if src.canvas_id then
        assert(src.canvas_id==3 and x==0 and y==0 and not cleared)
        cleared=true
        clear()
    else
        assert(cleared and live[src.handle])
        for _,r in ipairs(src.handle) do rect(x+r[1],y+r[2],r[3],r[4],r[5],r[6]) end
    end
end
frames=0
lv_canvas_frame_end = function(id)
    assert(drawing==id and cleared)
    drawing=false
    if id==2 then frames=frames+1 end
end
tmr = {ALARM_AUTO=1, create=function() return {
    alarm=function(_, ms, mode, fn) assert(not tick and mode==1 and ms==40); tick=fn end,
    stop=function(t) t.stopped=true end,
    unregister=function(t) assert(t.stopped); tick=nil end
} end}
keys={}
key={LEFT=1,UP=2,RIGHT=3,DOWN=4,SHORT=5,
     on=function(k,fn) assert(not keys[k]); keys[k]=fn end,
     off=function(k) assert(keys[k]); keys[k]=nil end}
now=0
function millis() return (now + 0xfffff000) & 0xffffffff end
math.randomseed(5)
""")
g = lua.globals()
g.bg = (PACKAGE / "reef.rgb565").read_bytes()
reef = Image.frombytes("RGB", (320, 240), g.bg, "raw", "BGR;16")
screen = Image.new("RGB", reef.size)
draw = ImageDraw.Draw(screen, "RGBA")
g.clear = lambda: screen.paste(reef)


def rect(x, y, w, h, color, alpha):
    rgba = (color >> 16, (color >> 8) & 255, color & 255, alpha)
    draw.rectangle((x, y, x+w-1, y+h-1), rgba)


g.rect = rect
source = (PACKAGE / "main.lua").read_bytes()


def preview():
    app = lua.execute(source)
    events = {100: g.key.UP, 285: g.key.DOWN, 330: g.key.LEFT, 455: g.key.DOWN}
    for frame in range(500):
        g.now = frame * 40
        if frame in events:
            g[b"keys"][events[frame]](g.key.SHORT)
        if frame:
            g.tick()
        assert g.frames == frame+1 and not g.drawing
        yield screen
    fresh = lua.execute(source)
    app.stop()
    g[b"keys"][g.key.RIGHT](g.key.SHORT)
    g.now += 90000
    g.tick()
    fresh.shutdown()
    fresh.stop()
    lua.execute(b"assert(not TIDEPOOL and not tick and not next(keys) and not next(live))")


def check():
    # Exercise the same entry point without moving each rectangle into Python.
    # Count one highlight per heart and check the backdrop and fish eyes.
    lua.execute(b"""
    counts = {heart=0, eye=0, dark=false}
    function clear() counts.eye=0; counts.dark=false end
    function rect(x,y,w,h,c,a)
        if c==0xFFE0EB then counts.heart=counts.heart+1 end
        if c==0x02052B then counts.dark=true end
        if c==0x111633 then
            assert(x>=0 and x+w<=320 and y>=0 and y+h<=240)
            counts.eye=counts.eye+1
        end
    end
    """)
    app = lua.execute(source)
    lua.execute(b"""
    for cycle=1,60 do
        keys[key.DOWN](key.SHORT)
        keys[(cycle-1)%3+1](key.SHORT)
        counts.heart=0
        for step=1,500 do
            now=now+40
            tick()
            assert(not drawing and counts.eye>0)
            assert(counts.dark==(cycle%2==1))
        end
        -- Six successful bites, each with 0.85 s of heart animation.
        assert(counts.heart==6*22, "missed feeding at cycle "..cycle)
    end
    assert(frames==30001)
    """)
    app.stop()
    lua.execute(b"assert(not TIDEPOOL and not tick and not next(keys) and not next(live))")
    print("Passed 30,000 ticks, 60 light changes and 360 bites")


if __name__ == "__main__":
    if sys.argv[1:] == ["--check"]:
        check()
    else:
        for image in preview():
            sys.stdout.buffer.write(image.tobytes())
