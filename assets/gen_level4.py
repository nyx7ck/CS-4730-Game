"""Reproducible pixel art and scene for the indoor carnival chase."""
from pathlib import Path
import base64
import math
import random
import struct
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / 'assets' / 'carnival'
ART.mkdir(exist_ok=True)
INK = '#233650'
TEAL = '#347b83'
COLORS = ['#f16988', '#ffd369', '#64d6cb', '#8b85d7', '#f79a5e']
FONT = '/System/Library/Fonts/Supplemental/Arial Bold.ttf'


def rect(d, x, y, w, h, c):
    d.rectangle((x, y, x+w-1, y+h-1), fill=c)


def line(d, pts, c, w=1):
    d.line(pts, fill=c, width=w)


def text(d, xy, value, size, fill, anchor=None):
    font = ImageFont.truetype(FONT, size)
    d.text(xy, value, font=font, fill=fill, anchor=anchor, stroke_width=0)


def bulbs(d, x1, x2, y, step=12):
    for i, x in enumerate(range(x1, x2, step)):
        c = COLORS[i % len(COLORS)]
        d.ellipse((x-2,y-2,x+2,y+2), fill=INK)
        d.ellipse((x-1,y-1,x+1,y+1), fill=c)
        d.point((x,y-1),fill='#fff4cd')


def bunting(d, a, b, sag=15):
    pts=[]
    for i in range(61):
        t=i/60
        pts.append((int(a[0]+(b[0]-a[0])*t), int(a[1]+(b[1]-a[1])*t+sag*math.sin(t*math.pi))))
    line(d,pts,INK,2)
    for i in range(1,15):
        t=i/15
        x=int(a[0]+(b[0]-a[0])*t); y=int(a[1]+(b[1]-a[1])*t+sag*math.sin(t*math.pi))
        d.polygon([(x-5,y),(x+5,y),(x+1,y+12)],fill=INK)
        d.polygon([(x-4,y),(x+4,y),(x+1,y+10)],fill=COLORS[i%5])


