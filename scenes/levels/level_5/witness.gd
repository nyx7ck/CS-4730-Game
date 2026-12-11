extends Area2D

signal health_changed(current: float, maximum: float)
signal cue_changed(cue: String)
signal defeated

const AttackField = preload("res://scenes/levels/level_5/witness_attack_field.gd")

enum Power { REFRACTION = 1, SWEEP = 2, DOUBLES = 4, WARD = 8 }
enum Phase { DORMANT, HOVER, CASTING, DESCENDING, EXPOSED, FALLEN, STOPPED }

const ALL_POWERS := Power.REFRACTION | Power.SWEEP | Power.DOUBLES | Power.WARD
const PREVIEW_POWERS := [0, Power.REFRACTION, Power.REFRACTION | Power.SWEEP, ALL_POWERS & ~Power.WARD, ALL_POWERS]
# Powers still change patterns, timing, damage and Ward, but not weapon hit counts.
const MAX_HEALTH := 30.0
const ATTACK_DAMAGE := [1, 2, 3, 5, 5]
const WARNING_TIME := [0.98, 0.83, 0.70, 0.56, 0.49]
const OPEN_TIME := [1.65, 1.35, 1.08, 0.91, 0.79]
const ATTACK_CUES := {
	AttackField.Move.VERDICT: "Leave the marked ground",
	AttackField.Move.REFRACTION: "Move between the diagonal beams",
	AttackField.Move.SWEEP: "Jump clear of the horizontal fire",
	AttackField.Move.DOUBLES: "Leave the doubles' lanes",
}
const DISPLAY_HEIGHT := 104.0
const DESCENT_TIME := 0.26
const RISE_TIME := 0.33
const DEFEAT_TIME := 1.05

var health: float = 0.0
var max_health: float = 0.0

var _phase: Phase = Phase.DORMANT
var _player: BramPlayer
var _field: AttackField
var _powers: int = 0
var _tier: int = 0
var _rotation: Array[AttackField.Move] = []
var _cast: int = 0
var _elapsed: float = 0.0
var _clock: float = 0.0
var _hover_wait: float = 0.0
var _phase_origin: Vector2
var _hover_point: Vector2
var _landing_point: Vector2
var _ward_active := false
var _ward_flash: float = 0.0
var _hit_flash: float = 0.0
var _shock_offset := Vector2.ZERO
var _applied_shock := Vector2.ZERO

func can_receive_shockwave() -> bool:
	# Leave enough opening for the mounted ring to travel from the ally to us.
	return _phase==Phase.EXPOSED and OPEN_TIME[_tier]-_elapsed>=0.30

func receive_shockwave(from: Vector2, damage: float = 1.5) -> void:
	if _phase==Phase.FALLEN or _phase==Phase.STOPPED: return
	take_damage(damage)
	var away := signf(global_position.x-from.x)
	if away==0: away = 1
	_shock_offset = Vector2(away*24,-10)

@onready var _sprite: Sprite2D = $Mask
@onready var _display_scale := DISPLAY_HEIGHT / _sprite.texture.get_height()


static func count_powers(powers: int) -> int:
	var count := 0
	for power: int in [Power.REFRACTION, Power.SWEEP, Power.DOUBLES, Power.WARD]:
		count += int((powers & power) != 0)
	return count


func show_summoning(at: Vector2, rise: float, opacity: float) -> void:
	show()
	position = at
	_sprite.scale = Vector2.ONE * _display_scale * lerpf(0.32, 1.0, rise)
	_sprite.self_modulate.a = opacity


func begin_fight(player: BramPlayer, field: AttackField, powers: int, landing: Vector2) -> void:
	_player = player
	_field = field
	_powers = powers
	_tier = count_powers(powers)
	_landing_point = landing
	_hover_point = position
	max_health = MAX_HEALTH
	health = max_health
	_rotation = [AttackField.Move.VERDICT]
	if (_powers & Power.REFRACTION) != 0:
		_rotation.append(AttackField.Move.REFRACTION)
	if (_powers & Power.SWEEP) != 0:
		_rotation.append(AttackField.Move.SWEEP)
	if (_powers & Power.DOUBLES) != 0:
		_rotation.append(AttackField.Move.DOUBLES)
	_enter_hover(0.64)
	health_changed.emit(health, max_health)


func take_damage(amount: float) -> void:
	if _phase != Phase.EXPOSED or amount <= 0:
		return
	if _ward_active:
		_ward_active = false
		_ward_flash = 0.24
		cue_changed.emit("Ward broken. Strike again")
		return

	health = maxf(0.0, health - amount)
	_hit_flash = 0.16
	health_changed.emit(health, max_health)
	if health == 0:
		_phase = Phase.FALLEN
		_elapsed = 0.0
		_phase_origin = position
		_field.clear()
		defeated.emit()


func stop_fight() -> void:
	if _phase == Phase.FALLEN:
		return
	_phase = Phase.STOPPED
	_ward_active = false
	_field.clear()
	queue_redraw()


