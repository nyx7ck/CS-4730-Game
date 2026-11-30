extends Area2D

@export var bounce_speed := 400.0

const FRAME_IDLE := 11
const FRAME_BOUNCE := 12

@onready var sprite: Sprite2D = $Sprite2D
var cooldown := 0.0

func _ready() -> void:
	add_to_group("no_coin")
	sprite.frame = FRAME_IDLE
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown -= delta
		if cooldown <= 0.0:
			sprite.frame = FRAME_IDLE
	elif has_overlapping_bodies():
		for b in get_overlapping_bodies():
			_on_body_entered(b)

func _on_body_entered(body: Node) -> void:
	if cooldown > 0.0 or not body.has_method("bounce"):
		return
	body.bounce(bounce_speed)
	sprite.frame = FRAME_BOUNCE
	cooldown = 0.3
