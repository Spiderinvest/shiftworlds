extends SceneTree

# SHIFTWORLDS M4 levels battery: Levels 6-15 (Q50-Q55).
# Run: godot --headless --script res://tests/m4_levels_battery.gd
# Prints M4 LEVELS BATTERY: X/Y PASS and quits with 0 on green.
# Same harness pattern as m4_day1_battery.gd: real boot (main.tscn as
# the current scene, driven like a player: real title buttons, real Input
# actions, real scene reloads for REPLAY / NEXT).
# Q50 Title: 15 level buttons render + locked states (3 rows x 5).
# Q51 NEXT chain: L5 win -> L6, then NEXT walks L6 -> L15 (par check each).
# Q52 L15 win: NEXT shows "All levels cleared!"; par 300 + 11-shard rank sanity.
# Q53 Save migration: v0.4.0-shape (5-level) save loads, unlocked preserved.
# Q54 Live L6 win: the intended route (gap jump + Void gate + walk to gate).
# Q55 Scene structure: every new level scene has the right level_index,
# shard split, chasers, gates and platforms.

var _pass := 0
var _fail := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _note(text: String) -> void:
	print("  NOTE ", text)


func _delete_save() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")


## Sends a real SHIFT press through the engine input queue and waits until
## the world actually flips to want_name (or 40 frames pass). Same
## parse_input_event + poll pattern as the Q0–Q11 battery.
func _flip(world, want_name: String) -> bool:
	for attempt in 6:
		if not is_instance_valid(world):
			return false
		if world.get_active_world_name() == want_name:
			return true
		var press := InputEventAction.new()
		press.action = "shift"
		press.pressed = true
		Input.parse_input_event(press)
		for i in 25:
			await process_frame
			if not is_instance_valid(world):
				return false
			if world.get_active_world_name() == want_name:
				_release_shift()
				return true
		_release_shift()
		await process_frame
	_release_shift()
	return is_instance_valid(world) and world.get_active_world_name() == want_name


func _release_shift() -> void:
	var release := InputEventAction.new()
	release.action = "shift"
	release.pressed = false
	Input.parse_input_event(release)


func _wait_state(main, want: int, max_frames: int = 30) -> bool:
	for i in max_frames:
		if main.state == want:
			return true
		await physics_frame
	return main.state == want


## Boots the loader root for the given 1-based level and returns the level
## Main (loader.get_child(0)), or null on failure.
func _boot_level(level: int):
	Main.selected_level = level
	change_scene_to_file("res://scenes/main.tscn")
	for i in 6:
		await process_frame
	var loader := current_scene
	if loader == null or loader.get_child_count() == 0:
		return null
	return loader.get_child(0)


func _current_main():
	var loader := current_scene
	if loader == null or loader.get_child_count() == 0:
		return null
	return loader.get_child(0)


