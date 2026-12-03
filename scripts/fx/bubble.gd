class_name Bubble
extends Node2D
## Bubble rising (against gravity) out of a float zone.

var tint: Color
var gsign: float
var r := randf_range(2.0, 4.0)
var _t := randf() * TAU
var _life := 0.0


func _init(pos: Vector2, color: Color, p_gsign: float) -> void:
	position = pos
	tint = color
	gsign = p_gsign
	z_index = -1


func _process(delta: float) -> void:
	_life += delta
	_t += delta * 5.0
	position += Vector2(sin(_t) * 12.0, -gsign * 50.0) * delta
	tint.a = clampf(minf(_life * 4.0, 1.4 - _life), 0.0, 0.7)
	if _life >= 1.4:
		queue_free()


func _draw() -> void:
	draw_arc(Vector2.ZERO, r, 0, TAU, 12, tint, 1.0)
