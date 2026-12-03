class_name KeyBlock
extends Block
## Picked up on touch; opens one lock of the same color. Sways and glints while waiting.

@onready var sprite: AnimSprite = $Sprite
var taken := false
var _bob := randf() * TAU
var _glint_wait := randf_range(0.5, 2.0)


func _process(delta: float) -> void:
	if taken:
		return
	_bob = fmod(_bob + delta * 2.0, TAU)
	sprite.position.y = 2 + roundf(sin(_bob) * 1.5)
	_glint_wait -= delta
	if _glint_wait <= 0.0:
		_glint_wait = randf_range(1.0, 2.5)
		var at := position + sprite.position + Vector2(randf_range(2, 12), randf_range(2, 30))
		var b := Bits.new(Color(1, 1, 1, 0.9).lerp(tint, 0.3))
		b.add(at, Vector2(0, -12), 0.5, 2.0)
		level.add_fx(b)


func wheel_touch(w: Wheel) -> void:
	if not taken:
		Audio.play("keys")
		level.add_key(color_id)
		var center := position + Vector2(19, 19)
		level.add_fx(Bits.burst(center, tint, 10, 120, 0.5, Vector2(0, -w.gsign), PI * 1.2).fall(w.gsign, 300))
		level.add_fx(Ring.new(center, tint, 26, 0.3))
		set_state(true)


func get_state() -> Variant:
	return taken


func set_state(s: Variant) -> void:
	taken = s
	sprite.visible = not taken
	trigger.get_child(0).set_deferred("disabled", taken)
