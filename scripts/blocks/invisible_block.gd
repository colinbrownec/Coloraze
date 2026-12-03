class_name InvisibleBlock
extends Block
## Solid block that only fades into view when the wheel is within 140px.

const RANGE := 140.0

@onready var sprite: AnimSprite = $Sprite


func _process(_d: float) -> void:
	var to_wheel := level.wheel.position - (position + Vector2(19, 19))
	var d2 := to_wheel.length_squared()
	sprite.visible = d2 < RANGE * RANGE
	if sprite.visible:
		sprite.modulate.a = 1.0 - d2 / (RANGE * RANGE)
		sprite.frame = int(fposmod(rad_to_deg(to_wheel.angle()), 360.0) / 45.0) % 8
