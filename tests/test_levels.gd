extends SceneTree
## Headless sanity checks over the 90 original levels:
##   godot --headless --path . -s tests/test_levels.gd


func _init() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	var failures := 0
	for lv in levels:
		var problems: Array[String] = []
		var blocks := LevelCodec.decode(lv.data)
		if LevelCodec.encode(blocks) != lv.data:
			problems.append("encode(decode) mismatch")
		var counts := {}
		var portals := {}
		var cells := {}
		for b in blocks:
			counts[b.type] = counts.get(b.type, 0) + 1
			if b.type < 0 or b.type > 17 or b.x < 0 or b.y < 0:
				problems.append("bad block %s" % b)
			if b.type == LevelCodec.PORTAL:
				portals[b.color] = portals.get(b.color, 0) + 1
			var c := Vector2i(b.x, b.y)
			if cells.has(c):
				problems.append("overlapping blocks at %s" % c)
			cells[c] = true
		if counts.get(LevelCodec.WHEEL, 0) != 1:
			problems.append("%d wheels" % counts.get(LevelCodec.WHEEL, 0))
		if counts.get(LevelCodec.FINISH, 0) < 1:
			problems.append("no finish")
		for c in portals:
			if portals[c] > 2:
				problems.append("portal color %d has %d portals" % [c, portals[c]])
		if lv.times.size() != 3 or not (lv.times[0] <= lv.times[1] and lv.times[1] <= lv.times[2]):
			problems.append("bad medal times %s" % [lv.times])
		LevelCodec.decode(lv.preview)
		if not problems.is_empty():
			failures += 1
			print("level %d '%s': %s" % [lv.id, lv.name, ", ".join(problems)])
	print("%d levels checked, %d with problems" % [levels.size(), failures])
	quit(1 if failures else 0)
