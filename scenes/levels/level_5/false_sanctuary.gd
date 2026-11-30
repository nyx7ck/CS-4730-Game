extends Node2D

const SanctuaryAltar = preload("res://scenes/levels/level_5/sanctuary_altar.gd")
const SanctuaryGate = preload("res://scenes/levels/level_5/sanctuary_gate.gd")

enum Phase { ARRIVAL, SUMMONING, REVEALED }

const INTRO_DURATION := 2.6
const MASK_REVEAL_START := 1.05
const MASK_DISPLAY_HEIGHT := 104.0

var _phase: Phase = Phase.ARRIVAL
var _clock: float = 0.0
var _intro_time: float = 0.0
var _revealed_at: float = 0.0

@onready var _altar: SanctuaryAltar = $Altar
@onready var _gate: SanctuaryGate = $Gate
@onready var _gate_sign: Label = $Gate/Sign
@onready var _prompt: Label = $Altar/InteractPrompt
@onready var _player: BramPlayer = $BramPlayer
@onready var _backdrop: TextureRect = $Backdrop
@onready var _witness: Sprite2D = $Witness
@onready var _witness_spawn: Marker2D = $WitnessSpawn
@onready var _status: Label = $HUD/Status
@onready var _witness_scale := MASK_DISPLAY_HEIGHT / _witness.texture.get_height()


func _physics_process(_delta: float) -> void:
	_prompt.visible = _can_activate_altar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_playtest"):
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"interact") and _can_activate_altar():
		_phase = Phase.SUMMONING
		_prompt.hide()
		_status.text = "The door is closing."
		get_viewport().set_input_as_handled()


func _can_activate_altar() -> bool:
	return _phase == Phase.ARRIVAL and _altar.overlaps_body(_player)


func _process(delta: float) -> void:
	_clock += delta
	if _phase == Phase.SUMMONING:
		_intro_time = minf(INTRO_DURATION, _intro_time + delta)
		_animate_intro()
		if _intro_time >= INTRO_DURATION:
			_phase = Phase.REVEALED
			_revealed_at = _clock
			_status.text = "The Witness"
			_status.modulate = Color("edd0ff")
	elif _phase == Phase.REVEALED:
		_witness.position.y = _witness_spawn.position.y + sin((_clock - _revealed_at) * 2.8) * 3.5
	_altar.animate_ritual(_clock, _intro_time)


func _animate_intro() -> void:
	var seal := smoothstep(0.03, 0.48, _intro_time)
	_gate.set_seal_progress(seal)
	if seal >= 1.0 and _gate_sign.text != "SEALED":
		_gate_sign.text = "SEALED"
		_gate_sign.modulate = Color("dfaabf")
		_status.text = "The altar is waking."

	var room_shift := smoothstep(0.16, 1.45, _intro_time)
	_backdrop.modulate = Color.WHITE.lerp(Color("9468a4"), room_shift)
	if _intro_time < MASK_REVEAL_START:
		return

	var rise := smoothstep(MASK_REVEAL_START, INTRO_DURATION, _intro_time)
	_witness.show()
	_witness.position = (_altar.position + Vector2(0, -74)).lerp(_witness_spawn.position, rise)
	_witness.scale = Vector2.ONE * _witness_scale * lerpf(0.32, 1.0, rise)
	_witness.self_modulate.a = smoothstep(MASK_REVEAL_START, 1.65, _intro_time)
