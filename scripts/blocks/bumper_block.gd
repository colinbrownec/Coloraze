class_name BumperBlock
extends Block
## Pinball bumper: when colors match, touching it from any side fires the wheel straight away
## from its center. Otherwise it's just a solid block.

const POWER := 10.5 * Wheel.TICK
## Extra lift so side hits arc upward instead of skimming the floor.
const LIFT := 0.3

@onready var sprite: AnimSprite = $Sprite
var _cooldown := 0.0
var _ring := 0.0


func _process(delta: float) -> void:
	_cooldown -= delta
	sprite.modulate.a = move_toward(sprite.modulate.a, 1.0 if is_active() else 0.4, 3.0 * delta)
	if _ring > 0.0:
		_ring = maxf(0.0, _ring - delta * 2.5)
		queue_redraw()


func wheel_bump(w: Wheel, _normal: Vector2) -> void:
	if _cooldown > 0.0 or not is_active():
		return
	_cooldown = 0.12
	var dir := (w.position - (position + Vector2(19, 19))).normalized()
	dir = (dir + w.up_direction * LIFT).normalized()
	w.launch(dir * POWER)
	level.add_fx(Bits.burst(w.position - dir * Wheel.RADIUS, tint, 10, 220, 0.4, dir, 1.6).damp(4.0))
	Audio.play("boost", 0.1)
	sprite.play([1, 2, 0], 14, false)
	sprite.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_ring = 1.0


func _draw() -> void:
	if _ring <= 0.0:
		return
	var c := tint
	c.a = _ring * 0.8
	var r := 19.0 + (1.0 - _ring) * 34.0
	draw_arc(Vector2(19, 19), r, 0, TAU, 32, c, 2.0)
	c.a *= 0.5
	draw_arc(Vector2(19, 19), r * 0.7, 0, TAU, 32, c, 2.0)
