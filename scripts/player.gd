extends CharacterBody2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")
const SPEED := 90.0
const JUMP_VELOCITY := -300.0
const GRAVITY := 800.0
const MAX_FALL := 400.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.1

@onready var sprite: Sprite2D = $Sprite2D
@onready var spawn_position := position

var coyote := 0.0
var buffer := 0.0
var anim_time := 0.0
var springing := false
var ai_active := false
var ai_dir := 0.0
var ai_jump := false

func _physics_process(delta: float) -> void:
	var dir := 0.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		dir -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		dir += 1.0
	var jump_pressed := Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_SPACE)
	if ai_active:
		dir = ai_dir
		jump_pressed = ai_jump

	if is_on_floor():
		coyote = COYOTE_TIME
	else:
		coyote -= delta
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	buffer = JUMP_BUFFER if jump_pressed and not _was_jump_down else buffer - delta
	_was_jump_down = jump_pressed
	if buffer > 0.0 and coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		coyote = 0.0
		buffer = 0.0
	if springing and velocity.y >= 0.0:
		springing = false
	if not springing and not jump_pressed and velocity.y < -80.0:
		velocity.y = -80.0

	velocity.x = dir * SPEED
	move_and_slide()
	_animate(dir, delta)

var _was_jump_down := false

func recover_from_fall() -> void:
	if ProgrammerMode.enabled:
		position = spawn_position
		velocity = Vector2.ZERO
		springing = false
		coyote = 0.0
		buffer = 0.0
		$Camera2D.reset_smoothing()
		return
	LevelTravel.reload_after_death(get_parent(), RunMissions.Death.FALL)

func bounce(speed: float) -> void:
	velocity.y = -speed
	springing = true
	coyote = 0.0

func is_facing_left() -> bool:
	return sprite.flip_h

func _animate(dir: float, delta: float) -> void:
	if dir != 0.0:
		sprite.flip_h = dir < 0.0
	if not is_on_floor():
		sprite.frame = 6
	elif dir != 0.0:
		anim_time += delta * 10.0
		sprite.frame = 2 + int(anim_time) % 4
	else:
		anim_time += delta * 2.0
		sprite.frame = int(anim_time) % 2
