extends Area2D

@export var size := Vector2(80, 56)

var t := 0.0
var dispelled := false

func _ready() -> void:
	add_to_group("no_coin")
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D and not dispelled:
		dispelled = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 1.2)
		tw.tween_callback(queue_free)

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 26:
		var base := Vector2(rng.randf_range(-size.x / 2.0 + 6.0, size.x / 2.0 - 6.0), rng.randf_range(-size.y / 2.0 + 6.0, size.y / 2.0 - 6.0))
		var r := rng.randf_range(9.0, 15.0)
		var wob := Vector2(sin(t * 1.3 + i), cos(t * 1.1 + i * 1.7)) * 3.0
		draw_circle(base + wob, r, Color(0.13, 0.43, 0.35, 0.92))
		draw_circle(base + wob + Vector2(-2, -2), r * 0.7, Color(0.37, 0.72, 0.53, 0.92))
