extends Node
## Mission completions and level discoveries for the current run.
## Call complete_mission once the entire objective is met. Call reset_run at a new game.

signal mission_completed(mission: Mission)

enum Mission { SECRET_TUNNELS, MINIONS, CHESTS, HIDDEN_SEALS, GOLD_COINS, DEATHS, STONE_SWORD }
enum Tunnel { LAVA_SHAFT, LAB_CHUTE, CAVE_SEAM, SERVICE_BREACH, RESCUE_DOOR }
enum Death { LAVA, SPIKES, POISON, BLADE, ARROW, MONSTER, FALL, WITNESS }

const REQUIRED_TUNNEL_GROUPS := [
	1 << Tunnel.SERVICE_BREACH, # 1↔2 is mandatory.
	(1 << Tunnel.RESCUE_DOOR) | (1 << Tunnel.LAB_CHUTE), # 2↔3 or 2↔4.
	(1 << Tunnel.CAVE_SEAM) | (1 << Tunnel.LAVA_SHAFT), # 3↔4 or 1↔3.
]
const GOLD_LEVELS := [1, 2, 3]
const ALL_DEATHS := (1 << (Death.WITNESS + 1)) - 1

var _completed: int = 0
var _discovered_tunnels: int = 0
var _discovered_levels: int = 0
var _deaths: int = 0
var _gold_layouts: Dictionary[int, Array] = {}
var _collected_gold: Dictionary[int, Dictionary] = {}
const CAVE_ENEMY_COUNT := 6
signal world_changed
var story: Dictionary = {}

func _ready() -> void:
	# A new application process always starts a fresh journey. Room reloads keep
	# this autoload alive, preserving progress only within the current session.
	reset_run()

func has_flag(id: String) -> bool:
	return bool(story.get("flags", {}).get(id, false))

func set_flag(id: String, value := true) -> void:
	story.flags[id] = value
	checkpoint()

func checkpoint() -> void:
	world_changed.emit()

func all_levels_visited() -> bool:
	return (_discovered_levels & 62) == 62

func visited_level_count() -> int:
	var count := 0
	for number in range(1,6):
		count += int(is_level_discovered(number))
	return count

func rescue_keys() -> int:
	return int(story.get("keys", 0))

func grant_rescue_key(id: String) -> bool:
	if has_flag(id):
		return false
	story.keys += 1
	set_flag(id)
	return true

func prisoner_freed(index: int) -> bool:
	return index in story.get("freed", [])

func free_prisoner(index: int) -> bool:
	if prisoner_freed(index) or rescue_keys() <= 0:
		return false
	story.keys -= 1
	story.freed.append(index)
	checkpoint()
	return true

func cave_cleared() -> bool:
	return story.get("enemies", {}).size() >= CAVE_ENEMY_COUNT

func mark_enemy_dead(id: String) -> void:
	story.enemies[id] = true
	checkpoint()

func final_route() -> String:
	var freed: Array = story.get("freed", [])
	if freed.is_empty():
		return "feral"
	if freed.size() == 2:
		return "ally" if cave_cleared() else "betrayal"
	return "ally" if int(story.good_cage) in freed else "betrayal"

func complete_mission(mission: Mission) -> void:
	if is_complete(mission):
		return
	_completed |= 1 << mission
	mission_completed.emit(mission)
	checkpoint()


func is_complete(mission: Mission) -> bool:
	return (_completed & (1 << mission)) != 0


func discover_tunnel(tunnel: Tunnel) -> void:
	_discovered_tunnels |= 1 << tunnel
	checkpoint()
	for group: int in REQUIRED_TUNNEL_GROUPS:
		if (_discovered_tunnels & group) == 0:
			return
	complete_mission(Mission.SECRET_TUNNELS)


func is_tunnel_discovered(tunnel: Tunnel) -> bool:
	return (_discovered_tunnels & (1 << tunnel)) != 0


func discover_level(number: int) -> void:
	if number < 1 or number > 5: return
	_discovered_levels |= 1 << number
	if visited_level_count() >= 3:
		story.flags["seal_open"] = true
	checkpoint()


func is_level_discovered(number: int) -> bool:
	return (_discovered_levels & (1 << number)) != 0


func record_death(cause: Death) -> void:
	_deaths |= 1 << cause
	if death_count() >= 5:
		complete_mission(Mission.DEATHS)
	checkpoint()

func death_count() -> int:
	var count := 0
	for cause in 8:
		count += int((_deaths & (1 << cause)) != 0)
	return count


func has_died_to(cause: Death) -> bool:
	return (_deaths & (1 << cause)) != 0


func gold_layout(level: int, generate: Callable) -> Array[Vector2]:
	if not _gold_layouts.has(level):
		_gold_layouts[level] = generate.call()
		_collected_gold[level] = {}
		checkpoint()
	return _gold_layouts[level]


func has_gold(level: int, at: Vector2) -> bool:
	return _collected_gold[level].has(at)


func collect_gold(level: int, at: Vector2) -> void:
	_collected_gold[level][at] = true
	checkpoint()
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
	story = {"seed": randi(),"good_cage": randi_range(0,1),"key_slot": randi_range(0,1),"real_runner": randi_range(0,3),"freed": [],"keys": 0,"flags": {},"enemies": {}}
	checkpoint()
