class_name LockBlock
extends Block
## Solid until the wheel touches it while carrying a key of the same color.

@onready var sprite: AnimSprite = $Sprite
var locked := true


func try_unlock() -> void:
	if locked and level.use_key(color_id):
		Audio.play("unlock")
		unlock()
		var center := position + Vector2(19, 18)
		level.add_fx(Bits.burst(center, tint, 14, 160, 0.55).fall(level.wheel.gsign, 350).damp(2.0))
		level.add_fx(Ring.new(center, tint, 30))


func unlock() -> void:
	locked = false
	set_solid(false)
	sprite.frame = 1
	z_index = -1
	create_tween().tween_property(sprite, "modulate:a", 0.3, 0.3)


func get_state() -> Variant:
	return locked


func set_state(s: Variant) -> void:
	if s == locked:
		return
	if s:
		locked = true
		set_solid(true)
		sprite.frame = 0
		sprite.modulate.a = 1.0
		z_index = 0
	else:
		unlock()
