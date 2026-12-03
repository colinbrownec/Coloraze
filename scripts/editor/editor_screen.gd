class_name EditorScreen
extends Node2D
## Level editor. Ported from ColorazeTrackMillEditor/src/worlds/Editor.as:
## a 62x62 grid drawn at 20px per cell, paint with the mouse, hold Space/F for the palette.

const GRID := 20
const SIZE := 62
const EDGE := 12.0
const PAN_SPEED := 450.0

## Survives trips to test-play and back (and is autosaved to disk on exit).
static var session := {}
static var session_path := "user://editor_session.json"
## Set before opening the editor to load a saved level by name (e.g. "Edit" from My Levels).
static var pending_open := ""
## Set before opening the editor to start a fresh level (e.g. "+ New Level" in My Levels).
static var pending_new := false

var blocks := {} # Vector2i -> Vector2i(type, color)
var level_name := ""
var dirty := false
var tool_type := LevelCodec.BLOCK
var tool_color := Palette.WHITE
var hover := Vector2i(-1, -1)
var modal := false

var camera: Camera2D
var canvas: EditorCanvas
var palette: EditorPalette
var hud: EditorHud
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _stroke_before: Variant = null
var _stroke_erase := false
var _stroke_warned := false
var _panning := false
var _palette_pinned := false


func _ready() -> void:
	Audio.music("editor")
	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	camera.make_current()
	canvas = EditorCanvas.new(self)
	add_child(canvas)
	hud = EditorHud.new(self)
	add_child(hud)
	palette = EditorPalette.new(self)
	add_child(palette)
	_restore_session()
	refresh()
	if pending_open != "":
		var name := pending_open
		pending_open = ""
		open_named.call_deferred(name)
	elif pending_new:
		pending_new = false
		new_level.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_mouse = Vector2(-100, -100) # stop edge-scrolling once the cursor leaves the window


func _exit_tree() -> void:
	_store_session()


# --- session ------------------------------------------------------------------

func _store_session() -> void:
	session = {
		"name": level_name, "data": encode(), "dirty": dirty,
		"camera": [camera.position.x, camera.position.y], "zoom": camera.zoom.x,
		"tool": [tool_type, tool_color],
	}
	var f := FileAccess.open(session_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(session))


func _restore_session() -> void:
	if session.is_empty() and FileAccess.file_exists(session_path):
		var s = JSON.parse_string(FileAccess.get_file_as_string(session_path))
		if s is Dictionary:
			session = s
	if session.is_empty():
		hud.show_intro()
		return
	load_code(session.get("data", ""))
	level_name = session.get("name", "")
	dirty = session.get("dirty", false)
	var c: Array = session.get("camera", [0, 0])
	camera.position = Vector2(c[0], c[1])
	camera.zoom = Vector2.ONE * float(session.get("zoom", 1.0))
	var t: Array = session.get("tool", [LevelCodec.BLOCK, Palette.WHITE])
	tool_type = int(t[0])
	tool_color = int(t[1])
	_clamp_camera()


# --- level data -----------------------------------------------------------------

func encode() -> String:
	var list := []
	for c in blocks:
		list.append({"type": blocks[c].x, "color": blocks[c].y, "x": c.x, "y": c.y})
	# Stable order: wheel first, then row by row (makes codes diff-friendly).
	list.sort_custom(func(a, b): return [a.type != 0, a.y, a.x] < [b.type != 0, b.y, b.x])
	return LevelCodec.encode(list)


func load_code(code: String) -> void:
	blocks.clear()
	for b in LevelCodec.decode(code):
		blocks[Vector2i(b.x, b.y)] = Vector2i(b.type, Palette.normalize(b.color))


func wheel_cell() -> Variant:
	for c in blocks:
		if blocks[c].x == LevelCodec.WHEEL:
			return c
	return null


func count(type: int, color := -1) -> int:
	var n := 0
	for c in blocks:
		if blocks[c].x == type and (color < 0 or blocks[c].y == color):
			n += 1
	return n


func refresh() -> void:
	canvas.queue_redraw()
	hud.refresh()


# --- undo -----------------------------------------------------------------------

func _snapshot() -> Dictionary:
	return blocks.duplicate()


func push_undo(before: Dictionary) -> void:
	_undo.append(before)
	if _undo.size() > 200:
		_undo.pop_front()
	_redo.clear()
	dirty = true


func undo() -> void:
	if _undo.is_empty():
		return
	_redo.append(_snapshot())
	blocks = _undo.pop_back()
	dirty = true
	refresh()


func redo() -> void:
	if _redo.is_empty():
		return
	_undo.append(_snapshot())
	blocks = _redo.pop_back()
	dirty = true
	refresh()


# --- painting -------------------------------------------------------------------

## Mouse position in viewport pixels, tracked from input events.
var _mouse := Vector2(-100, -100)


func mouse_world() -> Vector2:
	return get_canvas_transform().affine_inverse() * _mouse


func cell_at_mouse() -> Vector2i:
	return Vector2i((mouse_world() / GRID).floor())


