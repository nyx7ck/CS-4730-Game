extends Node2D

const SanctuaryAltar = preload("res://scenes/levels/level_5/sanctuary_altar.gd")
const SanctuaryGate = preload("res://scenes/levels/level_5/sanctuary_gate.gd")
const Witness = preload("res://scenes/levels/level_5/witness.gd")
const AttackField = preload("res://scenes/levels/level_5/witness_attack_field.gd")

enum Phase { ARRIVAL, SUMMONING, FIGHT, WON, LOST }

const INTRO_DURATION := 2.6
const MASK_REVEAL_START := 1.05
const COMBAT_TINT := Color("9468a4")
const TIER_NAMES := ["Easy", "Medium", "Hard", "Brutal", "Near impossible"]
const MISSION_POWERS := {
	RunMissions.Mission.SECRET_TUNNELS: Witness.Power.REFRACTION,
	RunMissions.Mission.MINIONS: Witness.Power.DOUBLES,
	RunMissions.Mission.CHESTS: Witness.Power.WARD,
	RunMissions.Mission.HIDDEN_SEALS: Witness.Power.SWEEP,
}
const POWER_LABELS := {
	Witness.Power.REFRACTION: "Diagonals",
	Witness.Power.SWEEP: "Sweep",
	Witness.Power.DOUBLES: "Doubles",
	Witness.Power.WARD: "Ward",
}

@export var enable_difficulty_preview := false

static var _preview_tier: int = -1

var _phase: Phase = Phase.ARRIVAL
var _clock: float = 0.0
var _intro_time: float = 0.0
var _victory_time: float = 0.0
var _fight_powers: int = 0

@onready var _altar: SanctuaryAltar = $Altar
@onready var _gate: SanctuaryGate = $Gate
@onready var _gate_sign: Label = $Gate/Sign
@onready var _prompt: Label = $Altar/InteractPrompt
@onready var _player: BramPlayer = $BramPlayer
@onready var _backdrop: TextureRect = $Backdrop
@onready var _witness: Witness = $Witness
@onready var _field: AttackField = $AttackField
@onready var _witness_spawn: Marker2D = $WitnessSpawn
@onready var _witness_landing: Marker2D = $WitnessLanding
@onready var _room_title: Label = $HUD/RoomTitle
@onready var _status: Label = $HUD/Status
@onready var _power_names: Label = $HUD/Powers
@onready var _preview_help: Label = $HUD/PreviewHelp
@onready var _witness_health: ProgressBar = $HUD/WitnessHealth
@onready var _player_health: ProgressBar = $HUD/PlayerHealth
@onready var _cue: Label = $HUD/Cue
@onready var _controls: Label = $HUD/Controls


func _ready() -> void:
	_player.health_changed.connect(_update_player_health)
	_player.died.connect(_on_player_died)
	_witness.health_changed.connect(_update_witness_health)
	_witness.cue_changed.connect(_on_fight_cue)
	_witness.defeated.connect(_on_witness_defeated)
	_update_arrival_status()


func _physics_process(_delta: float) -> void:
	_prompt.visible = _can_activate_altar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_playtest"):
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"interact") and _can_activate_altar():
		_fight_powers = _selected_powers()
		_phase = Phase.SUMMONING
		_prompt.hide()
		_preview_help.hide()
		_power_names.hide()
		_status.text = "The door is closing."
		get_viewport().set_input_as_handled()
	elif enable_difficulty_preview and _phase == Phase.ARRIVAL and event is InputEventKey:
		_select_preview_tier(event)


func _can_activate_altar() -> bool:
	return _phase == Phase.ARRIVAL and _altar.overlaps_body(_player)


