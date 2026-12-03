class_name Bits
extends Node2D
## A handful of square pixel particles simulated together: velocity, gravity, drag and an
## optional spring pull toward a point. Positions are in the parent's space.
## Frees itself once every particle has died, unless `keep_alive` (a long-lived emitter).

var tint: Color
var gravity := Vector2.ZERO
var drag := 0.0
var pull_to := Vector2.ZERO
var pull := 0.0
var keep_alive := false

var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _col := PackedColorArray()


func _init(color: Color) -> void:
	tint = color


## `count` particles from `pos` flying out at up to `speed` px/s, within `spread` radians of `dir`.
static func burst(pos: Vector2, color: Color, count: int, speed: float, life := 0.5,
		dir := Vector2.RIGHT, spread := TAU) -> Bits:
	var b := Bits.new(color)
	for i in count:
		var a := dir.angle() + randf_range(-spread, spread) / 2.0
		b.add(pos, Vector2.from_angle(a) * speed * randf_range(0.3, 1.0), life * randf_range(0.6, 1.0),
			2.0 if randf() < 0.7 else 3.0)
	return b


## Same as `burst`, but every particle takes a random palette color.
static func confetti(pos: Vector2, count: int, speed: float, life := 0.8, dir := Vector2.UP,
		spread := TAU) -> Bits:
	var b := burst(pos, Color.WHITE, count, speed, life, dir, spread)
	for i in count:
		b._col[i] = UiKit.random_hover_color()
	return b


## `color` overrides `tint` for this particle.
func add(pos: Vector2, vel: Vector2, life: float, size := 2.0, color: Variant = null) -> void:
	_p.append(pos)
	_v.append(vel)
	_age.append(0.0)
	_life.append(life)
	_size.append(size)
	_col.append(tint if color == null else color)


## Drop dead particles so a long-lived emitter doesn't grow forever.
func _compact() -> void:
	var i := 0
	while i < _p.size():
		if _age[i] >= _life[i]:
			for arr in [_p, _v, _age, _life, _size, _col]:
				arr.remove_at(i)
		else:
			i += 1


## Gravity along the wheel's current gravity sign.
func fall(gsign: float, strength := 400.0) -> Bits:
	gravity = Vector2(0, gsign * strength)
	return self


func damp(d: float) -> Bits:
	drag = d
	return self


func attract(point: Vector2, strength: float) -> Bits:
	pull_to = point
	pull = strength
	return self


func _process(delta: float) -> void:
	var alive := false
	var keep := 1.0 / (1.0 + drag * delta)
	for i in _p.size():
		if _age[i] >= _life[i]:
			continue
		_age[i] += delta
		var v := _v[i] + gravity * delta
		if pull != 0.0:
			v += (pull_to - _p[i]) * pull * delta
		v *= keep
		_v[i] = v
		_p[i] += v * delta
		alive = true
	if keep_alive:
		if _p.size() > 128:
			_compact()
	elif not alive:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for i in _p.size():
		if _age[i] >= _life[i]:
			continue
		var k := 1.0 - _age[i] / _life[i]
		var c := _col[i]
		c.a *= minf(1.0, k * 2.0)
		var s := maxf(1.0, roundf(_size[i] * minf(1.0, k * 1.5)))
		draw_rect(Rect2((_p[i] - Vector2(s, s) / 2.0).round(), Vector2(s, s)), c)
