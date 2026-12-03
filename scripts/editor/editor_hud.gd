class_name EditorHud
extends CanvasLayer
## Editor status bar (current tool, level name, cursor cell) and the first-run hint.

var editor: EditorScreen
var _tool_icon: Control
var _tool: Label
var _name: Label
var _cell: Label
var _intro: Label


func _init(p_editor: EditorScreen) -> void:
	editor = p_editor
	layer = 10


func _ready() -> void:
	var bar := ColorRect.new()
	bar.color = Color(Palette.PANEL, 0.85)
	bar.position = Vector2(0, 452)
	bar.size = Vector2(640, 28)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	_tool_icon = Control.new()
	_tool_icon.position = Vector2(6, 456)
	_tool_icon.size = Vector2(20, 20)
	_tool_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_icon.draw.connect(func():
		BlockArt.draw(_tool_icon, editor.tool_type, editor.tool_color, Vector2.ZERO))
	add_child(_tool_icon)
	_tool = Game.label("", 16)
	_tool.position = Vector2(32, 456)
	add_child(_tool)
	_name = Game.label("", 16)
	_name.position = Vector2(260, 456)
	_name.size = Vector2(260, 20)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.clip_text = true
	add_child(_name)
	_cell = Game.label("", 16, Color(1, 1, 1, 0.6))
	_cell.position = Vector2(540, 456)
	_cell.size = Vector2(94, 20)
	_cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_cell)
	var hint := Game.label("hold space: blocks & menu   z: overview   t: test   ctrl+z: undo", 16,
		Color(1, 1, 1, 0.45))
	hint.position = Vector2(8, 4)
	add_child(hint)


func refresh() -> void:
	if _tool == null:
		return
	_tool.text = "%s %s" % [Palette.NAMES[editor.tool_color], BlockArt.NAMES[editor.tool_type].to_lower()]
	_name.text = (editor.level_name if editor.level_name != "" else "untitled") + (" *" if editor.dirty else "")
	var h := editor.hover
	_cell.text = "%d, %d" % [h.x, h.y] if editor.in_grid(h) else ""
	_tool_icon.queue_redraw()


func show_intro() -> void:
	_intro = Game.label("Hold Spacebar or 'F'", 32)
	_intro.size = Vector2(640, 40)
	_intro.position = Vector2(0, 220)
	_intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_intro)


func hide_intro() -> void:
	if _intro:
		_intro.queue_free()
		_intro = null
