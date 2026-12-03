"""Generate Crimson Hollow's pixel art and Godot scene (Python + Pillow).

All artwork is local and reproducible. The cav-man scene and earlier levels are
shared unchanged. World coordinates use the existing 16-pixel grid.
"""
from pathlib import Path
import base64
import math
import random
import struct
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "crimson"
ART.mkdir(exist_ok=True)
INK = "#1c090f"
ROCK = "#57262b"
EDGE = "#a45a50"
LIGHT = "#d99070"
BLOOD = "#a82e40"


def r(d, box, color):
    x, y, w, h = box
    if w > 0 and h > 0:
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=color)


def save(im, name):
    im.save(ART / name)


def rock_tiles():
    atlas = Image.new("RGBA", (160, 96))
    for row in range(6):
        for col in range(10):
            im = Image.new("RGBA", (16, 16), INK)
            d = ImageDraw.Draw(im)
            rng = random.Random(row * 71 + col)
            r(d, (0, 1, 16, 14), "#482329")
            for yy in (1, 8):
                offset = -5 if yy == 8 else 0
                for xx in range(offset, 16, 8):
                    color = rng.choice(("#623036", "#6e3436", "#52252d", "#5d2c32"))
                    d.polygon([(xx + 1, yy), (xx + 7, yy), (xx + 8, yy + 4), (xx + 5, yy + 6), (xx, yy + 6)], fill=color)
                    d.line((xx + 2, yy + 1, xx + 6, yy + 1), fill="#86463e")
                    d.point((xx + 2, yy + 3), fill="#a05b49")
            if row == 0:
                r(d, (0, 0, 16, 2), "#87423c")
                d.line([(0, 1), (4, 0), (7, 1), (12, 0), (15, 1)], fill=LIGHT)
                d.line([(1, 3), (5, 2), (11, 3), (14, 2)], fill="#a05847")
                for x in (col % 4 + 2, 12):
                    r(d, (x, 3, 1, 2), "#3c2027")
            else:
                r(d, (0, 0, 16, 1), "#351b23")
                d.line((0, 15, 15, 15), fill=INK)
            atlas.paste(im, (col * 16, row * 16))
    save(atlas, "tileset.png")


