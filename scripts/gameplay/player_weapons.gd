extends Node2D
## One weapon implementation for the cave and the final arena.
enum Weapon { FISTS, STONE_SWORD, FLASHLIGHT, TRAINING_PISTOL }
enum Mode { ARENA, CAVE, TRAINING }
signal weapon_changed(weapon: int)
const NAMES := ["Fists", "Stone Greatsword", "Flashlight", "Practice Pistol"]
const PROFILES := {
 Weapon.FISTS: {"damage": 1.5, "interval": 0.22, "duration": 0.18, "contact": 0.06, "active": 0.10, "reach": 44.0},
 Weapon.STONE_SWORD: {"damage": 3.0, "interval": 0.90, "duration": 0.60, "contact": 0.24, "active": 0.20, "reach": 82.0},
 Weapon.FLASHLIGHT: {"damage": 1, "interval": 0.45, "duration": 0.16, "contact": 0.0, "active": 0.0, "reach": 372.0},
 Weapon.TRAINING_PISTOL: {"damage": 1, "interval": 0.45, "duration": 0.16, "contact": 0.0, "active": 0.0, "reach": 372.0},
}
const BOLT = preload("res://scripts/gameplay/light_bolt.gd")
const SWORD_LENGTH := 68.0
var mode := Mode.ARENA
var selected := Weapon.FISTS
var attacking := false
var attack_time := 0.0
var cooldown := 0.0
var facing := 1.0
var player: CharacterBody2D
var _hud: CanvasLayer
var _struck: Dictionary = {}
var _label: Label

func _ready() -> void:
	player = get_parent()
	if mode == Mode.CAVE:
		position.y = 12 # Platformer origin is at the centre; fighter origin is at the feet.
		selected = Weapon.FLASHLIGHT
	elif mode == Mode.ARENA:
		selected = int(RunMissions.story.get("weapon", Weapon.FISTS)) as Weapon
		if selected not in available_weapons(): selected = Weapon.FISTS
		_build_hud()

func available_weapons() -> Array[int]:
	if mode == Mode.CAVE:
		return [Weapon.FLASHLIGHT] if RunMissions.has_flag("flashlight") else []
	if mode == Mode.TRAINING: return [Weapon.FISTS, Weapon.TRAINING_PISTOL]
	var weapons: Array[int] = [Weapon.FISTS]
	if mode == Mode.ARENA:
		if RunMissions.has_flag("stone_sword"): weapons.append(Weapon.STONE_SWORD)
		if RunMissions.has_flag("flashlight"): weapons.append(Weapon.FLASHLIGHT)
	return weapons

func cycle_weapon() -> bool:
	if mode == Mode.CAVE or attacking: return false
	var weapons := available_weapons()
	selected = weapons[(weapons.find(selected) + 1) % weapons.size()] as Weapon
	if mode == Mode.ARENA: RunMissions.story.weapon = selected
	weapon_changed.emit(selected)
	queue_redraw()
	return true

func attack_duration() -> float:
	return float(PROFILES[selected].duration)

func attack_interval() -> float:
	return float(PROFILES[selected].interval)

func attack_damage() -> float:
	return float(PROFILES[selected].damage) * (1 if mode == Mode.CAVE else player.strike_damage)

func is_ranged() -> bool:
	return selected == Weapon.FLASHLIGHT or selected == Weapon.TRAINING_PISTOL

func begin_attack() -> bool:
	if attacking or cooldown > 0 or selected not in available_weapons(): return false
	attacking = true
	attack_time = 0
	cooldown = attack_interval()
	_struck.clear()
	facing = -1.0 if player.is_facing_left() else 1.0
	if is_ranged():
		var bolt := Node2D.new()
		bolt.set_script(BOLT)
		bolt.shooter = player
		bolt.direction = facing
		bolt.damage = attack_damage()
		bolt.weapon_id = selected
		bolt.pistol_round = selected == Weapon.TRAINING_PISTOL
		# Start at the hand, then sweep out to the muzzle so nearby walls block it.
		get_parent().get_parent().add_child(bolt)
		bolt.global_position = global_position + Vector2(facing * 7, -18)
		GameAudio.play_effect(GameAudio.ZAP)
	elif selected == Weapon.STONE_SWORD:
		GameAudio.play_effect(GameAudio.SWORD)
	else:
		GameAudio.play_effect(GameAudio.PUNCH)
	queue_redraw()
	return true

