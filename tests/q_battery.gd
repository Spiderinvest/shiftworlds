extends SceneTree

# SHIFTWORLDS Q0–Q11 battery through the REAL boot (main.tscn as the current
# scene, driven like a player: real PLAY button, real Input actions).
# Run: godot --headless --script res://tests/q_battery.gd
# Prints Q BATTERY: X/Y PASS and quits with 0 on green.
# Q11's console-error half is checked separately in Chromium against the web
# export; this battery covers the headless half (clean boot, restart timing).

var _pass := 0
var _fail := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


## Sends a real SHIFT press through the engine input queue and waits until
## the world actually flips (or 30 frames pass). PROBE LESSON (2026-11-11):
## Input.action_press() sets just_pressed, but the flag is cleared at the
## next iteration's input flush — after a timer await the press lands past
## the flush point and Main._process never sees it (probe_shift.gd: flip2
## showed just=false on all 30 frames). A real InputEventAction via
## parse_input_event is processed in the next iteration's input phase,
## before _process, so it lands reliably in both contexts. The old
## "parse_input_event is broken" lesson only holds for SYNCHRONOUS checks
## right after the call; with a poll loop it is the reliable path.
func _flip(world, want_underworld: bool) -> bool:
	var press := InputEventAction.new()
	press.action = "shift"
	press.pressed = true
	Input.parse_input_event(press)
	for i in 30:
		await process_frame
		if world.is_underworld == want_underworld:
			_release_shift()
			return true
	_release_shift()
	return world.is_underworld == want_underworld


func _release_shift() -> void:
	var release := InputEventAction.new()
	release.action = "shift"
	release.pressed = false
	Input.parse_input_event(release)


## Waits up to max_frames physics steps for the shard counter to reach want.
func _wait_shards(main, want: int, max_frames: int = 30) -> bool:
	for i in max_frames:
		if main._shards_collected == want:
			return true
		await physics_frame
	return main._shards_collected == want


## Waits up to max_frames physics steps for Main to reach the wanted state.
func _wait_state(main, want: int, max_frames: int = 30) -> bool:
	for i in max_frames:
		if main.state == want:
			return true
		await physics_frame
	return main.state == want


