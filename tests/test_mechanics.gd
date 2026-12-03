extends Node
## Headless gameplay checks on tiny hand-built levels, one per block behavior:
##   godot --headless --path . --fixed-fps 60 -- --test test_mechanics
## (Launched through scenes/main.gd so the project's autoloads exist.)

const W := 6 # white
const RED := 0
const BLUE := 4

var failures := 0
var level: LevelScreen


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	await tree.process_frame
	await _case("toggle paints the wheel", [_floor(), _b(4, RED, 3, 4)], W, ["right:50"],
		func(): return level.wheel.color_id == RED)
	await _case("matching colock is passable", [_floor(), _b(3, RED, 3, 4)], RED, ["right:60"],
		func(): return level.wheel.position.x > 4 * 40)
	await _case("other-color colock is solid", [_floor(), _b(3, BLUE, 3, 4)], RED, ["right:60"],
		func(): return level.wheel.position.x < 3 * 40)
	await _case("key opens lock", [_floor(), _b(9, RED, 2, 4), _b(10, RED, 4, 4)], W, ["right:80"],
		func(): return level.wheel.position.x > 5 * 40 and level.keys.is_empty())
	await _case("lock without key is solid", [_floor(), _b(10, RED, 4, 4)], W, ["right:80"],
		func(): return level.wheel.position.x < 4 * 40)
	await _case("spike kills", [_floor(), _b(11, W, 3, 4)], W, ["right:50"],
		func(): return level.wheel.dead or level.wheel.position.x < 60)
	await _case("finish completes level", [_floor(), _b(1, W, 4, 4)], W, ["right:80"],
		func(): return level.finished)
	await _case("finish needs matching color", [_floor(), _b(1, BLUE, 4, 4)], W, ["right:80"],
		func(): return not level.finished)
	await _case("finish waits for collectables", [_floor(), _b(1, W, 4, 4), _b(17, W, 8, 0)], W,
		["right:80"], func(): return not level.finished and level.collectables == 1)
	await _case("collectable then finish", [_floor(), _b(17, W, 2, 4), _b(1, W, 5, 4)], W,
		["right:90"], func(): return level.collected == 1 and level.finished)
	await _case("portal warps", [_floor(12), _b(8, BLUE, 3, 4), _b(8, BLUE, 9, 4)], BLUE, ["right:40"],
		func(): return level.wheel.position.x > 9 * 40)
	await _case("grav switch flips gravity", [_floor(), _b(2, W, 2, 0), _b(13, W, 3, 4)], W,
		["right:40", "wait:30"], func(): return level.wheel.gsign < 0)
	await _case("checkpoint respawn", [_floor(), _b(16, W, 2, 4), _b(11, W, 6, 4)], W,
		["right:150", "wait:60"], func(): return not level.wheel.dead and absf(level.wheel.position.x - 99) < 30)
	await _case("normal jump height", [_floor()], W, ["jump:22"],
		func(): return level.wheel.position.y > 4 * 40 - 100)
	await _case("boost jumps higher", [_floor(10, [1]), _b(7, W, 1, 5)], W, ["jump:22"],
		func(): return level.wheel.position.y < 4 * 40 - 100)
	await _case("jump up through a boost's underside", [_floor(), _b(7, W, 1, 2)], W, ["jump:22"],
		func(): return level.wheel.position.y < 3 * 40 + 10)
	await _case("roll through a boost's side", [_floor(), _b(7, W, 3, 4)], W, ["right:60"],
		func(): return level.wheel.position.x > 4 * 40)
	await _case("land on a boost from above", [_floor(10, [1]), _b(7, W, 1, 5), _b(2, W, 1, 9)], W,
		["wait:40"], func(): return absf(level.wheel.position.y - 183) < 3)
	await _case("portal catches a wheel 16px off-center", [_floor(12), _b(8, BLUE, 3, 1), _b(8, BLUE, 9, 1)],
		BLUE, ["nudge:2"], func(): return level.wheel.position.x > 8 * 40)
	await _case("gel bounces", [_floor(10, [1]), _b(12, W, 1, 5)], W, ["wait:25"],
		func(): return level.wheel.velocity.y < -30, 1)
	await _case("broken block crumbles", [_b(6, W, 1, 5), _b(2, W, 1, 9)], W, ["wait:90"],
		func(): return level.wheel.position.y > 7 * 40)
	await _case("platform carries wheel", [_b(15, W, 1, 5), _b(2, W, 1, 9)], W,
		["wait:60"], func(): return absf(level.wheel.position.x - 59) > 10 and level.wheel.position.y < 5 * 40)
	await _case("spawn turns solid behind wheel", [_floor(), _b(14, W, 2, 4)], W, ["right:40", "left:60"],
		func(): return level.wheel.position.x > 3 * 40)
	# Blocks added in the Godot version.
	await _case("ice keeps the wheel sliding", [_floor(20).map(_retype.bind(18))], W, ["right:60", "wait:30"],
		func(): return level.wheel.velocity.x > Wheel.TICK)
	await _case("other-color ice grips", [_floor(20).map(_retype.bind(18, BLUE))], W, ["right:60", "wait:30"],
		func(): return level.wheel.velocity.x == 0.0)
	await _case("bumper launches the wheel", [_b(19, W, 1, 6)], W, ["wait:30"],
		func(): return level.wheel.position.y < 3 * 40)
	await _case("other-color bumper is just solid", [_b(19, BLUE, 1, 6)], W, ["wait:60"],
		func(): return absf(level.wheel.position.y - (6 * 40 - 17)) < 4)
	await _case("dash pad overspeeds the wheel", [_floor(20, [2, 3]), _b(20, W, 2, 5), _b(20, W, 3, 5)], W,
		["right:30"], func(): return level.wheel.velocity.x > level.wheel.max_run * 1.2)
	await _case("float lifts the wheel", [_floor(), _b(21, W, 1, 2), _b(21, W, 1, 3), _b(21, W, 1, 4)], W,
		["wait:40"], func(): return level.wheel.position.y < 3 * 40)
	await _case("swap trades colors", [_floor(), _b(22, RED, 3, 4)], W, ["right:50"],
		func(): return level.wheel.color_id == RED and _first(SwapBlock).color_id == W)
	await _case("jumping flips a flip block to ghost", [_floor(), _b(23, W, 3, 4)], W,
		["jump:5", "wait:40", "right:60"], func(): return level.wheel.position.x > 4 * 40)
	await _case("jumping twice flips it back", [_floor(), _b(23, W, 3, 4)], W,
		["jump:5", "wait:40", "jump:5", "wait:40", "right:60"], func(): return level.wheel.position.x < 3 * 40)
	await _case("other-color flip ignores jumps", [_floor(), _b(23, BLUE, 3, 4)], W,
		["jump:5", "wait:40", "right:60"], func(): return level.wheel.position.x < 3 * 40)
	print("mechanics: %d failure(s)" % failures)
	tree.quit(1 if failures else 0)


