extends SceneTree

# SHIFTWORLDS Q12–Q22 battery through the REAL boot (main.tscn as the
# current scene, driven like a player: real title buttons, real Input
# actions, real scene reloads for REPLAY / NEXT).
# Run: godot --headless --script res://tests/q12_q22_battery.gd
# Prints Q12 Q22 BATTERY: X/Y PASS and quits with 0 on green.
# NOTE: web-export console errors + 60fps are parent-side (headless
# Chromium); this battery covers the headless half + Q11 restart timing
# and REPLAY-per-level. Audio audibility also needs a human ear: the
# battery asserts the Void loop is playing at 0 dB with the others
# silent, which is the headless proxy, not a listen check.
# NOTE: the L3 float ride is proven by boarding + a live carry + a
# mid-air-shift jump-off past the pit. A full 5.6s ride to waypoint B
# cannot be the win path: the Void meter only lasts 4.0s, so the design
# REQUIRES jumping off early — the battery proves that path instead.

var _pass := 0
var _fail := 0
var _ticks := 0
var _telegraphs := 0
var _cp_toast: String = ""
var _cp_main: Node = null


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _note(text: String) -> void:
	print("  NOTE ", text)


func _on_tick() -> void:
	_ticks += 1


func _on_telegraph() -> void:
	_telegraphs += 1


# M3-P0b pass-over (spec 3.4): the checkpoint fires the moment the player
# passes it (x >= cp.x, |dy| <= 1), which can be mid-flight — and a later
# toast (e.g. the OW shard at [26,12] on the L2 jump-off) overwrites the
# label before a scripted walk-back reads it. Capture the label text at
# the instant checkpoint_reached fires instead: Main's handler is
# connected first (at boot), so this runs right after it sets the toast.
func _on_checkpoint_toast() -> void:
	if _cp_main != null:
		_cp_toast = (_cp_main.get_node("UI/ToastLabel") as Label).text


func _delete_save() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")


## Sends a real SHIFT press through the engine input queue and waits until
## the world actually flips to want_name (or 40 frames pass). Same
## parse_input_event + poll pattern as the Q0–Q11 battery: the press is
## processed in the next iteration's input phase, before _process.
func _flip(world, want_name: String) -> bool:
	# Cycle the world ring until the target is reached. A single press
	# advances one step (OW->UW->Void->OW on L3), so a non-adjacent target
	# takes 2 presses; keep pressing while the world is still moving.
	# The poll is 25 frames (past the 0.25s crossfade) so a press that
	# lands is not mistaken for a lost one. Cap at 6 presses: with an
	# empty meter a flip to UW/Void cannot stick (forced shift home) and
	# no amount of pressing will reach it — that is a caller refill bug,
	# not a flip failure.
	for attempt in 6:
		if world.get_active_world_name() == want_name:
			return true
		var press := InputEventAction.new()
		press.action = "shift"
		press.pressed = true
		Input.parse_input_event(press)
		for i in 25:
			await process_frame
			if world.get_active_world_name() == want_name:
				_release_shift()
				return true
		_release_shift()
		await process_frame
	_release_shift()
	return world.get_active_world_name() == want_name


func _release_shift() -> void:
	var release := InputEventAction.new()
	release.action = "shift"
	release.pressed = false
	Input.parse_input_event(release)


