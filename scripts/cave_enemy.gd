extends CharacterBody2D

signal defeated

@export_enum("goblin", "boar", "bat") var kind := "goblin"
@export var patrol_distance := 64.0
@export var speed := 24.0
@export var phase := 0.0

var anchor := Vector2.ZERO
var direction := 1.0
var t := 0.0
var alive := true
var half_height := 10.0
var sprite: Sprite2D
var body_size := Vector2(12, 20)
var player: CharacterBody2D
var level: Node2D

func _ready() -> void:
	add_to_group("cave_enemies")
	level = get_parent()
	player = level.get_node("Player")
	anchor = position
	t = phase
	collision_layer = 2
	collision_mask = 1
	add_collision_exception_with(player)
	if kind == "boar":
		body_size = Vector2(30, 24)
		# Preserve its original foot level when doubling the low body height.
		position.y -= 6
		anchor = position
	elif kind == "bat":
		body_size = Vector2(16, 10)
	half_height = body_size.y / 2.0
	var shape := RectangleShape2D.new()
	shape.size = body_size
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/crimson/%s.png" % kind)
	sprite.hframes = 4
	sprite.position.y = 0 if kind == "bat" else -2
	if kind == "boar":
		sprite.scale = Vector2(1.35, 1.35)
		# Nontransparent feet end nine source pixels below the texture centre.
		sprite.position.y = half_height - 9 * sprite.scale.y
	add_child(sprite)

func _physics_process(delta: float) -> void:
	if not alive or level.finished or level.dying:
		return
	t += delta
	if kind == "bat":
		var old_x := position.x
		position = anchor + Vector2(sin(t * 0.85) * patrol_distance / 2.0, sin(t * 2.2) * 9.0)
		direction = 1.0 if position.x >= old_x else -1.0
	else:
		if position.x >= anchor.x + patrol_distance / 2.0:
			direction = -1.0
		elif position.x <= anchor.x - patrol_distance / 2.0:
			direction = 1.0
		if is_on_floor():
			var front := global_position + Vector2(direction * (14 if kind == "boar" else 9), half_height - 3)
			var ray := PhysicsRayQueryParameters2D.create(front, front + Vector2(0, 14), 1)
			ray.exclude = [get_rid(), player.get_rid()]
			if get_world_2d().direct_space_state.intersect_ray(ray).is_empty() or is_on_wall():
				direction *= -1.0
		velocity = Vector2(direction * speed, minf(velocity.y + 800 * delta, 400))
		move_and_slide()
	sprite.flip_h = direction < 0
	sprite.frame = int(t * (8.0 if kind == "bat" else 5.0)) % 4
	# Use this frame's actual body rectangles. Cached Area2D overlaps arrive a
	# physics tick later and can mistake a fast landing for a side collision.
	var player_col: CollisionShape2D = player.get_node("CollisionShape2D")
	var player_shape := player_col.shape as RectangleShape2D
	var player_rect := Rect2(player_col.global_position - player_shape.size / 2.0, player_shape.size)
	var enemy_rect := Rect2(global_position - body_size / 2.0, body_size).grow(1.0)
	if enemy_rect.intersects(player_rect):
		var feet := player.global_position.y + 12.0
		var previous_feet := feet - maxf(player.velocity.y, 0.0) * delta
		if player.velocity.y > 35.0 and previous_feet <= global_position.y - half_height + 2.0 and player.global_position.y < global_position.y:
			defeat()
			player.bounce(180.0)
		else:
			level.take_damage()

func take_damage(amount: float) -> void:
	if amount > 0: defeat()

func defeat() -> void:
	if not alive:
		return
	alive = false
	defeated.emit()
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 12, 0.3)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)
