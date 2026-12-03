class_name Ring
extends Node2D
## Expanding, fading shockwave circle.

var tint: Color
var from_r: float
var to_r: float
var time: float
var _t := 0.0


func _init(pos: Vector2, color: Color, p_to_r := 30.0, p_time := 0.35, p_from_r := 4.0) -> void:
	position = pos
	tint = color
	to_r = p_to_r
	from_r = p_from_r
	time = p_time


func _process(delta: float) -> void:
	_t += delta / time
	if _t >= 1.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	var c := tint
	c.a *= 0.8 * (1.0 - _t)
	draw_arc(Vector2.ZERO, lerpf(from_r, to_r, e), 0, TAU, 32, c, 2.0 * (1.0 - _t) + 1.0)
