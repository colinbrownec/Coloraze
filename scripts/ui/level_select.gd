class_name LevelSelectScreen
extends Node2D
## Six pages of 15 levels, paged with arrows. Ported from worlds/LevelSelect.as.

const PAGE_W := 640
const SCENE := "res://scenes/level_select.tscn"

var page := 0
var _sliding := false

@onready var _pages: Node2D = $Clip/Pages
@onready var _info: Label = $Info
@onready var _times: Label = $Times


## `at`: open on the page holding this level.
static func create(at := 0) -> LevelSelectScreen:
	var s: LevelSelectScreen = load(SCENE).instantiate()
	s.page = at / Save.PAGE_SIZE
	return s


func _ready() -> void:
	Audio.music("main")
	var counts := Save.medal_counts()
	for tier in [2, 1, 0]:
		var n: String = ["Bronze", "Silver", "Gold"][tier]
		get_node("Medals/%sCount" % n).text = "%d  " % counts[tier]

	_pages.position.x = -page * PAGE_W
	for p in range(ceili(Save.level_count() / float(Save.PAGE_SIZE))):
		_build_page(p)

	$Prev.pressed.connect(_turn.bind(-1))
	$Next.pressed.connect(_turn.bind(1))
	$MyLevels.pressed.connect(func(): Game.goto(MyLevelsScreen.create()))
	$Back.pressed.connect(_back)


func _build_page(p: int) -> void:
	for j in 3:
		for i in 5:
			var n := p * Save.PAGE_SIZE + j * 5 + i
			if n >= Save.level_count():
				return
			var box := LevelBox.create(n)
			box.position = Vector2(40 + 114 * i + p * PAGE_W, 67 + 114 * j)
			box.pressed.connect(_play.bind(n))
			box.hovered.connect(_show_info)
			_pages.add_child(box)
	if not Save.page_unlocked(p):
		var req := Save.page_requirement(p)
		var lock: Control = load("res://scenes/ui/page_lock.tscn").instantiate()
		lock.position = Vector2(p * PAGE_W + 30, 57)
		lock.get_node("Row/Count").text = str(req[2])
		lock.get_node("Row/Medal").texture = UiKit.medal_texture(req[1])
		_pages.add_child(lock)


func _show_info(n: int) -> void:
	var lv: Dictionary = Save.levels[n]
	if Save.medals[n] == 0:
		_info.text = "%d. locked" % (n + 1)
		_times.text = ""
		return
	_info.text = "%d. %s%s" % [n + 1, lv.name, "  by " + lv.author if lv.has("author") else ""]
	var best: float = Save.best_times[n]
	_times.text = "gold %s   silver %s   bronze %s%s" % [
		Save.format_time(lv.times[0], false), Save.format_time(lv.times[1], false),
		Save.format_time(lv.times[2], false),
		"   best " + Save.format_time(best) if best >= 0 else ""]


func _turn(dir: int) -> void:
	var pages := ceili(Save.level_count() / float(Save.PAGE_SIZE))
	var next := clampi(page + dir, 0, pages - 1)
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


func _play(n: int) -> void:
	if _sliding:
		return
	Game.goto(LevelScreen.create(n, true))


func _back() -> void:
	Game.goto(MainMenuScreen.create())