func _physics_process(delta: float) -> void:
	position -= _applied_shock
	_applied_shock = Vector2.ZERO
	_shock_offset = _shock_offset.move_toward(Vector2.ZERO,75*delta)
	if _phase == Phase.DORMANT or _phase == Phase.STOPPED:
		return
	_elapsed += delta
	_clock += delta
	_ward_flash = maxf(0.0, _ward_flash - delta)
	_hit_flash = maxf(0.0, _hit_flash - delta)
	match _phase:
		Phase.HOVER:
			var rise := smoothstep(0.0, RISE_TIME, _elapsed)
			position = _phase_origin.lerp(_hover_point + Vector2(0, sin(_clock * 2.8) * 4), rise)
			if _elapsed >= _hover_wait:
				_cast_spell()
		Phase.CASTING:
			position.y = _hover_point.y + sin(_clock * 3.2) * 4
			if _field.advance(delta, _player, ATTACK_DAMAGE[_tier]) and _phase == Phase.CASTING:
				_field.clear()
				_phase = Phase.DESCENDING
				_phase_origin = position
				_elapsed = 0.0
				cue_changed.emit("Meet the Witness at the altar")
		Phase.DESCENDING:
			position = _phase_origin.lerp(_landing_point, smoothstep(0.0, DESCENT_TIME, _elapsed))
			if _elapsed >= DESCENT_TIME:
				_phase = Phase.EXPOSED
				_elapsed = 0.0
				_ward_active = (_powers & Power.WARD) != 0
				var attack_key := "A" if not Input.get_connected_joypads().is_empty() else "X"
				cue_changed.emit(attack_key + ("  Break the ward" if _ward_active else "  Strike now"))
		Phase.EXPOSED:
			position.y = _landing_point.y + sin(_elapsed * 5.0) * 2.0
			if _elapsed >= OPEN_TIME[_tier]:
				_enter_hover(0.39)
		Phase.FALLEN:
			if _elapsed >= DEFEAT_TIME and not visible:
				return
			position = _phase_origin + Vector2(0, 15.0 * smoothstep(0.0, DEFEAT_TIME, _elapsed))
			if _elapsed >= DEFEAT_TIME:
				hide()
	position += _shock_offset
	_applied_shock = _shock_offset
	_update_pose()
	queue_redraw()


func _enter_hover(wait: float) -> void:
	_phase = Phase.HOVER
	_phase_origin = position
	_elapsed = 0.0
	_hover_wait = wait
	_ward_active = false
	cue_changed.emit("Watch for the next attack")


func _cast_spell() -> void:
	_phase = Phase.CASTING
	_elapsed = 0.0
	var spell := _rotation[_cast % _rotation.size()]
	var round_number := int(_cast / float(_rotation.size()))
	var side := 1.0 if round_number % 2 == 0 else -1.0
	_cast += 1
	var final_phase := health * 2 <= max_health
	var tell: float = WARNING_TIME[_tier] * (0.9 if final_phase else 1.0)
	_field.begin(spell, _field.to_local(_player.global_position), _tier, tell, side, final_phase, _sprite.texture)
	cue_changed.emit(ATTACK_CUES[spell])


func _update_pose() -> void:
	var tint := Color.WHITE
	var pose_scale := 1.0
	var tilt := sin(_clock * 2.6) * 0.022
	if _phase == Phase.CASTING:
		tint = Color("f4bdff")
		pose_scale += 0.034 * sin(_elapsed * 11.0)
	elif _phase == Phase.EXPOSED:
		tilt = -0.05
		tint = Color("fff6de")
	if _hit_flash > 0.0:
		tint = tint.lerp(Color("ff90b1"), _hit_flash / 0.16)
		tilt += _hit_flash * 0.6
	if _phase == Phase.FALLEN:
		var fade := smoothstep(0.0, DEFEAT_TIME, _elapsed)
		tint.a = 1.0 - fade
		pose_scale *= 1.0 - fade * 0.46
		tilt += fade * 0.42
	_sprite.self_modulate = tint
	_sprite.rotation = tilt
	_sprite.scale = Vector2.ONE * _display_scale * pose_scale


func _draw() -> void:
	if _phase == Phase.CASTING:
		draw_circle(Vector2.ZERO, 48, Color(0.63, 0.26, 0.83, 0.13))
		var spin := _clock * 0.87
		draw_arc(Vector2.ZERO, 54, spin, spin + 1.30, 20, Color("ac6fd6"), 1.6, true)
		draw_arc(Vector2.ZERO, 54, spin + PI, spin + PI + 1.30, 20, Color("ac6fd6"), 1.6, true)
	if _phase == Phase.DESCENDING or _phase == Phase.EXPOSED:
		var shadow := _landing_point - position + Vector2(0, 51)
		draw_rect(Rect2(shadow - Vector2(24, 0), Vector2(48, 3)), Color(1.0, 0.78, 0.43, 0.76))
	if _ward_active:
		draw_circle(Vector2.ZERO, 51, Color(1.0, 0.68, 0.24, 0.09))
		draw_arc(Vector2.ZERO, 53, 0.0, TAU, 54, Color("ffe4a0"), 2.2, true)
	if _ward_flash > 0.0:
		var travel := 1.0 - _ward_flash / 0.24
		_draw_shards(49.0 + travel * 20, 1.0 - travel, Color("ffe4a0"))
	if _phase == Phase.FALLEN:
		var decay := clampf(_elapsed / DEFEAT_TIME, 0.0, 1.0)
		_draw_shards(37.0 + decay * 42, 1.0 - decay, Color("edb6ff"))


func _draw_shards(radius: float, opacity: float, tint: Color) -> void:
	for index in 12:
		var point := Vector2.from_angle(index * TAU / 12.0) * radius
		draw_rect(Rect2(point.round(), Vector2(3, 3)), Color(tint, opacity))
