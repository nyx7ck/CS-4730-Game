extends CharacterBody2D
## All four runners share art, animation, movement and hazard immunity.

@export var route_offset := 0
var is_real := false
var captured := false
var hidden_for := 0.0
var direction := 1.0
var jump_timer := 0.0
var animation_time := 0.0
var run_speed := 200.0
var rng := RandomNumberGenerator.new()
var home := Vector2.ZERO
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("warhounds")
	home = position
	rng.randomize()
	direction = -1.0 if route_offset % 2 else 1.0
	jump_timer = 0.35 + route_offset * 0.19
	run_speed = rng.randf_range(185.0, 225.0)
	var player := get_parent().get_node("Player")
	add_collision_exception_with(player)
	for dog in get_tree().get_nodes_in_group("warhounds"):
		if dog != self:
			add_collision_exception_with(dog)

func _physics_process(delta: float) -> void:
	if captured:
		return
	if hidden_for > 0.0:
		hidden_for -= delta
		if hidden_for <= 0.0:
			position = home
			visible = true
		return
	animation_time += delta
	jump_timer -= delta
	if position.x < 26:
		direction = 1.0
	elif position.x > 774:
		direction = -1.0
	elif is_on_wall():
		direction *= -1.0
	if is_on_floor():
		if jump_timer <= 0.0:
			velocity.y = -rng.randf_range(410.0, 475.0)
			jump_timer = rng.randf_range(0.7, 1.25)
			# Flee a nearby player, with identical behavior for the real dog and clones.
			var dx: float = position.x - get_parent().get_node("Player").position.x
			if absf(dx) < 105.0 and absf(dx) > 1.0:
				direction = signf(dx)
	else:
		velocity.y = minf(velocity.y + 800.0 * delta, 530.0)
	velocity.x = direction * run_speed
	move_and_slide()
	if position.y > 520.0:
		position = home
		velocity = Vector2.ZERO
	sprite.flip_h = direction < 0.0
	sprite.frame = int(animation_time * 16.0) % 8 if is_on_floor() else 3
	queue_redraw()

func dismiss_clone() -> void:
	hidden_for = 1.8
	visible = false
	velocity = Vector2.ZERO

func capture() -> void:
	captured = true
	velocity = Vector2.ZERO
	sprite.frame = 0
	queue_redraw()

func _draw() -> void:
	# The same dazed eye marks appear on every runner, so clones remain identical.
	for i in 2:
		var p := Vector2(direction*(12+i*4),-8)
		draw_arc(p,1.6,animation_time*3,animation_time*3+PI*1.6,8,Color("bce3d4"),1)
	if captured or hidden_for > 0.0:
		return
	# Short pale speed marks; never encode which runner is real.
	for i in 3:
		var x := -direction * (24.0 + i * 5.0)
		var y := -2.0 + i * 4.0
		draw_line(Vector2(x, y), Vector2(x - direction * 4.0, y), Color(1, 0.95, 0.78, 0.65))
