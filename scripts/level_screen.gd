class_name LevelScreen
extends Node2D
## Plays one level. Ported from worlds/Level.as.

## Emitted when a custom (non-campaign) level is finished.
signal completed(time: float)

const CELL := 40
const SCENE := "res://scenes/level_screen.tscn"
## Scene for each block type (plain BLOCKs are batched in code, see _add_plain_block).
const BLOCK_SCENES := {
	LevelCodec.FINISH: "res://scenes/blocks/finish_block.tscn",
	LevelCodec.COLOCK: "res://scenes/blocks/colock_block.tscn",
	LevelCodec.TOGGLE: "res://scenes/blocks/toggle_block.tscn",
	LevelCodec.INVISIBLE: "res://scenes/blocks/invisible_block.tscn",
	LevelCodec.BROKEN: "res://scenes/blocks/broken_block.tscn",
	LevelCodec.BOOST: "res://scenes/blocks/boost_block.tscn",
	LevelCodec.PORTAL: "res://scenes/blocks/portal_block.tscn",
	LevelCodec.KEY: "res://scenes/blocks/key_block.tscn",
	LevelCodec.LOCK: "res://scenes/blocks/lock_block.tscn",
	LevelCodec.SPIKE: "res://scenes/blocks/spike_block.tscn",
	LevelCodec.GEL: "res://scenes/blocks/gel_block.tscn",
	LevelCodec.GRAV: "res://scenes/blocks/grav_block.tscn",
	LevelCodec.SPAWN: "res://scenes/blocks/spawn_block.tscn",
	LevelCodec.PLATFORM: "res://scenes/blocks/platform_block.tscn",
	LevelCodec.CHECKPOINT: "res://scenes/blocks/checkpoint_block.tscn",
	LevelCodec.COLLECTABLE: "res://scenes/blocks/collectable_block.tscn",
	LevelCodec.ICE: "res://scenes/blocks/ice_block.tscn",
	LevelCodec.BUMPER: "res://scenes/blocks/bumper_block.tscn",
	LevelCodec.DASH: "res://scenes/blocks/dash_block.tscn",
	LevelCodec.FLOAT: "res://scenes/blocks/float_block.tscn",
	LevelCodec.SWAP: "res://scenes/blocks/swap_block.tscn",
	LevelCodec.FLIP: "res://scenes/blocks/flip_block.tscn",
}
## Tutorial captions from Level.as:loadTutorialText, in world coordinates.
const TUTORIAL := {
	0: ["use arrow keys to move and jump", Vector2(413, 449)],
	1: ["these blocks aren't solid when you're the same color", Vector2(213, 489)],
	2: ["you must be purple to finish this level", Vector2(133, 409)],
	3: ["you must be purple to use this boost", Vector2(457, 489)],
	4: ["keys open same colored locks", Vector2(527, 609)],
	5: ["all spikes are dangerous", Vector2(173, 489)],
	6: ["you must be blue to use this portal", Vector2(293, 607)],
	7: ["white objects can always be used", Vector2(133, 329)],
	14: ["there are even more blocks!", Vector2(333, 529)],
}

var level_num: int
var info: Dictionary
var wheel: Wheel
var min_y := 1e9
var max_y := -1e9
var seconds := 0.0
var keys: Array[int] = []
var collectables := 0
var collected := 0
var finished := false

var _new_music: bool
var _occupied := {} # Vector2i -> Block, or true for plain blocks
var _special: Array[Block] = []
var _portals: Array[PortalBlock] = []
var _platforms: Array[PlatformBlock] = []
var _checkpoint: Dictionary = {}
var _dev_checkpoint: Dictionary = {}
var _dev_flag: Sprite2D
var _custom: Dictionary

@onready var world: Node2D = $World
@onready var fx: Node2D = $World/Fx
@onready var camera: Camera2D = $Camera
@onready var _walls: StaticBody2D = $World/Walls
@onready var _plain_sprites: Node2D = $World/PlainSprites
@onready var _blocks: Node2D = $World/Blocks
@onready var _lines: LinesBackground = $Lines
@onready var _hud: Hud = $Hud


