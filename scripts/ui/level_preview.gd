class_name LevelPreview
extends Control
## 92x92 mini-map of a level's `preview` string, drawn with the original small sprites,
## centered on the wheel (from selectassets/LevelBox.as:createPreview).
## Used as a node in the level box scenes; call show_level() with the level code.

var blocks: Array[Dictionary]


func _init() -> void:
	custom_minimum_size = Vector2(92, 92)
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_level(preview: String) -> void:
	blocks = LevelCodec.decode(preview)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.BACKGROUND)
	var wheel := Vector2.ZERO
	for b in blocks:
		if b.type == LevelCodec.WHEEL:
			wheel = Vector2(b.x, b.y)
	for b in blocks:
		BlockArt.draw(self, b.type, b.color, (Vector2(b.x, b.y) - wheel) * 20 + Vector2(36, 36))
