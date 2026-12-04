extends CanvasLayer

const ACHIEVEMENTS := {
	RunMissions.Mission.GOLD_COINS: ["All Gold Coins", "The Witness loses its Ward."],
	RunMissions.Mission.SECRET_TUNNELS: ["All Four Secret Tunnels", "The Witness loses its diagonal beams."],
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
	_continue.pressed.connect(_continue_game)

func _queue_achievement(mission: int) -> void:
	if not ACHIEVEMENTS.has(mission):
		return
	_pending.append(mission)
	if _pending.size() == 1 and not _overlay.visible:
		_show_popup.call_deferred()

func _show_popup() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	_overlay.show()
	_show_next()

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
