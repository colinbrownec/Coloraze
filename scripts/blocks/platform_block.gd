class_name PlatformBlock
extends Block
## Half-height platform that slides horizontally (while the wheel matches its color),
## reversing at obstacles and carrying the wheel.

const SPEED := 45.0 # original: 1px per 45fps tick

var dir := -1.0


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	var step := dir * SPEED * delta
	if not _blocked(step):
		position.x += step
	elif not _blocked(-step):
		var edge := position + Vector2(38 if dir > 0 else 0, 19)
		level.add_fx(Bits.burst(edge, tint, 5, 60, 0.35, Vector2(-dir, 0), PI).damp(4.0))
		dir = -dir
	else:
		position.x += step


func _blocked(dx: float) -> bool:
	return level.platform_blocked(Rect2(position + Vector2(dx, 9), Vector2(38, 20)).grow(-0.01), self)


func blocks_platform() -> bool:
	return true


func get_state() -> Variant:
	return [position.x, dir]


func set_state(s: Variant) -> void:
	position.x = s[0]
	dir = s[1]
