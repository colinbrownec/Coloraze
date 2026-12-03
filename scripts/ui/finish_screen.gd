class_name FinishScreen
extends Node2D
## Results after finishing a level. Ported from worlds/FinishDisplay.as.

## Medal tier (0 bronze, 1 silver, 2 gold) -> palette color for its burst.
const MEDAL_COLORS := [1, 6, 2]

var level: int
var time: float
var medal := -1
var has_next := false
var custom: Dictionary


const SCENE := "res://scenes/finish_screen.tscn"


## `custom` is set for the player's own levels ({"name", "data", "mine"}): no medals, just times.
static func create(p_level: int, p_time: float, p_custom := {}) -> FinishScreen:
	var f: FinishScreen = load(SCENE).instantiate()
	f.level = p_level
	f.time = p_time
	f.custom = p_custom
	return f


func _ready() -> void:
	_slide_in($TitlePanel)
	_slide_in($TimePanel)
	$TimePanel/Label.text = "Time: " + Save.format_time(time)
	$Continue.pressed.connect(_next)
	$Retry.pressed.connect(_retry)
	$Edit.pressed.connect(_edit)
	$Back.pressed.connect(_back)
	if not custom.is_empty():
		_ready_custom()
		return
	var old_best: float = Save.best_times[level]
	medal = Save.record_finish(level, time)
	has_next = level + 1 < Save.level_count() and Save.medals[level + 1] > 0
	var lv: Dictionary = Save.levels[level]
	$LevelName.text = "%d. %s" % [level + 1, lv.name]

	if medal >= 0:
		$Medal.texture = UiKit.medal_texture(medal)
		_award($Medal, Palette.color(MEDAL_COLORS[medal]))
	if old_best < 0 or time < old_best:
		$NewBest.visible = true
		_throb($NewBest)
	_confetti()

	for tier in [2, 1, 0]:
		var row: Node = [$Bronze, $Silver, $Gold][tier]
		row.get_node("Time").text = "- " + Save.format_time(lv.times[2 - tier])

	var buttons: Array[Button] = [$Retry, $Back]
	if has_next:
		buttons.push_front($Continue)
	_stack(buttons, [80.0, 64.0])
	$Hint.text = "enter: continue   r: retry   esc: back"


func _ready_custom() -> void:
	var old_best := CustomLevels.record_time(custom.mine, time)
	for row in [$Gold, $Silver, $Bronze]:
		row.visible = false
	$LevelName.text = custom.name
	var best: Label = $Best
	best.visible = true
	if old_best < 0 or time < old_best:
		best.text = "new best!"
		best.add_theme_color_override("font_color", Palette.color(2))
		_throb(best)
	else:
		best.text = "best: " + Save.format_time(old_best)
	_confetti()
	_stack([$Retry, $Edit, $Back], [64.0, 64.0])
	$Hint.text = "r: retry   esc: back"
	$Hint.position.x = 400


## Show `buttons` in a column starting at y=200, with the given gaps after each.
func _stack(buttons: Array, gaps: Array) -> void:
	var y := 200.0
	for i in buttons.size():
		buttons[i].visible = true
		buttons[i].position.y = y
		if i < gaps.size():
			y += gaps[i]


## The medal drops in once the time panel has arrived, with a ring and a burst in its color.
func _award(icon: Control, color: Color) -> void:
	icon.visible = false
	var t := create_tween()
	t.tween_interval(0.55)
	t.tween_callback(func():
		icon.visible = true
		UiKit.pop(icon, 2.5, 0.5)
		var at := icon.position + icon.size / 2
		add_child(Ring.new(at, color, 48, 0.5))
		add_child(Bits.burst(at, color, 24, 220, 0.8).fall(1.0, 300).damp(2.0)))


func _throb(l: Label) -> void:
	l.pivot_offset = Vector2(0, l.size.y / 2)
	var t := l.create_tween().set_loops()
	t.tween_property(l, "scale", Vector2(1.15, 1.15), 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)


## Palette confetti fountains up from both bottom corners, in a few volleys.
func _confetti() -> void:
	var t := create_tween()
	for volley in 3:
		t.tween_interval(0.25)
		t.tween_callback(func():
			for side in [-1.0, 1.0]:
				var at := Vector2(320 - side * 330, 490)
				add_child(Bits.confetti(at, 18, 520, 2.2, Vector2(side * 0.35, -1), 0.5).fall(1.0, 420).damp(0.6)))


func _edit() -> void:
	EditorScreen.pending_open = custom.mine
	Game.goto(EditorScreen.new())


## Slide a panel in from the left, each a little after the one above it.
func _slide_in(p: ColorRect) -> void:
	p.create_tween().tween_property(p, "position:x", -10.0, 0.45).set_delay(p.position.y / 400.0) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("confirm") and has_next:
		Audio.play("click")
		_next()
	elif event.is_action_pressed("reset") and not event.is_action_pressed("confirm"):
		Audio.play("click")
		_retry()
	elif event.is_action_pressed("back"):
		Audio.play("click")
		_back()


func _next() -> void:
	Game.goto(LevelScreen.create(level + 1, true))


func _retry() -> void:
	Game.goto(LevelScreen.create(level, false, custom) if not custom.is_empty() else LevelScreen.create(level))


func _back() -> void:
	Game.goto(MyLevelsScreen.create(custom.mine) if not custom.is_empty() else LevelSelectScreen.create(level))