func _init() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")

	# ------------------------------------------------------------ Q0 real boot
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	await process_frame
	await process_frame
	await process_frame

	# P1: main.tscn is now a loader root — the level Main is its first child.
	var loader := current_scene
	var main: Node = null
	if loader != null and loader.get_child_count() > 0:
		main = loader.get_child(0)
	_check(main != null, "Q0 boot: main scene loads as the current scene")
	if main == null:
		print("Q BATTERY: 0/1 PASS")
		quit(1)
		return
	_check(main.state == 0, "Q0 boot: title screen shows (TITLE state)")
	_check(main.get_node("UI/TitleScreen").visible, "Q0 boot: title card visible")
	_check(main.get_node("UI/TitleScreen/PlayButton").visible
		and main.get_node("UI/TitleScreen/PlayButton").text == "PLAY",
		"Q0 boot: big gold PLAY button visible")
	_check(main.get_node("UI/TitleScreen/BestLabel").text == "NO RUNS YET",
		"Q0 boot: best line NO RUNS YET on a fresh save")

	# Start through the real PLAY button, like a player.
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q0 boot: PLAY drops straight into live play")

	var world := main.get_node("World/WorldManager")
	var player := main.get_node("World/Player")
	var chaser := main.get_node("World/Chaser")

	# ------------------------------------------------------------ Q1 move
	var x0: float = player.global_position.x
	Input.action_press("move_right")
	for i in 30:
		await physics_frame
	Input.action_release("move_right")
	var moved: float = player.global_position.x - x0
	_check(moved > 90.0 and moved < 130.0,
		"Q1 move: 30 physics frames right covers ~110px at 220 px/s (got %0.1f)" % moved)
	for i in 5:
		await physics_frame
	_check(absf(player.velocity.x) < 1.0, "Q1 move: stops on release")
	Input.action_press("move_left")
	for i in 15:
		await physics_frame
	Input.action_release("move_left")
	_check(player.global_position.x < x0 + moved - 30.0, "Q1 move: moves left too")

	# ------------------------------------------------------------ Q2 jump
	player.global_position = Vector2(320, 432)
	await physics_frame
	await physics_frame
	Input.action_press("move_right")
	Input.action_press("jump")
	var min_y := 9999.0
	for i in 20:
		await physics_frame
		min_y = minf(min_y, player.global_position.y)
	Input.action_release("jump")
	for i in 40:
		await physics_frame
		min_y = minf(min_y, player.global_position.y)
	Input.action_release("move_right")
	_check(min_y < 380.0, "Q2 jump: leaves the floor (lowest y %0.1f)" % min_y)
	_check(player.get_tile_pos().x >= 13 and player.alive and player.is_on_floor(),
		"Q2 jump: clears the 2-tile gap and lands past it (tile x=%d)" % player.get_tile_pos().x)

	# ------------------------------------------------------------ Q3 SHIFT
	# Teleport AWAY from the chaser spawn (528, 432) BEFORE the flip: the
	# chaser wakes the instant the world flips, and at the Q2 landing spot
	# the player is 16px away — its deferred overlap check catches them
	# before any post-flip teleport can run (death #1 in earlier runs).
	player.global_position = Vector2(80, 432)
	await physics_frame
	_check(await _flip(world, true), "Q3 SHIFT: world toggles to the Underworld")
	await create_timer(0.4).timeout
	var ow_layer := main.get_node("World/OverworldLayer")
	var uw_layer := main.get_node("World/UnderworldLayer")
	_check(absf(ow_layer.modulate.a - 0.35) < 0.05,
		"Q3 SHIFT: inactive Overworld ghosted at 35%% (a=%0.2f)" % ow_layer.modulate.a)
	_check(absf(uw_layer.modulate.a - 1.0) < 0.05, "Q3 SHIFT: active Underworld fully opaque")
	_check(main.get_node("UI/PlayBar/WorldLabel").text == "UNDERWORLD",
		"Q3 SHIFT: HUD word follows the flip")

	# ------------------------------------------------------------ Q4 meter
	var m0: float = world.meter
	world._process(2.0)
	_check(absf(world.meter - (m0 - 25.0)) < 2.0,
		"Q4 meter: drains 12.5/s in the Underworld (2s step, %0.1f)" % world.meter)
	world._process(6.0)
	_check(world.meter <= 0.0 and not world.is_underworld,
		"Q4 meter: forced shift back to the Overworld at 0 (no death)")
	_check(player.alive, "Q4 meter: forced shift does NOT kill")
	_check(main.get_node("UI/ToastLabel").text == "OUT OF SHADOW!",
		"Q4 meter: forced shift toasts OUT OF SHADOW!")
	world._process(4.0)
	_check(world.meter >= 99.0, "Q4 meter: refills 25/s in the Overworld")
	_check(main._deaths == 0, "Q4 tripwire: no surprise chaser catch during Q3/Q4")
	_check(chaser.is_active, "Q7 chaser: level chaser woke on the first Underworld entry")

	# Neutralize the level chaser before the teleport-heavy tests: it hunts
	# in real time, so any real-time wait near it ends in a surprise catch
	# (which poisoned the first two battery runs). Frozen in the Overworld
	# it gives up after 3s and despawns — wait it out, then prove it is gone.
	await create_timer(3.6).timeout
	await create_timer(0.6).timeout
	_check(not is_instance_valid(chaser) or chaser._fading,
		"Q7 chaser: despawns after 3s in the Overworld")

	# ------------------------------------------------------------ Q5 crash
	# Flip to the Underworld FIRST (poll until it lands), then teleport into
	# the Overworld wall's tile — teleporting into solid ground while still
	# in the Overworld gets the player ejected and killed by the fall instead.
	_check(await _flip(world, true), "Q5 setup: back in the Underworld")
	var deaths_before: int = main._deaths
	player.global_position = Vector2(592, 400)
	await process_frame
	_check(await _flip(world, false), "Q5 setup: flip back toward the Overworld")
	_check(main._deaths == deaths_before + 1,
		"Q5 phase crash: shifting into solid ground kills (deaths %d)" % main._deaths)
	_check(main.get_node("UI/ToastLabel").text == "PHASE CRASH!",
		"Q5 phase crash: toast says PHASE CRASH!")
	await create_timer(0.7).timeout
	_check(player.alive, "Q5 phase crash: alive again after the 0.4s freeze")
	_check(player.global_position == Vector2(80, 432),
		"Q5 phase crash: respawned at the checkpoint")
	_check(main.state == 1 and not world.is_underworld,
		"Q5 phase crash: still PLAY, back in the Overworld")

	# ------------------------------------------------------------ Q6 shards
	# Count INCREMENTS, not absolute values: the Q2 jump arc grazes shard B
	# at (496, 400), so B may already be taken before this section starts —
	# a wait for "== 1" would then pass vacuously without A ever collecting.
	var c_q2: int = main._shards_collected
	print("  Q6 note: shards collected during Q0-Q5: ", c_q2, " (B sits on the Q2 jump arc)")
	var shard_b := main.get_node("World/Shards/ShardOverworldB")
	player.global_position = Vector2(272, 400)
	_check(await _wait_shards(main, c_q2 + 1), "Q6 shards: Overworld shard A collects")
	_check(await _flip(world, true), "Q6 setup: shift to the Underworld")
	player.global_position = Vector2(720, 336)
	_check(await _wait_shards(main, c_q2 + 2), "Q6 shards: Underworld shard collects in the dark")
	_check(await _flip(world, false), "Q6 setup: shift back to the Overworld")
	if shard_b._taken:
		_check(main._shards_collected == 3,
			"Q6 shards: shard B was already grabbed on the Q2 jump arc (3 / 3)")
	else:
		player.global_position = Vector2(496, 400)
		_check(await _wait_shards(main, c_q2 + 3), "Q6 shards: Overworld shard B collects (3 / 3)")
	_check(main._shards_collected == 3, "Q6 shards: all three shards collected")
	_check(main.get_node("UI/PlayBar/ShardLabel").text == "SHARDS  3 / 3",
		"Q6 shards: HUD counter reaches 3 / 3")

	# ------------------------------------------------------------ Q7 chaser
	# The level chaser despawned above, so drift / freeze / catch run on
	# standalone instances with the player reference wired in by hand
	# (their scene path "../Player" does not exist outside the level).
	var lone_packed := load("res://scenes/chaser.tscn") as PackedScene
	var lone := lone_packed.instantiate()
	root.add_child(lone)
	await process_frame
	lone._player = player
	lone.global_position = Vector2(800, 336)
	player.global_position = Vector2(80, 432)
	await physics_frame
	lone.activate()
	_check(lone.is_active, "Q7 chaser: standalone chaser activates")
	_check(lone.monitoring, "Q7 chaser: monitoring on while active")
	var d_before: float = lone.global_position.distance_to(player.global_position)
	_check(d_before > 200.0, "Q7 setup: chaser far from the player (%0.0fpx)" % d_before)
	print("  drift debug: active=", lone.is_active, " frozen=", lone._frozen,
		" fading=", lone._fading, " player_alive=", player.alive)
	lone._process(1.0)
	var d_after: float = lone.global_position.distance_to(player.global_position)
	_check(d_after < d_before - 50.0,
		"Q7 chaser: drifts toward the player at 60 px/s (%0.0f -> %0.0f)" % [d_before, d_after])
	lone.freeze()
	_check(lone._frozen, "Q7 chaser: freezes in the Overworld")
	_check(not lone.monitoring, "Q7 chaser: monitoring off while frozen")
	lone._process(3.1)
	_check(lone._fading, "Q7 chaser: gives up after 3s in the light")
	lone.queue_free()
	await process_frame

	# Touch = death: a fresh chaser wired to Main's death handler, dropped
	# right on the player.
	var lone2 := lone_packed.instantiate()
	root.add_child(lone2)
	await process_frame
	lone2._player = player
	lone2.caught.connect(main._on_chaser_caught)
	lone2.activate()
	deaths_before = main._deaths
	lone2.global_position = player.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._deaths == deaths_before + 1, "Q7 chaser: touch kills (deaths %d)" % main._deaths)
	_check(main.get_node("UI/ToastLabel").text == "CAUGHT!",
		"Q7 chaser: toast says CAUGHT!")
	await create_timer(0.7).timeout
	_check(player.alive and player.global_position == Vector2(80, 432),
		"Q7 chaser: respawn at the checkpoint after the catch")
	lone2.queue_free()
	await process_frame

	# ------------------------------------------------------------ Q8 win
	if world.is_underworld:
		_check(await _flip(world, false), "Q8 setup: shift back to the Overworld")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q8 win: entering the Rift Gate wins")
	_check(main.get_node("UI/WinScreen").visible, "Q8 win: win screen shows")
	_check("TIME" in main.get_node("UI/WinScreen/WinTimeLabel").text
		and "DEATHS" in main.get_node("UI/WinScreen/WinStatsLabel").text,
		"Q8 win: win screen shows time + deaths")
	var best: Dictionary = SaveManager.new().get_best()
	_check(float(best.get("time", 0.0)) > 0.0, "Q8 win: best time persists to disk")

	# ------------------------------------------- Q11 REPLAY + restart timing
	var old_main := main
	var t0: int = Time.get_ticks_msec()
	main._restart()
	for i in 10:
		await process_frame
	var new_main: Node = null
	if current_scene != null and current_scene.get_child_count() > 0:
		new_main = current_scene.get_child(0)
	var restart_ms: int = Time.get_ticks_msec() - t0
	_check(new_main != null and new_main != old_main, "Q11 REPLAY: scene reloads to a fresh Main")
	_check(new_main.state == 1, "Q11 REPLAY: reload skips the title, straight into PLAY")
	_check(new_main._deaths == 0 and new_main._shards_collected == 0,
		"Q11 REPLAY: fresh run resets deaths + shards")
	_check(restart_ms < 1000, "Q11 restart: reload-to-play in %dms (<1s)" % restart_ms)
	main = new_main

	# ------------------------------------------------------------ Q9 save
	var f := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	f.store_string("this is not json {{{ garbage")
	f.close()
	var repaired: Dictionary = SaveManager.new().load_save()
	_check(float(repaired.get("best", {}).get("time", -1.0)) == 0.0,
		"Q9 save: corrupt file falls back to defaults")
	var check_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.READ)
	var repaired_text: String = check_file.get_as_text()
	check_file.close()
	_check(JSON.parse_string(repaired_text) is Dictionary,
		"Q9 save: repair persisted as valid JSON")
	var fresh_packed := load("res://scenes/level_1.tscn") as PackedScene
	var fresh_level := fresh_packed.instantiate()
	root.add_child(fresh_level)
	await process_frame
	await process_frame
	_check(fresh_level.state == 0, "Q9 save: level boots to TITLE with a repaired save")
	fresh_level.queue_free()

	# ------------------------------------------------------------ Q10 touch
	_check(main.get_node("TouchControls") is TouchControls,
		"Q10 touch: TouchControls node present in the booted level")
	_check(TouchControls.should_show() == false,
		"Q10 touch: should_show false headless (dispatch proven in P3 smoke)")
	_check(main.get_node("TouchControls/BtnShift").text == "SHIFT",
		"Q10 touch: gold SHIFT button present")
	# touch-action:none is set through JavaScriptBridge on web only — it
	# cannot be observed in a headless run; the web-export Chromium check
	# is where it is verified (see parent report).

	print("Q BATTERY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
