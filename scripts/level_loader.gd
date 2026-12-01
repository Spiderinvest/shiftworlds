extends Node

## Boots the selected level scene and adds it as a child of this root.


func _ready() -> void:
	var level: int = clampi(Main.selected_level, 1, 15)
	var path: String = "res://scenes/level_%d.tscn" % level
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		push_error("LevelLoader: failed to load %s, falling back to level 1." % path)
		packed = load("res://scenes/level_1.tscn") as PackedScene
	if packed == null:
		push_error("LevelLoader: failed to load fallback level_1.tscn.")
		return
	var instance: Node = packed.instantiate()
	add_child(instance)
