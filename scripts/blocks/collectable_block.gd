class_name CollectableBlock
extends Block
## Gem; all of them must be collected before finishes open. Bobs gently while waiting.

const SEQ := [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,2,3,4,5,6]

@onready var sprite: AnimSprite = $Sprite
var taken := false
var _bob := randf() * TAU


func _build() -> void:
	sprite.play_random(SEQ, 15)


func _process(delta: float) -> void:
	if taken:
		return
	_bob = fmod(_bob + delta * 2.5, TAU)
	sprite.position.y = 9 + roundf(sin(_bob) * 2.0)


func wheel_touch(w: Wheel) -> void:
	if taken:
		return
	var center := position + Vector2(19, 19)
	for corner in 4:
		level.add_fx(CollectPiece.new(position + Vector2(13, 14), tint, corner, w.gsign))
	level.add_fx(Bits.burst(center, tint, 12, 150, 0.6).damp(3.0))
	level.add_fx(Ring.new(center, tint, 34))
	set_state(true)
	level.collect()


func get_state() -> Variant:
	return taken


func set_state(s: Variant) -> void:
	taken = s
	sprite.visible = not taken
	trigger.get_child(0).set_deferred("disabled", taken)