func _physics_process(delta: float) -> void:
	if not player.is_physics_processing():
		attacking = false
		if _hud: _hud.hide()
		return
	cooldown = maxf(0, cooldown - delta)
	if not attacking: facing = -1.0 if player.is_facing_left() else 1.0
	if mode == Mode.CAVE and player.is_physics_processing():
		var level := player.get_parent()
		if not level.finished and not level.dying and (Input.is_action_just_pressed("strike") or Input.is_action_just_pressed("strike_stick_left")):
			begin_attack()
	if attacking:
		attack_time += delta
		var contact := float(PROFILES[selected].contact)
		if not is_ranged() and attack_time >= contact and attack_time <= contact + float(PROFILES[selected].active):
			_hit_targets()
		if attack_time >= attack_duration(): attacking = false
	if mode != Mode.CAVE and player.is_physics_processing() and Input.is_action_just_pressed("switch_weapon"):
		cycle_weapon()
	if _hud:
		_hud.hide()
	queue_redraw()

func _hit_targets() -> void:
	var shape := RectangleShape2D.new()
	var reach := float(PROFILES[selected].reach)
	shape.size = Vector2(reach, 86 if selected == Weapon.STONE_SWORD else 36)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0, global_position + Vector2(facing * reach * 0.5, -32 if selected == Weapon.STONE_SWORD else -18))
	query.collision_mask = player.strike_mask
	query.collide_with_bodies = false
	query.collide_with_areas = true
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		var target: Area2D = hit.collider
		if not _struck.has(target) and target.has_method("take_damage"):
			_struck[target] = true
			if target.has_method("receive_weapon_hit"):
				target.receive_weapon_hit(attack_damage(), selected)
			else:
				target.take_damage(attack_damage())

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	_hud.hide()
	add_child(_hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 336)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1d1924dc")
	style.border_color = Color("9f8052")
	style.border_width_bottom = 1
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", style)
	_hud.add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 10)
	_label.add_theme_color_override("font_color", Color("e6cfa0"))
	panel.add_child(_label)

func _draw() -> void:
	if selected not in available_weapons(): return
	if mode == Mode.CAVE: return # The cave already has a carried flashlight and beam.
	var hand := Vector2(facing * 10, -18)
	if selected == Weapon.STONE_SWORD:
		_draw_sword(hand)
	elif selected == Weapon.FLASHLIGHT:
		draw_texture_rect(preload("res://assets/crimson/flashlight.png"), Rect2(hand + Vector2(-5, -5), Vector2(17 * facing, 10)), false)
	elif selected == Weapon.TRAINING_PISTOL:
		_draw_pistol(hand)
	if not attacking: return
	if selected == Weapon.FISTS:
		_draw_punch()
		return
	var contact := float(PROFILES[selected].contact)
	var fade := 1.0 - (attack_time - contact) / maxf(float(PROFILES[selected].active), 0.01)
	if attack_time < contact or fade <= 0: return
	if selected == Weapon.STONE_SWORD:
		# Preserve the original strike arc, enlarged to match the carried greatsword.
		var arc := PackedVector2Array([Vector2(facing * 17, -56), Vector2(facing * 57, -49), Vector2(facing * 76, -21), Vector2(facing * 55, 3), Vector2(facing * 20, 8)])
		draw_polyline(arc, Color(0.87, 0.52, 0.22, fade * 0.85), 5, true)
		draw_polyline(arc, Color(1, 0.92, 0.69, fade), 2, true)

func _draw_punch() -> void:
	# An actual clenched fist: wrist, palm, four curled fingers and folded thumb.
	# It thrusts straight ahead rather than sharing the greatsword's slash shape.
	var time := attack_time / attack_duration() * 0.30
	var extension := smoothstep(0.03, 0.10, time) * (1.0 - smoothstep(0.20, 0.30, time))
	var opacity := 1.0 - smoothstep(0.23, 0.30, time)
	if opacity <= 0: return
	draw_set_transform(Vector2(facing * (4 + 14 * extension), -20), 0, Vector2(facing, 1))
	if time >= 0.10:
		for y in [-7.0, 1.0, 8.0]:
			draw_line(Vector2(-15, y), Vector2(-5, y), Color(0.93, 0.82, 0.64, opacity * 0.6), 1)
	_punch_part(PackedVector2Array([Vector2(-7,-6),Vector2(8,-8),Vector2(12,9),Vector2(-7,7)]), Color("bc8860"), opacity)
	_punch_part(PackedVector2Array([Vector2(3,-8),Vector2(10,-13),Vector2(20,-13),Vector2(27,-8),Vector2(28,7),Vector2(22,13),Vector2(12,13),Vector2(5,8)]), Color("d3a577"), opacity)
	# Four stepped knuckles and finger folds form a readable fist silhouette.
	for i in 4:
		var y := -14.0 + i * 6
		var x := 13.0 if i == 0 else 15.0
		var front := 26.0 if i == 0 or i == 3 else 29.0
		_punch_part(PackedVector2Array([Vector2(x,y),Vector2(front-3,y),Vector2(front,y+2),Vector2(front,y+5),Vector2(front-3,y+7),Vector2(x,y+6)]), Color("e8be91") if i < 2 else Color("d6a477"), opacity)
		draw_line(Vector2(x+3,y+1), Vector2(front-4,y+1), Color(1,0.88,0.68,opacity), 1)
		draw_line(Vector2(front-5,y+4), Vector2(front-3,y+4), Color(0.53,0.33,0.23,opacity), 1)
	# The thumb crosses the curled fingers, as in the reference photograph.
	_punch_part(PackedVector2Array([Vector2(6,-9),Vector2(10,-12),Vector2(15,-10),Vector2(20,-5),Vector2(20,0),Vector2(16,3),Vector2(12,1),Vector2(10,-3)]), Color("efc99d"), opacity)
	draw_line(Vector2(12,-8),Vector2(17,-4),Color(1,0.9,0.74,opacity),2)
	draw_line(Vector2(6,4),Vector2(10,7),Color(0.55,0.35,0.25,opacity),1)
	if time >= 0.10 and time < 0.22:
		var flash := 1.0 - (time-0.10) / 0.12
		# Short straight impact ticks, with no circular or sword-like trail.
		for segment in [Vector4(32,-7,37,-10), Vector4(33,0,40,0), Vector4(32,8,37,11)]:
			draw_line(Vector2(segment.x,segment.y),Vector2(segment.z,segment.w),Color(1,0.96,0.83,flash),2)
	draw_set_transform(Vector2.ZERO)

