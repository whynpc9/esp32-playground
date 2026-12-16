"""Generate the static reef at 2x pixel scale, ready to blit on the ESP32."""
from math import exp, sin
from pathlib import Path
from random import Random
from struct import pack

from PIL import Image, ImageDraw

rng = Random(712)
rand = rng.randint
image = Image.new("RGB", (160, 120))
draw = ImageDraw.Draw(image)


def poly(color, *points):
    draw.polygon(points, "#" + color)


def path(color, *points, width=1):
    draw.line(points, "#" + color, width=width)


def stamp(x, y, palette, art):
    for j, row in enumerate(art.strip().splitlines()):
        for i, token in enumerate(row):
            if token != ".":
                draw.point((x+i, y+j), "#%06x" % palette[int(token, 16)])


# Sunlit surface with shafts of light fading into the deeper water.
for y in range(120):
    for x in range(160):
        u = x + 0.44*y
        sun = exp(-((u-76)/66)**2)
        light = (0.58 + 0.42*sun) * exp(-y/34)
        for start, width, intensity in [(14, 6, .06), (29, 20, .1), (60, 3, .16),
                                        (66, 15, .18), (89, 6, .12), (128, 17, .1)]:
            if start-y*.07 < u < start+width:
                light += intensity * exp(-y/28)
        k = .007 if (x+y) % 2 else -.007
        image.putpixel((x, y), (5, int(11+156*(light+k)), int(38+137*light+38*sun*exp(-y/70))))

# Far ridges and silhouettes in two depths.
for layer, color in enumerate(("082342", "071732")):
    for x in range(160):
        y = int(87+9*layer+6*sin(x*.089+layer)-17*(abs(x-80)/80)**2+rand(-1, 1))
        path(color, x, y, x, 110)
        if rand(0, 5) == 0:
            for _ in range(4):
                h = rand(3, 14)
                path(color, x, y+2, x+rand(-3, 3), y-h//2, x+rand(-5, 5), y-h, width=2)

# Ripples and grains on the white sand.
for x in range(160):
    top = int(99 + 2.6*sin(x*.09+.7) + 1.2*sin(x*.19))
    for y in range(top, 120):
        depth = y-top
        v = y + 2*sin(x*.08+y*.18) + sin(x*.23)
        c = "fffbdb" if depth < 2 else "f5e7c6" if depth < 6 else "e8d9c1"
        if depth > 3 and v % 7 < 2:
            c = "d8c9bc"
        if y >= 114 + 2*sin(x*.12):
            c = "c4b9b4" if v % 7 < 2 else "d7c8ba"
        draw.point((x, y), "#"+c)
for _ in range(240):
    x, y = rand(0, 159), rand(104, 119)
    c = rng.choice(["fff6d5", "fff6d5", "b29fa1", "d89e85", "ad9794"])
    path(c, x, y, x+rand(0, 1), y)


def coral(x, y, length, angle, level, colors):
    end = x+round(length*angle), y-length
    path(colors[level], x, y, *end, width=level+1)
    if level:
        for turn in [-1, 1]:
            coral(*end, rand(3, 6), .48*angle+turn*rng.uniform(.4, 1.1), level-1, colors)
    else:
        path("ffe2bb", *end, end[0], end[1]-1)


coral(41, 99, 10, -.1, 3, ["ff9c84", "f76471", "c33863", "87275a"])
coral(54, 99, 8, .1, 2, ["ffa3ab", "e14a7b", "b73167"])
coral(122, 98, 7, -.1, 3, ["ee9ffc", "c856d9", "9142be", "56267f"])
coral(109, 98, 6, -.4, 2, ["fc9ab7", "ec5d9b", "bd3b96"])

# Faceted basalt rocks, with warm reflected light along their upper edges.
def rock(x, y, w, h):
    def facet(c, *coords):
        poly(c, *((x+round(u*w/10), y+round(v*h/10)) for u, v in coords))
    facet("ada1a2", (-1, 0), (7, -2), (12, 0), (6, 1), (1, 1))
    facet("273154", (0, -4), (4, -10), (8, -9), (10, -5), (9, 0), (2, 0))
    facet("40557a", (0, -4), (3, -9), (6, -8), (7, -4), (3, -1), (1, -2))
    facet("647899", (1, -6), (3, -10), (7, -10), (8, -8), (5, -6))
    facet("95abbb", (2, -8), (3, -10), (6, -10), (4, -9))


for dims in [(9, 102, 16, 9), (20, 104, 22, 14), (35, 105, 12, 7), (48, 101, 6, 4),
             (129, 101, 16, 11), (120, 101, 11, 6), (114, 102, 5, 3)]:
    rock(*dims)

stamp(94, 104, [0xaf8784, 0xe96949, 0xff9158, 0xffcc75, 0xfff2bc], """
.......2.......
......32.......
......32.......
22...3321...222
.3223333222321.
..12224333211..
....1332310....
....232121.....
...231..121....
..221....121...
..10......10...
""")
shell = """
....33.3....
..33233333..
.3323323323.
332332232323
232232232321
.1222222221.
..12121211..
....1111....
...000000...
"""
stamp(57, 102, [0xbb9593, 0xce7874, 0xffaf8c, 0xfff2cb], shell)
stamp(140, 107, [0xb49b90, 0xc28964, 0xffca8f, 0xfff5ce], shell)

output = Path(__file__).parent / "package" / "reef.rgb565"
with output.open("wb") as out:
    for y in range(120):
        row = bytearray()
        for x in range(160):
            r, g, b = image.getpixel((x, y))
            row += pack("<H", ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)) * 2
        out.write(row * 2)
