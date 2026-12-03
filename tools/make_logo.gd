extends SceneTree
## Generates assets/sprites/logo_fx.png from the original colored logo (logo.png, frame 1) in the
## style of the block sprites: each letter outlined 2px with a faint fill, over a dark drop shadow
## one logo-pixel (3px) down and right.
##   godot --headless --path . -s tools/make_logo.gd
## Then run `godot --headless --path . --import` once so Godot imports the new PNG.

const SRC := "res://assets/sprites/logo.png"
const OUT := "res://assets/sprites/logo_fx.png"
## The original is drawn on a 3px grid; strokes are 6px, so 2px outlines leave a 2px core.
const SHADOW := 3
const EDGE := 2
const FILL_ALPHA := 0.3
const SHADOW_DARKEN := 0.7


func _init() -> void:
	var src: Image = load(SRC).get_image()
	src.convert(Image.FORMAT_RGBA8)
	var h := src.get_height() / 2
	var w := src.get_width()
	var letters := src.get_region(Rect2i(0, h, w, h))
	var out := Image.create_empty(w + SHADOW, h + SHADOW, false, Image.FORMAT_RGBA8)

	for y in h:
		for x in w:
			var c := letters.get_pixel(x, y)
			if c.a > 0.0:
				out.set_pixel(x + SHADOW, y + SHADOW, c.darkened(SHADOW_DARKEN))
	for y in h:
		for x in w:
			var c := letters.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if _is_edge(letters, x, y):
				out.set_pixel(x, y, c)
			else:
				out.set_pixel(x, y, out.get_pixel(x, y).blend(Color(c, FILL_ALPHA)))
	out.save_png(OUT)
	print("logo written: ", out.get_size())
	quit()


## Within EDGE px (square neighbourhood) of the outside of the letter.
func _is_edge(img: Image, x: int, y: int) -> bool:
	for dy in range(-EDGE, EDGE + 1):
		for dx in range(-EDGE, EDGE + 1):
			var nx := x + dx
			var ny := y + dy
			if nx < 0 or ny < 0 or nx >= img.get_width() or ny >= img.get_height():
				return true
			if img.get_pixel(nx, ny).a == 0.0:
				return true
	return false
