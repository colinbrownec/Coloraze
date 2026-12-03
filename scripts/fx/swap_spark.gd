class_name SwapSpark
extends Node2D
## Colored spark that arcs from one point to another when a swap block trades colors.

var from: Vector2
var to: Vector2
var tint: Color
var bend: Vector2
var _t := 0.0


func _init(p_from: Vector2, p_to: Vector2, color: Color, i: int) -> void:
	from = p_from
	to = p_to
	tint = color
	bend = Vector2.from_angle(i * TAU / 8.0) * 30.0
	position = from
	_t = -i * 0.015


func _process(delta: float) -> void:
	_t += delta * 2.5
	var k := clampf(_t, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	position = from.lerp(to, e) + bend * sin(PI * e)
	if _t >= 1.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-2, -2, 4, 4), tint)
