extends RefCounted

const SANCTUARY := "res://scenes/levels/level_5/false_sanctuary.tscn"
const PLATFORMER_LEVELS := [
	"res://level_1.tscn",
	"res://level_2.tscn",
	"res://level_3.tscn",
	"res://level_4.tscn",
]

static func use_platformer_view(tree: SceneTree) -> void:
	tree.root.content_scale_size = Vector2i(800, 480)

static func return_to_sanctuary_after_clear(level: Node) -> void:
	var tree := level.get_tree()
	await tree.create_timer(1.0).timeout
	if is_instance_valid(level) and tree.current_scene == level:
		tree.change_scene_to_file(SANCTUARY)
