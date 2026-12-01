class_name SaveManager
extends RefCounted

# SHIFTWORLDS — save system. (Game Off 2026, theme: SHIFT)
# Save file: user://shiftworlds.save.v1 (JSON, one object).
#
# Be kind to a damaged save: `load_save()` validates and coerces every
# field to its expected type, drops unknown keys, and rewrites the file
# when it repairs anything. A file full of garbage bytes degrades to
# defaults instead of crashing boot.
#
# M2: per-level bests + Lantern Ranks + missions live alongside the M1
# shape. An M1 save (legacy "best" only, no "bests") migrates on load:
# bests["level_1"] is seeded from the legacy best, and the legacy key
# is kept as a mirror of bests["level_1"].
#
# BUILD-BOX FIX (parent, 2026-11-11): as returned, load_save() read the
# file as JSON text while save_game() wrote it with ConfigFile (INI),
# so a written save would never parse back. save_game() now writes the
# same JSON load_save() reads. default_save() is static because the
# static _fill_defaults() calls it.

const SAVE_PATH: String = "user://shiftworlds.save.v1"
const SAVE_VERSION: int = 1
const LAST_LEVEL: int = 15

const _KNOWN_LEVELS: Array[String] = ["level_1", "level_2", "level_3", "level_4", "level_5", "level_6", "level_7", "level_8", "level_9", "level_10", "level_11", "level_12", "level_13", "level_14", "level_15"]
const _KNOWN_TOP_KEYS: Array[String] = [
	"version",
	"unlocked_level",
	"shards_collected",
	"settings",
	"best",
	"bests",
	"ranks",
	"missions",
	"mission_progress",
]
const _KNOWN_SETTING_KEYS: Array[String] = ["muted", "tutorial_seen"]
const _KNOWN_BEST_KEYS: Array[String] = ["time", "shards", "deaths"]
const _KNOWN_RANK_VALUES: Array[String] = ["", "bronze", "silver", "gold", "platinum"]
const _RANK_ORDER: Dictionary = {"": 0, "bronze": 1, "silver": 2, "gold": 3, "platinum": 4}

# ---------------------------------------------------------------- public API

func load_save() -> Dictionary:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return default_save()

	var text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		# Garbage bytes, an empty file, or a top-level value that is not
		# an object: boot must never crash, so fall back to defaults and
		# rewrite the file so the damage does not linger.
		var fresh: Dictionary = default_save()
		save_game(fresh)
		return fresh

	var raw: Dictionary = parsed
	var clean: Dictionary = _ensure_shape(raw)
	var repaired: bool = not _shapes_equal(clean, raw)
	if repaired:
		save_game(clean)
	return clean

func save_game(data: Dictionary) -> void:
	var clean: Dictionary = _ensure_shape(data)
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: could not open save file for writing")
		return
	file.store_string(JSON.stringify(clean))
	file.close()

static func default_save() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"unlocked_level": 1,
		"shards_collected": [],
		"settings": {"muted": false, "tutorial_seen": false},
		"best": {"time": 0.0, "shards": 0, "deaths": 0},
		"bests": {
			"level_1": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_2": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_3": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_4": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_5": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_6": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_7": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_8": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_9": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_10": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_11": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_12": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_13": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_14": {"time": 0.0, "shards": 0, "deaths": 0},
			"level_15": {"time": 0.0, "shards": 0, "deaths": 0},
		},
		"ranks": {"level_1": "", "level_2": "", "level_3": "", "level_4": "", "level_5": "", "level_6": "", "level_7": "", "level_8": "", "level_9": "", "level_10": "", "level_11": "", "level_12": "", "level_13": "", "level_14": "", "level_15": ""},
		"missions": {"shadow_collector": false, "clean_run_2": false, "beat_par_1": false, "void_walker": false, "deathless_gate": false, "gold_rush": false},
		"mission_progress": {"shadow_collector": 0, "clean_run_2": 0, "beat_par_1": 0, "void_walker": 0, "deathless_gate": 0, "gold_rush": 0},
	}