## `custom` lets callers (tests, the editor) play level data that isn't in levels.json:
## {"name": ..., "data": <level string>}. Custom levels never touch saved progress.
static func create(p_level_num: int, new_music := false, custom := {}) -> LevelScreen:
	var l: LevelScreen = load(SCENE).instantiate()
	l.level_num = p_level_num
	l._new_music = new_music
	l._custom = custom
	return l


func _ready() -> void:
	info = _custom if not _custom.is_empty() else Save.levels[level_num]
	if _new_music:
		Audio.level_music()

	var wheel_spec := {}
	for b in LevelCodec.decode(info.data):
		max_y = maxf(max_y, b.y * CELL)
		min_y = minf(min_y, b.y * CELL)
		if b.type == LevelCodec.WHEEL:
			wheel_spec = b
		else:
			_add_block(b)

	wheel = Wheel.create(self, Vector2(wheel_spec.x * CELL + 19, wheel_spec.y * CELL + 17),
		Palette.normalize(wheel_spec.color))
	world.add_child(wheel)
	world.move_child(wheel, fx.get_index()) # after the blocks, before effects
	wheel.color_flash(Color.BLACK)

	if _custom.is_empty() and TUTORIAL.has(level_num):
		var t := Game.label(TUTORIAL[level_num][0])
		t.position = TUTORIAL[level_num][1]
		t.z_index = -2
		world.add_child(t)

	camera.position = wheel.position
	camera.make_current()
	_lines.set_tint(Palette.color(wheel.color_id))
	_hud.setup(self)
	_update_finishes()


func _add_block(b: Dictionary) -> void:
	var c := Vector2i(b.x, b.y)
	if b.type == LevelCodec.BLOCK:
		_add_plain_block(c, Palette.normalize(b.color))
		_occupied[c] = true
		return
	if not BLOCK_SCENES.has(b.type):
		return
	var blk := Block.create(load(BLOCK_SCENES[b.type]), self, b.type, b.color, c)
	_blocks.add_child(blk)
	_special.append(blk)
	if blk is PortalBlock:
		_portals.append(blk)
	elif blk is PlatformBlock:
		_platforms.append(blk)
	else:
		_occupied[c] = blk
	if blk is CollectableBlock:
		collectables += 1


func _add_plain_block(c: Vector2i, color: int) -> void:
	var s := Sprite2D.new()
	s.texture = Block.tex("block")
	s.centered = false
	s.position = Vector2(c) * CELL
	s.modulate = Palette.color(color)
	_plain_sprites.add_child(s)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(CELL, CELL)
	cs.shape = rs
	cs.position = Vector2(c) * CELL + Vector2(CELL, CELL) / 2
	_walls.add_child(cs)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if not finished:
		seconds += delta
	# Camera eases 1/8 of the way per original tick; faster when the wheel is off-screen.
	var ticks := delta * Wheel.TICK
	var k := 1.0 - pow(7.0 / 8.0, ticks)
	var off := wheel.position - camera.position
	if absf(off.x) > 320 or absf(off.y) > 240:
		k = 1.0 - pow(7.0 / 8.0 * 3.0 / 4.0, ticks)
	camera.position += off * k


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or Game.busy:
		return
	if event.is_action_pressed("pause") and not finished:
		get_tree().paused = not get_tree().paused
		_hud.set_paused(get_tree().paused)
	elif get_tree().paused:
		return
	elif event.is_action_pressed("checkpoint") and not finished:
		if not _dev_checkpoint.is_empty():
			_restore(_dev_checkpoint)
		elif not _checkpoint.is_empty():
			load_checkpoint()
	elif is_test() and event is InputEventKey and event.pressed and event.keycode == KEY_X and not finished \
			and not wheel.dead:
		_place_dev_checkpoint()
	elif event.is_action_pressed("back"):
		exit_level()


# --- gameplay API used by blocks and the wheel --------------------------------

func set_wheel_color(id: int) -> void:
	wheel.set_color(id)
	_lines.set_tint(Palette.color(id))


func wheel_jumped() -> void:
	for b in _special:
		b.wheel_jumped(wheel)


func add_key(id: int) -> void:
	keys.append(id)
	_hud.refresh_keys()


func use_key(id: int) -> bool:
	var i := keys.rfind(id)
	if i < 0:
		return false
	keys.remove_at(i)
	_hud.refresh_keys()
	return true


