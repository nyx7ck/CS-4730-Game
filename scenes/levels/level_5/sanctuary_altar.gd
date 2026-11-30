@tool
extends Area2D

const STONE_EDGE := Color("73576a")
const STONE_FACE := Color("4c3848")
const SHADOW := Color("2c2132")
const EMBER := Color("f4c17f")
const RITUAL_LIGHT := Color("d78aff")

var _clock: float = 0.0
var _ritual_time: float = 0.0


func animate_ritual(clock: float, ritual_time: float) -> void:
	_clock = clock
	_ritual_time = ritual_time
	queue_redraw()


func _draw() -> void:
	var charge := smoothstep(0.1, 1.25, _ritual_time)
	var accent := EMBER.lerp(RITUAL_LIGHT, charge)
	var glow := 0.9 + 0.1 * sin(_clock * 3.0)
	draw_circle(Vector2(0, -44), 29, Color(accent, glow * 0.06))
	draw_circle(Vector2(0, -44), 17, Color(accent, glow * 0.11))

	draw_rect(Rect2(-39, -5, 78, 5), SHADOW)
	draw_rect(Rect2(-33, -9, 66, 5), STONE_FACE)
	draw_rect(Rect2(-33, -9, 66, 1), STONE_EDGE)
	draw_rect(Rect2(-22, -27, 44, 18), SHADOW)
	draw_rect(Rect2(-18, -26, 36, 16), STONE_FACE)
	draw_rect(Rect2(-15, -26, 30, 16), SHADOW)
	draw_rect(Rect2(-38, -34, 76, 8), STONE_EDGE)
	draw_rect(Rect2(-34, -26, 68, 3), STONE_FACE)
	draw_rect(Rect2(-38, -35, 76, 1), Color("b68260"))
	draw_rect(Rect2(-40, -33, 80, 2), Color("9b6a55"))
	draw_rect(Rect2(-16, -37, 32, 3), Color("9c7059"))

	for side in [-1, 1]:
		var x: int = side * 27
		var flame_height := roundf(4.0 + sin(_clock * 7.0 + side) * 1.0)
		draw_rect(Rect2(x - 2, -40, 4, 5), Color("ba9c7c"))
		draw_rect(Rect2(x - 1, -40 - flame_height, 2, flame_height), accent)
		draw_rect(Rect2(side * 18 - 1, -22, 2, 10), STONE_EDGE)

	_draw_gem(Vector2(0, -18), 5, Color(accent, 0.70))
	_draw_gem(Vector2(0, -46), 8, Color(accent, 0.44))
	_draw_gem(Vector2(0, -46), 5, accent)
	draw_rect(Rect2(-1, -48, 2, 2), Color("fff2da"))
	_draw_summoning(accent)


func _draw_gem(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center + Vector2(-radius, 0),
	]), color)


func _draw_summoning(accent: Color) -> void:
	var strength := smoothstep(0.2, 1.15, _ritual_time) * (1.0 - smoothstep(1.84, 2.6, _ritual_time))
	if strength <= 0.0:
		return
	var reach := roundf(lerpf(10.0, 166.0, smoothstep(0.28, 1.6, _ritual_time)))
	var width := 21.0 * strength
	draw_colored_polygon(PackedVector2Array([
		Vector2(-4, -45), Vector2(-width, -45 - reach),
		Vector2(width, -45 - reach), Vector2(4, -45),
	]), Color(accent, strength * 0.12))
	draw_line(Vector2(0, -49), Vector2(0, -46 - reach), Color(accent, strength * 0.48), 2.0)
	for index in 13:
		var rise := fposmod(_ritual_time * 58.0 + index * 14.0, reach)
		var x := roundf((posmod(index * 13, 43) - 21) * (0.45 + rise / 185.0))
		var spark := Vector2(x, roundf(-45 - rise))
		draw_rect(Rect2(spark, Vector2(2, 2)), Color(accent, strength * (1.0 - rise / reach)))
