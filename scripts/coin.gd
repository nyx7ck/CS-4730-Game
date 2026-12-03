extends Area2D

signal collected

@export var texture: Texture2D = preload("res://assets/lab/credits.png")
var sprite := Sprite2D.new()
var t := randf() * 4.0

func _ready() -> void:
	sprite.texture = texture
	sprite.hframes = 4
	add_child(sprite)
	var shape := CircleShape2D.new()
	shape.radius = 6.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	t += delta
	sprite.frame = int(t * 8.0) % 4
	sprite.position.y = sin(t * 3.0) * 1.5

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D:
		collected.emit()
		queue_free()