func _b(type: int, color: int, x: int, y: int) -> Dictionary:
	return {"type": type, "color": color, "x": x, "y": y}


func _retype(b: Dictionary, type: int, color := W) -> Dictionary:
	return _b(type, color, b.x, b.y)


func _first(cls: Variant) -> Block:
	for b in level._special:
		if is_instance_of(b, cls):
			return b
	return null


func _floor(width := 10, skip := []) -> Array:
	var out := []
	for x in width:
		if x not in skip:
			out.append(_b(2, W, x, 5))
	return out


func _case(name: String, parts: Array, wheel_color: int, script: Array, check: Callable, wheel_y := 4) -> void:
	var blocks := [_b(0, wheel_color, 1, wheel_y)]
	for p in parts:
		if p is Array:
			blocks.append_array(p)
		else:
			blocks.append(p)
	level = LevelScreen.create(0, false, {"name": name, "data": LevelCodec.encode(blocks)})
	var tree := get_tree()
	var old := tree.current_scene
	tree.root.add_child(level)
	tree.current_scene = level
	if old:
		old.queue_free()
	for f in 20:
		await tree.physics_frame
	for step in script:
		var parts2: PackedStringArray = step.split(":")
		_send(parts2[0], true)
		for f in int(parts2[1]):
			await tree.physics_frame
			if level != tree.current_scene:
				level = tree.current_scene
		_send(parts2[0], false)
	if level != tree.current_scene:
		level = tree.current_scene
	var ok: bool = check.call()
	if not ok:
		failures += 1
	print("%s  %s   (wheel %s, color %d, dead %s, keys %s)" % ["PASS" if ok else "FAIL", name,
		level.wheel.position.round(), level.wheel.color_id, level.wheel.dead, level.keys])


func _send(action: String, pressed: bool) -> void:
	if action == "nudge":
		# Place the wheel 16px below the first portal's center (outside the original 10px radius).
		if pressed:
			level.wheel.position = Vector2(3 * 40, 40) + PortalBlock.CENTER + Vector2(0, 16)
		return
	if "+" in action:
		for a in action.split("+"):
			_send(a, pressed)
		return
	if action == "wait":
		return
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)