func collect() -> void:
	collected += 1
	_update_finishes()


func _update_finishes() -> void:
	var open := collected >= collectables
	for b in _special:
		if b is FinishBlock:
			b.set_open(open)


func add_fx(node: Node2D) -> void:
	fx.add_child(node)


func warp(from: PortalBlock) -> void:
	for p in _portals:
		if p != from and p.color_id == from.color_id:
			Audio.play("portal")
			p.hold = true
			wheel.position = p.position + PortalBlock.CENTER
			p.start_splash()
			from.start_splash()
			return
	from.hold = true


func platform_blocked(r: Rect2, me: PlatformBlock) -> bool:
	var c0 := Vector2i((r.position / CELL).floor())
	var c1 := Vector2i((r.end / CELL).floor())
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			var o = _occupied.get(Vector2i(x, y))
			if o == null:
				continue
			var cell_rect := Rect2(Vector2(x, y) * CELL, Vector2(38, 38))
			if cell_rect.intersects(r) and (o is bool or o.blocks_platform()):
				return true
	for p in _platforms:
		if p != me and Rect2(p.position + Vector2(0, 9), Vector2(38, 20)).intersects(r):
			return true
	return false


func finish() -> void:
	if finished:
		return
	finished = true
	wheel.frozen = true
	Audio.play("finish")
	if is_test():
		Game.notice("Finished in " + Save.format_time(seconds))
		Game.goto(EditorScreen.new())
		return
	if is_mine():
		Game.goto(FinishScreen.create(-1, seconds, _custom), true, 80)
		return
	if not _custom.is_empty():
		completed.emit(seconds)
		return
	Game.goto(FinishScreen.create(level_num, seconds), true, 80)


func exit_level() -> void:
	wheel.frozen = true
	finished = true
	if is_test():
		Game.goto(EditorScreen.new())
	elif is_mine():
		Game.goto(MyLevelsScreen.create(_custom.mine))
	else:
		Game.goto(LevelSelectScreen.create(level_num))


## Test-playing from the editor.
func is_test() -> bool:
	return _custom.get("test", false)


## Playing one of the player's saved levels from My Levels ({"mine": <saved name>}).
func is_mine() -> bool:
	return _custom.has("mine")


func wheel_died(hard: bool) -> void:
	if not hard and not _dev_checkpoint.is_empty():
		_restore(_dev_checkpoint)
	elif not hard and not _checkpoint.is_empty():
		load_checkpoint()
	else:
		Game.replace(LevelScreen.create(level_num, false, _custom))


# --- checkpoints --------------------------------------------------------------

func reach_checkpoint(cp: CheckpointBlock) -> void:
	for b in _special:
		if b is CheckpointBlock:
			b.set_raised(b == cp)
	_checkpoint = _snapshot(cp.position + Vector2(19, 17))


func _snapshot(pos: Vector2) -> Dictionary:
	var blocks := {}
	for b in _special:
		var s = b.get_state()
		if s != null:
			blocks[b] = s
	return {
		"pos": pos,
		"wheel": wheel.get_state(),
		"keys": keys.duplicate(),
		"collected": collected,
		"blocks": blocks,
		"seconds": seconds,
	}


func load_checkpoint() -> void:
	_restore(_checkpoint)


func _restore(cp: Dictionary) -> void:
	for b in cp.blocks:
		b.set_state(cp.blocks[b])
	keys.assign(cp.keys)
	collected = cp.collected
	if cp.has("dev"):
		seconds = cp.seconds
	_update_finishes()
	_hud.refresh_keys()
	wheel.respawn(cp.pos, cp.wheel)
	_lines.set_tint(Palette.color(wheel.color_id))
	camera.position = wheel.position


## Editor test-play only (original dev mode): X saves the exact current state, time included.
func _place_dev_checkpoint() -> void:
	_dev_checkpoint = _snapshot(wheel.position)
	_dev_checkpoint.dev = true
	if _dev_flag == null:
		_dev_flag = Sprite2D.new()
		_dev_flag.texture = load("res://assets/sprites/editor/flag.png")
		_dev_flag.scale = Vector2(2, 2)
		_dev_flag.z_index = 1
		world.add_child(_dev_flag)
	_dev_flag.position = wheel.position + Vector2(0, -6)
	Audio.play("click")
