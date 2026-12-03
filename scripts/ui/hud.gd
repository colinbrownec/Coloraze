class_name Hud
extends CanvasLayer
## In-level overlay: timer, collectable counter, held keys, help strip and pause screen.

var level: LevelScreen
var _still := 0.0
var _has_moved := false
var _shown_collected := 0
var _shown_keys := 0

@onready var _time: Label = $Root/Time
@onready var _time_back: ColorRect = $Root/TimeBack
@onready var _count: Label = $Root/Count
@onready var _count_icon: AnimSprite = $Root/CountIcon
@onready var _keys: HBoxContainer = $Root/Keys
@onready var _help: TextureRect = $Root/Help
@onready var _help_back: ColorRect = $Root/HelpBack
@onready var _pause: Control = $Root/Pause
@onready var _dev: Label = $Root/Dev


## Called by the level once its blocks are loaded (the counter only shows when there are gems).
func setup(p_level: LevelScreen) -> void:
	level = p_level
	var gems := level.collectables > 0
	_count.visible = gems
	_count_icon.visible = gems
	if gems:
		_time_back.position.y -= 30
	_dev.visible = level.is_test()
	refresh_keys()


func _process(delta: float) -> void:
	if level == null:
		return
	_time.text = Save.format_time(level.seconds)
	if _count.visible:
		_count.text = "%d / %d" % [level.collected, level.collectables]
		if level.collected > _shown_collected:
			_flourish(_count_icon.position, Color.WHITE, level.collected == level.collectables)
			_count_icon.scale = Vector2(1.6, 1.6)
			_count_icon.create_tween().tween_property(_count_icon, "scale", Vector2.ONE, 0.35) \
				.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_shown_collected = level.collected

	# Help strip: shown until the player first moves, and whenever the wheel sits idle.
	var ticks := delta * Wheel.TICK
	if not _has_moved:
		_has_moved = Input.is_action_pressed("left") or Input.is_action_pressed("right") \
			or Input.is_action_pressed("jump")
		_help.modulate.a = 1.0
	elif get_tree().paused:
		_help.modulate.a = 1.0
	elif level.wheel.moved:
		_still = 0.0
		_help.modulate.a = maxf(0.0, _help.modulate.a - 0.2 * ticks)
	else:
		_still += ticks
		if _still > 100.0:
			_help.modulate.a = minf(1.0, _help.modulate.a + 0.2 * ticks)
	_help_back.color.a = _help.modulate.a / 2.0


func refresh_keys() -> void:
	for c in _keys.get_children():
		c.queue_free()
	for id in level.keys:
		var k := TextureRect.new()
		k.texture = Block.tex("key")
		k.modulate = Palette.color(id)
		_keys.add_child(k)
	# A newly picked-up key flashes into the row (keys are 14px wide, 6px apart).
	if level.keys.size() > _shown_keys:
		var k: TextureRect = _keys.get_child(_keys.get_child_count() - 1)
		var c := k.modulate
		k.modulate = Color.WHITE
		k.create_tween().tween_property(k, "modulate", c, 0.4)
		_flourish(_keys.position + Vector2(7 + 20 * (level.keys.size() - 1), 17), k.modulate, false)
	_shown_keys = level.keys.size()


func _flourish(at: Vector2, color: Color, big: bool) -> void:
	add_child(Ring.new(at, color, 40 if big else 22, 0.5 if big else 0.3))
	if big:
		add_child(Bits.confetti(at, 20, 180, 0.8).damp(2.0))
	else:
		add_child(Bits.burst(at, color, 8, 100, 0.4).damp(3.0))


func set_paused(on: bool) -> void:
	_pause.visible = on
