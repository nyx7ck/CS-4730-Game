import random
from PIL import Image

T = 16
COLS, ROWS = 10, 6
img = Image.new("RGBA", (COLS * T, ROWS * T), (0, 0, 0, 0))

def h(s): return tuple(int(s[i:i+2], 16) for i in (1, 3, 5)) + (255,)
OUT = h("#0e1118"); D2 = h("#1b212c"); D1 = h("#2a3240"); M = h("#3b4556")
L1 = h("#4f5b70"); L2 = h("#6c7a90"); HI = h("#98a6ba")
IRON = h("#232831"); IRONL = h("#5d6573"); RUST = h("#7a4a32"); RUSTL = h("#a86a43")
MOSS = h("#3f6b45"); MOSSL = h("#5f9460"); WATER = h("#3d6f9a"); WATERL = h("#6aa6cf")
FIRE = h("#f2a33a"); FIREL = h("#ffe07a"); BONE = h("#d8d3c0"); WOOD = h("#6b4a2f"); WOODL = h("#9a6d44")
LIGHT = h("#dfe8f2")

class Tile:
    def __init__(self, col, row):
        self.ox, self.oy = col * T, row * T
    def p(self, x, y, c):
        if 0 <= x < T and 0 <= y < T: img.putpixel((self.ox + x, self.oy + y), c)
    def rect(self, x, y, w, h_, c):
        for j in range(h_):
            for i in range(w): self.p(x + i, y + j, c)
    def fill(self, c): self.rect(0, 0, T, T, c)
    def noise(self, seed, cols, n=18):
        r = random.Random(seed)
        for _ in range(n): self.p(r.randrange(T), r.randrange(T), r.choice(cols))

def border(t, c=OUT):
    for i in range(T):
        t.p(i, 0, c); t.p(i, T-1, c); t.p(0, i, c); t.p(T-1, i, c)
    for x, y in ((0,0),(T-1,0),(0,T-1),(T-1,T-1)): t.p(x, y, (0,0,0,0))

def brick(t, seed, base=D1, hi=M, mortar=D2):
    t.fill(mortar)
    for row in range(4):
        y = row * 4
        off = 0 if row % 2 == 0 else 4
        for bx in range(-8, T, 8):
            x = bx + off
            for j in range(3):
                for i in range(7): t.p(x + i, y + j, base)
            for i in range(7): t.p(x + i, y, hi)
    t.noise(seed, [M, D2, L1], 14)

def concrete(t, seed, base=M):
    t.fill(base); t.noise(seed, [D1, L1, D1, L2], 40)

def crack(t, pts):
    for x, y in pts: t.p(x, y, OUT)

def top_cap(t):
    t.rect(0, 0, T, 3, L2); t.rect(0, 0, T, 1, HI); t.rect(0, 3, T, 1, D2)
    t.noise(7, [L1, HI], 6)

def bars(t, x0, x1, y0, y1, gap=3):
    for x in range(x0, x1, gap):
        for y in range(y0, y1):
            t.p(x, y, IRON); t.p(x + 1, y, IRONL) if x + 1 < x1 else None

def chain_h(t, y, x0=0, x1=T):
    for i, x in enumerate(range(x0, x1, 3)):
        if i % 2 == 0:
            t.rect(x, y, 4, 3, OUT); t.rect(x + 1, y + 1, 2, 1, HI)
        else:
            t.rect(x, y + 1, 4, 1, OUT)

def chain_v(t, x, y0=0, y1=T):
    for i, y in enumerate(range(y0, y1, 3)):
        if i % 2 == 0:
            t.rect(x, y, 2, 3, IRONL); t.rect(x + 1, y, 1, 3, IRON)
        else:
            t.rect(x, y, 1, 3, IRON); t.rect(x + 1, y + 1, 1, 1, IRONL)

def ring(t, cx, cy, r=3, c=IRONL):
    for dx in range(-r, r + 1):
        for dy in range(-r, r + 1):
            d = dx*dx + dy*dy
            if r*r - r <= d <= r*r + r: t.p(cx + dx, cy + dy, c)

