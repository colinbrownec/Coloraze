class_name ToggleBlock
extends Block
## Touching it paints the wheel this block's color.

const SEQ := [0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,2,3,4,5,6,7,8,9]

@onready var sprite: AnimSprite = $Sprite


func _build() -> void:
	sprite.play(SEQ, 15, true, randi_range(14, 22))


func wheel_touch(w: Wheel) -> void:
	if w.color_id != color_id:
		Audio.play("change")
		level.set_wheel_color(color_id)
		level.add_fx(Bits.burst(w.position, tint, 12, 130, 0.45).damp(4.0))
		sprite.scale = Vector2(1.2, 1.2)
		create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