func get_best() -> Dictionary:
	var data: Dictionary = load_save()
	var best: Variant = data.get("best")
	if best is Dictionary:
		return (best as Dictionary).duplicate()
	return {"time": 0.0, "shards": 0, "deaths": 0}

func set_best(time: float, shards: int, deaths: int) -> void:
	var data: Dictionary = load_save()
	data["best"] = {"time": time, "shards": shards, "deaths": deaths}
	save_game(data)

func get_best_for(level_id: String) -> Dictionary:
	if not _KNOWN_LEVELS.has(level_id):
		return {"time": 0.0, "shards": 0, "deaths": 0}
	var data: Dictionary = load_save()
	var bests: Variant = data.get("bests")
	if bests is Dictionary:
		var entry: Variant = (bests as Dictionary).get(level_id)
		if entry is Dictionary:
			return (entry as Dictionary).duplicate()
	return {"time": 0.0, "shards": 0, "deaths": 0}

func set_best_for(level_id: String, time: float, shards: int, deaths: int) -> void:
	if not _KNOWN_LEVELS.has(level_id):
		return
	var data: Dictionary = load_save()
	var bests: Dictionary = data.get("bests", {})
	var current: Dictionary = (bests.get(level_id, {}) as Dictionary).duplicate()
	var current_time: float = _sanitize_float(current.get("time", 0.0), 0.0)
	if current_time > 0.0 and time >= current_time:
		return
	bests[level_id] = {"time": time, "shards": shards, "deaths": deaths}
	data["bests"] = bests
	# Keep the legacy "best" key in sync when Level 1's best changes.
	if level_id == "level_1":
		data["best"] = bests["level_1"]
	save_game(data)

func get_rank(level_id: String) -> String:
	if not _KNOWN_LEVELS.has(level_id):
		return ""
	var data: Dictionary = load_save()
	var ranks: Variant = data.get("ranks")
	if ranks is Dictionary:
		var value: Variant = (ranks as Dictionary).get(level_id, "")
		if value is String:
			return str(value)
	return ""

func set_rank(level_id: String, rank: String) -> void:
	if not _KNOWN_LEVELS.has(level_id):
		return
	if not _KNOWN_RANK_VALUES.has(rank):
		return
	var data: Dictionary = load_save()
	var ranks: Dictionary = data.get("ranks", {})
	var current: String = str(ranks.get(level_id, ""))
	if int(_RANK_ORDER.get(rank, 0)) <= int(_RANK_ORDER.get(current, 0)):
		return
	ranks[level_id] = rank
	data["ranks"] = ranks
	save_game(data)

func get_missions() -> Dictionary:
	var data: Dictionary = load_save()
	var missions: Variant = data.get("missions")
	if missions is Dictionary:
		return (missions as Dictionary).duplicate()
	return {"shadow_collector": false, "clean_run_2": false, "beat_par_1": false, "void_walker": false, "deathless_gate": false, "gold_rush": false}

func set_mission_done(mission_id: String) -> void:
	var data: Dictionary = load_save()
	var missions: Dictionary = data.get("missions", {})
	missions[mission_id] = true
	data["missions"] = missions
	save_game(data)

func record_shard(shard_id: String) -> void:
	var data: Dictionary = load_save()
	var collected: Array = data.get("shards_collected", [])
	if not collected.has(shard_id):
		collected.append(shard_id)
		data["shards_collected"] = collected
		save_game(data)

func get_shards_collected() -> Array:
	var data: Dictionary = load_save()
	var collected: Variant = data.get("shards_collected", [])
	if collected is Array:
		return (collected as Array).duplicate()
	return []

func get_unlocked_level() -> int:
	var data: Dictionary = load_save()
	return clampi(_sanitize_int(data.get("unlocked_level", 1), 1), 1, LAST_LEVEL)

func set_unlocked_level(n: int) -> void:
	var data: Dictionary = load_save()
	data["unlocked_level"] = clampi(n, 1, LAST_LEVEL)
	save_game(data)

func get_settings() -> Dictionary:
	var data: Dictionary = load_save()
	var settings: Variant = data.get("settings")
	if settings is Dictionary:
		return (settings as Dictionary).duplicate()
	return {"muted": false, "tutorial_seen": false}

