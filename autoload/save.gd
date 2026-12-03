extends Node
## Persistent progress. Medal values per level follow the original:
## 0 locked, 1 unlocked, 2 bronze, 3 silver, 4 gold.

const PATH := "user://save.cfg"
const PAGE_SIZE := 15
## [page, medal tier needed (0 bronze, 1 silver, 2 gold), count]
const PAGE_UNLOCKS := [[1, 0, 12], [2, 0, 24], [3, 1, 36], [4, 1, 48], [5, 2, 60]]

var levels: Array = []
var medals: Array[int] = []
var best_times: Array[float] = []
var mute := false
## Demo levels already copied into My Levels (see CustomLevels.seed_demos).
var demos_seen: Array = []


func _ready() -> void:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	levels = JSON.parse_string(f.get_as_text())
	_load()
	var fresh := CustomLevels.seed_demos(demos_seen)
	if not fresh.is_empty():
		demos_seen.append_array(fresh)
		save()


func level_count() -> int:
	return levels.size()


func _load() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	medals.assign(cfg.get_value("progress", "medals", []))
	best_times.assign(cfg.get_value("progress", "best_times", []))
	mute = cfg.get_value("settings", "mute", false)
	demos_seen = cfg.get_value("custom", "demos_seen", [])
	while medals.size() < level_count():
		medals.append(1 if medals.size() < PAGE_SIZE else 0)
	while best_times.size() < level_count():
		best_times.append(-1.0)
	_apply_unlocks()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "medals", medals)
	cfg.set_value("progress", "best_times", best_times)
	cfg.set_value("settings", "mute", mute)
	cfg.set_value("custom", "demos_seen", demos_seen)
	cfg.save(PATH)


## Medal tier earned for a time: -1 none, 0 bronze, 1 silver, 2 gold.
func medal_for(level: int, time: float) -> int:
	var times: Array = levels[level].times
	var m := -1
	for t in times:
		if time <= t:
			m += 1
	return m


func record_finish(level: int, time: float) -> int:
	var m := medal_for(level, time)
	medals[level] = maxi(medals[level], m + 2)
	if best_times[level] < 0 or time < best_times[level]:
		best_times[level] = time
	_apply_unlocks()
	save()
	return m


## [bronze, silver, gold] counts; a gold also counts as silver and bronze.
func medal_counts() -> Array[int]:
	var c: Array[int] = [0, 0, 0]
	for m in medals:
		for tier in range(3):
			if m >= tier + 2:
				c[tier] += 1
	return c


func page_requirement(page: int) -> Array:
	for u in PAGE_UNLOCKS:
		if u[0] == page:
			return u
	return []


func page_unlocked(page: int) -> bool:
	var req := page_requirement(page)
	return req.is_empty() or medal_counts()[req[1]] >= req[2]


func _apply_unlocks() -> void:
	for page in range(ceili(level_count() / float(PAGE_SIZE))):
		if page_unlocked(page):
			for i in range(page * PAGE_SIZE, mini((page + 1) * PAGE_SIZE, level_count())):
				medals[i] = maxi(medals[i], 1)


func completion_percent() -> float:
	var total := 0
	for m in medals:
		total += maxi(m - 1, 0)
	return floorf(total * 1000.0 / (medals.size() * 3)) / 10.0


static func format_time(t: float, hundredths := true) -> String:
	var s := "%d:%02d" % [int(t / 60.0), int(fmod(t, 60.0))]
	if hundredths:
		s += ".%02d" % int(fmod(t, 1.0) * 100.0)
	return s
