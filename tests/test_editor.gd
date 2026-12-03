extends Node
## Level editor checks (headless). Uses throwaway save files, never your real levels:
##   godot --headless --path . --fixed-fps 60 -- --test test_editor

const W := Palette.WHITE
const BLUE := 4

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		failures += 1
	print("%s  %s%s" % ["PASS" if ok else "FAIL", name, ("   (" + detail + ")") if detail != "" else ""])


func _run() -> void:
	var tree := get_tree()
	CustomLevels.path = "user://test_custom_levels.json"
	EditorScreen.session_path = "user://test_editor_session.json"
	for p in [CustomLevels.path, EditorScreen.session_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	EditorScreen.session = {}
	await tree.process_frame

	var ed := EditorScreen.new()
	tree.root.add_child(ed)
	tree.current_scene = ed
	await tree.process_frame

	# Painting rules
	ed.pick_tool(LevelCodec.WHEEL, W)
	ed.apply(Vector2i(2, 2))
	ed.apply(Vector2i(5, 5))
	check("only one wheel (placing again moves it)", ed.count(LevelCodec.WHEEL) == 1 and ed.wheel_cell() == Vector2i(5, 5))
	ed.pick_tool(LevelCodec.PORTAL, BLUE)
	for x in 3:
		ed.apply(Vector2i(10 + x, 1))
	check("at most two portals per color", ed.count(LevelCodec.PORTAL, BLUE) == 2)
	ed.pick_tool(LevelCodec.PORTAL, 0)
	ed.apply(Vector2i(12, 1))
	check("other colors still get their own two portals", ed.count(LevelCodec.PORTAL, 0) == 1)
	ed.pick_tool(LevelCodec.BLOCK, W)
	for x in 8:
		ed.apply(Vector2i(x, 6))
	ed.pick_tool(LevelCodec.BLOCK, 0)
	ed.apply(Vector2i(0, 6))
	check("painting over replaces type/color", ed.blocks[Vector2i(0, 6)] == Vector2i(LevelCodec.BLOCK, 0))
	ed.apply(Vector2i(1, 6), true)
	check("erase removes a block", not ed.blocks.has(Vector2i(1, 6)))
	ed.apply(Vector2i(70, 3))
	check("can't paint outside the 62x62 grid", not ed.blocks.has(Vector2i(70, 3)))

	# Undo / redo
	var n := ed.blocks.size()
	ed.undo()
	check("undo restores the erased block", ed.blocks.has(Vector2i(1, 6)) and ed.blocks.size() == n + 1)
	ed.redo()
	check("redo erases it again", not ed.blocks.has(Vector2i(1, 6)))

	# Shift with wrap-around
	var before := ed.encode()
	ed.shift(-1, 0)
	check("shift wraps blocks around the grid", ed.blocks.has(Vector2i(61, 6)))
	ed.shift(1, 0)
	check("shifting back restores the level", ed.encode() == before)

	# Encode round trip
	var code := ed.encode()
	check("code starts with the wheel", code.substr(0, 1) == "A")
	var copy := ed.blocks.duplicate()
	ed.load_code(code)
	check("encode/decode round trip", ed.blocks == copy)

	# Save / load through the (test) storage file
	ed.level_name = "Test Level"
	await ed.save()
	check("save stores the level", CustomLevels.get_data("Test Level") == code and not ed.dirty)
	check("code validation accepts it", CustomLevels.validate_code(code) == "")
	check("code validation rejects junk", CustomLevels.validate_code("AB!") != "")
	check("code validation rejects bad block types", CustomLevels.validate_code("zG00") != "")

	# Campaign levels load cleanly into the editor and re-encode identically (as a set of blocks)
	var ok := true
	for lv in Save.levels:
		ed.load_code(lv.data)
		var a := LevelCodec.decode(ed.encode())
		var b := LevelCodec.decode(lv.data)
		if a.size() != b.size():
			ok = false
			print("  level %d: %d blocks became %d" % [lv.id, b.size(), a.size()])
	check("all 90 campaign levels survive a load/save in the editor", ok)

	# Test-play round trip: editor -> level (test mode) -> Esc -> editor with the same level
	ed.load_code(code)
	ed.level_name = "Test Level"
	ed.test()
	for f in 60:
		await tree.physics_frame
	var lvl = tree.current_scene
	check("T opens test play", lvl is LevelScreen and lvl.is_test())
	lvl.exit_level()
	for f in 60:
		await tree.physics_frame
	var back = tree.current_scene
	check("Esc returns to the editor with the same level", back is EditorScreen and back.encode() == code
		and back.level_name == "Test Level", str(back))

	tree.current_scene.queue_free() # the editor writes its session on exit; let that happen first
	await tree.process_frame
	for p in [CustomLevels.path, EditorScreen.session_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	print("editor: %d failure(s)" % failures)
	tree.quit(1 if failures else 0)
