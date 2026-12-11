extends CanvasLayer

const ACHIEVEMENTS := {
	RunMissions.Mission.GOLD_COINS: ["All Gold Coins", "The Witness loses its Ward."],
	RunMissions.Mission.SECRET_TUNNELS: ["Secret Paths Connected", "The Witness loses its diagonal beams."],
	RunMissions.Mission.DEATHS: ["Death Collector", "The Witness loses its doubles."],
}

var _pending: Array[int] = []
var _was_paused := false

@onready var _overlay: Control = $Overlay
@onready var _title: Label = $Overlay/Center/Card/Content/Title
@onready var _reward: Label = $Overlay/Center/Card/Content/Reward
@onready var _continue: Button = $Overlay/Center/Card/Content/Continue

func _ready() -> void:
	RunMissions.mission_completed.connect(_queue_achievement)
	RunMissions.world_changed.connect(_discard_obsolete_rewards)
	_continue.pressed.connect(_continue_game)

func _queue_achievement(mission: int) -> void:
	if RunMissions.has_flag("witness_defeated") or not ACHIEVEMENTS.has(mission):
		return
	_pending.append(mission)
	if _pending.size() == 1 and not _overlay.visible:
		_show_popup.call_deferred()

func _show_popup() -> void:
	if RunMissions.has_flag("witness_defeated"):
		_discard_obsolete_rewards()
		return
	if _pending.is_empty(): return
	_was_paused = get_tree().paused
	get_tree().paused = true
	_overlay.show()
	_show_next()

func _discard_obsolete_rewards() -> void:
	if not RunMissions.has_flag("witness_defeated"): return
	_pending.clear()
	if _overlay.visible:
		_overlay.hide()
		var dialogue := get_node_or_null("/root/StoryUI")
		if dialogue != null and dialogue.active:
			if not _was_paused: dialogue.was_paused = false
			get_tree().paused = true
		else:
			get_tree().paused = _was_paused

func _show_next() -> void:
	var achievement: Array = ACHIEVEMENTS[_pending.pop_front()]
	_title.text = achievement[0]
	_reward.text = achievement[1]
	_continue.grab_focus()

func _continue_game() -> void:
	if not _pending.is_empty():
		_show_next()
		return
	_overlay.hide()
	get_tree().paused = _was_paused
