extends Area2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")

var dir := Vector2.RIGHT
var speed := 150.0
var life := 8.0
var dead := false

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 4) if absf(dir.x) > 0.5 else Vector2(4, 10)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	z_index = 5
	body_entered.connect(_on_body)

func _on_body(b: Node) -> void:
	if dead:
		return
	if b is CharacterBody2D and not ProgrammerMode.enabled:
		dead = true
		LevelTravel.reload_after_death.call_deferred(get_parent(), RunMissions.Death.ARROW)
	else:
		queue_free()

func _physics_process(delta: float) -> void:
	position += dir * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	var c := Color("fa7967")
	var h := Color("fff3c0")
	var r := Color("993f50")
	if absf(dir.x) > 0.5:
		var s := signf(dir.x)
		draw_rect(Rect2(-6, -2, 13, 4), Color(0.9, 0.22, 0.18, 0.16))
		draw_rect(Rect2(-5, -1, 10, 2), c)
		draw_colored_polygon(PackedVector2Array([Vector2(5 * s, -3), Vector2(8 * s, 0), Vector2(5 * s, 3)]), h)
		draw_rect(Rect2(-5 if s > 0 else 3, -2, 2, 4), r)
	else:
		var s := signf(dir.y)
		draw_rect(Rect2(-2, -6, 4, 13), Color(0.9, 0.22, 0.18, 0.16))
		draw_rect(Rect2(-1, -5, 2, 10), c)
		draw_colored_polygon(PackedVector2Array([Vector2(-3, 5 * s), Vector2(0, 8 * s), Vector2(3, 5 * s)]), h)
		draw_rect(Rect2(-2, -5 if s > 0 else 3, 4, 2), r)
