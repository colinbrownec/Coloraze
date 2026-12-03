class_name GravBlock
extends Block
## Flips gravity when entered with a matching color. Re-arms once the wheel leaves.

@onready var arrow: Sprite2D = $Arrow
var armed := true
var up := true


func _process(delta: float) -> void:
	var want_up := level.wheel.gsign > 0
	if want_up != up:
		up = want_up
		create_tween().tween_property(arrow, "rotation", 0.0 if up else PI, 0.4) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	arrow.modulate.a = move_toward(arrow.modulate.a, 1.0 if is_active() else 0.25,
		(0.1 if is_active() else 0.05) * 45.0 * delta)


func blocks_platform() -> bool:
	return true


func wheel_touch(w: Wheel) -> void:
	if armed and is_active():
		armed = false
		w.flip_gravity()
		var down := Vector2(0, w.gsign)
		level.add_fx(Bits.burst(position + Vector2(19, 19), tint, 14, 200, 0.5, down, 0.8).fall(w.gsign, 500))
		level.add_fx(Ring.new(position + Vector2(19, 19), tint, 30, 0.35))


func wheel_leave(_w: Wheel) -> void:
	armed = true
