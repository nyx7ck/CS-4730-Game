import base64, struct, random, os
W, H, T = 50, 42, 16
DY = 12
solid = {}
TOP, FILL = (0, 0), (0, 1)

def S(x, y, ac): solid[(x, y)] = ac
def platform(x0, x1, y, thick=1):
    for x in range(x0, x1 + 1):
        S(x, y, TOP)
        for j in range(1, thick): S(x, y + j, FILL)

for x in range(W): S(x, 0, FILL)
for y in range(H): S(0, y, FILL); S(W - 1, y, FILL)
platform(1, 48, 27 + DY, 3)                 # T0 floor
platform(6, 9, 24 + DY)                     # tower ledges
platform(10, 19, 21 + DY, 2)                # T1 left
platform(6, 9, 18 + DY)
platform(1, 4, 15 + DY, 2)                  # cage 1 alcove, rightmost two stacked cells removed
platform(6, 9, 12 + DY)
platform(10, 43, 9 + DY, 2)                 # T3 floor
platform(23, 24, 21 + DY)                   # floating ledges over the void
platform(28, 29, 21 + DY)
platform(32, 45, 21 + DY, 2)                # T1 right = guillotine corridor ceiling
platform(47, 48, 24 + DY)                   # right shaft ledges
platform(16, 19, 18)                        # stair up from T3
platform(20, 40, 15)                        # T4
platform(37, 40, 12)                        # stair up from T4
platform(10, 36, 9)                         # T5 (top)

for x in (12, 13):                          # drop hole from T3 down to T1 left
    solid.pop((x, 9 + DY), None); solid.pop((x, 10 + DY), None)

lava = []
spike = [(18, 27 + DY, 2, 1), (26, 27 + DY, 2, 1), (14, 21 + DY, 2, 1), (22, 9 + DY, 2, 1), (36, 9 + DY, 2, 1), (32, 15, 2, 1), (28, 9, 2, 1)]
trap_spike = (23, 15, 4, 1)  # both lower red pairs form one permanent spike pit
for x, y, w, h in lava + spike + [trap_spike]:
    for i in range(w):
        for j in range(h): solid.pop((x + i, y + j), None)
# the ledge corner cells above shouldn't be left floating over pits
def encode(cells):
    d = bytearray(b'\x00\x00')
    for (x, y), (ax, ay) in sorted(cells.items()):
        d += struct.pack('<hhhhhh', x, y, 0, ax, ay, 0)
    return base64.b64encode(bytes(d)).decode()

rnd = random.Random(7)
bg = {(x, y): rnd.choice([(5, 0), (5, 0), (5, 0), (4, 1)]) for x in range(1, W - 1) for y in range(1, H - 1)}
decor = {}
for x in (14, 27, 40):
    for y in (11 + DY, 12 + DY, 13 + DY): decor[(x, y)] = (0, 4)

o = ['[gd_scene format=3]\n']
for t, p, i in [("TileSet", "res://lab_tileset.tres", "1"), ("PackedScene", "res://player.tscn", "2"),
                ("Script", "res://scripts/level2.gd", "3"), ("Script", "res://scripts/hazard.gd", "4"),
                ("Script", "res://scripts/key.gd", "5"), ("Script", "res://scripts/door.gd", "6"),
                ("Texture2D", "res://assets/lab/objects.png", "7"),
                ("Texture2D", "res://assets/lab/backdrop.png", "12"),
                ("Script", "res://scripts/cage.gd", "8"), ("Script", "res://scripts/spring.gd", "10"), ("Script", "res://scripts/sword.gd", "9"), ("Script", "res://scripts/shooter.gd", "11")]:
    o.append(f'[ext_resource type="{t}" path="{p}" id="{i}"]')
