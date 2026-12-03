from PIL import Image
W, H, N = 16, 24, 8
img = Image.new("RGBA", (W * N, H), (0, 0, 0, 0))
def c(s): return tuple(int(s[i:i+2], 16) for i in (1, 3, 5)) + (255,)
NAVY, NAVYL, ORG, ORGL = c("#232d5b"), c("#3a4a8c"), c("#e57200"), c("#ff9a3c")
SKIN, BLK, WHT, EYE, OUT = c("#f0c8a0"), c("#15131a"), c("#eef0f5"), c("#3a6fd0"), c("#0c0e1c")

def frame(i, bob=0, front=0, back=0, arm=0, lift=0, jump=False):
    ox = i * W
    def r(x, y, w, h, col):
        for j in range(h):
            for k in range(w):
                px, py = x + k, y + j
                if 0 <= px < W and 0 <= py < H: img.putpixel((ox + px, py), col)
    b = bob
    # back leg + boot
    r(5 + back, 17 + b, 3, 4 - lift - b, NAVY); r(4 + back, 21 - lift, 5, 3 + lift - lift, BLK) if not jump else r(3, 20, 5, 3, BLK)
    # front leg + boot
    r(8 + front, 17 + b, 3, 4 - b, NAVY); r(8 + front, 21, 6, 3, BLK) if not jump else r(9, 19, 6, 3, BLK)
    # torso
    r(4, 10 + b, 8, 7, NAVY); r(4, 10 + b, 8, 1, NAVYL); r(4, 15 + b, 8, 2, ORG); r(4, 15 + b, 8, 1, ORGL)
    r(7, 11 + b, 2, 1, WHT); r(6, 12 + b, 1, 1, ORG); r(9, 12 + b, 1, 1, ORG); r(7, 13 + b, 2, 1, ORG)
    # arm
    r(6 + arm, 11 + b, 3, 4, NAVY); r(6 + arm, 14 + b, 3, 2, WHT)
    # head
    r(5, 5 + b, 7, 5, SKIN); r(4, 5 + b, 2, 3, BLK); r(10, 6 + b, 2, 2, WHT); r(10, 6 + b, 1, 2, EYE)
    r(9, 8 + b, 3, 3, BLK); r(10, 8 + b, 1, 1, SKIN)
    # hat
    r(5, 2 + b, 6, 3, NAVY); r(5, 4 + b, 6, 1, ORG); r(2, 4 + b, 12, 1, ORG); r(3, 5 + b, 3, 1, ORGL) if False else None
    r(11, 0 + b, 3, 3, ORGL); r(12, 1 + b, 2, 2, ORG)

frame(0); frame(1, bob=1)
frame(2, front=1, back=-1, arm=-1); frame(3, front=0, back=0, arm=0, bob=1)
frame(4, front=-1, back=1, arm=1); frame(5, front=0, back=0, arm=0, bob=1)
frame(6, jump=True, arm=-1)
frame(7, bob=0, arm=1, front=1)
img.save("cavman_spritesheet.png")
img.resize((W*N*6, H*6), Image.NEAREST).save("cavman_preview_6x.png")
for y in range(H):
    print("".join("#" if img.getpixel((x, y))[3] else "." for x in range(W)))
