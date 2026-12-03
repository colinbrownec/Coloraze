class_name FlipBlock
extends Block
## Every time the wheel jumps while matching its color, it switches between solid and ghost.
## A block that turns solid while the wheel is inside it waits until the wheel is clear.

@onready var sprite: AnimSprite = $Sprite
var on := true
var _pending := false
var _ring := 0.0


func wheel_jumped(w: Wheel) -> void:
	if not is_active():
		return
	if on or _pending:
		_set_on(false)
	elif w.overlaps_rect(Rect2(position, Vector2(CELL, CELL)).grow(1)):
		_pending = true
		sprite.frame = 0
		sprite.modulate.a = 0.5
	else:
		_set_on(true)
	_ring = 1.0
	_shed()
	sprite.scale = Vector2(0.7, 0.7)
	create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shed() -> void:
	var b := Bits.new(tint)
	for i in 10:
		var edge := randi() % 4
		var t := randf_range(0, 38)
		var p: Vector2 = [Vector2(t, 0), Vector2(38, t), Vector2(t, 38), Vector2(0, t)][edge]
		var out: Vector2 = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][edge]
		b.add(position + p, out * randf_range(40, 90), randf_range(0.25, 0.4))
	level.add_fx(b.damp(3.0))


func _set_on(v: bool) -> void:
	on = v
	_pending = false
	set_solid(v)
	sprite.frame = 0 if v else 1
	sprite.modulate.a = 1.0


func _physics_process(_d: float) -> void:
	if _pending and not level.wheel.overlaps_rect(Rect2(position, Vector2(CELL, CELL)).grow(1)):
		_set_on(true)


func _process(delta: float) -> void:
	if _ring > 0.0:
		_ring = maxf(0.0, _ring - delta * 4.0)
		queue_redraw()


func _draw() -> void:
	if _ring > 0.0:
		var c := tint
		c.a = _ring * 0.7
		var g := (1.0 - _ring) * 10.0
		draw_rect(Rect2(Vector2(-g, -g), Vector2(38 + 2 * g, 38 + 2 * g)), c, false, 2.0)


func blocks_platform() -> bool:
	return on


func get_state() -> Variant:
	return on


func set_state(s: Variant) -> void:
	_set_on(s)
