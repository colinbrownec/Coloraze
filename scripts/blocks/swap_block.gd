class_name SwapBlock
extends Block
## Touching it trades colors: the wheel takes the block's color, the block takes the wheel's.
## Fires once per touch, so you have to leave and come back to swap again.

@onready var sprite: AnimSprite = $Sprite


func wheel_enter(w: Wheel) -> void:
	if w.color_id == color_id:
		return
	var old := w.color_id
	Audio.play("change")
	for i in 8:
		level.add_fx(SwapSpark.new(position + Vector2(19, 19), w.position, tint, i))
		level.add_fx(SwapSpark.new(w.position, position + Vector2(19, 19), Palette.color(old), i))
	level.set_wheel_color(color_id)
	_set_color(old)
	sprite.rotation = 0.0
	create_tween().tween_property(sprite, "rotation", PI, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_color(id: int) -> void:
	color_id = id
	tint = Palette.color(id)
	create_tween().tween_property(sprite, "modulate", tint, 0.35)


func get_state() -> Variant:
	return color_id


func set_state(s: Variant) -> void:
	color_id = s
	tint = Palette.color(s)
	sprite.modulate = tint
	sprite.rotation = 0.0
