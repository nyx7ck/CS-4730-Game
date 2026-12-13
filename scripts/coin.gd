extends Area2D

signal collected

const DEFAULT_TEXTURE := preload("res://assets/lab/credits.png")

@export var texture: Texture2D = DEFAULT_TEXTURE
var _level_number: int
var sprite := Sprite2D.new()
var t := randf() * 4.0

static func spawn_gold(level: Node2D, number: int, generate: Callable, on_collected: Callable, coin_texture: Texture2D = DEFAULT_TEXTURE) -> void:
	for at in RunMissions.gold_layout(number, generate):
		if RunMissions.has_gold(number, at):
			continue
		var coin := Area2D.new()
		coin.set_script(load("res://scripts/coin.gd"))
		coin._level_number = number
		coin.texture = coin_texture
		coin.position = at
		coin.collected.connect(on_collected)
		level.add_child(coin)

func _ready() -> void:
	sprite.texture = texture
	sprite.hframes = 4
	add_child(sprite)
	var shape := CircleShape2D.new()
	shape.radius = 6.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	t += delta
	sprite.frame = int(t * 8.0) % 4
	sprite.position.y = sin(t * 3.0) * 1.5

func _on_body_entered(body: Node) -> void:
	if body != get_parent().get_node("Player") or is_queued_for_deletion():
		return
	queue_free()
	RunMissions.collect_gold(_level_number, position)
	GameAudio.play_effect(GameAudio.COIN, -12.0)
	collected.emit()
