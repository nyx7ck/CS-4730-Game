extends Node2D

const SanctuaryAltar = preload("res://scenes/levels/level_5/sanctuary_altar.gd")
const SanctuaryGate = preload("res://scenes/levels/level_5/sanctuary_gate.gd")
const Witness = preload("res://scenes/levels/level_5/witness.gd")
const AttackField = preload("res://scenes/levels/level_5/witness_attack_field.gd")
const WITNESS_SCENE = preload("res://scenes/levels/level_5/witness.tscn")
const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")

enum Phase { ARRIVAL, SUMMONING, FIGHT, WON, LOST, AFTERMATH, CREDITS }
const CREDITS_SCENE := "res://scenes/ending/credits.tscn"

const INTRO_DURATION := 2.6
const MASK_REVEAL_START := 1.05
const GATE_REOPEN_TIME := 1.05
const COMBAT_TINT := Color("9468a4")
const TIER_NAMES := ["Easy", "Medium", "Hard", "Brutal", "Near impossible"]
const MISSION_POWERS := {
	RunMissions.Mission.SECRET_TUNNELS: Witness.Power.REFRACTION,
	RunMissions.Mission.DEATHS: Witness.Power.DOUBLES,
	RunMissions.Mission.GOLD_COINS: Witness.Power.WARD,
	RunMissions.Mission.STONE_SWORD: Witness.Power.SWEEP,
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
var _fight_route := "feral"
var _companion: Area2D
var _boss_fallen := false
var _retry_pending := false
var _spirit_flame: Node2D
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
	StoryUI.enter_level(self,5)
	_witness_health.step = 0.0
	_room_title.hide()
	_status.hide()
	_power_names.hide()
	_controls.hide()
	_gate_sign.text = ""
	_gate_sign.hide()
	_gate_prompt.text = ""
	_gate_prompt.hide()
	_prompt.text = ""
	_prompt.hide()
	_spirit_flame = Node2D.new()
	_spirit_flame.name = "SpiritFlame"
	_spirit_flame.set_script(preload("res://scripts/gameplay/spirit_flame.gd"))
	_spirit_flame.position = Vector2(0,-66)
	_altar.add_child(_spirit_flame)
	_spirit_flame.set_active(not RunMissions.has_flag("ending_complete"))
	if RunMissions.has_flag("ending_complete"):
		_phase = Phase.WON
		_victory_time = GATE_REOPEN_TIME
		_prepare_final_exit()
	get_tree().root.content_scale_size = Vector2i(640, 360)
	_player.health_changed.connect(_update_player_health)
	_player.died.connect(_on_player_died)
	for index in LevelTravel.PLATFORMER_LEVELS.size():
		var button := _level_buttons.get_child(index) as Button
		button.pressed.connect(_travel_to_level.bind(index))
	_cancel_button.pressed.connect(_close_level_menu)
	_update_arrival_status()


func _physics_process(_delta: float) -> void:
	if _phase == Phase.LOST: _cue.text = _retry_hint()
	_prompt.hide()
	_gate_prompt.hide()
	_gate_sign.hide()
	_spirit_flame.set_active(_phase == Phase.ARRIVAL and not _level_menu.visible)



func _unhandled_input(event: InputEvent) -> void:
	if _phase == Phase.CREDITS:
		get_viewport().set_input_as_handled()
		return
	if _phase == Phase.LOST:
		if event.is_action_pressed("interact") and not _retry_pending:
			_retry_pending = true
			get_viewport().set_input_as_handled()
			get_tree().reload_current_scene.call_deferred()
		return
	if _level_menu.visible:
		if event.is_action_pressed(&"ui_cancel"):
			_close_level_menu()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"interact"):
		if _can_use_gate():
			if _phase == Phase.WON:
				_begin_credits()
			else:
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
	if _phase != Phase.ARRIVAL or RunMissions.has_flag("ending_complete"):
		return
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
	if _phase != Phase.ARRIVAL or RunMissions.has_flag("ending_complete") or not RunMissions.is_level_discovered(index + 1):
		return
	if LevelTravel.return_to_level(get_tree(), index) != OK:
		_close_level_menu()


func _summon_witness() -> void:
	if RunMissions.has_flag("ending_complete"):
		StoryUI.speak("Bram",["It is over. There is nothing left to summon."])
		return
	_fight_route = RunMissions.final_route()
	if RunMissions.has_flag("witness_defeated"):
		_fight_route = str(RunMissions.story.get("final_route",_fight_route))
		_boss_fallen = true
		_resolve_after_boss()
		return
	_fight_powers = _selected_powers()
	_phase = Phase.SUMMONING
	GameAudio.play_witness_music()
	GameAudio.play_effect(GameAudio.SUMMON)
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
			_prepare_final_exit()
	_altar.animate_ritual(_clock, _intro_time)


func _animate_intro() -> void:
	var seal := smoothstep(0.03, 0.48, _intro_time)
	_gate.set_seal_progress(seal)
	if seal >= 1.0:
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
	_controls.text = "Left stick / A-D   Move     Y / Space   Jump     A / X   Attack     B / Q   Switch"
	_update_player_health(_player.health, _player.max_health)
	_witness.begin_fight(_player, _field, _fight_powers, _witness_landing.position)
	if _fight_route == "ally":
		_spawn_companion("ally")
		StoryUI.once("ally_arrival","Stranger",["You opened my cage. Now let me stand beside you.","You still do not remember me, do you? Stay close. We will face this together."])
	elif _fight_route == "feral" and not RunMissions.has_flag("dog_dead"):
		_spawn_companion("feral")
		StoryUI.once("feral_arrival","Bram",["The hound! Why is it answering the Witness?", "It cannot recognize me. The altar has given it another master."])


