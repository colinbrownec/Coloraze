class_name PortalBlock
extends Block
## Warps the wheel to the other portal of the same color. Dots orbit the center.

const CENTER := Vector2(19, 19)
## How close (px) the wheel's center must get to the portal's center to warp.
## The original used 10, which feels tight at 60fps with smooth movement.
const WARP_RADIUS := 20.0

var hold := false
var dot_angle := float(randi_range(0, 89) * 4)
var dot_scales := [1.0, 1.0, 0.2, 0.2]
var grow_big := false
var splash := 0.0
var _mote_wait := randf()


func _physics_process(delta: float) -> void:
	var t := delta * 45.0
	var wheel := level.wheel
	if not hold:
		if is_active() and wheel.position.distance_to(position + CENTER) <= WARP_RADIUS:
			level.warp(self)
	elif not wheel.overlaps_rect(Rect2(position, Vector2(38, 38))):
		hold = false

	dot_angle = fposmod(dot_angle - 4.0 * t, 360.0)
	for i in 4:
		if splash > 0.0:
			dot_scales[i] += (splash - dot_scales[i]) * minf(1.0, 0.5 * t)
		else:
			var growing: bool = (i < 2) == grow_big
			dot_scales[i] = move_toward(dot_scales[i], 1.0 if growing else 0.2, 0.05 * t)
	if splash <= 0.0 and (dot_scales[0] <= 0.2 or dot_scales[0] >= 1.0):
		grow_big = dot_scales[0] <= 0.2
	z_index = 5 if splash > 0.0 else 0
	queue_redraw()
	if is_active():
		_mote_wait -= delta
		if _mote_wait <= 0.0:
			_mote_wait = randf_range(0.1, 0.25)
			_spawn_mote()


## A bit that starts outside and orbits inward (spring pull + drag), against the dots' spin.
func _spawn_mote() -> void:
	var center := position + CENTER
	var a := randf() * TAU
	var b := Bits.new(tint)
	b.add(center + Vector2.from_angle(a) * 30.0, Vector2.from_angle(a + PI / 2) * 90.0, 0.9)
	level.add_fx(b.attract(center, 12.0).damp(2.5))


func _draw() -> void:
	var c := tint
	c.a = 0.7
	for i in 4:
		var a := deg_to_rad(dot_angle + (i % 2) * 180.0 + (90.0 if i >= 2 else 0.0))
		draw_circle(CENTER + Vector2(cos(a), -sin(a)) * 5.0, 10.0 * dot_scales[i], c)


func start_splash() -> void:
	level.add_fx(Bits.burst(position + CENTER, tint, 16, 200, 0.5).damp(3.0))
	level.add_fx(Ring.new(position + CENTER, tint, 36, 0.4))
	var t := create_tween()
	t.tween_property(self, "splash", 3.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "splash", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
