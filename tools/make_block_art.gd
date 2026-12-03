extends SceneTree
## Generates the sprites for the blocks added after the original game (ice, bumper, dash, float,
## swap, flip) in the original style: white pixel art on a 19px grid, tinted at runtime.
## Writes assets/sprites/<name>.png (19px frames) and assets/sprites/large/<name>.png (2x).
##   godot --headless --path . -s tools/make_block_art.gd
## Then run `godot --headless --path . --import` once so Godot imports the new PNGs.

const N := 19
const ON := Color(1, 1, 1, 1)
const DIM := Color(1, 1, 1, 0.5)


func _init() -> void:
	_save("ice", [_ice(-1), _ice(0), _ice(1), _ice(2), _ice(3), _ice(4)])
	_save("bumper", [_bumper(0), _bumper(1), _bumper(2)])
	_save("dash", [_dash(0), _dash(1), _dash(2), _dash(3)])
	_save("float", [_float(0), _float(1), _float(2), _float(3), _float(4), _float(5)])
	_save("swap", [_swap()])
	_save("flip", [_flip(true), _flip(false)])
	print("block art written")
	quit()


func _frame() -> Image:
	return Image.create_empty(N, N, false, Image.FORMAT_RGBA8)


func _save(name: String, frames: Array) -> void:
	var strip := Image.create_empty(N * frames.size(), N, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		strip.blit_rect(frames[i], Rect2i(0, 0, N, N), Vector2i(i * N, 0))
	strip.save_png("res://assets/sprites/%s.png" % name)
	var big := strip.duplicate()
	big.resize(strip.get_width() * 2, N * 2, Image.INTERPOLATE_NEAREST)
	big.save_png("res://assets/sprites/large/%s.png" % name)


func _px(img: Image, x: int, y: int, c := ON) -> void:
	if x >= 0 and y >= 0 and x < N and y < N:
		img.set_pixel(x, y, c)


## The standard block outline: a square with its corner pixels knocked out.
func _outline(img: Image, dotted := false) -> void:
	for i in range(1, N - 1):
		if dotted and i % 2 == 0:
			continue
		_px(img, i, 0)
		_px(img, i, N - 1)
		_px(img, 0, i)
		_px(img, N - 1, i)


func _line(img: Image, a: Vector2i, b: Vector2i, c := ON) -> void:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for s in steps + 1:
		var p := Vector2(a).lerp(Vector2(b), s / float(maxi(steps, 1)))
		_px(img, roundi(p.x), roundi(p.y), c)


func _ring(img: Image, center: Vector2, r: float, c := ON) -> void:
	for y in N:
		for x in N:
			var d := Vector2(x, y).distance_to(center)
			if absf(d - r) < 0.5:
				_px(img, x, y, c)


func _disc(img: Image, center: Vector2, r: float, c := ON) -> void:
	for y in N:
		for x in N:
			if Vector2(x, y).distance_to(center) <= r:
				_px(img, x, y, c)


## Ice: a pane of glass — a slick line under the top edge and diagonal highlights in opposite
## corners. Frames 1-5 sweep a thin glint across it (frame 0 is the resting look).
func _ice(glint: int) -> Image:
	var img := _frame()
	_outline(img)
	for x in range(2, N - 2):
		_px(img, x, 2, DIM)
	_line(img, Vector2i(3, 9), Vector2i(8, 4))
	_line(img, Vector2i(3, 12), Vector2i(11, 4), DIM)
	_line(img, Vector2i(10, 15), Vector2i(15, 10))
	_line(img, Vector2i(13, 15), Vector2i(15, 13), DIM)
	if glint >= 0:
		# One bright diagonal, kept inside the outline, moving from the top-left corner out.
		var k := glint * 7 - 12
		for s in range(0, N):
			var x := k + s
			var y := N - 1 - s
			if x > 0 and x < N - 1 and y > 0 and y < N - 1:
				_px(img, x, y)
	return img


## Bumper: a ring around a hub. Frame 1 and 2 are the squash after a hit.
func _bumper(f: int) -> Image:
	var img := _frame()
	var c := Vector2(9, 9)
	_ring(img, c, [8.6, 8.0, 8.6][f])
	_ring(img, c, [5.0, 6.2, 5.6][f], DIM)
	_disc(img, c, [2.3, 4.0, 3.2][f])
	return img


## Dash: speed rails — dashed lines streaming across, the outer two one way and the middle one
## the other, since the pad launches whichever way the wheel rolls. 4-frame scroll loop.
func _dash(f: int) -> Image:
	var img := _frame()
	_outline(img)
	for row in [[4, 1, ON], [9, -1, DIM], [14, 1, ON]]:
		var y: int = row[0]
		var dir: int = row[1]
		# Dashes 3 long with 1-pixel gaps on rows 4 and 14, 6 long with 2-pixel gaps in the middle.
		var period := 4 if y != 9 else 8
		var length := 3 if y != 9 else 6
		for x in range(2, N - 2):
			if posmod(x - dir * f * (period / 4), period) < length:
				_px(img, x, y, row[2])
	return img


## Float: a dotted zone with bubbles rising through it (6-frame loop).
func _float(f: int) -> Image:
	var img := _frame()
	_outline(img, true)
	var bubbles := [[Vector2(5, 14), 1.6], [Vector2(13, 8), 1.2], [Vector2(9, 3), 0.8], [Vector2(12, 17), 0.7]]
	for b in bubbles:
		var p: Vector2 = b[0]
		p.y = fposmod(p.y - f * 3.0, 18.0) + 0.5
		if b[1] < 1.0:
			_px(img, roundi(p.x), roundi(p.y), DIM)
		else:
			_ring(img, p, b[1], DIM)
	return img


## Swap: two arrows chasing each other.
func _swap() -> Image:
	var img := _frame()
	_outline(img)
	_line(img, Vector2i(4, 6), Vector2i(13, 6))
	_line(img, Vector2i(11, 4), Vector2i(13, 6))
	_line(img, Vector2i(11, 8), Vector2i(13, 6))
	_line(img, Vector2i(5, 12), Vector2i(14, 12))
	_line(img, Vector2i(7, 10), Vector2i(5, 12))
	_line(img, Vector2i(7, 14), Vector2i(5, 12))
	return img


## Flip: solid (frame 0) or ghosted (frame 1), with an up-chevron for "jump".
func _flip(solid: bool) -> Image:
	var img := _frame()
	_outline(img, not solid)
	var c := ON if solid else DIM
	for i in 5:
		if solid or i % 2 == 0:
			_px(img, 9 - i, 7 + i, c)
			_px(img, 9 + i, 7 + i, c)
	if solid:
		for x in range(3, 16):
			_px(img, x, 3, DIM)
	return img
