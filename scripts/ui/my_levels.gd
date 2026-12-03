class_name MyLevelsScreen
extends Node2D
## The player's own levels (made in the editor), paged like the campaign select.
## Click a box to play; hover it for an "edit" button. Stands in for the original's
## online "Player Levels" page.

const PAGE_W := 640
const PER_PAGE := 15

const SCENE := "res://scenes/my_levels.tscn"
const BOX_SCENE := "res://scenes/ui/my_level_box.tscn"

var page := 0
var levels: Array
var _sliding := false

@onready var _pages: Node2D = $Clip/Pages
@onready var _info: Label = $Info


## `at_name`: open on the page holding this level.
static func create(at_name := "") -> MyLevelsScreen:
	var s: MyLevelsScreen = load(SCENE).instantiate()
	s.levels = CustomLevels.all()
	for i in s.levels.size():
		if s.levels[i].name == at_name:
			s.page = i / PER_PAGE
	return s


func _ready() -> void:
	Audio.music("main")
	_pages.position.x = -page * PAGE_W

	# Every saved level, then a "+ New Level" box.
	for i in levels.size() + 1:
		var p := i / PER_PAGE
		var at := Vector2(40 + 114 * (i % 5) + p * PAGE_W, 67 + 114 * ((i % PER_PAGE) / 5))
		var box: Control = _new_box() if i == levels.size() else _level_box(i)
		box.position = at
		_pages.add_child(box)

	var paged := _page_count() > 1
	$Prev.visible = paged
	$Next.visible = paged
	$Prev.pressed.connect(_turn.bind(-1))
	$Next.pressed.connect(_turn.bind(1))
	if levels.is_empty():
		_info.text = "No levels yet. Make one in the editor and save it, and it shows up here."
	$Back.pressed.connect(_back)


func _page_count() -> int:
	return ceili((levels.size() + 1) / float(PER_PAGE))


func _level_box(i: int) -> Control:
	var lv: Dictionary = levels[i]
	var playable: bool = LevelCodec.decode(lv.data).any(func(b): return b.type == LevelCodec.WHEEL)
	var box := _box_button(Color("1e2f3a") if playable else Color("3a2a1e"))
	box.get_node("Preview").show_level(lv.data)
	box.get_node("Name").text = lv.name
	box.get_node("NoWheel").visible = not playable
	var edit: Button = box.get_node("Edit")
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = edit.get_theme_stylebox(st).duplicate()
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		sb.bg_color = Color(Palette.BACKGROUND, 0.9 if st == "normal" else 1.0)
		edit.add_theme_stylebox_override(st, sb)
	edit.pressed.connect(_edit.bind(lv.name))

	var blocks: int = lv.data.length() / 4
	var best: float = lv.get("best", -1.0)
	box.mouse_entered.connect(func():
		edit.visible = true
		if playable and lv.has("about"):
			_info.text = lv.about + (("   best " + Save.format_time(best)) if best >= 0 else "")
		elif playable:
			_info.text = "%s   %d blocks%s" % [lv.name, blocks,
				("   best " + Save.format_time(best)) if best >= 0 else ""]
		else:
			_info.text = "%s has no wheel yet; edit it to place one." % lv.name)
	box.mouse_exited.connect(func():
		# Keep the edit button while the cursor is on it (it's a child of the box).
		if not Rect2(Vector2.ZERO, box.size).has_point(box.get_local_mouse_position()):
			edit.visible = false)
	box.pressed.connect(func():
		if _sliding:
			return
		if playable:
			Game.goto(LevelScreen.create(-1, true, {"name": lv.name, "data": lv.data, "mine": lv.name}))
		else:
			_edit(lv.name))
	return box


func _new_box() -> Control:
	var box := _box_button(Color(1, 1, 1, 0.06))
	for n in ["Preview", "Strip", "Name"]:
		box.get_node(n).queue_free()
	box.get_node("NewLevel").visible = true
	box.mouse_entered.connect(func(): _info.text = "Start a new level in the editor.")
	box.pressed.connect(func():
		EditorScreen.pending_new = true
		Game.goto(EditorScreen.new()))
	return box


## A level box (scenes/ui/my_level_box.tscn) with flat styles in `base`, lighter when hovered.
func _box_button(base: Color) -> Button:
	var b: Button = load(BOX_SCENE).instantiate()
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = base.lightened(0.15) if st != "normal" else base
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func(): Audio.play("click"))
	UiKit.box_flair(b)
	return b


func _edit(name: String) -> void:
	EditorScreen.pending_open = name
	Game.goto(EditorScreen.new())


func _turn(dir: int) -> void:
	var next := clampi(page + dir, 0, _page_count() - 1)
	if next == page or _sliding:
		return
	page = next
	_sliding = true
	var t := create_tween()
	t.tween_property(_pages, "position:x", -page * PAGE_W, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): _sliding = false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("left"):
		_turn(-1)
	elif event.is_action_pressed("right"):
		_turn(1)
	elif event.is_action_pressed("back"):
		Audio.play("click")
		_back()


func _back() -> void:
	Game.goto(LevelSelectScreen.create())
