class_name EditorOverview
extends CanvasLayer
## Whole-level overview (Z). Arrow keys shift every block, wrapping around (original MiniMap);
## click to jump the camera there. Any other key closes it.

const SCALE := 5.0
const ORIGIN := Vector2(165, 85)
const SIMPLE := preload("res://assets/sprites/editor/simple.png")

var editor: EditorScreen
var _map: Control


func _init(p_editor: EditorScreen) -> void:
	editor = p_editor
	layer = 30


func _ready() -> void:
	editor.modal = true
	var dim := ColorRect.new()
	dim.color = Color(Palette.BACKGROUND, 0.6)
	dim.size = Vector2(640, 480)
	add_child(dim)
	var bar := ColorRect.new()
	bar.color = Color(Palette.PANEL, 0.8)
	bar.size = Vector2(640, 30)
	bar.position = Vector2(0, 30)
	add_child(bar)
	var t := Game.label("arrows: shift blocks on the map   click: jump there   z: close", 16)
	t.size = Vector2(640, 20)
	t.position = Vector2(0, 36)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)
	_map = Control.new()
	_map.position = ORIGIN
	_map.size = Vector2(314, 314)
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_map_input)
	add_child(_map)


func _draw_map() -> void:
	var s := EditorScreen.SIZE * SCALE
	_map.draw_rect(Rect2(0, 0, s + 4, s + 4), Color.WHITE)
	_map.draw_rect(Rect2(2, 2, s, s), Palette.BACKGROUND)
	for c in editor.blocks:
		var b: Vector2i = editor.blocks[c]
		_map.draw_texture_rect_region(SIMPLE, Rect2(Vector2(2, 2) + Vector2(c) * SCALE, Vector2(5, 5)),
			Rect2(5 * b.x, 0, 5, 5), Palette.color(b.y))
	var cam := editor.camera
	var view := Rect2(cam.position / EditorScreen.GRID * SCALE + Vector2(2, 2),
		Vector2(640, 480) / cam.zoom / EditorScreen.GRID * SCALE)
	_map.draw_rect(view, Color(1, 1, 1, 0.5), false, 1.0)


func _map_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var cell: Vector2 = (e.position - Vector2(2, 2)) / SCALE
		editor.camera.position = cell * EditorScreen.GRID - Vector2(320, 240) / editor.camera.zoom
		editor._clamp_camera()
		_close()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_close()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT: editor.shift(-1, 0)
			KEY_RIGHT: editor.shift(1, 0)
			KEY_UP: editor.shift(0, -1)
			KEY_DOWN: editor.shift(0, 1)
			_: _close()
		_map.queue_redraw()
		get_viewport().set_input_as_handled()


func _close() -> void:
	if is_queued_for_deletion():
		return
	editor.modal = false
	editor.canvas.queue_redraw()
	queue_free()
