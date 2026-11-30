extends Node
## Mission completions for the current run, shared across scene transitions.
## Call complete_mission once the entire objective is met. Call reset_run at a new game.

enum Mission { SECRET_TUNNELS, MINIONS, CHESTS, HIDDEN_SEALS }

var _completed: int = 0


func complete_mission(mission: Mission) -> void:
	_completed |= 1 << mission


func is_complete(mission: Mission) -> bool:
	return (_completed & (1 << mission)) != 0


func reset_run() -> void:
	_completed = 0
