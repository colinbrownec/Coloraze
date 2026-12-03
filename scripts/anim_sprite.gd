class_name AnimSprite
extends Sprite2D
## Sprite2D that plays FlashPunk-style frame sequences (e.g. [0,0,0,1,2] @ 15fps).

signal finished

var sequence: Array = [0]
var fps := 0.0
var looping := true
var playing := false
var index := 0
var _t := 0.0


static func make(tex: Texture2D, frame_w: int, tint := Color.WHITE) -> AnimSprite:
	var s := AnimSprite.new()
	s.texture = tex
	s.centered = false
	s.hframes = maxi(1, tex.get_width() / frame_w)
	s.modulate = tint
	return s


func play(seq: Array, rate: float, loop := true, start_index := 0) -> void:
	sequence = seq
	fps = rate
	looping = loop
	playing = rate > 0.0
	index = clampi(start_index, 0, seq.size() - 1)
	_t = 0.0
	frame = sequence[index]


## Start at a random point of the sequence, like the original `sprite.index = random`.
func play_random(seq: Array, rate: float) -> void:
	play(seq, rate, true, randi() % seq.size())


func stop() -> void:
	playing = false


func resume() -> void:
	playing = fps > 0.0


func _process(delta: float) -> void:
	if not playing:
		return
	_t += delta * fps
	while _t >= 1.0:
		_t -= 1.0
		index += 1
		if index >= sequence.size():
			if looping:
				index = 0
			else:
				index = sequence.size() - 1
				playing = false
				frame = sequence[index]
				finished.emit()
				return
		frame = sequence[index]