o.append('\n[sub_resource type="RectangleShape2D" id="key_shape"]\nsize = Vector2(10, 10)')
o.append('\n[sub_resource type="RectangleShape2D" id="door_shape"]\nsize = Vector2(14, 24)')
o.append('\n[sub_resource type="RectangleShape2D" id="spring_shape"]\nsize = Vector2(12, 10)')
o.append('\n[sub_resource type="RectangleShape2D" id="cage_shape"]\nsize = Vector2(26, 28)')
o.append('\n[sub_resource type="RectangleShape2D" id="sword_shape"]\nsize = Vector2(36, 56)\n')
o.append('[node name="Level2" type="Node2D"]\nscript = ExtResource("3")\ncam_zoom = 1.0\nlimit_rect = Rect2i(0, 0, 800, 672)\n')
o.append('[node name="BackdropColor" type="ColorRect" parent="."]\nz_index = -20\noffset_right = 800.0\noffset_bottom = 672.0\ncolor = Color(0.025, 0.065, 0.1, 1)\n')
o.append(f'[node name="Background" type="TileMapLayer" parent="."]\nvisible = false\nz_index = -10\nmodulate = Color(0.3, 0.5, 0.55, 1)\ntile_map_data = PackedByteArray("{encode(bg)}")\ntile_set = ExtResource("1")\ncollision_enabled = false\n')
o.append('[node name="LabBackdrop" type="Sprite2D" parent="."]\nz_index = -9\ntexture = ExtResource("12")\ncentered = false\n')
o.append(f'[node name="Decor" type="TileMapLayer" parent="."]\nz_index = -5\ntile_map_data = PackedByteArray("{encode(decor)}")\ntile_set = ExtResource("1")\ncollision_enabled = false\n')
o.append(f'[node name="TileMapLayer" type="TileMapLayer" parent="."]\ntile_map_data = PackedByteArray("{encode(solid)}")\ntile_set = ExtResource("1")\n')

n = 0
def hz(kind, x, y, w, h, extra=''):
    global n; n += 1
    o.append(f'[node name="{kind.capitalize()}{n}" type="Area2D" parent="."]\nposition = Vector2({x * T}, {y * T})\nscript = ExtResource("4")\nkind = "{kind}"\nsize_tiles = Vector2i({w}, {h})\n{extra}')
for a in lava: hz("lava", *a)
for a in spike: hz("spike", *a)
# guillotines: hidden in the corridor ceiling, drop to the floor
hz("blade", 34, 21 + DY, 2, 2, 'z_index = -1\nmove_period = 3.0\nmove_y = 64.0\n')
hz("blade", 43, 21 + DY, 2, 2, 'z_index = -1\nmove_period = 3.0\nmove_y = 64.0\nmove_phase = 1.5\n')
o.append(f'[node name="TrapSpikes" type="Area2D" parent="."]\nposition = Vector2({trap_spike[0] * T}, {trap_spike[1] * T})\nscript = ExtResource("4")\nkind = "spike"\nsize_tiles = Vector2i({trap_spike[2]}, {trap_spike[3]})\n')

def key(name, px, py):
    o.append(f'[node name="{name}" type="Area2D" parent="."]\nposition = Vector2({px}, {py})\nscript = ExtResource("5")\n')
    o.append(f'[node name="Sprite2D" type="Sprite2D" parent="{name}"]\ntexture = ExtResource("7")\nhframes = 10\nvframes = 5\nframe = 5\n')
    o.append(f'[node name="CollisionShape2D" type="CollisionShape2D" parent="{name}"]\nshape = SubResource("key_shape")\n')
key("Key1", 4 * T + 8, (14 + DY) * T + 8)
key("Key2", 36 * T + 8, (20 + DY) * T + 8)

def cage(name, px, py, cf, of):
    o.append(f'[node name="{name}" type="Area2D" parent="."]\nposition = Vector2({px}, {py})\nscript = ExtResource("8")\nclosed_frame = {cf}\nopen_frame = {of}\n')
    o.append(f'[node name="Sprite2D" type="Sprite2D" parent="{name}"]\nscale = Vector2(2, 2)\ntexture = ExtResource("7")\nhframes = 10\nvframes = 5\nframe = {cf}\n')
    o.append(f'[node name="CollisionShape2D" type="CollisionShape2D" parent="{name}"]\nshape = SubResource("cage_shape")\n')
