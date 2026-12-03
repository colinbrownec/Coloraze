class_name BrokenBlock
extends Block
## Crumbles and falls away once the wheel lands on it. The three bricks shiver, then drop one by
## one (the one nearest the ground first) and tumble away as debris.

## The bricks in the sprite's first frame (neighbours share their 1px edge).
const BRICKS := [Rect2(0, 0, 38, 13), Rect2(0, 12, 38, 14), Rect2(0, 25, 38, 13)]
## Seconds after landing that each brick lets go; the block stops being solid with the last one,
## at the same moment the original's crumble animation did.
const DROP_AT := [0.1, 0.3, 0.5]

@onready var sprite: AnimSprite = $Sprite
var broken := false
var fall_dir := 1.0
var _t := 0.0
var _dropped := 0
var _bricks: Array[Debris] = []


func wheel_bump(w: Wheel, normal: Vector2) -> void:
	if not broken and normal.dot(w.up_direction) > 0.5:
		break_apart()


func break_apart(sound := true) -> void:
	broken = true
	if sound:
		Audio.play("crumble")
	fall_dir = level.wheel.gsign
	sprite.visible = false
	_t = 0.0
	_dropped = 0
	for r: Rect2 in BRICKS:
		var d := Debris.new(sprite.texture, r, r.position + r.size / 2, tint)
		d.shake = 1.0
		add_child(d)
		_bricks.append(d)
	if fall_dir > 0:
		_bricks.reverse()


func _process(delta: float) -> void:
	if not broken or _dropped >= _bricks.size():
		return
	_t += delta
	while _dropped < _bricks.size() and _t >= DROP_AT[_dropped]:
		var d := _bricks[_dropped]
		if is_instance_valid(d):
			d.drop(Vector2(randf_range(-25, 25), fall_dir * 30), randf_range(-2.5, 2.5),
				Vector2(0, fall_dir * 1200))
			var edge := position + d.position + Vector2(0, fall_dir * 6)
			level.add_fx(Bits.burst(edge, tint, 5, 60, 0.4, Vector2(0, fall_dir), PI).fall(fall_dir, 300))
		_dropped += 1
		if _dropped == _bricks.size():
			set_solid(false)


func _clear_bricks() -> void:
	for d in _bricks:
		if is_instance_valid(d):
			d.queue_free()
	_bricks.clear()


func get_state() -> Variant:
	return broken


func set_state(s: Variant) -> void:
	broken = s
	_clear_bricks()
	sprite.stop()
	sprite.frame = 0
	sprite.visible = not broken
	set_solid(not broken)
