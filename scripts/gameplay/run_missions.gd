extends Node
## Mission completions and level discoveries for the current run.
## Call complete_mission once the entire objective is met. Call reset_run at a new game.

signal mission_completed(mission: Mission)

enum Mission { SECRET_TUNNELS, MINIONS, CHESTS, HIDDEN_SEALS, GOLD_COINS, DEATHS }
enum Tunnel { LAVA_SHAFT, LAB_CHUTE, CAVE_SEAM, SERVICE_BREACH }
enum Death { LAVA, SPIKES, POISON, BLADE, ARROW, MONSTER, FALL, WITNESS }

const MISSION_TUNNELS := (1 << Tunnel.LAVA_SHAFT) | (1 << Tunnel.LAB_CHUTE) | (1 << Tunnel.CAVE_SEAM) | (1 << Tunnel.SERVICE_BREACH)
const GOLD_LEVELS := [1, 2, 3]
const ALL_DEATHS := (1 << (Death.WITNESS + 1)) - 1

var _completed: int = 0
var _discovered_tunnels: int = 0
var _discovered_levels: int = 0
var _deaths: int = 0
var _gold_layouts: Dictionary[int, Array] = {}
var _collected_gold: Dictionary[int, Dictionary] = {}


func complete_mission(mission: Mission) -> void:
	if is_complete(mission):
		return
	_completed |= 1 << mission
	mission_completed.emit(mission)


func is_complete(mission: Mission) -> bool:
	return (_completed & (1 << mission)) != 0


func discover_tunnel(tunnel: Tunnel) -> void:
	_discovered_tunnels |= 1 << tunnel
	if (_discovered_tunnels & MISSION_TUNNELS) == MISSION_TUNNELS:
		complete_mission(Mission.SECRET_TUNNELS)


func is_tunnel_discovered(tunnel: Tunnel) -> bool:
	return (_discovered_tunnels & (1 << tunnel)) != 0


func discover_level(number: int) -> void:
	_discovered_levels |= 1 << number


func is_level_discovered(number: int) -> bool:
	return (_discovered_levels & (1 << number)) != 0


func record_death(cause: Death) -> void:
	_deaths |= 1 << cause
	if _deaths == ALL_DEATHS:
		complete_mission(Mission.DEATHS)


func has_died_to(cause: Death) -> bool:
	return (_deaths & (1 << cause)) != 0


func gold_layout(level: int, generate: Callable) -> Array[Vector2]:
	if not _gold_layouts.has(level):
		_gold_layouts[level] = generate.call()
		_collected_gold[level] = {}
	return _gold_layouts[level]


func has_gold(level: int, at: Vector2) -> bool:
	return _collected_gold[level].has(at)


func collect_gold(level: int, at: Vector2) -> void:
	_collected_gold[level][at] = true
	for gold_level in GOLD_LEVELS:
		if not _gold_layouts.has(gold_level) or gold_collected(gold_level) < gold_total(gold_level):
			return
	complete_mission(Mission.GOLD_COINS)


func gold_collected(level: int) -> int:
	return _collected_gold[level].size()


func gold_total(level: int) -> int:
	return _gold_layouts[level].size()


func reset_run() -> void:
	_completed = 0
	_discovered_tunnels = 0
	_discovered_levels = 0
	_deaths = 0
	_gold_layouts.clear()
	_collected_gold.clear()
