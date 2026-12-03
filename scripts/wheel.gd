class_name Wheel
extends CharacterBody2D
## The player. Ported from blocktypes/wheelassets/Wheel.as.
## The original ran per 45fps tick; constants here are converted to per-second units
## (velocity ×45, acceleration ×45², jerk ×45³) so the feel carries over at any frame rate.

const TICK := 45.0
const RADIUS := 17.0
const SCENE := "res://scenes/wheel.tscn"

@export var run_accel := 0.6 * TICK * TICK
@export var max_run := 5.0 * TICK
@export var max_fall := 11.0 * TICK
@export var jump_speed := 8.0 * TICK
@export var boost_speed := 12.0 * TICK
## Gravity grows while airborne (the original accumulated acceleration each tick).
@export var gravity_jerk := 0.05 * TICK * TICK * TICK
## Fraction of horizontal speed kept per tick with no input (original DRAG).
@export var release_drag := 0.1
@export var stop_speed := 2.0 * TICK
## How fast (px/s²) speed above max_run, from bumpers and dash pads, bleeds away.
@export var overspeed_decay := 7.0 * TICK

var level: LevelScreen
var color_id := Palette.WHITE
var gsign := 1.0
var accel_y := 0.0
var dead := false
var frozen := false
var hard_reset := false
var floor_block: Block = null
var moved := false
## Extra horizontal speed currently allowed above max_run (set by bumpers and dash pads).
var overspeed := 0.0

var _dir := 0
var _peak_y := 0.0
var _spoke_vel := 0.0
var _spoke_angle := 0.0
var _touching := {}
var _death_t := 0.0
var _float_frames := 0
var _launch: Variant = null
var _trail_t := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var flash: Sprite2D = $Flash
@onready var burst: Sprite2D = $Burst
@onready var _sensor: Area2D = $Sensor
var _touch_query: PhysicsShapeQueryParameters2D
var _flash_tween: Tween


static func create(p_level: LevelScreen, pos: Vector2, p_color: int) -> Wheel:
	var w: Wheel = load(SCENE).instantiate()
	w.level = p_level
	w.position = pos
	w.color_id = p_color
	return w


func _ready() -> void:
	# Locks are probed with a slightly larger circle (see _touch_locks).
	var touch_shape := CircleShape2D.new()
	touch_shape.radius = RADIUS + 3
	_touch_query = PhysicsShapeQueryParameters2D.new()
	_touch_query.shape = touch_shape
	_touch_query.collision_mask = 1
	burst.rotation = randf() * TAU
	_peak_y = position.y
	_dir = int(Input.is_action_pressed("right")) - int(Input.is_action_pressed("left"))
	sprite.modulate = Palette.color(color_id)


