extends Node2D

const HEALTH_FILLED := Color("e6ac68")
const HEALTH_EMPTY := Color("373340")

@onready var _player: BramPlayer = $BramPlayer
@onready var _embers: Area2D = $Embers
@onready var _health: HBoxContainer = $HUD/Health
@onready var _hint: Label = $HUD/Hint


func _ready() -> void:
	var maximum := _player.max_health
	var separation := _health.get_theme_constant(&"separation")
	var pip_width := (112.0 - separation * (maximum - 1)) / maximum
	for _point in maximum:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(minf(20.0, pip_width), 10)
		_health.add_child(pip)
	_player.health_changed.connect(_update_health)
	_player.died.connect(_show_retry)
	_update_health(_player.health, _player.max_health)


func _physics_process(_delta: float) -> void:
	if _embers.overlaps_body(_player):
		_player.take_damage(1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_playtest"):
		get_tree().reload_current_scene()


func _update_health(current: int, maximum: int) -> void:
	for index in maximum:
		var pip: ColorRect = _health.get_child(index)
		pip.color = HEALTH_FILLED if index < current else HEALTH_EMPTY


func _show_retry() -> void:
	_hint.text = "Bram fell. Press R to try again."


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("141825"))
	draw_rect(Rect2(16, 69, 608, 247), Color("212936"))
	draw_rect(Rect2(16, 69, 608, 2), Color("4a4e55"))
	for center_x in [117.0, 320.0, 523.0]:
		_draw_arch(center_x)
	_draw_stones(_collision_rect($LeftWall/CollisionShape2D), 16, 20)
	_draw_stones(_collision_rect($RightWall/CollisionShape2D), 16, 20)
	_draw_stones(_collision_rect($Floor/CollisionShape2D), 32, 16)
	_draw_stones(_collision_rect($LowerPlatform/CollisionShape2D), 16, 12)
	_draw_stones(_collision_rect($UpperPlatform/CollisionShape2D), 16, 12)
	draw_rect(Rect2(16, 328, 608, 32), Color("191e2b"))
	draw_rect(Rect2(16, 328, 608, 1), Color("505663"))
	_draw_embers(_collision_rect($Embers/CollisionShape2D))


func _collision_rect(collision: CollisionShape2D) -> Rect2:
	var box: RectangleShape2D = collision.shape
	var center := to_local(collision.global_position)
	return Rect2(center - box.size * 0.5, box.size)


func _draw_arch(center_x: float) -> void:
	var arch := PackedVector2Array([
		Vector2(center_x - 47, 308), Vector2(center_x - 47, 151),
		Vector2(center_x - 32, 128), Vector2(center_x, 113),
		Vector2(center_x + 32, 128), Vector2(center_x + 47, 151),
		Vector2(center_x + 47, 308), Vector2(center_x - 47, 308),
	])
	draw_colored_polygon(arch, Color("1a202d"))
	draw_polyline(arch, Color("313846"), 5.0)
	draw_circle(Vector2(center_x, 183), 36, Color(0.80, 0.51, 0.22, 0.035))
	draw_circle(Vector2(center_x, 183), 22, Color(0.80, 0.51, 0.22, 0.08))
	draw_rect(Rect2(center_x - 5, 179, 10, 9), Color("765844"))
	draw_rect(Rect2(center_x - 2, 175, 4, 10), Color("e4b675"))


func _draw_stones(bounds: Rect2, brick_width: int, row_height: int) -> void:
	draw_rect(bounds, Color("242733"))
	for y in range(int(bounds.position.y), int(bounds.end.y), row_height):
		for x in range(int(bounds.position.x), int(bounds.end.x), brick_width):
			var width := minf(brick_width, bounds.end.x - x)
			var height := minf(row_height, bounds.end.y - y)
			var stone := Rect2(x + 1, y + 1, width - 2, height - 2)
			var shade := 0.9 + 0.05 * posmod(x + y, 5)
			draw_rect(stone, Color("424956").darkened(1.0 - minf(shade, 1.0)))
			draw_rect(Rect2(stone.position, Vector2(stone.size.x, 2)), Color("606774"))


func _draw_embers(bounds: Rect2) -> void:
	draw_rect(Rect2(bounds.position - Vector2(3, 1), bounds.size + Vector2(6, 3)), Color("6b393b"))
	for x in range(int(bounds.position.x), int(bounds.end.x), 8):
		var spike := PackedVector2Array([
			Vector2(x, bounds.end.y), Vector2(x + 4, bounds.position.y),
			Vector2(x + 8, bounds.end.y),
		])
		draw_colored_polygon(spike, Color("e77b4c"))
		draw_rect(Rect2(x + 3, bounds.position.y + 4, 2, 3), Color("ffd987"))
