class_name DashBlock
extends Block
## Speed pad: rolling over it with a matching color shoots the wheel forward at double speed.
## The extra speed bleeds off over about a second (see Wheel.overspeed).

const SPEED := 11.0 * Wheel.TICK

@onready var sprite: AnimSprite = $Sprite
var _primed := true


func _build() -> void:
	sprite.play_random([0, 1, 2, 3], 10)


func _process(delta: float) -> void:
	var on := is_active()
	if on and not sprite.playing:
		sprite.resume()
	elif not on and sprite.playing:
		sprite.stop()
	sprite.modulate.a = move_toward(sprite.modulate.a, 1.0 if on else 0.45, 3.0 * delta)
	if level.wheel.floor_block != self:
		_primed = true


func wheel_bump(w: Wheel, normal: Vector2) -> void:
	if not is_active() or normal.dot(w.up_direction) < 0.5:
		return
	var dir := signf(w.velocity.x)
	if dir == 0.0:
		return
	w.dash(dir * SPEED)
	if _primed:
		_primed = false
		Audio.play("boost", 0.15)
		for i in 3:
			level.add_fx(Sparkle.new(position + Vector2(i * 8 - 8, 0), tint))
		var foot := w.position + Vector2(0, Wheel.RADIUS * w.gsign)
		var streaks := Bits.new(tint)
		for i in 8:
			streaks.add(foot + Vector2(0, -w.gsign * randf_range(0, 20)), Vector2(-dir * randf_range(120, 260), 0),
				randf_range(0.2, 0.4), 2.0)
		level.add_fx(streaks.damp(3.0))
