extends Node
## Visual demo for recordings: fills throwaway storage with sample levels, opens My Levels.
##   godot --path . -- --test demo_my_levels


func _ready() -> void:
	CustomLevels.path = "user://test_custom_levels.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CustomLevels.path))
	for i in [3, 8, 12, 20, 33, 47]:
		CustomLevels.store("My take on " + Save.levels[i].name, Save.levels[i].data)
	CustomLevels.store("Work in progress", LevelCodec.encode([{"type": 2, "color": 0, "x": 3, "y": 3}]))
	CustomLevels.record_time("My take on Lock and Key", 7.25)
	Game.start.call_deferred(MyLevelsScreen.create())
	tree_exiting.connect(func(): DirAccess.remove_absolute(ProjectSettings.globalize_path(CustomLevels.path)))
