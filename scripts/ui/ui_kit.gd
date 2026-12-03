class_name UiKit
extends RefCounted
## Small shared UI helpers in the original's visual language.

const MEDALS: Array[Texture2D] = [
	preload("res://ui/medal_bronze.tres"),
	preload("res://ui/medal_silver.tres"),
	preload("res://ui/medal_gold.tres"),
]
const HOVER_COLORS := [0, 1, 2, 3, 4, 5, 9, 10, 11]


## tier: 0 bronze, 1 silver, 2 gold.
static func medal_texture(tier: int) -> Texture2D:
	return MEDALS[tier]


static func medal_icon(tier: int, scale := 2.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = medal_texture(tier)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = Vector2(8, 14) * scale
	r.size = r.custom_minimum_size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func random_hover_color() -> Color:
	return Palette.color(HOVER_COLORS.pick_random())


## Flat translucent button (scenes/ui/flat_button.tscn), for buttons built at runtime.
static func button(text: String, font_size := 32, width := 0.0) -> Button:
	return FlatButton.create(text, font_size, width)


## Level-box flair: on hover a palette border and bits shed off its edges; a burst on click.
static func box_flair(b: Button) -> void:
	var accent := [Color.WHITE]
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		accent[0] = random_hover_color()
		for st in ["hover", "pressed"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
			sb.border_color = accent[0]
			sb.set_border_width_all(2)
			b.add_theme_stylebox_override(st, sb)
		shed(b, accent[0], 8))
	b.pressed.connect(func(): click_burst(b, b.get_local_mouse_position(), accent[0]))


## Ring and bits where a control was clicked, in `color`.
static func click_burst(c: Control, at: Vector2, color: Color) -> void:
	c.add_child(Ring.new(at, color, 26, 0.3))
	c.add_child(Bits.burst(at, color, 10, 150, 0.4).damp(4.0))


## Bits shed outward off a control's edges (the flip block's look), in `color`.
static func shed(c: Control, color: Color, count := 10) -> void:
	var b := Bits.new(color)
	var s := c.size
	for i in count:
		var edge := randi() % 4
		var t := randf()
		var p: Vector2 = [Vector2(t * s.x, 0), Vector2(s.x, t * s.y), Vector2(t * s.x, s.y), Vector2(0, t * s.y)][edge]
		var out: Vector2 = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][edge]
		b.add(p, out * randf_range(30, 80), randf_range(0.25, 0.45))
	c.add_child(b.damp(3.0))


## Scale a control up from `from` to full size with a springy overshoot.
static func pop(c: Control, from := 0.6, time := 0.4) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2(from, from)
	c.create_tween().tween_property(c, "scale", Vector2.ONE, time) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
