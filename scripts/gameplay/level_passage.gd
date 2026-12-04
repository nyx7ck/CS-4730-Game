extends Node2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")
const REACH := 29.0
const WOOD := Color("c68b57")
const RIM := Color("897588")
const DARK := Color("1d1826")

enum Appearance { VENT, ROPE, HATCH, CRACK, BREACH, SCENERY }

@export_range(1, 4) var destination := 1
@export_enum("Lava shaft", "Lab chute", "Cave seam", "Service breach") var tunnel := 0
@export var appearance := Appearance.VENT
@export var clue := ""
@export var drop_zone := Rect2()
@export var walk_zone := Rect2()
@export var reveal_in_flashlight := false
@export var visibility_distance := 0.0

@onready var _level: Node2D = get_parent().get_parent()
@onready var _player: CharacterBody2D = _level.get_node("Player")

func _ready() -> void:
	if drop_zone.has_area():
		hide()
		set_process_unhandled_input(false)
	if LevelTravel.arrives_at(_level, name):
		_player.global_position = global_position

func _physics_process(_delta: float) -> void:
	var local_player := to_local(_player.global_position)
	if (drop_zone.has_point(local_player) and _player.velocity.y > 0.0) or (walk_zone.has_point(local_player) and _is_open()):
		_travel.call_deferred()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _in_reach() and (_is_open() or _revealed_by_light()):
		get_viewport().set_input_as_handled()
		_travel.call_deferred()

func _travel() -> void:
	LevelTravel.take_passage(_level, destination, name, tunnel)

func _in_reach() -> bool:
	return _player.global_position.distance_to(global_position) <= REACH

func _is_open() -> bool:
	return RunMissions.is_tunnel_discovered(tunnel)

func _revealed_by_light() -> bool:
	return reveal_in_flashlight and _level.has_flashlight and _level.flashlight_on and not _player.is_facing_left()

func _draw() -> void:
	if visibility_distance > 0.0 and _player.global_position.distance_to(global_position) > visibility_distance:
		return
	if _is_open():
		if appearance == Appearance.SCENERY:
			if _in_reach():
				_draw_sign("E  Return to Level %d" % destination, WOOD, -41.0)
			return
		_draw_entrance()
		var height := -45.0 if appearance == Appearance.ROPE else -32.0
		_draw_sign("E  Level %d" % destination if _in_reach() else "Level %d" % destination, WOOD, height)
	elif _revealed_by_light() and _in_reach():
		_draw_entrance()
		_draw_sign("E  Inspect the seam", WOOD)
	elif not clue.is_empty():
		_draw_sign(clue, Color("ecb266"))

func _draw_entrance() -> void:
	match appearance:
		Appearance.ROPE:
			for x in [-6.0, 6.0]:
				draw_line(Vector2(x, -42), Vector2(x, 12), WOOD, 2)
			for y in range(-36, 13, 7):
				draw_line(Vector2(-6, y), Vector2(6, y), Color("a66840"), 2)
		Appearance.HATCH:
			draw_rect(Rect2(-13, 4, 26, 8), DARK)
			draw_rect(Rect2(-13, 4, 26, 8), RIM, false, 2)
			draw_line(Vector2(-5, 9), Vector2(5, 9), WOOD, 2)
		Appearance.CRACK:
			var seam := PackedVector2Array([Vector2(8, -29), Vector2(2, -21), Vector2(6, -12), Vector2(0, -5), Vector2(4, 12)])
			draw_polyline(seam, DARK, 6)
			draw_polyline(seam, Color("c39570"), 1)
		Appearance.VENT:
			var frame := Rect2(-13, -21, 26, 32)
			draw_rect(frame, DARK)
			draw_rect(frame, RIM, false, 2)
		Appearance.BREACH:
			# Frame the missing wall tiles without covering the opening.
			draw_polyline(PackedVector2Array([Vector2(18, 12), Vector2(14, 7), Vector2(22, 1)]), RIM, 2)
			draw_polyline(PackedVector2Array([Vector2(16, -20), Vector2(22, -14), Vector2(30, -17)]), RIM, 2)

func _draw_sign(text: String, tint: Color, height: float = -32.0) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_rect(Rect2(-width * 0.5 - 4.0, height - 11.0, width + 8.0, 15.0), DARK)
	draw_string(font, Vector2(-width * 0.5, height), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tint)
