extends SceneTree

# SHIFTWORLDS M2-P2 smoke test: missions, ranks display, HUD Void colours,
# audio third loop + tick/cross SFX, Main mission wiring.
# Run: godot --headless --script res://tests/m2_p2_smoke.gd
# Prints M2 P2 SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: scene reloads (REPLAY / NEXT) are NOT testable here — the test script
# is the tree, so there is no current scene to reload. Covered by the
# Q-battery through the real boot (main.tscn as current scene).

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


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ---------------------------------------------------------- 1. Missions: status
	var save := SaveManager.new()
	var missions := Missions.new(save)
	var status: Array = missions.get_status()
	_check(status.size() == 6, "missions: 6 missions (Day 3 adds Void Walker, Deathless Gate, Gold Rush)")
	_check(str(status[0].get("id", "")) == "shadow_collector"
		and str(status[0].get("name", "")) == "Shadow Collector",
		"missions: first is Shadow Collector")
	_check(str(status[1].get("id", "")) == "clean_run_2"
		and str(status[1].get("name", "")) == "Clean Run",
		"missions: second is Clean Run")
	_check(str(status[2].get("id", "")) == "beat_par_1"
		and str(status[2].get("name", "")) == "Beat the Clock",
		"missions: third is Beat the Clock")
	_check(not bool(status[0].get("done", true))
		and not bool(status[1].get("done", true))
		and not bool(status[2].get("done", true)),
		"missions: none done on a fresh save")

	# ---------------------------------------------------------- 2. Missions: shadow_collector
	_check(missions.check_shard().is_empty(), "shadow: no completion with 0 shards")
	save.record_shard("L1_overworld_8_12")
	save.record_shard("L2_underworld_16_12")
	_check(missions.check_shard().is_empty(), "shadow: 1 UW shard does not complete")
	save.record_shard("L1_underworld_22_10")
	save.record_shard("L2_underworld_24_12")
	save.record_shard("L3_underworld_8_12")
	_check(missions.check_shard().is_empty(), "shadow: 4 UW shards do not complete")
	save.record_shard("L3_underworld_20_12")
	var done_shadow: Array = missions.check_shard()
	_check(done_shadow == ["shadow_collector"], "shadow: 5th UW shard completes it")
	_check(bool(save.get_missions().get("shadow_collector", false)),
		"shadow: completion persisted in the save")
	_check(missions.check_shard().is_empty(), "shadow: never re-completes")
	var save2 := SaveManager.new()
	_check(bool(save2.get_missions().get("shadow_collector", false)),
		"shadow: still done after a save reload")
	_check(bool(missions.get_status()[0].get("done", false)),
		"shadow: get_status reports done")

	# ---------------------------------------------------------- 3. Missions: check_win
	_delete_save()
	var save3 := SaveManager.new()
	var missions3 := Missions.new(save3)
	_check(missions3.check_win("level_2", 80.0, 1).is_empty(),
		"win: L2 win WITH a phase crash does not complete Clean Run")
	_check(missions3.check_win("level_1", 60.0, 0).is_empty(),
		"win: L1 win at exactly par does not complete Beat the Clock")
	_check(missions3.check_win("level_3", 10.0, 0).is_empty(),
		"win: L3 win completes neither mission")
	_check(missions3.check_win("level_2", 80.0, 0) == ["clean_run_2"],
		"win: L2 win with 0 phase crashes completes Clean Run")
	_check(missions3.check_win("level_1", 59.9, 0) == ["beat_par_1"],
		"win: L1 win under 60s completes Beat the Clock")
	_check(missions3.check_win("level_2", 80.0, 0).is_empty()
		and missions3.check_win("level_1", 59.9, 0).is_empty(),
		"win: completed missions never re-complete")
	_check(bool(save3.get_missions().get("clean_run_2", false))
		and bool(save3.get_missions().get("beat_par_1", false)),
		"win: both completions persisted in the save")

	# ---------------------------------------------------------- 4. Audio: third loop + new SFX
	var am := AudioManager.new()
	root.add_child(am)
	await process_frame
	await process_frame
	_check(am._sfx_streams.has("tick") and am._sfx_streams.has("cross"),
		"audio: tick + cross SFX are pre-rendered")
	_check(absf(am._sfx_length("tick") - 0.06) < 0.001, "audio: tick is 0.06s")
	_check(absf(am._sfx_length("cross") - 0.35) < 0.001, "audio: cross is 0.35s")
	var tick_buf: PackedVector2Array = am._make_sfx("tick")
	var tick_peak := 0.0
	for i in tick_buf.size():
		tick_peak = maxf(tick_peak, absf(tick_buf[i].x))
	_check(tick_buf.size() > 0 and tick_peak > 0.01 and tick_peak <= 1.0,
		"audio: tick renders audible non-clipping samples")
	var cross_buf: PackedVector2Array = am._make_sfx("cross")
	var cross_peak := 0.0
	for i in cross_buf.size():
		cross_peak = maxf(cross_peak, absf(cross_buf[i].x))
	_check(cross_buf.size() > 0 and cross_peak > 0.01 and cross_peak <= 1.0,
		"audio: cross renders audible non-clipping samples")
	_check(am._music_void != null and am._music_void.name == "MusicVoid",
		"audio: third music player MusicVoid exists")
	_check(am._music_bright != null and am._music_shadow != null,
		"audio: bright + shadow loops still exist")
	am.set_world("void")
	_check(am._void and am._underworld, "audio: set_world(\"void\") sets the void flag")
	await create_timer(0.4).timeout
	_check(is_equal_approx(am._music_void.volume_db, 0.0)
		and is_equal_approx(am._music_bright.volume_db, -60.0)
		and is_equal_approx(am._music_shadow.volume_db, -60.0),
		"audio: Void loop at 0 dB, others silent")
	am.set_world("underworld")
	_check(am._underworld and not am._void, "audio: set_world(\"underworld\") clears void")
	await create_timer(0.4).timeout
	_check(is_equal_approx(am._music_shadow.volume_db, 0.0)
		and is_equal_approx(am._music_bright.volume_db, -60.0)
		and is_equal_approx(am._music_void.volume_db, -60.0),
		"audio: shadow loop at 0 dB, others silent")
	am.set_world("void")
	am.set_world("void")
	_check(am._void, "audio: repeated set_world(\"void\") is a safe no-op")
	am.set_world("overworld")
	await create_timer(0.4).timeout
	_check(is_equal_approx(am._music_bright.volume_db, 0.0)
		and is_equal_approx(am._music_shadow.volume_db, -60.0)
		and is_equal_approx(am._music_void.volume_db, -60.0),
		"audio: bright loop at 0 dB, others silent")
	_check(absf(am.CROSSFADE_TIME - 0.25) < 0.001, "audio: crossfade time still 0.25s")
	am.queue_free()
	await process_frame

	# ---------------------------------------------------------- 5. HUD: meter worlds
	var hud_packed := load("res://scenes/hud.tscn") as PackedScene
	var hud := hud_packed.instantiate()
	root.add_child(hud)
	await process_frame
	await process_frame
	var fill: ColorRect = hud.get_node("PlayBar/MeterBack/MeterFill")
	var world_label: Label = hud.get_node("PlayBar/WorldLabel")
	hud.set_meter(50.0, "void")
	_check(fill.color == Color(1.0, 0.72, 0.0, 1.0), "HUD: meter deep amber in the Void")
	_check(world_label.text == "VOID", "HUD: world word VOID")
	hud.set_meter(100.0, "overworld")
	_check(fill.color == Color(1.0, 0.847, 0.302, 1.0), "HUD: meter gold in Overworld")
	_check(world_label.text == "OVERWORLD", "HUD: world word OVERWORLD")
	hud.set_meter(50.0, "underworld")
	_check(fill.color == Color(0.68, 0.48, 1.0, 1.0), "HUD: meter violet in Underworld")
	_check(world_label.text == "UNDERWORLD", "HUD: world word UNDERWORLD")

	# ---------------------------------------------------------- 6. HUD: win rank + par
	hud.show_win(41.2, 5, 0, {"time": 39.0, "shards": 5, "deaths": 0}, "gold", 75.0, true)
	_check(hud.get_node("WinScreen/WinTimeLabel").text == "TIME  41.2s   (PAR  75.0s)",
		"HUD: win time line uses the passed par (75.0s)")
	_check(hud.get_node("WinScreen/WinRankLabel").visible
		and hud.get_node("WinScreen/WinRankLabel").text == "RANK: GOLD",
		"HUD: win rank line RANK: GOLD")
	_check(hud.get_node("WinScreen/WinNewBestLabel").visible
		and hud.get_node("WinScreen/WinNewBestLabel").text == "NEW BEST RANK!",
		"HUD: win NEW BEST RANK! line shows")
	hud.show_win(50.0, 2, 1, {}, "bronze", 60.0, false)
	_check(hud.get_node("WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"HUD: win rank line RANK: BRONZE")
	_check(not hud.get_node("WinScreen/WinNewBestLabel").visible,
		"HUD: NEW BEST RANK! hidden when rank did not improve")
	hud.show_win(50.0, 2, 1, {})
	_check(not hud.get_node("WinScreen/WinRankLabel").visible
		and not hud.get_node("WinScreen/WinNewBestLabel").visible,
		"HUD: rank lines hidden on the old 4-arg call (defaults)")
	_check(hud.get_node("WinScreen/WinTimeLabel").text == "TIME  50.0s   (PAR  60.0s)",
		"HUD: win time line defaults to par 60.0s")
	hud.queue_free()
	await process_frame

	# ---------------------------------------------------------- 7. HUD: mission lines
	_delete_save()
	var save4 := SaveManager.new()
	var missions4 := Missions.new(save4)
	var hud2 := hud_packed.instantiate()
	root.add_child(hud2)
	await process_frame
	await process_frame
	hud2.set_missions(missions4.get_status())
	_check(hud2.get_node("TitleScreen/MissionLine_1").text == "Shadow Collector — --",
		"HUD: mission line 1 reads Shadow Collector — --")
	_check(hud2.get_node("TitleScreen/MissionLine_2").text == "Clean Run — --",
		"HUD: mission line 2 reads Clean Run — --")
	_check(hud2.get_node("TitleScreen/MissionLine_3").text == "Beat the Clock — --",
		"HUD: mission line 3 reads Beat the Clock — --")
	for shard_id in ["L1_underworld_22_10", "L2_underworld_16_12", "L2_underworld_24_12",
			"L3_underworld_8_12", "L3_underworld_20_12"]:
		save4.record_shard(shard_id)
	_check(missions4.check_shard() == ["shadow_collector"],
		"HUD: 5 UW shards complete Shadow Collector for the title test")
	hud2.set_missions(missions4.get_status())
	_check(hud2.get_node("TitleScreen/MissionLine_1").text == "Shadow Collector — DONE",
		"HUD: mission line 1 flips to DONE after completion")
	_check(hud2.get_node("TitleScreen/MissionLine_2").text == "Clean Run — --",
		"HUD: mission line 2 still -- while Clean Run is open")
	hud2.queue_free()
	await process_frame

	# ---------------------------------------------------------- 8. Main: wiring + win path
	_delete_save()
	Main.selected_level = 1
	var packed := load("res://scenes/level_1.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check(main._missions != null, "Main: _missions created in _ready")
	_check(main._missions.get_status().size() == 6, "Main: missions status has 6 entries")
	_check(main.get_node("UI/TitleScreen/MissionLine_1").text == "Shadow Collector — --",
		"Main: title shows mission lines from _ready (set_missions after show_title)")
	main._start_game()
	_check(main.state == 1, "Main: _start_game enters PLAY")
	# Drive the shard mission path: 5 UW ids recorded, then one real collect.
	for shard_id in ["L1_underworld_22_10", "L2_underworld_16_12", "L2_underworld_24_12",
			"L3_underworld_8_12", "L3_underworld_20_12"]:
		main._save.record_shard(shard_id)
	main._on_shard_collected(main._shards[0])
	_check(main.get_node("UI/ToastLabel").text == "MISSION COMPLETE: Shadow Collector",
		"Main: shard collect toasts MISSION COMPLETE: Shadow Collector")
	_check(bool(main._save.get_missions().get("shadow_collector", false)),
		"Main: shard mission persisted by the collect path")
	# Drive the win path: _elapsed ~0 on Level 1 with 0 crashes -> Bronze +
	# NEW BEST RANK! (no stored rank yet) + Beat the Clock completes.
	main._on_win()
	_check(main.state == 2, "Main: _on_win enters WIN")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Main: win screen shows the computed run rank (BRONZE)")
	_check(main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Main: NEW BEST RANK! shows on a first-ever rank")
	_check(main.get_node("UI/ToastLabel").text == "MISSION COMPLETE: Beat the Clock",
		"Main: win toasts MISSION COMPLETE: Beat the Clock")
	_check(bool(main._save.get_missions().get("beat_par_1", false)),
		"Main: win mission persisted by the win path")
	_check(main._save.get_rank("level_1") == "bronze",
		"Main: stored rank for Level 1 is bronze after the win")
	main.queue_free()
	await process_frame

	_delete_save()
	print("M2 P2 SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
