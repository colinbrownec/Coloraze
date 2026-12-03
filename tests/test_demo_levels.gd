extends Node
## Replays each demo level's scripted solution and checks it reaches the finish:
##   godot --headless --path . --fixed-fps 60 -- --test test_demo_levels [--only N] [--trace] [--shots DIR]
## `--trace` prints the wheel every 15 frames, which helps when re-tuning a level or its solution.
## `--shots DIR` (not headless) saves a screenshot every 30 frames.
## Solution steps are `actions:frames` like --drive, or `actions:@x>12.5` to hold until the wheel's
## center passes a position in cells (x or y, < or >; gives up after 10 seconds).

var failures := 0
var trace := false
var shots := ""
var level: LevelScreen


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	trace = "--trace" in args
	var only := -1
	var s := args.find("--shots")
	if s >= 0 and s + 1 < args.size():
		shots = args[s + 1]
	var i := args.find("--only")
	if i >= 0 and i + 1 < args.size():
		only = int(args[i + 1])
	var demos: Array = JSON.parse_string(FileAccess.get_file_as_string(CustomLevels.DEMO_PATH))
	for n in demos.size():
		if only < 0 or only == n:
			await _play(demos[n])
	print("demo levels: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)


func _play(demo: Dictionary) -> void:
	var tree := get_tree()
	level = LevelScreen.create(0, false, {"name": demo.name, "data": demo.data})
	var old := tree.current_scene
	tree.root.add_child(level)
	tree.current_scene = level
	if old:
		old.queue_free()
	var frame := 0
	var died := false
	for step in demo.solution.split(","):
		var parts: PackedStringArray = step.split(":")
		var actions := parts[0].split("+")
		_send(actions, true)
		var until := parts[1]
		var frames := 600 if until.begins_with("@") else int(until)
		for f in frames:
			if until.begins_with("@") and _reached(until.substr(1)):
				break
			await tree.physics_frame
			frame += 1
			if level.wheel.dead:
				died = true
			if trace and frame % 15 == 0:
				var w := level.wheel
				print("  f%4d  %s  v%s  color %d  over %.0f" % [frame, w.position.round(), w.velocity.round(),
					w.color_id, w.overspeed])
			if shots != "" and frame % 30 == 0:
				var img := get_viewport().get_texture().get_image()
				img.save_png("%s/%s_%04d.png" % [shots, demo.name.replace(" ", "_").to_lower(), frame])
			if level.finished or died:
				break
		_send(actions, false)
		if level.finished or died:
			break
	var ok := level.finished
	if not ok:
		failures += 1
	print("%s  %s   (%d frames, %.2fs, wheel %s%s)" % ["PASS" if ok else "FAIL", demo.name, frame, level.seconds,
		level.wheel.position.round(), ", died" if died else ""])


func _reached(cond: String) -> bool:
	var p := level.wheel.position / LevelCodec.CELL
	var v := p.x if cond[0] == "x" else p.y
	var target := float(cond.substr(2))
	return v > target if cond[1] == ">" else v < target


func _send(actions: PackedStringArray, pressed: bool) -> void:
	for a in actions:
		if a == "wait":
			continue
		var e := InputEventAction.new()
		e.action = a
		e.pressed = pressed
		Input.parse_input_event(e)