def balloons(d,x,y,n=5):
    for i in range(n):
        bx=x+(i%3-1)*10; by=y-(i//3)*15-(8 if i%2 else 0)
        line(d,[(x,y+50),(bx,by+8)],'#9f9391')
        d.ellipse((bx-7,by-10,bx+7,by+8),fill=INK)
        d.ellipse((bx-6,by-9,bx+6,by+6),fill=COLORS[i%5])
        rect(d,bx-3,by-6,2,4,'#fff0d0')
        d.polygon([(bx,by+7),(bx-2,by+10),(bx+2,by+10)],fill=COLORS[i%5])


def tent(d,x,y,w,h):
    # y is floor; the awning and skirt share a candy stripe rhythm.
    roof=y-h+26; apex=(x+w//2,y-h)
    rect(d,x+5,roof,w-10,h-27,INK)
    for i in range(8):
        a=x+5+i*(w-10)//8; b=x+5+(i+1)*(w-10)//8
        rect(d,a,roof,b-a,h-27,'#e35e72' if i%2==0 else '#fff0ca')
    d.polygon([(x,roof),apex,(x+w,roof)],fill=INK)
    for i in range(8):
        a=x+i*w//8; b=x+(i+1)*w//8
        d.polygon([apex,(a,roof-1),(b,roof-1)],fill='#f16988' if i%2==0 else '#ffeac2')
    for i in range(8):
        a=x+i*w//8
        d.ellipse((a,roof-5,a+w//8,roof+6),fill=INK)
        d.ellipse((a+1,roof-4,a+w//8-1,roof+4),fill='#d34f6e' if i%2==0 else '#ffcd6f')
    d.polygon([(x+w//2-14,y-2),(x+w//2-12,roof+14),(x+w//2,roof+5),(x+w//2+12,roof+14),(x+w//2+14,y-2)],fill='#673c60')
    line(d,[(x+w//2-12,y-3),(x+w//2-8,roof+14),(x+w//2,roof+7)],'#aa5871',2)
    rect(d,x+w//2-1,y-h-13,2,14,INK)
    d.polygon([(x+w//2+1,y-h-12),(x+w//2+17,y-h-8),(x+w//2+1,y-h-3)],fill='#f16988')
    line(d,[(x+4,y-2),(x+w-4,y-2)],'#ffd680',2)


def horse(d,x,y,c):
    # Small carousel horse, facing right.
    line(d,[(x-9,y+5),(x-13,y+17),(x-8,y+17)],INK,3)
    line(d,[(x+7,y+4),(x+12,y+13),(x+16,y+12)],INK,3)
    d.ellipse((x-12,y-5,x+12,y+8),fill=INK)
    d.ellipse((x-11,y-4,x+11,y+6),fill=c)
    d.polygon([(x+5,y),(x+8,y-14),(x+16,y-16),(x+21,y-8),(x+13,y-6),(x+13,y+5)],fill=INK)
    d.polygon([(x+7,y),(x+10,y-13),(x+15,y-14),(x+19,y-9),(x+12,y-7),(x+11,y+3)],fill=c)
    rect(d,x+10,y-19,2,6,c)
    rect(d,x+15,y-12,2,2,INK)
    rect(d,x-5,y-5,10,5,'#a5588b')
    line(d,[(x-12,y-2),(x-18,y+6)],'#e2ad65',3)


def backdrop():
    im=Image.new('RGB',(800,480)); d=ImageDraw.Draw(im)
    # Indoor skylit hall: the pale wall is deliberately quiet behind the runners.
    for y in range(480):
        t=y/480
        color=tuple(round(a+(b-a)*t) for a,b in zip((184,224,218),(238,210,160)))
        line(d,[(0,y),(799,y)],color)
    for x in range(0,800,100):
        rect(d,x+2,82,96,340,'#bfdbcd')
        rect(d,x+5,85,90,333,'#cce1cd')
        line(d,[(x+6,161),(x+94,161)],'#b7cdbd')
        line(d,[(x+6,321),(x+94,321)],'#b7cdbd')
    # Clerestory windows and substantial roof trusses distinguish this from outside.
    rect(d,0,0,800,70,INK)
    for x in range(12,800,64):
        rect(d,x,5,54,52,'#387784')
        rect(d,x+3,8,48,43,'#9cddd9')
        d.polygon([(x+4,9),(x+28,9),(x+4,38)],fill='#dcf4dc')
        rect(d,x+25,8,3,43,'#5da1a2')
        rect(d,x+3,31,48,3,'#5da1a2')
    for x in range(-120,850,160):
        d.polygon([(x,0),(x+160,62),(x+160,71),(x,9)],fill='#2b596d')
        d.polygon([(x+160,0),(x,62),(x,71),(x+160,9)],fill='#427e86')
    rect(d,0,64,800,10,INK); rect(d,0,65,800,3,'#68aaa6')
    for x in (8,786):
        rect(d,x,72,7,376,'#477c81'); rect(d,x+1,73,2,375,'#83b4a7')
        for y in range(88,440,24):
            rect(d,x+3,y,2,2,'#bddac0')
    for x,y in ((88,96),(400,95),(720,102)):
        line(d,[(x,71),(x,y)],INK,2)
        d.polygon([(x-11,y+6),(x-6,y),(x+6,y),(x+11,y+6)],fill=TEAL)
        rect(d,x-8,y+6,16,3,'#fff0bf')
        line(d,[(x-12,y+10),(x+12,y+10)],'#f5e2aa')
    bunting(d,(15,77),(390,82),18); bunting(d,(406,78),(786,76),21)
    # Ferris wheel: warm brass framing, multicolor cabins, stationary indoor ride.
    cx,cy,rr=231,197,102
    for x in (cx-43,cx+43):
        line(d,[(cx,cy),(x,328)],'#547d82',8)
        line(d,[(cx,cy),(x,328)],'#9bc4b1',3)
    for radius in (rr+2,rr,rr-6):
        d.ellipse((cx-radius,cy-radius,cx+radius,cy+radius),outline='#b98265' if radius!=rr else '#ffe2a2',width=2)
    for i in range(16):
        a=i*math.tau/16
        x=round(cx+rr*math.cos(a)); y=round(cy+rr*math.sin(a))
        line(d,[(cx,cy),(x,y)],'#ae8c73')
        line(d,[(cx+2,cy),(x+1,y)],'#f4d7a0')
        if i%2==0:
            line(d,[(x,y),(x,y+9)],'#6d7e7c')
            d.rounded_rectangle((x-8,y+8,x+8,y+20),radius=3,fill=INK)
            rect(d,x-6,y+10,13,8,COLORS[i//2%5]); rect(d,x-4,y+10,9,3,'#e6f2d8')
        d.ellipse((x-1,y-1,x+1,y+1),fill='#fff0bf')
    d.ellipse((cx-12,cy-12,cx+12,cy+12),fill='#a15c70')
    d.ellipse((cx-9,cy-9,cx+9,cy+9),fill='#ffdb83')
    d.ellipse((cx-6,cy-6,cx+6,cy+6),fill='#e77687')
    # Indoor coaster behind the platforms. No sky, stars or fireworks.
    track=[]
    for x in range(370,800):
        y=197-66*math.sin((x-370)/102)-22*math.sin((x-370)/42)
        track.append((x,round(y)))
    for x,y in track[::36]:
        line(d,[(x,y+5),(x,347)],'#89a8a4',3)
        line(d,[(x-1,y+20),(x+30,min(347,y+74))],'#a1baac')
    line(d,[(x,y+6) for x,y in track],'#647a99',5)
    line(d,track,'#ae81b0',4); line(d,[(x,y-2) for x,y in track],'#e1b4c3')
    for x,y in track[::12]:
        line(d,[(x,y-3),(x,y+8)],'#7a6b94')
    # Small empty coaster train.
    for j in range(3):
        x=466+j*16; y=track[x-370][1]-8
        d.rounded_rectangle((x-7,y-4,x+6,y+4),radius=2,fill='#eb7981')
        rect(d,x-5,y-4,9,3,'#ffe3a5'); rect(d,x-4,y-8,2,5,INK)
        d.ellipse((x-5,y+3,x-2,y+6),fill=INK)
        d.ellipse((x+2,y+3,x+5,y+6),fill=INK)
    # Painted attraction sign is physically mounted on the back wall.
    d.rounded_rectangle((340,90,485,121),radius=5,fill='#347b83',outline=INK,width=2)
    text(d,(412,94),'PLAYWORKS',18,'#fff1bb','mt')
    text(d,(412,113),'INDOOR ADVENTURE PARK',5,'#bde4d7','mt')
    # Lower attractions, set behind walkable platforms.
    tent(d,23,447,128,102)
    # Bouncy castle.
    for x in (305,409):
        rect(d,x,339,17,107,INK); rect(d,x+2,341,13,103,'#f3c468')
        rect(d,x+3,344,3,98,'#ffe7a1')
        d.polygon([(x-4,341),(x+8,317),(x+21,341)],fill=INK)
        d.polygon([(x-2,339),(x+8,320),(x+18,339)],fill='#7a97cc' if x==305 else '#ec7894')
    rect(d,322,357,88,89,'#b66aa0'); rect(d,328,364,76,69,'#7b67a7')
    for y in range(364,420,13):
        d.rounded_rectangle((328,y,403,y+10),radius=4,fill='#c885b0')
    d.polygon([(340,445),(354,388),(377,388),(394,445)],fill=INK)
    d.polygon([(344,443),(357,391),(374,391),(389,443)],fill='#64c6d0')
    line(d,[(346,438),(359,394)],'#a4ece2',3)
    rect(d,298,438,132,9,'#528eb2'); rect(d,302,439,124,3,'#78c8cf')
    # Carousel canopy and horses on a broad middle deck.
    x,y=565,398
    rect(d,x-58,y-6,117,6,INK); rect(d,x-55,y-8,111,5,'#dba668')
    rect(d,x-4,y-100,8,92,'#4f8394'); rect(d,x-2,y-98,3,88,'#a6d6cc')
    for bx in (x-39,x+35):
        line(d,[(bx,y-74),(bx,y-10)],'#c49457',3)
        line(d,[(bx-1,y-73),(bx-1,y-11)],'#ffe3a2')
        horse(d,bx-4,y-28,'#edca91')
    d.polygon([(x-69,y-76),(x,y-113),(x+69,y-76)],fill=INK)
    for i in range(8):
        a=x-66+i*132//8; b=x-66+(i+1)*132//8
        d.polygon([(x,y-110),(a,y-77),(b,y-77)],fill=COLORS[i%5])
    rect(d,x-68,y-77,136,11,INK); rect(d,x-65,y-76,130,7,'#c98a99')
    bulbs(d,x-59,x+63,y-72,15)
    # Popcorn cart.
    x,y=216,447
    for bx in (x-19,x+19):
        d.ellipse((bx-7,y-12,bx+7,y+2),fill=INK)
        d.ellipse((bx-4,y-9,bx+4,y-1),outline='#b7d6ce',width=2)
    rect(d,x-28,y-37,57,24,INK); rect(d,x-26,y-35,53,20,'#e66e78')
    rect(d,x-21,y-32,43,14,'#ffc86e')
    text(d,(x,y-31),'POPCORN',7,'#91475c','mt')
    for bx in (x-24,x+24):
        rect(d,bx,y-72,2,35,INK)
    rect(d,x-28,y-77,57,11,INK)
    for i in range(8):
        rect(d,x-26+i*7,y-75,7,8,'#f5cf77' if i%2 else '#e97480')
    rect(d,x+5,y-51,15,14,'#f6e7b4')
    rng=random.Random(44)
    for _ in range(24):
        bx=x+rng.randrange(5,20); by=y-rng.randrange(47,56)
        d.ellipse((bx,by,bx+2,by+2),fill=rng.choice(['#fff1c9','#edc97f','#fff9da']))
    # Right ticket booth under the route to the finish.
    tent(d,660,447,110,100)
    balloons(d,157,343); balloons(d,635,353); balloons(d,752,143)
    # Railings run only behind solid decks. They never add collisions.
    for a,b,y in PLATFORMS:
        if y==448: continue
        for x in range(a+5,b,12):
            rect(d,x,y-17,2,17,'#a57b75')
            rect(d,x+1,y-16,1,15,'#e3b18b')
        rect(d,a,y-20,b-a,4,INK); rect(d,a+1,y-19,b-a-2,2,'#bc8a77')
        for x in (a+2,b-5):
            rect(d,x,y-24,4,24,INK)
            d.ellipse((x-1,y-27,x+4,y-22),fill='#dbad83')
    # Warm support columns keep floating routes legible as indoor catwalks.
    for x,y,end in ((46,208,347),(250,208,352),(450,304,448),(645,352,448),(773,208,347)):
        rect(d,x,y+16,5,end-y-16,'#779a93')
        rect(d,x+1,y+16,1,end-y-16,'#bdd3b3')
        line(d,[(x,y+18),(x-19,y+37)],'#638c8b',3)
    # Floor plinth, with colored panels rather than dungeon stone.
    rect(d,0,464,800,16,INK)
    for x in range(0,800,32):
        rect(d,x+2,466,28,12,'#417d85')
        rect(d,x+4,467,24,1,'#7ab8ad')
        rect(d,x+5,469,3,6,COLORS[(x//32)%5])
    # Little paper tickets and confetti are not collectibles.
    for x,y in ((174,444),(280,446),(500,445),(613,444),(72,397)):
        rect(d,x,y,4,2,'#f8e3b1')
    im.save(ART/'backdrop.png')


PLATFORMS = [(0,800,448),(16,128,400),(160,288,352),(320,448,304),
             (480,608,256),(640,784,208),(32,256,208),(288,448,208),
             (352,448,256),(512,752,400),(464,656,352)]


def tiles():
    im=Image.new('RGBA',(160,96));d=ImageDraw.Draw(im)
    for row in range(6):
        for col in range(10):
            x=col*16;y=row*16
            rect(d,x,y,16,16,INK)
            rect(d,x,y+1,16,3,'#f7d79c')
            rect(d,x,y+4,16,3,'#bd8d6e')
            rect(d,x,y+7,16,8,'#476e79')
            rect(d,x+1,y+8,14,1,'#7ba09c')
            rect(d,x+2,y+10,12,3,'#304c62')
            rect(d,x,y+14,16,1,'#294357')
            rect(d,x+4,y+10,7,2,COLORS[col%5])
            rect(d,x+1,y+5,1,1,'#fde6b8');rect(d,x+13,y+5,1,1,'#694e55')
    im.save(ART/'tileset.png')


def warhound():
    sheet=Image.new('RGBA',(48*8,32))
    for f in range(8):
        im=Image.new('RGBA',(48,32));d=ImageDraw.Draw(im)
        bob=(0,0,-1,-1,0,0,-1,-1)[f]
        def p(points,c): d.polygon([(x,y+bob) for x,y in points],fill=c)
        # Fluffy curled tail, muscular silhouette, plated dark back.
        p([(12,17),(6,16),(2,11),(2,5),(5,3),(7,5),(5,9),(8,12),(14,12)],INK)
        p([(11,15),(6,14),(4,10),(4,5),(6,5),(6,8),(8,11),(14,13)],'#c8d9d5')
        p([(9,14),(16,10),(30,11),(36,16),(33,24),(13,24),(8,21)],INK)
        p([(11,15),(17,12),(29,13),(33,17),(30,21),(14,22),(10,20)],'#536b7d')
        p([(14,18),(25,18),(31,16),(31,22),(25,25),(14,23)],'#e2e6cf')
        # Four animated legs. Every runner uses the same frame sequence.
        phases=[math.sin(f*math.tau/8),math.sin(f*math.tau/8+math.pi)]
        for x,s,far in ((14,phases[1],True),(29,phases[0],True),(12,phases[0],False),(27,phases[1],False)):
            toe=round(x+s*7); foot=29 if s<.2 else 26
            p([(x-2,20),(x+3,20),(x+2,24),(toe+3,foot-1),(toe+4,foot+1),(toe-2,foot+1),(x-2,25)],INK)
            p([(x-1,21),(x+1,21),(x+1,24),(toe+2,foot),(toe-1,foot),(x-1,25)],'#83949b' if far else '#f0e8d0')
        p([(26,17),(27,8),(30,3),(34,7),(38,2),(40,10),(42,13),(46,14),(46,18),(41,20),(34,20),(30,23)],INK)
        p([(29,13),(29,8),(31,5),(34,10),(38,5),(38,12),(41,15),(44,15),(44,18),(39,18),(35,20),(31,19)],'#83949b')
        p([(30,14),(34,14),(36,16),(44,16),(43,19),(38,20),(34,19),(31,21)],'#f3e8cc')
        p([(31,8),(31,6),(33,10)],'#dc9b96');p([(37,9),(38,6),(38,11)],'#dc9b96')
        # Sunglasses + metal armor + red neck scarf are the defining silhouette.
        rect(d,32,11+bob,10,3,INK);rect(d,33,11+bob,3,2,'#101c31');rect(d,38,11+bob,3,2,'#101c31')
        rect(d,33,11+bob,2,1,'#9fddd9');rect(d,39,11+bob,1,1,'#9fddd9')
        rect(d,44,14+bob,3,2,INK)
        p([(28,18),(33,20),(36,19),(34,24),(29,23),(24,26),(27,21)],'#9d3759')
        p([(29,19),(33,21),(32,23),(28,22),(26,24)],'#f17479')
        p([(14,13),(19,10),(27,11),(29,16),(21,17),(15,16)],INK)
        p([(16,13),(20,11),(26,12),(27,15),(21,15),(17,15)],'#7e9aab')
        line(d,[(18,12+bob),(23,12+bob)],'#c5e2d9')
        for x in (17,25):rect(d,x,14+bob,1,1,'#e6bf79')
        sheet.paste(im,(f*48,0))
    sheet.save(ART/'warhound.png')


def props():
    im=Image.new('RGBA',(48,64));d=ImageDraw.Draw(im)
    rect(d,0,0,48,64,INK);rect(d,2,2,44,60,'#b07188')
    rect(d,4,4,40,12,'#306f73');text(d,(24,4),'EXIT',10,'#def4b6','mt')
    rect(d,8,19,32,45,'#202c4b');rect(d,11,22,26,42,'#4a395f')
    rect(d,13,24,22,40,'#bd617c');rect(d,15,26,18,38,'#70425f')
    rect(d,29,43,2,4,'#ffe3a2');rect(d,10,62,29,2,'#f0c983')
    for x in (4,42):
        for y in range(20,62,8):
            d.ellipse((x-1,y-1,x+1,y+1),fill=COLORS[(y//8)%5])
    im.save(ART/'exit.png')


def scene():
    data=bytearray(b'\0\0');solid={}
    for a,b,y in PLATFORMS:
        for x in range(a//16,b//16):solid[(x,y//16)]=(x%5,0)
    # Invisible end walls use scene collision shapes, keeping the art open and bright.
    for (x,y),(ax,ay) in sorted(solid.items()):data+=struct.pack('<hhhhhh',x,y,0,ax,ay,0)
    tres=(ROOT/'jail_tileset.tres').read_text().replace('res://assets/jail_tileset.png','res://assets/carnival/tileset.png')
    # Chase catwalks can be jumped through from below. Both the cav man and the
    # much higher jumping dogs can move between decks without hitting a ceiling.
    tres='\n'.join(row + ('\n' + row.split('/points')[0] + '/one_way = true\n' + row.split('/points')[0] + '/one_way_margin = 1.0' if '/polygon_0/points' in row else '') for row in tres.split('\n'))
    (ROOT/'carnival_tileset.tres').write_text(tres)
    s='''[gd_scene load_steps=12 format=3]

[ext_resource type="Script" path="res://scripts/level4.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/carnival/backdrop.png" id="2"]
[ext_resource type="TileSet" path="res://carnival_tileset.tres" id="3"]
[ext_resource type="PackedScene" path="res://player.tscn" id="4"]
[ext_resource type="Script" path="res://scripts/warhound.gd" id="5"]
[ext_resource type="Texture2D" path="res://assets/carnival/warhound.png" id="6"]
[ext_resource type="Texture2D" path="res://assets/carnival/exit.png" id="7"]
[ext_resource type="Script" path="res://scripts/carnival_hazard.gd" id="8"]

[sub_resource type="RectangleShape2D" id="DogShape"]
size = Vector2(28, 20)

[sub_resource type="RectangleShape2D" id="WallShape"]
size = Vector2(16, 600)

[sub_resource type="RectangleShape2D" id="ExitShape"]
size = Vector2(26, 45)

[node name="Level4" type="Node2D"]
script = ExtResource("1")

[node name="Backdrop" type="Sprite2D" parent="."]
z_index = -10
texture = ExtResource("2")
centered = false

[node name="Terrain" type="TileMapLayer" parent="."]
tile_map_data = PackedByteArray("%s")
tile_set = ExtResource("3")

[node name="Walls" type="StaticBody2D" parent="."]
[node name="Left" type="CollisionShape2D" parent="Walls"]
position = Vector2(-8, 180)
shape = SubResource("WallShape")
[node name="Right" type="CollisionShape2D" parent="Walls"]
position = Vector2(808, 180)
shape = SubResource("WallShape")

[node name="Player" parent="." instance=ExtResource("4")]
z_index = 3
position = Vector2(68, 436)

[node name="Exit" type="Area2D" parent="."]
position = Vector2(746, 176)
collision_layer = 0
collision_mask = 1
[node name="Sprite2D" type="Sprite2D" parent="Exit"]
texture = ExtResource("7")
[node name="CollisionShape2D" type="CollisionShape2D" parent="Exit"]
position = Vector2(0, 9)
shape = SubResource("ExitShape")
''' % base64.b64encode(data).decode()
    for i,(x,y,route) in enumerate(((190,194,0),(551,338,1),(382,290,2),(705,434,3))):
        s+=f'''
[node name="Runner{i+1}" type="CharacterBody2D" parent="."]
z_index = 2
position = Vector2({x}, {y})
collision_layer = 2
collision_mask = 1
script = ExtResource("5")
route_offset = {route}
[node name="Sprite2D" type="Sprite2D" parent="Runner{i+1}"]
position = Vector2(0, -4)
texture = ExtResource("6")
hframes = 8
[node name="CollisionShape2D" type="CollisionShape2D" parent="Runner{i+1}"]
position = Vector2(0, 2)
shape = SubResource("DogShape")
'''
    for name,x,width,kind in [('SpikeLane',288,32,'spike'),('LavaLane',448,48,'lava')]:
        s+=f'''
[node name="{name}" type="Area2D" parent="."]
position = Vector2({x}, 434)
collision_layer = 4
collision_mask = 1
script = ExtResource("8")
kind = "{kind}"
width = {width}.0
'''
    s+='''
[node name="UI" type="CanvasLayer" parent="."]
[node name="Stats" type="Label" parent="UI"]
offset_left = 24.0
offset_top = 12.0
theme_override_colors/font_shadow_color = Color(0.08, 0.15, 0.23, 1)
theme_override_constants/shadow_offset_x = 1
theme_override_constants/shadow_offset_y = 1
theme_override_font_sizes/font_size = 12
text = "Coins: 0    Keys: 0"
[node name="Message" type="Label" parent="UI"]
offset_left = 24.0
offset_top = 43.0
theme_override_colors/font_shadow_color = Color(0.08, 0.15, 0.23, 1)
theme_override_constants/shadow_offset_x = 1
theme_override_constants/shadow_offset_y = 1
theme_override_font_sizes/font_size = 10
text = "Find the real warhound.  E = catch  |  R = restart"
'''
    (ROOT/'level_4.tscn').write_text(s)


if __name__=='__main__':
    backdrop();tiles();warhound();props();scene()
    print('Generated indoor carnival art and level_4.tscn')
