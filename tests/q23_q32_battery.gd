extends SceneTree

# SHIFTWORLDS Q23–Q32 battery through the REAL boot (main.tscn as the
# current scene, driven like a player: real title buttons, real Input
# actions, real scene reloads for REPLAY / NEXT).
# Run: godot --headless --script res://tests/q23_q32_battery.gd
# Prints Q23 Q32 BATTERY: X/Y PASS and quits with 0 on green.
# Same harness pattern as q12_q22_battery.gd.
# NOTE: the win shake is vars-only by design (Main._on_win sets shake
# 3 / 0.40s, then _set_state(WIN) resets $World to (0,0) and _process
# only shakes in PLAY) — codified in m3_p0a_smoke.gd. The battery
# asserts the world moves at most 3 px on a win (it moves 0 px).
# NOTE: Q32 asserts the APPROVED v2 title-art branch (v0.6.2 wires the
# corrected title-screen-kit-v2.png as a TitleArt TextureRect behind the
# 0.95 scrim): TitleArt exists with the v2 texture, first child of
# TitleScreen, title/tagline text byte-identical to M2, and the unapproved
# art (key-art-1920x1080.png, verdict pending; kit v1 "FLIPWORLD") stays
# unwired. The battery FAILS if the v2 art is missing or unapproved art
# is wired.

var _pass := 0
var _fail := 0
var _cp_toast: String = ""
var _cp_main: Node = null
var _trap_main: Node = null
var _cp_burst_seen: bool = false
var _cp_burst_amount: int = 0
var _cp_burst_color: Color = Color.BLACK
var _shift_burst_seen: bool = false
var _shift_burst_amount: int = 0
var _shift_burst_color: Color = Color.BLACK
var _shift_burst_at_player: bool = false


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
# AND the checkpoint burst at the instant checkpoint_reached fires: Main's
# handler is connected first (at boot), so the toast + burst already exist.
func _on_checkpoint_fire() -> void:
	if _trap_main != null:
		_cp_toast = (_trap_main.get_node("UI/ToastLabel") as Label).text
		var parts = _trap_main._particles
		if parts != null:
			var bursts: Array = _burst_children(parts)
			if not bursts.is_empty():
				var b: CPUParticles2D = bursts[bursts.size() - 1]
				_cp_burst_amount = b.amount
				_cp_burst_color = b.color
				_cp_burst_seen = true


# A shift burst spawns in Main._on_world_changed, connected before this
# trap, so the burst exists when this handler runs. Records the newest
# burst's amount / tint / whether it sits on the player.
func _on_world_burst(_world_name: String) -> void:
	if _trap_main == null:
		return
	var parts = _trap_main._particles
	if parts == null:
		return
	var bursts: Array = _burst_children(parts)
	if bursts.is_empty():
		return
	var b: CPUParticles2D = bursts[bursts.size() - 1]
	_shift_burst_amount = b.amount
	_shift_burst_color = b.color
	_shift_burst_at_player = b.position == _trap_main._player.position
	_shift_burst_seen = true


func _delete_save() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")


func _burst_children(p: Node) -> Array:
	var out: Array = []
	for child in p.get_children():
		if child is CPUParticles2D:
			out.append(child)
	return out


func _live_particles(p: Node) -> int:
	var total: int = 0
	for child in _burst_children(p):
		total += (child as CPUParticles2D).amount
	return total


func _color_close(a: Color, b: Color, tol: float) -> bool:
	return absf(a.r - b.r) < tol and absf(a.g - b.g) < tol and absf(a.b - b.b) < tol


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


## Parks both chasers so a scripted run is not ambushed. Two fixes over
## the Q12–Q22 pattern (Q27 run-1 FAILs): (1) a regular chaser freezes in
## the Overworld and fades out after 3s (fade_out -> queue_free), so the
## array can hold freed instances — skip them; (2) chasers DRIFT toward
## the player (60 px/s, no gravity) from wherever they are parked, so
## parking at (80,200) alone does not hold them over a 10s platform ride
## — _process is switched off, which freezes the drift, the freeze timer
## and the crossing wake logic. Main re-enables a regular chaser on the
## next Underworld flip (activate() calls set_process(true)), so call this
## again after every flip. The one test that needs a live crossing chaser
## (Q24 caught shake, section D) wakes it by hand.
func _park_chasers(main) -> void:
	for c in main._chasers:
		if not is_instance_valid(c):
			continue
		c.global_position = Vector2(80, 200)
		c.set_process(false)
		if c.crossing:
			c._cross_timer = 0.0


## L4 intended route, part 1: run right from the spawn and jump the
## 3-wide gap at x=7-9. Returns true if the player lands past it alive.
func _l4_gap_jump(main) -> bool:
	var player = main.get_node("World/Player")
	Input.action_press("move_right")
	var jumped := false
	var ok := false
	for i in 120:
		await physics_frame
		if main.state != 1:
			break
		if not jumped and player.global_position.x >= 190.0:
			Input.action_press("jump")
			jumped = true
		if jumped and player.global_position.x >= 340.0 and player.is_on_floor():
			ok = true
			break
		if player.global_position.y > 500.0:
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	return ok and player.alive


## L4 intended route, part 2: walk to the wall at x=15, SHIFT to the
## Void, walk the gate corridor. Returns true if the player gets past x=512.
func _l4_gate_pass(main) -> bool:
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


## L4: teleport-collects the 8 shards that are NOT the OW [28,12] one
## (the 9th, which wins on collect). The Void [24,10] shard sits over a
## pit, so the player falls and dies collecting it — the helper waits out
## the respawn at the spawn before returning. Returns the shard count.
func _collect_l4_eight(main) -> int:
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	player.global_position = Vector2(176, 400)
	if not await _wait_shards(main, 1):
		return main._shards_collected
	player.global_position = Vector2(432, 400)
	if not await _wait_shards(main, 2):
		return main._shards_collected
	if not await _flip(world, "underworld"):
		return main._shards_collected
	_park_chasers(main)
	player.global_position = Vector2(336, 400)
	if not await _wait_shards(main, 3):
		return main._shards_collected
	player.global_position = Vector2(528, 400)
	if not await _wait_shards(main, 4):
		return main._shards_collected
	player.global_position = Vector2(912, 400)
	if not await _wait_shards(main, 5):
		return main._shards_collected
	# Step away from the gate BEFORE flipping back: the gate fires on the
	# OW flip while the player stands on it.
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
	# platform (x 720-880) can slide under the falling player and catch
	# them (probe_k: player rides the platform instead of dying — the
	# Q28 run-1 cascade). Force the pit death deterministically: teleport
	# above the spawn in the Void, far left of the platform's range.
	player.global_position = Vector2(80, 300)
	for i in 150:
		await physics_frame
		if player.alive and player.global_position == Vector2(80, 432):
			break
	return main._shards_collected

