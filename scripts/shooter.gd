extends Node2D

@export var dir := Vector2.RIGHT
@export var period := 3.5
@export var phase := 0.0
@export var warn := 0.8
@export var speed := 150.0

var t := 0.0
var prev_m := 0.0

func _ready() -> void:
	t = 0.0
	prev_m = fposmod(phase, period)

func _physics_process(delta: float) -> void:
	t += delta
	var m := fposmod(t + phase, period)
	if m < prev_m:
		_fire()
	prev_m = m
	queue_redraw()

func _fire() -> void:
	var a := Area2D.new()
	a.set_script(preload("res://scripts/arrow.gd"))
	a.dir = dir
	a.speed = speed
	a.position = position + dir * 14.0
	get_parent().add_child(a)

func _draw() -> void:
	var m := fposmod(t + phase, period)
	var warning := m > period - warn and int(t * 10.0) % 2 == 0
	draw_rect(Rect2(-8, -8, 16, 16), Color("061421"))
	draw_rect(Rect2(-7, -7, 14, 14), Color("315467"))
	draw_rect(Rect2(-6, -7, 12, 1), Color("81aeb6"))
	draw_rect(Rect2(-5, -4, 10, 8), Color("1c394b"))
	draw_rect(Rect2(-5, -5, 3, 1), Color("ec665b") if warning else Color("5ce5d3"))
	for x in [-5, 4]:
		draw_rect(Rect2(x, 5, 2, 1), Color("6495a4"))
	var slot := Color("ff8570") if warning else Color("081b2b")
	var side := Vector2(dir.y, dir.x).abs()
	var c := dir * 5.0
	draw_rect(Rect2(c - Vector2(2, 2) - side * 3.0 + Vector2(0, 0), Vector2(4, 4) + side * 6.0), slot)
