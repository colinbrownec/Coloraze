class_name EditorPalette
extends CanvasLayer
## The hold-Space/F overlay: file actions along the top, the 24 blocks, and the 12 colors.
## Layout follows Editor.as:createMenu, widened to 8 columns for the newer blocks (last row).

const ORDER := [0, 1, 2, 3, 4, 5, 6, 7, 8, 12, 13, 14, 15, 16, 17, 9, 10, 11, 18, 19, 20, 21, 22, 23]
const BLOCK_COLS := 8
const COLOR_COLS := 6
const BLOCK_ORIGIN := Vector2(90, 92)
const COLOR_ORIGIN := Vector2(150, 292)
const STEP := 60.0
const CELL := 40.0

var editor: EditorScreen
var _grid: Control
var _info: Label
var _hover_block := -1
var _hover_color := -1


func _init(p_editor: EditorScreen) -> void:
	editor = p_editor
	layer = 20
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(Palette.BACKGROUND, 0.75)
	dim.size = Vector2(640, 480)
	add_child(dim)

	var actions := [["New", editor.new_level, 3], ["Save", editor.save, 1], ["Save As", editor.save_as, 4],
		["Load", editor.open_level, 2], ["Delete", editor.delete_level, 5], ["Import", editor.import_code, 9],
		["Share", editor.share, 10], ["Test", editor.test, 0]]
	for i in actions.size():
		var b := UiKit.button(actions[i][0], 16, 80)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("h_separation", 0)
		for st in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
			sb.content_margin_left = 0
			sb.content_margin_right = 0
			sb.border_color = Palette.color(actions[i][2])
			sb.border_width_bottom = 3
			b.add_theme_stylebox_override(st, sb)
		b.position = Vector2(i * 80, 0)
		b.size = Vector2(80, 36)
		var act: Callable = actions[i][1]
		b.pressed.connect(func():
			close()
			act.call())
		add_child(b)

	var t := Game.label("blocks", 16, Color(1, 1, 1, 0.5))
	t.position = BLOCK_ORIGIN + Vector2(0, -22)
	add_child(t)
	t = Game.label("colors", 16, Color(1, 1, 1, 0.5))
	t.position = COLOR_ORIGIN + Vector2(0, -22)
	add_child(t)

	_grid = Control.new()
	_grid.size = Vector2(640, 480)
	_grid.position = Vector2(0, 0)
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid.draw.connect(_draw_grid)
	_grid.gui_input.connect(_grid_input)
	add_child(_grid)
	move_child(_grid, 1)

	_info = Game.label("", 16)
	_info.position = Vector2(20, 420)
	_info.size = Vector2(600, 40)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info)


func open() -> void:
	if visible:
		return
	visible = true
	_hover_block = -1
	_hover_color = -1
	_update_info()
	_grid.queue_redraw()
	editor.canvas.queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	editor.canvas.queue_redraw()


func _slot(origin: Vector2, i: int, cols: int) -> Rect2:
	return Rect2(origin + Vector2(i % cols, i / cols) * STEP, Vector2(CELL, CELL))


func _draw_grid() -> void:
	for i in ORDER.size():
		var r := _slot(BLOCK_ORIGIN, i, BLOCK_COLS)
		var type: int = ORDER[i]
		_grid.draw_rect(r.grow(6), Color(1, 1, 1, 0.08))
		BlockArt.draw(_grid, type, editor.tool_color, r.position, 2.0)
		if type == editor.tool_type:
			_grid.draw_rect(r.grow(6), Color.WHITE, false, 2.0)
		elif i == _hover_block:
			_grid.draw_rect(r.grow(6), Color(1, 1, 1, 0.5), false, 1.0)
	for i in 12:
		var r := _slot(COLOR_ORIGIN, i, COLOR_COLS)
		_grid.draw_rect(r, Palette.color(i))
		if i == editor.tool_color:
			_grid.draw_rect(r.grow(6), Color.WHITE, false, 2.0)
		elif i == _hover_color:
			_grid.draw_rect(r.grow(6), Color(1, 1, 1, 0.5), false, 1.0)


func _hit(pos: Vector2) -> Vector2i:
	for i in ORDER.size():
		if _slot(BLOCK_ORIGIN, i, BLOCK_COLS).grow(6).has_point(pos):
			return Vector2i(i, -1)
	for i in 12:
		if _slot(COLOR_ORIGIN, i, COLOR_COLS).grow(6).has_point(pos):
			return Vector2i(-1, i)
	return Vector2i(-1, -1)


func _grid_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h := _hit(e.position)
		if h.x != _hover_block or h.y != _hover_color:
			_hover_block = h.x
			_hover_color = h.y
			_grid.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != Vector2i(-1, -1) \
				else Control.CURSOR_ARROW
			_update_info()
			_grid.queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var h := _hit(e.position)
		if h.x >= 0:
			editor.pick_tool(ORDER[h.x])
		elif h.y >= 0:
			editor.pick_tool(editor.tool_type, h.y)
		else:
			return
		Audio.play("click")
		_update_info()
		_grid.queue_redraw()


func _update_info() -> void:
	var type: int = ORDER[_hover_block] if _hover_block >= 0 else editor.tool_type
	var color: int = _hover_color if _hover_color >= 0 else editor.tool_color
	_info.text = "%s %s: %s" % [Palette.NAMES[color], BlockArt.NAMES[type].to_lower(), BlockArt.HINTS[type]]
