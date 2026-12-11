extends Area2D

signal defeated
signal weapon_hit(weapon: int)

const MAX_HEALTH := 3
@export var respawns := true

var _health: float = MAX_HEALTH
var _flash_left: float = 0.0
var _rebuild_left: float = 0.0


func receive_weapon_hit(amount: float, weapon: int) -> void:
	if _health <= 0: return
	take_damage(amount)
	weapon_hit.emit(weapon)

func take_damage(amount: float) -> void:
	if _health == 0:
		return
	_health = maxf(0.0, _health - amount)
	_flash_left = 0.14
	if _health == 0:
		if respawns:
			_rebuild_left = 0.85
		defeated.emit()
	queue_redraw()


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			queue_redraw()
	if _rebuild_left > 0.0:
		_rebuild_left -= delta
		if _rebuild_left <= 0.0:
			_health = MAX_HEALTH
			queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-17, -4, 34, 4), Color("322831"))
	if _health == 0:
		draw_rect(Rect2(-13, -7, 26, 4), Color("8c5140"))
		draw_rect(Rect2(-6, -11, 14, 4), Color("bd8550"))
		return
	draw_rect(Rect2(-3, -31, 6, 28), Color("765240"))
	draw_rect(Rect2(-15, -28, 30, 6), Color("765240"))
	draw_rect(Rect2(-7, -41, 14, 12), Color("c39a63"))
	draw_rect(Rect2(-11, -30, 22, 17), Color("795356"))
	draw_rect(Rect2(-7, -28, 14, 13), Color("ad7053"))
	var center_color := Color("fff0cb") if _flash_left > 0.0 else Color("e5b46f")
	draw_colored_polygon(PackedVector2Array([Vector2(0, -28), Vector2(6, -22), Vector2(0, -16), Vector2(-6, -22)]), center_color)
	for index in MAX_HEALTH:
		draw_rect(Rect2(-12 + 9 * index, -49, 6, 3), Color("554651"))
		draw_rect(Rect2(-12 + 9 * index, -49, 6 * clampf(_health-index,0,1), 3), Color("e0b674"))
