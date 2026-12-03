class_name MainMenuScreen
extends Node2D
## Title screen (scenes/main_menu.tscn). Ported from worlds/Menu.as (web links removed).
## The layout lives in the scene; this fills in progress numbers and plays the entrance.

const SCENE := "res://scenes/main_menu.tscn"

@onready var _logo: Logo = $Logo
@onready var _buttons: Array[Button] = [$Play, $Make, $Quit]
@onready var _percent: Label = $Percent
## Medal rows by tier (0 bronze, 1 silver, 2 gold).
@onready var _medal_rows: Array[HBoxContainer] = [$Bronze, $Silver, $Gold]


static func create() -> MainMenuScreen:
	return load(SCENE).instantiate()


func _ready() -> void:
	Audio.music("main")
	_logo.drop_in()

	$Play.pressed.connect(_play)
	$Make.pressed.connect(_make)
	$Quit.pressed.connect(_quit)
	# Buttons slide in from the right, the lowest (shortest) first.
	for i in _buttons.size():
		var n := 3 - i
		_buttons[i].create_tween().tween_property(_buttons[i], "position:x", 320.0 - 70 * n, 1.0 + n * 0.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_percent.text = "%s%%" % str(Save.completion_percent())
	UiKit.pop(_percent, 0.3, 0.8)

	var counts := Save.medal_counts()
	for tier in [2, 1, 0]:
		var row := _medal_rows[tier]
		row.get_node("Count").text = "× %d" % counts[tier]
		row.create_tween().tween_property(row, "position:x", 35.0, 1.0 + 0.2 * (2 - tier)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm"):
		_play()


func _play() -> void:
	Game.goto(LevelSelectScreen.create(0))


func _make() -> void:
	Game.goto(EditorScreen.new())


func _quit() -> void:
	get_tree().quit()
