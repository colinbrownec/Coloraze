extends Node
## Sound effects and looping music. Volumes mirror the original Sounds.as.

const SFX := {
	"jump": 0.8, "portal": 0.4, "hit": 0.3, "boost": 1.0, "crumble": 0.6, "keys": 0.9,
	"change": 0.6, "unlock": 0.8, "finish": 0.6, "sizzle": 0.6, "pop": 0.5, "click": 1.0,
}
const MUSIC := {"level0": 0.1, "level1": 0.1, "editor": 0.3, "main": 0.2}

var _streams := {}
var _players := {}
var _music: AudioStreamPlayer
var _music_name := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SFX:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.mp3" % n)
		p.volume_db = linear_to_db(SFX[n])
		add_child(p)
		_players[n] = p
	for n in MUSIC:
		var s: AudioStreamMP3 = load("res://assets/audio/%s.mp3" % n).duplicate()
		s.loop = true
		_streams[n] = s
	_music = AudioStreamPlayer.new()
	add_child(_music)


func play(n: String, volume := -1.0) -> void:
	if Save.mute:
		return
	var p: AudioStreamPlayer = _players[n]
	if n == "jump":
		_players.hit.stop()
	if n == "hit" and _players.jump.playing:
		return
	if n == "crumble" and p.playing:
		return
	if volume >= 0.0:
		p.volume_db = linear_to_db(volume)
	p.play()


func music(n: String) -> void:
	if n == _music_name and _music.playing:
		return
	_music_name = n
	_music.stream = _streams[n]
	_music.volume_db = linear_to_db(MUSIC[n])
	if not Save.mute:
		_music.play()


func level_music() -> void:
	music("level%d" % randi_range(0, 1))


func toggle_mute() -> void:
	Save.mute = not Save.mute
	Save.save()
	if Save.mute:
		_music.stop()
		for p in _players.values():
			p.stop()
	elif _music_name != "":
		_music.play()
