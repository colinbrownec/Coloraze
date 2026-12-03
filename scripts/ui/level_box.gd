class_name LevelBox
extends Button
## One level tile on the select screen: preview, number, current medal.

signal hovered(level: int)

var level: int
var locked: bool


const SCENE := "res://scenes/ui/level_box.tscn"


static func create(p_level: int) -> LevelBox:
	var b: LevelBox = load(SCENE).instantiate()
	b.level = p_level
	return b


func _ready() -> void:
	locked = Save.medals[level] == 0
	disabled = locked
	mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	var base := Color("4b191d") if locked else Color("1e3a23")
	var hover := Color("632127") if locked else Color("2a5130")
	for state in ["normal", "disabled"]:
		add_theme_stylebox_override(state, _flat(base))
	for state in ["hover", "pressed"]:
		add_theme_stylebox_override(state, _flat(hover))

	$Preview.show_level(Save.levels[level].preview)
	$Number.text = str(level + 1)
	var m: int = Save.medals[level]
	for tier in range(m - 1):
		var icon := UiKit.medal_icon(tier, 1)
		icon.position = Vector2(58 + tier * 12 + (2 - (m - 2)) * 12, 10)
		add_child(icon)
	if locked:
		modulate = Color(1, 1, 1, 0.6)
	mouse_entered.connect(func(): hovered.emit(level))
	UiKit.box_flair(self)


static func _flat(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	return sb
