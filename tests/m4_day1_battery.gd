extends SceneTree

# SHIFTWORLDS M4 Day 1 battery: Level 5 "The Long Night" (Q34–Q38).
# Run: godot --headless --script res://tests/m4_day1_battery.gd
# Prints M4 DAY1 BATTERY: X/Y PASS and quits with 0 on green.
# Same harness pattern as q23_q32_battery.gd: real boot (main.tscn as
# the current scene, driven like a player: real title buttons, real Input
# actions, real scene reloads for REPLAY / NEXT).
# Q34 Level 5 win path + platform load-bearing (mirrors Q27 on L4).
# Q35 Level 5 shards + ranks (mirrors Q28 on L4; par is 150.0).
# Q36 Level 5 mid checkpoint [24,13] (mirrors Q26/Q29).
# Q37 Level select + NEXT for 15 levels (mirrors Q30, 15-level world).
# Q38 Save migration to 15 levels (mirrors Q31, 15-level world).

var _pass := 0
var _fail := 0
var _cp_toast: String = ""
var _trap_main: Node = null


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _note(text: String) -> void:
	print("  NOTE ", text)


# Checkpoint fires mid-flight on a jump-over (pass-over rule), and a later
# toast can overwrite the label before a scripted read. Capture the toast
# at the instant checkpoint_reached fires (same trap as q23_q32_battery).
func _on_checkpoint_fire() -> void:
	if _trap_main != null:
		_cp_toast = (_trap_main.get_node("UI/ToastLabel") as Label).text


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


## Polls until the loader holds a DIFFERENT Main than old_main (a scene
## reload finished), or 30 frames pass. Used after REPLAY / NEXT presses.
func _wait_new_main(old_main):
	for i in 30:
		await process_frame
		var cand = _current_main()
		if cand != null and cand != old_main:
			return cand
	return _current_main()


## Parks both chasers so a scripted run is not ambushed. Same pattern as
## q23_q32_battery.gd: a regular chaser freezes in the Overworld and
## fades out after 3s, and chasers drift toward the player (60 px/s),
## so _process is switched off. Main re-enables a regular chaser on the
## next Underworld flip, so call this again after every flip.
func _park_chasers(main) -> void:
	for c in main._chasers:
		if not is_instance_valid(c):
			continue
		c.global_position = Vector2(80, 200)
		c.set_process(false)
		if c.crossing:
			c._cross_timer = 0.0


## L5 intended route, part 1: run right from the spawn and jump the
## 5-wide gap at x=7-11. The gap is 160 px edge-to-edge vs ~183 px of
## real jump range, so the jump must fire close to the edge: trigger at
## x>=220 (the floor ends at 224; coyote time covers a press 1 frame
## past it). Returns true if the player lands past it alive.
func _l5_gap_jump(main) -> bool:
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


