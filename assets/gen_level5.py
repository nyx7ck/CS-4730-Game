"""Build the Lion King's playable hall around the generated source art.

The original imagegen PNGs remain intact; Godot scales them at render time.
"""
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parent.parent
ART=ROOT/'assets'/'sanctum'
ART.mkdir(exist_ok=True)
INK='#271e32'
FONT='/System/Library/Fonts/Supplemental/Arial Bold.ttf'


def rect(d,x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),fill=c)


def assets():
    im=Image.new('RGBA',(32,40)); d=ImageDraw.Draw(im)
    # Blade points upward from the hilt; stone chips and facets read at game size.
    d.polygon([(12,31),(12,10),(16,1),(20,10),(20,31)],fill=INK)
    d.polygon([(13,29),(13,11),(16,4),(19,11),(19,29)],fill='#8c9694')
    d.polygon([(13,27),(14,10),(16,5),(16,29)],fill='#d4d7bb')
    d.polygon([(17,10),(19,13),(18,18),(19,20),(17,28)],fill='#616e79')
    d.line([(15,15),(17,17),(15,20)],fill='#57606a')
    d.point((14,12),fill='#faf0cc')
    rect(d,9,28,14,3,INK);rect(d,10,28,12,1,'#c1a171')
    rect(d,14,31,4,7,INK);rect(d,15,31,2,6,'#8d6658')
    for y in (32,34,36):rect(d,15,y,2,1,'#c59568')
    rect(d,13,37,6,2,INK);rect(d,14,37,4,1,'#c1a171')
    im.save(ART/'stone_sword.png')

    im=Image.new('RGBA',(64,16));d=ImageDraw.Draw(im)
    rect(d,0,0,64,16,INK)
    rect(d,0,0,64,2,'#c3a17a');rect(d,0,2,64,3,'#82644f')
    rect(d,0,5,64,8,'#564553');rect(d,1,6,62,1,'#9e7e6c')
    rect(d,0,13,64,2,'#a4875f')
    for x in range(0,64,16):
        rect(d,x+1,7,14,5,'#725450')
        d.line([(x+3,10),(x+5,8),(x+8,10),(x+11,8),(x+13,10)],fill='#b59769')
        rect(d,x+7,9,2,2,'#dcc391')
    d.line((0,15,63,15),fill='#3a2c3b')
    im.save(ART/'step.png')

    for i,color in enumerate(('#7790b8','#68cfc6','#e66d8a','#dba7ed')):
        im=Image.new('RGBA',(48,72));d=ImageDraw.Draw(im)
        d.polygon([(3,71),(3,19),(7,10),(14,4),(24,0),(34,4),(41,10),(45,19),(45,71)],fill=INK)
        d.polygon([(5,70),(5,20),(9,12),(16,6),(24,3),(32,6),(39,12),(43,20),(43,70)],fill='#bc9362')
        d.polygon([(8,70),(8,21),(12,14),(24,7),(36,14),(40,21),(40,70)],fill='#3b2839')
        d.polygon([(10,69),(10,22),(14,16),(24,10),(34,16),(38,22),(38,69)],fill='#61414d')
        for x in range(12,37,6):
            rect(d,x,23,1,45,'#302538');rect(d,x+1,24,1,43,'#906752')
        for y in (29,54,65):
            rect(d,10,y,28,2,'#2e2533');rect(d,11,y,26,1,'#ba935f')
        # The numeral is also the destination; no guessing based on colors.
        d.ellipse((17,34,31,48),fill=INK,outline=color)
        d.text((24,34),str(i+1),font=ImageFont.truetype(FONT,11),fill='#ffedb7',anchor='mt')
        rect(d,32,47,2,4,'#e8c783')
        rect(d,3,69,42,3,'#e2bd82')
        for x in (6,41):
            for y in (22,35,48,61):
                d.point((x,y),fill='#ffe5a7')
        im.save(ART/f'gate_{i+1}.png')


