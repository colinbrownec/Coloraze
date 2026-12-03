class_name LevelCodec
extends RefCounted
## Original Coloraze level string format: 4 chars per block —
## type (chr 65+n), color (chr 65+n), x and y in base-62 (0-9, A-Z, a-z).

const CELL := 40

enum { WHEEL, FINISH, BLOCK, COLOCK, TOGGLE, INVISIBLE, BROKEN, BOOST, PORTAL, KEY, LOCK,
	SPIKE, GEL, GRAV, SPAWN, PLATFORM, CHECKPOINT, COLLECTABLE,
	# Added in the Godot version (not understood by the original game):
	ICE, BUMPER, DASH, FLOAT, SWAP, FLIP }

const TYPE_NAMES := ["wheel", "finish", "block", "colock", "toggle", "invisible", "broken",
	"boost", "portal", "key", "lock", "spike", "gel", "grav", "spawn", "platform",
	"checkpoint", "collectable", "ice", "bumper", "dash", "float", "swap", "flip"]


## Returns an Array of Dictionaries {type, color, x, y} (grid coordinates).
static func decode(data: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(0, data.length() - 3, 4):
		out.append({
			"type": data.unicode_at(i) - 65,
			"color": data.unicode_at(i + 1) - 65,
			"x": _from_char(data.unicode_at(i + 2)),
			"y": _from_char(data.unicode_at(i + 3)),
		})
	return out


static func encode(blocks: Array) -> String:
	var s := ""
	for b in blocks:
		s += String.chr(65 + b.type) + String.chr(65 + b.color) + String.chr(_to_char(b.x)) + String.chr(_to_char(b.y))
	return s


## Same arithmetic as the original modifyFromChar/modifyToChar: 0-9, A-Z, a-z = 0..61.
## Kept arithmetic (not a lookup) because level 86 uses '{' = 62, past the editor's grid.
static func _from_char(c: int) -> int:
	if c >= 97:
		return c - 61
	if c >= 65:
		return c - 55
	return c - 48


static func _to_char(n: int) -> int:
	if n >= 36:
		return n + 61
	if n >= 10:
		return n + 55
	return n + 48