## L5 intended route, part 2: jump the Overworld spike, SHIFT to the
## Underworld, reposition, SHIFT to the Void, jump the Void spike,
## walk the gate corridor. Returns true if the player gets past x=512.
## (Same geometry as L4: wall x=15, gate tiles [15,12]+[15,13].)
## DAY 2 (spikes): the route must jump both spikes, and the
## repositioning windows are narrow — a standing player's 32-wide box
## makes each spike lethal over a 58-px centre range, so:
## - the OW spike (tile 13) kills centres (403,461): jump it from the
##   left edge of tile 12 (x~384) and land against the wall at tile 14
##   (centre 464, just past the lethal range);
## - the UW spike (tile 12) kills centres (371,429) and the Void spike
##   (tile 14) kills centres (435,493): after the OW jump, flip to the
##   UW and walk left only to x<=434 (stops at 430..434, inside the
##   6-px window [429,435]), flip to the Void, then walk left in the
##   Void (the UW spike is ghosted there) to x<=418 and jump the Void
##   spike from there (takeoff must be <=424).
func _l5_gate_pass(main) -> bool:
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	var deaths_before: int = main._deaths
	_park_chasers(main)
	# (1) Settle at the left edge of tile 12 (the OW spike jump needs a
	# takeoff <=392) and jump the Overworld spike.
	if player.global_position.x > 384.0:
		Input.action_press("move_left")
		for i in 30:
			await physics_frame
			if player.global_position.x <= 384.0:
				break
		Input.action_release("move_left")
	elif player.global_position.x < 380.0:
		Input.action_press("move_right")
		for i in 30:
			await physics_frame
			if player.global_position.x >= 380.0:
				break
		Input.action_release("move_right")
	Input.action_press("move_right")
	Input.action_press("jump")
	var airborne_s := false
	var landed_s := false
	for i in 90:
		await physics_frame
		if main._deaths > deaths_before:
			break
		if not player.is_on_floor():
			airborne_s = true
		if airborne_s and player.is_on_floor() and player.global_position.x >= 448.0:
			landed_s = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	if not landed_s or not player.alive:
		return false
	if not (player.global_position.x > 440.0 and player.global_position.x < 480.0):
		return false
	# (2) SHIFT to the Underworld and walk left to x<=434 (tile 13,
	# inside the [429,435] window between the UW and Void spikes).
	if not await _flip(world, "underworld"):
		return false
	_park_chasers(main)
	Input.action_press("move_left")
	for i in 60:
		await physics_frame
		if player.global_position.x <= 434.0:
			break
	Input.action_release("move_left")
	if main._deaths > deaths_before or not player.alive:
		return false
	if not (player.global_position.x >= 429.0 and player.global_position.x <= 435.0):
		return false
	# (3) SHIFT to the Void, walk left to x<=418, jump the Void spike.
	if not await _flip(world, "void"):
		return false
	_park_chasers(main)
	Input.action_press("move_left")
	for i in 60:
		await physics_frame
		if player.global_position.x <= 418.0:
			break
	Input.action_release("move_left")
	if main._deaths > deaths_before or not player.alive:
		return false
	Input.action_press("move_right")
	Input.action_press("jump")
	var airborne_v := false
	var landed_v := false
	for i in 90:
		await physics_frame
		if main._deaths > deaths_before:
			break
		if not player.is_on_floor():
			airborne_v = true
		if player.global_position.x >= 496.0:
			Input.action_release("move_right")
		if airborne_v and player.is_on_floor() and player.global_position.x >= 480.0:
			landed_v = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	if not landed_v or not player.alive:
		return false
	# (4) Walk the Void gate corridor past x=512.
	Input.action_press("move_right")
	var through := false
	for i in 40:
		await physics_frame
		if player.global_position.x > 512.0:
			through = true
			break
	Input.action_release("move_right")
	return through


