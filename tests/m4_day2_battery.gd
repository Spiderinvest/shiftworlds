extends SceneTree

# SHIFTWORLDS M4 Day 2 battery: Rift Spikes + Lantern Shards (Q39–Q43).
# Run: godot --headless --script res://tests/m4_day2_battery.gd
# Prints M4 DAY2 BATTERY: X/Y PASS and quits with 0 on green.
# Same harness pattern as m4_day1_battery.gd: real boot (main.tscn as
# the current scene, driven like a player: real title buttons, real Input
# actions, real scene reloads).
#
# DAY 2a BUG FOUND BY THIS BATTERY'S PROBE (fixed 2026-11-15, before the
# battery was written): the spike nodes were placed at row-12 height
# (y=400), floating a full tile above the floor, with a 26x26 hitbox
# (y 387-413) that never overlapped a walking player's box (top y=416)
# — standing/walking into a spike did nothing, while jumping over it
# from the adjacent tile died on the tall hitbox. Fix: the three spike
# nodes moved down to the floor tile (y=432) and the hitbox resized to
# 26x20 at +3y (y 425-445). Columns/worlds unchanged ([13] OW, [12] UW,
# [14] Void). Probe-verified after the fix: stand/walk kills, jumps
# from the tile before it clear, ghosted spikes harmless.
#
# SPIKE GEOMETRY (a standing player's 32-wide box makes each spike
# lethal over a 58-px centre range, so the jump must start early, from
# the tile before the spike — "from the tile before it" means the jump
# originates in that tile, from its approach side; a takeoff from the
# adjacent tile's centre is already inside the lethal x-range and dies,
# which is the same physics as any 1-tile ground hazard):
# - OW spike (tile 13): lethal centres (403,461). Jump from tile 12's
#   left edge (x~384); the x=15 wall catches the landing at tile 14.
# - UW spike (tile 12): lethal centres (371,429). Jump from tile 11's
#   left edge (x~352); lands on the long UW floor.
# - Void spike (tile 14): lethal centres (435,493). Jump from tile 13's
#   left edge (x~416); release move_right at x>=496 so the player
#   drops onto tile 15 instead of overshooting the short Void floor.
# The gate-corridor reposition (Q34's route) walks left in the UW only
# to x<=434 (the 6-px window [429,435] between the UW and Void spikes)
# and then left in the Void to x<=418 before jumping.
#
# Q39 Spike kills only in its world.
# Q40 Spike death flow (counter, checkpoint respawn, shake, crash SFX).
# Q41 Lantern shard refills the meter (+40, clamped) and counts for nothing.
# Q42 Lantern shard does not count toward the rank/shard total.
# Q43 L5 stays winnable with spikes + lanterns (route + three spike jumps).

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


## Waits up to n physics frames for main._deaths to exceed `before`.
## Returns the death count delta (0 or 1+).
func _wait_death(main, before: int, n: int = 90) -> int:
	for i in n:
		await physics_frame
		if main._deaths > before:
			return main._deaths - before
	return 0


## Waits up to n physics frames for the player to be alive at `pos`
## (the respawn after a death), or returns false.
func _wait_respawn_at(main, pos: Vector2, n: int = 90) -> bool:
	var player = main.get_node("World/Player")
	for i in n:
		await physics_frame
		if player.alive and player.global_position == pos:
			return true
	return player.alive and player.global_position == pos


func _toast(main) -> String:
	return (main.get_node("UI/ToastLabel") as Label).text


func _death_text(main) -> String:
	return (main.get_node("UI/DeathOverlay/DeathLabel") as Label).text


## Unlock audio the way a real gesture does. AudioManager only plays SFX
## after a real InputEvent (its _input unlocks on key/mouse/touch/joypad);
## the battery drives buttons via emit_signal, which never reaches _input,
## so without this every play_sfx call returns early and _sfx_index never
## advances. KEY_NONE is harmless to gameplay (no action matches it).
func _unlock_audio() -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame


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
## The repositioning windows are narrow — a standing player's 32-wide
## box makes each spike lethal over a 58-px centre range, so:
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


