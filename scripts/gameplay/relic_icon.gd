extends Control
var clock := 0.0
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
func _draw() -> void:
	draw_style_box(_frame(),Rect2(0,0,34,26))
	draw_colored_polygon(PackedVector2Array([Vector2(4,13),Vector2(11,6),Vector2(22,6),Vector2(30,13),Vector2(22,20),Vector2(11,20)]),Color("e8dcb6"))
	draw_circle(Vector2(17,13),6,Color("568c9a"))
	draw_circle(Vector2(17,13),3,Color("142039"))
	draw_circle(Vector2(15,11),1.5,Color("fff7cf"))
func _frame() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("152238db")
	s.border_color = Color("b39b63")
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	return s
