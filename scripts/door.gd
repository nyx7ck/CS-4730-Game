extends Area2D

signal entered(unlocked: bool)

const FRAME_OPEN := 10
var unlocked := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func unlock() -> void:
	unlocked = true
	$Sprite2D.frame = FRAME_OPEN

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D:
		entered.emit(unlocked)