## Synthetic mouse click at a viewport position (press + release). Used for
## the locked-button proof; the caller must run a positive control (click
## PLAY) to prove clicks reach the HUD at all headless.
func _click_at(pos: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pos
	Input.parse_input_event(press)
	await process_frame
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = pos
	Input.parse_input_event(release)
	await process_frame
	await process_frame


## Polls until the loader holds a DIFFERENT Main than old_main (a scene
## reload finished), or 30 frames pass. Used after REPLAY / NEXT presses.
func _wait_new_main(old_main):
	for i in 30:
		await process_frame
		var cand = _current_main()
		if cand != null and cand != old_main:
			return cand
	return _current_main()


## Parks all chasers so a scripted run is not ambushed. Same pattern as
## m4_day1_battery.gd.
func _park_chasers(main) -> void:
	for c in main._chasers:
		if not is_instance_valid(c):
			continue
		c.global_position = Vector2(80, 200)
		c.set_process(false)
		if c.crossing:
			c._cross_timer = 0.0


## L6 intended route, part 1: run right from the spawn and jump the
## 5-wide gap at x=7-11 (same geometry as L5: trigger at x>=220).
func _l6_gap_jump(main) -> bool:
	var player = main.get_node("World/Player")
	Input.action_press("move_right")
	var jumped := false
	var ok := false
	for i in 120:
		await physics_frame
		if main.state != 1:
			break
		if not jumped and player.global_position.x >= 220.0:
			Input.action_press("jump")
			jumped = true
		if jumped and player.is_on_floor() and player.global_position.x >= 380.0 and player.global_position.y > 400.0:
			ok = true
			break
		if player.global_position.y > 500.0:
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	return ok and player.alive


## L6 intended route, part 2: walk to the wall at x=15, SHIFT to the
## Void, walk the gate corridor. Returns true if the player gets past x=512.
func _l6_gate_pass(main) -> bool:
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	Input.action_press("move_right")
	for i in 60:
		await physics_frame
		if player.global_position.x >= 460.0:
			break
	Input.action_release("move_right")
	if not (player.global_position.x > 440.0 and player.global_position.x < 480.0):
		return false
	if not await _flip(world, "underworld"):
		return false
	if not await _flip(world, "void"):
		return false
	Input.action_press("move_right")
	var through := false
	for i in 40:
		await physics_frame
		if player.global_position.x > 512.0:
			through = true
			break
	Input.action_release("move_right")
	return through


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ============================================================ A. Q50 title: 15 buttons + locks
	var main = await _boot_level(1)
	_check(main != null, "Q50 boot: Level 1 boots to the title")
	if main == null:
		print("M4 LEVELS BATTERY: 0/1 PASS")
		quit(1)
		return
	_check(main.state == 0, "Q50 title: TITLE state on a fresh save")
	var hud = main.get_node("UI")
	_check(hud._level_buttons.size() == 15, "Q50 title: 15 level buttons")
	_check(hud._level_info_labels.size() == 15, "Q50 title: 15 level info labels")
	_check(not hud._level_buttons[0].disabled, "Q50 title: Level 1 button enabled")
	for i in range(1, 15):
		_check(hud._level_buttons[i].disabled, "Q50 title: Level %d button locked on a fresh save" % (i + 1))
	_check(hud._level_info_labels[14].text == "LOCKED", "Q50 title: locked Level 15 row reads LOCKED")
	_check(hud._level_buttons[0].text == "Level 1", "Q50 title: row 1 is Level 1")
	_check(hud._level_buttons[5].text == "Level 6", "Q50 title: row 6 is Level 6 (second row)")
	_check(hud._level_buttons[10].text == "Level 11", "Q50 title: row 11 is Level 11 (third row)")
	_check(hud._level_buttons[14].text == "Level 15", "Q50 title: row 15 is Level 15")
	# 3 rows x 5: row tops rise by 48, columns do not overlap, and the
	# last info row ends above the mission lines (no visual overlap).
	var rows_ok := true
	for r in range(3):
		for c in range(5):
			var b: Button = hud._level_buttons[r * 5 + c]
			var info: Label = hud._level_info_labels[r * 5 + c]
			var brect: Rect2 = b.get_global_rect()
			var irect: Rect2 = info.get_global_rect()
			if brect.position.y >= irect.position.y:
				rows_ok = false
			if c > 0:
				var prev: Button = hud._level_buttons[r * 5 + c - 1]
				if brect.position.x <= prev.get_global_rect().end.x:
					rows_ok = false
	_check(rows_ok, "Q50 layout: buttons sit above their info labels, columns do not overlap")
	var last_info_bottom: float = hud._level_info_labels[14].get_global_rect().end.y
	var mission1_top: float = hud.get_node("TitleScreen/MissionLine_1").get_global_rect().position.y
	_check(last_info_bottom < mission1_top, "Q50 layout: last info row (%.0f) ends above the mission lines (%.0f)" % [last_info_bottom, mission1_top])
	var footer_top: float = hud.get_node("TitleScreen/FooterLabel").get_global_rect().position.y
	var mission3_bottom: float = hud.get_node("TitleScreen/MissionLine_3").get_global_rect().end.y
	_check(mission3_bottom < footer_top, "Q50 layout: mission lines end above the footer")
	_check(hud.get_node("TitleScreen/FooterLabel").get_global_rect().end.y <= 540.0,
		"Q50 layout: footer fits inside the 540px viewport")
	# Locked L15 click is a no-op (PLAY click proves clicks land).
	var sel_before: int = Main.selected_level
	var main_before = main
	var btn15: Button = hud._level_buttons[14]
	_click_at(btn15.get_global_rect().get_center())
	var locked_click_noop: bool = Main.selected_level == sel_before and _current_main() == main_before and main.state == 0
	var play_btn: Button = hud.get_node("TitleScreen/PlayButton")
	_click_at(play_btn.get_global_rect().get_center())
	var clicks_work: bool = main.state == 1
	if clicks_work:
		_check(locked_click_noop, "Q50 locked: clicking locked Level 15 starts nothing (PLAY click proves clicks land)")
	else:
		_note("synthetic mouse clicks do not reach HUD buttons headless; locked-button proof rests on disabled + LOCKED")
		main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
		await process_frame
	_check(main.state == 1, "Q50 title: PLAY drops straight into live play")

	# ============================================================ B. Q51 NEXT chain L5 -> L15
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q51 setup: Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q51 setup: PLAY drops into Level 5")
	var player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q51 setup: entering the Rift Gate wins Level 5")
	_check(SaveManager.new().get_unlocked_level() == 6, "Q51 unlocks: winning L5 sets unlocked_level to 6")
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var chain = await _wait_new_main(main)
	_check(chain != null and chain != main, "Q51 NEXT: Level 5 win NEXT loads Level 6")
	_check(chain.state == 1, "Q51 NEXT: Level 6 loads straight into PLAY (auto-start)")
	_check(chain._par_time == 165.0, "Q51 NEXT: Level 6 par is 165.0")
	_check(chain._shards_total == 9, "Q51 NEXT: Level 6 has 9 shards")
	main = chain
	# Walk the rest of the chain with NEXT presses (no win needed: NEXT
	# only cares about selected_level, and each reload proves the next
	# level boots with its own par + shard total).
	var pars := {7: 180.0, 8: 195.0, 9: 210.0, 10: 225.0, 11: 240.0, 12: 255.0, 13: 270.0, 14: 285.0, 15: 300.0}
	var shards := {7: 9, 8: 9, 9: 9, 10: 9, 11: 9, 12: 9, 13: 9, 14: 9, 15: 11}
	for lv in range(7, 16):
		main._on_next_pressed()
		var nxt = await _wait_new_main(main)
		_check(nxt != null and nxt != main, "Q51 NEXT: NEXT loads Level %d" % lv)
		if nxt == null or nxt == main:
			break
		_check(nxt._par_time == float(pars[lv]), "Q51 NEXT: Level %d par is %.1f" % [lv, float(pars[lv])])
		_check(nxt._shards_total == int(shards[lv]), "Q51 NEXT: Level %d has %d shards" % [lv, int(shards[lv])])
		_check(nxt.state == 1, "Q51 NEXT: Level %d loads straight into PLAY (auto-start)" % lv)
		main = nxt

	# ============================================================ C. Q52 L15 win + All levels cleared!
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q52 setup: entering the Rift Gate wins Level 15")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Q52 ranks: L15 finish with 0 shards -> BRONZE")
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	await process_frame
	await process_frame
	_check(main.get_node("UI/WinScreen/NextNoteLabel").text == "All levels cleared!",
		"Q52 NEXT: Level 15 NEXT reads All levels cleared!")
	_check(main.get_node("UI/WinScreen/NextNoteLabel").visible,
		"Q52 NEXT: the All-levels-cleared note is visible")
	# The 11-shard best survives a reload (shard clamp is 11, not 9).
	# Clear the 0-shard win best first: set_best_for only keeps a FASTER
	# time, so the 290s entry would be rejected against the quick win.
	var sm := SaveManager.new()
	var saved: Dictionary = sm.load_save()
	(saved.get("bests", {}) as Dictionary).erase("level_15")
	sm.save_game(saved)
	sm.set_best_for("level_15", 290.0, 11, 0)
	var best15: Dictionary = SaveManager.new().get_best_for("level_15")
	_check(int(best15.get("shards", -1)) == 11, "Q52 bests: L15 best of 11 shards is stored, not clamped to 9")

	# ============================================================ D. Q53 save migration to 15 levels
	var v4_save: Dictionary = SaveManager.default_save()
	for lv in range(6, 16):
		(v4_save["bests"] as Dictionary).erase("level_%d" % lv)
		(v4_save["ranks"] as Dictionary).erase("level_%d" % lv)
	v4_save["unlocked_level"] = 4
	(v4_save["best"] as Dictionary)["time"] = 45.0
	var v4_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	v4_file.store_string(JSON.stringify(v4_save))
	v4_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q53 migration: v0.4.0-shape save boots to the title")
	_check(SaveManager.new().get_unlocked_level() == 4, "Q53 migration: unlocked_level preserved at 4")
	var mig_best6: Dictionary = SaveManager.new().get_best_for("level_6")
	_check(float(mig_best6.get("time", -1.0)) == 0.0 and int(mig_best6.get("shards", -1)) == 0,
		"Q53 migration: bests gains level_6 defaults (zeros)")
	_check(SaveManager.new().get_rank("level_15") == "", "Q53 migration: ranks gains level_15 empty")
	var saved_text: String = FileAccess.get_file_as_string("user://shiftworlds.save.v1")
	_check(saved_text.contains("level_15"), "Q53 migration: repair persisted to disk")
	var garbage_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	garbage_file.store_string("NOT JSON {{{ garbage bytes !!!")
	garbage_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q53 corrupt: garbage save boots to the title")
	_check(SaveManager.new().get_unlocked_level() == 1, "Q53 corrupt: unlocked_level resets to 1")
	_check(SaveManager.new().get_best_for("level_15").has("time"),
		"Q53 corrupt: repaired save includes level_15")

	# ============================================================ E. Q54 live L6 win (fresh L6 run)
	_delete_save()
	main = await _boot_level(6)
	_check(main != null and main.state == 0, "Q54 setup: Level 6 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q54 setup: PLAY drops into Level 6")
	player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._par_time == 165.0, "Q54 setup: Level 6 par is 165.0")
	_check(main._shards_total == 9, "Q54 setup: Level 6 has 9 shards")
	# (1) Gap jump x=7-11 (5 wide).
	_check(await _l6_gap_jump(main), "Q54 win: jump clears the 5-wide gap at x=7-11 (tile x=%d)" % player.get_tile_pos().x)
	_check(player.alive, "Q54 win: alive after the gap jump")
	for i in 5:
		await process_frame
	_check(world.get_checkpoint_position() == Vector2(400, 432),
		"Q54 win: landing past the gap triggers the [12,13] checkpoint")
	# (2) Wall at x=15 + Void gate pass.
	_check(await _l6_gate_pass(main), "Q54 win: Void gate pass gets the player past the wall (x=%0.0f)" % player.global_position.x)
	# (3) Back in the Overworld, walk the open floor to the Rift Gate.
	_check(await _flip(world, "overworld"), "Q54 setup: shift back to the Overworld")
	_park_chasers(main)
	Input.action_press("move_right")
	var won_l6 := false
	for i in 240:
		await physics_frame
		if main.state == 2:
			won_l6 = true
			break
	Input.action_release("move_right")
	_check(won_l6, "Q54 win: walking the Overworld floor into the Rift Gate wins Level 6")
	_check(main.state == 2, "Q54 win: Level 6 won via the intended route")

	# ============================================================ F. Q55 new-level scene structure
	var want := {
		6: {"par": 165.0, "shards": 9, "chasers": 1, "gates": 1, "platforms": 0},
		7: {"par": 180.0, "shards": 9, "chasers": 2, "gates": 0, "platforms": 1},
		8: {"par": 195.0, "shards": 9, "chasers": 1, "gates": 1, "platforms": 0},
		9: {"par": 210.0, "shards": 9, "chasers": 2, "gates": 1, "platforms": 2},
		10: {"par": 225.0, "shards": 9, "chasers": 2, "gates": 1, "platforms": 2},
		11: {"par": 240.0, "shards": 9, "chasers": 2, "gates": 1, "platforms": 0},
		12: {"par": 255.0, "shards": 9, "chasers": 1, "gates": 1, "platforms": 2},
		13: {"par": 270.0, "shards": 9, "chasers": 2, "gates": 2, "platforms": 1},
		14: {"par": 285.0, "shards": 9, "chasers": 2, "gates": 1, "platforms": 2},
		15: {"par": 300.0, "shards": 11, "chasers": 2, "gates": 1, "platforms": 2},
	}
	for lv in range(6, 16):
		Main.selected_level = lv
		var packed := load("res://scenes/level_%d.tscn" % lv) as PackedScene
		_check(packed != null, "Q55 L%d: scene loads" % lv)
		if packed == null:
			continue
		var inst = packed.instantiate()
		root.add_child(inst)
		await process_frame
		await process_frame
		var w = want[lv]
		_check(inst.get_node("World/WorldManager").level_index == lv - 1,
			"Q55 L%d: WorldManager level_index is %d" % [lv, lv - 1])
		_check(inst.get_node("World/WorldManager").get_par() == float(w["par"]),
			"Q55 L%d: par is %.1f" % [lv, float(w["par"])])
		_check(inst._shards_total == int(w["shards"]),
			"Q55 L%d: %d shards" % [lv, int(w["shards"])])
		var ow_n := 0
		var uw_n := 0
		var void_n := 0
		for s in inst._shards:
			if s.world == "overworld":
				ow_n += 1
			elif s.world == "underworld":
				uw_n += 1
			elif s.world == "void":
				void_n += 1
		var want_split := [3, 3, 3] if lv < 15 else [4, 4, 3]
		_check(ow_n == want_split[0] and uw_n == want_split[1] and void_n == want_split[2],
			"Q55 L%d: shards split %d/%d/%d by world" % [lv, ow_n, uw_n, void_n])
		_check(inst._chasers.size() == int(w["chasers"]),
			"Q55 L%d: %d chasers" % [lv, int(w["chasers"])])
		_check(inst._gates.size() == int(w["gates"]),
			"Q55 L%d: %d timed gates" % [lv, int(w["gates"])])
		_check(inst._platforms.size() == int(w["platforms"]),
			"Q55 L%d: %d platforms" % [lv, int(w["platforms"])])
		_check(inst.get_node("World/Gate").position == Vector2(912, 432),
			"Q55 L%d: Rift Gate at [28,13] (912,432)" % lv)
		_check(inst.get_node("World/Player").position == Vector2(80, 432),
			"Q55 L%d: Player spawns at [2,13] (80,432)" % lv)
		inst.queue_free()
		await process_frame
		await process_frame

	_delete_save()

	print("M4 LEVELS BATTERY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
