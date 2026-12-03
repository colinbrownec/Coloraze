class_name GelBlock
extends Block
## Bouncy when the wheel matches its color: floors bounce back by fall height, walls reflect.
## A hit squashes it along the hit axis on a damped spring and flicks off droplets.

## Spring stiffness (1/s²) and damping (1/s) for the squash wobble.
const STIFF := 520.0
const DAMP := 9.0
const FACES := [Vector2(19, 0), Vector2(0, 19), Vector2(19, 38), Vector2(38, 19)]
const NORMALS := [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]

@onready var sprite: AnimSprite = $Sprite
var _squash := 0.0
var _squash_v := 0.0


## direction: 0 top, 1 left, 2 bottom, 3 right — the face that was hit.
## strength: 0..1, how hard (resting contact passes 0 and is ignored).
func hit(direction: int, strength := 1.0) -> void:
	if strength < 0.1:
		return
	sprite.rotation = direction * PI / 2
	_squash_v = maxf(_squash_v, 6.0 * strength)
	var n: Vector2 = NORMALS[direction]
	level.add_fx(Bits.burst(position + FACES[direction] + n * 2, tint, int(3 + 7 * strength),
		140 * strength + 40, 0.5, n, 2.2).fall(level.wheel.gsign, 500))


func _process(delta: float) -> void:
	if _squash == 0.0 and _squash_v == 0.0:
		return
	_squash_v += (-STIFF * _squash - DAMP * _squash_v) * delta
	_squash += _squash_v * delta
	if absf(_squash) < 0.004 and absf(_squash_v) < 0.05:
		_squash = 0.0
		_squash_v = 0.0
	var s := clampf(_squash, -0.35, 0.35)
	sprite.scale = Vector2(1.0 + s * 0.6, 1.0 - s)
