extends SceneTree

# SHIFTWORLDS P1 smoke test: level builds, shift/meter/crash/gate work.
# Run: godot --headless --script res://tests/p1_smoke.gd
# Prints P1 SMOKE: X/Y PASS and quits with 0 on green.

var _pass := 0
var _fail := 0
var _crash_events: Array = []
var _forced_events: Array = []


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _on_crash() -> void:
	_crash_events.append(true)


func _on_forced() -> void:
	_forced_events.append(true)


func _init() -> void:
	var packed := load("res://scenes/level_1.tscn") as PackedScene
	if packed == null:
		print("FAIL level_1.tscn did not load")
		print("P1 SMOKE: 0/1 PASS")
		quit(1)
		return
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var world := main.get_node("World/WorldManager")
	var player := main.get_node("World/Player")
	var ow_layer := main.get_node("World/OverworldLayer") as TileMapLayer
	var uw_layer := main.get_node("World/UnderworldLayer") as TileMapLayer
	world.phase_crash.connect(_on_crash)
	world.forced_shift.connect(_on_forced)

	# 1. Level built from the JSON grids.
	_check(world.is_solid_at(Vector2i(0, 14), "overworld"), "OW ground solid at (0,14)")
	_check(not world.is_solid_at(Vector2i(11, 14), "overworld"), "OW gap empty at (11,14)")
	_check(world.is_solid_at(Vector2i(11, 14), "underworld"), "UW floor solid under the gap")
	_check(world.is_solid_at(Vector2i(18, 11), "overworld"), "OW wall solid at (18,11)")
	_check(not world.is_solid_at(Vector2i(18, 11), "underworld"), "UW empty at the wall (18,11)")
	_check(world.is_solid_at(Vector2i(22, 11), "underworld"), "UW platform solid at (22,11)")
	_check(ow_layer.get_used_cells().size() > 50, "OverworldLayer painted cells")
	_check(uw_layer.get_used_cells().size() > 50, "UnderworldLayer painted cells")

	# 2. Player spawned where the JSON says.
	_check(player.global_position == Vector2(80, 432), "player at spawn (80,432)")
	_check(world.meter == 100.0 and not world.is_underworld, "starts Overworld, meter full")

	# 3. Shift toggles world + solidity.
	world.shift()
	_check(world.is_underworld, "shift flips to Underworld")
	_check(ow_layer.collision_enabled == false, "OW collision off in Underworld")
	_check(uw_layer.collision_enabled == true, "UW collision on in Underworld")
	world.shift()
	_check(not world.is_underworld, "shift flips back to Overworld")

	# 4. Meter drains in Underworld, forced shift at 0 (no death).
	world.shift()
	world._process(1.0)
	_check(absf(world.meter - 87.5) < 0.01, "meter drains 12.5/s (87.5 after 1s)")
	world._process(7.0)
	_check(world.meter == 0.0, "meter hits 0 after 8s in Underworld")
	_check(not world.is_underworld, "meter empty forces shift back")
	_check(_forced_events.size() == 1, "forced_shift emitted once")
	_check(player.alive, "forced shift does not kill")

	# 5. Phase crash: stand in the UW at the wall column, shift to OW.
	world.shift()  # to Underworld (player at spawn, row 13 empty in UW)
	player.global_position = Vector2(592, 432)  # tile (18,13): empty in UW
	_crash_events.clear()
	world.shift()  # back to Overworld: (18,13) is the wall -> crash
	_check(_crash_events.size() == 1, "phase crash fires shifting into the wall")
	_check(not world.is_underworld, "crash shift still lands in Overworld")

	# 6. Gate: start the game, stand on the gate tile, win triggers.
	main._start_game()
	_check(main.state == 1, "game starts in PLAY")
	player.global_position = Vector2(912, 432)  # tile (28,13) = gate
	# P2 changed the win trigger: the RiftGate Area2D fires `entered` on
	# overlap (the old tile check in main.gd is gone). Give physics a few
	# steps to report the overlap.
	for i in 10:
		if main.state == 2:
			break
		await physics_frame
	_check(main.state == 2, "reaching the gate wins (WIN state)")

	print("P1 SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
