extends Area2D

signal touched(cage: Area2D)

@export var closed_frame := 13
@export var open_frame := 14
var opened := false

func _ready() -> void:
	add_to_group("no_coin")
	add_to_group("cages")
	$Sprite2D.frame = closed_frame
	body_entered.connect(func(b: Node) -> void:
		if b is CharacterBody2D and not opened:
			touched.emit(self))

func open() -> void:
	opened = true
	$Sprite2D.frame = open_frame