func _select_preview_tier(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return
	var key := event.physical_keycode
	if key == KEY_M:
		_preview_tier = -1
	elif key >= KEY_0 and key <= KEY_4:
		_preview_tier = key - KEY_0
	else:
		return
	_update_arrival_status()
	get_viewport().set_input_as_handled()


func _selected_powers() -> int:
	if enable_difficulty_preview and _preview_tier >= 0:
		return Witness.PREVIEW_POWERS[_preview_tier]
	var powers := 0
	for mission: int in MISSION_POWERS:
		if not RunMissions.is_complete(mission):
			powers |= MISSION_POWERS[mission]
	return powers


func _update_arrival_status() -> void:
	var powers := _selected_powers()
	var tier := Witness.count_powers(powers)
	var power_count := "%d power%s" % [tier, "" if tier == 1 else "s"]
	_status.text = "%s  •  %s" % [power_count, TIER_NAMES[tier]]
	var names := PackedStringArray()
	for power: int in POWER_LABELS:
		if (powers & power) != 0:
			names.append(POWER_LABELS[power])
	_power_names.text = "  •  ".join(names)
	_preview_help.visible = enable_difficulty_preview
	if enable_difficulty_preview:
		_preview_help.text = "0–4  Test powers   •   M  Use run missions"
		if _preview_tier >= 0:
			_preview_help.text = "Preview %d   •   0–4  Change   •   M  Use run missions" % _preview_tier


func _process(delta: float) -> void:
	_clock += delta
	if _phase == Phase.SUMMONING:
		_intro_time = minf(INTRO_DURATION, _intro_time + delta)
		_animate_intro()
		if _intro_time >= INTRO_DURATION:
			_start_fight()
	elif _phase == Phase.WON and _victory_time < 1.05:
		_victory_time = minf(1.05, _victory_time + delta)
		var release := smoothstep(0.34, 1.05, _victory_time)
		_gate.set_seal_progress(1.0 - release)
		_backdrop.modulate = COMBAT_TINT.lerp(Color.WHITE, release)
		if _victory_time >= 1.05:
			_gate_sign.text = "EXIT"
			_gate_sign.modulate = Color.WHITE
	_altar.animate_ritual(_clock, _intro_time)


func _animate_intro() -> void:
	var seal := smoothstep(0.03, 0.48, _intro_time)
	_gate.set_seal_progress(seal)
	if seal >= 1.0 and _gate_sign.text != "SEALED":
		_gate_sign.text = "SEALED"
		_gate_sign.modulate = Color("dfaabf")
		_status.text = "The altar is waking."

	var room_shift := smoothstep(0.16, 1.45, _intro_time)
	_backdrop.modulate = Color.WHITE.lerp(COMBAT_TINT, room_shift)
	if _intro_time < MASK_REVEAL_START:
		return

	var rise := smoothstep(MASK_REVEAL_START, INTRO_DURATION, _intro_time)
	var from := _altar.position + Vector2(0, -74)
	_witness.show_summoning(from.lerp(_witness_spawn.position, rise), rise, smoothstep(MASK_REVEAL_START, 1.65, _intro_time))


func _start_fight() -> void:
	_phase = Phase.FIGHT
	_room_title.text = "The Witness"
	_witness_health.show()
	_player_health.show()
	_cue.show()
	_controls.text = "A / D or arrows   Move     Space   Jump     Shift   Roll     J   Strike     R   Restart"
	_update_player_health(_player.health, _player.max_health)
	_witness.begin_fight(_player, _field, _fight_powers, _witness_landing.position)


func _update_player_health(current: int, maximum: int) -> void:
	_player_health.max_value = maximum
	_player_health.value = current
	if _phase == Phase.FIGHT:
		_status.text = "Bram  %d / %d" % [current, maximum]


func _update_witness_health(current: int, maximum: int) -> void:
	_witness_health.max_value = maximum
	_witness_health.value = current


func _on_fight_cue(message: String) -> void:
	if _phase == Phase.FIGHT:
		_cue.text = message


func _on_player_died() -> void:
	if _phase != Phase.FIGHT:
		return
	_phase = Phase.LOST
	_witness.stop_fight()
	_cue.text = "Bram fell. Press R to try again."


func _on_witness_defeated() -> void:
	_phase = Phase.WON
	_room_title.text = "Witness defeated"
	_cue.text = "You saw through the lie."
