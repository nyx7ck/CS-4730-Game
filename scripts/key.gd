extends Area2D

signal collected(is_chest_key: bool)

var is_chest_key := false

func _ready() -> void:
	add_to_group("keys")
	add_to_group("no_coin")
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D:
		collected.emit(is_chest_key)
		queue_free()
