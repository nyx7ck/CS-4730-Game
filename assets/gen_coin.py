from PIL import Image
img = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
def c(s): return tuple(int(s[i:i+2], 16) for i in (1, 3, 5)) + (255,)
OUT, G, GL, GD = c("#7a4a0a"), c("#f2b630"), c("#ffe27a"), c("#c98a14")
widths = [8, 6, 2, 6]
for f, w in enumerate(widths):
    ox = f * 16 + 8 - w // 2
    for y in range(3, 13):
        r = 4 if 3 < y < 12 else 3
        inset = 0 if 4 <= y <= 11 else 1
        for x in range(w):
            if inset and (x < 1 or x >= w - 1) and w > 2: continue
            col = OUT if (x == 0 or x == w - 1 or y in (3, 12)) else G
            if col == G and w >= 6:
                if x == 1 or y == 4: col = GL
                if x == w - 2 or y == 11: col = GD
            img.putpixel((ox + x, y), col)
    if w == 8:
        for y in range(6, 10): img.putpixel((ox + 3, y), GD); img.putpixel((ox + 4, y), GD)
import os
img.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "coin.png"))
