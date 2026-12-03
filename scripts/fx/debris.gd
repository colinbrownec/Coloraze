class_name Debris
extends Sprite2D
## A piece cut out of a block sprite. Held in place (shivering by `shake` px) until `drop()`,
## then it tumbles away under gravity and fades.

var vel := Vector2.ZERO
var spin := 0.0
var gravity := Vector2.ZERO
var falling := false
var shake := 0.0
var _home: Vector2


## `region` is in texture pixels; `pos` is where the region's center sits.
func _init(tex: Texture2D, region: Rect2, pos: Vector2, color: Color) -> void:
	texture = tex
	region_enabled = true
	region_rect = region
	modulate = color
	position = pos
	_home = pos


func drop(v: Vector2, p_spin: float, g: Vector2) -> void:
	falling = true
	position = _home
	vel = v
	spin = p_spin
	gravity = g


func _process(delta: float) -> void:
	if not falling:
		if shake > 0.0:
			position = _home + Vector2(randi_range(-1, 1), randi_range(-1, 1)) * shake
		return
	vel += gravity * delta
	position += vel * delta
	rotation += spin * delta
	modulate.a -= delta / 0.8
	if modulate.a <= 0.0:
		queue_free()
