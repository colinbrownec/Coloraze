class_name FinishBlock
extends Block
## Level exit. Needs a matching (or white) color, and is dormant until every collectable is taken.

const SEQ := [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,2,3,4,5,6]

@onready var sprite: AnimSprite = $Sprite
var open := true
var _mote_wait := randf()


func _build() -> void:
	sprite.play_random(SEQ, 15)


func set_open(on: bool) -> void:
	open = on
	if on:
		sprite.play_random(SEQ, 15)
	else:
		sprite.play([0], 0)


func _process(delta: float) -> void:
	if not open or not is_active():
		return
	_mote_wait -= delta
	if _mote_wait <= 0.0:
		_mote_wait = randf_range(0.12, 0.3)
		var b := Bits.new(tint)
		var up := -level.wheel.gsign
		b.add(position + Vector2(randf_range(4, 34), 19 - up * 16), Vector2(randf_range(-6, 6), up * randf_range(25, 50)),
			randf_range(0.6, 1.0))
		level.add_fx(b)


func blocks_platform() -> bool:
	return true


func wheel_touch(_w: Wheel) -> void:
	if open and is_active() and not level.finished:
		var center := position + Vector2(19, 19)
		level.add_fx(Bits.burst(center, tint, 30, 260, 0.9).damp(2.5))
		level.add_fx(Ring.new(center, tint, 60, 0.6))
		level.finish()
