extends Node2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")
const PLATFORMER = preload("res://scenes/player/bram_platformer.tscn")
const FIGHTER = preload("res://scenes/player/bram_player.tscn")
const KEY_SCRIPT = preload("res://scripts/key.gd")
const DOOR_SCRIPT = preload("res://scripts/door.gd")
const DUMMY_SCRIPT = preload("res://scenes/playtest/training_dummy.gd")
const OBJECTS = preload("res://assets/objects_spritesheet.png")

enum Lesson { MOVEMENT, HIDDEN_FLOOR, WALL_SWITCH, COMBAT }

const TITLES := ["Move, jump, unlock", "Things might be fake", "Open a wall", "Practice for the Witness"]
const BASICS := [
 "Controller: left stick = move; right stick up = jump.\nKeyboard: A / D = move, W = jump (or arrow keys).",
 "Some hazards and walls hide another way through.\nExplore carefully: appearances can be deceiving.",
 "Interact: right stick down / keyboard E.\nAnywhere you go, it is worth trying E or right stick down.",
 "Attack: right stick left/right / keyboard X.\nSwitch weapons: controller B / keyboard Q.",
]
const HINTS := [
 "Jump onto the step, collect the key, then reach the right-hand door.",
 "Try the spikes on the right. Look for another way through.",
 "Use the brass switch to open the wall, then walk through.",
 "Punch the dummy, then switch to the practice pistol and shoot it.",
]
const NEXT_ROOMS := [
	"res://scenes/tutorial/hidden_floor.tscn",
	"res://scenes/tutorial/wall_switch.tscn",
	"res://scenes/tutorial/combat.tscn",
	LevelTravel.PLATFORMER_LEVELS[0],
]
const SWITCH_STAND := Vector2(256, 276)
const WALL_COLUMN := 30
const DROP_ZONE := Rect2(512, 273, 48, 30)
const STONE := Vector2i(0, 0)
const GOLD := Color("dfb371")

@export var lesson: Lesson = Lesson.MOVEMENT

var _player: CharacterBody2D
var _has_key := false
var _wall_open := false
var _dummy_defeated := false
var _punched := false
var _shot_pistol := false
var _switched_weapon := false
var _completing := false
var _leaving := false

@onready var _terrain: TileMapLayer = $Terrain
@onready var _cover: TileMapLayer = $FloorCover
@onready var _hint: Label = $HUD/Hint

func _ready() -> void:
	get_tree().root.content_scale_size = Vector2i(640, 360)
	$HUD/Progress.text = "Tutorial %d of %d" % [lesson + 1, TITLES.size()]
	$HUD/Title.text = TITLES[lesson]
	$HUD/Basics.text = BASICS[lesson]
	_hint.text = HINTS[lesson]
	if RunMissions.is_level_discovered(1):
		$HUD/Controls.text += "     Esc  Return to sanctuary"
	_fill_tiles(_terrain, Rect2i(3, 7, 34, 1))
	_fill_tiles(_terrain, Rect2i(3, 8, 1, 12))
	_fill_tiles(_terrain, Rect2i(36, 8, 1, 12))
	if lesson != Lesson.HIDDEN_FLOOR:
		_fill_tiles(_terrain, Rect2i(4, 18, 32, 2))
	match lesson:
		Lesson.MOVEMENT:
			_add_platformer(Vector2(92, 276))
			_build_movement()
		Lesson.HIDDEN_FLOOR:
			_add_platformer(Vector2(92, 244))
			_build_hidden_floor()
		Lesson.WALL_SWITCH:
			_add_platformer(Vector2(92, 276))
			_fill_tiles(_terrain, Rect2i(WALL_COLUMN, 8, 1, 10))
		Lesson.COMBAT:
			_build_combat()

