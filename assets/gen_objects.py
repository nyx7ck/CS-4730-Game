import math, random
from PIL import Image
T = 16
COLS, ROWS = 10, 5
img = Image.new("RGBA", (COLS*T, ROWS*T), (0,0,0,0))
def c(s): return tuple(int(s[i:i+2],16) for i in (1,3,5)) + (255,)
OUT=c("#0c0e1c"); STL=c("#8fa0b8"); STH=c("#dfe8f2"); STD=c("#4f5b70")
WOOD=c("#6b4a2f"); WOODL=c("#9a6d44"); WOODD=c("#43301e")
GOLD=c("#f2b630"); GOLDL=c("#ffe27a"); GOLDD=c("#a8761a")
GEM=c("#35c6e8"); GEML=c("#b8f4ff"); GEMD=c("#1c7fa8")
RED=c("#d63a2a"); LAV=c("#ff7a1a"); LAVL=c("#ffd23a"); LAVD=c("#a82a10")
WAT=c("#3d7fc0"); WATL=c("#7ec0f0"); WATD=c("#2a5a96")
POI=c("#7ac24a"); POIL=c("#b8e87a"); POID=c("#4a8a30")
IRON=c("#3a3f4c"); IRONL=c("#6a7284")

def P(col,row,x,y,k):
    if 0<=x<T and 0<=y<T and k: img.putpixel((col*T+x,row*T+y),k)
def R(col,row,x,y,w,h,k):
    for j in range(h):
        for i in range(w): P(col,row,x+i,y+j,k)