func _punch_part(points: PackedVector2Array, tint: Color, opacity: float) -> void:
	draw_colored_polygon(points, Color(tint, opacity))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(0.22,0.15,0.13,opacity), 1.5)

func _draw_sword(hand: Vector2) -> void:
	var angle := lerpf(-0.95, 1.55, clampf(attack_time / attack_duration(), 0, 1)) if attacking else -0.4
	var axis := Vector2(sin(angle) * facing, -cos(angle))
	var side := axis.orthogonal()
	var tip := hand + axis * SWORD_LENGTH
	var base := hand + axis * 11
	var edge := PackedVector2Array([base - side * 7, tip - axis * 10 - side * 7, tip, tip - axis * 10 + side * 7, base + side * 7])
	draw_colored_polygon(edge, Color("3c4652"))
	var inner := PackedVector2Array([base - side * 5, tip - axis * 11 - side * 5, tip - axis * 3, tip - axis * 11 + side * 5, base + side * 5])
	draw_colored_polygon(inner, Color("8899a3"))
	draw_line(base + side * 3, tip - axis * 11 + side * 3, Color("bdc9cc"), 2, true)
	draw_line(hand + axis * 9 - side * 12, hand + axis * 9 + side * 12, Color("535c63"), 5, true)
	draw_line(hand - axis * 7, hand + axis * 8, Color("77694f"), 4, true)
	draw_circle(hand - axis * 8, 3, Color("a6afb0"))
	# Chips in the stone distinguish this from a metal blade.
	draw_line(base + axis * 14 - side * 2, base + axis * 25 + side, Color("515d68"), 1)
	draw_line(base + axis * 38 + side * 4, base + axis * 45 + side, Color("515d68"), 1)

func _draw_pistol(hand: Vector2) -> void:
	draw_set_transform(hand, 0, Vector2(facing, 1))
	# A compact dark slide, angled grip and open trigger guard, matching the reference.
	draw_colored_polygon(PackedVector2Array([Vector2(-4,-3),Vector2(8,-3),Vector2(5,12),Vector2(-6,10)]),Color("252b33"))
	draw_rect(Rect2(6,-1,10,8),Color("74818a"),false,2)
	draw_line(Vector2(9,0),Vector2(10,4),Color("424c57"),2)
	draw_rect(Rect2(-5,-9,29,8),Color("252b33"))
	draw_rect(Rect2(-4,-8,27,4),Color("667580"))
	draw_rect(Rect2(-4,-4,27,2),Color("3c4752"))
	draw_rect(Rect2(21,-10,2,2),Color("a9b7bd"))
	draw_rect(Rect2(-3,-10,2,2),Color("a9b7bd"))
	for x in [0,3,6]: draw_line(Vector2(x,-7),Vector2(x-1,-4),Color("a0acb1"),1)
	for y in [3,6,9]: draw_line(Vector2(-3,y),Vector2(3,y+1),Color("48535c"),1)
	if attacking and attack_time < 0.07:
		draw_colored_polygon(PackedVector2Array([Vector2(24,-6),Vector2(32,-10),Vector2(29,-5),Vector2(35,-3),Vector2(24,-2)]),Color("fff1af"))
	draw_set_transform(Vector2.ZERO)
