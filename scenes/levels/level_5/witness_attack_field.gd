extends Node2D

enum Move { VERDICT, REFRACTION, SWEEP, DOUBLES }

const ARENA_LEFT := 16.0
const ARENA_RIGHT := 624.0
const ARENA_TOP := 76.0
const FLOOR_Y := 320.0
const ACTIVE_TIME := 0.18
const FADE_TIME := 0.16
const VERDICT_COLOR := Color("ffac70")
const REFRACTION_COLOR := Color("da9cff")
const RETURN_BEAM_COLOR := Color("a8b8ff")
const SWEEP_COLOR := Color("ff839e")
const DOUBLE_COLOR := Color("93d6fa")


class Beam:
	var start: Vector2
	var end: Vector2
	var width: float
	var color: Color
	var delay: float
	var tagged: bool = false
	var shape := RectangleShape2D.new()
	var transform: Transform2D

	func _init(from: Vector2, to: Vector2, size: float, tint: Color, wait: float) -> void:
		start = from
		end = to
		width = size
		color = tint
		delay = wait
		shape.size = Vector2(from.distance_to(to), size)
		transform = Transform2D((to - from).angle(), from.lerp(to, 0.5))


var _beams: Array[Beam] = []
var _move: Move
var _tell_time: float
var _elapsed: float
var _duration: float
var _mask: Texture2D


func begin(move: Move, feet: Vector2, tier: int, tell_time: float, side: float, final_phase: bool, mask: Texture2D) -> void:
	_beams.clear()
	_move = move
	_tell_time = tell_time
	_elapsed = 0.0
	_mask = mask
	var surface := _nearest_ledge(feet.y)
	var aim := feet - Vector2(0, 17)
	var full_power := tier == 4
	match move:
		Move.VERDICT:
			var mark_x := clampf(aim.x, 38.0, 602.0)
			_add_column(mark_x, surface - 53.0, surface, 48.0 + tier * 5.0, VERDICT_COLOR)
			if full_power or final_phase:
				var offset := 112.0 if mark_x < 320.0 else -112.0
				var extra_width := 42.0 + tier * 5.0
				var delay := 0.12 if full_power else 0.20
				_add_column(mark_x + offset, surface - 53.0, surface, extra_width, VERDICT_COLOR, delay)
				if full_power and final_phase:
					var third_x := mark_x - offset
					var half_width := extra_width * 0.5
					if third_x - half_width < ARENA_LEFT or third_x + half_width > ARENA_RIGHT:
						third_x = mark_x + 2.0 * offset
					_add_column(third_x, surface - 53.0, surface, extra_width, VERDICT_COLOR, 0.24)
		Move.REFRACTION:
			var slope := side * 0.84
			_add_refraction_volley(aim, slope, tier, REFRACTION_COLOR)
			if full_power:
				# Shared aim anchors leave gaps between the two crossing volleys.
				_add_refraction_volley(aim, -slope, tier, RETURN_BEAM_COLOR, 0.10 if final_phase else 0.14)
		Move.SWEEP:
			_add_sweep(surface - 13.0, 12.0 + tier * 2.0)
			if full_power:
				# The upper beam leaves room for Bram's full jump over the floor beam.
				var followup_y := FLOOR_Y - 120.0 if surface == FLOOR_Y else FLOOR_Y - 13.0
				_add_sweep(followup_y, 18.0, 0.14)
		Move.DOUBLES:
			var first_x := clampf(aim.x, 52.0, 588.0)
			var second_x := 640.0 - first_x
			if absf(first_x - second_x) < 112.0:
				second_x = first_x + (116.0 if first_x < 320.0 else -116.0)
			_add_column(first_x, 110.0, FLOOR_Y, 28.0 + tier * 4.0, DOUBLE_COLOR)
			_add_column(second_x, 110.0, FLOOR_Y, 28.0 + tier * 4.0, DOUBLE_COLOR, 0.20)

	var last_beam_delay := 0.0
	for beam in _beams:
		last_beam_delay = maxf(last_beam_delay, beam.delay)
	_duration = _tell_time + last_beam_delay + ACTIVE_TIME + FADE_TIME
	queue_redraw()


