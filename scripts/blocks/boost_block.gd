class_name BoostBlock
extends Block
## Jumping off it with a matching color launches the wheel higher.
## One-way: solid only from above, so the wheel can jump up through it or roll through its sides
## (original Boost.as switched its type to "boost" whenever the wheel wasn't above it).

const SEQ := [0, 1, 2, 3, 4, 5]

@onready var sprite: AnimSprite = $Sprite
var _sparkle_wait := 0.0


func _build() -> void:
	sprite.play_random(SEQ, 10)


func _physics_process(delta: float) -> void:
	var on := is_active()
	if on and not sprite.playing:
		sprite.resume()
	elif not on and sprite.playing:
		sprite.stop()
	if on and level.wheel.gsign > 0 and level.wheel.floor_block == self:
		_sparkle_wait -= delta * 45.0
		if _sparkle_wait <= 0.0:
			_sparkle_wait = 10.0
			level.add_fx(Sparkle.new(position, tint))


func wheel_jumped(w: Wheel) -> void:
	if w.floor_block != self or not is_active():
		return
	var foot := w.position + Vector2(0, Wheel.RADIUS * w.gsign)
	for side in [-1.0, 1.0]:
		level.add_fx(Bits.burst(foot, tint, 7, 160, 0.4, Vector2(side, -w.gsign * 0.4), 0.6) \
			.fall(w.gsign, 300).damp(2.0))
	level.add_fx(Ring.new(foot, tint, 24, 0.3))


func blocks_platform() -> bool:
	return true