def objects():
    atlas = Image.new("RGBA", (160, 80))
    for frame, opened in [(9, False), (10, True)]:
        im = Image.new("RGBA", (16, 16))
        d = ImageDraw.Draw(im)
        d.polygon([(1, 15), (1, 3), (4, 0), (12, 0), (15, 3), (15, 15)], fill=INK)
        d.polygon([(2, 15), (2, 4), (5, 1), (11, 1), (14, 4), (14, 15)], fill="#874940")
        d.polygon([(4, 15), (4, 4), (6, 2), (10, 2), (12, 4), (12, 15)], fill="#341925")
        for x in (2, 13):
            for y in (4, 8, 12):
                r(d, (x, y, 1, 2), "#be7961")
        if opened:
            r(d, (5, 5, 6, 10), "#d99164")
            r(d, (6, 5, 4, 10), "#f6d494")
            r(d, (7, 6, 2, 9), "#ffeac1")
        else:
            r(d, (7, 4, 2, 10), "#c25a47")
            d.line([(6, 6), (9, 7), (6, 9), (9, 10)], fill="#f3b170")
            r(d, (5, 14, 6, 1), "#eb9b60")
        atlas.paste(im, ((frame % 10) * 16, (frame // 10) * 16))
    for frame, opened in [(7, False), (8, True)]:
        im = Image.new("RGBA", (16, 16))
        d = ImageDraw.Draw(im)
        r(d, (1, 6, 14, 9), "#221419")
        r(d, (2, 7, 12, 7), "#7c4834")
        for y in (8, 11, 13):
            r(d, (3, y, 10, 1), "#4d2b27")
        for x in (2, 12):
            r(d, (x, 6, 2, 8), "#ad8b58")
            r(d, (x, 7, 1, 6), "#dfb77a")
        if opened:
            r(d, (2, 1, 12, 3), "#7c4834")
            r(d, (3, 1, 10, 1), "#c99154")
            r(d, (3, 5, 10, 3), "#fff0ae")
            r(d, (5, 4, 2, 2), "#e6b663")
        else:
            r(d, (2, 3, 12, 4), "#8b5439")
            r(d, (3, 3, 10, 1), "#c18a52")
            r(d, (7, 7, 2, 3), "#e8bd74")
        atlas.paste(im, ((frame % 10) * 16, (frame // 10) * 16))
    save(atlas, "objects.png")

    im = Image.new("RGBA", (24, 16))
    d = ImageDraw.Draw(im)
    d.polygon([(1, 6), (13, 6), (18, 2), (22, 2), (23, 13), (18, 13), (13, 10), (1, 10)], fill=INK)
    r(d, (2, 7, 12, 3), "#997658")
    r(d, (3, 7, 10, 1), "#d0b68a")
    r(d, (8, 6, 3, 1), "#b25849")
    d.polygon([(14, 6), (18, 3), (21, 3), (22, 12), (18, 12), (14, 9)], fill="#a58e6c")
    r(d, (20, 4, 2, 7), "#ffedba")
    save(im, "flashlight.png")

    im = Image.new("RGBA", (48, 20))
    d = ImageDraw.Draw(im)
    d.ellipse((3, 13, 45, 18), fill="#601f2a")
    d.polygon([(1, 13), (7, 6), (15, 7), (22, 8), (30, 7), (40, 11), (46, 15), (27, 17), (14, 16)], fill=INK)
    d.ellipse((3, 5, 14, 14), fill="#b99479")
    d.polygon([(2, 7), (6, 3), (13, 4), (16, 8), (11, 8)], fill="#634334")
    r(d, (4, 7, 10, 2), "#936647")
    d.line((8, 10, 11, 11), fill="#39232a")
    d.polygon([(15, 8), (29, 8), (34, 12), (28, 16), (15, 15)], fill="#695348")
    d.line((17, 9, 27, 10), fill="#9b7a61", width=2)
    d.line((21, 12, 30, 15), fill="#34232a", width=2)
    d.line([(31, 11), (37, 13), (44, 14)], fill="#483538", width=3)
    r(d, (41, 13, 5, 3), "#211b23")
    d.line((16, 13, 10, 15), fill="#ab826a", width=2)
    save(im, "corpse.png")

    im = Image.new("RGBA", (256, 128))
    pixels = im.load()
    for x in range(256):
        half = 4 + x * .25
        for y in range(128):
            distance = abs(y - 64)
            if distance <= half:
                alpha = round(210 * (1 - x / 256) ** .6 * (1 - distance / half) ** .8)
                pixels[x, y] = (255, 238, 190, alpha)
    save(im.filter(ImageFilter.GaussianBlur(2)), "beam.png")

    # A small pool of visibility follows the cav man until the lamp is found.
    im = Image.new("RGBA", (192, 192))
    pixels = im.load()
    for y in range(192):
        for x in range(192):
            distance = math.hypot(x - 95.5, y - 95.5)
            fade = max(0.0, min(1.0, (94.0 - distance) / 48.0))
            alpha = round(255 * fade * fade * (3.0 - 2.0 * fade))
            pixels[x, y] = (255, 255, 255, alpha)
    save(im, "personal_light.png")

    # Blank sign: no lettering, symbols or placeholder text.
    im = Image.new("RGBA", (32, 40))
    d = ImageDraw.Draw(im)
    r(d, (13, 24, 6, 16), "#261a20")
    r(d, (14, 24, 3, 16), "#7a4b37")
    r(d, (14, 25, 1, 15), "#ac7750")
    d.polygon([(1, 3), (29, 2), (31, 7), (30, 25), (2, 26), (0, 21)], fill=INK)
    r(d, (2, 4, 28, 20), "#855337")
    for y in (4, 11, 18):
        r(d, (3, y, 26, 1), "#b58154")
        r(d, (3, y + 5, 26, 1), "#5c372a")
    for x in (4, 27):
        for y in (6, 21):
            r(d, (x, y, 1, 1), "#d4b18a")
    save(im, "sign.png")


def enemies():
    for kind in ("goblin", "boar", "bat"):
        atlas = Image.new("RGBA", (128, 32))
        for frame in range(4):
            im = Image.new("RGBA", (32, 32))
            d = ImageDraw.Draw(im)
            b = frame % 2
            if kind == "goblin":
                # Small cave raider: horned ears, red scarf, chipped stone club.
                d.polygon([(9, 11), (4, 4), (13, 7), (21, 5), (26, 2), (24, 12)], fill="#49393a", outline=INK)
                d.ellipse((9, 5 + b, 23, 17 + b), fill="#8f7f58", outline=INK)
                r(d, (13, 7 + b, 8, 2), "#b4a170")
                r(d, (15, 10 + b, 3, 2), "#ffe0a3")
                r(d, (21, 10 + b, 2, 2), "#f9bb7f")
                r(d, (17, 10 + b, 1, 2), "#591e2d")
                d.line((17, 15 + b, 22, 14 + b), fill=INK)
                r(d, (12, 17 + b, 10, 7), "#70513d")
                r(d, (11, 16 + b, 12, 2), "#b74745")
                r(d, (14, 18 + b, 2, 5), "#ae7860")
                d.line((21, 19 + b, 27, 17 + b), fill="#93815b", width=3)
                d.line((26, 20 + b, 28, 10 + b), fill="#6a4b3a", width=2)
                d.ellipse((23, 5 + b, 31, 12 + b), fill="#8f7471", outline=INK)
                d.line((25, 7 + b, 29, 7 + b), fill="#bca08e")
                r(d, (12 - b, 24, 4, 4), "#473334")
                r(d, (20 + b, 23, 3, 5), "#473334")
                r(d, (10 - b, 27, 6, 2), INK)
                r(d, (20 + b, 27, 6, 2), INK)
            elif kind == "boar":
                for x in range(4, 20, 3):
                    d.polygon([(x, 16), (x + 1, 5 + (x + frame) % 3), (x + 6, 16)], fill="#774340", outline=INK)
                    d.line((x + 1, 9, x + 3, 14), fill="#b07759")
                d.ellipse((3, 13 + b, 24, 23 + b), fill="#8b513c", outline=INK)
                d.ellipse((18, 14 + b, 29, 23 + b), fill="#b27854", outline=INK)
                r(d, (24, 18 + b, 6, 4), "#b88864")
                r(d, (28, 19 + b, 3, 2), "#392631")
                r(d, (23, 16 + b, 2, 2), "#ffc38e")
                d.point((24, 16 + b), fill="#8f263a")
                d.line([(26, 22 + b), (28, 23 + b), (29, 20 + b)], fill="#ead3a5", width=1)
                for x in (7 - b, 18 + b):
                    r(d, (x, 23, 3, 2), INK)
                d.line([(4, 18), (1, 15), (2, 13)], fill="#6d4140", width=2)
            else:
                lift = (-4, 0, 4, 0)[frame]
                d.polygon([(14, 15), (8, 8 + lift), (1, 7 + lift), (4, 16), (7, 15), (10, 21), (15, 19)], fill="#63394d", outline=INK)
                d.polygon([(18, 15), (24, 8 + lift), (31, 7 + lift), (28, 16), (25, 15), (22, 21), (17, 19)], fill="#63394d", outline=INK)
                d.line([(3, 9 + lift), (8, 10 + lift), (14, 16)], fill="#ad7581")
                d.line([(29, 9 + lift), (24, 10 + lift), (18, 16)], fill="#ad7581")
                d.ellipse((12, 11, 20, 22), fill="#392a3b", outline=INK)
                d.polygon([(12, 14), (12, 7), (16, 12), (20, 7), (20, 14)], fill="#523242")
                r(d, (14, 14, 2, 2), "#ffa27e")
                r(d, (18, 14, 2, 2), "#ffa27e")
                d.point((16, 18), fill="#e5c9ad")
            atlas.paste(im, (frame * 32, 0))
        save(atlas, kind + ".png")


def backdrop():
    w, h = 800, 480
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h
        d.line((0, y, w, y), fill=(int(48 + 37 * t), int(12 + 9 * t), int(23 + 10 * t)))
    rng = random.Random(303)
    for layer, color in [(0, "#60232e"), (1, "#481b28"), (2, "#30121f")]:
        for x in range(-70 + layer * 30, 860, 105):
            top = rng.randrange(55, 145)
            d.polygon([(x, 0), (x + 105, 0), (x + 82, top), (x + 63, top + 60), (x + 40, 320 + layer * 45), (x + 10, 450), (x - 18, 190)], fill=color)
    # Great hanging rock silhouettes and distant fissures give the cave depth.
    d.polygon([(0, 164), (95, 142), (160, 182), (120, 224), (80, 202), (25, 253), (0, 242)], fill="#351421")
    d.polygon([(800, 64), (690, 78), (635, 180), (682, 147), (726, 204), (800, 231)], fill="#2d111c")
    for _ in range(35):
        x, y = rng.randrange(20, 780), rng.randrange(28, 400)
        d.line([(x, y), (x - 6, y + 13), (x + 1, y + 22), (x - 4, y + 40)], fill="#58232d", width=1)
    # Roots and old cables across the chamber ceiling.
    for x, end in [(85, 130), (282, 192), (382, 119), (591, 166), (707, 237)]:
        points = [(x, 16), (x + 8, 45), (x - 4, 73), (x + 5, 107), (x - 8, end)]
        d.line(points, fill="#1d161d", width=3)
        d.line([(xx - 1, yy) for xx, yy in points], fill="#56543d", width=1)
        for xx, yy in points[1:]:
            d.line((xx, yy, xx + 7, yy + 5), fill="#55503b")
    for x, y in [(328, 73), (440, 56), (630, 38)]:
        d.arc((x, y - 30, x + 110, y + 22), 0, 180, fill="#6a5b42", width=1)

    def crystals(x, floor, size=16):
        for offset, scale in [(-8, .7), (0, 1.0), (8, .55)]:
            hh = int(size * scale)
            xx = x + offset
            d.polygon([(xx - 3, floor), (xx - 4, floor - hh + 5), (xx, floor - hh), (xx + 3, floor - hh + 3), (xx + 3, floor - 2)], fill="#a33753", outline="#4c2132")
            d.line((xx, floor - hh + 3, xx - 1, floor - 3), fill="#ed7f91")
            d.line((xx + 1, floor - hh + 5, xx + 1, floor - 4), fill="#ce526e")

    def mushrooms(x, floor):
        for xx, hh in [(x - 6, 10), (x + 3, 15), (x + 11, 8)]:
            r(d, (xx, floor - hh, 2, hh), "#7f6664")
            d.ellipse((xx - 5, floor - hh - 4, xx + 6, floor - hh + 1), fill="#9d3b59", outline="#3c2031")
            d.line((xx - 3, floor - hh - 2, xx, floor - hh - 3), fill="#de748b")
            d.point((xx + 3, floor - hh - 1), fill="#d98a97")

    for x, floor, size in [(30, 416, 18), (111, 416, 19), (351, 416, 20), (552, 416, 15), (774, 416, 20), (130, 128, 12), (211, 272, 12), (317, 224, 13), (510, 240, 17), (684, 320, 14)]:
        crystals(x, floor, size)
    for x, floor in [(74, 416), (312, 416), (578, 416), (705, 416), (149, 368), (307, 320), (174, 176), (418, 288), (603, 240)]:
        mushrooms(x, floor)
    # Foreground geology around the screen edges, leaving the route readable.
    for x in range(16, 784, 23):
        depth = rng.randrange(7, 30)
        d.polygon([(x, 15), (x + 16, 15), (x + 6, depth + 15)], fill="#6f3035", outline="#351821")
        d.line((x + 3, 16, x + 5, depth + 8), fill="#9e4e46")
    for x, y in [(438, 392), (636, 398), (73, 113)]:
        d.ellipse((x, y, x + 16, y + 6), fill="#301b25")
        d.line((x + 2, y + 2, x + 13, y + 3), fill="#bd9e82", width=2)
        d.line((x + 5, y, x + 10, y + 6), fill="#9c806f", width=1)
    # Small pools and dark red stains stay non-graphic and non-interactive.
    for x in (196, 452, 657):
        d.ellipse((x, 411, x + 28, 416), fill="#6f2533")
    try:
        f = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 10)
    except OSError:
        f = ImageFont.load_default()
    d.text((389, 90), "CRIMSON HOLLOW", font=f, fill="#954c51")
    # Soft crimson crystal light, behind all playable surfaces.
    glow = Image.new("RGBA", (w, h))
    gd = ImageDraw.Draw(glow)
    for x, y in [(34, 398), (350, 404), (506, 230)]:
        gd.ellipse((x - 22, y - 25, x + 22, y + 12), fill=(210, 48, 77, 45))
    save(Image.alpha_composite(im.convert("RGBA"), glow.filter(ImageFilter.GaussianBlur(16))), "backdrop.png")


def scene():
    solid = {}

    def platform(left, right, row, depth=1):
        for x in range(left, right + 1):
            for yy in range(depth):
                solid[x, row + yy] = ((x + row) % 4, 0 if yy == 0 else 1)

    platform(0, 49, 0)
    platform(1, 48, 26, 4)  # broad, forgiving main route
    for y in range(30):
        solid[0, y] = (0, 1)
        solid[49, y] = (0, 1)
    # Optional zig-zag ascent to the concealed cache. Each rise is 48 px.
    for left, right, row in [(8, 14, 23), (15, 20, 20), (8, 14, 17), (15, 20, 14), (8, 14, 11), (3, 8, 8)]:
        platform(left, right, row)
    # Hostile side chambers, entirely above the easy exit route.
    for left, right, row in [(36, 40, 23), (29, 46, 20), (24, 29, 17), (30, 39, 15), (42, 47, 14), (34, 40, 12)]:
        platform(left, right, row)
    # The upper-right shelf is 48 px above its approach, leaving 32 px of
    # clearance underneath and an easy descending step toward the door.
    # Two short alternating steps make the relocated high exit reachable with
    # normal jumps, without changing the existing chambers or enemy patrols.
    platform(47, 48, 23)
    platform(47, 48, 17)
    data = bytearray(b"\x00\x00")
    for (x, y), (ax, ay) in sorted(solid.items()):
        data += struct.pack("<hhhhhh", x, y, 0, ax, ay, 0)
    encoded = base64.b64encode(data).decode()
    tileset = (ROOT / "jail_tileset.tres").read_text().replace("assets/jail_tileset.png", "assets/crimson/tileset.png")
    (ROOT / "crimson_tileset.tres").write_text(tileset)
    ext = [("TileSet", "res://crimson_tileset.tres", "1"), ("PackedScene", "res://player.tscn", "2"), ("Script", "res://scripts/level3.gd", "3"), ("Texture2D", "res://assets/crimson/backdrop.png", "4"), ("Texture2D", "res://assets/crimson/objects.png", "5"), ("Script", "res://scripts/door.gd", "6"), ("Script", "res://scripts/cave_enemy.gd", "7"), ("Script", "res://scripts/flashlight_pickup.gd", "8"), ("Script", "res://scripts/corpse_cache.gd", "9"), ("Texture2D", "res://assets/crimson/flashlight.png", "10"), ("Script", "res://scripts/flashlight_beam.gd", "11"), ("Texture2D", "res://assets/crimson/personal_light.png", "12"), ("Texture2D", "res://assets/crimson/sign.png", "13")]
    lines = ['[gd_scene format=3]\n']
    lines += [f'[ext_resource type="{t}" path="{p}" id="{i}"]' for t, p, i in ext]
    lines += ['\n[sub_resource type="RectangleShape2D" id="door_shape"]\nsize = Vector2(22, 44)', '\n[node name="Level3" type="Node2D"]\nscript = ExtResource("3")', '\n[node name="Backdrop" type="Sprite2D" parent="."]\nz_index = -20\ntexture = ExtResource("4")\ncentered = false', '\n[node name="CaveTint" type="CanvasModulate" parent="."]\ncolor = Color(0, 0, 0, 1)', f'\n[node name="TileMapLayer" type="TileMapLayer" parent="."]\ntile_set = ExtResource("1")\ntile_map_data = PackedByteArray("{encoded}")', '\n[node name="Player" parent="." instance=ExtResource("2")]\nposition = Vector2(256, 404)', '\n[node name="FlashlightBeam" type="Node2D" parent="Player"]\nscript = ExtResource("11")', '\n[node name="Door" type="Area2D" parent="."]\nposition = Vector2(752, 200)\nscript = ExtResource("6")', '\n[node name="Sprite2D" type="Sprite2D" parent="Door"]\ntexture = ExtResource("5")\nhframes = 10\nvframes = 5\nframe = 9\nscale = Vector2(2, 3)', '\n[node name="CollisionShape2D" type="CollisionShape2D" parent="Door"]\nshape = SubResource("door_shape")', '\n[node name="Flashlight" type="Area2D" parent="."]\nposition = Vector2(56, 408)\nscript = ExtResource("8")', '\n[node name="Sprite2D" type="Sprite2D" parent="Flashlight"]\ntexture = ExtResource("10")', '\n[node name="HiddenCache" type="Node2D" parent="."]\nposition = Vector2(88, 128)\nscript = ExtResource("9")']
    lines += ['\n[node name="PersonalLight" type="PointLight2D" parent="Player"]\nposition = Vector2(0, -1)\ntexture = ExtResource("12")\ntexture_scale = 0.42\ncolor = Color(0.95, 0.86, 0.8, 1)\nenergy = 1.0', '\n[node name="Sign" type="Sprite2D" parent="."]\nposition = Vector2(392, 396)\nz_index = -1\ntexture = ExtResource("13")', '\n[node name="Label" type="Label" parent="Sign"]\noffset_left = -12.0\noffset_top = -14.0\noffset_right = 12.0\noffset_bottom = 2.0\ntheme_override_font_sizes/font_size = 8\nhorizontal_alignment = 1\ntext = ""']
    for name, kind, x, y, distance, speed, phase in [("CaveRaider", "goblin", 288, 310, 56, 21, 0), ("UpperRaider", "goblin", 546, 230, 74, 25, 1), ("WildBoar", "boar", 476, 410, 68, 20, 0), ("UpperBoar", "boar", 665, 314, 64, 22, 1), ("Bat1", "bat", 393, 171, 86, 30, 0), ("Bat2", "bat", 677, 272, 70, 28, 2)]:
        lines += [f'\n[node name="{name}" type="CharacterBody2D" parent="."]\nposition = Vector2({x}, {y})\nscript = ExtResource("7")\nkind = "{kind}"\npatrol_distance = {distance}.0\nspeed = {speed}.0\nphase = {phase}.0']
    lines += ['\n[node name="UI" type="CanvasLayer" parent="."]', '\n[node name="Stats" type="Label" parent="UI"]\noffset_left = 24.0\noffset_top = 12.0\noffset_right = 600.0\noffset_bottom = 40.0\ntheme_override_font_sizes/font_size = 12', '\n[node name="Message" type="Label" parent="UI"]\noffset_left = 24.0\noffset_top = 44.0\noffset_right = 780.0\noffset_bottom = 80.0\ntheme_override_font_sizes/font_size = 10', '\n[node name="Health" type="Label" parent="UI"]\noffset_left = 685.0\noffset_top = 12.0\noffset_right = 780.0\noffset_bottom = 40.0\ntheme_override_font_sizes/font_size = 12\ntheme_override_colors/font_color = Color(1, 0.72, 0.65, 1)']
    (ROOT / "level_3.tscn").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    rock_tiles()
    objects()
    enemies()
    backdrop()
    scene()
    print("Crimson Hollow generated: level_3.tscn and assets/crimson")
