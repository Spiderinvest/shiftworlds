extends SceneTree

# SHIFTWORLDS M2-P1 smoke test: moving platforms, timed gates, crossing
# chasers, level loading, level select, NEXT wiring, per-level par/best.
# Run: godot --headless --script res://tests/m2_p1_smoke.gd
# Prints M2 P1 SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: REPLAY / NEXT scene reload is NOT testable here — the test script is
# the tree, so there is no current scene to reload. It is covered by the
# Q-battery through the real boot (main.tscn as current scene).

var _pass := 0
var _fail := 0
var _telegraphs := 0
var _ticks := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _on_telegraph() -> void:
	_telegraphs += 1


func _on_tick() -> void:
	_ticks += 1


func _delete_save() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ---------------------------------------------------------- 1. L2 scene structure
	var packed2 := load("res://scenes/level_2.tscn") as PackedScene
	var main2 := packed2.instantiate()
	Main.selected_level = 2
	root.add_child(main2)
	await process_frame
	await process_frame
	var world2 := main2.get_node("World/WorldManager")
	_check(world2.get_par() == 75.0, "L2 par is 75.0")
	_check(main2._shards_total == 5, "L2 has 5 shards")
	_check(main2._chasers.size() == 2, "L2 has 2 chasers")
	_check(main2._platforms.size() == 1, "L2 has 1 platform")
	_check(main2._gates.is_empty(), "L2 has no timed gates")
	_check(main2._par_time == 75.0, "Main par for L2 is 75.0")
	var hud2 := main2.get_node("UI")
	_check(absf(hud2._par_time - 75.0) < 0.01, "HUD par for L2 is 75.0 (not the M1 60.0)")
	var reg2: Chaser = null
	var cross2: Chaser = null
	for c in main2._chasers:
		if c.crossing:
			cross2 = c
		else:
			reg2 = c
	_check(reg2 != null and cross2 != null, "L2 has one regular + one crossing chaser")
	_check(reg2._player != null, "L2 regular chaser resolved the player (player_path fix)")
	_check(cross2._player != null, "L2 crossing chaser resolved the player (player_path fix)")
	_check(not cross2.is_active, "L2 crossing chaser dormant at boot")
	_check(not cross2.visible, "L2 crossing chaser hidden at boot")
	_check(cross2.wake_x == 21, "L2 crossing chaser wake_x is 21")
	_check(cross2.cross_worlds == ["overworld", "underworld"], "L2 crossing chaser worlds are OW/UW")
	var plat2: MovingPlatform = main2._platforms[0]
	_check(plat2.platform_world == "overworld", "L2 platform is an Overworld platform")
	_check(plat2._world_points[0] == Vector2(464, 400), "L2 platform starts at tile [14,12] (464,400)")
	_check(plat2._world_points[1] == Vector2(688, 400), "L2 platform ends at tile [21,12] (688,400)")
	_check(plat2.speed == 40.0 and plat2.wait_time == 0.5, "L2 platform speed 40 / dwell 0.5")
	_check(absf(plat2.modulate.a - 1.0) < 0.01, "L2 platform opaque in its own world at boot")
	_check(not plat2._collision.disabled, "L2 platform solid in its own world at boot")

	# ---------------------------------------------------------- 2. level select (fresh save)
	_check(hud2._level_buttons.size() == 15, "title shows 15 level buttons")
	_check(not hud2._level_buttons[0].disabled, "Level 1 button enabled (unlocked)")
	_check(hud2._level_buttons[1].disabled, "Level 2 button locked until L1 is won")
	_check(hud2._level_buttons[2].disabled, "Level 3 button locked until L2 is won")
	_check(hud2._level_buttons[3].disabled, "Level 4 button locked until L3 is won")
	_check(hud2._level_buttons[4].disabled, "Level 5 button locked until L4 is won")
	_check(hud2._level_info_labels[1].text == "LOCKED", "locked Level 2 row reads LOCKED")
	_check(hud2._level_info_labels[2].text == "LOCKED", "locked Level 3 row reads LOCKED")
	_check(hud2._level_info_labels[3].text == "LOCKED", "locked Level 4 row reads LOCKED")
	_check(hud2._level_info_labels[4].text == "LOCKED", "locked Level 5 row reads LOCKED")
	var levels: Array = main2._build_level_select()
	_check(levels.size() == 15, "level select array has 15 entries")
	var l1entry: Dictionary = levels[0] as Dictionary
	var l2entry: Dictionary = levels[1] as Dictionary
	_check(bool(l1entry.get("unlocked", false)), "level select marks L1 unlocked")
	_check(not bool(l2entry.get("unlocked", true)), "level select marks L2 locked")
	_check(str(l1entry.get("name", "")) == "Level 1", "level select row 1 is named Level 1")

	# ---------------------------------------------------------- 3. platform carries the player
	main2._start_game()
	_check(main2.state == 1, "L2 starts in PLAY")
	var player2 := main2.get_node("World/Player")
	# Player is 32 tall: standing on the platform top (y 392) centres it at
	# y 376; standing on the floor below (top y 448) centres it at y 432.
	# (CharacterBody2D has no get_floor_body in 4.7 — use the y split.)
	player2.global_position = Vector2(464, 350)
	var landed := false
	for i in 60:
		await physics_frame
		if player2.is_on_floor() and player2.global_position.y < 400.0:
			landed = true
			break
	_check(landed, "player lands ON the L2 platform (not the floor below)")
	var start_x: float = player2.global_position.x
	for i in 90:
		await physics_frame
	_check(player2.global_position.x > start_x + 30.0, "platform carries the player across the pit (+x)")
	_check(plat2.global_position.x > 500.0, "platform travelled toward waypoint B")
	_check(player2.is_on_floor() and player2.global_position.y < 400.0, "player still riding the platform after the ride")

	# ---------------------------------------------------------- 4. platform ghosts in the other world
	world2.shift()
	await process_frame
	await process_frame
	await process_frame
	_check(world2.get_active_world_name() == "underworld", "L2 shift -> Underworld")
	_check(absf(plat2.modulate.a - 0.35) < 0.01, "L2 platform ghosted 35% in the Underworld")
	_check(plat2._collision.disabled, "L2 platform non-solid in the Underworld")
	world2.shift()
	await process_frame
	await process_frame
	_check(absf(plat2.modulate.a - 1.0) < 0.01, "L2 platform solid again back in the Overworld")

	# ---------------------------------------------------------- 5. crossing chaser wake + cross
	player2.global_position = Vector2(720, 432)
	var woke := false
	for i in 30:
		await physics_frame
		if cross2.is_active:
			woke = true
			break
	_check(woke, "crossing chaser wakes when the player reaches tile x>=21")
	_check(cross2.visible, "crossing chaser visible after waking")
	cross2.set_process(false)
	_telegraphs = 0
	cross2.cross_telegraph.connect(_on_telegraph)
	cross2._cross_timer = 4.9
	cross2._process_crossing(0.2)
	_check(_telegraphs == 1, "crossing chaser telegraphs 1.0s before crossing")
	_check(cross2.current_world == "overworld", "still in the Overworld during the telegraph")
	cross2._process_crossing(0.9)
	_check(cross2.current_world == "underworld", "crossing chaser flips world at the 6.0s interval")
	cross2.sync_to_world("overworld")
	_check(not cross2.monitoring, "crossing chaser non-lethal outside its world (monitoring off)")
	_check(cross2.modulate.a < 0.6, "crossing chaser ghosted outside its world (55%)")
	cross2.sync_to_world("underworld")
	_check(cross2.monitoring, "crossing chaser lethal in its world (monitoring on)")
	_check(cross2.modulate.a > 0.9, "crossing chaser opaque in its world")
	cross2.freeze()
	cross2.fade_out()
	_check(cross2.is_active and cross2.visible, "crossing chaser never freezes or fades out")
	cross2.set_process(true)

	# ---------------------------------------------------------- 6. shard ids recorded by tile
	var shard0: Shard = main2._shards[0]
	var shards_before: int = main2._shards_collected
	main2._on_shard_collected(shard0)
	var collected: Array = main2._save.get_shards_collected()
	_check("L2_overworld_5_12" in collected, "shard recorded by tile id L2_overworld_5_12")
	_check(main2._shards_collected == shards_before + 1, "shard counter incremented on collect")
	main2.queue_free()
	await process_frame
	await process_frame

	# ---------------------------------------------------------- 7. standalone platform: ping-pong + bob
	# Standalone platform: position is set BEFORE add_child (what a scene
	# file does) — the physics server takes it at spawn. Manual
	# _physics_process calls only prove velocity/state (the server, not the
	# script, integrates position); live travel is proven by real frames.
	var plat := MovingPlatform.new()
	plat.waypoints = [Vector2(0, 12), Vector2(2, 12)]
	plat.speed = 40.0
	plat.wait_time = 0.5
	plat.position = Vector2(16, 400)
	root.add_child(plat)
	await physics_frame
	await physics_frame
	_check(plat._world_points[0] == Vector2(16, 400), "platform converts tile waypoints to world px (+16 centre)")
	_check(absf(plat.global_position.x - 16.0) < 2.0 and absf(plat.global_position.y - 400.0) < 1.0, "platform starts at waypoint A (scene position respected)")
	_check(plat.constant_linear_velocity == Vector2(40, 0), "platform drives toward B at 40 px/s via velocity")
	for i in 30:
		await physics_frame
	_check(plat.global_position.x > 30.0, "platform travels live toward B (no teleport)")
	plat._physics_process(2.0)
	_check(plat.constant_linear_velocity == Vector2.ZERO, "platform stops on arrival (velocity zeroed)")
	_check(absf(plat._wait_left - 0.5) < 0.01, "platform dwells 0.5s at the end")
	_check(plat._direction == -1, "platform reverses at B (ping-pong)")
	_check(plat._target_index == 0, "platform heads back to A")
	plat._physics_process(0.5)
	_check(plat._wait_left <= 0.01, "dwell elapses after 0.5s")
	plat._physics_process(0.01)
	_check(plat.constant_linear_velocity.x < -30.0, "platform drives back toward A (-40 px/s)")
	plat.queue_free()
	var fplat := MovingPlatform.new()
	fplat.waypoints = [Vector2(20, 12), Vector2(27, 12)]
	fplat.platform_world = "void"
	fplat.float_bob = 8.0
	fplat.speed = 40.0
	fplat.position = Vector2(656, 400)
	root.add_child(fplat)
	await physics_frame
	fplat._bob_time = 0.3
	_check(absf(fplat._current_bob_offset() - 8.0) < 0.01, "float platform bob peaks at +8px (quarter period)")
	fplat._bob_time = 0.9
	_check(absf(fplat._current_bob_offset() + 8.0) < 0.01, "float platform bob troughs at -8px (three-quarter period)")
	_check(fplat._world_points[1] == Vector2(880, 400), "float platform ends at tile [27,12] (880,400)")
	fplat.queue_free()

	# ---------------------------------------------------------- 8. standalone timed gate
	var gate := TimedGate.new()
	gate.open_world = "void"
	gate.window = 3.0
	root.add_child(gate)
	await process_frame
	gate.set_process(false)
	_check(not gate._open, "timed gate starts closed")
	_check(not gate._collision.disabled, "timed gate solid while closed")
	gate.on_world_changed("overworld")
	_check(not gate._open, "gate stays closed in the Overworld")
	gate.on_world_changed("underworld")
	_check(not gate._open, "gate stays closed in the Underworld")
	_ticks = 0
	gate.tick.connect(_on_tick)
	gate.on_world_changed("void")
	await process_frame
	_check(gate._open, "gate opens on shifting into the Void")
	_check(gate._collision.disabled, "gate passable while open (collision off)")
	_check(_ticks == 1, "gate emits tick on open (3s remaining)")
	gate._process(1.0)
	_check(_ticks == 2, "gate ticks at 2s remaining")
	gate._process(1.0)
	_check(_ticks == 3, "gate ticks at 1s remaining")
	gate._process(1.0)
	await process_frame
	_check(not gate._open, "gate closes after exactly 3.0s")
	_check(not gate._collision.disabled, "gate solid again after the window")
	# Overlap path: the gate must NEVER crush the player.
	gate.on_world_changed("void")
	await process_frame
	gate._player_inside = true
	gate._process(3.0)
	_check(gate._blink_waiting, "gate blinks and stays open while the player overlaps it")
	_check(gate._collision.disabled, "gate never crushes: still passable while overlapped")
	gate._player_inside = false
	gate._process(0.1)
	await process_frame
	_check(not gate._open and not gate._blink_waiting, "gate closes once the player leaves")
	_check(not gate._collision.disabled, "gate solid after the player leaves")
	gate.on_world_changed("void")
	_check(gate._open, "shifting back into the Void re-opens for a fresh window")
	gate.queue_free()

	# ---------------------------------------------------------- 9. wake_x == 0 crossing chaser
	var c0 := Chaser.new()
	c0.crossing = true
	c0.wake_x = 0
	c0.cross_worlds = ["overworld", "underworld"]
	root.add_child(c0)
	await process_frame
	_check(not c0.is_active, "wake_x 0 crossing chaser dormant at boot")
	c0.activate()
	_check(c0.is_active and c0.visible, "wake_x 0 crossing chaser wakes on activate (first Underworld entry)")
	c0.queue_free()

	# ---------------------------------------------------------- 10. L3 scene structure
	Main.selected_level = 3
	var packed3 := load("res://scenes/level_3.tscn") as PackedScene
	var main3 := packed3.instantiate()
	root.add_child(main3)
	await process_frame
	await process_frame
	var world3 := main3.get_node("World/WorldManager")
	_check(world3.get_worlds().size() == 3, "L3 has 3 worlds")
	_check(world3.get_par() == 90.0, "L3 par is 90.0")
	_check(main3._shards_total == 7, "L3 has 7 shards")
	_check(main3._chasers.size() == 2, "L3 has 2 chasers")
	_check(main3._platforms.size() == 1, "L3 has 1 float platform")
	_check(main3._gates.size() == 1, "L3 has 1 timed gate")
	_check(main3.has_node("World/VoidLayer"), "L3 has a VoidLayer")
	_check(absf(main3.get_node("UI")._par_time - 90.0) < 0.01, "HUD par for L3 is 90.0")
	var fplat3: MovingPlatform = main3._platforms[0]
	_check(fplat3.platform_world == "void" and fplat3.float_bob == 8.0, "L3 float platform is a Void platform with bob 8")
	_check(absf(fplat3.modulate.a - 0.35) < 0.01, "L3 float platform ghosted at boot (Overworld active)")
	var gate3: TimedGate = main3._gates[0]
	_check(gate3.open_world == "void" and gate3.window == 3.0, "L3 timed gate opens in the Void for 3.0s")
	_check(gate3.global_position == Vector2(496, 416), "L3 timed gate sits on tiles [15,12]+[15,13]")
	_check(not gate3._open, "L3 timed gate closed at boot")
	for c3 in main3._chasers:
		_check(c3._player != null, "L3 chaser resolved the player (player_path fix)")
	main3.queue_free()
	await process_frame
	await process_frame

	# ---------------------------------------------------------- 11. level loader
	Main.selected_level = 2
	var loader_packed := load("res://scenes/main.tscn") as PackedScene
	var loader := loader_packed.instantiate()
	root.add_child(loader)
	await process_frame
	await process_frame
	var loaded_main := loader.get_child(0)
	var loaded_world := loaded_main.get_node("World/WorldManager")
	_check(loaded_world.get_par() == 75.0, "level loader boots Level 2 when selected_level is 2")
	_check(loaded_main._shards_total == 5, "loaded Level 2 has 5 shards")
	loader.queue_free()
	await process_frame
	Main.selected_level = 1

	_delete_save()
	print("M2 P1 SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