func _init() -> void:
	_delete_save()
	Main.selected_level = 1
	# Q32: the build log records the APPROVED v2 branch (v0.6.2 wires the
	# corrected title-screen-kit-v2.png as TitleArt behind the scrim).
	print("title art: v2 wired (approved branch)")

	# ============================================================ A. Q30 title locks (fresh save)
	var main = await _boot_level(1)
	_check(main != null, "Q30 boot: Level 1 boots to the title")
	if main == null:
		print("Q23 Q32 BATTERY: 0/1 PASS")
		quit(1)
		return
	_check(main.state == 0, "Q30 title: TITLE state on a fresh save")
	var hud = main.get_node("UI")
	_check(hud._level_buttons.size() == 15, "Q30 title: 15 level buttons")
	_check(hud._level_info_labels.size() == 15, "Q30 title: 15 level info labels")
	_check(not hud._level_buttons[0].disabled, "Q30 title: Level 1 button enabled")
	_check(hud._level_buttons[1].disabled, "Q30 title: Level 2 button locked until L1 is won")
	_check(hud._level_buttons[2].disabled, "Q30 title: Level 3 button locked until L2 is won")
	_check(hud._level_buttons[3].disabled, "Q30 title: Level 4 button locked until L3 is won")
	_check(hud._level_buttons[4].disabled, "Q30 title: Level 5 button locked until L4 is won")
	_check(hud._level_info_labels[3].text == "LOCKED", "Q30 title: locked Level 4 row reads LOCKED")
	_check(hud._level_info_labels[4].text == "LOCKED", "Q30 title: locked Level 5 row reads LOCKED")
	var sel_before: int = Main.selected_level
	var main_before = main
	var btn5: Button = hud._level_buttons[4]
	_click_at(btn5.get_global_rect().get_center())
	var locked_click_noop: bool = Main.selected_level == sel_before and _current_main() == main_before and main.state == 0
	var play_btn: Button = hud.get_node("TitleScreen/PlayButton")
	_click_at(play_btn.get_global_rect().get_center())
	var clicks_work: bool = main.state == 1
	if clicks_work:
		_check(locked_click_noop, "Q30 locked: clicking locked Level 5 starts nothing (PLAY click proves clicks land)")
	else:
		_note("synthetic mouse clicks do not reach HUD buttons headless; locked-button proof rests on disabled + LOCKED")
		main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
		await process_frame
	_check(main.state == 1, "Q30 title: PLAY drops straight into live play")

	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	var parts = main._particles

	# ============================================================ B. Q23 particles + Q24 shift (L1 run)
	_check(parts != null, "Q23 setup: Particles node exists on the live Main")
	_trap_main = main
	world.world_changed.connect(_on_world_burst)
	world.checkpoint_reached.connect(_on_checkpoint_fire)
	_shift_burst_seen = false
	_check(await _flip(world, "underworld"), "Q23 setup: shift to the Underworld")
	_check(_shift_burst_seen, "Q23 particles: a shift spawns a burst (world_changed trap)")
	_check(_shift_burst_amount == 14, "Q23 particles: shift burst is 14 particles")
	_check(_shift_burst_color == Color(0.68, 0.48, 1.0), "Q23 particles: shift burst tinted Underworld violet")
	_check(_shift_burst_at_player, "Q23 particles: shift burst spawns at the player position")
	_check(main._shake_time == 0.0 and main._world_root.position == Vector2.ZERO,
		"Q24 shake: SHIFT does NOT shake (shake_time stays 0, $World unmoved)")
	_shift_burst_seen = false
	_check(await _flip(world, "overworld"), "Q23 setup: shift back to the Overworld")
	_check(_shift_burst_seen and _shift_burst_amount == 14 and _shift_burst_color == Color(1.0, 0.847, 0.302),
		"Q23 particles: shift back spawns a 14-particle gold burst")
	_check(await _flip(world, "underworld"), "Q24 setup: third SHIFT flips again")
	_check(await _flip(world, "overworld"), "Q24 setup: fourth SHIFT flips back")
	for i in 30:
		await process_frame
	_check(main._world_root.position == Vector2.ZERO,
		"Q24 shake: repeated SHIFTs move $World by exactly 0 px")
	# Shard burst: OW shard [8,12] at (272,400).
	var shard_ow: Shard = null
	for s in main._shards:
		if s.world == "overworld" and s.position == Vector2(272, 400):
			shard_ow = s
	_check(shard_ow != null, "Q23 setup: L1 OW shard [8,12] found")
	player.global_position = Vector2(272, 400)
	_check(await _wait_shards(main, 1), "Q23 setup: OW shard [8,12] collects")
	var shard_burst_ok := false
	for b in _burst_children(parts):
		var cb: CPUParticles2D = b
		if cb.amount == 10 and cb.color == Color(1.0, 0.847, 0.302) and cb.position == Vector2(272, 400):
			shard_burst_ok = true
	_check(shard_burst_ok, "Q23 particles: shard collect spawns a 10-particle gold burst at the shard")
	# A burst never blocks input: SHIFT works right after the burst spawns.
	_check(await _flip(world, "underworld"), "Q23 particles: SHIFT still works right after a burst spawns (flip to UW)")
	# Death burst: the regular chaser wakes on the UW entry; park it on the player.
	var reg1: Chaser = null
	for c in main._chasers:
		reg1 = c
	_check(reg1 != null, "Q23 setup: L1 has a regular chaser")
	var deaths_before: int = main._deaths
	reg1.global_position = player.global_position
	var died := false
	for i in 30:
		await physics_frame
		if main._deaths == deaths_before + 1:
			died = true
			break
	_check(died, "Q23 setup: chaser touch kills (deaths %d)" % main._deaths)
	var death_burst_ok := false
	for b in _burst_children(parts):
		var cb: CPUParticles2D = b
		if cb.amount == 18 and cb.color == Color(1.0, 0.25, 0.35):
			death_burst_ok = true
	_check(death_burst_ok, "Q23 particles: a death spawns an 18-particle crash-red burst")
	_check(main.get_node("UI/ToastLabel").text == "CAUGHT!", "Q23 setup: touch toasts CAUGHT!")
	var live_total: int = _live_particles(parts)
	_check(live_total > 0 and live_total <= 120,
		"Q23 particles: at most 120 particles alive at any sampled frame (got %d)" % live_total)
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(80, 432),
		"Q23 setup: respawn at the L1 spawn after the catch")
	var bursts_gone := false
	for i in 150:
		await process_frame
		if _burst_children(parts).is_empty():
			bursts_gone = true
			break
	_check(bursts_gone, "Q23 particles: every burst node is freed within 2s of spawning")

	# ============================================================ C. Q25 Background in all 4 scenes
	for level_path in ["res://scenes/level_1.tscn", "res://scenes/level_2.tscn", "res://scenes/level_3.tscn", "res://scenes/level_4.tscn"]:
		var p: PackedScene = load(level_path) as PackedScene
		var inst: Node = p.instantiate()
		var b2: ColorRect = inst.get_node_or_null("World/Background") as ColorRect
		_check(b2 != null, "Q25 bg: Background exists in %s" % level_path)
		var wroot: Node = inst.get_node_or_null("World")
		_check(b2 != null and b2.z_index == -3 and wroot != null and wroot.get_child(0) == b2,
			"Q25 bg: Background in %s is z -3 and the first child of World" % level_path)
		inst.queue_free()
	await process_frame

	# ============================================================ D. Q26 L2 jump-over + Q24 crash/caught (L2 run)
	main = await _boot_level(2)
	_check(main != null, "Q26 setup: boot Level 2")
	_check(main != null and main.state == 0, "Q26 setup: Level 2 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q26 setup: PLAY drops into Level 2")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	parts = main._particles
	_trap_main = main
	_cp_toast = ""
	_cp_burst_seen = false
	world.checkpoint_reached.connect(_on_checkpoint_fire)
	var plat2: MovingPlatform = main._platforms[0]
	var reg2: Chaser = null
	var cross2: Chaser = null
	for c in main._chasers:
		if c.crossing:
			cross2 = c
		else:
			reg2 = c
	_park_chasers(main)
	# Ride the platform to B, then jump right off it: the arc passes OVER [22,13].
	var waited := 0
	while (plat2.global_position.x > 520.0 or plat2.constant_linear_velocity.x <= 0.0) and waited < 400:
		await physics_frame
		waited += 1
	player.global_position = Vector2(plat2.global_position.x, 350.0)
	var landed := false
	for i in 60:
		await physics_frame
		if player.global_position.y > 352.0 and player.is_on_floor() and player.global_position.y < 400.0:
			landed = true
			break
	_check(landed, "Q26 setup: player lands ON the L2 platform")
	var ride_ok := false
	for i in 400:
		await physics_frame
		if plat2.global_position.x >= 686.0:
			ride_ok = true
			break
	_check(ride_ok, "Q26 setup: platform reaches waypoint B (tile 21)")
	_check(player.global_position.x > 600.0,
		"Q26 setup: platform carries the player across the pit (x=%0.0f)" % player.global_position.x)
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
		"Q26 setup: jump off the platform lands past the pit (tile x=%d)" % player.get_tile_pos().x)
	_check(_cp_toast == "CHECKPOINT!", "Q26 pass-over: jumping OVER [22,13] toasts CHECKPOINT!")
	_check(world.get_checkpoint_position() == Vector2(720, 432),
		"Q26 pass-over: checkpoint is now the mid-level one [22,13]")
	_check(_cp_burst_seen and _cp_burst_amount == 8 and _cp_burst_color == Color(1.0, 0.847, 0.302),
		"Q23 particles: checkpoint spawns an 8-particle gold burst")
	# RACE FIX (M3-P2): the jump-off lands on tile 27 (centre ~873), ~8 px
	# from the gate overlap (centre > 881); the catch teleport can shove
	# the player into the gate, winning mid-test. A WIN aborts the death
	# respawn (state != PLAY), so the crash setup then runs on a dead
	# player, and a later SHIFT press hits the WIN branch -> _restart()
	# frees Main -> freed-Main cascade + hang. Move the player to the
	# checkpoint (gate-clear) before the catch; the landing + checkpoint
	# assertions above are already done.
	player.global_position = Vector2(720, 432)
	await physics_frame
	# Q24 caught shake: crossing chaser touch in its world.
	# _park_chasers switches the chasers' _process off, so the crossing
	# chaser never woke on its own (wake_x needs _process_crossing).
	# Wake it by hand for the catch test; sync_to_world arms it.
	cross2.is_active = true
	cross2.visible = true
	cross2.current_world = "overworld"
	cross2._cross_timer = 0.0
	cross2.sync_to_world("overworld")
	var bar_pos: Vector2 = (main.get_node("UI/PlayBar") as Control).global_position
	var deaths_c: int = main._deaths
	cross2.global_position = player.global_position
	var caught := false
	for i in 30:
		await physics_frame
		if main._deaths == deaths_c + 1:
			caught = true
			break
	_check(caught, "Q24 setup: crossing chaser touch kills (deaths %d)" % main._deaths)
	_check(main.get_node("UI/ToastLabel").text == "CAUGHT!", "Q24 setup: touch toasts CAUGHT!")
	var max_caught := 0.0
	var hud_moved := false
	for i in 25:
		await process_frame
		var off: Vector2 = main._world_root.position
		max_caught = maxf(max_caught, maxf(absf(off.x), absf(off.y)))
		if (main.get_node("UI/PlayBar") as Control).global_position != bar_pos:
			hud_moved = true
	_check(max_caught > 0.0 and max_caught <= 6.5,
		"Q24 shake: a chaser catch shakes at most 6 px (max %0.2f)" % max_caught)
	_check(not hud_moved, "Q24 shake: the HUD does not move during the catch shake")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(720, 432),
		"Q26 pass-over: death after the checkpoint respawns at [22,13], not the spawn")
	# Q24 crash shake: freeze the platform over the UW wall column x=18
	# (same proven pattern as the Q12–Q22 battery, section E).
	_park_chasers(main)
	var waited_e := 0
	while absf(plat2.global_position.x - 592.0) > 20.0 and waited_e < 500:
		await physics_frame
		waited_e += 1
	_check(absf(plat2.global_position.x - 592.0) <= 20.0,
		"Q24 setup: platform parked over the UW wall column (x=%0.0f)" % plat2.global_position.x)
	plat2.speed = 0.0
	player.global_position = Vector2(592.0, 350.0)
	var landed_e := false
	for i in 60:
		await physics_frame
		if player.global_position.y > 352.0 and player.is_on_floor() and player.global_position.y < 400.0:
			landed_e = true
			break
	_check(landed_e, "Q24 setup: player standing on the frozen platform over tile x=18")
	var crashes_before: int = main._phase_crashes
	var bar_pos_e: Vector2 = (main.get_node("UI/PlayBar") as Control).global_position
	_check(await _flip(world, "underworld"), "Q24 setup: shift into the Underworld on the platform")
	_check(main._phase_crashes == crashes_before + 1,
		"Q24 setup: shifting into the UW wall counts a phase crash")
	var max_crash := 0.0
	var hud_moved_e := false
	for i in 30:
		await process_frame
		var off: Vector2 = main._world_root.position
		max_crash = maxf(max_crash, maxf(absf(off.x), absf(off.y)))
		if (main.get_node("UI/PlayBar") as Control).global_position != bar_pos_e:
			hud_moved_e = true
	_check(max_crash > 0.0 and max_crash <= 8.5,
		"Q24 shake: a phase crash moves $World in (0, 8.5] px (max %0.2f)" % max_crash)
	_check(not hud_moved_e, "Q24 shake: the HUD does not move during the crash shake")
	var back_to_zero := false
	for i in 30:
		await process_frame
		if main._world_root.position == Vector2.ZERO:
			back_to_zero = true
			break
	_check(back_to_zero, "Q24 shake: the offset returns to exactly (0,0) within 0.5s of the crash")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(720, 432),
		"Q26 pass-over: respawn after the crash is still at [22,13]")
	_check(world.get_active_world_name() == "overworld", "Q24 setup: back in the Overworld after the crash")
	plat2.speed = 40.0
	# Pause reset (direct drive, same as m3_p0a smoke section 7: the live
	# crash above proves the shake; this proves the pause path on the live Main).
	main._start_shake(8.0, 0.35)
	main._process(1.0 / 60.0)
	_check(main._world_root.position != Vector2.ZERO, "Q24 pause: shake is offset before pausing")
	main._toggle_pause()
	_check(main._shake_time == 0.0, "Q24 pause: pausing mid-shake clears _shake_time")
	_check(main._world_root.position == Vector2.ZERO, "Q24 pause: pausing mid-shake resets $World to (0,0)")
	main._toggle_pause()
	_check(not paused, "Q24 pause: second _toggle_pause resumes")

	# ============================================================ E. Q26 L2 walk-through (fresh L2 run)
	main = await _boot_level(2)
	_check(main != null and main.state == 0, "Q26 setup: fresh Level 2 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q26 setup: PLAY drops into the fresh Level 2 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_trap_main = main
	_cp_toast = ""
	world.checkpoint_reached.connect(_on_checkpoint_fire)
	_park_chasers(main)
	player.global_position = Vector2(688, 432)
	await physics_frame
	Input.action_press("move_right")
	var cp_ok := false
	for i in 60:
		await physics_frame
		if world.get_checkpoint_position() == Vector2(720, 432):
			cp_ok = true
			break
	Input.action_release("move_right")
	_check(cp_ok, "Q26 walk: walking right reaches the checkpoint tile [22,13]")
	_check(_cp_toast == "CHECKPOINT!", "Q26 walk: walking through [22,13] toasts CHECKPOINT! (old behaviour kept)")

	# ============================================================ F. Q25 crossfade + Q26 L3 + Q26 L1
	main = await _boot_level(3)
	_check(main != null and main.state == 0, "Q25 setup: Level 3 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q25 setup: PLAY drops into Level 3")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	var bg: ColorRect = main.get_node("World/Background")
	var sky: Color = Color(0.31, 0.69, 0.91)
	var violet: Color = Color(0.16, 0.08, 0.32)
	var near_black: Color = Color(0.04, 0.03, 0.06)
	_check(_color_close(bg.color, sky, 0.02), "Q25 bg: Background starts sky blue on L3")
	_check(WorldManager.CROSSFADE_TIME == 0.25, "Q25 bg: crossfade is 0.25s")
	_check(await _flip(world, "underworld"), "Q25 setup: shift to the Underworld")
	var reached_violet := false
	for i in 120:
		await process_frame
		if _color_close(bg.color, violet, 0.02):
			reached_violet = true
			break
	_check(reached_violet, "Q25 bg: Background reaches deep violet within 0.02 after the shift")
	await create_timer(0.4).timeout
	_check(absf(main.get_node("World/OverworldLayer").modulate.a - 0.35) < 0.03
		and absf(main.get_node("World/UnderworldLayer").modulate.a - 1.0) < 0.03,
		"Q25 bg: layers still ghost at 35% after the crossfade (OW 35%, UW solid)")
	_park_chasers(main)
	_check(await _flip(world, "void"), "Q25 setup: shift to the Void")
	var reached_black := false
	for i in 120:
		await process_frame
		if _color_close(bg.color, near_black, 0.02):
			reached_black = true
			break
	_check(reached_black, "Q25 bg: Background reaches near-black within 0.02 after the shift to the Void")
	await create_timer(0.4).timeout
	_check(absf(main.get_node("World/VoidLayer").modulate.a - 1.0) < 0.03
		and absf(main.get_node("World/OverworldLayer").modulate.a - 0.35) < 0.03,
		"Q25 bg: Void solid, OW ghosted 35% after the Void crossfade")
	_check(await _flip(world, "overworld"), "Q25 setup: shift back to the Overworld")
	var reached_sky := false
	for i in 120:
		await process_frame
		if _color_close(bg.color, sky, 0.02):
			reached_sky = true
			break
	_check(reached_sky, "Q25 bg: Background returns to sky blue within 0.02")
	world.reset_level()
	_check(_color_close(bg.color, sky, 0.001), "Q25 bg: reset_level() restores sky blue")
	# Q26 L3 checkpoint [17,13]: walk through it from the left.
	_trap_main = main
	_cp_toast = ""
	world.checkpoint_reached.connect(_on_checkpoint_fire)
	_park_chasers(main)
	player.global_position = Vector2(512, 432)
	await physics_frame
	Input.action_press("move_right")
	var cp3_ok := false
	for i in 60:
		await physics_frame
		if world.get_checkpoint_position() == Vector2(560, 432):
			cp3_ok = true
			break
	Input.action_release("move_right")
	_check(cp3_ok, "Q26 walk: walking right on L3 reaches the checkpoint tile [17,13]")
	_check(_cp_toast == "CHECKPOINT!", "Q26 walk: walking through [17,13] toasts CHECKPOINT!")
	# Q26 L1 unchanged: only checkpoint is the spawn.
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q26 setup: Level 1 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q26 setup: PLAY drops into Level 1")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_check(world._checkpoints == [Vector2i(2, 13)], "Q26 L1: only checkpoint is the spawn [2,13]")
	_check(world._checkpoint_index == 0, "Q26 L1: checkpoint index starts at 0")
	var deaths_l1: int = main._deaths
	# Drop the player at the GAP CENTRE (384,400), not the edge (368,400):
	# at x=368 the 32-wide shape's left edge aligns exactly with tile
	# x=10's right edge (352) and the body balances on the floor corner
	# forever (probe_col: y frozen at ~432, vy growing past 1200, no
	# death). A real player never lands at that exact zero-velocity
	# alignment; the centre is the honest fall test (probe_gap).
	player.global_position = Vector2(384, 400)
	var died_l1 := false
	for i in 120:
		await physics_frame
		if main._deaths == deaths_l1 + 1:
			died_l1 = true
			break
	_check(died_l1, "Q26 L1: falling into the gap kills")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(80, 432),
		"Q26 L1: death respawns at the spawn (unchanged, no mid checkpoint)")
	_check(world._checkpoint_index == 0, "Q26 L1: checkpoint index never advances past 0")

	# ============================================================ G. Q30 L3 win -> L4 + Q23 win burst + Q24 win shake
	main = await _boot_level(3)
	_check(main != null and main.state == 0, "Q30 setup: Level 3 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q30 setup: PLAY drops into Level 3")
	player = main.get_node("World/Player")
	_check(main._par_time == 90.0, "Q30 setup: Level 3 par is 90.0")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q30 setup: entering the Rift Gate wins Level 3")
	_check(SaveManager.new().get_unlocked_level() == 4, "Q30 unlocks: winning L3 sets unlocked_level to 4")
	var win_burst_ok := false
	for b in _burst_children(main._particles):
		var cb: CPUParticles2D = b
		if cb.amount == 26 and cb.color == Color(1.0, 0.847, 0.302) and cb.position == Vector2(912, 432):
			win_burst_ok = true
	_check(win_burst_ok, "Q23 particles: a win spawns a 26-particle gold burst at the gate")
	var max_win := 0.0
	for i in 30:
		await process_frame
		var off: Vector2 = main._world_root.position
		max_win = maxf(max_win, maxf(absf(off.x), absf(off.y)))
	_check(max_win <= 3.5, "Q24 shake: a win shakes at most 3 px (max %0.2f)" % max_win)
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var main_n = await _wait_new_main(main)
	_check(main_n != null and main_n != main, "Q30 NEXT: Level 3 win NEXT loads Level 4")
	_check(main_n.state == 1, "Q30 NEXT: Level 4 loads straight into PLAY (auto-start)")
	_check(main_n._par_time == 120.0, "Q30 NEXT: Level 4 par is 120.0")
	_check(main_n._shards_total == 9, "Q30 NEXT: Level 4 has 9 shards")

	# ============================================================ H. Q27 L4 win path (fresh L4 run)
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q27 setup: Level 4 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q27 setup: PLAY drops into Level 4")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	var ow_plat: MovingPlatform = null
	var void_plat: MovingPlatform = null
	for p in main._platforms:
		if p.platform_world == "overworld":
			ow_plat = p
		else:
			void_plat = p
	_check(ow_plat != null and void_plat != null, "Q27 setup: L4 has one OW + one Void platform")
	# (1) Gap jump x=7-9.
	_check(await _l4_gap_jump(main), "Q27 win: jump clears the 3-wide gap at x=7-9 (tile x=%d)" % player.get_tile_pos().x)
	_check(player.alive, "Q27 win: alive after the gap jump")
	# (2) Wall at x=15 + Void gate pass.
	_check(await _l4_gate_pass(main), "Q27 win: Void gate pass gets the player past the wall (x=%0.0f)" % player.global_position.x)
	# (3) OW platform ride from x=16 to x=21.
	_check(await _flip(world, "overworld"), "Q27 setup: shift back to the Overworld")
	_park_chasers(main)
	var waited_p := 0
	while not (ow_plat._direction == 1 and ow_plat.global_position.x <= 600.0) and waited_p < 700:
		await physics_frame
		waited_p += 1
	_check(ow_plat._direction == 1 and ow_plat.global_position.x <= 600.0,
		"Q27 setup: OW platform heading right near the player (x=%0.0f)" % ow_plat.global_position.x)
	player.global_position = Vector2(ow_plat.global_position.x, 340.0)
	var boarded := false
	for i in 60:
		await physics_frame
		if player.global_position.y > 342.0 and player.is_on_floor() and player.global_position.y < 400.0:
			boarded = true
			break
	_check(boarded, "Q27 win: player boards the Overworld platform")
	var rode := false
	for i in 400:
		await physics_frame
		if ow_plat.global_position.x >= 680.0:
			rode = true
			break
	_check(rode, "Q27 win: platform rides to waypoint B x=21 (x=%0.0f)" % ow_plat.global_position.x)
	_check(player.global_position.x > 600.0,
		"Q27 win: the platform carries the player (+%0.0fpx)" % player.global_position.x)
	# (4) Step off onto the OW floor at x=23-24.
	Input.action_press("move_right")
	var stepped := false
	for i in 60:
		await physics_frame
		if player.is_on_floor() and player.global_position.y > 400.0 and player.get_tile_pos().x >= 23:
			stepped = true
			break
	Input.action_release("move_right")
	_check(stepped, "Q27 win: step off the platform onto the Overworld floor at x=23-24 (tile x=%d)" % player.get_tile_pos().x)
	_check(player.alive, "Q27 win: alive after stepping off")
	# (5) End jump over the 3-wide pit x=25-27, land the gate island x=28-29.
	_park_chasers(main)
	Input.action_press("move_right")
	var ejumped := false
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
		if ejumped and player.is_on_floor() and player.global_position.y > 400.0:
			landed_e2 = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check(won_e or (landed_e2 and player.get_tile_pos().x >= 28),
		"Q27 win: end jump lands on the gate island x=28-29 (tile x=%d, won=%s)" % [player.get_tile_pos().x, str(won_e)])
	_check(player.alive, "Q27 win: alive after the end jump")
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
		_check(won_p, "Q27 win: walking into the Rift Gate wins Level 4")
	else:
		_note("end jump won mid-air; the gate walk is skipped")
	_check(main.state == 2, "Q27 win: Level 4 won via the intended route")

	# ============================================================ I. Q27 platform load-bearing (fresh L4, platform removed)
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q27 setup: fresh Level 4 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q27 setup: PLAY drops into the fresh Level 4 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	var ow_plat2: MovingPlatform = null
	for p in main._platforms:
		if p.platform_world == "overworld":
			ow_plat2 = p
	_check(ow_plat2 != null, "Q27 setup: OW platform found for the removal test")
	main._platforms.erase(ow_plat2)
	ow_plat2.queue_free()
	await process_frame
	_park_chasers(main)
	_check(await _l4_gap_jump(main), "Q27 load-bearing: gap jump still works with the platform removed")
	_check(await _l4_gate_pass(main), "Q27 load-bearing: Void gate pass still works with the platform removed")
	_check(await _flip(world, "overworld"), "Q27 setup: shift back to the Overworld")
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
	# floor height, tile x>=24) — not raw max_x: a jumper who falls short
	# slides down the far floor's left wall corner and their centre can
	# read x=770 without ever standing on the floor (run 2: max x=770,
	# died in the pit). The y<440 clause separates standing on top
	# (centre y=432) from sliding down the side (centre y>448).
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
	_check(died_lb, "Q27 load-bearing: without the platform the same route dies in the pit")
	_check(not reached_floor, "Q27 load-bearing: the jump never lands on the far floor (max x=%0.0f)" % max_x)
	_check(main.state == 1, "Q27 load-bearing: the win is unreachable without the platform (still PLAY)")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(80, 432),
		"Q27 load-bearing: respawn at the spawn after the pit death")
	# Variant: the Void-floor jump-shift. With the platform removed, a
	# player could also jump from the Void floor's edge (the Void floor
	# runs to x=16) and shift to the Overworld mid-air. The corrected
	# grid ends every floor at x=16, so the farthest reach is
	# 544 + 22 (coyote) + 183 = 749 px, still short of the far floor.
	player.global_position = Vector2(528, 432)
	await _flip(world, "underworld")
	await _flip(world, "void")
	_park_chasers(main)
	# Hold move_right through the whole flight: releasing it right after
	# the jump press leaves the player with no horizontal velocity, so
	# they hop straight up and land back on the Void floor (run 2:
	# max x=543, no death). The jump must carry them right into the pit.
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
	_check(died_js, "Q27 load-bearing: the Void-floor jump-shift dies in the pit")
	_check(not reached_js, "Q27 load-bearing: the jump-shift never lands on the far floor (max x=%0.0f)" % max_js)
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(80, 432),
		"Q27 load-bearing: respawn at the spawn after the jump-shift death")

	# ============================================================ J. Q27 Void shard [24,10] (fresh L4 run)
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q27 setup: fresh Level 4 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q27 setup: PLAY drops into the fresh Level 4 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	var void_plat_j: MovingPlatform = null
	for p in main._platforms:
		if p.platform_world == "void":
			void_plat_j = p
	_check(void_plat_j != null, "Q27 setup: Void float platform found")
	_check(await _l4_gap_jump(main), "Q27 setup: gap jump works on the shard run")
	_check(await _l4_gate_pass(main), "Q27 setup: Void gate pass works on the shard run")
	_check(await _flip(world, "overworld"), "Q27 setup: shift back to the Overworld")
	world._process(4.0)
	_check(is_equal_approx(world.meter, 100.0), "Q27 setup: full meter before the Void ride")
	_park_chasers(main)
	var waited_j := 0
	while not (void_plat_j._direction == 1 and void_plat_j.global_position.x <= 760.0) and waited_j < 700:
		await physics_frame
		waited_j += 1
	_check(void_plat_j._direction == 1 and void_plat_j.global_position.x <= 760.0,
		"Q27 setup: float platform heading right near the player (x=%0.0f)" % void_plat_j.global_position.x)
	_check(await _flip(world, "underworld"), "Q27 setup: shift to the Underworld")
	_check(await _flip(world, "void"), "Q27 setup: shift to the Void")
	_check(absf(void_plat_j.modulate.a - 1.0) < 0.01, "Q27 setup: float platform solid in the Void")
	# The flips re-activate the regular chaser (activate() turns its
	# _process back on), so park it again before boarding.
	_park_chasers(main)
	player.global_position = Vector2(void_plat_j.global_position.x, 340.0)
	var boarded_j := false
	for i in 60:
		await physics_frame
		if player.global_position.y > 342.0 and player.is_on_floor() and player.global_position.y < 400.0:
			boarded_j = true
			break
	_check(boarded_j, "Q27 shard: player boards the Void float platform")
	var rode_j := false
	for i in 240:
		await physics_frame
		if void_plat_j.global_position.x >= 752.0:
			rode_j = true
			break
	_check(rode_j, "Q27 shard: ride reaches x>=752 (x=%0.0f)" % void_plat_j.global_position.x)
	# Jump for the [24,10] shard, shift to the Overworld mid-air, land the island.
	# The gap jump at the start of this run already banks OW [5,12]
	# (probe_s5: the jump arc passes within 29 px of it), so the run
	# holds 1 shard before the jump-off — expect one MORE, not == 1.
	var shards_before_jump: int = main._shards_collected
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 8:
		await physics_frame
	Input.action_release("jump")
	_check(await _flip(world, "overworld"), "Q27 setup: mid-air shift to the Overworld")
	var got_shard := false
	var landed_j := false
	for i in 90:
		await physics_frame
		if main._shards_collected == shards_before_jump + 1:
			got_shard = true
		if main.state == 2 or (player.is_on_floor() and player.global_position.y > 400.0):
			landed_j = true
			break
	Input.action_release("move_right")
	_check(got_shard, "Q27 shard: the Void shard [24,10] collects from the jump")
	_check(landed_j, "Q27 shard: lands after the mid-air shift (or wins mid-air)")
	_check(player.alive, "Q27 shard: alive after the jump-off")
	_check(player.global_position.x > 860.0 or main.state == 2,
		"Q27 shard: lands past the end pit (x=%0.0f)" % player.global_position.x)

	# ============================================================ K. Q28 all 9 shards + Gold (fresh L4 run)
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q28 setup: fresh Level 4 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q28 setup: PLAY drops into the fresh Level 4 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	player.global_position = Vector2(176, 400)
	_check(await _wait_shards(main, 1), "Q28 gold: OW shard [5,12] collects")
	player.global_position = Vector2(432, 400)
	_check(await _wait_shards(main, 2), "Q28 gold: OW shard [13,12] collects")
	_check(await _flip(world, "underworld"), "Q28 setup: shift to the Underworld")
	_park_chasers(main)
	player.global_position = Vector2(336, 400)
	_check(await _wait_shards(main, 3), "Q28 gold: UW shard [10,12] collects")
	player.global_position = Vector2(528, 400)
	_check(await _wait_shards(main, 4), "Q28 gold: UW shard [16,12] collects")
	player.global_position = Vector2(912, 400)
	_check(await _wait_shards(main, 5), "Q28 gold: UW shard [28,12] collects")
	player.global_position = Vector2(400, 432)
	await physics_frame
	_check(await _flip(world, "void"), "Q28 setup: shift to the Void")
	_park_chasers(main)
	player.global_position = Vector2(400, 400)
	_check(await _wait_shards(main, 6), "Q28 gold: Void shard [12,12] collects")
	player.global_position = Vector2(528, 336)
	_check(await _wait_shards(main, 7), "Q28 gold: Void shard [16,10] collects")
	player.global_position = Vector2(784, 336)
	_check(await _wait_shards(main, 8), "Q28 gold: Void shard [24,10] collects")
	# Same deterministic pit death as _collect_l4_eight: the float
	# platform can catch the falling player, so teleport above the spawn
	# in the Void (far left of the platform's x-range) and wait out the
	# respawn instead of assuming the fall kills.
	player.global_position = Vector2(80, 300)
	var respawned_k := false
	for i in 150:
		await physics_frame
		if player.alive and player.global_position == Vector2(80, 432):
			respawned_k = true
			break
	_check(respawned_k, "Q28 setup: respawn at the spawn after the Void pit fall")
	_check(world.get_active_world_name() == "overworld", "Q28 setup: back in the Overworld after the respawn")
	player.global_position = Vector2(912, 400)
	var got9 := false
	for i in 30:
		await physics_frame
		if main._shards_collected == 9:
			got9 = true
			break
	_check(got9, "Q28 gold: all 9 shards collectible in one run (3/3/3 by world)")
	_check(await _wait_state(main, 2), "Q28 gold: entering the Rift Gate wins with all 9 shards")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: GOLD",
		"Q28 ranks: all shards + under par -> GOLD")
	_check(SaveManager.new().get_rank("level_4") == "gold", "Q28 ranks: stored rank for Level 4 is gold")
	var best4: Dictionary = SaveManager.new().get_best_for("level_4")
	_check(float(best4.get("time", 0.0)) > 0.0 and float(best4.get("time", 0.0)) < 120.0,
		"Q28 bests: gold L4 best is under par (t=%0.1fs)" % float(best4.get("time", 0.0)))

	# ============================================================ L. Q28 Bronze replay never lowers the rank
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_l = await _wait_new_main(main)
	_check(main_l != null and main_l != main, "Q28 REPLAY: gold win REPLAY reloads L4")
	_check(main_l.state == 1 and main_l._elapsed < 0.5, "Q28 REPLAY: bronze replay starts fresh in PLAY")
	main = main_l
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q28 bronze: replay win with 0 shards")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Q28 ranks: finish with 0 shards -> BRONZE")
	_check(not main.get_node("UI/WinScreen/WinNewBestLabel").visible,
		"Q28 ranks: NEW BEST RANK! hidden when the run rank is worse than stored gold")
	_check(SaveManager.new().get_rank("level_4") == "gold",
		"Q28 ranks: stored rank stays gold after a bronze replay")

	# ============================================================ M. Q28 par-exact Silver (live + exact boundary)
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_m = await _wait_new_main(main)
	_check(main_m != null and main_m != main, "Q28 REPLAY: bronze win REPLAY reloads L4 again")
	main = main_m
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_check(await _collect_l4_eight(main) == 8, "Q28 silver: 8 shards collected on the par run")
	main._elapsed = 120.0
	player.global_position = Vector2(912, 400)
	_check(await _wait_state(main, 2), "Q28 silver: entering the gate wins at par")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: SILVER",
		"Q28 ranks: all shards at par or slower -> SILVER, not GOLD")
	_check(SaveManager.new().get_rank("level_4") == "gold",
		"Q28 ranks: stored rank still gold after a silver run")
	# Exact boundary: 120.0 exactly is NOT Gold. Direct _on_win() with the
	# 9th shard banked through the real collect handler (same precedent as
	# the Q12–Q22 battery section H par-exact test).
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_m2 = await _wait_new_main(main)
	_check(main_m2 != null and main_m2 != main, "Q28 REPLAY: silver win REPLAY reloads L4 again")
	main = main_m2
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_check(await _collect_l4_eight(main) == 8, "Q28 silver: 8 shards collected on the par-exact run")
	var ow28: Shard = null
	for s in main._shards:
		if s.world == "overworld" and s.position == Vector2(912, 400):
			ow28 = s
	_check(ow28 != null, "Q28 silver: OW shard [28,12] found")
	main._on_shard_collected(ow28)
	_check(main._shards_collected == 9, "Q28 silver: 9th shard banked through the real collect handler")
	main._elapsed = 120.0
	main._on_win()
	_check(main.state == 2, "Q28 silver: direct _on_win reaches WIN at exactly 120.0s")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: SILVER",
		"Q28 ranks: all shards at exactly 120.0s -> SILVER, not GOLD")
	_check(SaveManager.new().get_rank("level_4") == "gold",
		"Q28 ranks: stored rank still gold after the par-exact run")

	# ============================================================ N. Q29 L4 no-checkpoint (fresh L4 run)
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q29 setup: fresh Level 4 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q29 setup: PLAY drops into the fresh Level 4 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	player.global_position = Vector2(608, 400)
	var deaths_n: int = main._deaths
	var died_n := false
	for i in 120:
		await physics_frame
		if main._deaths == deaths_n + 1:
			died_n = true
			break
	_check(died_n, "Q29 setup: falling into the pit kills")
	_check(world._checkpoint_index == 0, "Q29 no-checkpoint: the run's checkpoint never advances past index 0")
	_check(world.get_checkpoint_position() == Vector2(80, 432),
		"Q29 no-checkpoint: checkpoint stays the spawn [2,13]")
	_check(main._deaths == deaths_n + 1, "Q29 no-checkpoint: deaths increment")
	var respawned_n := false
	for i in 90:
		await physics_frame
		if player.alive and player.global_position == Vector2(80, 432):
			respawned_n = true
			break
	_check(respawned_n, "Q29 no-checkpoint: a death anywhere respawns at the spawn [2,13]")
	var t0: float = main._elapsed
	for i in 60:
		await physics_frame
	_check(main._elapsed > t0 + 0.5,
		"Q29 timer: the timer keeps running after respawn (t=%0.2fs, was %0.2fs)" % [main._elapsed, t0])
	_check(main._elapsed > 1.0, "Q29 timer: no fresh timer on death (elapsed %0.2fs, not reset)" % main._elapsed)
	_check(main.state == 1, "Q29 no-checkpoint: still PLAY after the respawn")

	# ============================================================ O. Q30 NEXT L4 -> L5 + NEXT L5 -> L6 + REPLAY
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q30 setup: fresh Level 4 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q30 setup: PLAY drops into the fresh Level 4 run")
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q30 setup: entering the Rift Gate wins Level 4")
	_check(SaveManager.new().get_unlocked_level() == 5, "Q30 unlocks: winning L4 sets unlocked_level to 5")
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var main_o = await _wait_new_main(main)
	_check(main_o != null and main_o != main, "Q30 NEXT: Level 4 win NEXT loads Level 5")
	_check(main_o.state == 1, "Q30 NEXT: Level 5 loads straight into PLAY (auto-start)")
	_check(main_o._par_time == 150.0, "Q30 NEXT: Level 5 par is 150.0")
	_check(main_o._shards_total == 9, "Q30 NEXT: Level 5 has 9 shards")
	main = main_o
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q30 setup: entering the Rift Gate wins Level 5")
	main.get_node("UI/WinScreen/NextButton").emit_signal("pressed")
	var main_o6 = await _wait_new_main(main)
	_check(main_o6 != null and main_o6 != main, "Q30 NEXT: Level 5 win NEXT loads Level 6")
	_check(main_o6.state == 1, "Q30 NEXT: Level 6 loads straight into PLAY (auto-start)")
	_check(main_o6._par_time == 165.0, "Q30 NEXT: Level 6 par is 165.0")
	_check(main_o6._shards_total == 9, "Q30 NEXT: Level 6 has 9 shards")
	main = main_o6
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q30 setup: entering the Rift Gate wins Level 6")
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_o2 = await _wait_new_main(main)
	_check(main_o2 != null and main_o2 != main, "Q30 REPLAY: L6 REPLAY reloads Level 6")
	_check(main_o2.state == 1 and main_o2._elapsed < 0.5,
		"Q30 REPLAY: fresh L6 run starts in PLAY with elapsed ~0")

	# ============================================================ P. Q31 save migration to 15 levels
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
	_check(main != null and main.state == 0, "Q31 migration: v0.4.0-shape save boots to the title")
	var mig_best6: Dictionary = SaveManager.new().get_best_for("level_6")
	_check(float(mig_best6.get("time", -1.0)) == 0.0 and int(mig_best6.get("shards", -1)) == 0,
		"Q31 migration: bests gains level_6 defaults (zeros)")
	_check(SaveManager.new().get_rank("level_15") == "", "Q31 migration: ranks gains level_15 empty")
	_check(SaveManager.new().get_unlocked_level() == 4, "Q31 migration: unlocked_level preserved at 4")
	var saved_text: String = FileAccess.get_file_as_string("user://shiftworlds.save.v1")
	_check(saved_text.contains("level_15"), "Q31 migration: repair persisted to disk")
	main = await _boot_level(4)
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q31 setup: entering the Rift Gate wins Level 4")
	_check(SaveManager.new().get_unlocked_level() == 5,
		"Q31 unlocks: winning L4 unlocks L5 on the migrated save")
	var garbage_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	garbage_file.store_string("NOT JSON {{{ garbage bytes !!!")
	garbage_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q31 corrupt: garbage save boots to the title")
	_check(is_equal_approx(float(SaveManager.new().get_best_for("level_1").get("time", 0.0)), 0.0),
		"Q31 corrupt: best resets to 0 on a garbage save")
	_check(SaveManager.new().get_unlocked_level() == 1, "Q31 corrupt: unlocked_level resets to 1")
	_check(SaveManager.new().get_best_for("level_15").has("time"),
		"Q31 corrupt: repaired save includes level_15")
	var repaired_text: String = FileAccess.get_file_as_string("user://shiftworlds.save.v1")
	var repaired_json: Variant = JSON.parse_string(repaired_text)
	_check(repaired_json is Dictionary and int((repaired_json as Dictionary).get("version", 0)) == 1,
		"Q31 corrupt: the save file is valid JSON again after boot (repair persisted)")
	_delete_save()

	# ============================================================ Q. Q32 title art (APPROVED v2 branch)
	# v0.6.2 wires the corrected ForgeGUI title art (title-screen-kit-v2.png:
	# "SHIFTWORLDS", pills 1-18, real mission lines, watermark removed) as a
	# TitleArt TextureRect behind the 0.95 scrim. The unapproved art stays
	# unwired: key-art-1920x1080.png (verdict pending) and kit v1 ("FLIPWORLD").
	print("title art: v2 wired (approved branch)")
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q32 setup: Level 1 boots to the title")
	var hud32 = main.get_node("UI")
	var title_art = hud32.find_child("TitleArt", true, false)
	_check(title_art != null and title_art is TextureRect,
		"Q32 title art: TitleArt TextureRect exists under the HUD")
	var title_screen: Control = hud32.get_node("TitleScreen")
	_check(title_screen.get_child(0) == title_art,
		"Q32 title art: TitleArt is the first child of TitleScreen (behind the scrim)")
	var art_path := ""
	if title_art != null and title_art is TextureRect and (title_art as TextureRect).texture != null:
		art_path = (title_art as TextureRect).texture.resource_path
	_check(art_path.ends_with("title-screen-kit-v2.png"),
		"Q32 title art: TitleArt texture is the corrected v2 art (title-screen-kit-v2.png)")
	var bad_texture := false
	for child in title_screen.get_children():
		if child is TextureRect and (child as TextureRect).texture != null:
			var p := (child as TextureRect).texture.resource_path
			if p.ends_with("key-art-1920x1080.png") or p.ends_with("title-screen-kit-v1.png"):
				bad_texture = true
	_check(not bad_texture, "Q32 title art: no unapproved art wired (no key art, no kit v1)")
	var title_label: Label = hud32.get_node("TitleScreen/TitleLabel")
	_check(title_label.text == "SHIFTWORLDS", "Q32 title art: title text is byte-identical to M2 (SHIFTWORLDS)")
	var tagline_label: Label = hud32.get_node("TitleScreen/TaglineLabel")
	_check(tagline_label.text == "One button flips the world.",
		"Q32 title art: tagline is byte-identical to M2 (One button flips the world.)")

	print("Q23 Q32 BATTERY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
