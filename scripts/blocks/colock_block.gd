class_name ColockBlock
extends Block
## Color lock: solid, except to a wheel of exactly its color. Stays passable until the wheel leaves.

const SEQ := [0, 1, 2, 3, 4, 5]

@onready var sprite: AnimSprite = $Sprite
var passable := false


func _build() -> void:
	sprite.play_random(SEQ, 12)


func _physics_process(delta: float) -> void:
	var match := color_id == level.wheel.color_id
	var want := passable
	if match:
		want = true
	elif passable and not level.wheel.overlaps_rect(Rect2(position, Vector2(CELL, CELL))):
		want = false
	if want != passable:
		passable = want
		set_solid(not passable)
	if match and sprite.playing:
		sprite.stop()
	elif not match and not sprite.playing:
		sprite.resume()
	sprite.modulate.a = move_toward(sprite.modulate.a, 0.5 if match else 1.0, 0.05 * 45.0 * delta)


func blocks_platform() -> bool:
	return not passable
