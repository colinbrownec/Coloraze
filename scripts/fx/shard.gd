class_name Shard
extends Node2D
## Ice chip kicked up behind a wheel sliding on ice.

var vel: Vector2
var tint: Color
var gsign: float


func _init(pos: Vector2, color: Color, back: float, p_gsign: float) -> void:
	position = pos + Vector2(randf_range(-6, 6), 0)
	tint = color
	gsign = p_gsign
	vel = Vector2(back * randf_range(20, 70), -p_gsign * randf_range(30, 80))


func _process(delta: float) -> void:
	position += vel * delta
	vel.y += gsign * 300.0 * delta
	tint.a -= 2.5 * delta
	if tint.a <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-1, -1, 2, 2), tint)