func advance(delta: float, player: BramPlayer, damage: int) -> bool:
	_elapsed += delta
	for beam in _beams:
		var age := _elapsed - _tell_time - beam.delay
		if age >= 0.0 and age < ACTIVE_TIME and not beam.tagged and _touches_player(beam, player):
			beam.tagged = player.take_damage(damage)
			if player.health <= 0:
				return true
	queue_redraw()
	return _elapsed >= _duration


func clear() -> void:
	_beams.clear()
	queue_redraw()


func _nearest_ledge(feet_y: float) -> float:
	if feet_y > 296.0:
		return FLOOR_Y
	return 272.0 if feet_y > 248.0 else 224.0


func _add_column(x: float, top: float, bottom: float, width: float, color: Color, delay: float = 0.0) -> void:
	_beams.append(Beam.new(Vector2(x, top), Vector2(x, bottom), width, color, delay))


func _add_sweep(y: float, width: float, delay: float = 0.0) -> void:
	_beams.append(Beam.new(Vector2(ARENA_LEFT, y), Vector2(ARENA_RIGHT, y), width, SWEEP_COLOR, delay))


func _add_refraction_volley(aim: Vector2, slope: float, tier: int, color: Color, delay: float = 0.0) -> void:
	_add_diagonal(aim, slope, 11.0 + tier * 2.0, color, delay)
	if tier >= 2:
		_add_diagonal(aim + Vector2(-119, 0), slope, 9.0 + tier * 2.0, color, delay)
		_add_diagonal(aim + Vector2(119, 0), slope, 9.0 + tier * 2.0, color, delay)


func _add_diagonal(aim: Vector2, slope: float, width: float, color: Color, delay: float) -> void:
	var left_y := aim.y + (ARENA_LEFT - aim.x) / slope
	var right_y := aim.y + (ARENA_RIGHT - aim.x) / slope
	var top := maxf(ARENA_TOP, minf(left_y, right_y))
	var bottom := minf(FLOOR_Y, maxf(left_y, right_y))
	if top >= bottom:
		return
	var from := Vector2(aim.x + (top - aim.y) * slope, top)
	var to := Vector2(aim.x + (bottom - aim.y) * slope, bottom)
	_beams.append(Beam.new(from, to, width, color, delay))


func _touches_player(beam: Beam, player: BramPlayer) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = beam.shape
	query.transform = global_transform * beam.transform
	query.collision_mask = player.collision_layer
	for result in get_world_2d().direct_space_state.intersect_shape(query):
		if result.collider == player:
			return true
	return false


func _draw() -> void:
	for beam in _beams:
		var age := _elapsed - _tell_time - beam.delay
		var fade := 1.0 - smoothstep(ACTIVE_TIME, ACTIVE_TIME + FADE_TIME, age)
		if _move == Move.DOUBLES:
			var bounds := Rect2(beam.start - Vector2(23, 44), Vector2(46, 46))
			draw_texture_rect(_mask, bounds, false, Color(DOUBLE_COLOR, 0.62 * fade))
		if age < 0.0:
			_draw_warning(beam, clampf(_elapsed / (_tell_time + beam.delay), 0.0, 1.0))
		elif fade > 0.0:
			draw_line(beam.start, beam.end, Color(beam.color, 0.22 * fade), beam.width + 7.0, true)
			draw_line(beam.start, beam.end, Color(beam.color, 0.78 * fade), beam.width, true)
			draw_line(beam.start, beam.end, Color("fff2fb", 0.9 * fade), minf(5.0, beam.width * 0.2), true)


func _draw_warning(beam: Beam, charge: float) -> void:
	var edge := (beam.end - beam.start).normalized().orthogonal() * (beam.width * 0.5)
	draw_line(beam.start, beam.end, Color(beam.color, 0.11 + 0.16 * charge), beam.width)
	for side in [-1, 1]:
		var offset: Vector2 = edge * side
		draw_dashed_line(beam.start + offset, beam.end + offset, Color(beam.color, 0.62 + charge * 0.3), 1.5, 6.0)
	if _move == Move.VERDICT:
		var mark := beam.end - Vector2(0, 6)
		draw_rect(Rect2(mark - Vector2(3, 3), Vector2(6, 6)), beam.color, false, 1.0)
