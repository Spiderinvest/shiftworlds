extends SceneTree

# SHIFTWORLDS P2 smoke test: shards, chaser, gate, death, best-save.
# Run: godot --headless --script res://tests/p2_smoke.gd
# Prints P2 SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: REPLAY (scene reload) is NOT testable here — the test script is the
# tree, so there is no current scene to reload. It is covered by the Q-battery
# through the real boot (main.tscn as current scene).

var _pass := 0
var _fail := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _init() -> void:
	# Clean slate: the P0 smoke test left a canary best (time 9.0,
	# shards 1) in the save file — the win checks must read a fresh save.
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")

	var packed := load("res://scenes/level_1.tscn") as PackedScene
	if packed == null:
		print("FAIL level_1.tscn did not load")
		print("P2 SMOKE: 0/1 PASS")
		quit(1)
		return
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var world := main.get_node("World/WorldManager")
	var player := main.get_node("World/Player")
	var chaser := main.get_node("World/Chaser")
	var gate := main.get_node("World/Gate")
	var shards_root := main.get_node("World/Shards")
	var shards: Array = shards_root.get_children()

	# 1. Three shards, right tiles and worlds.
	_check(shards.size() == 3, "three shards in the level")
	var got_positions: Array = []
	for s in shards:
		got_positions.append([s.position, s.world])
	_check([Vector2(272, 400), "overworld"] in got_positions, "OW shard A at [8,12]")
	_check([Vector2(496, 400), "overworld"] in got_positions, "OW shard B at [15,12]")
	_check([Vector2(720, 336), "underworld"] in got_positions, "UW shard at [22,10]")
	_check(gate._world != null, "gate found its WorldManager")

	main._start_game()
	_check(main.state == 1, "game starts in PLAY")

	# 2. OW shard collects on touch in the Overworld.
	player.global_position = Vector2(272, 400)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._shards_collected == 1, "OW shard A collects on touch")
	_check(main.get_node("UI/PlayBar/ShardLabel").text == "SHARDS  1 / 3",
		"shard label updates to 1 / 3")

	# 3. UW shard is a ghost in the Overworld, collectible in the Underworld.
	player.global_position = Vector2(720, 336)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._shards_collected == 1, "UW shard does NOT collect in the Overworld")
	world.shift()
	await process_frame
	await process_frame
	player.global_position = Vector2(720, 336)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._shards_collected == 2, "UW shard collects once the Underworld is active")

	# 4. Chaser wakes on the first Underworld shift and drifts at 60 px/s.
	_check(chaser.is_active, "chaser active after first Underworld shift")
	_check(chaser.visible, "chaser visible once active")
	var before: float = chaser.global_position.distance_to(player.global_position)
	chaser._process(1.0)
	var after: float = chaser.global_position.distance_to(player.global_position)
	_check(after < before - 50.0, "chaser drifts toward the player (60 px/s)")

	# 5. Chaser catch = death: toast CAUGHT!, 0.4s freeze, respawn at checkpoint.
	player.global_position = Vector2(200, 432)
	chaser.global_position = Vector2(200, 432)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._deaths == 1, "chaser catch counts one death")
	_check(main.get_node("UI/ToastLabel").text == "CAUGHT!", "death toast says CAUGHT!")
	await create_timer(0.7).timeout
	_check(player.alive, "player alive again after the death freeze")
	_check(player.global_position == Vector2(80, 432), "respawned at the checkpoint")
	_check(main.state == 1, "still PLAY after respawn")
	_check(not world.is_underworld, "death resets to the Overworld")

	# 6. Gate does NOT win in the Underworld (the box fix).
	world.shift()
	await process_frame
	player.global_position = Vector2(912, 432)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main.state == 1, "touching the gate in the Underworld does NOT win")
	_check(gate._used == false, "gate not consumed by the Underworld touch")

	# 7. Gate wins in the Overworld; best is saved.
	world.shift()
	await process_frame
	player.global_position = Vector2(912, 432)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main.state == 2, "touching the gate in the Overworld wins")
	var best: Dictionary = SaveManager.new().get_best()
	_check(float(best.get("time", 0.0)) > 0.0, "best time saved on win")
	_check(int(best.get("shards", 0)) == 2, "best shards saved (2 collected)")

	# 8. Chaser linger/fade, on a standalone instance (the scene one is frozen
	#    after the death reset, and the fade queue-frees it).
	var chaser_packed := load("res://scenes/chaser.tscn") as PackedScene
	var lone := chaser_packed.instantiate()
	root.add_child(lone)
	await process_frame
	lone.activate()
	lone.freeze()
	_check(lone._frozen, "chaser freezes in the Overworld")
	lone._process(3.1)
	_check(lone._fading, "chaser gives up after 3s in the light")

	print("P2 SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
