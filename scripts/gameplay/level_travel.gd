extends RefCounted

const SANCTUARY := "res://scenes/levels/level_5/false_sanctuary.tscn"
const PLATFORMER_LEVELS := [
	"res://level_1.tscn",
	"res://level_2.tscn",
	"res://level_3.tscn",
	"res://level_4.tscn",
]

static var _arrival_scene := ""
static var _arrival_passage: StringName
const SANCTUARY_ARRIVAL := &"SanctuaryArrival"

static func return_to_level(tree: SceneTree, index: int) -> Error:
	if index < 0 or index >= PLATFORMER_LEVELS.size():
		return ERR_INVALID_PARAMETER
	if not _arrival_scene.is_empty():
		return ERR_BUSY
	_arrival_scene = PLATFORMER_LEVELS[index]
	_arrival_passage = SANCTUARY_ARRIVAL
	var result := tree.change_scene_to_file(_arrival_scene)
	if result != OK:
		_arrival_scene = ""
		_arrival_passage = &""
	return result

static func take_passage(level: Node, destination: int, passage: StringName, tunnel: int) -> void:
	if not level.is_inside_tree():
		return
	var tree := level.get_tree()
	if tree.current_scene != level or level.finished or not _arrival_scene.is_empty():
		return
	_arrival_scene = PLATFORMER_LEVELS[destination - 1]
	_arrival_passage = passage
	if tree.change_scene_to_file(_arrival_scene) != OK:
		_arrival_scene = ""
		return
	RunMissions.discover_tunnel(tunnel)

static func arrives_at(level: Node, passage: StringName) -> bool:
	if _arrival_scene != level.scene_file_path or _arrival_passage != passage:
		return false
	_arrival_scene = ""
	_arrival_passage = &""
	return true

static func use_platformer_view(tree: SceneTree) -> void:
	tree.root.content_scale_size = Vector2i(800, 480)

static func enter_platformer_level(tree: SceneTree, number: int, level: Node2D) -> void:
	use_platformer_view(tree)
	RunMissions.discover_level(number)
	if arrives_at(level, SANCTUARY_ARRIVAL):
		var player := level.get_node("Player") as CharacterBody2D
		var arrival := level.get_node("SanctuaryArrival") as Marker2D
		player.global_position = arrival.global_position
		player.velocity = Vector2.ZERO
		player.spawn_position = player.position

static func reload_after_death(level: Node, cause: RunMissions.Death) -> void:
	if not level.is_inside_tree():
		return
	var tree := level.get_tree()
	if tree.current_scene != level or level.finished:
		return
	RunMissions.record_death(cause)
	GameAudio.play_effect(GameAudio.DEATH)
	tree.reload_current_scene()

static func return_to_sanctuary_after_clear(level: Node) -> void:
	var tree := level.get_tree()
	await tree.create_timer(1.0, false).timeout
	if is_instance_valid(level) and tree.current_scene == level:
		tree.change_scene_to_file(SANCTUARY)
