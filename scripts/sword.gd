extends Area2D

signal picked

func _ready() -> void:
	add_to_group("no_coin")
	body_entered.connect(func(b: Node) -> void:
		if b is CharacterBody2D:
			picked.emit()
			queue_free())

func _draw() -> void:
	var stone := Color(0.42, 0.47, 0.53)
	var light := Color(0.55, 0.60, 0.66)
	var dark := Color(0.22, 0.25, 0.30)
	# stone sword planted blade-down in the floor
	draw_rect(Rect2(-14, -76, 28, 76), dark)
	draw_rect(Rect2(-12, -74, 24, 74), stone)
	draw_rect(Rect2(-12, -74, 6, 74), light)
	draw_rect(Rect2(-34, -86, 68, 12), dark)
	draw_rect(Rect2(-32, -84, 64, 8), stone)
	draw_rect(Rect2(-32, -84, 64, 2), light)
	draw_rect(Rect2(-8, -124, 16, 38), dark)
	draw_rect(Rect2(-6, -122, 12, 34), stone)
	for i in 4:
		draw_rect(Rect2(-6, -118 + i * 8, 12, 2), dark)
	draw_rect(Rect2(-12, -136, 24, 14), dark)
	draw_rect(Rect2(-10, -134, 20, 10), stone)
	draw_rect(Rect2(-10, -134, 20, 2), light)
	for c in [[2, -60, 4, -40], [-3, -40, 1, -20], [5, -30, 8, -12]]:
		draw_line(Vector2(c[0], c[1]), Vector2(c[2], c[3]), dark, 1.0)