# ---- Row 0: wall / ground tops ----
t = Tile(0, 0); concrete(t, 1, L1); top_cap(t); t.rect(0, 4, T, 4, D1); t.noise(2, [M, D2], 10); border(t)
t = Tile(1, 0); brick(t, 3); border(t)
t = Tile(2, 0); concrete(t, 4, D1); t.rect(0, 0, T, 2, M); border(t)
t = Tile(3, 0); brick(t, 5, D1, M); t.rect(0, 0, T, 2, L1); border(t)
t = Tile(4, 0); brick(t, 6)
for x in range(2, 14, 2): t.p(x, 0, MOSS); t.p(x, 1, MOSSL) if x % 4 == 0 else None
t.rect(1, 2, 3, 1, MOSS); t.rect(9, 2, 4, 1, MOSS); border(t)
t = Tile(5, 0); brick(t, 7, D2, D1, OUT); border(t)
t = Tile(6, 0); concrete(t, 8, M); bars(t, 3, 14, 2, 14, 3); t.rect(2, 1, 12, 1, IRONL); t.rect(2, 14, 12, 1, IRON); border(t)
t = Tile(7, 0); concrete(t, 9, D1); t.rect(3, 3, 10, 10, LIGHT); bars(t, 4, 12, 3, 13, 3); t.rect(2, 2, 12, 1, IRONL); t.rect(2, 13, 12, 1, IRON); t.rect(2, 3, 1, 10, D2); t.rect(13, 3, 1, 10, D2); border(t)
t = Tile(8, 0); t.fill((0,0,0,0)); t.rect(0, 0, T, 2, IRONL); t.rect(0, T-2, T, 2, IRON); bars(t, 1, T, 2, T-2, 4); border(t, (0,0,0,0)); 
t = Tile(9, 0); t.fill((0,0,0,0)); bars(t, 2, T, 0, T, 4)

# ---- Row 1: wall fills ----
t = Tile(0, 1); concrete(t, 11, L1); t.rect(0, 0, T, 1, L2); border(t)
t = Tile(1, 1); brick(t, 12); crack(t, [(8,2),(8,3),(7,4),(7,5),(6,6),(6,7),(7,8),(8,9),(8,10)]); border(t)
t = Tile(2, 1); concrete(t, 13, D1); crack(t, [(3,3),(4,4),(5,4),(6,5),(7,6),(8,6),(9,7)]); border(t)
t = Tile(3, 1); concrete(t, 14, M); t.rect(0, 0, T, 1, D2); t.rect(0, 8, T, 1, D2); t.rect(8, 0, 1, 8, D2); t.rect(4, 8, 1, 8, D2); t.rect(12, 8, 1, 8, D2); border(t)
t = Tile(4, 1); brick(t, 15, D2, D1, OUT); crack(t, [(4,5),(5,5),(5,6),(6,7),(6,8)]); border(t)
t = Tile(5, 1); concrete(t, 16, D2); t.rect(0, 12, T, 4, WATER); t.rect(0, 12, T, 1, WATERL); border(t)
t = Tile(6, 1); concrete(t, 17, M); t.rect(5, 2, 6, 11, D2); t.rect(5, 2, 6, 1, IRONL); t.rect(6, 4, 4, 8, OUT); border(t)
t = Tile(7, 1); concrete(t, 18, D1); t.rect(2, 2, 12, 12, D2); bars(t, 3, 13, 2, 14, 3); t.rect(2, 7, 12, 1, IRONL); border(t)
t = Tile(8, 1); t.fill((0,0,0,0)); t.rect(0, 0, T, 5, D2); t.rect(0, 0, T, 1, M); t.noise(19, [D1, OUT], 8)
t = Tile(9, 1); t.fill((0,0,0,0)); t.rect(0, 0, T, 2, D2)

