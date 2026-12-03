class_name CollectPiece
extends Sprite2D
## One corner of a collected gem, flung outward and tumbling down under gravity.

const DIRS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

var vel: Vector2
var gravity: Vector2
var spin: float


func _init(pos: Vector2, color: Color, corner: int, gsign := 1.0) -> void:
	texture = load("res://assets/sprites/collectablePiece.png")
	scale = Vector2(2, 2)
	modulate = color
	rotation = -corner * PI / 2
	position = pos + DIRS[corner] * 5
	vel = DIRS[corner] * randf_range(50, 80) + Vector2(0, -gsign * 90)
	gravity = Vector2(0, gsign * 420)
	spin = randf_range(4, 9) * signf(DIRS[corner].x)


func _process(delta: float) -> void:
	vel += gravity * delta
	position += vel * delta
	rotation += spin * delta
	modulate.a -= 1.4 * delta
	if modulate.a <= 0.0:
		queue_free()
