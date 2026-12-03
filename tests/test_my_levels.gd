extends Node
## My Levels flow (headless, throwaway save files):
##   godot --headless --path . --fixed-fps 60 -- --test test_my_levels

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		failures += 1
	print("%s  %s%s" % ["PASS" if ok else "FAIL", name, ("   (" + detail + ")") if detail != "" else ""])


func _wait(frames: int) -> void:
	for f in frames:
		await get_tree().physics_frame


func _press(action: String, frames: int) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await _wait(frames)
	e = InputEventAction.new()
	e.action = action
	e.pressed = false
	Input.parse_input_event(e)


func _run() -> void:
	var tree := get_tree()
	CustomLevels.path = "user://test_custom_levels.json"
	EditorScreen.session_path = "user://test_editor_session.json"
	for p in [CustomLevels.path, EditorScreen.session_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	EditorScreen.session = {}

	# A tiny runnable level: wheel, floor, finish three cells to the right.
	var blocks := [{"type": 0, "color": 6, "x": 1, "y": 4}, {"type": 1, "color": 6, "x": 4, "y": 4}]
	for x in 8:
		blocks.append({"type": 2, "color": 6, "x": x, "y": 5})
	var runnable := LevelCodec.encode(blocks)
	CustomLevels.store("Runway", runnable)
	CustomLevels.store("Unfinished", LevelCodec.encode([{"type": 2, "color": 0, "x": 3, "y": 3}]))

	Game.start(MyLevelsScreen.create())
	await _wait(30)
	var screen = tree.current_scene
	check("My Levels opens", screen is MyLevelsScreen)
	check("shows each saved level plus a New box", screen._pages.get_child_count() == 3,
		str(screen._pages.get_child_count()))

	# Play "Runway" by clicking its box.
	(screen._pages.get_child(0) as Button).pressed.emit()
	await _wait(40)
	var lvl = tree.current_scene
	check("clicking a box plays it", lvl is LevelScreen and lvl.is_mine())
	await _press("right", 90)
	await _wait(60)
	var fin = tree.current_scene
	check("finishing goes to the custom finish screen", fin is FinishScreen and not fin.custom.is_empty())
	var best: float = CustomLevels.get_entry("Runway").get("best", -1.0)
	check("best time is recorded", best > 0.0, str(best))

	CustomLevels.store("Runway", runnable)
	check("re-saving the same layout keeps the best time", CustomLevels.get_entry("Runway").has("best"))
	CustomLevels.store("Runway", runnable + "CG05")
	check("changing the layout clears the best time", not CustomLevels.get_entry("Runway").has("best"))

	fin._back()
	await _wait(60)
	check("Back returns to My Levels", tree.current_scene is MyLevelsScreen)

	# Esc out of a level returns to My Levels as well.
	(tree.current_scene._pages.get_child(0) as Button).pressed.emit()
	await _wait(40)
	tree.current_scene.exit_level()
	await _wait(60)
	check("Esc from a custom level returns to My Levels", tree.current_scene is MyLevelsScreen)

	# A level without a wheel opens in the editor instead of playing.
	(tree.current_scene._pages.get_child(1) as Button).pressed.emit()
	await _wait(60)
	var ed = tree.current_scene
	check("a level with no wheel opens in the editor", ed is EditorScreen and ed.level_name == "Unfinished",
		str(ed.level_name) if ed is EditorScreen else str(ed))

	# Demo levels are copied in once; a demo the player deleted isn't brought back.
	var seen := CustomLevels.seed_demos([])
	check("demo levels are seeded", seen.size() == 6 and CustomLevels.exists(seen[0])
		and CustomLevels.get_entry(seen[0]).has("about"), str(seen))
	CustomLevels.remove(seen[0])
	check("seeding again adds nothing", CustomLevels.seed_demos(seen).is_empty()
		and not CustomLevels.exists(seen[0]))

	tree.current_scene.queue_free()
	await tree.process_frame
	for p in [CustomLevels.path, EditorScreen.session_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	print("my levels: %d failure(s)" % failures)
	tree.quit(1 if failures else 0)
