class_name LinesBackground
extends CanvasLayer
## Five huge faint slanted bars drifting behind the level, tinted the wheel's color,
## with faint motes of that color drifting up the screen.

var bars: Array[ColorRect] = []
var _tint := Color.WHITE
var _motes: Bits
var _mote_wait := 0.0


func _init() -> void:
	layer = -1
	for i in 5:
		var r := ColorRect.new()
		r.size = Vector2(1, 700)
		r.position = Vector2(randf() * 900, -10)
		r.rotation = deg_to_rad(30)
		r.scale.x = 5 + randf() * 25
		r.color.a = 0.05
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		bars.append(r)
		_slide(r)
		_resize(r)
	_motes = Bits.new(Color.WHITE)
	_motes.keep_alive = true
	add_child(_motes)
	for i in 20:
		_spawn_mote(Vector2(randf() * 640, randf() * 480))


func _process(delta: float) -> void:
	_mote_wait -= delta
	while _mote_wait <= 0.0:
		_mote_wait += randf_range(0.15, 0.35)
		_spawn_mote(Vector2(randf() * 640, 490))


## Motes keep the color they were born with, so a color change washes through gradually.
func _spawn_mote(at: Vector2) -> void:
	_motes.add(at, Vector2(randf_range(-5, 5), -randf_range(10, 25)), randf_range(8.0, 16.0), 2.0,
		Color(_tint, randf_range(0.12, 0.3)))


func set_tint(c: Color) -> void:
	_tint = c
	for r in bars:
		r.color = Color(c, 0.05)


func _slide(r: ColorRect) -> void:
	var t := r.create_tween()
	t.tween_property(r, "position:x", randf() * 900, 2 + randf() * 8) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_slide.bind(r))


func _resize(r: ColorRect) -> void:
	var t := r.create_tween()
	t.tween_property(r, "scale:x", 5 + randf() * 25, 4 + randf() * 16) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_resize.bind(r))
