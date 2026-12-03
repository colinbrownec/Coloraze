class_name Block
extends Node2D
## Base for every interactive level object. Node origin = top-left of its 40px grid cell.
## Each block type is a scene in scenes/blocks/ whose nodes are found by name:
##   Body (StaticBody2D/AnimatableBody2D) with a CollisionShape2D child named Shape,
##   Trigger (Area2D) with one or more CollisionShape2D children.
## Every direct Sprite2D child is tinted the block's color, keeping the alpha set in the scene.
## Plain solid blocks don't use this class (see LevelScreen._add_plain_block) to keep node counts low.

const CELL := 40
const LAYER_SOLID := 1
const LAYER_TRIGGER := 2

var level: LevelScreen
var kind := 0
var color_id := Palette.WHITE
var tint := Color.WHITE
var cell := Vector2i.ZERO
var body: CollisionObject2D
var body_shape: CollisionShape2D
var trigger: Area2D


## Instance `scene` as a block of the given kind, color and cell. Add it to the tree afterwards.
static func create(scene: PackedScene, p_level: LevelScreen, p_kind: int, p_color: int, p_cell: Vector2i) -> Block:
	var b: Block = scene.instantiate()
	b.level = p_level
	b.kind = p_kind
	b.color_id = Palette.normalize(p_color)
	b.tint = Palette.color(b.color_id)
	b.cell = p_cell
	b.position = Vector2(p_cell) * CELL
	return b


func _ready() -> void:
	body = get_node_or_null("Body")
	if body:
		body_shape = body.get_node("Shape")
		body.set_meta("block", self)
	trigger = get_node_or_null("Trigger")
	if trigger:
		trigger.set_meta("block", self)
	for c in get_children():
		if c is Sprite2D:
			c.modulate = Color(tint, c.modulate.a)
	_build()


## Override: start animations and set initial state. The nodes come from the block's scene.
func _build() -> void:
	pass


func is_active() -> bool:
	return Palette.active(color_id, level.wheel.color_id)


## The Block owning a collider/area, or null (plain walls have none).
static func of(obj: Object) -> Block:
	return obj.get_meta("block") if obj and obj.has_meta("block") else null


static func tex(name: String) -> Texture2D:
	return load("res://assets/sprites/large/%s.png" % name)


func set_solid(on: bool) -> void:
	if body_shape:
		body_shape.set_deferred("disabled", not on)


func is_solid() -> bool:
	return body_shape != null and not body_shape.disabled


## Does this block stop moving platforms? (original "collisionVector")
func blocks_platform() -> bool:
	return is_solid()


## World-space rectangle of the body or trigger, for overlap tests.
func world_rect() -> Rect2:
	var cs: CollisionShape2D = body_shape
	if cs == null and trigger:
		cs = trigger.get_child(0)
	var r := (cs.shape as RectangleShape2D).size
	return Rect2(cs.global_position - r / 2, r)


# --- wheel interaction hooks -------------------------------------------------

## Called on the first physics frame the wheel overlaps this block's trigger.
func wheel_enter(_wheel: Wheel) -> void:
	pass


## Called every physics frame while the wheel overlaps this block's trigger.
func wheel_touch(_wheel: Wheel) -> void:
	pass


## Called once when the wheel stops overlapping the trigger.
func wheel_leave(_wheel: Wheel) -> void:
	pass


## Called when the wheel lands on (or pushes against, for `side`) this block's body.
func wheel_bump(_wheel: Wheel, _normal: Vector2) -> void:
	pass


## Called on every block whenever the wheel jumps off the ground.
func wheel_jumped(_wheel: Wheel) -> void:
	pass


## Called whenever the wheel's color changes.
func wheel_color_changed(_color_id: int) -> void:
	pass


# --- checkpoints --------------------------------------------------------------

func get_state() -> Variant:
	return null


func set_state(_s: Variant) -> void:
	pass