func _physics_process(delta: float) -> void:
	if dead:
		_animate_death(delta)
		return
	if frozen:
		return
	var ticks := delta * TICK
	up_direction = Vector2(0, -gsign)
	var on_floor := is_on_floor()
	if not on_floor:
		floor_block = null

	# Jump (holding jump re-jumps on landing, as in the original).
	if Input.is_action_pressed("jump") and on_floor and absf(velocity.y) < 7.0 * TICK:
		var speed := jump_speed
		if floor_block is BoostBlock and floor_block.is_active():
			speed = boost_speed
			Audio.play("boost")
		else:
			Audio.play("jump")
		velocity.y = -gsign * speed
		accel_y = 0.0
		on_floor = false
		level.wheel_jumped()
	# Releasing jump while rising cuts the jump short.
	if Input.is_action_just_released("jump") and gsign * velocity.y < 0.0:
		velocity.y /= 2.0

	_update_dir()
	var ice := on_floor and floor_block is IceBlock and floor_block.is_active()
	if _dir != 0:
		velocity.x += _dir * run_accel * delta * (IceBlock.GRIP if ice else 1.0)
		_spoke_vel += _dir * gsign * ticks
		if signf(_spoke_vel) != _dir * gsign:
			_spoke_vel += 1.5 * _dir * gsign * ticks
	elif ice:
		velocity.x *= pow(IceBlock.SLIDE, ticks)
		if absf(velocity.x) < 0.2 * TICK:
			velocity.x = 0.0
	elif overspeed <= 0.0:
		velocity.x *= pow(release_drag, ticks)
		if absf(velocity.x) < stop_speed:
			velocity.x = 0.0
	if _dir == 0:
		_spoke_vel *= pow(0.9, ticks)
		if absf(_spoke_vel) < 0.2:
			_spoke_vel = 0.0
	_spoke_vel = clampf(_spoke_vel, -12.0, 12.0)

	if Input.is_action_just_pressed("reset"):
		hard_reset = true
		die()
		return

	# Gravity with jerk: acceleration itself builds up while airborne.
	var prev_vy := velocity.y
	if _float_frames > 0:
		# Inside a float zone: drift toward a steady rise instead of falling.
		_float_frames -= 1
		accel_y = 0.0
		velocity.y = move_toward(velocity.y, -gsign * FloatBlock.RISE, FloatBlock.LIFT * delta)
		_peak_y = position.y
	else:
		accel_y += gravity_jerk * gsign * delta
		velocity.y += accel_y * delta
	if not on_floor and signf(prev_vy) != signf(velocity.y):
		_peak_y = position.y

	overspeed = move_toward(overspeed, 0.0, overspeed_decay * delta)
	var cap := max_run + overspeed
	velocity.x = clampf(velocity.x, -cap, cap)
	if gsign * velocity.y > max_fall:
		velocity.y = gsign * max_fall

	var before := velocity
	var old_pos := position
	move_and_slide()
	_resolve_collisions(before)
	moved = position.distance_squared_to(old_pos) > 0.01
	# Hitting a wall (or slowing down) uses up the extra speed.
	overspeed = minf(overspeed, maxf(absf(velocity.x) - max_run, 0.0))
	if overspeed > 0.0:
		_trail_t -= ticks
		if _trail_t <= 0.0:
			_trail_t = 2.0
			level.add_fx(Afterimage.new(sprite, position))

	_spoke_angle += _spoke_vel * ticks
	sprite.frame = posmod(int(_spoke_angle / 24.0), 6)

	_check_triggers()
	_touch_locks()

	if position.y - RADIUS > level.max_y + 240 or position.y - RADIUS < level.min_y - 240:
		die()


## Locks open on contact (with a 3px reach, like the original's diagonal probes).
func _touch_locks() -> void:
	if level.keys.is_empty():
		return
	_touch_query.transform = global_transform
	for hit in get_world_2d().direct_space_state.intersect_shape(_touch_query, 16):
		var b := Block.of(hit.collider)
		if b is LockBlock:
			b.try_unlock()


func _update_dir() -> void:
	var l := Input.is_action_pressed("left")
	var r := Input.is_action_pressed("right")
	if Input.is_action_just_pressed("left"):
		_dir = -1
	elif Input.is_action_just_pressed("right"):
		_dir = 1
	if _dir == -1 and not l:
		_dir = 1 if r else 0
	elif _dir == 1 and not r:
		_dir = -1 if l else 0
	elif _dir == 0:
		_dir = int(r) - int(l)


func _resolve_collisions(before: Vector2) -> void:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		var b := Block.of(col.get_collider())
		var floorish := n.dot(up_direction) > 0.5
		if floorish:
			floor_block = b
		if b is Block:
			b.wheel_bump(self, n)
		if b is GelBlock and b.is_active():
			_gel_bounce(b, n, before)

	if is_on_floor():
		accel_y = 0.0
		_peak_y = position.y
		if not (floor_block is GelBlock and floor_block.is_active()):
			velocity.y = 0.0
	elif is_on_ceiling():
		velocity.y = -before.y * 0.1
		accel_y = 0.0
		_peak_y = position.y
	if is_on_wall() and absf(before.x) > 1.2 * TICK and velocity.x == 0.0:
		Audio.play("hit", 0.2)
	if _launch != null:
		velocity = _launch
		accel_y = 0.0
		_peak_y = position.y
		overspeed = maxf(overspeed, absf(velocity.x) - max_run)
		_launch = null


