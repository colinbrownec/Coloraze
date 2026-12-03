class_name CheckpointBlock
extends Block
## Touch to raise the flag and save progress; press C to return here.

@onready var sprite: AnimSprite = $Sprite
var raised := false


func wheel_enter(_w: Wheel) -> void:
	level.reach_checkpoint(self)


func set_raised(on: bool) -> void:
	if on == raised:
		return
	raised = on
	sprite.play([0, 1, 2, 3, 4, 5] if on else [5, 4, 3, 2, 1, 0], 6, false)
	if on:
		var foot := position + Vector2(19, 36)
		var fountain := Bits.burst(foot, tint, 16, 170, 0.9, Vector2.UP, 0.7).fall(1.0, 380)
		level.add_fx(fountain)
		level.add_fx(Ring.new(position + Vector2(19, 19), tint, 32, 0.4))
