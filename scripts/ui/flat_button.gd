class_name FlatButton
extends Button
## Flat translucent button with the pixel font (styled by ui/theme.tres). On hover the text takes
## a random palette color and a bar grows on the left edge, like a block lighting up when it
## matches; clicks burst in that color. Instance scenes/ui/flat_button.tscn, or UiKit.button().

const SCENE := "res://scenes/ui/flat_button.tscn"

@onready var accent: ColorRect = $Accent


static func create(p_text: String, font_size := 32, width := 0.0) -> FlatButton:
	var b: FlatButton = load(SCENE).instantiate()
	b.text = p_text
	b.add_theme_font_size_override("font_size", font_size)
	if width > 0:
		b.custom_minimum_size.x = width
	return b


func _ready() -> void:
	mouse_entered.connect(_on_hover)
	mouse_exited.connect(func():
		accent.create_tween().tween_property(accent, "size:x", 0.0, 0.15))
	pressed.connect(func():
		Audio.play("click")
		UiKit.click_burst(self, get_local_mouse_position(), accent.color))


func _on_hover() -> void:
	var c := UiKit.random_hover_color()
	add_theme_color_override("font_hover_color", c)
	accent.color = c
	accent.size = Vector2(0, size.y)
	accent.create_tween().tween_property(accent, "size:x", 4.0, 0.15) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not disabled:
		add_child(Bits.burst(Vector2(2, size.y / 2), c, 5, 70, 0.35, Vector2.LEFT, 2.0).damp(4.0))