func save_settings(settings: Dictionary) -> void:
	var data: Dictionary = load_save()
	data["settings"] = settings.duplicate()
	save_game(data)

# ------------------------------------------------------------- shape sanitizer

# Takes any raw dictionary (from disk, from a caller, from anywhere) and
# returns a dictionary that always has the full, current save shape:
# known keys only, every value coerced to its expected type, and any
# missing key filled from the default — without ever touching the
# caller's original dictionary.
static func _ensure_shape(data: Dictionary) -> Dictionary:
	var a: Dictionary = data.duplicate(true)
	var changed: bool = false

	# Top-level keys: drop anything the game does not know about.
	for key: String in a.keys():
		if not _KNOWN_TOP_KEYS.has(key):
			a.erase(key)
			changed = true

	# "version": must be a number; anything else is repaired to 1.
	var version_value: Variant = a.get("version", SAVE_VERSION)
	a["version"] = _sanitize_int(version_value, SAVE_VERSION)

	# "settings": muted + tutorial_seen, both booleans.
	var settings: Variant = a.get("settings")
	if not (settings is Dictionary):
		settings = {}
		changed = true
	var settings_dict: Dictionary = settings
	for key: String in settings_dict.keys():
		if not _KNOWN_SETTING_KEYS.has(key):
			settings_dict.erase(key)
			changed = true
	var muted_value: Variant = settings_dict.get("muted", false)
	settings_dict["muted"] = _sanitize_bool(muted_value, false)
	var tutorial_value: Variant = settings_dict.get("tutorial_seen", false)
	settings_dict["tutorial_seen"] = _sanitize_bool(tutorial_value, false)
	a["settings"] = settings_dict

	# "bests": per-level bests. Migrate from the legacy "best" key when a
	# v1 save written by M1 has no "bests" yet.
	var bests: Variant = a.get("bests")
	if not (bests is Dictionary):
		bests = {}
		changed = true
	var bests_dict: Dictionary = bests
	if bests_dict.is_empty():
		var legacy: Variant = a.get("best")
		if legacy is Dictionary:
			var legacy_time: float = _sanitize_float((legacy as Dictionary).get("time", 0.0), 0.0)
			if legacy_time > 0.0:
				bests_dict["level_1"] = {
					"time": legacy_time,
					"shards": _sanitize_int((legacy as Dictionary).get("shards", 0), 0),
					"deaths": _sanitize_int((legacy as Dictionary).get("deaths", 0), 0),
				}
				changed = true
	for key: String in bests_dict.keys():
		if not _KNOWN_LEVELS.has(key):
			bests_dict.erase(key)
			changed = true
	for level_id: String in _KNOWN_LEVELS:
		var entry: Variant = bests_dict.get(level_id)
		if not (entry is Dictionary):
			entry = {}
			changed = true
		var entry_dict: Dictionary = entry
		for key: String in entry_dict.keys():
			if not _KNOWN_BEST_KEYS.has(key):
				entry_dict.erase(key)
				changed = true
		var entry_time: Variant = entry_dict.get("time", 0.0)
		entry_dict["time"] = _sanitize_float(entry_time, 0.0)
		var entry_shards: Variant = entry_dict.get("shards", 0)
		# Shard totals: 9 on L1-L14, 11 on the L15 finale — clamp to the
		# largest legal total so an 11-shard best survives a reload.
		entry_dict["shards"] = clampi(_sanitize_int(entry_shards, 0), 0, 11)
		var entry_deaths: Variant = entry_dict.get("deaths", 0)
		entry_dict["deaths"] = maxi(_sanitize_int(entry_deaths, 0), 0)
		bests_dict[level_id] = entry_dict
	a["bests"] = bests_dict

	# "ranks": per-level Lantern Rank strings.
	var ranks: Variant = a.get("ranks")
	if not (ranks is Dictionary):
		ranks = {}
		changed = true
	var ranks_dict: Dictionary = ranks
	for key: String in ranks_dict.keys():
		if not _KNOWN_LEVELS.has(key):
			ranks_dict.erase(key)
			changed = true
	for level_id: String in _KNOWN_LEVELS:
		var rank_value: Variant = ranks_dict.get(level_id, "")
		if not ranks_dict.has(level_id):
			ranks_dict[level_id] = ""
			changed = true
		elif not (rank_value is String) or not _KNOWN_RANK_VALUES.has(str(rank_value)):
			ranks_dict[level_id] = ""
			changed = true
	a["ranks"] = ranks_dict

	# "best": the legacy Level 1 best (kept as a mirror of bests["level_1"]).
	var best: Variant = a.get("best")
	if not (best is Dictionary):
		best = {}
		changed = true
	var best_dict: Dictionary = best
	for key: String in best_dict.keys():
		if not _KNOWN_BEST_KEYS.has(key):
			best_dict.erase(key)
			changed = true
	var time_value: Variant = best_dict.get("time", 0.0)
	best_dict["time"] = _sanitize_float(time_value, 0.0)
	var shards_value: Variant = best_dict.get("shards", 0)
	best_dict["shards"] = _sanitize_int(shards_value, 0)
	var deaths_value: Variant = best_dict.get("deaths", 0)
	best_dict["deaths"] = _sanitize_int(deaths_value, 0)
	a["best"] = best_dict

	# "unlocked_level": never below level 1, never above the last level.
	var level_value: Variant = a.get("unlocked_level", 1)
	a["unlocked_level"] = clampi(_sanitize_int(level_value, 1), 1, LAST_LEVEL)

	# "shards_collected": a list of shard ids, strings only, de-duplicated.
	var collected: Variant = a.get("shards_collected")
	if not (collected is Array):
		collected = []
		changed = true
	var clean_list: Array = []
	for item: Variant in collected:
		if item is String and not clean_list.has(item):
			clean_list.append(item)
	if not _shapes_equal(clean_list, collected):
		changed = true
	a["shards_collected"] = clean_list

	# "missions" / "mission_progress": mission completion flags and counters.
	if not (a.has("missions")):
		a["missions"] = default_save()["missions"]
	if not (a.has("mission_progress")):
		a["mission_progress"] = default_save()["mission_progress"]

	# Day 3: new mission ids live INSIDE the existing dicts, so a top-level
	# fill cannot add them — fill any missing id explicitly so old saves
	# gain the three new keys (false / 0) on boot, repair persisted.
	var default_missions: Dictionary = default_save()["missions"]
	var default_progress: Dictionary = default_save()["mission_progress"]
	if a.get("missions") is Dictionary:
		var missions_dict: Dictionary = a["missions"]
		for mission_id: String in default_missions.keys():
			if not missions_dict.has(mission_id):
				missions_dict[mission_id] = false
				changed = true
	if a.get("mission_progress") is Dictionary:
		var progress_dict: Dictionary = a["mission_progress"]
		for mission_id: String in default_progress.keys():
			if not progress_dict.has(mission_id):
				progress_dict[mission_id] = 0
				changed = true

	if changed:
		# Fill in anything the repair dropped so every save has the
		# full, current shape.
		a = _fill_defaults(a)

	return a

static func _fill_defaults(data: Dictionary) -> Dictionary:
	var merged: Dictionary = default_save()
	for key: String in data.keys():
		merged[key] = data[key]
	return merged

static func _shapes_equal(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a) == JSON.stringify(b)

# ------------------------------------------------------------------- coercion

static func _sanitize_int(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is String and value.is_valid_int():
		return int(value)
	return fallback

static func _sanitize_float(value: Variant, fallback: float) -> float:
	if value is float:
		return value
	if value is int:
		return float(value)
	if value is String and value.is_valid_float():
		return float(value)
	return fallback

static func _sanitize_bool(value: Variant, fallback: bool) -> bool:
	if value is bool:
		return value
	if value is int:
		return value != 0
	if value is String:
		var lowered: String = value.to_lower()
		if lowered == "true" or lowered == "1":
			return true
		if lowered == "false" or lowered == "0":
			return false
	return fallback
