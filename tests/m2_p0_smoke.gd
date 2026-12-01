extends SceneTree

# SHIFTWORLDS M2-P0 smoke test: 3-world cycle, Void meter, checkpoints,
# SaveManager extension + M1-save migration.
# Run: godot --headless --script res://tests/m2_p0_smoke.gd
# Prints M2 P0 SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: REPLAY (scene reload) is NOT testable here — the test script is the
# tree, so there is no current scene to reload. It is covered by the Q-battery
# through the real boot (main.tscn as current scene).

var _pass := 0
var _fail := 0

var _forced_fired := false
var _crash_fired := false
var _checkpoint_fired := false


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _on_forced() -> void:
	_forced_fired = true


func _on_crash() -> void:
	_crash_fired = true


func _on_checkpoint() -> void:
	_checkpoint_fired = true


func _delete_save() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")


func _write_save_text(text: String) -> void:
	var file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read_save_text() -> String:
	var file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.READ)
	if file == null:
		return ""
	var text: String = file.get_as_text()
	file.close()
	return text


func _init() -> void:
	_delete_save()

	# ---------------------------------------------------------- 1. save migration
	# Hand-write an M1-shaped save: legacy "best" only, no bests/ranks/
	# missions/mission_progress keys at all.
	_write_save_text('{"version":1,"unlocked_level":1,"shards_collected":[],"settings":{"muted":false,"tutorial_seen":false},"best":{"time":42.5,"shards":2,"deaths":1}}')
	var save := SaveManager.new()
	var loaded: Dictionary = save.load_save()
	var bests: Dictionary = loaded.get("bests", {})
	var b1: Dictionary = bests.get("level_1", {})
	_check(float(b1.get("time", 0.0)) == 42.5, "migration: bests.level_1 seeded from legacy best (42.5s)")
	_check(int(b1.get("shards", 0)) == 2, "migration: bests.level_1 shards seeded (2)")
	_check(int(b1.get("deaths", 0)) == 1, "migration: bests.level_1 deaths seeded (1)")
	_check(float(save.get_best().get("time", 0.0)) == 42.5, "migration: legacy get_best() still reads 42.5s")
	_check(float(save.get_best_for("level_2").get("time", 0.0)) == 0.0, "migration: level_2 best starts empty")
	_check(save.get_rank("level_1") == "", "migration: ranks start empty")
	_check(bool(save.get_missions().get("shadow_collector", true)) == false, "migration: missions start false")
	_check(save.get_unlocked_level() == 1, "migration: unlocked_level stays 1")
	var repaired: Variant = JSON.parse_string(_read_save_text())
	_check(repaired is Dictionary and (repaired as Dictionary).has("bests"), "migration: repair persisted bests to disk")
	_check(repaired is Dictionary and (repaired as Dictionary).has("missions"), "migration: repair persisted missions to disk")

	# ---------------------------------------------------------- 2. bests / ranks
	save.set_best_for("level_2", 50.0, 5, 0)
	_check(float(save.get_best_for("level_2").get("time", 0.0)) == 50.0, "set_best_for writes a new best (50.0s)")
	save.set_best_for("level_2", 60.0, 5, 0)
	_check(float(save.get_best_for("level_2").get("time", 0.0)) == 50.0, "set_best_for ignores a slower replay (60.0s)")
	save.set_best_for("level_2", 40.0, 5, 1)
	_check(float(save.get_best_for("level_2").get("time", 0.0)) == 40.0, "set_best_for keeps a faster replay (40.0s)")
	var b2: Dictionary = save.get_best_for("level_2")
	_check(int(b2.get("deaths", -1)) == 1, "set_best_for stores the faster run's deaths")
	save.set_best_for("level_99", 10.0, 1, 0)
	_check(float(save.get_best_for("level_99").get("time", 0.0)) == 0.0, "set_best_for ignores an unknown level id")
	save.set_rank("level_1", "bronze")
	_check(save.get_rank("level_1") == "bronze", "set_rank stores bronze")
	save.set_rank("level_1", "gold")
	_check(save.get_rank("level_1") == "gold", "set_rank upgrades bronze -> gold")
	save.set_rank("level_1", "silver")
	_check(save.get_rank("level_1") == "gold", "set_rank never downgrades gold -> silver")
	save.set_rank("level_1", "bogus")
	_check(save.get_rank("level_1") == "gold", "set_rank rejects an unknown rank value")
	save.set_rank("level_99", "gold")
	_check(save.get_rank("level_99") == "", "set_rank ignores an unknown level id")

	# ---------------------------------------------------------- 3. shards / unlock
	save.record_shard("L2_underworld_16_12")
	save.record_shard("L2_underworld_16_12")
	save.record_shard("L1_overworld_8_12")
	var collected: Array = save.get_shards_collected()
	_check(collected.size() == 2, "record_shard dedupes by id (2 unique)")
	_check("L2_underworld_16_12" in collected and "L1_overworld_8_12" in collected, "record_shard keeps both ids")
	save.set_unlocked_level(99)
	_check(save.get_unlocked_level() == 15, "set_unlocked_level clamps high to 15")
	save.set_unlocked_level(0)
	_check(save.get_unlocked_level() == 1, "set_unlocked_level clamps low to 1")
	save.set_unlocked_level(2)
	_check(save.get_unlocked_level() == 2, "set_unlocked_level stores 2")

	# ---------------------------------------------------------- 4. corrupt save
	_write_save_text("this is not json {{{ garbage")
	var corrupt: Dictionary = SaveManager.new().load_save()
	var corrupt_bests: Dictionary = corrupt.get("bests", {})
	var corrupt_l1: Dictionary = corrupt_bests.get("level_1", {})
	_check(float(corrupt_l1.get("time", -1.0)) == 0.0, "corrupt save falls back to defaults")
	_check(int(corrupt.get("unlocked_level", -1)) == 1, "corrupt save unlocked_level defaults to 1")
	var fixed: Variant = JSON.parse_string(_read_save_text())
	_check(fixed is Dictionary, "corrupt save repaired to valid JSON on disk")

	# ---------------------------------------------------------- 5. L1 worlds / par (bare manager)
	var wm1 := WorldManager.new()
	wm1.level_index = 0
	root.add_child(wm1)
	await process_frame
	_check(wm1.get_worlds().size() == 2, "L1 has 2 worlds (no void key)")
	_check(not ("void" in wm1.get_worlds()), "L1 worlds list has no void")
	_check(wm1.get_par() == 60.0, "L1 par is 60.0")
	_check(wm1.get_active_world_name() == "overworld", "L1 starts in the Overworld")
	_check(wm1.is_solid_at(Vector2i(0, 14), "overworld"), "L1 OW floor solid at [0,14]")
	_check(not wm1.is_solid_at(Vector2i(0, 14), "void"), "L1 void grid is empty (no solid tiles)")

	# ---------------------------------------------------------- 6. L2 via the level scene: worlds, par, checkpoints
	var packed := load("res://scenes/level_1.tscn") as PackedScene
	var main := packed.instantiate()
	var world := main.get_node("World/WorldManager")
	world.level_index = 1
	root.add_child(main)
	await process_frame
	await process_frame
	_check(world.get_worlds().size() == 2, "L2 has 2 worlds (no void key)")
	_check(world.get_par() == 75.0, "L2 par is 75.0")
	_check(world.get_checkpoint_position() == Vector2(80, 432), "L2 starts at checkpoint [2,13]")
	world.checkpoint_reached.connect(_on_checkpoint)
	main._start_game()
	_check(main.state == 1, "L2 scene starts in PLAY")
	var player := main.get_node("World/Player")
	player.global_position = Vector2(720, 432)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(world.get_checkpoint_position() == Vector2(720, 432), "L2 checkpoint advances to [22,13]")
	_check(_checkpoint_fired, "checkpoint_reached fired on advance")
	# Shift cycle on L2 stays two-world.
	world.shift()
	await process_frame
	_check(world.get_active_world_name() == "underworld", "L2 shift 1 -> Underworld")
	world.shift()
	await process_frame
	_check(world.get_active_world_name() == "overworld", "L2 shift 2 -> back to Overworld")

	# ---------------------------------------------------------- 7. L3 bare manager: cycle, meter, forced shift
	var wm3 := WorldManager.new()
	wm3.level_index = 2
	wm3.forced_shift.connect(_on_forced)
	wm3.phase_crash.connect(_on_crash)
	root.add_child(wm3)
	await process_frame
	wm3.set_process(false)
	_check(wm3.get_worlds().size() == 3, "L3 has 3 worlds")
	_check(wm3.get_worlds() == ["overworld", "underworld", "void"], "L3 world order is OW -> UW -> Void")
	_check(wm3.get_par() == 90.0, "L3 par is 90.0")
	_check(wm3.is_solid_at(Vector2i(15, 14), "void"), "L3 Void floor solid at [15,14]")
	_check(not wm3.is_solid_at(Vector2i(5, 14), "void"), "L3 Void has no floor at [5,14]")
	wm3.shift()
	_check(wm3.get_active_world_name() == "underworld" and wm3.is_underworld and not wm3.is_void, "L3 shift 1 -> Underworld (flags in sync)")
	wm3.shift()
	_check(wm3.get_active_world_name() == "void" and wm3.is_void and wm3.is_underworld, "L3 shift 2 -> Void (is_underworld stays true in the Void)")
	wm3.shift()
	_check(wm3.get_active_world_name() == "overworld" and not wm3.is_underworld and not wm3.is_void, "L3 shift 3 -> back to Overworld")
	# Meter: drain 12.5/s in UW, 25.0/s in Void, refill 25/s in OW.
	wm3.reset_level()
	_check(wm3.meter == 100.0, "meter full after reset")
	wm3.shift()
	wm3._process(1.0)
	_check(absf(wm3.meter - 87.5) < 0.01, "meter drains 12.5/s in the Underworld (87.5)")
	wm3.shift()
	wm3._process(1.0)
	_check(absf(wm3.meter - 62.5) < 0.01, "meter drains 25.0/s in the Void (62.5)")
	wm3.shift()
	wm3._process(2.0)
	_check(absf(wm3.meter - 100.0) < 0.01, "meter refills 25/s in the Overworld (capped at 100)")
	# Forced shift out of the Void goes STRAIGHT to the Overworld, no death.
	_forced_fired = false
	_crash_fired = false
	wm3.shift()
	wm3.shift()
	_check(wm3.get_active_world_name() == "void", "back in the Void for the forced-shift test")
	wm3.meter = 5.0
	wm3._process(1.0)
	_check(wm3.get_active_world_name() == "overworld", "forced shift from the Void goes straight to the Overworld")
	_check(_forced_fired, "forced_shift emitted on meter empty")
	_check(not _crash_fired, "forced shift from the Void never phase-crashes")
	_check(wm3.meter == 0.0, "meter reads 0.0 at the forced shift")

	print("M2 P0 SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
