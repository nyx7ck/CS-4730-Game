extends Area2D

signal picked

var collected := false
var t := 0.0

func _ready() -> void:
	StoryUI.target(self,Vector2.ZERO,Vector2(17,11))
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24, 14)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	t += delta
	$Sprite2D.position.y = sin(t * 2.5)
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if collected or body != get_parent().get_node("Player"):
		return
	collected = true
	picked.emit()
	queue_free()

func _draw() -> void:
	# A modest warm glint marks the optional detour to the left.
	var pulse := 0.6 + 0.2 * sin(t * 2.5)
	draw_circle(Vector2(8, 0), 14, Color(1.0, 0.7, 0.3, 0.05 * pulse))
	draw_rect(Rect2(14, -1, 2, 1), Color(1, 0.85, 0.5, pulse))
