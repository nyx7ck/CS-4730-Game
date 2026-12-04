extends "res://scripts/player.gd"

@onready var _bram: AnimatedSprite2D = $AnimatedSprite2D

func is_facing_left() -> bool:
	return _bram.flip_h

func _animate(dir: float, _delta: float) -> void:
	if dir != 0.0:
		_bram.flip_h = dir < 0.0
	if not is_on_floor():
		_bram.play(&"airborne")
	else:
		_bram.play(&"run" if dir != 0.0 else &"idle")
