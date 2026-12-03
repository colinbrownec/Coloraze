class_name Sparkle
extends Node2D
## Thin rising streak above an active boost block.

var tint: Color
var goto_y: float
var alpha := 0.0
var fading := false


func _init(block_pos: Vector2, color: Color) -> void:
	tint = color
	position = block_pos + Vector2(2 + randi_range(1, 16) * 2, -6)
	goto_y = block_pos.y - (13 + randf() * 12)
	create_tween().tween_property(self, "alpha", 1.0, 0.2)


func _process(delta: float) -> void:
	position.y -= 0.75 * 45.0 * delta
	if position.y < goto_y and not fading:
		fading = true
		var t := create_tween()
		t.tween_property(self, "alpha", 0.0, 0.3)
		t.tween_callback(queue_free)
	queue_redraw()


func _draw() -> void:
	var c := tint
	c.a = alpha
	draw_rect(Rect2(0, 0, 2, 10), c)
