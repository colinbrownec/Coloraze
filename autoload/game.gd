extends Node
## Screen switching with the original "Squares" wipe, plus global hotkeys.

const FONT := preload("res://assets/fonts/04b03.ttf")

var _layer: CanvasLayer
var _wipe: Wipe
var busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_wipe = Wipe.new()
	_layer.add_child(_wipe)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute") and not event.is_echo():
		Audio.toggle_mute()
		notice("Sound Off" if Save.mute else "Sound On")


## Swap the current screen for `next` (a freshly created, un-parented node).
func goto(next: Node, checkered := false, size := 160) -> void:
	if busy:
		next.free()
		return
	busy = true
	await _wipe.run(true, checkered, size)
	var tree := get_tree()
	var old := tree.current_scene
	tree.root.add_child(next)
	tree.current_scene = next
	if old:
		old.queue_free()
	tree.paused = false
	busy = false
	await _wipe.run(false, checkered, size)


## Swap screens instantly (used for quick level restarts).
func replace(next: Node) -> void:
	var tree := get_tree()
	var old := tree.current_scene
	tree.root.add_child(next)
	tree.current_scene = next
	if old:
		old.queue_free()
	tree.paused = false


## Replace the current scene immediately, with only the reveal half of the wipe.
func start(first: Node) -> void:
	var tree := get_tree()
	var old := tree.current_scene
	tree.root.add_child.call_deferred(first)
	tree.set_deferred("current_scene", first)
	if old:
		old.queue_free.call_deferred()
	_wipe.run(false, false, 160, Color.BLACK)


func notice(text: String) -> void:
	var l := label(text, 16)
	l.size = Vector2(640, 20)
	l.position = Vector2(0, 84)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(l)
	UiKit.pop(l, 0.7, 0.35)
	var t := l.create_tween()
	t.tween_interval(1.2)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)


## Label using the original 04b03 pixel font.
static func label(text: String, size := 16, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


class Wipe extends Control:
	var scale_amt := 0.0
	var checkered := false
	var cell := 160
	var tint := Color("202020")
	var _hue := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func run(expand: bool, check: bool, size: int, color := Color("202020")) -> void:
		checkered = check
		cell = size
		tint = color
		_hue = randi() % 12
		# Original: squares grow by size/2000 of full scale per 45fps frame.
		var duration := 2000.0 / size / 45.0
		scale_amt = 0.0 if expand else 1.0
		var t := create_tween()
		t.tween_property(self, "scale_amt", 1.0 if expand else 0.0, duration)
		if expand:
			t.tween_interval(15.0 / 45.0)
		await t.finished

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if scale_amt <= 0.0:
			return
		var s := cell * scale_amt
		for i in range(ceili(640.0 / cell)):
			for j in range(ceili(480.0 / cell)):
				var c := Color.WHITE if checkered and (i + j) % 2 == 0 else tint
				var r := Rect2((i + 0.5) * cell - s / 2, (j + 0.5) * cell - s / 2, s, s)
				draw_rect(r, c)
				# Each square outlined in a palette color, like a block, walking the palette diagonally.
				var edge := Color(Palette.color(UiKit.HOVER_COLORS[(_hue + i + j) % UiKit.HOVER_COLORS.size()]), 0.8)
				draw_rect(r.grow(-3.0 * scale_amt), edge, false, 4.0 * scale_amt)