func in_grid(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE and c.y < SIZE


func _paint(c: Vector2i) -> void:
	if not in_grid(c):
		return
	var cur = blocks.get(c)
	if _stroke_erase:
		if cur != null:
			blocks.erase(c)
			refresh()
		return
	var want := Vector2i(tool_type, tool_color)
	if cur == want:
		return
	if tool_type == LevelCodec.PORTAL:
		var n := count(LevelCodec.PORTAL, tool_color)
		if cur != null and cur.x == LevelCodec.PORTAL and cur.y == tool_color:
			n -= 1
		if n >= 2:
			if not _stroke_warned:
				_stroke_warned = true
				Game.notice("You already have two portals of that color!")
			return
	if tool_type == LevelCodec.WHEEL:
		var old = wheel_cell()
		if old != null:
			blocks.erase(old)
	blocks[c] = want
	refresh()


## Paint or erase a single cell as one undoable step (used by tests and tools).
func apply(c: Vector2i, erase := false) -> void:
	_stroke_before = _snapshot()
	_stroke_erase = erase
	_stroke_warned = false
	_paint(c)
	_end_stroke()


func _begin_stroke(erase: bool) -> void:
	_stroke_before = _snapshot()
	_stroke_erase = erase
	_stroke_warned = false
	_paint(cell_at_mouse())


func _end_stroke() -> void:
	if _stroke_before != null and _stroke_before != blocks:
		push_undo(_stroke_before)
		hud.refresh()
	_stroke_before = null


func pick_tool(type: int, color := -1) -> void:
	tool_type = type
	if color >= 0:
		tool_color = color
	hud.refresh()
	canvas.queue_redraw()


## Shift every block by (dx, dy) cells, wrapping around the grid (original MiniMap arrows).
func shift(dx: int, dy: int) -> void:
	var before := _snapshot()
	var moved := {}
	for c in blocks:
		moved[Vector2i(posmod(c.x + dx, SIZE), posmod(c.y + dy, SIZE))] = blocks[c]
	blocks = moved
	push_undo(before)
	refresh()


# --- input ----------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if modal or Game.busy:
		return
	if event is InputEventMouse:
		_mouse = event.position
	if palette.visible and event is not InputEventKey:
		return
	if event is InputEventMouseButton:
		_mouse_button(event)
	elif event is InputEventMouseMotion:
		if _panning:
			camera.position -= event.relative / camera.zoom
			_clamp_camera()
		var c := cell_at_mouse()
		if c != hover:
			hover = c
			if _stroke_before != null:
				_paint(c)
			canvas.queue_redraw()
			hud.refresh()
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event)
	elif event is InputEventKey and not event.pressed and event.keycode in [KEY_SPACE, KEY_F]:
		if not _palette_pinned:
			palette.close()


func _mouse_button(e: InputEventMouseButton) -> void:
	match e.button_index:
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				if e.alt_pressed:
					var c = blocks.get(cell_at_mouse())
					if c != null:
						pick_tool(c.x, c.y)
					return
				hud.hide_intro()
				_begin_stroke(e.ctrl_pressed or Input.is_key_pressed(KEY_D))
			else:
				_end_stroke()
		MOUSE_BUTTON_RIGHT:
			if e.pressed:
				_begin_stroke(true)
			else:
				_end_stroke()
		MOUSE_BUTTON_MIDDLE:
			_panning = e.pressed
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				_zoom(1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)


func _key(e: InputEventKey) -> void:
	hud.hide_intro()
	var ctrl := e.ctrl_pressed or e.meta_pressed
	match e.keycode:
		KEY_SPACE, KEY_F:
			palette.open()
		KEY_TAB:
			_palette_pinned = not palette.visible
			if _palette_pinned:
				palette.open()
			else:
				palette.close()
		KEY_Z:
			if ctrl and e.shift_pressed:
				redo()
			elif ctrl:
				undo()
			else:
				add_child(EditorOverview.new(self))
		KEY_Y:
			if ctrl:
				redo()
		KEY_S:
			if ctrl and e.shift_pressed:
				save_as()
			else:
				save()
		KEY_L:
			open_level()
		KEY_T:
			test()
		KEY_EQUAL, KEY_KP_ADD:
			_zoom(1.25)
		KEY_MINUS, KEY_KP_SUBTRACT:
			_zoom(0.8)
		KEY_ESCAPE:
			if palette.visible:
				_palette_pinned = false
				palette.close()
			else:
				Audio.play("click")
				Game.goto(MainMenuScreen.create())


func _process(delta: float) -> void:
	if modal or Game.busy or palette.visible:
		return
	var dir := Vector2.ZERO
	dir.x = int(Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_LEFT))
	dir.y = int(Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_UP))
	# Edge scrolling, like the original (only while the mouse is inside the window).
	var m := _mouse
	var vp := get_viewport_rect().size
	if Rect2(Vector2.ZERO, vp).has_point(m) and DisplayServer.window_is_focused():
		if m.x < EDGE: dir.x = -1
		elif m.x > vp.x - EDGE: dir.x = 1
		if m.y < EDGE: dir.y = -1
		elif m.y > vp.y - EDGE: dir.y = 1
	if dir != Vector2.ZERO:
		camera.position += dir * PAN_SPEED * delta / camera.zoom.x
		_clamp_camera()
		var c := cell_at_mouse()
		if c != hover:
			hover = c
			if _stroke_before != null:
				_paint(c)
			hud.refresh()
		canvas.queue_redraw()


