extends SceneTree

# SHIFTWORLDS P0 smoke test: SaveManager round-trip + corrupt-save trust.
# Run: godot --headless --script res://tests/save_smoke.gd
# Prints SAVE SMOKE: X/Y PASS and quits with 0 on green.

var _pass := 0
var _fail := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _init() -> void:
	var sm := SaveManager.new()
	# Clean slate.
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")

	# 1. Fresh load returns defaults.
	var fresh: Dictionary = sm.load_save()
	_check(fresh.get("version") == 1, "fresh defaults version 1")
	_check((fresh.get("settings") as Dictionary).get("muted") == false,
		"fresh defaults muted false")

	# 2. Round-trip: set best, reload from a NEW manager, values persist.
	sm.set_best(42.5, 3, 2)
	var sm2 := SaveManager.new()
	var best: Dictionary = sm2.get_best()
	_check(best.get("time") == 42.5, "best time round-trips")
	_check(best.get("shards") == 3, "best shards round-trip")
	_check(best.get("deaths") == 2, "best deaths round-trip")

	# 3. Settings round-trip.
	sm.save_settings({"muted": true, "tutorial_seen": true})
	var settings: Dictionary = SaveManager.new().get_settings()
	_check(settings.get("muted") == true, "muted round-trips")
	_check(settings.get("tutorial_seen") == true, "tutorial_seen round-trips")

	# 4. Corrupt save: garbage bytes -> defaults, file repaired.
	var f := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	f.store_string("this is not json {{{ garbage")
	f.close()
	var after_corrupt: Dictionary = SaveManager.new().load_save()
	_check(after_corrupt.get("version") == 1, "corrupt save falls back to defaults")
	_check((after_corrupt.get("best") as Dictionary).get("time") == 0.0,
		"corrupt save best reset")
	var f2 := FileAccess.open("user://shiftworlds.save.v1", FileAccess.READ)
	var repaired_text: String = f2.get_as_text()
	f2.close()
	_check(JSON.parse_string(repaired_text) is Dictionary,
		"corrupt save file repaired to valid JSON")

	# 5. Unknown keys dropped.
	var g := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	g.store_string('{"version":1,"__proto__":{"x":1},"settings":{"muted":false,"tutorial_seen":false,"evil":1},"best":{"time":9.0,"shards":1,"deaths":0},"unlocked_level":1,"shards_collected":[]}')
	g.close()
	var cleaned: Dictionary = SaveManager.new().load_save()
	_check(not cleaned.has("__proto__"), "prototype-pollution key dropped")
	_check(not (cleaned.get("settings") as Dictionary).has("evil"),
		"unknown setting key dropped")
	_check((cleaned.get("best") as Dictionary).get("time") == 9.0,
		"known values survive cleaning")

	print("SAVE SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