## L5: teleport-collects the 8 shards that are NOT the OW [28,12] one
## (the 9th, which wins on collect: the player falls onto the gate).
## The OW [19,11] shard sits over the platform pit, so the player falls
## and dies collecting it — the helper waits out the respawn at the
## spawn before returning (or teleports a platform-caught player back).
## The Void [24,10] shard sits over a pit, so the player falls and dies
## collecting it — the helper forces the pit death deterministically
## (same pattern as _collect_l4_eight): teleport above the spawn in the
## Void, far left of the float platform's range. Returns the shard count.
func _collect_l5_eight(main) -> int:
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	player.global_position = Vector2(176, 400)
	if not await _wait_shards(main, 1):
		return main._shards_collected
	player.global_position = Vector2(624, 368)
	if not await _wait_shards(main, 2):
		return main._shards_collected
	# The [19,11] fall kills (pit) unless the OW platform slides under
	# the player and catches them. Either way, get the player back to
	# the spawn before flipping: a dead player respawns there, a live
	# one is teleported there.
	for i in 10:
		await physics_frame
	player.global_position = Vector2(80, 432)
	var back := false
	for i in 90:
		await physics_frame
		if player.alive and player.global_position == Vector2(80, 432):
			back = true
			break
	if not back:
		return main._shards_collected
	if not await _flip(world, "underworld"):
		return main._shards_collected
	_park_chasers(main)
	player.global_position = Vector2(304, 400)
	if not await _wait_shards(main, 3):
		return main._shards_collected
	player.global_position = Vector2(464, 400)
	if not await _wait_shards(main, 4):
		return main._shards_collected
	player.global_position = Vector2(912, 400)
	if not await _wait_shards(main, 5):
		return main._shards_collected
	# Step away from the gate BEFORE flipping: the player is standing on
	# the UW island at the gate, and the gate fires on the OW flip.
	player.global_position = Vector2(400, 432)
	await physics_frame
	if not await _flip(world, "void"):
		return main._shards_collected
	_park_chasers(main)
	player.global_position = Vector2(400, 400)
	if not await _wait_shards(main, 6):
		return main._shards_collected
	player.global_position = Vector2(528, 336)
	if not await _wait_shards(main, 7):
		return main._shards_collected
	player.global_position = Vector2(784, 336)
	if not await _wait_shards(main, 8):
		return main._shards_collected
	# The fall after [24,10] is NOT a reliable death: the Void float
	# platform (x 672-928) can slide under the falling player and catch
	# them. Force the pit death deterministically: teleport above the
	# spawn in the Void, far left of the platform's range.
	player.global_position = Vector2(80, 300)
	for i in 150:
		await physics_frame
		if player.alive and player.global_position == Vector2(80, 432):
			break
	return main._shards_collected

