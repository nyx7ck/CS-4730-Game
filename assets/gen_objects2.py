"""Adds level-2 sprites (cages, prisoners, sword) to objects_spritesheet.png.
Frames (hframes=10): 13 scientist cage closed, 14 scientist cage open,
15 prisoner cage closed, 16 prisoner cage open, 17 giant sword."""
import os
from PIL import Image

T = 16
here = os.path.dirname(os.path.abspath(__file__))
path = os.path.join(here, "objects_spritesheet.png")
img = Image.open(path).convert("RGBA")


def c(s):
    return tuple(int(s[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


OUT = c("#0c0e1c"); STL = c("#8fa0b8"); STH = c("#dfe8f2"); STD = c("#4f5b70")
WOOD = c("#6b4a2f"); WOODD = c("#43301e")
GOLD = c("#f2b630"); GOLDL = c("#ffe27a"); GOLDD = c("#a8761a")
IRON = c("#3a3f4c"); IRONL = c("#6a7284")
SKIN = c("#e8b88a"); COAT = c("#e8eef6"); COATD = c("#9aa7bb"); HAIRW = c("#cfd6e0")
ORG = c("#e07a1a"); ORGD = c("#a8500e"); HAIRD = c("#3a2a1c")
GLASS = c("#35c6e8")


def P(frame, x, y, k):
    col, row = frame % 10, frame // 10
    if 0 <= x < T and 0 <= y < T:
        img.putpixel((col * T + x, row * T + y), k)


def R(frame, x, y, w, h, k):
    for j in range(h):
        for i in range(w):
            P(frame, x + i, y + j, k)


def clear(frame):
    R(frame, 0, 0, T, T, (0, 0, 0, 0))


def person(frame, scientist):
    R(frame, 6, 3, 4, 4, SKIN)
    if scientist:
        R(frame, 5, 2, 6, 2, HAIRW); R(frame, 5, 3, 1, 3, HAIRW); R(frame, 10, 3, 1, 3, HAIRW)
        R(frame, 6, 5, 4, 1, GLASS)
        R(frame, 5, 7, 6, 7, COAT); R(frame, 5, 7, 1, 7, COATD); R(frame, 7, 7, 2, 7, COATD)
        R(frame, 6, 14, 1, 1, IRON); R(frame, 9, 14, 1, 1, IRON)
    else:
        R(frame, 5, 2, 6, 2, HAIRD)
        R(frame, 6, 5, 1, 1, OUT); R(frame, 9, 5, 1, 1, OUT)
        R(frame, 5, 7, 6, 7, ORG); R(frame, 5, 7, 1, 7, ORGD)
        for y in (8, 10, 12):
            R(frame, 5, y, 6, 1, ORGD)
        R(frame, 6, 14, 1, 1, IRON); R(frame, 9, 14, 1, 1, IRON)


def cage(frame, scientist, open_):
    clear(frame)
    person(frame, scientist)
    R(frame, 0, 0, 16, 2, IRON); R(frame, 0, 0, 16, 1, IRONL)
    R(frame, 0, 14, 16, 2, IRON)
    if open_:
        R(frame, 0, 0, 2, 16, IRON); R(frame, 14, 0, 2, 16, IRON)
        R(frame, 1, 0, 1, 16, IRONL)
        for y in range(2, 14, 3):
            R(frame, 14, y, 2, 1, IRONL)
    else:
        for x in (0, 3, 6, 9, 12, 14):
            R(frame, x, 0, 2, 16, IRON); R(frame, x, 0, 1, 16, IRONL)


def sword(frame):
    clear(frame)
    R(frame, 7, 0, 2, 1, STH)
    R(frame, 6, 1, 4, 9, STL)
    R(frame, 7, 1, 1, 9, STH)
    R(frame, 9, 1, 1, 9, STD)
    R(frame, 3, 10, 10, 2, GOLD); R(frame, 3, 10, 10, 1, GOLDL); R(frame, 3, 11, 10, 1, GOLDD)
    R(frame, 7, 12, 2, 3, WOOD); R(frame, 7, 12, 1, 3, WOODD)
    R(frame, 6, 14, 4, 2, GOLD); R(frame, 6, 14, 4, 1, GOLDL)


cage(13, True, False); cage(14, True, True)
cage(15, False, False); cage(16, False, True)
sword(17)
img.save(path)

prev = img.resize((img.width * 4, img.height * 4), Image.NEAREST)
prev.save(os.path.join(here, "objects_preview_4x.png"))