func _zoom(f: float) -> void:
	var before := mouse_world()
	camera.zoom = (camera.zoom * f).clamp(Vector2.ONE * 0.5, Vector2.ONE * 2.0)
	camera.position += before - mouse_world()
	_clamp_camera()
	canvas.queue_redraw()


func _clamp_camera() -> void:
	var view := Vector2(640, 480) / camera.zoom
	var world := Vector2(SIZE, SIZE) * GRID
	var margin := Vector2(GRID * 4, GRID * 4)
	camera.position = camera.position.clamp(-margin, (world - view + margin).max(-margin))


# --- file actions (each may open dialogs, so they're coroutines) -----------------

func _dialog(d: Dialog) -> Variant:
	modal = true
	var r = await d.closed
	modal = false
	return r


## Returns false if the player cancelled.
func _confirm_discard() -> bool:
	if not dirty or blocks.is_empty():
		return true
	var r = await _dialog(Dialog.choice(self, "Save changes to %s?" % display_name(),
		["Save", "Don't Save", "Cancel"]))
	if r == 0:
		return await save()
	return r == 1


func display_name() -> String:
	return level_name if level_name != "" else "this level"


func new_level() -> void:
	if not await _confirm_discard():
		return
	blocks.clear()
	level_name = ""
	dirty = false
	_undo.clear()
	_redo.clear()
	refresh()


func save() -> bool:
	if level_name == "":
		return await save_as()
	CustomLevels.store(level_name, encode())
	dirty = false
	hud.refresh()
	Game.notice("Level Saved")
	return true


func save_as() -> bool:
	var name = await _dialog(Dialog.text_input(self, "Save Level As...", level_name, CustomLevels.MAX_NAME))
	if name == null:
		return false
	if name != level_name and CustomLevels.exists(name):
		var r = await _dialog(Dialog.choice(self, "\"%s\" already exists. Replace it?" % name,
			["Replace", "Cancel"]))
		if r != 0:
			return false
	level_name = name
	return await save()


func open_level() -> void:
	var names := CustomLevels.names()
	if names.is_empty():
		await _dialog(Dialog.message(self, "You haven't saved any levels yet."))
		return
	if not await _confirm_discard():
		return
	var i = await _dialog(Dialog.pick(self, "Select Level to Load", names))
	if i == null:
		return
	dirty = false # already confirmed above
	await open_named(names[i])


## Load a saved level by name (asks about unsaved changes first unless it's already open).
func open_named(name: String) -> void:
	if name == level_name and not dirty:
		return
	if not await _confirm_discard():
		return
	load_code(CustomLevels.get_data(name))
	level_name = name
	dirty = false
	_undo.clear()
	_redo.clear()
	_focus_wheel()
	refresh()


func delete_level() -> void:
	var names := CustomLevels.names()
	if names.is_empty():
		await _dialog(Dialog.message(self, "You haven't saved any levels yet."))
		return
	var i = await _dialog(Dialog.pick(self, "Select Level to Delete", names, "Delete"))
	if i == null:
		return
	var r = await _dialog(Dialog.choice(self, "Delete \"%s\" forever?" % names[i], ["Delete", "Cancel"]))
	if r != 0:
		return
	CustomLevels.remove(names[i])
	if names[i] == level_name:
		level_name = ""
		dirty = true
	hud.refresh()
	Game.notice("Deleted " + names[i])


func share() -> void:
	if wheel_cell() == null:
		await _dialog(Dialog.message(self, "You still need a wheel!"))
		return
	await _dialog(Dialog.code(self, "Level code for %s" % display_name(), encode(), false))


func import_code() -> void:
	var code = await _dialog(Dialog.code(self, "Paste a level code", "", true))
	if code == null:
		return
	var err := CustomLevels.validate_code(code)
	if err != "":
		await _dialog(Dialog.message(self, err))
		return
	if not await _confirm_discard():
		return
	var before := _snapshot()
	load_code(code)
	push_undo(before)
	level_name = ""
	_focus_wheel()
	refresh()


func test() -> void:
	if wheel_cell() == null:
		await _dialog(Dialog.message(self, "You still need a wheel!"))
		return
	if count(LevelCodec.FINISH) == 0:
		Game.notice("No finish yet, so this is a practice run")
	_store_session()
	var title := level_name if level_name != "" else "untitled"
	Game.goto(LevelScreen.create(0, true, {"name": title, "data": encode(), "test": true}))


func _focus_wheel() -> void:
	var w = wheel_cell()
	if w != null:
		camera.position = Vector2(w) * GRID - Vector2(320, 240) / camera.zoom
		_clamp_camera()
