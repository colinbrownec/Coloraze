extends Node
## The twelve Coloraze colors, indexed by the color id stored in level data.

const COLORS: Array[Color] = [
	Color("ff0019"), # 0 red
	Color("ff7b23"), # 1 orange
	Color("ffd200"), # 2 yellow
	Color("1ca836"), # 3 green
	Color("4460ff"), # 4 blue
	Color("d13dff"), # 5 purple
	Color("ffffff"), # 6 white — always usable
	Color("ad3d0d"), # 7 brown
	Color("ffff66"), # 8 pale yellow
	Color("7eff00"), # 9 lime
	Color("36a8de"), # 10 cyan
	Color("ff7597"), # 11 pink
]
const NAMES := ["red", "orange", "yellow", "green", "blue", "purple", "white", "brown",
	"pale yellow", "lime", "cyan", "pink"]
const WHITE := 6
const BACKGROUND := Color("202020")
const PANEL := Color("3c3c3c")


func color(id: int) -> Color:
	return COLORS[id] if id >= 0 and id < COLORS.size() else COLORS[WHITE]


## Normalizes out-of-range ids to white, like the original getColor().
func normalize(id: int) -> int:
	return id if id >= 0 and id < COLORS.size() else WHITE


## True when a block of `block_id` responds to a wheel of `wheel_id`.
func active(block_id: int, wheel_id: int) -> bool:
	return block_id == WHITE or block_id == wheel_id