# ---- Row 2: ground tiles with chains (restrict PC) ----
def ground(col, row, seed):
    t = Tile(col, row); concrete(t, seed, M); top_cap(t); t.rect(0, 4, T, 3, D1); t.noise(seed + 1, [M, D2], 8); return t
t = ground(0, 2, 21); border(t)                                   # plain jail ground
t = ground(1, 2, 22); chain_h(t, 1); border(t)                   # chain along top
t = ground(2, 2, 23); chain_h(t, 1, 0, 9); ring(t, 11, 2, 2); border(t)   # chain ending in ring
t = ground(3, 2, 24); ring(t, 4, 2, 2); chain_h(t, 1, 7, T); border(t)
t = ground(4, 2, 25); ring(t, 8, 2, 2); t.rect(7, 1, 2, 2, IRON); border(t)   # floor shackle ring
t = ground(5, 2, 26); chain_h(t, 1, 0, 7)                                      # ball and chain
for dx in range(-3, 4):
    for dy in range(-3, 4):
        if dx*dx + dy*dy <= 9: t.p(11 + dx, 1 + dy + 2 if False else 3 + dy, IRON if dx*dx+dy*dy>2 else IRONL)
t.p(10, 2, HI); border(t)
t = ground(6, 2, 27); t.rect(3, 0, 10, 2, WATER); t.rect(4, 0, 4, 1, WATERL); border(t)   # puddle
t = ground(7, 2, 28); t.rect(2, 1, 4, 2, BONE); t.p(2, 0, BONE); t.p(5, 0, BONE); t.rect(9, 1, 5, 1, BONE); border(t)  # bones
t = ground(8, 2, 29)
for x in range(0, T, 4): t.rect(x, 0, 2, 3, RUST); t.p(x, 0, RUSTL)
border(t)                                                       # rusty spikes-ish floor
t = Tile(9, 2); concrete(t, 30, L1); t.rect(0, 0, T, 2, HI); t.rect(0, T-2, T, 2, D2); border(t)  # one-way platform / slab

# ---- Row 3: lock / crate blocks ----
t = Tile(0, 3); t.fill(WOOD); t.rect(0, 0, T, 2, WOODL); t.rect(0, 7, T, 2, D1); t.rect(2, 0, 2, T, WOODL); t.rect(12, 0, 2, T, WOODL); border(t)
t = Tile(1, 3); t.fill(WOOD); t.rect(0, 0, T, 2, WOODL); t.rect(0, T-2, T, 2, D1); t.rect(0, 0, 2, T, WOODL); t.rect(T-2, 0, 2, T, D1)
for i in range(T): t.p(i, i, D1); t.p(T-1-i, i, D1)
border(t)
t = Tile(2, 3); concrete(t, 31, D1); t.rect(5, 7, 6, 6, FIRE); t.rect(5, 7, 6, 1, FIREL); t.rect(6, 3, 4, 1, IRONL); t.rect(6, 4, 1, 3, IRONL); t.rect(9, 4, 1, 3, IRONL); t.rect(7, 9, 2, 2, OUT); border(t)  # padlock block
t = Tile(3, 3); concrete(t, 32, D1); ring(t, 6, 8, 3, FIRE); t.rect(8, 8, 6, 2, FIRE); t.rect(11, 10, 1, 2, FIRE); t.rect(13, 10, 1, 2, FIRE); border(t)   # key block
t = Tile(4, 3); concrete(t, 33, M); t.rect(4, 6, 8, 6, IRON); t.rect(4, 6, 8, 1, IRONL); t.rect(7, 3, 2, 3, FIRE); t.rect(7, 3, 2, 1, FIREL); border(t)  # lever switch
t = Tile(5, 3); t.fill(IRON); t.rect(0, 0, T, 1, IRONL); t.rect(0, T-1, T, 1, OUT)
for x in (3, 12): t.rect(x, 3, 2, 2, IRONL); t.rect(x, 11, 2, 2, IRONL)
t.rect(0, 7, T, 2, D2); border(t)                                  # iron plate
t = Tile(6, 3); t.fill(IRON); bars(t, 2, 14, 1, 15, 4); border(t)
t = Tile(7, 3); t.fill(D2); t.rect(2, 2, 12, 12, IRON); t.rect(4, 4, 8, 8, D1); ring(t, 8, 8, 2, FIRE); border(t)   # vault door
t = Tile(8, 3); t.fill(WOOD); t.rect(0, 0, T, 2, WOODL); t.rect(0, 5, T, 1, D1); t.rect(0, 10, T, 1, D1); t.rect(3, 0, 1, T, D1); t.rect(12, 0, 1, T, D1); border(t)
t = Tile(9, 3); concrete(t, 34, D2); t.rect(0, 0, T, 2, OUT); border(t)