func _physics_process(_delta: float) -> void:
	if lesson == Lesson.HIDDEN_FLOOR and DROP_ZONE.has_point(_player.position):
		_leave_to(NEXT_ROOMS[lesson])
	elif lesson == Lesson.WALL_SWITCH and _wall_open and _player.position.x > 510.0:
		_leave_to(NEXT_ROOMS[lesson])

func _unhandled_input(event: InputEvent) -> void:
	if _completing:
		return
	if event.is_action_pressed(&"ui_cancel") and RunMissions.is_level_discovered(1):
		_leave_to(LevelTravel.SANCTUARY)
	elif event.is_action_pressed(&"restart_playtest"):
		_leave_to(scene_file_path)
	elif event.is_action_pressed(&"interact"):
		if lesson == Lesson.WALL_SWITCH and not _wall_open and _player.position.distance_to(SWITCH_STAND) <= 30.0:
			_wall_open = true
			for y in range(15, 18):
				_terrain.erase_cell(Vector2i(WALL_COLUMN, y))
			_hint.text = "The switch opened a passage. Walk through it."
			queue_redraw()

func _leave_to(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file.call_deferred(path)

func _fill_tiles(layer: TileMapLayer, bounds: Rect2i, atlas: Vector2i = STONE) -> void:
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			layer.set_cell(Vector2i(x, y), 0, atlas)

func _add_platformer(at: Vector2) -> void:
	_player = PLATFORMER.instantiate() as CharacterBody2D
	_player.name = "Player"
	_player.position = at
	_player.z_index = 1
	_player.get_node("Camera2D").enabled = false
	add_child(_player)

func _build_movement() -> void:
	_fill_tiles(_terrain, Rect2i(15, 16, 7, 2))
	var key := _area(KEY_SCRIPT, Vector2(286, 243), Vector2(16, 16))
	key.add_child(_prop(5, 1.4))
	key.collected.connect(_take_key)
	add_child(key)
	var door := _area(DOOR_SCRIPT, Vector2(531, 274), Vector2(24, 28))
	door.add_child(_prop(9, 1.7))
	door.entered.connect(_use_door.bind(door))
	add_child(door)

func _take_key(_is_chest_key: bool) -> void:
	GameAudio.play_effect(GameAudio.KEY)
	_has_key = true
	_hint.text = "You have the key. Walk into the door on the right."

func _use_door(_unlocked: bool, door: Area2D) -> void:
	if _has_key:
		door.unlock()
		_leave_to(NEXT_ROOMS[lesson])
	else:
		_hint.text = "Find the key up on the step, then come back here."

func _build_hidden_floor() -> void:
	_fill_tiles(_terrain, Rect2i(4, 16, 28, 1))
	_fill_tiles(_terrain, Rect2i(35, 16, 1, 1))
	_fill_tiles(_terrain, Rect2i(4, 19, 32, 1))
	_fill_tiles(_cover, Rect2i(32, 16, 3, 1))
	for x in [520.0, 536.0, 552.0]:
		var spikes := _prop(0, 1.0)
		spikes.name = "FakeSpike%d" % int(x)
		spikes.position = Vector2(x, 248)
		spikes.z_index = 2
		add_child(spikes)
	var warning := Label.new()
	warning.add_theme_font_size_override("font_size", 10)
	warning.name = "SpikeWarning"
	warning.text = "This is dangerous"
	warning.position = Vector2(468, 188)
	warning.size = Vector2(104, 21)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning.add_theme_color_override("font_color", GOLD)
	add_child(warning)
	warning.set_deferred("size", Vector2(104, 21))

func _build_combat() -> void:
	var bram := FIGHTER.instantiate() as BramPlayer
	bram.name = "Player"
	bram.position = Vector2(106, 288)
	bram.weapon_mode = bram.WEAPONS.Mode.TRAINING
	_player = bram
	add_child(bram)
	bram.weapons.weapon_changed.connect(_record_switch)
	_update_combat_hint()
	var dummy := _area(DUMMY_SCRIPT, Vector2(447, 288), Vector2(30, 40))
	dummy.name = "TrainingDummy"
	dummy.collision_layer = 4
	dummy.collision_mask = 0
	dummy.monitoring = false
	dummy.get_child(0).position.y = -20.0
	dummy.respawns = true
	dummy.weapon_hit.connect(_record_weapon_hit)
	dummy.defeated.connect(_record_defeat)
	add_child(dummy)

func _record_switch(_weapon: int) -> void:
	_switched_weapon = true
	_update_combat_hint()

func _record_weapon_hit(weapon: int) -> void:
	if weapon == 0: _punched = true
	if weapon == 3: _shot_pistol = true
	_update_combat_hint()

func _record_defeat() -> void:
	_dummy_defeated = true
	_update_combat_hint()

func _update_combat_hint() -> void:
	if _completing:
		return
	var weapon_name: String = _player.weapons.NAMES[_player.weapons.selected]
	$HUD/Controls.text = "Weapon: %s    B / Q  Switch    R  Retry" % weapon_name
	if _dummy_defeated and _punched and _shot_pistol and _switched_weapon:
		_completing = true
		_hint.text = "Training complete. Entering Level 1…"
		await get_tree().create_timer(0.6, false).timeout
		_leave_to(NEXT_ROOMS[lesson])
	elif not _punched:
		_hint.text = "Switch back to fists (B / Q) and punch the dummy up close." if _player.weapons.selected == 3 else "Get close and punch the dummy. Right stick left/right / keyboard X."
	elif not _shot_pistol:
		_hint.text = "Step back and shoot: right stick left/right / keyboard X." if _player.weapons.selected == 3 else "B / Q switches to the practice pistol. Step back and shoot the dummy."

func _area(logic: GDScript, at: Vector2, size: Vector2) -> Area2D:
	var area := Area2D.new()
	area.set_script(logic)
	area.position = at
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	area.add_child(collision)
	return area

func _prop(frame: int, magnification: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = OBJECTS
	sprite.hframes = 10
	sprite.vframes = 5
	sprite.frame = frame
	sprite.scale = Vector2.ONE * magnification
	return sprite

func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("191a29"))
	draw_rect(Rect2(48, 112, 544, 208), Color("232436"))
	draw_line(Vector2(48, 110), Vector2(592, 110), Color("685345"))
	for x in [136.0, 320.0, 504.0]:
		var alcove := PackedVector2Array([
			Vector2(x - 45, 300), Vector2(x - 45, 177), Vector2(x - 29, 154),
			Vector2(x, 141), Vector2(x + 29, 154), Vector2(x + 45, 177), Vector2(x + 45, 300),
		])
		draw_colored_polygon(alcove, Color("1d1e30"))
		draw_polyline(alcove, Color("343447"), 3.0)
		draw_circle(Vector2(x, 183), 18.0, Color(0.89, 0.61, 0.31, 0.075))
		draw_rect(Rect2(x - 2, 178, 4, 7), GOLD)
	if lesson == Lesson.HIDDEN_FLOOR:
		var sign := Rect2(468, 188, 104, 21)
		draw_rect(sign, Color("392b31"))
		draw_rect(sign, GOLD, false, 1.0)
		draw_line(Vector2(520, 210), Vector2(536, 233), GOLD, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(530, 232), Vector2(542, 232), Vector2(536, 239)]), GOLD)
	elif lesson == Lesson.WALL_SWITCH:
		var switch_box := Rect2(SWITCH_STAND - Vector2(10, 17), Vector2(20, 27))
		draw_rect(switch_box, Color("59463b"))
		draw_rect(switch_box, GOLD, false, 1.0)
		var pivot := SWITCH_STAND - Vector2(0, 6)
		var lever_end := pivot + Vector2(6.0 if _wall_open else -6.0, -7.0)
		draw_line(pivot, lever_end, GOLD, 3.0)
		draw_circle(lever_end, 3.0, Color("9bc48c") if _wall_open else Color("f4c77c"))
