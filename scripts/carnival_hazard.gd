extends Area2D
## Player-only stunt hazards. Warhounds are on layer 2 and cannot take damage.

@export_enum("spike", "lava") var kind := "spike"
@export var width := 32.0
var elapsed := 0.0

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width - 4.0, 8.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, 7.0 if kind == "spike" else 10.0)
	add_child(col)
	if kind == "spike":
		# Same safe underside rule as earlier levels.
		var base := StaticBody2D.new()
		var bar := CollisionShape2D.new()
		var bar_shape := RectangleShape2D.new()
		bar_shape.size = Vector2(width, 2.0)
		bar.shape = bar_shape
		bar.position = Vector2(width / 2.0, 13.0)
		base.add_child(bar)
		add_child(base)

func _physics_process(delta: float) -> void:
	elapsed += delta
	for body in get_overlapping_bodies():
		if body == get_parent().get_node("Player") and not ProgrammerMode.enabled:
			var cause := RunMissions.Death.SPIKES if kind == "spike" else RunMissions.Death.LAVA
			get_parent().reset_player(cause)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 10, width, 4), Color("233650"))
	if kind == "spike":
		for x in range(2, int(width) - 2, 6):
			draw_colored_polygon(PackedVector2Array([Vector2(x,12),Vector2(x+2,1),Vector2(x+5,12)]),Color("5c91a0"))
			draw_line(Vector2(x+2,2),Vector2(x+2,10),Color("e9f6dc"))
		draw_rect(Rect2(0,12,width,2),Color("a6c9c1"))
	else:
		draw_rect(Rect2(2,7,width-4,5),Color("e36c56"))
		for x in range(2,int(width)-2,3):
			var y := 6.0 + sin(elapsed * 4.0 + x) * 1.5
			draw_rect(Rect2(x,y,3,2),Color("ffcf76"))
	for x in range(1,int(width),8):
		draw_rect(Rect2(x,14,4,2),Color("f5c66b"))