## Bumpers: replace the wheel's velocity once this frame's collisions are resolved.
func launch(v: Vector2) -> void:
	_launch = v


## Dash pads: roll at `vx`, beyond the normal top speed, until the extra speed bleeds away.
func dash(vx: float) -> void:
	velocity.x = vx
	overspeed = maxf(overspeed, absf(vx) - max_run)


## Float zones call this every frame the wheel is inside them.
func float_in() -> void:
	_float_frames = 2


func _gel_bounce(gel: GelBlock, n: Vector2, before: Vector2) -> void:
	if absf(n.x) > 0.5:
		gel.hit(3 if n.x > 0 else 1, clampf(absf(before.x) / max_run, 0.0, 1.0))
		velocity.x = -before.x * 0.75
		if absf(velocity.x) < 2.3 * TICK:
			velocity.x = 0.0
	elif n.dot(up_direction) > 0.5:
		var v := TICK * 0.277 * pow(absf(position.y - _peak_y), 0.674)
		gel.hit(0 if n.y < 0 else 2, clampf(v / (9.0 * TICK), 0.0, 1.0) if v >= 1.5 * TICK else 0.0)
		velocity.y = -gsign * v if v >= 1.5 * TICK else 0.0
		accel_y = 0.0


func _check_triggers() -> void:
	var now := {}
	for area in _sensor.get_overlapping_areas():
		var b := Block.of(area)
		if b == null or now.has(b):
			continue
		now[b] = true
		if not _touching.has(b):
			b.wheel_enter(self)
		if dead or frozen:
			break
		b.wheel_touch(self)
		if dead or frozen:
			break
	for b in _touching:
		if not now.has(b) and is_instance_valid(b):
			b.wheel_leave(self)
	_touching = now


## Circle-vs-rect overlap in world space.
func overlaps_rect(r: Rect2) -> bool:
	var closest := position.clamp(r.position, r.end)
	return closest.distance_squared_to(position) < RADIUS * RADIUS


func set_color(id: int) -> void:
	color_id = id
	sprite.modulate = Palette.color(id)
	color_flash(Palette.color(id))


func color_flash(c: Color) -> void:
	flash.visible = true
	flash.modulate = c
	flash.scale = Vector2(30, 30)
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween().set_parallel()
	_flash_tween.tween_property(flash, "scale", Vector2.ZERO, 1.0) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(flash, "modulate:a", 0.2, 1.0) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.chain().tween_callback(flash.hide)


func flip_gravity() -> void:
	gsign = -gsign
	accel_y = 0.0


func die() -> void:
	if dead:
		return
	Audio.play("sizzle")
	dead = true
	_death_t = 0.0


func _animate_death(delta: float) -> void:
	var ticks := delta * TICK
	if sprite.visible:
		sprite.scale -= Vector2(0.1, 0.1) * ticks
		if sprite.scale.x <= 0.0:
			sprite.visible = false
			burst.visible = true
			burst.modulate = Palette.color(color_id)
			Audio.play("pop")
			level.add_fx(Bits.burst(position, Palette.color(color_id), 24, 220, 0.8).fall(gsign).damp(1.5))
	elif burst.modulate.a > 0.0:
		burst.modulate.a -= 0.1 * ticks
	else:
		_death_t += ticks
		if _death_t >= 20.0:
			set_physics_process(false)
			level.wheel_died(hard_reset)


func get_state() -> Dictionary:
	return {"color": color_id, "gsign": gsign}


## Revive at a checkpoint.
func respawn(pos: Vector2, state: Dictionary) -> void:
	position = pos
	velocity = Vector2.ZERO
	accel_y = 0.0
	overspeed = 0.0
	_float_frames = 0
	_launch = null
	gsign = state.gsign
	color_id = state.color
	dead = false
	hard_reset = false
	sprite.visible = true
	sprite.scale = Vector2.ONE
	sprite.modulate = Palette.color(color_id)
	burst.visible = false
	burst.modulate.a = 1.0
	_touching = {}
	_peak_y = position.y
	set_physics_process(true)
	color_flash(Palette.color(color_id))
