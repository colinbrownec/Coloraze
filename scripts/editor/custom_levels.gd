class_name CustomLevels
extends RefCounted
## The player's own levels, saved as JSON in user:// (the original used a Flash SharedObject).

## A static var (not const) so tests can redirect it.
static var path := "user://custom_levels.json"
const MAX_NAME := 40
## Sample levels for the newer blocks, copied into the player's levels once (tools/make_demo_levels.py).
const DEMO_PATH := "res://data/demo_levels.json"


static func all() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Array else []


static func names() -> PackedStringArray:
	var out := PackedStringArray()
	for lv in all():
		out.append(lv.name)
	return out


static func get_data(name: String) -> String:
	for lv in all():
		if lv.name == name:
			return lv.data
	return ""


static func exists(name: String) -> bool:
	return name in names()


static func get_entry(name: String) -> Dictionary:
	for lv in all():
		if lv.name == name:
			return lv
	return {}


static func store(name: String, data: String) -> void:
	var levels := all()
	var entry := {"name": name, "data": data, "modified": Time.get_datetime_string_from_system()}
	var i := names().find(name)
	if i >= 0:
		# A best time (or a demo's description) only fits the exact layout it was made for.
		if levels[i].data == data:
			for k in ["best", "about"]:
				if levels[i].has(k):
					entry[k] = levels[i][k]
		levels[i] = entry
	else:
		levels.append(entry)
	_write(levels)


## Records a finish; returns the previous best (-1 if none).
static func record_time(name: String, time: float) -> float:
	var levels := all()
	var i := names().find(name)
	if i < 0:
		return -1.0
	var old: float = levels[i].get("best", -1.0)
	if old < 0 or time < old:
		levels[i].best = time
		_write(levels)
	return old


## Adds each demo level not listed in `seen` (skipping names the player already uses).
## Returns the demo names newly seen, so the caller can remember them and a deleted demo stays deleted.
static func seed_demos(seen: Array) -> Array:
	var demos = JSON.parse_string(FileAccess.get_file_as_string(DEMO_PATH))
	if demos is not Array:
		return []
	var levels := all()
	var taken := names()
	var fresh := []
	for d in demos:
		if d.name in seen:
			continue
		fresh.append(d.name)
		if d.name not in taken:
			levels.append({"name": d.name, "data": d.data, "about": d.about,
				"modified": Time.get_datetime_string_from_system()})
	if levels.size() > taken.size():
		_write(levels)
	return fresh


static func remove(name: String) -> void:
	var levels := all()
	var i := names().find(name)
	if i >= 0:
		levels.remove_at(i)
		_write(levels)


static func _write(levels: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(levels, "\t"))


## Level codes are 4 chars per block; returns an error message, or "" when valid.
static func validate_code(code: String) -> String:
	if code.is_empty():
		return "That code is empty."
	if code.length() % 4 != 0:
		return "That code is incomplete (length must be a multiple of 4)."
	for b in LevelCodec.decode(code):
		if b.type < 0 or b.type >= BlockArt.NAMES.size() or b.color < 0 or b.color > 11 \
				or b.x < 0 or b.y < 0 or b.x > 62 or b.y > 62:
			return "That code has an invalid block in it."
	return ""