## Jumps one spike from the tile before it: teleport to the tile's left
## edge (from_x), jump + hold right, release right at stop_x (0 = hold
## all the way; the wall / long floor catches the landing), and wait
## for a landing past the spike. Returns true if the player clears it
## alive with no death. `world_name` is the world the spike lives in;
## the caller flips there first (or the player is already there).
func _jump_spike(main, from_x: float, stop_x: float, land_x: float) -> bool:
	var player = main.get_node("World/Player")
	var deaths_before: int = main._deaths
	player.global_position = Vector2(from_x, 432)
	await physics_frame
	Input.action_press("move_right")
	Input.action_press("jump")
	var airborne := false
	var cleared := false
	for i in 90:
		await physics_frame
		if main._deaths > deaths_before:
			break
		if not player.is_on_floor():
			airborne = true
		if stop_x > 0.0 and player.global_position.x >= stop_x:
			Input.action_release("move_right")
		if airborne and player.is_on_floor() and player.global_position.x >= land_x:
			cleared = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	return cleared and main._deaths == deaths_before and player.alive


## Collects one lantern shard by teleporting onto it, waits for the
## "LANTERN LIT!" toast, and puts the player back at the spawn (the
## player falls into a pit under both lanterns; teleporting back is
## deterministic either way). Returns the meter right after the
## collect, or -1.0 if the toast never appears. The caller freezes the
## world process first if it needs an exact meter reading (the
## Overworld refills 25/s, which would blur a +40 measurement).
## Detect the collect by the shard's own _taken flag. Toast text is NOT a
## signal (_hide_toast only hides the label and never clears .text, so a
## toast-based probe trips on the stale text and returns before the
## overlap registers), and the meter is NOT a signal either (the
## Overworld refills it continuously when the world isn't frozen, as in
## Q42). _taken is set synchronously in _try_collect, before the pop.
func _collect_lantern(main, lantern) -> float:
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	player.global_position = lantern.global_position
	for i in 30:
		await physics_frame
		if lantern._taken:
			var meter_after: float = world.meter
			player.global_position = Vector2(80, 432)
			for j in 10:
				await physics_frame
			return meter_after
	return -1.0


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ============================================================ A. Q39 spike kills only in its world
	var main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q39 setup: Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q39 setup: PLAY drops into Level 5")
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._spikes.size() == 3, "Q39 setup: Level 5 has 3 spikes")
	var spike_ow: RiftSpike = null
	var spike_uw: RiftSpike = null
	var spike_void: RiftSpike = null
	for s in main._spikes:
		if s.world == "overworld":
			spike_ow = s
		elif s.world == "underworld":
			spike_uw = s
		else:
			spike_void = s
	_check(spike_ow != null and spike_ow.position == Vector2(432, 432),
		"Q39 setup: Overworld spike at [13,12] floor tile (432,432)")
	_check(spike_uw != null and spike_uw.position == Vector2(400, 432),
		"Q39 setup: Underworld spike at [12,12] floor tile (400,432)")
	_check(spike_void != null and spike_void.position == Vector2(464, 432),
		"Q39 setup: Void spike at [14,12] floor tile (464,432)")
	_check(spike_ow.active and spike_ow.monitoring, "Q39 setup: OW spike active in the Overworld")
	_check(not spike_uw.active and not spike_uw.monitoring, "Q39 setup: UW spike ghosted in the Overworld")
	_check(not spike_void.active and not spike_void.monitoring, "Q39 setup: Void spike ghosted in the Overworld")
	_check(is_equal_approx(spike_uw.modulate.a, 0.35), "Q39 setup: ghosted UW spike renders at 35%")
	# (a) Standing on the Overworld spike tile in the Overworld kills.
	var d0: int = main._deaths
	player.global_position = Vector2(432, 432)
	_check(await _wait_death(main, d0, 60) == 1, "Q39 kill: standing on the OW spike tile kills")
	_check(_toast(main) == "SPIKED!", "Q39 kill: death toasts SPIKED!")
	_check(_death_text(main) == "SPIKED!", "Q39 kill: death flash reads SPIKED!")
	_check(await _wait_respawn_at(main, Vector2(80, 432), 90),
		"Q39 kill: respawn at the spawn after the spike death")
	# (b) The same tile in the Underworld/Void is harmless (ghosted).
	d0 = main._deaths
	if not await _flip(world, "underworld"):
		_check(false, "Q39 setup: flip to the Underworld")
	else:
		_park_chasers(main)
		player.global_position = Vector2(432, 432)
		_check(await _wait_death(main, d0, 60) == 0 and player.alive,
			"Q39 ghost: the OW spike tile is harmless in the Underworld (no death in 60 frames)")
		_check(not spike_ow.active and is_equal_approx(spike_ow.modulate.a, 0.35),
			"Q39 ghost: OW spike ghosted while the Underworld is active")
		if not await _flip(world, "void"):
			_check(false, "Q39 setup: flip to the Void")
		else:
			_park_chasers(main)
			player.global_position = Vector2(432, 432)
			_check(await _wait_death(main, d0, 60) == 0 and player.alive,
				"Q39 ghost: the OW spike tile is harmless in the Void (no death in 60 frames)")
	# (c) A spike in an inactive world never kills even on overlap.
	# Step off the OW spike tile first: flipping to the Overworld from
	# (432,432) would trip the OW spike's activation overlap.
	player.global_position = Vector2(400, 432)
	await physics_frame
	if not await _flip(world, "overworld"):
		_check(false, "Q39 setup: flip back to the Overworld")
	else:
		_park_chasers(main)
		d0 = main._deaths
		player.global_position = Vector2(400, 432)
		_check(await _wait_death(main, d0, 60) == 0 and player.alive,
			"Q39 ghost: standing on the UW spike tile in the Overworld never kills")
		player.global_position = Vector2(464, 432)
		_check(await _wait_death(main, d0, 60) == 0 and player.alive,
			"Q39 ghost: standing on the Void spike tile in the Overworld never kills")
		# Complement: flipping into the spike's world while standing on
		# it DOES kill (set_active's overlap check on becoming active).
		player.global_position = Vector2(400, 432)
		d0 = main._deaths
		if not await _flip(world, "underworld"):
			_check(false, "Q39 setup: flip to the Underworld for the activation kill")
		else:
			_park_chasers(main)
			_check(await _wait_death(main, d0, 60) == 1,
				"Q39 kill: flipping to the Underworld while standing on the UW spike kills")
			_check(_toast(main) == "SPIKED!", "Q39 kill: activation kill toasts SPIKED!")

	# ============================================================ B. Q40 spike death flow
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q40 setup: fresh Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q40 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	await _unlock_audio()
	_check((main.get_node("Audio") as Node).get("_unlocked") == true,
		"Q40 setup: audio unlocked by a real input event")
	# Reach the mid checkpoint [24,13] first: the spike death must
	# respawn there, not at the spawn.
	player.global_position = Vector2(784, 432)
	var cp_ok := false
	for i in 30:
		await process_frame
		if world.get_checkpoint_position() == Vector2(784, 432):
			cp_ok = true
			break
	_check(cp_ok, "Q40 setup: teleporting onto [24,13] triggers the mid checkpoint")
	d0 = main._deaths
	var world_root: Node2D = main.get_node("World")
	var shake_max := 0.0
	player.global_position = Vector2(432, 432)
	var died := false
	var crash_played := false
	for i in 60:
		await process_frame
		shake_max = maxf(shake_max, world_root.position.length())
		if main._deaths > d0:
			died = true
			# Capture NOW: later SFX (respawn world-reset, gate ticks)
			# overwrite the round-robin slot the death just used, so a
			# read after the respawn would see the wrong stream.
			var _audio0 = main.get_node("Audio")
			var _idx0: int = (_audio0._sfx_index - 1 + _audio0._sfx_players.size()) % _audio0._sfx_players.size()
			crash_played = (_audio0._sfx_players[_idx0] as AudioStreamPlayer).stream == _audio0._sfx_streams["crash"]
			break
	_check(died, "Q40 death: the spike death fires")
	_check(main._deaths == d0 + 1, "Q40 death: the death counter increments by exactly 1")
	_check(_toast(main) == "SPIKED!", "Q40 death: the spike death toasts SPIKED!")
	_check(_death_text(main) == "SPIKED!", "Q40 death: the death flash reads SPIKED!")
	# The shake runs 0.30s from the hit; keep sampling it through the
	# 0.4s death freeze so the peak is observed, not just the first frame.
	for i in 30:
		await process_frame
		shake_max = maxf(shake_max, world_root.position.length())
	_check(shake_max > 0.5, "Q40 shake: the world moves on a spike death (peak offset %0.1fpx)" % shake_max)
	_check(await _wait_respawn_at(main, Vector2(784, 432), 90),
		"Q40 respawn: a spike death after [24,13] respawns at [24,13], not the spawn")
	_check(world_root.position == Vector2.ZERO,
		"Q40 shake: the world returns to (0,0) after the spike death")
	# SFX: the spike death takes the existing "crash" path — no new SFX
	# name exists, and the most recently played stream is the crash one.
	var audio = main.get_node("Audio")
	_check(audio._sfx_streams.has("crash"), "Q40 sfx: a crash SFX exists")
	_check(not audio._sfx_streams.has("spike") and not audio._sfx_streams.has("spikes"),
		"Q40 sfx: no spike-specific SFX name was added")
	_check(audio._sfx_streams.size() == 9, "Q40 sfx: the SFX set is unchanged (9 names)")
	_check(crash_played,
		"Q40 sfx: the spike death played the crash SFX")

	# ============================================================ C. Q41 lantern shard refills the meter
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q41 setup: fresh Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q41 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._shards_total == 9, "Q41 setup: Level 5 has 9 normal shards (lanterns excluded)")
	var lanterns: Array = []
	for s in main._shards:
		if s.lantern:
			lanterns.append(s)
	_check(lanterns.size() == 2, "Q41 setup: Level 5 has 2 lantern shards")
	_check(lanterns[0].position == Vector2(560, 368) and lanterns[1].position == Vector2(848, 368),
		"Q41 setup: lantern shards at [17,11] and [26,11], overworld")
	var save_before: Array = SaveManager.new().get_shards_collected().duplicate()
	var uw_before := 0
	for shard_id in save_before:
		if str(shard_id).contains("_underworld_"):
			uw_before += 1
	var missions_before: Dictionary = SaveManager.new().get_missions()
	# (a) Meter 50 -> exactly 90. Freeze the world process while
	# measuring: the Overworld refills 25/s, which would blur a +40.
	world.meter = 50.0
	world.set_process(false)
	var meter_a: float = await _collect_lantern(main, lanterns[0])
	world.set_process(true)
	_check(is_equal_approx(meter_a, 90.0), "Q41 refill: meter 50 -> exactly 90 after one lantern (got %0.1f)" % meter_a)
	_check(_toast(main) == "LANTERN LIT!", "Q41 refill: collecting a lantern toasts LANTERN LIT!")
	_check(main._shards_collected == 0, "Q41 count: the HUD shard count does NOT change on a lantern")
	# ShardLabel lives under PlayBar, not directly under UI (hud.tscn) —
	# find it the same way hud.gd does instead of a hardcoded path.
	_check(((main.get_node("UI") as Node).find_child("ShardLabel", true, false) as Label).text == "SHARDS  0 / 9",
		"Q41 count: the HUD still reads SHARDS  0 / 9 after a lantern")
	var save_after_a: Array = SaveManager.new().get_shards_collected()
	_check(save_after_a == save_before, "Q41 save: the save records nothing for a lantern shard")
	var uw_after_a := 0
	for shard_id in save_after_a:
		if str(shard_id).contains("_underworld_"):
			uw_after_a += 1
	_check(uw_after_a == uw_before, "Q41 mission: Shadow Collector progress does NOT change on a lantern")
	_check(SaveManager.new().get_missions() == missions_before,
		"Q41 mission: no mission state changes on a lantern")
	# (b) Clamp: meter 80 -> exactly 100 (not 120).
	world.meter = 80.0
	world.set_process(false)
	var meter_b: float = await _collect_lantern(main, lanterns[1])
	world.set_process(true)
	_check(is_equal_approx(meter_b, 100.0), "Q41 clamp: meter 80 -> exactly 100 after a lantern (got %0.1f)" % meter_b)
	_check(main._shards_collected == 0, "Q41 count: the HUD shard count still 0 after the second lantern")
	_check(SaveManager.new().get_shards_collected() == save_before,
		"Q41 save: the save still records nothing after the second lantern")

	# ============================================================ D. Q42 lantern shard does not count
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q42 setup: fresh Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q42 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(await _collect_l5_eight(main) == 8, "Q42 setup: 8 normal shards collected")
	main._elapsed = 0.0
	lanterns.clear()
	for s in main._shards:
		if s.lantern:
			lanterns.append(s)
	# Collect both lanterns (each drops the player into a pit; the
	# helper teleports back to the spawn right after the toast).
	_check(await _collect_lantern(main, lanterns[0]) >= 0.0,
		"Q42 setup: first lantern shard collected")
	_check(await _collect_lantern(main, lanterns[1]) >= 0.0,
		"Q42 setup: second lantern shard collected")
	_check(main._shards_collected == 8, "Q42 count: 8 normal + 2 lanterns still reads 8 shards")
	player.global_position = Vector2(912, 400)
	_check(await _wait_state(main, 2), "Q42 win: entering the Rift Gate wins with all 9 normal + both lanterns")
	_check(main._shards_collected == 9, "Q42 count: the win banks 9 shards, not 11")
	_check((main.get_node("UI/WinScreen/WinStatsLabel") as Label).text.contains("SHARDS  9 / 9"),
		"Q42 win: the win screen shows SHARDS  9 / 9")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: GOLD",
		"Q42 rank: all 9 normal + both lanterns -> GOLD by the 9-shard rule")
	_check(SaveManager.new().get_rank("level_5") == "gold",
		"Q42 rank: the stored Level 5 rank is gold")
	var best42: Dictionary = SaveManager.new().get_best_for("level_5")
	_check(int(best42.get("shards", -1)) == 9, "Q42 best: the stored best shards for Level 5 is 9, not 11")

	# ============================================================ E. Q43 L5 stays winnable (spike jumps + full route)
	# (a) Every spike is jumpable over from the tile before it.
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q43 setup: fresh Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q43 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(await _jump_spike(main, 384.0, 0.0, 448.0),
		"Q43 jump: the Overworld spike clears from tile 12's left edge (lands tile 14, no death)")
	main = await _boot_level(5)
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	if not await _flip(world, "underworld"):
		_check(false, "Q43 setup: flip to the Underworld for the UW spike jump")
	else:
		_park_chasers(main)
		_check(await _jump_spike(main, 352.0, 0.0, 448.0),
			"Q43 jump: the Underworld spike clears from tile 11's left edge (lands tile 14+, no death)")
	main = await _boot_level(5)
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	var void_ok := false
	if not await _flip(world, "underworld"):
		_check(false, "Q43 setup: flip to the Underworld for the Void spike jump")
	else:
		_park_chasers(main)
		# The Void has no floor at the spawn (tile 2), so the flip must
		# happen from a Void-floor tile: stand on tile 13 in the
		# Underworld (centre 432 is safe there: the UW spike kills
		# centres (371,429)) and flip from there.
		player.global_position = Vector2(432, 432)
		await physics_frame
		if await _flip(world, "void"):
			_park_chasers(main)
			void_ok = true
		else:
			_check(false, "Q43 setup: flip to the Void from tile 13")
	if void_ok:
		# Walk left in the Void to tile 13's left edge, then jump the
		# Void spike (release right at x>=496 so the player drops onto
		# tile 15 instead of overshooting the short Void floor).
		Input.action_press("move_left")
		for i in 60:
			await physics_frame
			if player.global_position.x <= 418.0:
				break
		Input.action_release("move_left")
		_check(await _jump_spike(main, player.global_position.x, 496.0, 480.0),
			"Q43 jump: the Void spike clears from tile 13's left edge (lands tile 15, no death)")
	# (b) The intended route (Q34) still wins with spikes + lanterns live.
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q43 setup: fresh Level 5 boots to the title for the route win")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q43 setup: PLAY drops into the fresh Level 5 route run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(await _l5_gap_jump(main), "Q43 route: the 5-wide gap jump still works with spikes live")
	_check(await _l5_gate_pass(main), "Q43 route: the gate pass still works with spikes live (both spike jumps + Void gate)")
	_check(await _flip(world, "overworld"), "Q43 setup: shift back to the Overworld")
	_park_chasers(main)
	var ow_plat: MovingPlatform = null
	for p in main._platforms:
		if p.platform_world == "overworld":
			ow_plat = p
	_check(ow_plat != null, "Q43 setup: OW platform found")
	var waited_p := 0
	while not (ow_plat._direction == 1 and ow_plat.global_position.x <= 600.0) and waited_p < 700:
		await physics_frame
		waited_p += 1
	_check(ow_plat._direction == 1 and ow_plat.global_position.x <= 600.0,
		"Q43 setup: OW platform heading right near the player (x=%0.0f)" % ow_plat.global_position.x)
	player.global_position = Vector2(ow_plat.global_position.x, 340.0)
	var boarded := false
	for i in 60:
		await physics_frame
		if player.global_position.y > 342.0 and player.is_on_floor() and player.global_position.y < 400.0:
			boarded = true
			break
	_check(boarded, "Q43 route: player boards the Overworld platform")
	var rode := false
	for i in 400:
		await physics_frame
		if ow_plat.global_position.x >= 680.0:
			rode = true
			break
	_check(rode, "Q43 route: platform rides to waypoint B x=21 (x=%0.0f)" % ow_plat.global_position.x)
	Input.action_press("move_right")
	var stepped := false
	for i in 60:
		await physics_frame
		if player.is_on_floor() and player.global_position.y > 400.0 and player.get_tile_pos().x >= 24:
			stepped = true
			break
	Input.action_release("move_right")
	_check(stepped, "Q43 route: step off the platform onto the far floor at x=24 (tile x=%d)" % player.get_tile_pos().x)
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
		if airborne_e and player.is_on_floor() and player.global_position.y > 400.0:
			landed_e2 = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check(won_e or (landed_e2 and player.get_tile_pos().x >= 28),
		"Q43 route: end jump lands on the gate island x=28-29 (tile x=%d, won=%s)" % [player.get_tile_pos().x, str(won_e)])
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
		_check(won_p, "Q43 route: walking into the Rift Gate wins Level 5")
	_check(main.state == 2, "Q43 route: Level 5 wins via the intended route with spikes + lanterns live")

	_delete_save()
	print("M4 DAY2 BATTERY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
