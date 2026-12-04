extends Node2D

const SanctuaryAltar = preload("res://scenes/levels/level_5/sanctuary_altar.gd")
const SanctuaryGate = preload("res://scenes/levels/level_5/sanctuary_gate.gd")
const Witness = preload("res://scenes/levels/level_5/witness.gd")
const AttackField = preload("res://scenes/levels/level_5/witness_attack_field.gd")
const WITNESS_SCENE = preload("res://scenes/levels/level_5/witness.tscn")
const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")

enum Phase { ARRIVAL, SUMMONING, FIGHT, WON, LOST }

const INTRO_DURATION := 2.6
const MASK_REVEAL_START := 1.05
const GATE_REOPEN_TIME := 1.05
const COMBAT_TINT := Color("9468a4")
const TIER_NAMES := ["Easy", "Medium", "Hard", "Brutal", "Near impossible"]
const MISSION_POWERS := {
	RunMissions.Mission.SECRET_TUNNELS: Witness.Power.REFRACTION,
	RunMissions.Mission.MINIONS: Witness.Power.DOUBLES,
	RunMissions.Mission.DEATHS: Witness.Power.DOUBLES,
	RunMissions.Mission.CHESTS: Witness.Power.WARD,
	RunMissions.Mission.GOLD_COINS: Witness.Power.WARD,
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
var _witness: Witness

@onready var _altar: SanctuaryAltar = $Altar
@onready var _gate: SanctuaryGate = $Gate
@onready var _gate_sign: Label = $Gate/Sign
@onready var _gate_prompt: Label = $Gate/InteractPrompt
@onready var _prompt: Label = $Altar/InteractPrompt
@onready var _player: BramPlayer = $BramPlayer
@onready var _backdrop: TextureRect = $Backdrop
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
@onready var _level_menu: PanelContainer = $HUD/LevelMenu
@onready var _level_buttons: VBoxContainer = $HUD/LevelMenu/Content/LevelButtons
@onready var _level_menu_title: Label = $HUD/LevelMenu/Content/Title
@onready var _cancel_button: Button = $HUD/LevelMenu/Content/Cancel


func _ready() -> void:
	get_tree().root.content_scale_size = Vector2i(640, 360)
	_player.health_changed.connect(_update_player_health)
	_player.died.connect(_on_player_died)
	for index in LevelTravel.PLATFORMER_LEVELS.size():
		var button := _level_buttons.get_child(index) as Button
		button.pressed.connect(_travel_to_level.bind(index))
	_cancel_button.pressed.connect(_close_level_menu)
	_update_arrival_status()


func _physics_process(_delta: float) -> void:
	_prompt.visible = not _level_menu.visible and _can_activate_altar()
	_gate_prompt.visible = not _level_menu.visible and _can_use_gate()


func _unhandled_input(event: InputEvent) -> void:
	if _level_menu.visible:
		if event.is_action_pressed(&"ui_cancel"):
			_close_level_menu()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"restart_playtest"):
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"interact"):
		if _can_use_gate():
			_open_level_menu()
		elif _can_activate_altar():
			_summon_witness()
		else:
			return
		get_viewport().set_input_as_handled()
	elif enable_difficulty_preview and _phase == Phase.ARRIVAL and event is InputEventKey:
		_select_preview_tier(event)


func _can_activate_altar() -> bool:
	return _phase == Phase.ARRIVAL and _altar.overlaps_body(_player)


func _can_use_gate() -> bool:
	var gate_open := _phase == Phase.ARRIVAL or (_phase == Phase.WON and _victory_time >= GATE_REOPEN_TIME)
	var offset := _player.position - _gate.position
	return gate_open and absf(offset.x) <= 38.0 and absf(offset.y) <= 32.0


func _open_level_menu() -> void:
	_player.velocity = Vector2.ZERO
	_player.set_physics_process(false)
	_gate_prompt.hide()
	var first_destination: Button
	for index in LevelTravel.PLATFORMER_LEVELS.size():
		var button := _level_buttons.get_child(index) as Button
		button.visible = RunMissions.is_level_discovered(index + 1)
		if button.visible and first_destination == null:
			first_destination = button
	_level_buttons.visible = first_destination != null
	_level_menu_title.text = "Return to a level" if first_destination else "No levels discovered"
	_level_menu.show()
	_level_menu.reset_size()
	_level_menu.position.y = (get_viewport_rect().size.y - _level_menu.size.y) * 0.5
	var focus := first_destination if first_destination else _cancel_button
	focus.grab_focus()


func _close_level_menu() -> void:
	_level_menu.hide()
	_player.set_physics_process(true)


func _travel_to_level(index: int) -> void:
	if not RunMissions.is_level_discovered(index + 1):
		return
	if get_tree().change_scene_to_file(LevelTravel.PLATFORMER_LEVELS[index]) != OK:
		_close_level_menu()


func _summon_witness() -> void:
	_fight_powers = _selected_powers()
	_phase = Phase.SUMMONING
	_prompt.hide()
	_preview_help.hide()
	_power_names.hide()
	_status.text = "The door is closing."
	_witness = WITNESS_SCENE.instantiate() as Witness
	_witness.position = _witness_spawn.position
	_witness.health_changed.connect(_update_witness_health)
	_witness.cue_changed.connect(_on_fight_cue)
	_witness.defeated.connect(_on_witness_defeated)
	add_child(_witness)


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
	var powers := Witness.ALL_POWERS
	for mission: int in MISSION_POWERS:
		if RunMissions.is_complete(mission):
			powers &= ~int(MISSION_POWERS[mission])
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
	elif _phase == Phase.WON and _victory_time < GATE_REOPEN_TIME:
		_victory_time = minf(GATE_REOPEN_TIME, _victory_time + delta)
		var release := smoothstep(0.34, GATE_REOPEN_TIME, _victory_time)
		_gate.set_seal_progress(1.0 - release)
		_backdrop.modulate = COMBAT_TINT.lerp(Color.WHITE, release)
		if _victory_time >= GATE_REOPEN_TIME:
			_gate_sign.text = "LEVELS"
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
	RunMissions.record_death(RunMissions.Death.WITNESS)
	_cue.text = "Bram fell. Press R to try again."


func _on_witness_defeated() -> void:
	_phase = Phase.WON
	_room_title.text = "Witness defeated"
	_cue.text = "You saw through the lie."
