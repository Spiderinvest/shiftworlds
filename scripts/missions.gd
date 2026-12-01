class_name Missions
extends RefCounted

## The six fixed missions. Built with a SaveManager; Main calls
## check_shard() on every shard collect and check_win() on every win.
## Both return only the ids completed by THIS call (already-done missions
## never re-complete) and persist each new completion before returning.

const MISSION_DEFS: Array = [
	{"id": "shadow_collector", "name": "Shadow Collector", "desc": "Collect 5 Underworld shards"},
	{"id": "clean_run_2", "name": "Clean Run", "desc": "Finish Level 2 with no phase crash"},
	{"id": "beat_par_1", "name": "Beat the Clock", "desc": "Finish Level 1 under par"},
	{"id": "void_walker", "name": "Void Walker", "desc": "Collect 5 Void shards"},
	{"id": "deathless_gate", "name": "Deathless Gate", "desc": "Finish Level 4 with no deaths"},
	{"id": "gold_rush", "name": "Gold Rush", "desc": "Earn Gold or better on any level"},
]

const SHADOW_TARGET: int = 5
const VOID_TARGET: int = 5
const CLEAN_RUN_LEVEL: String = "level_2"
const BEAT_PAR_LEVEL: String = "level_1"
const BEAT_PAR_TIME: float = 60.0
const DEATHLESS_LEVEL: String = "level_4"
# Rank order, mirroring SaveManager._RANK_ORDER (Gold Rush needs >= gold).
const _RANK_ORDER: Dictionary = {"": 0, "bronze": 1, "silver": 2, "gold": 3, "platinum": 4}

var _save: SaveManager = null


func _init(save: SaveManager) -> void:
	_save = save


func get_status() -> Array[Dictionary]:
	var done: Dictionary = _save.get_missions()
	var status: Array[Dictionary] = []
	for mdef in MISSION_DEFS:
		var entry: Dictionary = {
			"id": str(mdef.get("id", "")),
			"name": str(mdef.get("name", "")),
			"desc": str(mdef.get("desc", "")),
			"done": bool(done.get(mdef.get("id", ""), false)),
		}
		status.append(entry)
	return status


func check_shard() -> Array[String]:
	var newly: Array[String] = []
	var shadow_count: int = 0
	var void_count: int = 0
	for shard_id in _save.get_shards_collected():
		var id_str: String = str(shard_id)
		if id_str.contains("_underworld_"):
			shadow_count += 1
		if id_str.contains("_void_"):
			void_count += 1
	if shadow_count >= SHADOW_TARGET and not _is_done("shadow_collector"):
		newly.append("shadow_collector")
	if void_count >= VOID_TARGET and not _is_done("void_walker"):
		newly.append("void_walker")
	return _complete(newly)


func check_win(level_id: String, time: float, phase_crashes: int, deaths: int = 0) -> Array[String]:
	var newly: Array[String] = []
	if level_id == CLEAN_RUN_LEVEL and phase_crashes == 0 and not _is_done("clean_run_2"):
		newly.append("clean_run_2")
	if level_id == BEAT_PAR_LEVEL and time < BEAT_PAR_TIME and not _is_done("beat_par_1"):
		newly.append("beat_par_1")
	if level_id == DEATHLESS_LEVEL and deaths == 0 and not _is_done("deathless_gate"):
		newly.append("deathless_gate")
	# Gold Rush reads the rank Main has just saved for this win.
	if not _is_done("gold_rush"):
		var rank: String = _save.get_rank(level_id)
		if int(_RANK_ORDER.get(rank, 0)) >= int(_RANK_ORDER.get("gold", 3)):
			newly.append("gold_rush")
	return _complete(newly)


func _is_done(mission_id: String) -> bool:
	var done: Dictionary = _save.get_missions()
	return bool(done.get(mission_id, false))


func _complete(ids: Array[String]) -> Array[String]:
	for mission_id in ids:
		_save.set_mission_done(mission_id)
	return ids
