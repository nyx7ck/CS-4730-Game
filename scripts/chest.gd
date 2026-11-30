extends Area2D

signal touched

const FRAME_OPEN := 8
var opened := false

func _ready() -> void:
	add_to_group("no_coin")
	body_entered.connect(func(b: Node) -> void:
		if b is CharacterBody2D and not opened:
			touched.emit())

func open() -> void:
	opened = true
	$Sprite2D.frame = FRAME_OPEN
