extends SceneTree

# SHIFTWORLDS M3-P1 smoke test: Level 4 "The Rift Gate" + 4-level wiring.
# M4 Day 1: extended to the 5-level world (Level 5 "The Long Night").
# M4 levels push: extended to the 15-level world (Levels 6-15, v0.5.0).
# Run: godot --headless --script res://tests/m3_p1_smoke.gd
# Prints M3 P1 SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: the NEXT 4->5 scene reload is NOT testable here - the test script
# is the tree, so there is no current scene to reload. Covered by the
# Q-battery through the real boot (main.tscn as current scene, Q30).
# The live NEXT check here is the L15 else-branch ("All levels cleared!").

var _pass := 0
var _fail := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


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
	Main.selected_level = 1

	# ---------------------------------------------------------- 1. L4 scene structure
	Main.selected_level = 4
	var packed4 := load("res://scenes/level_4.tscn") as PackedScene
	var main4 := packed4.instantiate()
	root.add_child(main4)
	await process_frame
	await process_frame
	var world4 := main4.get_node("World/WorldManager")
	_check(world4.get_par() == 120.0, "L4 par is 120.0")
	_check(world4.get_worlds().size() == 3, "L4 has 3 worlds")
	_check(main4._shards_total == 9, "L4 has 9 shards")
	var ow_shards := 0
	var uw_shards := 0
	var void_shards := 0
	for s in main4._shards:
		if s.world == "overworld":
			ow_shards += 1
		elif s.world == "underworld":
			uw_shards += 1
		elif s.world == "void":
			void_shards += 1
	_check(ow_shards == 3 and uw_shards == 3 and void_shards == 3,
		"L4 shards split 3/3/3 by world")
	_check(main4._chasers.size() == 2, "L4 has 2 chasers")
	var reg4: Chaser = null
	var cross4: Chaser = null
	for c in main4._chasers:
		if c.crossing:
			cross4 = c
		else:
			reg4 = c
	_check(reg4 != null and cross4 != null, "L4 has one regular + one crossing chaser")
	_check(reg4.global_position == Vector2(400, 432), "L4 regular chaser at [12,13] (400,432)")
	_check(cross4.global_position == Vector2(784, 432), "L4 crossing chaser at [24,13] (784,432)")
	_check(cross4.wake_x == 20, "L4 crossing chaser wake_x is 20")
	_check(cross4.cross_worlds == ["overworld", "underworld", "void"],
		"L4 crossing chaser hunts all three worlds")
	_check(reg4._player != null and cross4._player != null,
		"L4 chasers resolved the player (player_path)")
	_check(main4._platforms.size() == 2, "L4 has 2 platforms")
	var ow_plat: MovingPlatform = null
	var void_plat: MovingPlatform = null
	for p in main4._platforms:
		if p.platform_world == "overworld":
			ow_plat = p
		elif p.platform_world == "void":
			void_plat = p
	_check(ow_plat != null and void_plat != null,
		"L4 has one Overworld + one Void platform")
	_check(ow_plat._world_points[0] == Vector2(528, 400)
		and ow_plat._world_points[1] == Vector2(688, 400),
		"L4 OW platform runs [16,12] -> [21,12] (528,400 -> 688,400)")
	_check(ow_plat.speed == 40.0 and ow_plat.wait_time == 0.5,
		"L4 OW platform speed 40 / dwell 0.5")
	_check(void_plat._world_points[0] == Vector2(720, 400)
		and void_plat._world_points[1] == Vector2(880, 400),
		"L4 Void platform runs [22,12] -> [27,12] (720,400 -> 880,400)")
	_check(void_plat.float_bob == 8.0, "L4 Void platform float_bob is 8")
	_check(void_plat.speed == 40.0 and void_plat.wait_time == 0.5,
		"L4 Void platform speed 40 / dwell 0.5")
	_check(main4._gates.size() == 1, "L4 has 1 timed gate")
	var gate4: TimedGate = main4._gates[0]
	_check(gate4.open_world == "void" and gate4.window == 3.0,
		"L4 timed gate opens in the Void for 3.0s")
	_check(gate4.global_position == Vector2(496, 416),
		"L4 timed gate sits on tiles [15,12]+[15,13] (496,416)")
	_check(world4._checkpoints == [Vector2i(2, 13)],
		"L4 has spawn checkpoint ONLY, no mid checkpoint")
	var bg4: ColorRect = main4.get_node_or_null("World/Background") as ColorRect
	_check(bg4 != null and bg4.z_index == -3, "L4 Background exists, z -3")
	_check(absf(main4.get_node("UI")._par_time - 120.0) < 0.01, "HUD par for L4 is 120.0")
	_check(main4.get_node("World/Gate").position == Vector2(912, 432),
		"L4 Rift Gate at [28,13] (912,432)")
	_check(main4.get_node("World/Player").position == Vector2(80, 432),
		"L4 Player spawns at [2,13] (80,432)")

	# ---------------------------------------------------------- 2. save defaults + clamp
	_check(SaveManager.LAST_LEVEL == 15, "save: LAST_LEVEL is 15")
	_check(SaveManager._KNOWN_LEVELS == ["level_1", "level_2", "level_3", "level_4", "level_5", "level_6", "level_7", "level_8", "level_9", "level_10", "level_11", "level_12", "level_13", "level_14", "level_15"],
		"save: _KNOWN_LEVELS has level_1..level_15")
	var defaults: Dictionary = SaveManager.default_save()
	var bests_d: Dictionary = defaults.get("bests", {})
	var ranks_d: Dictionary = defaults.get("ranks", {})
	_check((bests_d.get("level_4", {}) as Dictionary) == {"time": 0.0, "shards": 0, "deaths": 0},
		"save: default bests has level_4 zeros")
	_check(str(ranks_d.get("level_4", "MISSING")) == "", "save: default ranks has level_4 empty")
	_check((bests_d.get("level_5", {}) as Dictionary) == {"time": 0.0, "shards": 0, "deaths": 0},
		"save: default bests has level_5 zeros")
	_check(str(ranks_d.get("level_5", "MISSING")) == "", "save: default ranks has level_5 empty")
	_check((bests_d.get("level_15", {}) as Dictionary) == {"time": 0.0, "shards": 0, "deaths": 0},
		"save: default bests has level_15 zeros")
	_check(str(ranks_d.get("level_15", "MISSING")) == "", "save: default ranks has level_15 empty")
	main4._save.set_best_for("level_4", 100.0, 9, 0)
	var best4: Dictionary = main4._save.get_best_for("level_4")
	_check(absf(float(best4.get("time", 0.0)) - 100.0) < 0.01 and int(best4.get("shards", 0)) == 9,
		"save: set/get best_for level_4 round-trips (100.0s, 9 shards)")
	main4._save.set_rank("level_4", "gold")
	_check(main4._save.get_rank("level_4") == "gold", "save: set/get rank level_4 gold")
	main4._save.set_best_for("level_5", 140.0, 9, 1)
	var best5: Dictionary = main4._save.get_best_for("level_5")
	_check(absf(float(best5.get("time", 0.0)) - 140.0) < 0.01 and int(best5.get("shards", 0)) == 9,
		"save: set/get best_for level_5 round-trips (140.0s, 9 shards)")
	main4._save.set_rank("level_5", "silver")
	_check(main4._save.get_rank("level_5") == "silver", "save: set/get rank level_5 silver")
	main4._save.set_best_for("level_15", 290.0, 11, 0)
	var best15: Dictionary = main4._save.get_best_for("level_15")
	_check(absf(float(best15.get("time", 0.0)) - 290.0) < 0.01 and int(best15.get("shards", 0)) == 11,
		"save: set/get best_for level_15 round-trips (290.0s, 11 shards)")
	main4._save.set_rank("level_15", "gold")
	_check(main4._save.get_rank("level_15") == "gold", "save: set/get rank level_15 gold")
	var clamp_raw: Dictionary = SaveManager.default_save()
	(clamp_raw["bests"] as Dictionary)["level_4"] = {"time": 0.0, "shards": 99, "deaths": 0}
	var clamped: Dictionary = SaveManager._ensure_shape(clamp_raw)
	var clamped_entry: Dictionary = (clamped["bests"] as Dictionary)["level_4"]
	_check(int(clamped_entry.get("shards", -1)) == 11, "save: shards clamp 99 -> 11 (S4, L15 total)")
	clamp_raw = SaveManager.default_save()
	(clamp_raw["bests"] as Dictionary)["level_4"] = {"time": 0.0, "shards": -5, "deaths": 0}
	clamped = SaveManager._ensure_shape(clamp_raw)
	clamped_entry = (clamped["bests"] as Dictionary)["level_4"]
	_check(int(clamped_entry.get("shards", -1)) == 0, "save: shards clamp -5 -> 0")
	main4._save.set_unlocked_level(99)
	_check(main4._save.get_unlocked_level() == 15, "save: unlocked_level clamps to LAST_LEVEL 15")
	main4._save.set_unlocked_level(0)
	_check(main4._save.get_unlocked_level() == 1, "save: unlocked_level clamps to 1")
	var unknown_best: Dictionary = main4._save.get_best_for("level_99")
	_check(float(unknown_best.get("time", -1.0)) == 0.0 and int(unknown_best.get("shards", -1)) == 0,
		"save: get_best_for unknown level returns zeros")
	main4.queue_free()
	await process_frame
	await process_frame

	# ---------------------------------------------------------- 3. level select + NEXT
	_delete_save()
	Main.selected_level = 1
	var packed1 := load("res://scenes/level_1.tscn") as PackedScene
	var main1 := packed1.instantiate()
	root.add_child(main1)
	await process_frame
	await process_frame
	var hud1 := main1.get_node("UI")
	_check(hud1._level_buttons.size() == 15, "title shows 15 level buttons")
	_check(hud1._level_info_labels.size() == 15, "title shows 15 level info labels")
	_check(not hud1._level_buttons[0].disabled, "Level 1 button enabled (unlocked)")
	_check(hud1._level_buttons[1].disabled, "Level 2 button locked until L1 is won")
	_check(hud1._level_buttons[2].disabled, "Level 3 button locked until L2 is won")
	_check(hud1._level_buttons[3].disabled, "Level 4 button locked until L3 is won")
	_check(hud1._level_buttons[4].disabled, "Level 5 button locked until L4 is won")
	_check(hud1._level_info_labels[0].text == "NO RUNS YET", "L1 row reads NO RUNS YET")
	_check(hud1._level_info_labels[1].text == "LOCKED", "locked L2 row reads LOCKED")
	_check(hud1._level_info_labels[2].text == "LOCKED", "locked L3 row reads LOCKED")
	_check(hud1._level_info_labels[3].text == "LOCKED", "locked L4 row reads LOCKED")
	_check(hud1._level_info_labels[4].text == "LOCKED", "locked L5 row reads LOCKED")
	var levels: Array = main1._build_level_select()
	_check(levels.size() == 15, "level select array has 15 entries")
	_check(str((levels[3] as Dictionary).get("name", "")) == "Level 4",
		"level select row 4 is named Level 4")
	_check(not bool((levels[3] as Dictionary).get("unlocked", true)),
		"level select marks L4 locked on a fresh save")
	_check(str((levels[4] as Dictionary).get("name", "")) == "Level 5",
		"level select row 5 is named Level 5")
	_check(not bool((levels[4] as Dictionary).get("unlocked", true)),
		"level select marks L5 locked on a fresh save")
	_check(str((levels[14] as Dictionary).get("name", "")) == "Level 15",
		"level select row 15 is named Level 15")
	_check(not bool((levels[14] as Dictionary).get("unlocked", true)),
		"level select marks L15 locked on a fresh save")
	main1.queue_free()
	await process_frame

	# L3 win unlocks L4 (M3 bound in _save_best_for_level).
	Main.selected_level = 3
	var packed3 := load("res://scenes/level_3.tscn") as PackedScene
	var main3 := packed3.instantiate()
	root.add_child(main3)
	await process_frame
	await process_frame
	main3._elapsed = 80.0
	main3._shards_collected = 0
	main3._deaths = 0
	main3._save_best_for_level()
	_check(main3._save.get_unlocked_level() == 4, "winning L3 sets unlocked_level to 4")
	_check(main3._save.get_rank("level_3") == "bronze", "L3 win with 0 shards ranks bronze")
	var levels_after: Array = main3._build_level_select()
	_check(bool((levels_after[3] as Dictionary).get("unlocked", false)),
		"level select marks L4 unlocked after the L3 win")
	main3.get_node("UI").show_title(levels_after)
	var hud3 := main3.get_node("UI")
	_check(not hud3._level_buttons[3].disabled, "L4 button enabled after the L3 win")
	_check(hud3._level_info_labels[3].text == "NO RUNS YET", "unlocked L4 row reads NO RUNS YET")
	main3.queue_free()
	await process_frame

	# L4 win unlocks L5 (M4 bound in _save_best_for_level).
	Main.selected_level = 4
	var main4c := packed4.instantiate()
	root.add_child(main4c)
	await process_frame
	await process_frame
	main4c._elapsed = 100.0
	main4c._shards_collected = 0
	main4c._deaths = 0
	main4c._save_best_for_level()
	_check(main4c._save.get_unlocked_level() == 5, "winning L4 sets unlocked_level to 5")
	var levels_after4: Array = main4c._build_level_select()
	_check(bool((levels_after4[4] as Dictionary).get("unlocked", false)),
		"level select marks L5 unlocked after the L4 win")
	main4c.get_node("UI").show_title(levels_after4)
	var hud4 := main4c.get_node("UI")
	_check(not hud4._level_buttons[4].disabled, "L5 button enabled after the L4 win")
	_check(hud4._level_info_labels[4].text == "NO RUNS YET", "unlocked L5 row reads NO RUNS YET")
	main4c.queue_free()
	await process_frame

	# L14 win unlocks L15 (15-level bound in _save_best_for_level).
	Main.selected_level = 14
	var packed14 := load("res://scenes/level_14.tscn") as PackedScene
	var main14 := packed14.instantiate()
	root.add_child(main14)
	await process_frame
	await process_frame
	main14._elapsed = 280.0
	main14._shards_collected = 0
	main14._deaths = 0
	main14._save_best_for_level()
	_check(main14._save.get_unlocked_level() == 15, "winning L14 sets unlocked_level to 15")
	var levels_after14: Array = main14._build_level_select()
	_check(bool((levels_after14[14] as Dictionary).get("unlocked", false)),
		"level select marks L15 unlocked after the L14 win")
	main14.get_node("UI").show_title(levels_after14)
	var hud14 := main14.get_node("UI")
	_check(not hud14._level_buttons[14].disabled, "L15 button enabled after the L14 win")
	_check(hud14._level_info_labels[14].text == "NO RUNS YET", "unlocked L15 row reads NO RUNS YET")
	main14.queue_free()
	await process_frame

	# NEXT on a Level 15 win shows "All levels cleared!" (else-branch, live).
	Main.selected_level = 15
	var packed15 := load("res://scenes/level_15.tscn") as PackedScene
	var main15 := packed15.instantiate()
	root.add_child(main15)
	await process_frame
	await process_frame
	_check(main15._shards_total == 11, "L15 has 11 shards")
	main15._on_next_pressed()
	var note := main15.get_node("UI")._next_note_label as Label
	_check(note.visible and note.text == "All levels cleared!",
		"NEXT on L15 shows All levels cleared!")
	main15.queue_free()
	await process_frame

	# _emit_level_selected clamp (standalone HUD, no Main wiring).
	var hud_packed := load("res://scenes/hud.tscn") as PackedScene
	var hud_only := hud_packed.instantiate()
	root.add_child(hud_only)
	await process_frame
	await process_frame
	hud_only._emit_level_selected(4)
	_check(hud_only._selected_level_index == 3, "select clamp: index 4 -> selected 3")
	hud_only._emit_level_selected(5)
	_check(hud_only._selected_level_index == 4, "select clamp: index 5 -> selected 4")
	hud_only._emit_level_selected(9)
	_check(hud_only._selected_level_index == 8, "select clamp: index 9 -> selected 8")
	hud_only._emit_level_selected(15)
	_check(hud_only._selected_level_index == 14, "select clamp: index 15 -> selected 14")
	hud_only._emit_level_selected(99)
	_check(hud_only._selected_level_index == 14, "select clamp: index 99 -> selected 14")
	hud_only._emit_level_selected(1)
	_check(hud_only._selected_level_index == 0, "select clamp: index 1 -> selected 0")
	hud_only._emit_level_selected(0)
	_check(hud_only._selected_level_index == 0, "select clamp: index 0 -> selected 0")
	hud_only.queue_free()
	await process_frame

	# ---------------------------------------------------------- 4. level loader loads L4 + L5 + L15
	Main.selected_level = 4
	var loader_packed := load("res://scenes/main.tscn") as PackedScene
	var loader := loader_packed.instantiate()
	root.add_child(loader)
	await process_frame
	await process_frame
	var loaded_main := loader.get_child(0)
	var loaded_world := loaded_main.get_node("World/WorldManager")
	_check(loaded_world.get_par() == 120.0, "level loader boots Level 4 when selected_level is 4")
	_check(loaded_main._shards_total == 9, "loaded Level 4 has 9 shards")
	loader.queue_free()
	await process_frame
	Main.selected_level = 5
	var loader5 := loader_packed.instantiate()
	root.add_child(loader5)
	await process_frame
	await process_frame
	var loaded_main5 := loader5.get_child(0)
	var loaded_world5 := loaded_main5.get_node("World/WorldManager")
	_check(loaded_world5.get_par() == 150.0, "level loader boots Level 5 when selected_level is 5")
	_check(loaded_main5._shards_total == 9, "loaded Level 5 has 9 shards")
	loader5.queue_free()
	await process_frame
	Main.selected_level = 15
	var loader15 := loader_packed.instantiate()
	root.add_child(loader15)
	await process_frame
	await process_frame
	var loaded_main15 := loader15.get_child(0)
	var loaded_world15 := loaded_main15.get_node("World/WorldManager")
	_check(loaded_world15.get_par() == 300.0, "level loader boots Level 15 when selected_level is 15")
	_check(loaded_main15._shards_total == 11, "loaded Level 15 has 11 shards")
	loader15.queue_free()
	await process_frame
	Main.selected_level = 1

	# ---------------------------------------------------------- 5. migration (v0.4.0-shape save)
	var m3_save: Dictionary = SaveManager.default_save()
	for lv in range(6, 16):
		(m3_save["bests"] as Dictionary).erase("level_%d" % lv)
		(m3_save["ranks"] as Dictionary).erase("level_%d" % lv)
	m3_save["unlocked_level"] = 4
	(m3_save["best"] as Dictionary)["time"] = 45.0
	_write_save_text(JSON.stringify(m3_save))
	var sm := SaveManager.new()
	var migrated: Dictionary = sm.load_save()
	var mig_bests: Dictionary = migrated.get("bests", {})
	var mig_ranks: Dictionary = migrated.get("ranks", {})
	_check(mig_bests.has("level_6"), "migrate: v0.4.0 save gains level_6 bests")
	_check(mig_bests.has("level_15"), "migrate: v0.4.0 save gains level_15 bests")
	_check((mig_bests.get("level_15", {}) as Dictionary) == {"time": 0.0, "shards": 0, "deaths": 0},
		"migrate: level_15 bests default to zeros")
	_check(str(mig_ranks.get("level_15", "MISSING")) == "", "migrate: v0.4.0 save gains level_15 rank empty")
	_check(int(migrated.get("unlocked_level", -1)) == 4, "migrate: unlocked_level preserved at 4")
	_check(_read_save_text().contains("level_15"), "migrate: repair persisted to disk")
	sm.set_best_for("level_15", 290.0, 11, 0)
	var sm2 := SaveManager.new()
	var reloaded_best: Dictionary = sm2.get_best_for("level_15")
	_check(absf(float(reloaded_best.get("time", 0.0)) - 290.0) < 0.01,
		"migrate: level_15 best persists across SaveManager instances")
	_write_save_text("garbage bytes, not json {{{")
	var sm3 := SaveManager.new()
	var fresh: Dictionary = sm3.load_save()
	_check(int(fresh.get("unlocked_level", -1)) == 1, "migrate: garbage save boots with defaults")
	_check((fresh.get("bests", {}) as Dictionary).has("level_15"),
		"migrate: garbage save repair includes level_15")
	var repaired_text: String = _read_save_text()
	_check(JSON.parse_string(repaired_text) is Dictionary,
		"migrate: garbage save file repaired to valid JSON")

	# ---------------------------------------------------------- 6. VERSION + CHANGELOG
	var vfile := FileAccess.open("res://VERSION", FileAccess.READ)
	var version_text: String = vfile.get_as_text().strip_edges() if vfile != null else ""
	if vfile != null:
		vfile.close()
	_check(version_text == "0.6.4", "VERSION file is 0.6.4")
	var cfile := FileAccess.open("res://CHANGELOG.md", FileAccess.READ)
	var changelog_text: String = cfile.get_as_text() if cfile != null else ""
	if cfile != null:
		cfile.close()
	_check(changelog_text.contains("0.5.0") and changelog_text.contains("Rift Heart"),
		"CHANGELOG.md has the 0.5.0 entry with Level 15")
	_check(changelog_text.contains("0.6.0") and changelog_text.contains("Rift Spikes"),
		"CHANGELOG.md has the 0.6.0 entry with Rift Spikes")
	_check(changelog_text.contains("0.6.1") and changelog_text.contains("Figma kit"),
		"CHANGELOG.md has the 0.6.1 entry with the Figma kit UI")
	_check(changelog_text.contains("0.6.2") and changelog_text.contains("TitleArt"),
		"CHANGELOG.md has the 0.6.2 entry with the TitleArt wiring")

	_delete_save()
	print("M3 P1 SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
