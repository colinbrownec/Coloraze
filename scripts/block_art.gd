class_name BlockArt
extends RefCounted
## Small (19px) block sprites from the original editor/previews, plus block names for UI.

## type -> [small sprite name, frame width, offset inside the 20px cell, frame index]
const SMALL := {
	0: ["wheel", 17, Vector2(1, 1), 0], 1: ["finish", 19, Vector2.ZERO, 0],
	2: ["block", 19, Vector2.ZERO, 0], 3: ["colock", 19, Vector2.ZERO, 0],
	4: ["toggle", 19, Vector2.ZERO, 0], 5: ["invisible", 19, Vector2.ZERO, 0],
	6: ["broken", 19, Vector2.ZERO, 0], 7: ["boost", 19, Vector2.ZERO, 0],
	8: ["block", 19, Vector2.ZERO, 0], 9: ["key", 7, Vector2(6, 1), 0],
	10: ["lock", 13, Vector2(3, 1), 0], 11: ["spike", 19, Vector2.ZERO, 0],
	12: ["gel", 19, Vector2.ZERO, 0], 13: ["gravblock", 19, Vector2.ZERO, 0],
	14: ["spawn", 19, Vector2.ZERO, 0], 15: ["platform", 19, Vector2(0, 4.5), 0],
	16: ["checkpoint", 19, Vector2.ZERO, 5], 17: ["collectable", 10, Vector2(4.5, 4.5), 0],
	18: ["ice", 19, Vector2.ZERO, 0], 19: ["bumper", 19, Vector2.ZERO, 0],
	20: ["dash", 19, Vector2.ZERO, 0], 21: ["float", 19, Vector2.ZERO, 0],
	22: ["swap", 19, Vector2.ZERO, 0], 23: ["flip", 19, Vector2.ZERO, 0],
}

const NAMES := ["Wheel", "Finish", "Block", "Colock", "Toggle", "Invisible", "Broken", "Boost",
	"Portal", "Key", "Lock", "Spike", "Gel", "Gravity", "Spawn", "Platform", "Checkpoint", "Collectable",
	"Ice", "Bumper", "Dash", "Float", "Swap", "Flip"]

const HINTS := [
	"where the player starts (one per level)",
	"exit; needs a matching color and every collectable",
	"plain solid block",
	"solid unless the wheel is exactly this color",
	"paints the wheel this color",
	"solid, only visible up close",
	"crumbles after the wheel lands on it",
	"launches higher jumps when colors match; solid from above only",
	"warps to the other portal of this color (max two per color)",
	"opens one lock of the same color",
	"solid until opened with a matching key",
	"deadly, whatever the color",
	"bouncy when colors match",
	"flips gravity when colors match",
	"becomes solid after a matching wheel passes through",
	"slides sideways while colors match",
	"save point; press C to return to it",
	"all of them must be collected before finishes open",
	"slippery when colors match: you keep sliding after letting go",
	"bounces the wheel away hard when colors match",
	"shoots the wheel forward at double speed when colors match",
	"lifts the wheel like an updraft when colors match",
	"trades colors with the wheel on touch",
	"switches between solid and ghost each time a matching wheel jumps",
]

static var _cache := {}


static func texture(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load("res://assets/sprites/%s.png" % name)
	return _cache[name]


## Draw a block's small sprite with its top-left at `at`, `scale` 1 = one 20px cell.
static func draw(ci: CanvasItem, type: int, color_id: int, at: Vector2, scale := 1.0, alpha := 1.0) -> void:
	if not SMALL.has(type):
		return
	var spec: Array = SMALL[type]
	var t := texture(spec[0])
	var src := Rect2(spec[3] * spec[1], 0, spec[1], t.get_height())
	var c := Palette.color(color_id)
	if type == LevelCodec.PORTAL:
		c.a = 0.9
	elif type == LevelCodec.INVISIBLE:
		c.a = 0.75
	c.a *= alpha
	ci.draw_texture_rect_region(t, Rect2(at + spec[2] * scale, src.size * scale), src, c)
	if type == LevelCodec.PORTAL:
		var dot := Palette.color(color_id)
		dot.a = 0.7 * alpha
		ci.draw_circle(at + Vector2(9.5, 9.5) * scale, 4.0 * scale, dot)