cage("Cage1", 2 * T, (15 + DY) * T - 16, 13, 14)
cage("Cage2", 39 * T, (27 + DY) * T - 16, 15, 16)

o.append(f'[node name="Sword" type="Area2D" parent="."]\nz_index = -3\nposition = Vector2({12 * T}, {9 * T})\nscript = ExtResource("9")\n')
o.append('[node name="CollisionShape2D" type="CollisionShape2D" parent="Sword"]\nposition = Vector2(0, -28)\nshape = SubResource("sword_shape")\n')

o.append(f'[node name="Spring1" type="Area2D" parent="."]\nposition = Vector2({45 * T + 8}, {(21 + DY) * T - 8})\nscript = ExtResource("10")\nbounce_speed = 620.0\n')
o.append('[node name="Sprite2D" type="Sprite2D" parent="Spring1"]\ntexture = ExtResource("7")\nhframes = 10\nvframes = 5\nframe = 11\n')
o.append('[node name="CollisionShape2D" type="CollisionShape2D" parent="Spring1"]\nposition = Vector2(0, 3)\nshape = SubResource("spring_shape")\n')
o.append(f'[node name="Door" type="Area2D" parent="."]\n; Purple box in the reference: centered above column 19 of the top platform.\nposition = Vector2({19 * T + 8}, {9 * T - 12})\nscript = ExtResource("6")\n')
o.append('[node name="Sprite2D" type="Sprite2D" parent="Door"]\nscale = Vector2(1.5, 1.5)\ntexture = ExtResource("7")\nhframes = 10\nvframes = 5\nframe = 9\n')
o.append('[node name="CollisionShape2D" type="CollisionShape2D" parent="Door"]\nshape = SubResource("door_shape")\n')
shooters = [  # (x, y, dir, period, phase)
    (8, 33 * T + 8, (1, 0), 3.6, 0.0),
    (49 * T + 8, 38 * T + 8, (-1, 0), 4.0, 1.5),
    (30 * T + 8, 9 * T + 8, (0, 1), 3.2, 0.8),
    (28 * T + 8, 21 * T + 8, (0, -1), 3.4, 2.0),
    (49 * T + 8, 14 * T + 8, (-1, 0), 4.4, 3.0),
]
for i, (sx, sy, d, per, ph) in enumerate(shooters):
    o.append(f'[node name="Shooter{i + 1}" type="Node2D" parent="."]\nz_index = 1\nposition = Vector2({sx}, {sy})\nscript = ExtResource("11")\ndir = Vector2({d[0]}, {d[1]})\nperiod = {per}\nphase = {ph}\n')
o.append(f'[node name="Player" parent="." instance=ExtResource("2")]\nposition = Vector2({3 * T + 8}, {(27 + DY) * T - 13})\n')
o.append('[node name="UI" type="CanvasLayer" parent="."]\n')
o.append('[node name="Stats" type="Label" parent="UI"]\noffset_left = 24.0\noffset_top = 12.0\noffset_right = 600.0\noffset_bottom = 40.0\ntheme_override_font_sizes/font_size = 12\n')
o.append('[node name="Message" type="Label" parent="UI"]\noffset_left = 24.0\noffset_top = 44.0\noffset_right = 700.0\noffset_bottom = 80.0\ntheme_override_font_sizes/font_size = 10\n')
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'level_2.tscn')
open(out, 'w').write("\n".join(o))

hzc = {}
for x, y, w, h in lava:
    for i in range(w): hzc[(x + i, y)] = 'L'
for x, y, w, h in spike + [trap_spike]:
    for i in range(w): hzc[(x + i, y)] = '^'
for y in range(H):
    print(''.join(('#' if (x, y) in solid else hzc.get((x, y), '.')) for x in range(W)))