# ---- Row 4: hanging / wall props (transparent bg) ----
t = Tile(0, 4); chain_v(t, 7, 0, T)
t = Tile(1, 4); chain_v(t, 7, 0, 9); ring(t, 8, 12, 3)
t = Tile(2, 4); t.rect(4, 0, 8, 3, IRON); t.rect(4, 0, 8, 1, IRONL); chain_v(t, 3, 3, 9); chain_v(t, 11, 3, 9); ring(t, 3, 11, 2); ring(t, 12, 11, 2)  # wall shackles
t = Tile(3, 4); t.rect(7, 4, 2, 10, WOOD); t.rect(6, 3, 4, 3, IRON); t.rect(7, 0, 2, 4, FIRE); t.rect(7, 0, 2, 2, FIREL); t.rect(6, 12, 4, 2, WOODL)   # torch
t = Tile(4, 4); t.rect(4, 3, 8, 8, BONE); t.rect(5, 11, 6, 3, BONE); t.rect(5, 6, 2, 2, OUT); t.rect(9, 6, 2, 2, OUT); t.rect(7, 9, 2, 2, D1); t.rect(5, 12, 1, 2, OUT); t.rect(7, 12, 1, 2, OUT); t.rect(9, 12, 1, 2, OUT)  # skull
t = Tile(5, 4); t.rect(3, 6, 10, 8, IRONL); t.rect(3, 6, 10, 1, HI); t.rect(4, 14, 8, 1, IRON); t.rect(2, 4, 12, 2, IRON); t.rect(4, 8, 8, 3, WATER)  # bucket
t = Tile(6, 4); t.rect(1, 9, 14, 3, WOOD); t.rect(1, 9, 14, 1, WOODL); t.rect(1, 12, 2, 3, D1); t.rect(13, 12, 2, 3, D1); t.rect(2, 7, 5, 2, L2); t.rect(7, 8, 8, 1, M)  # cot
t = Tile(7, 4); t.rect(7, 0, 2, 3, IRON); t.rect(5, 3, 6, 8, IRONL); t.rect(6, 4, 4, 6, FIREL); t.rect(7, 5, 2, 4, FIRE); t.rect(5, 11, 6, 2, IRON)  # lantern
t = Tile(8, 4); t.rect(3, 11, 10, 3, L1); t.rect(4, 9, 8, 2, M); t.rect(2, 13, 12, 2, D1)  # rubble
t = Tile(9, 4)
for x in range(0, T, 3): t.p(x + 1, 0, D1); t.p(x + 1, 1, M)
t.rect(2, 2, 1, 4, D1); t.rect(11, 1, 1, 6, D1); t.p(2, 6, WATERL); t.p(11, 7, WATERL)   # cobweb/drips

# ---- Row 5: dark backdrop strip + light shaft ----
for c in range(COLS):
    t = Tile(c, 5); t.fill(D2 if c % 2 == 0 else OUT); t.noise(40 + c, [D1, D2, OUT], 14)
    if c in (3, 4):
        for y in range(T):
            for x in range(T):
                if (x + y // 2 + (c-3) * 16) % 16 < 6: t.p(x, y, h("#3c4a5f"))

img.save("jail_tileset.png")
img.resize((COLS*T*4, ROWS*T*4), Image.NEAREST).save("jail_tileset_preview_4x.png")
print(img.size)