func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ============================================================ A. Q37 title (fresh save)
	var main = await _boot_level(1)
	_check(main != null, "Q37 boot: Level 1 boots to the title")
	if main == null:
		print("M4 DAY1 BATTERY: 0/1 PASS")
		quit(1)
		return
	_check(main.state == 0, "Q37 title: TITLE state on a fresh save")
	var hud = main.get_node("UI")
	_check(hud._level_buttons.size() == 15, "Q37 title: 15 level buttons")
	_check(hud._level_info_labels.size() == 15, "Q37 title: 15 level info labels")
	_check(not hud._level_buttons[0].disabled, "Q37 title: Level 1 button enabled")
	_check(hud._level_buttons[1].disabled, "Q37 title: Level 2 button locked until L1 is won")
	_check(hud._level_buttons[2].disabled, "Q37 title: Level 3 button locked until L2 is won")
	_check(hud._level_buttons[3].disabled, "Q37 title: Level 4 button locked until L3 is won")
	_check(hud._level_buttons[4].disabled, "Q37 title: Level 5 button locked until L4 is won")
	_check(hud._level_buttons[14].disabled, "Q37 title: Level 15 button locked until L14 is won")
	_check(hud._level_info_labels[4].text == "LOCKED", "Q37 title: locked Level 5 row reads LOCKED")
	_check(hud._level_info_labels[14].text == "LOCKED", "Q37 title: locked Level 15 row reads LOCKED")
	var sel_before: int = Main.selected_level
	var main_before = main
	var btn5: Button = hud._level_buttons[4]
	_click_at(btn5.get_global_rect().get_center())
	var locked_click_noop: bool = Main.selected_level == sel_before and _current_main() == main_before and main.state == 0
	var play_btn: Button = hud.get_node("TitleScreen/PlayButton")
	_click_at(play_btn.get_global_rect().get_center())
	var clicks_work: bool = main.state == 1
	if clicks_work:
		_check(locked_click_noop, "Q37 locked: clicking locked Level 5 starts nothing (PLAY click proves clicks land)")
	else:
		_note("synthetic mouse clicks do not reach HUD buttons headless; locked-button proof rests on disabled + LOCKED")
		main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
		await process_frame
	_check(main.state == 1, "Q37 title: PLAY drops straight into live play")

	# ============================================================ B. Q34 L5 win path (fresh L5 run)
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q34 setup: Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q34 setup: PLAY drops into Level 5")
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._par_time == 150.0, "Q34 setup: Level 5 par is 150.0")
	_check(main._shards_total == 9, "Q34 setup: Level 5 has 9 shards")
	var ow_plat: MovingPlatform = null
	var void_plat: MovingPlatform = null
	for p in main._platforms:
		if p.platform_world == "overworld":
			ow_plat = p
		else:
			void_plat = p
	_check(ow_plat != null and void_plat != null, "Q34 setup: L5 has one OW + one Void platform")
	# (1) Gap jump x=7-11 (5 wide).
	_check(await _l5_gap_jump(main), "Q34 win: jump clears the 5-wide gap at x=7-11 (tile x=%d)" % player.get_tile_pos().x)
	_check(player.alive, "Q34 win: alive after the gap jump")
	# (2) Wall at x=15 + Void gate pass.
	_check(await _l5_gate_pass(main), "Q34 win: Void gate pass gets the player past the wall (x=%0.0f)" % player.global_position.x)
	# (3) OW platform ride from x=16 to x=21.
	_check(await _flip(world, "overworld"), "Q34 setup: shift back to the Overworld")
	_park_chasers(main)
	var waited_p := 0
	while not (ow_plat._direction == 1 and ow_plat.global_position.x <= 600.0) and waited_p < 700:
		await physics_frame
		waited_p += 1
	_check(ow_plat._direction == 1 and ow_plat.global_position.x <= 600.0,
		"Q34 setup: OW platform heading right near the player (x=%0.0f)" % ow_plat.global_position.x)
	player.global_position = Vector2(ow_plat.global_position.x, 340.0)
	var boarded := false
	for i in 60:
		await physics_frame
		if player.global_position.y > 342.0 and player.is_on_floor() and player.global_position.y < 400.0:
			boarded = true
			break
	_check(boarded, "Q34 win: player boards the Overworld platform")
	var rode := false
	for i in 400:
		await physics_frame
		if ow_plat.global_position.x >= 680.0:
			rode = true
			break
	_check(rode, "Q34 win: platform rides to waypoint B x=21 (x=%0.0f)" % ow_plat.global_position.x)
	_check(player.global_position.x > 600.0,
		"Q34 win: the platform carries the player (+%0.0fpx)" % player.global_position.x)
	# (4) Step off onto the OW floor at x=24 (mid checkpoint).
	Input.action_press("move_right")
	var stepped := false
	for i in 60:
		await physics_frame
		if player.is_on_floor() and player.global_position.y > 400.0 and player.get_tile_pos().x >= 24:
			stepped = true
			break
	Input.action_release("move_right")
	_check(stepped, "Q34 win: step off the platform onto the Overworld floor at x=24 (tile x=%d)" % player.get_tile_pos().x)
	_check(player.alive, "Q34 win: alive after stepping off")
	# The checkpoint check lives in WorldManager._process (idle frames);
	# the step-off loop breaks on a physics frame, so give the idle
	# _process a few frames to see the landing before reading it.
	for i in 5:
		await process_frame
	_check(world.get_checkpoint_position() == Vector2(784, 432),
		"Q34 win: stepping onto x=24 triggers the mid checkpoint [24,13]")
	# (5) End jump over the 3-wide pit x=25-27, land the gate island x=28-29.
	_park_chasers(main)
	Input.action_press("move_right")
	var ejumped := false
	var airborne_e := false
	var won_e := false
	var landed_e2 := false
	for i in 90:
		await physics_frame
		if main.state == 2:
			won_e = true
			break
		if not ejumped and player.global_position.x >= 770.0:
			Input.action_press("jump")
			ejumped = true
		if ejumped and not player.is_on_floor():
			airborne_e = true
		# Gate the landing on having been airborne first: the player
		# STARTS the loop standing on the far floor edge, so an
		# unguarded is_on_floor() check fires on frame 1, before the
		# jump even leaves the ground, and the loop exits without
		# jumping (the Q34 end jump never fired on the first pass).
		if airborne_e and player.is_on_floor() and player.global_position.y > 400.0:
			landed_e2 = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check(won_e or (landed_e2 and player.get_tile_pos().x >= 28),
		"Q34 win: end jump lands on the gate island x=28-29 (tile x=%d, won=%s)" % [player.get_tile_pos().x, str(won_e)])
	_check(player.alive, "Q34 win: alive after the end jump")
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
		_check(won_p, "Q34 win: walking into the Rift Gate wins Level 5")
	else:
		_note("end jump won mid-air; the gate walk is skipped")
	_check(main.state == 2, "Q34 win: Level 5 won via the intended route")

	# ============================================================ C. Q34 platform load-bearing (fresh L5, platform removed)
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q34 setup: fresh Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q34 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	var ow_plat2: MovingPlatform = null
	for p in main._platforms:
		if p.platform_world == "overworld":
			ow_plat2 = p
	_check(ow_plat2 != null, "Q34 setup: OW platform found for the removal test")
	main._platforms.erase(ow_plat2)
	ow_plat2.queue_free()
	await process_frame
	_park_chasers(main)
	_check(await _l5_gap_jump(main), "Q34 load-bearing: gap jump still works with the platform removed")
	_check(await _l5_gate_pass(main), "Q34 load-bearing: Void gate pass still works with the platform removed")
	_check(await _flip(world, "overworld"), "Q34 setup: shift back to the Overworld")
	_park_chasers(main)
	Input.action_press("move_right")
	for i in 60:
		await physics_frame
		if player.global_position.x >= 530.0:
			break
	Input.action_release("move_right")
	var max_x: float = player.global_position.x
	var deaths_lb: int = main._deaths
	Input.action_press("move_right")
	Input.action_press("jump")
	var died_lb := false
	# "Reaches the far floor" means STANDING on it (on the floor at
	# floor height, tile x>=24) — not raw max_x (same rule as Q27).
	var reached_floor := false
	for i in 120:
		await physics_frame
		max_x = maxf(max_x, player.global_position.x)
		if player.is_on_floor() and player.global_position.y < 440.0 and player.get_tile_pos().x >= 24:
			reached_floor = true
		if main._deaths == deaths_lb + 1:
			died_lb = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check(died_lb, "Q34 load-bearing: without the platform the same route dies in the pit")
	_check(not reached_floor, "Q34 load-bearing: the jump never lands on the far floor (max x=%0.0f)" % max_x)
	_check(main.state == 1, "Q34 load-bearing: the win is unreachable without the platform (still PLAY)")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(80, 432),
		"Q34 load-bearing: respawn at the spawn after the pit death")
	# Variant: the Void-floor jump-shift. With the platform removed, a
	# player could also jump from the Void floor's edge (the Void floor
	# runs to x=16) and shift to the Overworld mid-air. The grid ends
	# every floor at x=16, so the farthest reach is 544 + 22 (coyote) +
	# 183 = 749 px, still short of the far floor at 768 px (same bound
	# as the Q27 variant on L4).
	player.global_position = Vector2(528, 432)
	await _flip(world, "underworld")
	await _flip(world, "void")
	_park_chasers(main)
	# Hold move_right through the whole flight: releasing it right after
	# the jump press leaves the player with no horizontal velocity.
	Input.action_press("move_right")
	var js_jumped := false
	for i in 60:
		await physics_frame
		if not js_jumped and player.global_position.x >= 540.0:
			Input.action_press("jump")
			js_jumped = true
		if js_jumped:
			break
	var max_js: float = player.global_position.x
	var deaths_js: int = main._deaths
	await _flip(world, "overworld")
	var died_js := false
	var reached_js := false
	for i in 120:
		await physics_frame
		max_js = maxf(max_js, player.global_position.x)
		if player.is_on_floor() and player.global_position.y < 440.0 and player.get_tile_pos().x >= 24:
			reached_js = true
		if main._deaths == deaths_js + 1:
			died_js = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check(died_js, "Q34 load-bearing: the Void-floor jump-shift dies in the pit")
	_check(not reached_js, "Q34 load-bearing: the jump-shift never lands on the far floor (max x=%0.0f)" % max_js)
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(80, 432),
		"Q34 load-bearing: respawn at the spawn after the jump-shift death")

	# ============================================================ D. Q35 all 9 shards + Gold (fresh L5 run)
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q35 setup: fresh Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q35 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(await _collect_l5_eight(main) == 8, "Q35 gold: 8 shards collected (OW [19,11] + Void [24,10] deaths ridden out)")
	_check(world.get_active_world_name() == "overworld", "Q35 setup: back in the Overworld after the respawn")
	player.global_position = Vector2(912, 400)
	var got9 := false
	for i in 30:
		await physics_frame
		if main._shards_collected == 9:
			got9 = true
			break
	_check(got9, "Q35 gold: all 9 shards collectible in one run (3/3/3 by world)")
	_check(await _wait_state(main, 2), "Q35 gold: entering the Rift Gate wins with all 9 shards")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: GOLD",
		"Q35 ranks: all shards + under par -> GOLD")
	_check(SaveManager.new().get_rank("level_5") == "gold", "Q35 ranks: stored rank for Level 5 is gold")
	var best5: Dictionary = SaveManager.new().get_best_for("level_5")
	_check(float(best5.get("time", 0.0)) > 0.0 and float(best5.get("time", 0.0)) < 150.0,
		"Q35 bests: gold L5 best is under par (t=%0.1fs)" % float(best5.get("time", 0.0)))

	# ============================================================ E. Q35 Bronze replay never lowers the rank
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_e = await _wait_new_main(main)
	_check(main_e != null and main_e != main, "Q35 REPLAY: gold win REPLAY reloads L5")
	_check(main_e.state == 1 and main_e._elapsed < 0.5, "Q35 REPLAY: bronze replay starts fresh in PLAY")
	main = main_e
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q35 bronze: replay win with 0 shards")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Q35 ranks: finish with 0 shards -> BRONZE")
	_check(not main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Q35 ranks: NEW BEST RANK! hidden when the run rank is worse than stored gold")
	_check(SaveManager.new().get_rank("level_5") == "gold",
		"Q35 ranks: stored rank stays gold after a bronze replay")

	# ============================================================ F. Q35 par-exact Silver (live + exact boundary)
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_f = await _wait_new_main(main)
	_check(main_f != null and main_f != main, "Q35 REPLAY: bronze win REPLAY reloads L5 again")
	main = main_f
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_check(await _collect_l5_eight(main) == 8, "Q35 silver: 8 shards collected on the par run")
	main._elapsed = 150.0
	player.global_position = Vector2(912, 400)
	_check(await _wait_state(main, 2), "Q35 silver: entering the gate wins at par")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: SILVER",
		"Q35 ranks: all shards at par or slower -> SILVER, not GOLD")
	_check(SaveManager.new().get_rank("level_5") == "gold",
		"Q35 ranks: stored rank still gold after a silver run")
	# Exact boundary: 150.0 exactly is NOT Gold. Direct _on_win() with the
	# 9th shard banked through the real collect handler (same precedent as
	# the Q28 par-exact test on L4).
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_f2 = await _wait_new_main(main)
	_check(main_f2 != null and main_f2 != main, "Q35 REPLAY: silver win REPLAY reloads L5 again")
	main = main_f2
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_check(await _collect_l5_eight(main) == 8, "Q35 silver: 8 shards collected on the par-exact run")
	var ow28: Shard = null
	for s in main._shards:
		if s.world == "overworld" and s.position == Vector2(912, 400):
			ow28 = s
	_check(ow28 != null, "Q35 silver: OW shard [28,12] found")
	main._on_shard_collected(ow28)
	_check(main._shards_collected == 9, "Q35 silver: 9th shard banked through the real collect handler")
	main._elapsed = 150.0
	main._on_win()
	_check(main.state == 2, "Q35 silver: direct _on_win reaches WIN at exactly 150.0s")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: SILVER",
		"Q35 ranks: all shards at exactly 150.0s -> SILVER, not GOLD")
	_check(SaveManager.new().get_rank("level_5") == "gold",
		"Q35 ranks: stored rank still gold after the par-exact run")

	# ============================================================ G. Q36 mid checkpoint [24,13] (fresh L5 run)
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q36 setup: fresh Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q36 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_trap_main = main
	_cp_toast = ""
	world.checkpoint_reached.connect(_on_checkpoint_fire)
	_park_chasers(main)
	# Pass-over: the player never stands on tile 24. Teleport above the
	# end pit (tile 26, row 11 — centre 832, so the whole 32-wide body
	# is over the pit; 800 would leave the left edge over the far
	# floor) and fall past the checkpoint's x-range: the tile goes
	# (26,11) -> (26,12) -> ..., and the >= rule (M3 section 3.4)
	# fires at row 12, where |12-13| <= 1. The same fall then kills
	# the player in the pit, which is the death-after test.
	player.global_position = Vector2(832, 368)
	var cp_ok := false
	for i in 30:
		await physics_frame
		if world.get_checkpoint_position() == Vector2(784, 432):
			cp_ok = true
			break
	_check(cp_ok, "Q36 checkpoint: falling past [24,13] triggers the mid checkpoint (pass-over, tile.x >= 24)")
	_check(_cp_toast == "CHECKPOINT!", "Q36 checkpoint: passing [24,13] toasts CHECKPOINT!")
	# Death after the checkpoint respawns at [24,13]: the same fall
	# carries the player into the end pit.
	var deaths_g: int = main._deaths
	var died_g := false
	for i in 120:
		await physics_frame
		if main._deaths == deaths_g + 1:
			died_g = true
			break
	_check(died_g, "Q36 setup: falling into the end pit kills")
	var respawned_g := false
	for i in 90:
		await physics_frame
		if player.alive and player.global_position == Vector2(784, 432):
			respawned_g = true
			break
	_check(respawned_g, "Q36 checkpoint: a death after [24,13] respawns at [24,13], not the spawn")
	# Fresh run: a death BEFORE the checkpoint respawns at the spawn.
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q36 setup: fresh Level 5 boots to the title again")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q36 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(world.get_checkpoint_position() == Vector2(80, 432),
		"Q36 checkpoint: the fresh run's checkpoint is the spawn [2,13]")
	var deaths_h: int = main._deaths
	player.global_position = Vector2(304, 400)
	var died_h := false
	for i in 120:
		await physics_frame
		if main._deaths == deaths_h + 1:
			died_h = true
			break
	_check(died_h, "Q36 setup: falling into the 5-wide gap kills")
	var respawned_h := false
	for i in 90:
		await physics_frame
		if player.alive and player.global_position == Vector2(80, 432):
			respawned_h = true
			break
	_check(respawned_h, "Q36 checkpoint: a death before [24,13] respawns at the spawn [2,13]")

	# ============================================================ H. Q37 NEXT L4 -> L5 -> L6 + REPLAY (fresh save)
	_delete_save()
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q37 setup: fresh Level 4 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q37 setup: PLAY drops into Level 4")
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q37 setup: entering the Rift Gate wins Level 4")
	_check(SaveManager.new().get_unlocked_level() == 5, "Q37 unlocks: winning L4 sets unlocked_level to 5")
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var main_h = await _wait_new_main(main)
	_check(main_h != null and main_h != main, "Q37 NEXT: Level 4 win NEXT loads Level 5")
	_check(main_h.state == 1, "Q37 NEXT: Level 5 loads straight into PLAY (auto-start)")
	_check(main_h._par_time == 150.0, "Q37 NEXT: Level 5 par is 150.0")
	_check(main_h._shards_total == 9, "Q37 NEXT: Level 5 has 9 shards")
	main = main_h
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q37 setup: entering the Rift Gate wins Level 5")
	_check(SaveManager.new().get_unlocked_level() == 6, "Q37 unlocks: winning L5 sets unlocked_level to 6")
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var main_h6 = await _wait_new_main(main)
	_check(main_h6 != null and main_h6 != main, "Q37 NEXT: Level 5 win NEXT loads Level 6")
	_check(main_h6.state == 1, "Q37 NEXT: Level 6 loads straight into PLAY (auto-start)")
	_check(main_h6._par_time == 165.0, "Q37 NEXT: Level 6 par is 165.0")
	_check(main_h6._shards_total == 9, "Q37 NEXT: Level 6 has 9 shards")
	main = main_h6
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q37 setup: entering the Rift Gate wins Level 6")
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_h2 = await _wait_new_main(main)
	_check(main_h2 != null and main_h2 != main, "Q37 REPLAY: L6 REPLAY reloads Level 6")
	_check(main_h2.state == 1 and main_h2._elapsed < 0.5,
		"Q37 REPLAY: fresh L6 run starts in PLAY with elapsed ~0")

	# ============================================================ I. Q38 save migration to 15 levels
	var m3_save: Dictionary = SaveManager.default_save()
	for lv in range(6, 16):
		(m3_save["bests"] as Dictionary).erase("level_%d" % lv)
		(m3_save["ranks"] as Dictionary).erase("level_%d" % lv)
	m3_save["unlocked_level"] = 4
	(m3_save["best"] as Dictionary)["time"] = 45.0
	var m3_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	m3_file.store_string(JSON.stringify(m3_save))
	m3_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q38 migration: v0.4.0-shape save boots to the title")
	var mig_best6: Dictionary = SaveManager.new().get_best_for("level_6")
	_check(float(mig_best6.get("time", -1.0)) == 0.0 and int(mig_best6.get("shards", -1)) == 0,
		"Q38 migration: bests gains level_6 defaults (zeros)")
	_check(SaveManager.new().get_rank("level_15") == "", "Q38 migration: ranks gains level_15 empty")
	_check(SaveManager.new().get_unlocked_level() == 4, "Q38 migration: unlocked_level preserved at 4")
	var saved_text: String = FileAccess.get_file_as_string("user://shiftworlds.save.v1")
	_check(saved_text.contains("level_15"), "Q38 migration: repair persisted to disk")
	main = await _boot_level(4)
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q38 setup: entering the Rift Gate wins Level 4")
	_check(SaveManager.new().get_unlocked_level() == 5,
		"Q38 unlocks: winning L4 unlocks L5 on the migrated save")
	var garbage_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	garbage_file.store_string("NOT JSON {{{ garbage bytes !!!")
	garbage_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q38 corrupt: garbage save boots to the title")
	_check(is_equal_approx(float(SaveManager.new().get_best_for("level_1").get("time", 0.0)), 0.0),
		"Q38 corrupt: best resets to 0 on a garbage save")
	_check(SaveManager.new().get_unlocked_level() == 1, "Q38 corrupt: unlocked_level resets to 1")
	_check(SaveManager.new().get_best_for("level_15").has("time"),
		"Q38 corrupt: repaired save includes level_15")
	var repaired_text: String = FileAccess.get_file_as_string("user://shiftworlds.save.v1")
	var repaired_json: Variant = JSON.parse_string(repaired_text)
	_check(repaired_json is Dictionary and int((repaired_json as Dictionary).get("version", 0)) == 1,
		"Q38 corrupt: the save file is valid JSON again after boot (repair persisted)")
	_delete_save()

	print("M4 DAY1 BATTERY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
