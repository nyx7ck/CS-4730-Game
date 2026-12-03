"""Draw the laboratory skin. Run with Python + Pillow; outputs are game-ready PNGs.

Atlas coordinates and frame sizes match the original art, so physics and maps do
not depend on this generator. No source artwork is overwritten.
"""
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE / "lab"
OUT.mkdir(exist_ok=True)
INK = "#06121f"
DEEP = "#102b3b"
STEEL = "#376176"
EDGE = "#6495a4"
LIGHT = "#a6d6d5"
CYAN = "#5ce5d3"
WHITE = "#e4f5ef"
AMBER = "#edb45b"
RED = "#ec665b"
GREEN = "#72e6a2"


def rect(d, box, color):
    x, y, w, h = box
    if w > 0 and h > 0:
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=color)


def tile():
    im = Image.new("RGBA", (16, 16))
    return im, ImageDraw.Draw(im)


def font(size=8):
    for name in ("/System/Library/Fonts/Menlo.ttc", "DejaVuSansMono.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def save(im, name):
    im.save(OUT / name)


def make_tiles():
    atlas = Image.new("RGBA", (160, 96))
    for row in range(6):
        for col in range(10):
            im, d = tile()
            if row == 0 and col < 4:
                rect(d, (0, 0, 16, 16), INK)
                rect(d, (0, 1, 16, 3), STEEL)
                rect(d, (0, 1, 16, 1), LIGHT)
                rect(d, (0, 3, 16, 1), "#548c98")
                rect(d, (1, 5, 14, 8), "#254659")
                rect(d, (2, 6, 12, 1), "#34576a")
                rect(d, (2, 8, 11, 4), "#1d394d")
                d.line((3, 10, 10, 10), fill="#365a6b")
                rect(d, (0, 14, 16, 1), "#4d7887")
                rect(d, (1, 5, 1, 1), "#79a6b1")
                rect(d, (14, 12, 1, 1), "#638796")
            elif (row == 1 and col < 4) or (row in (2, 3) and col < 6):
                rect(d, (0, 0, 16, 16), "#102636")
                rect(d, (1, 0, 14, 15), "#254253")
                rect(d, (2, 1, 12, 1), "#3b5c6d")
                rect(d, (3, 4, 10, 8), "#172e40")
                for y in (5, 7, 9):
                    rect(d, (4, y, 8, 1), "#345366")
                rect(d, (1, 13, 1, 1), "#5b7d8a")
                rect(d, (14, 2, 1, 1), "#5b7d8a")
                rect(d, (0, 15, 16, 1), INK)
            elif (row, col) in ((0, 5), (1, 4)):
                rect(d, (0, 0, 16, 16), "#0b202e")
                rect(d, (0, 0, 16, 1), "#112b3b")
                rect(d, (0, 0, 1, 16), "#112b3b")
                d.point((2, 2), fill="#214051")
            elif row == 4 and col == 0:
                rect(d, (5, 0, 6, 16), "#102d3d")
                rect(d, (6, 0, 1, 16), "#254f60")
                rect(d, (10, 0, 1, 16), "#061725")
                rect(d, (4, 6, 8, 3), "#25495b")
                rect(d, (4, 6, 8, 1), "#3c6371")
            else:
                rect(d, (0, 0, 16, 16), "#142f40")
                rect(d, (1, 1, 14, 14), "#203e4f")
                rect(d, (2, 2, 12, 1), "#35596a")
            atlas.paste(im, (col * 16, row * 16))
    save(atlas, "tileset.png")


def make_objects():
    atlas = Image.new("RGBA", (160, 80))

    def put(frame, im):
        atlas.paste(im, ((frame % 10) * 16, (frame // 10) * 16))

    im, d = tile()
    for x in range(0, 16, 4):
        d.polygon([(x + 2, 4), (x + 1, 8), (x + 1, 13), (x + 3, 13)], fill="#86b9c6")
        d.line((x + 2, 5, x + 2, 13), fill=WHITE)
        d.point((x + 3, 13), fill="#4c8098")
    rect(d, (0, 14, 16, 1), EDGE)
    rect(d, (0, 15, 16, 1), DEEP)
    for x in (1, 9):
        d.point((x, 14), fill=AMBER)
    put(0, im)
    put(1, im.transpose(Image.Transpose.FLIP_TOP_BOTTOM))
    put(2, im.transpose(Image.Transpose.ROTATE_90))
    put(3, im.transpose(Image.Transpose.ROTATE_270))

    im, d = tile()
    rect(d, (7, 11, 2, 5), STEEL)
    rect(d, (1, 1, 14, 11), STEEL)
    rect(d, (2, 2, 12, 9), INK)
    rect(d, (4, 4, 8, 1), GREEN)
    rect(d, (4, 6, 5, 1), "#459a82")
    rect(d, (4, 8, 7, 1), "#459a82")
    put(4, im)

    im, d = tile()
    # An access key retains the readable key silhouette.
    d.ellipse((1, 2, 7, 8), fill=STEEL, outline=INK)
    d.ellipse((2, 3, 6, 7), fill=AMBER)
    rect(d, (3, 4, 2, 2), INK)
    rect(d, (7, 4, 8, 3), LIGHT)
    rect(d, (8, 4, 6, 1), WHITE)
    rect(d, (11, 7, 2, 3), CYAN)
    rect(d, (14, 6, 1, 3), CYAN)
    put(5, im)

    im, d = tile()
    d.polygon([(8, 1), (14, 7), (8, 14), (2, 7)], fill=CYAN, outline=STEEL)
    d.polygon([(8, 3), (11, 7), (8, 11), (5, 7)], fill=WHITE)
    put(6, im)

    for frame, opened in [(7, False), (8, True)]:
        im, d = tile()
        rect(d, (1, 5, 14, 10), INK)
        rect(d, (2, 6, 12, 8), STEEL)
        rect(d, (2, 6, 12, 1), LIGHT)
        rect(d, (3, 8, 10, 4), DEEP)
        rect(d, (2, 12, 12, 2), "#254456")
        rect(d, (6, 9, 4, 2), GREEN if opened else AMBER)
        rect(d, (2, 2 if opened else 4, 12, 2), EDGE)
        put(frame, im)

    for frame, opened in [(9, False), (10, True)]:
        im, d = tile()
        rect(d, (1, 0, 14, 16), INK)
        rect(d, (2, 0, 12, 1), LIGHT)
        rect(d, (2, 1, 12, 15), STEEL)
        rect(d, (3, 2, 10, 13), "#1c394c")
        rect(d, (4, 3, 8, 11), "#325b70")
        if opened:
            rect(d, (4, 3, 8, 12), "#071d2c")
            rect(d, (5, 4, 6, 10), "#0e3b40")
            rect(d, (3, 1, 2, 14), "#618d9e")
        else:
            d.line([(7, 3), (7, 6), (9, 8), (7, 10), (7, 14)], fill=INK)
            rect(d, (4, 3, 1, 10), "#47788b")
        rect(d, (11, 7, 2, 4), INK)
        rect(d, (11, 8, 1, 2), GREEN if opened else AMBER)
        rect(d, (3, 1, 10, 1), GREEN if opened else CYAN)
        rect(d, (2, 15, 12, 1), "#243f55")
        put(frame, im)

    for frame, extended in [(11, False), (12, True)]:
        im, d = tile()
        rect(d, (1, 13, 14, 3), INK)
        rect(d, (2, 14, 12, 1), EDGE)
        top = 3 if extended else 8
        rect(d, (5, top + 2, 6, 11 - top), STEEL)
        rect(d, (7, top + 2, 2, 11 - top), CYAN)
        rect(d, (1, top, 14, 3), DEEP)
        rect(d, (2, top, 12, 1), WHITE)
        rect(d, (2, top + 1, 12, 1), CYAN)
        rect(d, (2, 13, 2, 1), AMBER)
        rect(d, (12, 13, 2, 1), AMBER)
        put(frame, im)

    for frame, scientist, opened in [(13, True, False), (14, True, True), (15, False, False), (16, False, True)]:
        im, d = tile()
        rect(d, (0, 0, 16, 16), INK)
        rect(d, (2, 2, 12, 12), "#113b46")
        rect(d, (3, 3, 10, 10), "#174c53")
        rect(d, (6, 3, 4, 4), "#d8b494")
        rect(d, (5, 2, 6, 2), "#c9d8d6" if scientist else "#29374c")
        rect(d, (6, 5, 4, 1), CYAN)
        rect(d, (5, 7, 6, 6), "#d3e5df" if scientist else "#d4ac6e")
        rect(d, (7, 8, 2, 5), "#638b98")
        rect(d, (6, 13, 1, 2), "#324957")
        rect(d, (9, 13, 1, 2), "#324957")
        for x in (0, 14):
            rect(d, (x, 0, 2, 16), STEEL)
            rect(d, (x, 1, 1, 14), EDGE)
        rect(d, (0, 0, 16, 2), EDGE)
        rect(d, (0, 14, 16, 2), STEEL)
        rect(d, (2, 1, 12, 1), GREEN if opened else AMBER)
        if not opened:
            for x in (3, 11):
                rect(d, (x, 2, 1, 12), "#71a4ab")
            rect(d, (4, 3, 1, 8), "#30646c")
            rect(d, (5, 3, 2, 1), "#699d9f")
        else:
            rect(d, (1, 3, 2, 9), GREEN)
            rect(d, (13, 3, 1, 9), GREEN)
        put(frame, im)

    im, d = tile()
    d.polygon([(7, 0), (9, 0), (10, 10), (8, 12), (6, 10)], fill=CYAN, outline=EDGE)
    rect(d, (7, 1, 1, 10), WHITE)
    rect(d, (3, 11, 10, 2), STEEL)
    rect(d, (4, 11, 8, 1), CYAN)
    rect(d, (7, 13, 2, 3), DEEP)
    put(17, im)

    for row, base, bright in [(2, "#258b62", "#b4f5a1"), (3, "#256787", "#7fdee0"), (4, "#427c4c", "#9de59b")]:
        for f in range(8):
            im, d = tile()
            for x in range(16):
                top = round(3 + math.sin((x + f * 4) * math.pi / 8)) if f < 4 else 0
                d.line((x, top, x, 15), fill=base)
                d.point((x, top), fill=bright)
            rng = random.Random(row * 100 + f)
            for _ in range(7):
                x, y = rng.randrange(16), rng.randrange(6, 15)
                d.point((x, y), fill=bright)
            put(row * 10 + f, im)
    save(atlas, "objects.png")


def make_player():
    atlas = Image.new("RGBA", (128, 24))
    for i in range(8):
        im = Image.new("RGBA", (16, 24))
        d = ImageDraw.Draw(im)
        bob = 1 if i in (1, 3, 5) else 0
        front = {2: 1, 4: -1}.get(i, 0)
        back = -front
        jump = i == 6
        rect(d, (4, 10 + bob, 3, 8), "#19394a")  # oxygen pack
        rect(d, (3, 11 + bob, 2, 5), "#51838a")
        rect(d, (3, 12 + bob, 1, 2), GREEN)
        rect(d, (5 + back, 17 + bob, 3, 5 - bob), "#3b5b70")
        rect(d, (8 + front, 17 + bob, 3, 5 - bob), "#638695")
        rect(d, (4 + back, 21 if not jump else 19, 5, 3), INK)
        rect(d, (8 + front, 21 if not jump else 18, 6, 3), INK)
        rect(d, (5, 10 + bob, 7, 8), "#b4cfce")
        rect(d, (6, 10 + bob, 6, 2), WHITE)
        rect(d, (5, 15 + bob, 7, 2), "#335466")
        rect(d, (10, 12 + bob, 2, 2), AMBER)
        rect(d, (7, 11 + bob, 3, 5), "#8bb0b5")
        rect(d, (7, 14 + bob, 3, 2), WHITE)
        rect(d, (8, 16 + bob, 3, 1), "#335466")
        rect(d, (5, 3 + bob, 7, 7), "#a6c2c5")
        rect(d, (5, 2 + bob, 6, 2), WHITE)
        rect(d, (4, 4 + bob, 9, 4), INK)
        rect(d, (6, 4 + bob, 7, 3), "#36b9bd")
        rect(d, (7, 4 + bob, 5, 1), "#a5f6e2")
        rect(d, (5, 8 + bob, 7, 2), "#618995")
        rect(d, (10, 8 + bob, 2, 1), WHITE)
        d.point((4, 5 + bob), fill=AMBER)
        atlas.paste(im, (i * 16, 0))
    save(atlas, "player.png")


def make_coin():
    atlas = Image.new("RGBA", (64, 16))
    for f, width in enumerate((10, 7, 3, 7)):
        im, d = tile()
        left = 8 - width // 2
        d.ellipse((left, 2, left + width - 1, 13), fill="#84623d", outline="#151e2a")
        d.ellipse((left + 1, 3, left + width - 2, 12), fill=AMBER)
        if width >= 7:
            d.line((left + 2, 4, left + 2, 10), fill="#fff0ad")
            rect(d, (left + 4, 5, 1, 5), "#a07842")
            rect(d, (left + 3, 6, 3, 1), "#a07842")
            d.point((left + 3, 11), fill=WHITE)
        atlas.paste(im, (f * 16, 0))
    save(atlas, "credits.png")


def make_backdrop():
    w, h = 800, 672
    im = Image.new("RGB", (w, h), "#071724")
    d = ImageDraw.Draw(im)
    rng = random.Random(742)
    # Broad sheet-metal wall panels, quieter than the playable surfaces.
    for y in range(16, h, 80):
        for x in range(16, w - 16, 96):
            color = rng.choice(("#0b2231", "#0a202e", "#0d2634", "#0a202d"))
            rect(d, (x, y, 95, 79), color)
            d.line((x, y + 1, x + 93, y + 1), fill="#183747")
            d.line((x, y, x, y + 77), fill="#183443")
            d.line((x + 94, y, x + 94, y + 78), fill="#04131f")
            for px, py in ((x + 3, y + 4), (x + 91, y + 74)):
                rect(d, (px, py, 2, 2), "#244453")
                d.point((px, py + 1), fill="#061623")

    def pipe(points, width=6):
        d.line(points, fill="#04131e", width=width + 4, joint="curve")
        d.line(points, fill="#285163", width=width, joint="curve")
        d.line([(x - 1, y - 1) for x, y in points], fill="#3a6b77", width=max(1, width - 4))
        for x, y in points:
            rect(d, (x - width // 2 - 1, y - 2, width + 2, 4), "#173d4d")
            rect(d, (x - width // 2, y - 2, width, 1), "#47717e")

    pipe([(24, 140), (24, 28), (138, 28)], 6)
    pipe([(236, 24), (458, 24), (458, 50), (600, 50)], 5)
    pipe([(776, 40), (776, 192), (692, 192), (692, 228)], 6)
    pipe([(20, 208), (208, 208), (208, 286), (300, 286)], 5)
    pipe([(468, 260), (716, 260), (716, 296), (776, 296)], 7)
    pipe([(26, 456), (120, 456), (120, 498), (274, 498)], 5)
    pipe([(600, 370), (748, 370), (748, 470), (774, 470)], 6)
    pipe([(256, 570), (442, 570), (442, 604)], 6)

    def cable(points):
        d.line(points, fill="#03131c", width=3)
        d.line([(x, y - 1) for x, y in points], fill="#315e58", width=1)

    cable([(512, 24), (524, 43), (540, 48), (558, 48), (574, 40), (582, 24)])
    cable([(620, 26), (630, 52), (660, 62), (690, 62), (714, 47), (720, 26)])
    cable([(70, 225), (78, 245), (102, 254), (128, 254), (148, 240), (152, 221)])
    cable([(304, 352), (312, 374), (340, 386), (366, 386), (382, 362)])
    cable([(576, 350), (590, 390), (618, 404), (644, 404), (664, 386), (672, 350)])

    glow = Image.new("RGBA", (w, h))
    gd = ImageDraw.Draw(glow)

    def monitor(x, y, mw=42, mh=24, mode=0):
        rect(d, (x - 1, y - 1, mw + 2, mh + 3), "#03121c")
        rect(d, (x, y, mw, mh), "#345565")
        rect(d, (x + 1, y + 1, mw - 2, mh - 2), "#102c39")
        rect(d, (x + 3, y + 3, mw - 6, mh - 7), "#0b3337")
        if mode == 1:
            pts = [(x + 5 + i * 2, y + mh // 2 + ([-1, 0, 0, -4, 6, -8, 2, 0][i % 8])) for i in range((mw - 10) // 2)]
            d.line(pts, fill="#71c99a", width=1)
        else:
            for i, yy in enumerate(range(y + 6, y + mh - 6, 4)):
                rect(d, (x + 5, yy, 3, 1), "#96c6a0")
                rect(d, (x + 10, yy, min(mw - 16, 7 + (i * 11 + x) % 23), 1), "#529b7c")
                if i % 2 == 0:
                    rect(d, (x + mw - 10, yy + 1, 3, 1), "#315c60")
        rect(d, (x + mw - 6, y + mh - 3, 2, 1), GREEN)
        gd.ellipse((x - 5, y - 5, x + mw + 5, y + mh + 5), fill=(43, 177, 126, 24))
        cable([(x + mw // 2, y + mh + 2), (x + mw // 2, y + mh + 9), (x + mw + 8, y + mh + 9)])

    def tank(x, floor, tw=28, th=68):
        y = floor - th
        rect(d, (x - 2, y + 3, tw + 4, th - 3), "#041c26")
        rect(d, (x, y + 6, tw, th - 12), "#24515a")
        rect(d, (x + 3, y + 7, tw - 6, th - 15), "#146754")
        rect(d, (x + 5, y + 8, tw - 10, th - 17), "#218565")
        rect(d, (x + 6, y + 9, 2, th - 19), "#62cf97")
        rect(d, (x + 9, y + 11, 1, th - 23), "#32987a")
        # An indistinct specimen silhouette behind the glass.
        d.ellipse((x + tw // 2 - 3, y + 19, x + tw // 2 + 3, y + 27), fill="#185c56")
        d.polygon([(x + tw // 2 - 3, y + 28), (x + tw // 2 + 4, y + 28), (x + tw // 2 + 6, y + 44), (x + tw // 2, y + 50), (x + tw // 2 - 5, y + 41)], fill="#185c56")
        for i in range(9):
            xx, yy = x + 8 + (i * 7) % (tw - 13), y + 12 + (i * 11) % (th - 26)
            rect(d, (xx, yy, 1 + i % 2, 2), "#98e4af" if i % 3 == 0 else "#4eaf88")
        for yy in (y + 2, floor - 9):
            rect(d, (x - 2, yy, tw + 4, 6), "#173e50")
            rect(d, (x, yy, tw, 1), "#638c94")
            rect(d, (x + 2, yy + 3, tw - 4, 1), "#376473")
        rect(d, (x + 3, floor - 3, tw - 6, 3), "#254a5c")
        rect(d, (x + tw // 2 - 2, floor - 7, 4, 1), GREEN)
        gd.ellipse((x - 20, y + 7, x + tw + 20, floor + 10), fill=(34, 200, 128, 38))

    monitor(350, 53, 44, 27)
    monitor(400, 68, 32, 22, 1)
    monitor(668, 70, 52, 30)
    tank(522, 144, 28, 72)
    tank(566, 144, 28, 72)
    pipe([(534, 18), (534, 72)], 4)
    pipe([(578, 18), (578, 72)], 4)
    monitor(630, 121, 32, 20, 1)
    monitor(80, 177, 38, 24)
    monitor(276, 188, 37, 24)
    monitor(652, 204, 37, 26, 1)
    tank(602, 336, 26, 62)
    monitor(110, 372, 40, 28)
    monitor(252, 416, 50, 30, 1)
    monitor(648, 448, 51, 31)
    monitor(98, 557, 35, 26)
    monitor(296, 591, 44, 25, 1)
    # The lower chamber's dormant reactor gives the tall room a focal point.
    rect(d, (374, 388, 76, 118), "#061925")
    rect(d, (378, 392, 68, 110), "#1e3b4b")
    rect(d, (381, 396, 62, 102), "#0d2d3a")
    for x in (384, 434):
        rect(d, (x, 398, 6, 94), "#2a505f")
        rect(d, (x, 398, 1, 94), "#49717a")
    tank(399, 494, 26, 88)
    rect(d, (388, 394, 48, 2), "#355965")
    rect(d, (389, 500, 48, 3), "#315361")
    cable([(368, 354), (370, 374), (384, 384), (398, 384), (412, 392)])
    # A few discrete ventilation grilles and equipment cabinets.
    for x, y in [(36, 326), (740, 100), (202, 379), (552, 432), (660, 574)]:
        rect(d, (x, y, 22, 28), "#183545")
        rect(d, (x + 1, y + 1, 20, 1), "#365867")
        for yy in range(y + 5, y + 22, 3):
            rect(d, (x + 4, yy, 14, 1), "#08212f")
            rect(d, (x + 4, yy + 1, 14, 1), "#244555")
        rect(d, (x + 17, y + 24, 2, 1), "#629177")

    # Stenciled room labels remain part of the wall, never interactive objects.
    for x, y, title, sub in [(50, 48, "AURORA", "BIOENGINEERING / 02"), (350, 172, "CONTAINMENT", "AUTHORIZED PERSONNEL"), (40, 354, "C-01", "SUBJECT RECOVERY"), (512, 388, "REACTOR", "COOLANT LOOP / 03"), (540, 578, "TEST CHAMBER", "AUTOMATED SYSTEMS")]:
        d.text((x, y), title, font=font(10), fill="#426575")
        d.text((x, y + 14), sub, font=font(6), fill="#2a4c5d")
        rect(d, (x, y + 25, 14, 1), "#47796f")
    gl = glow.filter(ImageFilter.GaussianBlur(14))
    im = Image.alpha_composite(im.convert("RGBA"), gl)
    save(im, "backdrop.png")


if __name__ == "__main__":
    make_tiles()
    make_objects()
    make_player()
    make_coin()
    make_backdrop()
    print("Laboratory assets generated in", OUT)