func _update_player_health(current: int, maximum: int) -> void:
	_player_health.max_value = maximum
	_player_health.value = current
	if _phase == Phase.FIGHT:
		_status.text = "Bram  %d / %d" % [current, maximum]


func _update_witness_health(current: float, maximum: float) -> void:
	_witness_health.max_value = maximum
	_witness_health.value = current


func _on_fight_cue(message: String) -> void:
	if _phase == Phase.FIGHT:
		_cue.text = message


func _on_player_died() -> void:
	if _phase != Phase.FIGHT and _phase != Phase.AFTERMATH: return
	var cause := RunMissions.Death.WITNESS if _phase==Phase.FIGHT else RunMissions.Death.MONSTER
	_phase = Phase.LOST
	GameAudio.stop_music()
	if is_instance_valid(_witness): _witness.stop_fight()
	if is_instance_valid(_companion): _companion.set_physics_process(false)
	RunMissions.record_death(cause)
	_cue.show()
	_cue.text = _retry_hint()

func _retry_hint() -> String:
	return "Bram fell. X / Right stick down  Retry" if not Input.get_connected_joypads().is_empty() else "Bram fell. E  Retry"

func _on_witness_defeated() -> void:
	_boss_fallen = true
	RunMissions.story.final_route = _fight_route
	RunMissions.set_flag("witness_defeated")
	if is_instance_valid(_companion) and _fight_route=="ally":
		_companion.set_physics_process(false)
	_resolve_after_boss()

func _spawn_companion(side: String) -> void:
	var unit := Area2D.new()
	unit.set_script(preload("res://scripts/gameplay/story_companion.gd"))
	unit.allegiance = side
	unit.position = Vector2(440,300)
	unit.encounter_finished.connect(_on_story_enemy_defeated)
	add_child(unit)
	_companion = unit

func _resolve_after_boss() -> void:
	_witness_health.hide()
	_cue.show()
	if _fight_route=="betrayal" and not RunMissions.has_flag("betrayer_defeated"):
		_phase = Phase.AFTERMATH
		GameAudio.play_witness_music()
		_cue.text = "An unfinished promise"
		_gate.set_seal_progress(1.0)
		_spawn_companion("betrayer")
		var pursuit := "The creatures you left alive hid my footsteps. You never heard me following." if RunMissions.story.freed.size()==2 else "I have followed you all this way. Now your work is done."
		StoryUI.once("betrayal_reveal","Prisoner",["You actually did it. You killed the Witness.",pursuit,"Come, hound. One last loose end."])
	elif _fight_route=="feral" and not RunMissions.has_flag("dog_dead"):
		_phase = Phase.AFTERMATH
		GameAudio.play_witness_music()
		if not is_instance_valid(_companion): _spawn_companion("feral")
		_cue.text = "The hound still answers the fallen altar"
	else:
		_finish_story()

func _on_story_enemy_defeated() -> void:
	if _fight_route=="betrayal": RunMissions.set_flag("betrayer_defeated")
	if _boss_fallen: _finish_story()

func _finish_story() -> void:
	_phase = Phase.WON
	GameAudio.stop_music()
	GameAudio.play_effect(GameAudio.VICTORY)
	_victory_time = 0.0
	RunMissions.set_flag("ending_complete")
	_room_title.text = "The journey remembered"
	_cue.text = "Journey complete. The exit is opening."
	_player_health.hide()
	_level_menu.hide()
	if _fight_route=="ally":
		var words := ["We grew up together, Bram. You taught that hound to follow us through the fields.","When you vanished, we both kept searching. Your memories may be broken, but you were never alone."]
		if RunMissions.has_flag("dog_dead"):
			words.append("I wish it could have seen you remember.")
		else:
			words.append("The hound rests its head against your hand. This time, it knows you.")
		StoryUI.once("friend_reveal","Old friend",words)
	else:
		StoryUI.once("lonely_ending","Bram",["The silence returns. So do pieces of a life I thought I had lost.","That hound was mine. Someone here knew me... before all of this.","I will carry that memory out of this place."])

func _prepare_final_exit() -> void:
	_gate.set_seal_progress(0.0)
	_gate.set_exit_glow(true)
	_gate_sign.text = ""
	_gate_sign.hide()
	_gate_prompt.text = ""
	_gate_prompt.hide()
	_cue.hide()
	_player_health.hide()
	_level_menu.hide()
	_backdrop.modulate = Color.WHITE

func _begin_credits() -> void:
	if _phase != Phase.WON or not _can_use_gate():
		return
	_phase = Phase.CREDITS
	_player.velocity = Vector2.ZERO
	_player.set_physics_process(false)
	_level_menu.hide()
	_gate_prompt.hide()
	_prompt.hide()
	StoryUI.cinematic_mode = true
	StoryUI.hide()
	ProgrammerMode.hide()
	var fade_layer := CanvasLayer.new()
	fade_layer.name = "EndingFade"
	fade_layer.layer = 100
	add_child(fade_layer)
	var veil := ColorRect.new()
	veil.name = "Black"
	veil.color = Color(0,0,0,0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(veil)
	var fade := create_tween()
	fade.tween_property(veil,"color:a",1.0,0.85)
	fade.tween_callback(func(): get_tree().change_scene_to_file(CREDITS_SCENE))
