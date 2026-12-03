class_name SpikeBlock
extends Block
## Deadly on touch, whatever the color. Hit area approximates the original cross-shaped pixel mask.


func _build() -> void:
	$Sprite.play_random([0, 1, 2, 1], 7)


func blocks_platform() -> bool:
	return true


func wheel_touch(w: Wheel) -> void:
	w.die()
