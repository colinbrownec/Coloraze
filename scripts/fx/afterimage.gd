class_name Afterimage
extends Sprite2D
## Fading copy of the wheel left behind while it's moving faster than it can run.


func _init(src: Sprite2D, pos: Vector2) -> void:
	texture = src.texture
	hframes = src.hframes
	frame = src.frame
	modulate = src.modulate
	modulate.a = 0.5
	position = pos
	z_index = -1


func _process(delta: float) -> void:
	modulate.a -= 2.0 * delta
	scale *= 1.0 - 0.8 * delta
	if modulate.a <= 0.0:
		queue_free()
