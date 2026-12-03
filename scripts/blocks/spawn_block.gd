class_name SpawnBlock
extends Block
## Ghost block that becomes solid after a matching wheel passes through it.

@onready var sprite: AnimSprite = $Sprite
var begun := false
var done := false


func _build() -> void:
	sprite.play_random([0, 1, 2, 3, 4, 5], 8)


func wheel_touch(_w: Wheel) -> void:
	if not done and is_active():
		begun = true


func wheel_leave(_w: Wheel) -> void:
	if begun and not done:
		done = true
		set_solid(true)
		sprite.play([6, 7], 4, false)
		_materialize()


## Bits rush in from all around and land on the block's center as it turns solid.
func _materialize() -> void:
	var center := position + Vector2(19, 19)
	var b := Bits.new(tint)
	for i in 14:
		var from := center + Vector2.from_angle(randf() * TAU) * randf_range(26, 40)
		var life := randf_range(0.2, 0.3)
		b.add(from, (center - from) / life, life)
	level.add_fx(b)
	sprite.modulate = Color.WHITE
	create_tween().tween_property(sprite, "modulate", tint, 0.4)


func get_state() -> Variant:
	return done


func set_state(s: Variant) -> void:
	done = s
	begun = s
	set_solid(done)
	sprite.modulate = tint
	if done:
		sprite.play([7], 0)
	else:
		sprite.play_random([0, 1, 2, 3, 4, 5], 8)
