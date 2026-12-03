class_name EditorCanvas
extends Node2D
## Draws the editor grid, every block, and the hover cursor with a ghost of the current tool.

const TILE := preload("res://assets/sprites/tile.png")

var editor: EditorScreen


func _init(p_editor: EditorScreen) -> void:
	editor = p_editor
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var g := EditorScreen.GRID
	var world := Rect2(0, 0, EditorScreen.SIZE * g, EditorScreen.SIZE * g)
	draw_rect(world.grow(g * 8), Color("161616"))
	draw_texture_rect(TILE, world, true)
	draw_rect(world, Color(1, 1, 1, 0.5), false, 2.0)

	var cam := editor.camera
	var view := Rect2(cam.position, Vector2(640, 480) / cam.zoom).grow(g)
	for c in editor.blocks:
		var at := Vector2(c) * g
		if view.has_point(at):
			var b: Vector2i = editor.blocks[c]
			BlockArt.draw(self, b.x, b.y, at)

	var h := editor.hover
	if editor.in_grid(h) and not editor.modal and not editor.palette.visible:
		var at := Vector2(h) * g
		var erase := Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_D) \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		if not erase:
			BlockArt.draw(self, editor.tool_type, editor.tool_color, at, 1.0, 0.5)
		draw_rect(Rect2(at, Vector2(g, g)), Palette.color(0) if erase else Color.WHITE, false, 1.0)
