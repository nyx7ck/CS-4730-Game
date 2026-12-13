class_name BramPlayer
extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died

enum Action { MOVE, STRIKE, HURT, DEAD }

const GRAVITY := 1000.0
const MAX_FALL_SPEED := 550.0
const SHORT_JUMP_SPEED := 180.0
const JUMP_BUFFER_TIME := 0.12
const COYOTE_TIME := 0.08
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
var _damage_grace: float = 0.0
const WEAPONS = preload("res://scripts/gameplay/player_weapons.gd")
@export var weapon_mode := WEAPONS.Mode.ARENA
var weapons: Node2D

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	health = max_health
	weapons = Node2D.new()
	weapons.name = "Weapons"
	weapons.set_script(WEAPONS)
	weapons.mode = weapon_mode
	add_child(weapons)
	_sprite.play(&"idle")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	if _action == Action.DEAD:
		move_and_slide()
		return

	_coyote_time = COYOTE_TIME if is_on_floor() else maxf(0.0, _coyote_time - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_damage_grace = maxf(0.0, _damage_grace - delta)
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer = JUMP_BUFFER_TIME

	var direction := Input.get_axis(&"move_left", &"move_right")
	match _action:
		Action.MOVE:
			_move(direction)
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
		GameAudio.play_effect(GameAudio.JUMP, -16.0)
	if (Input.is_action_just_pressed(&"strike") or Input.is_action_just_pressed(&"strike_stick_left")) and weapons.begin_attack():
		_begin_action(Action.STRIKE, &"strike", 0.30 / weapons.attack_duration())
		velocity.x *= 0.55


func is_facing_left() -> bool:
	return _facing < 0


func _strike(delta: float, direction: float) -> void:
	_action_time += delta
	velocity.x = direction * move_speed * 0.55
	if _action_time >= weapons.attack_duration():
		_action = Action.MOVE


func take_damage(amount: int) -> bool:
	if ProgrammerMode.enabled or amount <= 0 or health <= 0 or _damage_grace > 0.0:
		return false
	weapons.attacking = false
	health = maxi(0, health - amount)
	velocity.x = 0.0
	_jump_buffer = 0.0
	if health == 0:
		_begin_action(Action.DEAD, &"death")
		_sprite.modulate = Color.WHITE
		GameAudio.play_effect(GameAudio.DEATH)
	else:
		_damage_grace = DAMAGE_GRACE_TIME
		_begin_action(Action.HURT, &"hit", 1.6)
		GameAudio.play_effect(GameAudio.HURT)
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


func _update_sprite() -> void:
	if _action == Action.MOVE:
		if not is_on_floor():
			_sprite.play(&"airborne")
		else:
			_sprite.play(&"run" if absf(velocity.x) > 0.0 else &"idle")
	if _action == Action.HURT:
		_sprite.modulate = Color(1.0, 0.67, 0.57)
	elif _damage_grace > 0.0:
		_sprite.modulate = Color(0.74, 0.92, 1.0, 0.72)
	else:
		_sprite.modulate = Color.WHITE
