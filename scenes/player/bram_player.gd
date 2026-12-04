class_name BramPlayer
extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died
signal rolled

enum Action { MOVE, ROLL, STRIKE, HURT, DEAD }

const GRAVITY := 1000.0
const MAX_FALL_SPEED := 550.0
const SHORT_JUMP_SPEED := 180.0
const JUMP_BUFFER_TIME := 0.12
const COYOTE_TIME := 0.08
const ROLL_SPEED := 295.0
const ROLL_DODGE_TIME := 0.24
const ROLL_DURATION := 0.41
const ROLL_RECOVERY := 0.18
const STRIKE_CONTACT := 0.10
const STRIKE_DURATION := 0.30
const STRIKE_EFFECT_TIME := 0.14
const HURT_DURATION := 0.25
const DAMAGE_GRACE_TIME := 0.65

@export var move_speed: float = 160.0
@export var jump_speed: float = 365.0
@export_range(1, 20) var max_health: int = 5
@export_range(1, 20) var strike_damage: int = 1
@export_flags_2d_physics var strike_mask: int = 4

var health: int

var _action: Action = Action.MOVE
var _action_time: float = 0.0
var _facing: float = 1.0
var _jump_buffer: float = 0.0
var _coyote_time: float = 0.0
var _roll_cooldown: float = 0.0
var _damage_grace: float = 0.0
var _strike_shape := RectangleShape2D.new()

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	health = max_health
	_strike_shape.size = Vector2(40, 34)
	_sprite.play(&"idle")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	if _action == Action.DEAD:
		move_and_slide()
		return

	_coyote_time = COYOTE_TIME if is_on_floor() else maxf(0.0, _coyote_time - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_roll_cooldown = maxf(0.0, _roll_cooldown - delta)
	_damage_grace = maxf(0.0, _damage_grace - delta)
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer = JUMP_BUFFER_TIME

	var direction := Input.get_axis(&"move_left", &"move_right")
	match _action:
		Action.MOVE:
			_move(direction)
		Action.ROLL:
			_roll(delta)
		Action.STRIKE:
			_strike(delta, direction)
		Action.HURT:
			_action_time += delta
			if _action_time >= HURT_DURATION:
				_action = Action.MOVE

	if not Input.is_action_pressed(&"jump") and velocity.y < -SHORT_JUMP_SPEED:
		velocity.y = -SHORT_JUMP_SPEED
	move_and_slide()
	_update_sprite()


func _move(direction: float) -> void:
	velocity.x = direction * move_speed
	if direction != 0.0:
		_facing = signf(direction)
		_sprite.flip_h = _facing < 0.0

	if _jump_buffer > 0.0 and _coyote_time > 0.0:
		velocity.y = -jump_speed
		_jump_buffer = 0.0
		_coyote_time = 0.0
	elif Input.is_action_just_pressed(&"roll") and is_on_floor() and _roll_cooldown <= 0.0:
		_begin_action(Action.ROLL, &"roll", 1.4)
		velocity.x = _facing * ROLL_SPEED
		_roll_cooldown = ROLL_DURATION + ROLL_RECOVERY
		rolled.emit()
	elif Input.is_action_just_pressed(&"strike"):
		_begin_action(Action.STRIKE, &"strike")
		velocity.x *= 0.55
		queue_redraw()


func _roll(delta: float) -> void:
	_action_time += delta
	if _is_dodging():
		velocity.x = _facing * ROLL_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, 2050.0 * delta)
	if _action_time >= ROLL_DURATION:
		_action = Action.MOVE


func _strike(delta: float, direction: float) -> void:
	var before_contact := _action_time < STRIKE_CONTACT
	_action_time += delta
	velocity.x = direction * move_speed * 0.55
	if before_contact and _action_time >= STRIKE_CONTACT:
		_hit_targets()
	if _action_time >= STRIKE_DURATION:
		_action = Action.MOVE
	queue_redraw()


func _hit_targets() -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _strike_shape
	query.transform = global_transform.translated_local(Vector2(_facing * 28.0, -20.0))
	query.collision_mask = strike_mask
	query.collide_with_bodies = false
	query.collide_with_areas = true
	# Enemy hurtboxes receive one hit each when the strike connects.
	var struck: Dictionary[Area2D, bool] = {}
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		var hurtbox: Area2D = hit.collider
		if not struck.has(hurtbox) and hurtbox.has_method(&"take_damage"):
			struck[hurtbox] = true
			hurtbox.take_damage(strike_damage)


func take_damage(amount: int) -> bool:
	if ProgrammerMode.enabled or amount <= 0 or health <= 0 or _damage_grace > 0.0 or _is_dodging():
		return false
	health = maxi(0, health - amount)
	velocity.x = 0.0
	_jump_buffer = 0.0
	if health == 0:
		_begin_action(Action.DEAD, &"death")
		_sprite.modulate = Color.WHITE
	else:
		_damage_grace = DAMAGE_GRACE_TIME
		_begin_action(Action.HURT, &"hit", 1.6)
	queue_redraw()
	health_changed.emit(health, max_health)
	if health == 0:
		died.emit()
	return true


func _begin_action(action: Action, animation: StringName, playback_speed: float = 1.0) -> void:
	_action = action
	_action_time = 0.0
	_sprite.stop()
	_sprite.play(animation, playback_speed)


func _is_dodging() -> bool:
	return _action == Action.ROLL and _action_time < ROLL_DODGE_TIME


func _update_sprite() -> void:
	if _action == Action.MOVE:
		if not is_on_floor():
			_sprite.play(&"airborne")
		else:
			_sprite.play(&"run" if absf(velocity.x) > 0.0 else &"idle")
	if _action == Action.HURT:
		_sprite.modulate = Color(1.0, 0.67, 0.57)
	elif _is_dodging() or _damage_grace > 0.0:
		_sprite.modulate = Color(0.74, 0.92, 1.0, 0.72)
	else:
		_sprite.modulate = Color.WHITE


func _draw() -> void:
	if _action != Action.STRIKE:
		return
	if _action_time < STRIKE_CONTACT:
		draw_rect(Rect2(_facing * 15.0 - 1.0, -21, 3, 3), Color("f2c87b"))
		return
	var fade := 1.0 - (_action_time - STRIKE_CONTACT) / STRIKE_EFFECT_TIME
	if fade <= 0.0:
		return
	var arc := PackedVector2Array([
		Vector2(_facing * 17, -36), Vector2(_facing * 37, -32),
		Vector2(_facing * 46, -21), Vector2(_facing * 35, -9), Vector2(_facing * 20, -5),
	])
	draw_polyline(arc, Color(0.87, 0.52, 0.22, fade * 0.85), 5.0, true)
	draw_polyline(arc, Color(1.0, 0.92, 0.69, fade), 2.0, true)
