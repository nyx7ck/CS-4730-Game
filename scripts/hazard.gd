extends Area2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")
const DEATH_CAUSES := {
	"lava": RunMissions.Death.LAVA,
	"poison": RunMissions.Death.POISON,
	"spike": RunMissions.Death.SPIKES,
	"blade": RunMissions.Death.BLADE,
}

@export_enum("lava", "poison", "spike", "blade") var kind := "lava"
@export var size_tiles := Vector2i(3, 1)
@export var time_on := 0.0
@export var time_off := 0.0
@export var phase := 0.0
@export var move_x := 0.0
@export var move_y := 0.0
@export var move_period := 4.0
@export var move_phase := 0.0
@export var is_decoy := false

const TILE := 16
const WARN := 0.7
const SPIKE_TIP_TOP := 4.0
const SPIKE_BASE_TOP := 14.0
static var dying := false

@export var tex: Texture2D = preload("res://assets/lab/objects.png")
var t := 0.0
var anim := 0
var active := true
var origin := Vector2.ZERO

func _ready() -> void:
	dying = false
	origin = position
	add_to_group("hazards")
	var px := Vector2(size_tiles * TILE)
	var inset := SPIKE_TIP_TOP if kind == "spike" else (4.0 if kind == "lava" or kind == "blade" else 0.0)
	var bottom := SPIKE_BASE_TOP if kind == "spike" else px.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(px.x - 2.0, bottom - inset)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(px.x / 2.0, (inset + bottom) / 2.0)
	add_child(col)
	if kind == "spike":
		# The bottom two sprite rows form a harmless, solid bar. It stops jumps
		# from below before the player can pass through into the lethal needles.
		var base := StaticBody2D.new()
		base.name = "SpikeBase"
		base.collision_layer = collision_layer
		base.collision_mask = 0
		var base_shape := RectangleShape2D.new()
		base_shape.size = Vector2(px.x, TILE - SPIKE_BASE_TOP)
		var base_col := CollisionShape2D.new()
		base_col.shape = base_shape
		base_col.position = Vector2(px.x / 2.0, (SPIKE_BASE_TOP + TILE) / 2.0)
		base.add_child(base_col)
		add_child(base)
	_update_state()

func _process(delta: float) -> void:
	anim = int(t * 6.0) % 4
	queue_redraw()

func _update_state() -> void:
	if time_on <= 0.0:
		active = true
		modulate.a = 1.0
		return
	var cycle := time_on + time_off
	var m := fposmod(t + phase, cycle)
	active = m < time_on
	if active:
		modulate.a = 1.0
	elif m > cycle - WARN:
		modulate.a = 0.3 if int(t * 10.0) % 2 == 0 else 0.0
	else:
		modulate.a = 0.0

func _physics_process(delta: float) -> void:
	t += delta
	_update_state()
	var wave := 0.5 - 0.5 * cos(TAU * (t + move_phase) / move_period)
	if move_x != 0.0:
		position.x = origin.x + move_x * wave
	if move_y != 0.0:
		position.y = origin.y + move_y * wave
	if not active or dying or ProgrammerMode.enabled or is_decoy:
		return
	for b in get_overlapping_bodies():
		if b is CharacterBody2D:
			dying = true
			LevelTravel.reload_after_death.call_deferred(get_parent(), DEATH_CAUSES[kind])
			return

func _draw() -> void:
	if kind == "spike":
		for cx in size_tiles.x:
			draw_texture_rect_region(tex, Rect2(cx * TILE, 0, TILE, TILE), Rect2(0, 0, TILE, TILE))
		return
	if kind == "poison":
		_draw_cloud()
		return
	if kind == "blade":
		_draw_blade()
		return
	var row := 2 if kind == "lava" else 4
	for cy in size_tiles.y:
		for cx in size_tiles.x:
			var c := anim + (0 if cy == 0 else 4)
			draw_texture_rect_region(tex, Rect2(cx * TILE, cy * TILE, TILE, TILE), Rect2(c * TILE, row * TILE, TILE, TILE))

func _draw_cloud() -> void:
	var px := Vector2(size_tiles * TILE)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(origin.x * 7.0 + origin.y)
	var n := int(size_tiles.x * size_tiles.y * 1.6) + 4
	for i in n:
		var base := Vector2(rng.randf_range(8.0, px.x - 8.0), rng.randf_range(8.0, px.y - 8.0))
		var r := rng.randf_range(7.0, 12.0)
		var wob := Vector2(sin(t * 1.5 + i), cos(t * 1.2 + i * 1.7)) * 3.0
		draw_circle(base + wob, r, Color(0.30, 0.65, 0.18, 0.45))
		draw_circle(base + wob + Vector2(-2, -2), r * 0.7, Color(0.55, 0.90, 0.30, 0.45))

func _draw_blade() -> void:
	var px := Vector2(size_tiles * TILE)
	# rod is only visible below the ceiling block the blade retracts into
	var rod := (position.y - origin.y) - px.y
	if rod > 0.0:
		draw_rect(Rect2(px.x / 2.0 - 2.0, -rod, 4.0, rod), Color("193748"))
		draw_rect(Rect2(px.x / 2.0 - 1.0, -rod, 1.0, rod), Color("6b98a5"))
	draw_rect(Rect2(0, 0, px.x, px.y - 5.0), Color("244858"))
	draw_rect(Rect2(1, 1, px.x - 2, px.y - 8), Color("6996a3"))
	draw_rect(Rect2(0, 0, px.x, 3.0), Color("1c3b4c"))
	draw_rect(Rect2(3, 5, 2, px.y - 13), Color("c8e8df"))
	draw_rect(Rect2(7, 5, 2, px.y - 15), Color("527b8e"))
	draw_rect(Rect2(px.x - 5, 5, 2, px.y - 13), Color("345969"))
	draw_rect(Rect2(px.x / 2 - 2, 4, 4, 2), Color("edb45b"))
	var n := int(px.x / 8.0)
	for i in n:
		draw_colored_polygon(PackedVector2Array([Vector2(i * 8.0, px.y - 5.0), Vector2(i * 8.0 + 8.0, px.y - 5.0), Vector2(i * 8.0 + 4.0, px.y)]), Color("daf0e7"))
	draw_rect(Rect2(0, px.y - 7.0, px.x, 2.0), Color("172e40"))
	for x in range(2, int(px.x) - 2, 6):
		draw_rect(Rect2(x, px.y - 7, 3, 2), Color("ec665b"))