# row 0
def spike(col, d):
    tmp = Image.new("RGBA",(T,T),(0,0,0,0))
    def p(x,y,k): tmp.putpixel((x,y),k)
    R(col,0,0,0,0,0,None)
    for s in range(4):                       # four spikes pointing up, base at bottom
        bx = s*4
        for y in range(5,16):
            half = (y-5)*2//10 + 0   # widens downward
            w = 1 + (y-5)//4
            for x in range(bx+2-(w-1)//1//1 if False else bx+1, bx+3+ (1 if w>2 else 0)):
                p(x,y,STL)
        for y in range(5,16): p(bx+1,y,STH); 
        p(bx+1,4,STH) if False else None
    for x in range(T): p(x,15,STD); p(x,14,STD)
    for s in range(4):
        p(s*4+2,4,STH); p(s*4+1,5,STH)
    if d=="down": tmp = tmp.transpose(Image.FLIP_TOP_BOTTOM)
    if d=="left": tmp = tmp.transpose(Image.ROTATE_90)
    if d=="right": tmp = tmp.transpose(Image.ROTATE_270)
    img.paste(tmp,(col*T,0))
for i,d in enumerate(["up","down","left","right"]): spike(i,d)

# sign (board is blank; text added in-game)
col=4
R(col,0,7,10,2,6,WOODD); R(col,0,7,10,1,6,WOOD)
R(col,0,1,2,14,9,WOODD); R(col,0,2,3,12,7,WOODL); R(col,0,2,3,12,1,c("#c08a58")); R(col,0,2,9,12,1,WOOD)
for x in (3,12): P(col,0,x,4,GOLDD)
for y in (5,7): R(col,0,4,y,8,1,WOODD)

# key
col=5
for dx in range(5):
    for dy in range(5):
        d=(dx-2)**2+(dy-2)**2
        if 2<=d<=5: P(col,0,2+dx,2+dy,GOLD)
R(col,0,3,3,1,1,GOLDL)
R(col,0,6,4,8,2,GOLD); R(col,0,6,4,8,1,GOLDL); R(col,0,11,6,2,3,GOLD); R(col,0,13,6,1,2,GOLD); R(col,0,8,6,1,2,GOLDD)
R(col,0,4,7,1,1,OUT) if False else None

# diamond
col=6
shape=[(5,3,6),(3,5,10),(2,6,12),(2,7,12),(3,8,10),(4,9,8),(5,10,6),(6,11,4),(7,12,2)]
rows=[(5,3,6),(4,4,8),(2,5,12),(2,6,12),(3,7,10),(4,8,8),(5,9,6),(6,10,4),(7,11,2)]
for x,y,w in rows: R(col,0,x,y,w,1,GEM)
R(col,0,5,3,6,1,GEML); R(col,0,3,5,4,1,GEML); R(col,0,5,4,1,1,GEML)
for x,y,w in rows[4:]: R(col,0,x+w//2,y,w-w//2,1,GEMD)
R(col,0,8,5,6,2,GEMD)

# chest closed / open
def chest(col,open_):
    R(col,0,1,6,14,9,WOODD); R(col,0,2,7,12,7,WOOD)
    R(col,0,2,7,12,1,WOODL); R(col,0,1,10,14,1,GOLDD); R(col,0,1,6,1,9,GOLD); R(col,0,14,6,1,9,GOLD)
    if not open_:
        R(col,0,2,3,12,4,WOODD); R(col,0,3,3,10,3,WOOD); R(col,0,3,3,10,1,WOODL); R(col,0,2,3,1,4,GOLD); R(col,0,13,3,1,4,GOLD)
        R(col,0,7,8,2,3,GOLD); R(col,0,7,8,2,1,GOLDL); P(col,0,8,9,OUT)
    else:
        R(col,0,1,6,14,2,OUT); R(col,0,2,0,12,4,WOODD); R(col,0,3,1,10,2,WOOD)
        R(col,0,4,5,8,2,GOLDL); R(col,0,5,4,2,1,GEML); R(col,0,9,4,2,1,GEM)
chest(7,False); chest(8,True)

# door closed (col 9, row 0) / open (col 0, row 1)
def door(col,row,open_):
    R(col,row,2,0,12,16,STD); R(col,row,3,1,10,15,OUT)
    if not open_:
        R(col,row,3,1,10,15,WOOD)
        for x in (5,8,11): R(col,row,x,1,1,15,WOODD)
        R(col,row,3,1,10,1,WOODL); R(col,row,3,8,10,1,IRON)
        R(col,row,10,9,2,2,GOLD); P(col,row,10,9,GOLDL)
    else:
        R(col,row,3,1,10,15,c("#14172a")); R(col,row,3,1,3,15,WOODD); R(col,row,3,1,2,15,WOOD)
        R(col,row,6,6,6,10,c("#222a4a"))
door(9,0,False); door(0,1,True)

# spring: compressed (1,1) / extended (2,1)
def spring(col,ext):
    h = 10 if ext else 5
    R(col,1,2,14,12,2,IRON); R(col,1,2,14,12,1,IRONL)
    top=14-h
    for i,y in enumerate(range(top+1,14,2)):
        R(col,1,4,y,8,1,STL if i%2==0 else STD)
    R(col,1,2,top-2 if ext else top-1,12,2,RED); R(col,1,2,top-2 if ext else top-1,12,1,c("#ff7a6a"))
spring(1,False); spring(2,True)

# liquids: rows 2-4, 4 frames surface (cols 0-3), 4 frames body (cols 4-7)
def liquid(row, base, light, dark, bright=None, alpha=255):
    rnd = random.Random(row)
    for f in range(4):
        for x in range(T):
            wave = int(round(1.2*math.sin((x+f*4)*math.pi/8)))
            top = 3+wave
            for y in range(top,T):
                k = base
                if y==top: k = light
                elif y==top+1: k = (light if (x+f)%4==0 else base)
                P(f,row,x,y,k[:3]+(alpha,))
        rnd2=random.Random(row*10+f)
        for _ in range(4): 
            x,y=rnd2.randrange(T),rnd2.randrange(7,T); P(f,row,x,y,dark[:3]+(alpha,))
    for f in range(4):
        R(4+f,row,0,0,T,T,base[:3]+(alpha,))
        rnd2=random.Random(row*100+f)
        for _ in range(8):
            x,y=rnd2.randrange(T),rnd2.randrange(T); P(4+f,row,x,y,dark[:3]+(alpha,))
        for _ in range(3):
            x,y=rnd2.randrange(T),rnd2.randrange(T); P(4+f,row,x,y,light[:3]+(alpha,))
liquid(2,LAV,LAVL,LAVD)
liquid(3,WAT,WATL,WATD,alpha=200)
liquid(4,POI,POIL,POID,alpha=150)

img.save("objects_spritesheet.png")
img.resize((COLS*T*4,ROWS*T*4),Image.NEAREST).save("objects_preview_4x.png")
