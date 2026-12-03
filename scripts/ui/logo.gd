class_name Logo
extends Node2D
## The title logo (tools/make_logo.gd), one sprite per letter so each can move on its own.
## `drop_in()` drops the letters from above one after another; each falls under gravity, bounces,
## squashes on a spring as it lands and kicks up dust in its color. Settled letters ripple gently.

const TEX := preload("res://assets/sprites/logo_fx.png")
const GRAVITY := 2400.0
## Squash spring stiffness (1/s²) and damping (1/s), as on the gel block.
const STIFF := 520.0
const DAMP := 10.0


class Letter extends RefCounted:
	var sprite: Sprite2D
	var color: Color
	var y := 0.0
	var vy := 0.0
	var squash := 0.0
	var squash_v := 0.0
	var wait := 0.0
	var falling := false


var letters: Array[Letter] = []
var _t := 0.0


func _init() -> void:
	var img := TEX.get_image()
	var h := img.get_height()
	for span in _spans(img):
		var l := Letter.new()
		var w: int = span.y - span.x
		l.sprite = Sprite2D.new()
		l.sprite.texture = TEX
		l.sprite.region_enabled = true
		l.sprite.region_rect = Rect2(span.x, 0, w, h)
		# Origin at the bottom center, so squashing keeps the letter on its baseline.
		l.sprite.offset = Vector2(-w / 2.0, -h)
		l.sprite.centered = false
		l.sprite.position = Vector2(span.x + w / 2.0, h)
		l.color = _color_of(img, span)
		add_child(l.sprite)
		letters.append(l)


## Column ranges [start, end) holding each letter (letters, with their shadows, never touch).
static func _spans(img: Image) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var start := -1
	for x in img.get_width() + 1:
		var used := false
		if x < img.get_width():
			for y in img.get_height():
				if img.get_pixel(x, y).a > 0.0:
					used = true
					break
		if used and start < 0:
			start = x
		elif not used and start >= 0:
			out.append(Vector2i(start, x))
			start = -1
	return out


## The letter's outline color: its topmost-leftmost opaque pixel.
static func _color_of(img: Image, span: Vector2i) -> Color:
	for y in img.get_height():
		for x in range(span.x, span.y):
			var c := img.get_pixel(x, y)
			if c.a == 1.0:
				return c
	return Color.WHITE


## Start every letter `height` px (in logo pixels) above its place and let them fall in turn.
func drop_in(height := 120.0, stagger := 0.07) -> void:
	for i in letters.size():
		var l := letters[i]
		l.y = -height - i * 6.0
		l.vy = 0.0
		l.wait = i * stagger
		l.falling = true
		l.sprite.position.y = TEX.get_height() + l.y


func _process(delta: float) -> void:
	_t += delta
	for i in letters.size():
		var l := letters[i]
		if l.falling:
			_fall(l, delta)
		elif l.squash == 0.0 and l.squash_v == 0.0:
			# Idle ripple, a logo pixel at most, travelling left to right.
			l.y = roundf(sin(_t * 2.2 - i * 0.7) * 1.0)
		_spring(l, delta)
		l.sprite.position.y = TEX.get_height() + roundf(l.y)
		var s := clampf(l.squash, -0.3, 0.3)
		l.sprite.scale = Vector2(1.0 + s * 0.5, 1.0 - s)


func _fall(l: Letter, delta: float) -> void:
	if l.wait > 0.0:
		l.wait -= delta
		return
	l.vy += GRAVITY * delta
	l.y += l.vy * delta
	if l.y < 0.0:
		return
	l.y = 0.0
	var impact := l.vy
	l.squash_v += clampf(impact / 120.0, 0.0, 7.0)
	if impact > 220.0:
		l.vy = -impact * 0.3
		_dust(l, impact)
	else:
		l.vy = 0.0
		l.falling = false


func _spring(l: Letter, delta: float) -> void:
	if l.squash == 0.0 and l.squash_v == 0.0:
		return
	l.squash_v += (-STIFF * l.squash - DAMP * l.squash_v) * delta
	l.squash += l.squash_v * delta
	if absf(l.squash) < 0.004 and absf(l.squash_v) < 0.05:
		l.squash = 0.0
		l.squash_v = 0.0


## Dust goes to the parent so it's drawn at screen scale rather than the logo's.
func _dust(l: Letter, impact: float) -> void:
	var foot := position + Vector2(l.sprite.position.x, TEX.get_height() - 3) * scale
	var b := Bits.burst(foot, l.color, int(4 + impact / 120.0), 60 + impact * 0.12, 0.5, Vector2.UP, PI)
	get_parent().add_child(b.fall(1.0, 400).damp(2.0))