func _wait_shards(main, want: int, max_frames: int = 30) -> bool:
	for i in max_frames:
		if main._shards_collected == want:
			return true
		await physics_frame
	return main._shards_collected == want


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


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ============================================================ A. Q21 title locks (fresh save)
	var main = await _boot_level(1)
	_check(main != null, "Q21 boot: Level 1 boots to the title")
	if main == null:
		print("Q12 Q22 BATTERY: 0/1 PASS")
		quit(1)
		return
	_check(main.state == 0, "Q21 title: TITLE state on a fresh save")
	var hud = main.get_node("UI")
	_check(hud._level_buttons.size() == 15, "Q21 title: 15 level buttons")
	_check(not hud._level_buttons[0].disabled, "Q21 title: Level 1 button enabled")
	_check(hud._level_buttons[1].disabled, "Q21 title: Level 2 button locked until L1 is won")
	_check(hud._level_buttons[2].disabled, "Q21 title: Level 3 button locked until L2 is won")
	_check(hud._level_buttons[3].disabled, "Q21 title: Level 4 button locked until L3 is won")
	_check(hud._level_buttons[4].disabled, "Q21 title: Level 5 button locked until L4 is won")
	for i in range(5, 15):
		_check(hud._level_buttons[i].disabled, "Q21 title: Level %d button locked on a fresh save" % (i + 1))
		_check(hud._level_info_labels[i].text == "LOCKED", "Q21 title: locked Level %d row reads LOCKED" % (i + 1))
	_check(hud._level_info_labels[1].text == "LOCKED", "Q21 title: locked Level 2 row reads LOCKED")
	_check(hud._level_info_labels[2].text == "LOCKED", "Q21 title: locked Level 3 row reads LOCKED")
	_check(hud._level_info_labels[3].text == "LOCKED", "Q21 title: locked Level 4 row reads LOCKED")
	_check(hud._level_info_labels[4].text == "LOCKED", "Q21 title: locked Level 5 row reads LOCKED")
	_check(hud.get_node("TitleScreen/BestLabel").text == "NO RUNS YET",
		"Q21 title: best line NO RUNS YET on a fresh save")
	_check(hud.get_node("TitleScreen/MissionLine_1").text == "Shadow Collector — --",
		"Q20 title: mission line 1 reads Shadow Collector — --")
	_check(hud.get_node("TitleScreen/MissionLine_2").text == "Clean Run — --",
		"Q20 title: mission line 2 reads Clean Run — --")
	_check(hud.get_node("TitleScreen/MissionLine_3").text == "Beat the Clock — --",
		"Q20 title: mission line 3 reads Beat the Clock — --")
	var world1 = main.get_node("World/WorldManager")
	_check(world1.get_worlds().size() == 2, "Q12: Level 1 stays 2-world (no Void)")
	# Locked button cannot start its level: click it, then click PLAY as
	# the positive control that synthetic clicks reach the HUD at all.
	var sel_before: int = Main.selected_level
	var main_before = main
	var btn2: Button = hud._level_buttons[1]
	_click_at(btn2.get_global_rect().get_center())
	var locked_click_noop: bool = Main.selected_level == sel_before and _current_main() == main_before and main.state == 0
	var play_btn: Button = hud.get_node("TitleScreen/PlayButton")
	_click_at(play_btn.get_global_rect().get_center())
	var clicks_work: bool = main.state == 1
	if clicks_work:
		_check(locked_click_noop, "Q21 locked: clicking locked Level 2 starts nothing (PLAY click proves clicks land)")
	else:
		_note("synthetic mouse clicks do not reach HUD buttons headless; locked-button proof rests on disabled + LOCKED")
		main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
		await process_frame
	_check(main.state == 1, "Q21 title: PLAY drops straight into live play")

	var player = main.get_node("World/Player")
	var world = world1

	# ============================================================ B. L1 win: bronze + Beat the Clock + unlock
	var l1_best_before: Dictionary = SaveManager.new().get_best_for("level_1")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q8/L1 win: entering the Rift Gate wins")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Q19 ranks: finish alone -> BRONZE")
	_check(main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Q19 ranks: NEW BEST RANK! shows on a first-ever rank")
	_check(main.get_node("UI/ToastLabel").text == "MISSION COMPLETE: Beat the Clock",
		"Q20 missions: L1 win under 60s completes Beat the Clock (real win path)")
	_check(bool(SaveManager.new().get_missions().get("beat_par_1", false)),
		"Q20 missions: Beat the Clock persisted after the win")
	_check(float(SaveManager.new().get_best_for("level_1").get("time", 0.0)) > 0.0,
		"Q18 bests: winning L1 writes bests[level_1]")
	_check(SaveManager.new().get_unlocked_level() == 2,
		"Q18 unlocks: winning L1 unlocks Level 2")
	_check(SaveManager.new().get_rank("level_1") == "bronze",
		"Q19 ranks: stored rank for Level 1 is bronze after the win")

	# ============================================================ Q21 NEXT L1 -> L2
	var t0: int = Time.get_ticks_msec()
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	for i in 10:
		await process_frame
	var main2 = _current_main()
	var next_ms: int = Time.get_ticks_msec() - t0
	_check(main2 != null and main2 != main, "Q21 NEXT: Level 1 win NEXT loads Level 2")
	_check(main2.state == 1, "Q21 NEXT: Level 2 loads straight into PLAY (auto-start)")
	_check(main2._par_time == 75.0, "Q21 NEXT: Level 2 par is 75.0")
	_check(main2._shards_total == 5, "Q21 NEXT: Level 2 has 5 shards")
	_check(next_ms < 1000, "Q11 restart: NEXT reload-to-play in %dms (<1s)" % next_ms)
	main = main2
	var world2 = main.get_node("World/WorldManager")
	_check(world2.get_worlds().size() == 2, "Q12: Level 2 stays 2-world (no Void)")
	_check(main._elapsed < 0.5, "Q21 NEXT: fresh Level 2 run starts with elapsed ~0")
	player = main.get_node("World/Player")
	world = world2
	var hud2 = main.get_node("UI")
	var plat2: MovingPlatform = main._platforms[0]
	var reg2: Chaser = null
	var cross2: Chaser = null
	for c in main._chasers:
		if c.crossing:
			cross2 = c
		else:
			reg2 = c
	_check(reg2 != null and cross2 != null, "Q17 setup: Level 2 has one regular + one crossing chaser")
	_check(not cross2.is_active, "Q17 setup: crossing chaser dormant at boot (wake_x 21)")

	# ============================================================ C. Q16 moving platform (full ride)
	# Capture the checkpoint toast at fire time (see _on_checkpoint_toast):
	# pass-over fires mid-flight on the jump-off, before the walk-back.
	_cp_main = main
	_cp_toast = ""
	world2.checkpoint_reached.connect(_on_checkpoint_toast)
	# Wait for the platform near waypoint A, then drop the player on it.
	var waited := 0
	while (plat2.global_position.x > 520.0 or plat2.constant_linear_velocity.x <= 0.0) and waited < 400:
		await physics_frame
		waited += 1
	player.global_position = Vector2(plat2.global_position.x, 350.0)
	var landed := false
	for i in 60:
		await physics_frame
		# The first check after a teleport can read a stale is_on_floor
		# (pre-teleport); require the player to have actually fallen off
		# the teleport height before trusting it.
		if player.global_position.y > 352.0 and player.is_on_floor() and player.global_position.y < 400.0:
			landed = true
			break
	_check(landed, "Q16 platform: player lands ON the L2 platform (not the floor below)")
	var ride_start_x: float = player.global_position.x
	_check(absf(plat2.constant_linear_velocity.x - 40.0) < 1.0,
		"Q16 platform: drives at 40 px/s (vx=%0.1f)" % plat2.constant_linear_velocity.x)
	# Full ride A -> B: 224px at 40 px/s (~5.6s). Sample the bob-free y.
	var ride_ok := false
	for i in 400:
		await physics_frame
		if plat2.global_position.x >= 686.0:
			ride_ok = true
			break
	_check(ride_ok, "Q16 platform: reaches waypoint B (tile 21)")
	_check(player.global_position.x > ride_start_x + 150.0,
		"Q16 platform: carries the player across the 5-wide pit (+%0.0fpx)" % (player.global_position.x - ride_start_x))
	_check(player.is_on_floor() and player.global_position.y < 400.0,
		"Q16 platform: player still riding at B")
	# The ride loop breaks the moment x >= 686, up to one step before the
	# arrival branch sets the dwell timer: poll for it instead.
	var dwell_ok := false
	for i in 30:
		await physics_frame
		if plat2._wait_left > 0.3:
			dwell_ok = true
			break
	_check(dwell_ok, "Q16 platform: dwells 0.5s at the end (wait %0.2fs)" % plat2._wait_left)
	# Ping-pong: after the dwell it heads back to A (never teleports).
	for i in 60:
		await physics_frame
		if plat2._direction == -1:
			break
	_check(plat2._direction == -1 and plat2._target_index == 0,
		"Q16 platform: reverses at B (ping-pong, target back to A)")
	# Jump right off the platform past the pit. The arc takes ~0.83s, so
	# the window is 60 frames, not 40. The jump overshoots the checkpoint
	# tile [22,13] (it lands around tile 25): walk back left onto it, the
	# way a real player would — the checkpoint only triggers on the exact
	# tile. Park the crossing chaser first so it cannot catch the player
	# during the walk-back.
	Input.action_press("move_right")
	Input.action_press("jump")
	var landed_c := false
	for i in 60:
		await physics_frame
		if player.is_on_floor() and player.global_position.y > 400.0:
			landed_c = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check(landed_c and player.get_tile_pos().x >= 22,
		"Q16 platform: jump off the platform lands past the pit (tile x=%d)" % player.get_tile_pos().x)
	cross2.global_position = Vector2(80, 200)
	cross2._cross_timer = 0.0
	Input.action_press("move_left")
	var cp_ok := false
	for i in 60:
		await physics_frame
		if world2.get_checkpoint_position() == Vector2(720, 432):
			cp_ok = true
			break
	Input.action_release("move_left")
	_check(cp_ok, "Q16 platform: walking back left reaches the checkpoint tile [22,13]")
	_check(_cp_toast == "CHECKPOINT!",
		"Q16 platform: reaching tile [22,13] toasts CHECKPOINT!")
	_check(world2.get_checkpoint_position() == Vector2(720, 432),
		"Q16 platform: checkpoint is now the mid-level one [22,13]")

	# Q16 ghost: platform is solid only in the Overworld.
	_check(await _flip(world2, "underworld"), "Q16 setup: shift to the Underworld")
	_check(absf(plat2.modulate.a - 0.35) < 0.01, "Q16 platform: ghosted 35% in the Underworld")
	_check(plat2._collision.disabled, "Q16 platform: non-solid in the Underworld")
	_check(await _flip(world2, "overworld"), "Q16 setup: shift back to the Overworld")
	_check(absf(plat2.modulate.a - 1.0) < 0.01, "Q16 platform: solid again back in the Overworld")
	_check(not plat2._collision.disabled, "Q16 platform: collision back on in the Overworld")
	# Q16 UW bridge: the Underworld floor is a valid route for the first
	# half of the pit (x=16-17). The regular chaser froze in the Overworld
	# on the flip back; wait it out (it gives up after 3s) — and prove the
	# crossing chaser does NOT give up in the same window (Q17).
	await create_timer(3.6).timeout
	await create_timer(0.6).timeout
	_check(not is_instance_valid(reg2) or reg2._fading,
		"Q7 chaser: regular chaser despawns after 3s in the Overworld")
	_check(cross2.is_active, "Q17 chaser: crossing chaser NEVER fades after 3s in the Overworld")
	_check(await _flip(world2, "underworld"), "Q16 setup: shift to the Underworld for the bridge walk")
	player.global_position = Vector2(400, 432)
	await physics_frame
	Input.action_press("move_right")
	for i in 45:
		await physics_frame
	Input.action_release("move_right")
	_check(player.global_position.x >= 540.0 and player.is_on_floor(),
		"Q16 platform: UW bridge carries the player across the pit's first half (x=%0.0f)" % player.global_position.x)
	_check(await _flip(world2, "overworld"), "Q16 setup: shift back to the Overworld")

	# ============================================================ D. Q17 crossing chaser (L2)
	_check(cross2.is_active, "Q17 chaser: woke when the player crossed tile x>=21")
	_check(cross2.visible, "Q17 chaser: visible after waking")
	# Telegraph: 1.0s before the 6.0s cross (manual drive, same as P1 smoke).
	# Reset the telegraph latch first: the chaser has been live through
	# section C, so it may already have telegraphed (and latched) in real
	# time — without the reset the manual drive would see no new telegraph.
	cross2.set_process(false)
	_telegraphs = 0
	cross2.cross_telegraph.connect(_on_telegraph)
	cross2._cross_timer = 4.9
	cross2._telegraphed = false
	cross2._flash_time = 0.0
	cross2._process_crossing(0.2)
	_check(_telegraphs == 1, "Q17 chaser: telegraphs exactly 1.0s before crossing")
	_check(main.get_node("UI/ToastLabel").text == "IT CROSSES!",
		"Q17 chaser: telegraph toasts IT CROSSES!")
	_check(cross2.current_world == "overworld", "Q17 chaser: still in the Overworld during the telegraph")
	cross2._cross_timer = 4.9
	cross2._process_crossing(1.1)
	_check(cross2.current_world == "underworld", "Q17 chaser: crosses worlds on the 6.0s interval")
	# Drift 60 px/s (manual drive, player far away).
	cross2.global_position = Vector2(400, 432)
	player.global_position = Vector2(720, 432)
	await physics_frame
	var d_before: float = cross2.global_position.distance_to(player.global_position)
	cross2._cross_timer = 0.0
	cross2._process_crossing(1.0)
	var d_after: float = cross2.global_position.distance_to(player.global_position)
	_check(d_before - d_after > 50.0 and d_before - d_after < 70.0,
		"Q17 chaser: drifts 60 px/s toward the player (%0.0fpx in 1.0s)" % (d_before - d_after))
	# Lethal only in its current world.
	cross2.current_world = "underworld"
	cross2._cross_timer = 0.0
	cross2.sync_to_world("overworld")
	_check(not cross2.monitoring, "Q17 chaser: non-lethal outside its world (monitoring off)")
	var deaths_before: int = main._deaths
	cross2.global_position = player.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._deaths == deaths_before,
		"Q17 chaser: touch in the other world does nothing (deaths %d)" % main._deaths)
	cross2.current_world = "overworld"
	cross2._cross_timer = 0.0
	cross2.sync_to_world("overworld")
	_check(cross2.monitoring, "Q17 chaser: lethal in its world (monitoring on)")
	cross2.global_position = player.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._deaths == deaths_before + 1, "Q17 chaser: touch in its world kills (deaths %d)" % main._deaths)
	_check(main.get_node("UI/ToastLabel").text == "CAUGHT!",
		"Q17 chaser: touch toasts CAUGHT!")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(720, 432),
		"Q17 chaser: respawn at the current checkpoint [22,13] after the catch")
	cross2.set_process(true)
	# Never freezes or fades, even when told to.
	cross2.freeze()
	cross2.fade_out()
	_check(cross2.is_active and cross2.visible, "Q17 chaser: freeze/fade are no-ops on a crossing chaser")
	# Park both chasers far away so the gold run is not ambushed (the
	# regular chaser is gone already; the crossing one drifts at 60 px/s
	# from (80,200) and cannot reach the player during the run).
	cross2.global_position = Vector2(80, 200)
	cross2._cross_timer = 0.0

	# ============================================================ E. Q20 negative: deliberate phase crash
	# Freeze the L2 platform over the UW wall column (tile x=18) and flip
	# into the Underworld while standing on it. Only the UW wall column
	# x=18 rows 10-13 can crash on L2: every OW floor tile is "." in row 13.
	var waited_e := 0
	while absf(plat2.global_position.x - 592.0) > 20.0 and waited_e < 500:
		await physics_frame
		waited_e += 1
	_check(absf(plat2.global_position.x - 592.0) <= 20.0,
		"Q20 setup: platform parked over the UW wall column (x=%0.0f)" % plat2.global_position.x)
	plat2.speed = 0.0
	# Teleport to exactly x=592 (tile 18) so the crash tile is certain even
	# though the platform froze up to 20px off-centre (it is 96px wide).
	player.global_position = Vector2(592.0, 350.0)
	var landed_e := false
	for i in 60:
		await physics_frame
		# Require the player to have actually fallen off the teleport
		# height: the first check can read a stale is_on_floor.
		if player.global_position.y > 352.0 and player.is_on_floor() and player.global_position.y < 400.0:
			landed_e = true
			break
	_check(landed_e, "Q20 setup: player standing on the frozen platform over tile x=18")
	var deaths_e: int = main._deaths
	_check(await _flip(world2, "underworld"), "Q20 setup: shift into the Underworld on the platform")
	_check(main._phase_crashes == 1, "Q5/Q20 crash: shifting into the UW wall counts a phase crash (%d)" % main._phase_crashes)
	_check(main._deaths == deaths_e + 1, "Q5/Q20 crash: the crash kills (deaths %d)" % main._deaths)
	_check(main.get_node("UI/ToastLabel").text == "PHASE CRASH!", "Q5/Q20 crash: toast says PHASE CRASH!")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(720, 432),
		"Q17 crash: respawn at the current checkpoint [22,13] after the crash")
	_check(world2.get_active_world_name() == "overworld", "Q17 crash: back in the Overworld after the crash")
	_check(absf(world2.meter - 100.0) < 0.01, "Q17 crash: meter refilled to 100 after the crash")
	plat2.speed = 40.0
	# Win with the crash on the record: Clean Run must NOT complete, and
	# the run rank is bronze (0 shards) — but it IS the first-ever L2 rank,
	# so NEW BEST RANK! still shows.
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q20 negative: entering the Rift Gate wins after the crash")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Q20 negative: crash run with 0 shards ranks BRONZE")
	_check(main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Q20 negative: NEW BEST RANK! shows on the first-ever L2 rank")
	_check(not bool(SaveManager.new().get_missions().get("clean_run_2", false)),
		"Q20 missions: a crashed L2 win does NOT complete Clean Run")
	_check(SaveManager.new().get_rank("level_2") == "bronze",
		"Q19 ranks: stored rank for Level 2 is bronze after the crash run")
	_check(SaveManager.new().get_unlocked_level() == 3,
		"Q18 unlocks: winning L2 unlocks Level 3 even with a crash")

	# ============================================================ F. Gold run: all 5 shards, 0 crashes
	# Re-capture the L1 best now (after the L1 win) so P can prove the L2/L3
	# wins leave it untouched. (Declared in section B.)
	l1_best_before = SaveManager.new().get_best_for("level_1")
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_f = await _wait_new_main(main)
	_check(main_f != null and main_f != main, "Q21 REPLAY: L2 reloads for a fresh run")
	_check(main_f.state == 1, "Q21 REPLAY: fresh L2 run starts in PLAY")
	_check(main_f._elapsed < 0.5, "Q11 REPLAY: fresh L2 run starts with elapsed ~0")
	_check(main_f._phase_crashes == 0 and main_f._shards_collected == 0,
		"Q21 REPLAY: crashes + shards reset on REPLAY")
	main = main_f
	world = main.get_node("World/WorldManager")
	player = main.get_node("World/Player")
	var reg_f: Chaser = null
	var cross_f: Chaser = null
	for c in main._chasers:
		if c.crossing:
			cross_f = c
		else:
			reg_f = c
	# Park both chasers far away before the first Underworld entry so the
	# run is not ambushed (they activate at their parked spot).
	reg_f.global_position = Vector2(80, 200)
	cross_f.global_position = Vector2(80, 200)
	cross_f._cross_timer = 0.0
	player.global_position = Vector2(176, 400)
	_check(await _wait_shards(main, 1), "Q19 gold: OW shard [5,12] collects")
	player.global_position = Vector2(432, 400)
	_check(await _wait_shards(main, 2), "Q19 gold: OW shard [13,12] collects")
	_check(await _flip(world, "underworld"), "Q19 gold: shift to the Underworld for the UW shards")
	player.global_position = Vector2(528, 400)
	_check(await _wait_shards(main, 3), "Q19 gold: UW shard [16,12] collects")
	player.global_position = Vector2(784, 400)
	_check(await _wait_shards(main, 4), "Q19 gold: UW shard [24,12] collects")
	_check(await _flip(world, "overworld"), "Q19 gold: shift back to the Overworld")
	player.global_position = Vector2(848, 400)
	_check(await _wait_shards(main, 5), "Q19 gold: OW shard [26,12] collects")
	_check(main._phase_crashes == 0, "Q20 gold: zero phase crashes on the gold run")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q19 gold: entering the Rift Gate wins")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: PLATINUM",
		"Q19 ranks: all shards + under par + 0 deaths -> PLATINUM (Day 3 rank)")
	_check(main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Q19 ranks: NEW BEST RANK! shows on the gold run")
	# The mission toast fires first, but the Day 3 lantern toast fires
	# last and overwrites it: this deathless all-shards run earns
	# Platinum, unlocking ghost outright (run started at gold). The
	# mission itself is proven by the persistence check right below.
	_check(main.get_node("UI/ToastLabel").text == "NEW LANTERN: GHOST!",
		"Q20 missions: gold L2 run completes Clean Run (real win path, lantern toast last)")
	_check(bool(SaveManager.new().get_missions().get("clean_run_2", false)),
		"Q20 missions: Clean Run persisted after the win")
	_check(SaveManager.new().get_rank("level_2") == "platinum",
		"Q19 ranks: stored rank for Level 2 is platinum")
	_check(SaveManager.new().get_unlocked_level() == 3,
		"Q18 unlocks: winning L2 unlocks Level 3")
	var l2_best_gold: Dictionary = SaveManager.new().get_best_for("level_2")
	_check(float(l2_best_gold.get("time", 0.0)) > 0.0 and float(l2_best_gold.get("time", 0.0)) < 75.0,
		"Q18 bests: gold L2 best is under par (t=%0.1fs)" % float(l2_best_gold.get("time", 0.0)))
	_check(is_equal_approx(float(SaveManager.new().get_best_for("level_1").get("time", 0.0)), float(l1_best_before.get("time", 0.0))),
		"Q18 bests: L2 win leaves bests[level_1] untouched")

	# ============================================================ G. Bronze replay never lowers the rank
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_g = await _wait_new_main(main)
	_check(main_g != null and main_g != main, "Q21 REPLAY: gold win REPLAY reloads L2")
	_check(main_g.state == 1 and main_g._elapsed < 0.5, "Q21 REPLAY: bronze replay starts fresh in PLAY")
	main = main_g
	world = main.get_node("World/WorldManager")
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q19 bronze: replay win with 0 shards")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Q19 ranks: finish with 0 shards -> BRONZE")
	_check(not main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Q19 ranks: NEW BEST RANK! hidden when the run rank is worse than stored platinum")
	_check(SaveManager.new().get_rank("level_2") == "platinum",
		"Q19 ranks: stored rank stays platinum after a bronze replay")
	var l2_best_after_bronze: Dictionary = SaveManager.new().get_best_for("level_2")
	_check(float(l2_best_after_bronze.get("time", 0.0)) > 0.0
		and float(l2_best_after_bronze.get("time", 0.0)) <= float(l2_best_gold.get("time", 0.0)),
		"Q18 bests: faster bronze replay may improve the best time, never worsen it (t=%0.1fs)" % float(l2_best_after_bronze.get("time", 0.0)))

	# ============================================================ H. Par-exact silver; slower run never overwrites the best
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_h = await _wait_new_main(main)
	_check(main_h != null and main_h != main, "Q21 REPLAY: bronze win REPLAY reloads L2 again")
	main = main_h
	world = main.get_node("World/WorldManager")
	player = main.get_node("World/Player")
	var reg_h: Chaser = null
	var cross_h: Chaser = null
	for c in main._chasers:
		if c.crossing:
			cross_h = c
		else:
			reg_h = c
	reg_h.global_position = Vector2(80, 200)
	cross_h.global_position = Vector2(80, 200)
	cross_h._cross_timer = 0.0
	player.global_position = Vector2(176, 400)
	_check(await _wait_shards(main, 1), "Q19 silver: OW shard [5,12] collects")
	player.global_position = Vector2(432, 400)
	_check(await _wait_shards(main, 2), "Q19 silver: OW shard [13,12] collects")
	_check(await _flip(world, "underworld"), "Q19 silver: shift to the Underworld")
	player.global_position = Vector2(528, 400)
	_check(await _wait_shards(main, 3), "Q19 silver: UW shard [16,12] collects")
	player.global_position = Vector2(784, 400)
	_check(await _wait_shards(main, 4), "Q19 silver: UW shard [24,12] collects")
	_check(await _flip(world, "overworld"), "Q19 silver: shift back to the Overworld")
	player.global_position = Vector2(848, 400)
	_check(await _wait_shards(main, 5), "Q19 silver: OW shard [26,12] collects")
	var l2_best_before_h: Dictionary = SaveManager.new().get_best_for("level_2")
	# Par-exact: time == par is NOT gold (gold needs strictly under par).
	main._elapsed = 75.0
	main._on_win()
	_check(main.state == 2, "Q19 silver: direct _on_win reaches WIN")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: SILVER",
		"Q19 ranks: all shards at exactly par -> SILVER, not GOLD")
	_check(not main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Q19 ranks: NEW BEST RANK! hidden when the run rank is worse than stored platinum")
	_check(SaveManager.new().get_rank("level_2") == "platinum",
		"Q19 ranks: stored rank still platinum after a silver run")
	var l2_best_after_h: Dictionary = SaveManager.new().get_best_for("level_2")
	_check(is_equal_approx(float(l2_best_after_h.get("time", 0.0)), float(l2_best_before_h.get("time", 0.0))),
		"Q18 bests: a slower (75.0s) replay does not overwrite the faster best (t=%0.1fs)" % float(l2_best_after_h.get("time", 0.0)))

	# ============================================================ I. Q21 NEXT L2 -> L3
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var main_i = await _wait_new_main(main)
	_check(main_i != null and main_i != main, "Q21 NEXT: Level 2 win NEXT loads Level 3")
	_check(main_i.state == 1, "Q21 NEXT: Level 3 loads straight into PLAY (auto-start)")
	_check(main_i._par_time == 90.0, "Q21 NEXT: Level 3 par is 90.0")
	_check(main_i._shards_total == 7, "Q21 NEXT: Level 3 has 7 shards")
	_check(main_i._elapsed < 0.5, "Q21 NEXT: fresh Level 3 run starts with elapsed ~0")
	main = main_i
	world = main.get_node("World/WorldManager")
	player = main.get_node("World/Player")
	_check(world.get_worlds() == ["overworld", "underworld", "void"],
		"Q12: Level 3 cycles 3 worlds (OW/UW/Void)")
	_check(main.get_node_or_null("World/VoidLayer") != null, "Q12: Level 3 has a VoidLayer")
	_check(main._platforms.size() == 1 and main._gates.size() == 1,
		"Q14/Q15 setup: L3 has 1 float platform + 1 timed gate")

	# ============================================================ J. Q12 Void cycle + Void audio + HUD
	var hud3 = main.get_node("UI")
	var audio3 = main.get_node("Audio")
	var plat3: MovingPlatform = main._platforms[0]
	var gate3: TimedGate = main._gates[0]
	var reg3: Chaser = null
	var cross3: Chaser = null
	for c in main._chasers:
		if c.crossing:
			cross3 = c
		else:
			reg3 = c
	_check(reg3 != null and cross3 != null, "Q17 setup: Level 3 has one regular + one crossing chaser")
	_check(cross3.cross_worlds == ["overworld", "underworld", "void"],
		"Q17 setup: L3 crossing chaser cycles 3 worlds")
	_check(not cross3.is_active, "Q17 setup: L3 crossing chaser dormant at boot (wake_x 20)")
	_check(WorldManager.CROSSFADE_TIME <= 0.3, "Q12: crossfade is 0.25s (<= 0.3s)")
	# Park the regular chaser far above the spawn before the first UW entry
	# so it cannot reach the player during the cycle.
	reg3.global_position = Vector2(80, 200)
	# OW baseline: gold meter, OVERWORLD word.
	_check(hud3.get_node("PlayBar/WorldLabel").text == "OVERWORLD", "Q12 HUD: word OVERWORLD at boot")
	_check(hud3.get_node("PlayBar/MeterBack/MeterFill").color == Color(1.0, 0.847, 0.302, 1.0),
		"Q12 HUD: meter gold in the Overworld")
	# OW -> UW.
	_check(await _flip(world, "underworld"), "Q12 cycle: OW -> UW")
	await create_timer(0.4).timeout
	_check(hud3.get_node("PlayBar/WorldLabel").text == "UNDERWORLD", "Q12 HUD: word UNDERWORLD")
	_check(hud3.get_node("PlayBar/MeterBack/MeterFill").color == Color(0.68, 0.48, 1.0, 1.0),
		"Q12 HUD: meter violet in the Underworld")
	_check(is_equal_approx(audio3._music_shadow.volume_db, 0.0)
		and is_equal_approx(audio3._music_bright.volume_db, -60.0)
		and is_equal_approx(audio3._music_void.volume_db, -60.0),
		"Q12 audio: shadow loop at 0 dB, bright + void silent in the Underworld")
	_check(audio3._music_shadow.playing, "Q12 audio: shadow loop is playing")
	# UW -> Void.
	_check(await _flip(world, "void"), "Q12 cycle: UW -> Void")
	await create_timer(0.4).timeout
	_check(hud3.get_node("PlayBar/WorldLabel").text == "VOID", "Q12 HUD: word VOID")
	_check(hud3.get_node("PlayBar/MeterBack/MeterFill").color == Color(1.0, 0.72, 0.0, 1.0),
		"Q12 HUD: meter deep amber in the Void")
	_check(is_equal_approx(audio3._music_void.volume_db, 0.0)
		and is_equal_approx(audio3._music_bright.volume_db, -60.0)
		and is_equal_approx(audio3._music_shadow.volume_db, -60.0),
		"Q12 audio: Void loop at 0 dB, bright + shadow silent in the Void")
	_check(audio3._music_void.playing, "Q12 audio: Void loop is playing")
	_check(absf(main.get_node("World/VoidLayer").modulate.a - 1.0) < 0.03
		and absf(main.get_node("World/OverworldLayer").modulate.a - 0.35) < 0.03
		and absf(main.get_node("World/UnderworldLayer").modulate.a - 0.35) < 0.03,
		"Q12 layers: Void solid, OW + UW ghosted 35% after the crossfade")
	# Void -> OW.
	_check(await _flip(world, "overworld"), "Q12 cycle: Void -> OW")
	await create_timer(0.4).timeout
	_check(hud3.get_node("PlayBar/WorldLabel").text == "OVERWORLD", "Q12 HUD: word OVERWORLD again")
	_check(is_equal_approx(audio3._music_bright.volume_db, 0.0)
		and is_equal_approx(audio3._music_shadow.volume_db, -60.0)
		and is_equal_approx(audio3._music_void.volume_db, -60.0),
		"Q12 audio: bright loop at 0 dB, shadow + void silent back in the Overworld")
	_check(absf(main.get_node("World/OverworldLayer").modulate.a - 1.0) < 0.03
		and absf(main.get_node("World/UnderworldLayer").modulate.a - 0.35) < 0.03
		and absf(main.get_node("World/VoidLayer").modulate.a - 0.35) < 0.03,
		"Q12 layers: OW solid, UW + Void ghosted 35% after the crossfade")
	# SFX wiring on the live AudioManager: streams exist, and the pool
	# actually plays once the gesture unlock is forced (a real first tap
	# unlocks it; headless has no gesture, so the test forces it).
	_check(audio3._sfx_streams.has("tick") and audio3._sfx_streams.has("cross"),
		"Q12/Q17 audio: tick + cross SFX are pre-rendered on the live AudioManager")
	audio3._unlocked = true
	var sfx_before: int = audio3._sfx_index
	audio3.play_sfx("fanfare")
	_check(audio3._sfx_index != sfx_before and audio3._sfx_players[sfx_before].playing,
		"Q12/Q17 audio: play_sfx drives a pool player (fanfare playing)")
	# The regular chaser froze in the Overworld on the flip back; wait it
	# out (it gives up after 3s) so it cannot threaten the meter tests.
	await create_timer(3.6).timeout
	await create_timer(0.6).timeout
	_check(not is_instance_valid(reg3) or reg3._fading,
		"Q7 chaser: L3 regular chaser despawns after 3s in the Overworld")
	_check(not cross3.is_active, "Q17 setup: L3 crossing chaser still dormant (player never crossed x>=20)")

	# ============================================================ K. Q13 Void meter (manual steps)
	# Refill to exactly 100 first (OW refills 25/s).
	world._process(4.0)
	_check(is_equal_approx(world.meter, 100.0), "Q13 meter: refill in the Overworld caps at 100")
	_check(await _flip(world, "underworld"), "Q13 setup: shift to the Underworld")
	_check(await _flip(world, "void"), "Q13 setup: shift to the Void")
	var deaths_k: int = main._deaths
	world._process(2.0)
	_check(world.meter > 40.0 and world.meter < 55.0,
		"Q13 meter: Void drains 25/s (100 -> ~50 in 2.0s, now %0.1f)" % world.meter)
	world._process(2.0)
	_check(is_equal_approx(world.meter, 0.0), "Q13 meter: Void drains 100 -> 0 in 4.0s")
	_check(world.get_active_world_name() == "overworld",
		"Q13 meter: empty in the Void forces a shift straight to the Overworld")
	_check(player.alive and main._deaths == deaths_k,
		"Q13 meter: forced shift from the Void is not a death")
	_check(main.get_node("UI/ToastLabel").text == "OUT OF SHADOW!",
		"Q13 meter: forced shift toasts OUT OF SHADOW!")
	# Refill in the Overworld only.
	world._process(2.0)
	_check(world.meter > 45.0 and world.meter < 55.0,
		"Q13 meter: Overworld refills 25/s (0 -> ~50 in 2.0s, now %0.1f)" % world.meter)
	# Drains in the Underworld, no refill.
	_check(await _flip(world, "underworld"), "Q13 setup: shift to the Underworld")
	world._process(2.0)
	_check(world.meter > 20.0 and world.meter < 30.0,
		"Q13 meter: Underworld drains 12.5/s (50 -> ~25 in 2.0s, now %0.1f)" % world.meter)
	# Drains in the Void, no refill.
	_check(await _flip(world, "void"), "Q13 setup: shift to the Void")
	world._process(0.5)
	_check(world.meter > 8.0 and world.meter < 17.0,
		"Q13 meter: Void drains, never refills (25 -> ~12.5 in 0.5s, now %0.1f)" % world.meter)
	# Back to the Overworld: full refill.
	_check(await _flip(world, "overworld"), "Q13 setup: shift back to the Overworld")
	world._process(4.0)
	_check(is_equal_approx(world.meter, 100.0), "Q13 meter: full refill in the Overworld")
	# Empty in the Void again, from a full meter.
	_check(await _flip(world, "underworld"), "Q13 setup: shift to the Underworld")
	_check(await _flip(world, "void"), "Q13 setup: shift to the Void")
	world._process(4.0)
	_check(is_equal_approx(world.meter, 0.0) and world.get_active_world_name() == "overworld",
		"Q13 meter: a full Void meter empties in 4.0s and forces home")
	# Empty in the Underworld (M1 behaviour): forced shift, no death.
	# Refill first: with an empty meter the flip to UW cannot stick (the
	# engine forces it straight back to OW before the poll sees UW).
	world._process(4.0)
	_check(is_equal_approx(world.meter, 100.0), "Q13 setup: refilled before the UW drain test")
	_check(await _flip(world, "underworld"), "Q13 setup: shift to the Underworld")
	world._process(8.0)
	_check(is_equal_approx(world.meter, 0.0) and world.get_active_world_name() == "overworld",
		"Q13 meter: a full UW meter empties in 8.0s and forces home")
	_check(player.alive and main._deaths == deaths_k,
		"Q13 meter: forced shift from the Underworld is not a death")

	# ============================================================ L. Q17 L3 crossing chaser: 3-world cycle
	# Capture the checkpoint toast at fire time (see _on_checkpoint_toast):
	# the teleport to (672,432) passes checkpoint [17,13] (x 21 >= 17),
	# so it fires here in section L, long before section M reads the label.
	_cp_main = main
	_cp_toast = ""
	world.checkpoint_reached.connect(_on_checkpoint_toast)
	# Wake it: the player crosses tile x>=20.
	player.global_position = Vector2(672, 432)
	var woke_l := false
	for i in 30:
		await physics_frame
		if cross3.is_active:
			woke_l = true
			break
	_check(woke_l, "Q17 L3: crossing chaser wakes when the player crosses tile x>=20")
	_check(cross3.visible, "Q17 L3: crossing chaser visible after waking")
	# Manual drive (same pattern as L2): telegraph 1.0s before each cross.
	# Reset the telegraph latch first (see section D).
	cross3.set_process(false)
	cross3.global_position = Vector2(400, 432)
	_telegraphs = 0
	cross3.cross_telegraph.connect(_on_telegraph)
	cross3._cross_timer = 4.9
	cross3._telegraphed = false
	cross3._flash_time = 0.0
	cross3._process_crossing(0.2)
	_check(_telegraphs == 1, "Q17 L3: telegraphs exactly 1.0s before crossing")
	_check(main.get_node("UI/ToastLabel").text == "IT CROSSES!", "Q17 L3: telegraph toasts IT CROSSES!")
	_check(cross3.current_world == "overworld", "Q17 L3: still in the Overworld during the telegraph")
	cross3._cross_timer = 4.9
	cross3._process_crossing(1.1)
	_check(cross3.current_world == "underworld", "Q17 L3: crosses OW -> UW on the 6.0s interval")
	cross3._cross_timer = 4.9
	cross3._process_crossing(0.2)
	_check(_telegraphs == 2, "Q17 L3: telegraphs again before the second cross")
	cross3._cross_timer = 4.9
	cross3._process_crossing(1.1)
	_check(cross3.current_world == "void", "Q17 L3: crosses UW -> Void on the 6.0s interval")
	cross3._cross_timer = 4.9
	cross3._process_crossing(0.2)
	_check(_telegraphs == 3, "Q17 L3: telegraphs again before the third cross")
	cross3._cross_timer = 4.9
	cross3._process_crossing(1.1)
	_check(cross3.current_world == "overworld", "Q17 L3: crosses Void -> OW, completing the 3-world cycle")
	cross3.set_process(true)
	cross3.global_position = Vector2(80, 200)
	cross3._cross_timer = 0.0

	# ============================================================ M. Q17 L3 touch: lethal only in its world
	player.global_position = Vector2(560, 432)
	var got_cp_m := false
	for i in 30:
		await process_frame
		if world.get_checkpoint_position() == Vector2(560, 432):
			got_cp_m = true
			break
	_check(got_cp_m, "Q17 L3: reaching tile [17,13] moves the checkpoint there")
	_check(_cp_toast == "CHECKPOINT!", "Q17 L3: reaching [17,13] toasts CHECKPOINT!")
	# Non-lethal outside its world.
	cross3.current_world = "underworld"
	cross3._cross_timer = 0.0
	cross3.sync_to_world("overworld")
	_check(not cross3.monitoring, "Q17 L3: non-lethal outside its world (monitoring off)")
	var deaths_m: int = main._deaths
	cross3.global_position = player.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._deaths == deaths_m, "Q17 L3: touch in the other world does nothing (deaths %d)" % main._deaths)
	# Lethal in its world.
	cross3.current_world = "overworld"
	cross3._cross_timer = 0.0
	cross3.sync_to_world("overworld")
	_check(cross3.monitoring, "Q17 L3: lethal in its world (monitoring on)")
	cross3.global_position = player.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._deaths == deaths_m + 1, "Q17 L3: touch in its world kills (deaths %d)" % main._deaths)
	_check(main.get_node("UI/ToastLabel").text == "CAUGHT!", "Q17 L3: touch toasts CAUGHT!")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(560, 432),
		"Q17 L3: respawn at the current checkpoint [17,13] after the catch")
	cross3.global_position = Vector2(80, 200)
	cross3._cross_timer = 0.0

	# ============================================================ N. Q15 timed gate (live)
	var gate: TimedGate = gate3
	# Blocked in the Overworld.
	player.global_position = Vector2(464, 432)
	await physics_frame
	Input.action_press("move_right")
	for i in 30:
		await physics_frame
	Input.action_release("move_right")
	_check(player.global_position.x < 480.0,
		"Q15 gate: blocks the corridor in the Overworld (x=%0.0f)" % player.global_position.x)
	# Blocked in the Underworld.
	_check(await _flip(world, "underworld"), "Q15 setup: shift to the Underworld")
	player.global_position = Vector2(464, 432)
	await physics_frame
	Input.action_press("move_right")
	for i in 30:
		await physics_frame
	Input.action_release("move_right")
	_check(player.global_position.x < 480.0,
		"Q15 gate: blocks the corridor in the Underworld (x=%0.0f)" % player.global_position.x)
	# Refill before the Void: the walk + tick wait spend ~3.8s of Void meter.
	if world.get_active_world_name() != "overworld":
		_check(await _flip(world, "overworld"), "Q15 setup: shift back to the Overworld")
	world._process(4.0)
	# Opens in the Void: walk through inside the 3.0s window.
	_ticks = 0
	gate.tick.connect(_on_tick)
	_check(await _flip(world, "underworld"), "Q15 setup: shift to the Underworld")
	_check(await _flip(world, "void"), "Q15 setup: shift to the Void")
	await physics_frame
	await physics_frame
	_check(gate._open and gate._collision.disabled, "Q15 gate: open + passable in the Void")
	_check(gate._time_left > 2.8, "Q15 gate: fresh 3.0s window on entering the Void (left %0.2fs)" % gate._time_left)
	Input.action_press("move_right")
	for i in 30:
		await physics_frame
	Input.action_release("move_right")
	_check(player.global_position.x > 512.0,
		"Q15 gate: walk through in the Void window (x=%0.0f)" % player.global_position.x)
	# Countdown ticks: 3 total (open + 2s + 1s), then the gate closes.
	for i in 190:
		await physics_frame
	_check(_ticks == 3, "Q15 gate: exactly 3 countdown ticks (got %d)" % _ticks)
	_check(not gate._open and not gate._collision.disabled, "Q15 gate: closed again after the 3.0s window")
	# Expiry while overlapped: never crushes, stays open until the player leaves.
	# (The meter may have forced a shift home during the wait; flip only if needed.)
	if world.get_active_world_name() != "overworld":
		_check(await _flip(world, "overworld"), "Q15 setup: shift back to the Overworld")
	world._process(4.0)
	cross3.global_position = Vector2(80, 200)
	cross3._cross_timer = 0.0
	_check(await _flip(world, "underworld"), "Q15 setup: shift to the Underworld")
	_check(await _flip(world, "void"), "Q15 setup: shift to the Void again")
	player.global_position = Vector2(496, 416)
	for i in 200:
		await physics_frame
	_check(gate._blink_waiting, "Q15 gate: expiry while overlapped blinks instead of crushing")
	_check(gate._collision.disabled, "Q15 gate: still passable while blink-waiting")
	player.global_position = Vector2(560, 432)
	for i in 10:
		await physics_frame
	_check(not gate._blink_waiting and not gate._collision.disabled,
		"Q15 gate: closes once the player steps clear")
	# Re-entering the Void re-opens a fresh 3.0s window.
	if world.get_active_world_name() != "overworld":
		_check(await _flip(world, "overworld"), "Q15 setup: shift back to the Overworld")
	world._process(4.0)
	_check(await _flip(world, "underworld"), "Q15 setup: shift to the Underworld")
	_check(await _flip(world, "void"), "Q15 setup: shift to the Void a third time")
	_check(gate._open and gate._time_left > 2.8,
		"Q15 gate: re-entering the Void re-opens a fresh 3.0s window (left %0.2fs)" % gate._time_left)
	if world.get_active_world_name() != "overworld":
		_check(await _flip(world, "overworld"), "Q15 setup: shift back to the Overworld")

	# ============================================================ O. Q14 float platform: ghost outside the Void + bob
	# Poll until the platform is over solid Overworld floor (x <= 700), so
	# the ghost test cannot drop the player into the OW pit (x=22-26).
	cross3.global_position = Vector2(80, 200)
	cross3._cross_timer = 0.0
	var waited_o := 0
	while plat3.global_position.x > 700.0 and waited_o < 700:
		await physics_frame
		waited_o += 1
		if waited_o == 350:
			cross3.global_position = Vector2(80, 200)
			cross3._cross_timer = 0.0
	_check(plat3.global_position.x <= 700.0,
		"Q14 setup: float platform over solid OW floor (x=%0.0f)" % plat3.global_position.x)
	_check(absf(plat3.modulate.a - 0.35) < 0.01, "Q14 float: ghosted 35% in the Overworld")
	_check(plat3._collision.disabled, "Q14 float: non-solid in the Overworld")
	player.global_position = Vector2(plat3.global_position.x, 350.0)
	var landed_o := false
	for i in 60:
		await physics_frame
		# Require the player to have actually fallen off the teleport
		# height: the first check can read a stale is_on_floor.
		if player.global_position.y > 352.0 and player.is_on_floor():
			landed_o = true
			break
	_check(landed_o, "Q14 float: player lands (on the OW floor, not the platform)")
	_check(player.global_position.y > 400.0,
		"Q14 float: player falls THROUGH the ghosted platform (y=%0.0f)" % player.global_position.y)
	# Bob: the platform bobs +/-8px on a ~1.2s sine even while ghosted.
	var bob_min := plat3.global_position.y
	var bob_max := plat3.global_position.y
	for i in 90:
		await physics_frame
		bob_min = minf(bob_min, plat3.global_position.y)
		bob_max = maxf(bob_max, plat3.global_position.y)
	_check(bob_max - bob_min > 10.0, "Q14 float: bobs +/-8px (range %0.1fpx over 1.5s)" % (bob_max - bob_min))
	# Dwell at B (regression lock for the box fix): the platform dwells AT B,
	# then travels back toward A — it must not teleport between ends.
	var waited_o2 := 0
	while not (plat3._wait_left > 0.0 and plat3.global_position.x > 860.0) and waited_o2 < 800:
		await physics_frame
		waited_o2 += 1
		if waited_o2 == 400:
			cross3.global_position = Vector2(80, 200)
			cross3._cross_timer = 0.0
	_check(plat3._wait_left > 0.0 and plat3.global_position.x > 860.0,
		"Q14 float: reaches B and dwells (wait %0.2fs, x=%0.0f)" % [plat3._wait_left, plat3.global_position.x])
	var dwell_x := plat3.global_position.x
	for i in 20:
		await physics_frame
	_check(absf(plat3.global_position.x - dwell_x) < 5.0 and plat3.global_position.x > 860.0,
		"Q14 float: dwells AT B, no teleport back (x=%0.0f)" % plat3.global_position.x)
	var back_ok := false
	for i in 90:
		await physics_frame
		if plat3.global_position.x < 860.0:
			back_ok = true
			break
	_check(back_ok, "Q14 float: travels back toward A after the dwell (x=%0.0f)" % plat3.global_position.x)

	# ============================================================ P. L3 win: float ride + mid-air shift + gate
	# (1) Refill to a full meter in the Overworld, standing past the gate.
	player.global_position = Vector2(608, 432)
	world._process(4.0)
	_check(is_equal_approx(world.meter, 100.0), "Q14 setup: full meter before the Void ride")
	cross3.global_position = Vector2(80, 200)
	cross3._cross_timer = 0.0
	# (2) Poll in the Overworld until the platform heads RIGHT and is near
	# the player (x <= 720): boarding then leaves enough ride to jump off
	# past the pit. No meter cost in the Overworld.
	var waited_p := 0
	while not (plat3._direction == 1 and plat3.global_position.x <= 720.0) and waited_p < 700:
		await physics_frame
		waited_p += 1
		if waited_p == 350:
			cross3.global_position = Vector2(80, 200)
			cross3._cross_timer = 0.0
	_check(plat3._direction == 1 and plat3.global_position.x <= 720.0,
		"Q14 setup: platform heading right near the player (x=%0.0f)" % plat3.global_position.x)
	# (3) Into the Void, board by dropping onto the platform.
	_check(await _flip(world, "underworld"), "Q14 setup: shift to the Underworld")
	_check(await _flip(world, "void"), "Q14 setup: shift to the Void")
	_check(absf(plat3.modulate.a - 1.0) < 0.01, "Q14 float: solid in the Void")
	_check(not plat3._collision.disabled, "Q14 float: collision on in the Void")
	player.global_position = Vector2(plat3.global_position.x, 340.0)
	var boarded := false
	for i in 60:
		await physics_frame
		# Require the player to have actually fallen off the teleport
		# height: the first check can read a stale is_on_floor.
		if player.global_position.y > 342.0 and player.is_on_floor() and player.global_position.y < 400.0:
			boarded = true
			break
	_check(boarded, "Q14 float: player boards the platform in the Void")
	# (4) Ride until the platform is far enough right to jump off past the pit.
	var ride_start_x_p: float = player.global_position.x
	var bob_min_p := plat3.global_position.y
	var bob_max_p := plat3.global_position.y
	var rode := false
	for i in 240:
		await physics_frame
		bob_min_p = minf(bob_min_p, plat3.global_position.y)
		bob_max_p = maxf(bob_max_p, plat3.global_position.y)
		if plat3.global_position.x >= 740.0:
			rode = true
			break
	_check(rode, "Q14 float: ride reaches x>=740 (x=%0.0f)" % plat3.global_position.x)
	_check(player.global_position.x > ride_start_x_p + 40.0,
		"Q14 float: the platform carries the player (+%0.0fpx)" % (player.global_position.x - ride_start_x_p))
	_check(player.is_on_floor() and player.global_position.y < 400.0,
		"Q14 float: player still riding at the jump-off point")
	# The ride is only 0.5-1.0s, so it captures a partial bob period
	# (the strict +/-8px proof is section O's 1.5s sample): >5px proves
	# the platform keeps bobbing while it carries the player.
	_check(bob_max_p - bob_min_p > 5.0,
		"Q14 float: bob visible during the live ride (range %0.1fpx)" % (bob_max_p - bob_min_p))
	# (5) Jump right, shift to the Overworld mid-air, land past the pit.
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 8:
		await physics_frame
	Input.action_release("jump")
	_check(await _flip(world, "overworld"), "Q14 setup: mid-air shift to the Overworld")
	var landed_p := false
	for i in 90:
		await physics_frame
		# The jump-off can WIN mid-air (the player flies into the Rift Gate
		# before landing, and WIN freezes player physics, so is_on_floor
		# never becomes true): a win counts as landing here.
		if main.state == 2 or (player.is_on_floor() and player.global_position.y > 400.0):
			landed_p = true
			break
	Input.action_release("move_right")
	_check(landed_p, "Q14 float: lands after the mid-air shift (or wins mid-air)")
	_check(player.alive, "Q14 float: alive after the jump-off")
	_check(world.get_active_world_name() == "overworld", "Q14 float: in the Overworld after the jump-off")
	_check(player.global_position.x > 860.0,
		"Q14 float: lands past the end pit (x=%0.0f)" % player.global_position.x)
	# (6) Walk into the Rift Gate (left if the jump overshot it, right otherwise).
	if main.state != 2:
		if player.global_position.x > 912.0:
			Input.action_press("move_left")
		else:
			Input.action_press("move_right")
		var won_p := false
		for i in 60:
			await physics_frame
			if main.state == 2:
				won_p = true
				break
		Input.action_release("move_left")
		Input.action_release("move_right")
		_check(won_p, "Q18 L3 win: walking into the Rift Gate wins")
	_check(main.state == 2, "Q18 L3 win: Level 3 won")
	var l3_best: Dictionary = SaveManager.new().get_best_for("level_3")
	_check(float(l3_best.get("time", 0.0)) > 0.0, "Q18 bests: winning L3 writes bests[level_3]")
	_check(is_equal_approx(float(SaveManager.new().get_best_for("level_1").get("time", 0.0)), float(l1_best_before.get("time", 0.0))),
		"Q18 bests: L3 win leaves bests[level_1] untouched")
	_check(is_equal_approx(float(SaveManager.new().get_best_for("level_2").get("time", 0.0)), float(l2_best_after_h.get("time", 0.0))),
		"Q18 bests: L3 win leaves bests[level_2] untouched")
	# NEXT on Level 3 loads Level 4; NEXT on Level 4 loads Level 5;
	# NEXT on Level 5 loads Level 6 (15-level world). Then REPLAY on L6 (Q11).
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var main_n = await _wait_new_main(main)
	_check(main_n != null and main_n != main, "Q21 NEXT: Level 3 win NEXT loads Level 4")
	_check(main_n.state == 1, "Q21 NEXT: Level 4 loads straight into PLAY (auto-start)")
	_check(main_n._par_time == 120.0, "Q21 NEXT: Level 4 par is 120.0")
	_check(main_n._shards_total == 9, "Q21 NEXT: Level 4 has 9 shards")
	_check(main_n._elapsed < 0.5, "Q21 NEXT: fresh Level 4 run starts with elapsed ~0")
	main = main_n
	# NEXT on Level 4 loads Level 5.
	main._on_next_pressed()
	var main_o = await _wait_new_main(main)
	_check(main_o != null and main_o != main, "Q21 NEXT: Level 4 win NEXT loads Level 5")
	_check(main_o.state == 1, "Q21 NEXT: Level 5 loads straight into PLAY (auto-start)")
	_check(main_o._par_time == 150.0, "Q21 NEXT: Level 5 par is 150.0")
	_check(main_o._shards_total == 9, "Q21 NEXT: Level 5 has 9 shards")
	_check(main_o._elapsed < 0.5, "Q21 NEXT: fresh Level 5 run starts with elapsed ~0")
	main = main_o
	# NEXT on Level 5 loads Level 6 (L15 is the last level now).
	main._on_next_pressed()
	var main_o6 = await _wait_new_main(main)
	_check(main_o6 != null and main_o6 != main, "Q21 NEXT: Level 5 win NEXT loads Level 6")
	_check(main_o6.state == 1, "Q21 NEXT: Level 6 loads straight into PLAY (auto-start)")
	_check(main_o6._par_time == 165.0, "Q21 NEXT: Level 6 par is 165.0")
	_check(main_o6._shards_total == 9, "Q21 NEXT: Level 6 has 9 shards")
	_check(main_o6._elapsed < 0.5, "Q21 NEXT: fresh Level 6 run starts with elapsed ~0")
	main = main_o6
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_p = await _wait_new_main(main)
	_check(main_p != null and main_p != main, "Q21 REPLAY: L6 REPLAY reloads Level 6")
	_check(main_p.state == 1 and main_p._elapsed < 0.5,
		"Q11 REPLAY: fresh L6 run starts in PLAY with elapsed ~0")
	main = main_p
	world = main.get_node("World/WorldManager")
	player = main.get_node("World/Player")

	# Back to Level 3 for the Shadow Collector pair (section Q plays on L3).
	main = await _boot_level(3)
	_check(main != null, "Q20 setup: boot back to Level 3")
	_check(main.state == 0, "Q20 setup: Level 3 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q20 setup: PLAY drops into Level 3")
	world = main.get_node("World/WorldManager")
	player = main.get_node("World/Player")

	# ============================================================ Q. Q20 Shadow Collector: 5th UW shard
	# UW shards banked so far: the L2 gold run recorded 2 (deduped on replays).
	# This fresh L3 run banks its 2 UW shards (4 total), then L1's UW shard
	# is the 5th that completes Shadow Collector.
	var uw_before: int = 0
	for sid in SaveManager.new().get_shards_collected():
		if str(sid).contains("_underworld_"):
			uw_before += 1
	_check(uw_before == 2, "Q20 setup: 2 UW shards banked from the L2 gold run (got %d)" % uw_before)
	var cross_q: Chaser = null
	var reg_q: Chaser = null
	for c in main._chasers:
		if c.crossing:
			cross_q = c
		else:
			reg_q = c
	reg_q.global_position = Vector2(80, 200)
	cross_q.global_position = Vector2(80, 200)
	cross_q._cross_timer = 0.0
	_check(await _flip(world, "underworld"), "Q20 setup: shift to the Underworld on L3")
	player.global_position = Vector2(272, 400)
	_check(await _wait_shards(main, 1), "Q20 L3: UW shard [8,12] collects")
	player.global_position = Vector2(656, 400)
	_check(await _wait_shards(main, 2), "Q20 L3: UW shard [20,12] collects")
	var uw_mid: int = 0
	for sid in SaveManager.new().get_shards_collected():
		if str(sid).contains("_underworld_"):
			uw_mid += 1
	_check(uw_mid == 4, "Q20 setup: 4 UW shards banked after the L3 pair (got %d)" % uw_mid)
	# Back to the title: all four level buttons are unlocked now.
	main = await _boot_level(1)
	_check(main != null, "Q20 setup: boot back to Level 1")
	_check(main.state == 0, "Q20 setup: Level 1 boots to the title")
	var hud_q = main.get_node("UI")
	_check(not hud_q._level_buttons[0].disabled and not hud_q._level_buttons[1].disabled and not hud_q._level_buttons[2].disabled and not hud_q._level_buttons[3].disabled,
		"Q21 title: the 4 unlocked level buttons enabled after winning L3")
	_check(hud_q._level_buttons[4].disabled, "Q21 title: Level 5 still locked after winning L3")
	_check(hud_q.get_node("TitleScreen/MissionLine_2").text == "Clean Run — DONE",
		"Q20 title: mission line 2 reads Clean Run — DONE")
	_check(hud_q.get_node("TitleScreen/MissionLine_3").text == "Beat the Clock — DONE",
		"Q20 title: mission line 3 reads Beat the Clock — DONE")
	hud_q.get_node("TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q20 setup: PLAY drops into Level 1")
	world = main.get_node("World/WorldManager")
	player = main.get_node("World/Player")
	_check(await _flip(world, "underworld"), "Q20 setup: shift to the Underworld on L1")
	player.global_position = Vector2(720, 336)
	_check(await _wait_shards(main, 1), "Q20 L1: UW shard [22,10] collects (5th UW shard)")
	_check(main.get_node("UI/ToastLabel").text == "MISSION COMPLETE: Shadow Collector",
		"Q20 missions: 5th UW shard completes Shadow Collector (real collect path)")
	_check(bool(SaveManager.new().get_missions().get("shadow_collector", false)),
		"Q20 missions: Shadow Collector persisted after the collect")
	var uw_after: int = 0
	for sid in SaveManager.new().get_shards_collected():
		if str(sid).contains("_underworld_"):
			uw_after += 1
	_check(uw_after == 5, "Q20 missions: exactly 5 UW shards banked (got %d)" % uw_after)

	# ============================================================ R. Q22 old-save migration + corrupt repair
	# Hand-write a v1 M1 save: legacy "best" only, no bests/ranks/missions.
	var legacy_text: String = '{"version": 1, "unlocked_level": 1, "best": {"time": 42.5, "shards": 2, "deaths": 1}, "settings": {"muted": false, "tutorial_seen": false}}'
	var legacy_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	legacy_file.store_string(legacy_text)
	legacy_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q22 migration: legacy save boots to the title")
	var migrated_best: Dictionary = SaveManager.new().get_best_for("level_1")
	_check(is_equal_approx(float(migrated_best.get("time", 0.0)), 42.5),
		"Q22 migration: bests[level_1] seeded from the legacy best (t=%0.1fs)" % float(migrated_best.get("time", 0.0)))
	_check(SaveManager.new().get_rank("level_1") == "" and SaveManager.new().get_rank("level_2") == "" and SaveManager.new().get_rank("level_3") == "",
		"Q22 migration: ranks start empty on a legacy save")
	var migrated_missions: Dictionary = SaveManager.new().get_missions()
	_check(not bool(migrated_missions.get("shadow_collector", true)) and not bool(migrated_missions.get("clean_run_2", true)) and not bool(migrated_missions.get("beat_par_1", true)),
		"Q22 migration: missions start undone on a legacy save")
	_check(SaveManager.new().get_unlocked_level() == 1, "Q22 migration: unlocked_level preserved (1)")
	_check(SaveManager.new().get_shards_collected().is_empty(), "Q22 migration: no shards banked on a legacy save")
	# Corrupt save: garbage bytes must boot to defaults and repair the file.
	var garbage_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	garbage_file.store_string("NOT JSON {{{ garbage bytes !!!")
	garbage_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q22 corrupt: garbage save boots to the title")
	_check(is_equal_approx(float(SaveManager.new().get_best_for("level_1").get("time", 0.0)), 0.0),
		"Q22 corrupt: best resets to 0 on a garbage save")
	_check(SaveManager.new().get_unlocked_level() == 1, "Q22 corrupt: unlocked_level resets to 1")
	var repaired_text: String = FileAccess.get_file_as_string("user://shiftworlds.save.v1")
	var repaired_json: Variant = JSON.parse_string(repaired_text)
	_check(repaired_json is Dictionary and int((repaired_json as Dictionary).get("version", 0)) == 1,
		"Q22 corrupt: the save file is valid JSON again after boot (repair persisted)")
	_delete_save()

	print("Q12 Q22 BATTERY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)


## Polls until the loader holds a DIFFERENT Main than old_main (a scene
## reload finished), or 30 frames pass. Used after REPLAY / NEXT presses.
func _wait_new_main(old_main):
	for i in 30:
		await process_frame
		var cand = _current_main()
		if cand != null and cand != old_main:
			return cand
	return _current_main()
