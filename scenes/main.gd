extends Node
## Boot: open the title screen, or for testing:
##   -- --level N                 start directly in level N
##   -- --editor                  start in the level editor
##   -- --test test_mechanics     run a test node from tests/
##   -- --drive "right:60,jump+right:20,wait:30"   scripted input (frames at 60fps)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var t := args.find("--test")
	if t >= 0 and t + 1 < args.size():
		get_tree().root.add_child.call_deferred(load("res://tests/%s.gd" % args[t + 1]).new())
		return
	var i := args.find("--level")
	if i >= 0 and i + 1 < args.size():
		Game.start(LevelScreen.create(int(args[i + 1]), true))
	elif "--editor" in args:
		Game.start(EditorScreen.new())
	else:
		Game.start(MainMenuScreen.create())
	var d := args.find("--drive")
	if d >= 0 and d + 1 < args.size():
		var driver := Driver.new()
		get_tree().root.add_child.call_deferred(driver)
		driver.run.call_deferred(args[d + 1])


class Driver extends Node:
	func run(script: String) -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		for step in script.split(","):
			var parts := step.split(":")
			var actions := parts[0].split("+")
			if actions[0].begins_with("click"):
				# click@x@y : left click at viewport position
				var p := actions[0].split("@")
				_click(Vector2(float(p[1]), float(p[2])), int(parts[1]))
			else:
				_send(actions, true)
			for f in int(parts[1]):
				await get_tree().physics_frame
			if not actions[0].begins_with("click"):
				_send(actions, false)

	func _click(at: Vector2, frames: int) -> void:
		at *= Vector2(get_window().size) / Vector2(640, 480) # viewport -> window pixels
		var m := InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		Input.parse_input_event(m)
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.position = at
			e.global_position = at
			Input.parse_input_event(e)
			if pressed:
				for f in maxi(frames - 1, 1):
					await get_tree().physics_frame

	func _send(actions: PackedStringArray, pressed: bool) -> void:
		for a in actions:
			if a.begins_with("key_"):
				var k := InputEventKey.new()
				k.keycode = OS.find_keycode_from_string(a.substr(4))
				k.physical_keycode = k.keycode
				k.pressed = pressed
				Input.parse_input_event(k)
			elif a != "wait":
				var e := InputEventAction.new()
				e.action = a
				e.pressed = pressed
				Input.parse_input_event(e)
