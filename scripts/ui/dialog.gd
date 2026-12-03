class_name Dialog
extends CanvasLayer
## Modal dialogs in the original's style (dark box, white outline). Usage:
##   var choice = await Dialog.choice(self, "Save changes?", ["Save", "Discard", "Cancel"]).closed
## `closed` delivers the result; a cancelled dialog (Esc) delivers null.

signal closed(result: Variant)

const BOX_W := 460.0

var _box: VBoxContainer
var _outline: PanelContainer
var _dim: ColorRect
var _default: Callable
var _done := false


func _init(title: String) -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(Palette.BACKGROUND, 0.6)
	_dim.size = Vector2(640, 480)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	var outline := PanelContainer.new()
	_outline = outline
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.BACKGROUND
	sb.border_color = Color.WHITE
	sb.set_border_width_all(2)
	sb.set_content_margin_all(16)
	outline.add_theme_stylebox_override("panel", sb)
	outline.custom_minimum_size.x = BOX_W
	add_child(outline)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	outline.add_child(_box)
	var t := Game.label(title, 24)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = BOX_W - 36
	_box.add_child(t)
	outline.resized.connect(func(): outline.position = (Vector2(640, 480) - outline.size) / 2)


func _ready() -> void:
	_dim.modulate.a = 0.0
	_dim.create_tween().tween_property(_dim, "modulate:a", 1.0, 0.15)
	_pop.call_deferred()


func _pop() -> void:
	UiKit.pop(_outline, 0.85, 0.35)
	UiKit.shed(_outline, UiKit.random_hover_color(), 16)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			finish(null)
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and _default.is_valid():
			_default.call()
		get_viewport().set_input_as_handled()


func finish(result: Variant) -> void:
	if _done:
		return
	_done = true
	Audio.play("click")
	closed.emit(result)
	queue_free()


func add_buttons(labels: Array, results: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	for i in labels.size():
		var b := UiKit.button(labels[i], 16)
		var r = results[i]
		b.pressed.connect(func(): finish(r) if r is not Callable else r.call())
		row.add_child(b)
	_box.add_child(row)


static func _show(parent: Node, d: Dialog) -> Dialog:
	parent.add_child(d)
	return d


## Buttons; result is the chosen index (Enter picks the first).
static func choice(parent: Node, title: String, options: Array) -> Dialog:
	var d := Dialog.new(title)
	var results := []
	for i in options.size():
		results.append(i)
	d.add_buttons(options, results)
	d._default = func(): d.finish(0)
	return _show(parent, d)


static func message(parent: Node, text: String) -> Dialog:
	return choice(parent, text, ["OK"])


## Single-line text entry; result is the trimmed text.
static func text_input(parent: Node, title: String, initial := "", max_len := 40) -> Dialog:
	var d := Dialog.new(title)
	var edit := _line_edit(initial)
	edit.max_length = max_len
	d._box.add_child(edit)
	var ok := func():
		if not edit.text.strip_edges().is_empty():
			d.finish(edit.text.strip_edges())
	edit.text_submitted.connect(func(_t): ok.call())
	d.add_buttons(["Cancel", "OK"], [null, ok])
	d._default = ok
	_show(parent, d)
	edit.grab_focus()
	edit.select_all()
	return d


## Pick from a list; result is the chosen index.
static func pick(parent: Node, title: String, items: PackedStringArray, action := "Open") -> Dialog:
	var d := Dialog.new(title)
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(BOX_W - 36, 220)
	list.add_theme_font_override("font", Game.FONT)
	list.add_theme_font_size_override("font_size", 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a2a2a")
	list.add_theme_stylebox_override("panel", sb)
	for it in items:
		list.add_item(it)
	d._box.add_child(list)
	var ok := func():
		var sel := list.get_selected_items()
		if sel.size() > 0:
			d.finish(sel[0])
	list.item_activated.connect(func(i): d.finish(i))
	d.add_buttons(["Cancel", action], [null, ok])
	d._default = ok
	_show(parent, d)
	if items.size() > 0:
		list.select(0)
		list.grab_focus()
	return d


## Shows a level code (with Copy) or, when `editable`, lets the player paste one.
static func code(parent: Node, title: String, text: String, editable: bool) -> Dialog:
	var d := Dialog.new(title)
	var box := TextEdit.new()
	box.text = text
	box.editable = editable
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.custom_minimum_size = Vector2(BOX_W - 36, 140)
	box.add_theme_font_override("font", Game.FONT)
	box.add_theme_font_size_override("font_size", 16)
	d._box.add_child(box)
	if editable:
		var ok := func(): d.finish(box.text.strip_edges().replace("\n", "").replace(" ", ""))
		d.add_buttons(["Cancel", "Paste", "Load"], [null,
			func(): box.text = DisplayServer.clipboard_get(), ok])
		d._default = ok
		_show(parent, d)
		box.grab_focus()
	else:
		var copied := func():
			DisplayServer.clipboard_set(text)
			Game.notice("Copied to clipboard!")
			d.finish(true)
		d.add_buttons(["Close", "Copy to Clipboard"], [null, copied])
		d._default = copied
		_show(parent, d)
	return d


static func _line_edit(initial: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = initial
	e.add_theme_font_override("font", Game.FONT)
	e.add_theme_font_size_override("font_size", 24)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a2a2a")
	sb.border_color = Color.WHITE
	sb.set_border_width_all(2)
	sb.set_content_margin_all(6)
	e.add_theme_stylebox_override("normal", sb)
	e.add_theme_stylebox_override("focus", sb)
	return e
