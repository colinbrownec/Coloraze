class_name IceBlock
extends Block
## Solid, and slippery while the wheel matches its color: letting go doesn't stop the wheel,
## and turning around takes a while. (The wheel reads this through its floor_block.)

## Fraction of horizontal speed kept per original tick with no input (normal floors keep 0.1).
const SLIDE := 0.985
## Run acceleration multiplier on ice.
const GRIP := 0.3

@onready var sprite: AnimSprite = $Sprite


func _build() -> void:
	sprite.play_random([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 4, 5], 12)


func _process(delta: float) -> void:
	sprite.modulate.a = move_toward(sprite.modulate.a, 1.0 if is_active() else 0.55, 2.0 * delta)
	if is_active() and level.wheel.floor_block == self and absf(level.wheel.velocity.x) > Wheel.TICK \
			and randf() < 0.3:
		var foot := level.wheel.position + Vector2(0, Wheel.RADIUS * level.wheel.gsign)
		level.add_fx(Shard.new(foot, tint, -signf(level.wheel.velocity.x), level.wheel.gsign))
