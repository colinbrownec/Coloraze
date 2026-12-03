class_name TilesBackground
extends Node2D
## Menu background: a 4x3 grid of big faint squares that randomly bloom in random colors, drawn
## outlined like the level blocks, with palette motes drifting up through them.

class Tile extends Control:
	var color := Color.WHITE

	func _ready() -> void:
		size = Vector2(160, 160)
		pivot_offset = size / 2
		scale = Vector2.ZERO
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lull()

	func _lull() -> void:
		var t := create_tween()
		t.tween_interval(randf() * 35.0 * 0.3)
		t.tween_callback(_grow)

	func _grow() -> void:
		color = Palette.color(randi() % 12)
		queue_redraw()
		var time := 3.0 + randf() * 7.0
		var t := create_tween()
		t.tween_property(self, "scale", Vector2.ONE, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(self, "scale", Vector2.ZERO, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		t.tween_callback(_lull)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(color, 0.1))


var _motes: Bits
var _mote_wait := 0.0


func _ready() -> void:
	z_index = -10
	for i in 4:
		for j in 3:
			var tile := Tile.new()
			tile.position = Vector2(i * 160 - 80, j * 160 - 80)
			add_child(tile)
	_motes = Bits.new(Color.WHITE)
	_motes.keep_alive = true
	add_child(_motes)
	# Start with the screen already populated instead of everything rising from the bottom.
	for i in 30:
		_spawn_mote(Vector2(randf() * 640, randf() * 480))


func _process(delta: float) -> void:
	_mote_wait -= delta
	while _mote_wait <= 0.0:
		_mote_wait += randf_range(0.08, 0.2)
		_spawn_mote(Vector2(randf() * 640, 490))


func _spawn_mote(at: Vector2) -> void:
	var c := Color(UiKit.random_hover_color(), randf_range(0.25, 0.6))
	_motes.add(at, Vector2(randf_range(-6, 6), -randf_range(15, 40)), randf_range(5.0, 12.0),
		2.0 if randf() < 0.8 else 3.0, c)