def scene():
    hall=Image.open(ART/'hall.png')
    sx,sy=800/hall.width,480/hall.height
    s='''[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/level5.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/sanctum/hall.png" id="2"]
[ext_resource type="PackedScene" path="res://player.tscn" id="3"]
[ext_resource type="Script" path="res://scripts/lion_king.gd" id="4"]
[ext_resource type="Texture2D" path="res://assets/sanctum/lion_king.png" id="5"]
[ext_resource type="Script" path="res://scripts/stone_sword.gd" id="6"]
[ext_resource type="Texture2D" path="res://assets/sanctum/stone_sword.png" id="7"]
[ext_resource type="Texture2D" path="res://assets/sanctum/step.png" id="8"]
'''
    for i in range(4):
        s+=f'[ext_resource type="Texture2D" path="res://assets/sanctum/gate_{i+1}.png" id="gate{i+1}"]\n'
    s+='''
[sub_resource type="RectangleShape2D" id="FloorShape"]
size = Vector2(800, 64)
[sub_resource type="RectangleShape2D" id="WallShape"]
size = Vector2(16, 560)
[sub_resource type="RectangleShape2D" id="TerraceShape"]
size = Vector2(160, 16)
[sub_resource type="RectangleShape2D" id="StepShape"]
size = Vector2(64, 16)

[sub_resource type="StyleBoxFlat" id="BarBack"]
bg_color = Color(0.10,0.06,0.11,0.94)
border_width_left = 1
border_width_top = 1
border_width_right = 1
border_width_bottom = 1
border_color = Color(0.65,0.48,0.28,1)
[sub_resource type="StyleBoxFlat" id="BarFill"]
bg_color = Color(0.68,0.14,0.22,1)
border_width_top = 1
border_color = Color(0.97,0.51,0.36,1)
[sub_resource type="StyleBoxFlat" id="HudBack"]
bg_color = Color(0.08,0.04,0.10,0.78)

[node name="Level5" type="Node2D"]
script = ExtResource("1")
invincible = true

[node name="Hall" type="Sprite2D" parent="."]
z_index = -20
texture = ExtResource("2")
centered = false
'''
    s+=f'scale = Vector2({sx}, {sy})\n'
    s+='''
[node name="Terrain" type="StaticBody2D" parent="."]
[node name="Floor" type="CollisionShape2D" parent="Terrain"]
position = Vector2(400,448)
shape = SubResource("FloorShape")
[node name="LeftWall" type="CollisionShape2D" parent="Terrain"]
position = Vector2(-8,200)
shape = SubResource("WallShape")
[node name="RightWall" type="CollisionShape2D" parent="Terrain"]
position = Vector2(808,200)
shape = SubResource("WallShape")
[node name="LeftTerrace" type="CollisionShape2D" parent="Terrain"]
position = Vector2(80,168)
shape = SubResource("TerraceShape")
one_way_collision = true
one_way_collision_margin = 1.0
[node name="RightTerrace" type="CollisionShape2D" parent="Terrain"]
position = Vector2(720,168)
shape = SubResource("TerraceShape")
one_way_collision = true
one_way_collision_margin = 1.0

[node name="Steps" type="Node2D" parent="."]
'''
    for side in (0,1):
        for i,y in enumerate((368,320,272,224,176)):
            x=112 if i%2==0 else 48
            if side: x=800-x
            name=f'Step{side}_{i}'
            s+=f'''
[node name="{name}" type="StaticBody2D" parent="Steps"]
position = Vector2({x},{y+8})
[node name="Sprite2D" type="Sprite2D" parent="Steps/{name}"]
texture = ExtResource("8")
[node name="CollisionShape2D" type="CollisionShape2D" parent="Steps/{name}"]
shape = SubResource("StepShape")
one_way_collision = true
one_way_collision_margin = 1.0
'''
    s+='''
[node name="Portals" type="Node2D" parent="."]
'''
    for i,(x,y) in enumerate(((72,160),(728,160),(72,416),(728,416))):
        s+=f'''
[node name="Gate{i+1}" type="Node2D" parent="Portals"]
position = Vector2({x},{y})
[node name="Door" type="Sprite2D" parent="Portals/Gate{i+1}"]
position = Vector2(0,-36)
texture = ExtResource("gate{i+1}")
[node name="Label" type="Label" parent="Portals/Gate{i+1}"]
offset_left = -27.0
offset_top = -84.0
offset_right = 27.0
theme_override_colors/font_color = Color(1,0.88,0.62,1)
theme_override_colors/font_shadow_color = Color(0.08,0.04,0.1,1)
theme_override_constants/shadow_offset_x = 1
theme_override_constants/shadow_offset_y = 1
theme_override_font_sizes/font_size = 8
text = "LEVEL {i+1}"
horizontal_alignment = 1
'''
    s+='''
[node name="LionKing" type="Node2D" parent="."]
z_index = 2
position = Vector2(484,416)
script = ExtResource("4")
[node name="Sprite2D" type="Sprite2D" parent="LionKing"]
texture = ExtResource("5")

[node name="Player" parent="." instance=ExtResource("3")]
z_index = 3
position = Vector2(320,404)
[node name="StoneSword" type="Node2D" parent="Player"]
script = ExtResource("6")
[node name="Blade" type="Sprite2D" parent="Player/StoneSword"]
texture = ExtResource("7")
offset = Vector2(0,-16)
scale = Vector2(0.75,0.75)

[node name="UI" type="CanvasLayer" parent="."]
[node name="TopBack" type="Panel" parent="UI"]
offset_left = 12.0
offset_top = 8.0
offset_right = 788.0
offset_bottom = 62.0
theme_override_styles/panel = SubResource("HudBack")
[node name="Stats" type="Label" parent="UI"]
offset_left = 24.0
offset_top = 12.0
theme_override_font_sizes/font_size = 12
text = "Coins: 0    Keys: 0"
[node name="GodMode" type="Label" parent="UI"]
offset_left = 592.0
offset_top = 14.0
theme_override_colors/font_color = Color(1,0.88,0.55,1)
theme_override_font_sizes/font_size = 11
text = "HP: INF  |  INVINCIBLE"
[node name="Message" type="Label" parent="UI"]
offset_left = 24.0
offset_top = 43.0
theme_override_font_sizes/font_size = 10
text = "X = stone sword  |  E = corner portals  |  R = restart"
[node name="Attack" type="Label" parent="UI"]
offset_left = 280.0
offset_top = 421.0
offset_right = 520.0
theme_override_colors/font_color = Color(1,0.88,0.6,1)
theme_override_colors/font_shadow_color = Color(0.1,0.04,0.08,1)
theme_override_constants/shadow_offset_x = 1
theme_override_constants/shadow_offset_y = 1
theme_override_font_sizes/font_size = 8
horizontal_alignment = 1
text = "THE HALLOWED WARD"
[node name="BossPanel" type="Panel" parent="UI"]
offset_left = 166.0
offset_top = 438.0
offset_right = 634.0
offset_bottom = 476.0
theme_override_styles/panel = SubResource("HudBack")
[node name="BossTitle" type="Label" parent="UI"]
offset_left = 180.0
offset_top = 439.0
offset_right = 620.0
theme_override_colors/font_color = Color(1,0.9,0.68,1)
theme_override_font_sizes/font_size = 11
horizontal_alignment = 1
text = "THE LION KING"
[node name="BossHealth" type="ProgressBar" parent="UI"]
offset_left = 180.0
offset_top = 458.0
offset_right = 620.0
offset_bottom = 469.0
theme_override_styles/background = SubResource("BarBack")
theme_override_styles/fill = SubResource("BarFill")
max_value = 600.0
value = 600.0
show_percentage = false
'''
    (ROOT/'level_5.tscn').write_text(s)


if __name__=='__main__':
    assets();scene();print('Generated level_5.tscn and local stone/portal assets')
