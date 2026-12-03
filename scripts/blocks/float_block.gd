class_name FloatBlock
extends Block
## Updraft zone (not solid): with a matching color, the wheel floats up through it.
## Stack them into columns; the wheel bobs at the top.

## Speed (px/s) the updraft carries the wheel toward, and how fast it gets there (px/s²).
const RISE := 4.0 * Wheel.TICK
const LIFT := 0.9 * Wheel.TICK * Wheel.TICK

@onready var sprite: AnimSprite = $Sprite
var _bubble_wait := randf()


func _build() -> void:
	sprite.play_random([0, 1, 2, 3, 4, 5], 8)


func _process(delta: float) -> void:
	var on := is_active()
	sprite.modulate.a = move_toward(sprite.modulate.a, 0.9 if on else 0.3, 3.0 * delta)
	if on:
		_bubble_wait -= delta
		if _bubble_wait <= 0.0:
			_bubble_wait = randf_range(0.4, 1.2)
			level.add_fx(Bubble.new(position + Vector2(randf_range(6, 32), 36 if level.wheel.gsign > 0 else 2),
				tint, level.wheel.gsign))


func wheel_touch(w: Wheel) -> void:
	if is_active():
		w.float_in()
