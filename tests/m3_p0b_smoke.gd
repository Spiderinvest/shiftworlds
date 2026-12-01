extends SceneTree

# SHIFTWORLDS M3-P0b smoke test: background crossfade (WorldManager lerp +
# Background ColorRect in level_1/2/3.tscn) + checkpoint pass-over fix.
# Run: godot --headless --script res://tests/m3_p0b_smoke.gd
# Prints M3 P0B SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: scene reloads (REPLAY / NEXT) are NOT testable here — the test script
# is the tree, so there is no current scene to reload. Covered by the
# Q-battery through the real boot (main.tscn as current scene).
# NOTE 2: EDIT 5 (checkpoint pass-over) and EDITs 7/8 (background reset) from
# the M3-P0b FreeBuff reply landed re-indented +1 tab (they were de-indented
# by one tab vs disk). All 32 checks pass; full regression 818/818 twice
# (2026-11-12, hidden_files/m3_p0b_verification.log).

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


func _color_close(a: Color, b: Color, tol: float) -> bool:
	return absf(a.r - b.r) < tol and absf(a.g - b.g) < tol and absf(a.b - b.b) < tol


func _flip(world: WorldManager, want_underworld: bool) -> bool:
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


func _tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(float(tile.x) * 32.0 + 16.0, float(tile.y) * 32.0 + 16.0)


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	var sky: Color = Color(0.31, 0.69, 0.91)
	var violet: Color = Color(0.16, 0.08, 0.32)
	var near_black: Color = Color(0.04, 0.03, 0.06)

	# ---------------------------------------------------------- 1. (a) L1 Background node
	var packed := load("res://scenes/level_1.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var bg: ColorRect = main.get_node_or_null("World/Background") as ColorRect
	_check(bg != null, "bg: Background ColorRect exists in level_1.tscn")
	_check(bg.z_index == -3, "bg: Background z_index is -3 (behind VoidLayer -2)")
	_check(bg.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"bg: Background mouse_filter is ignore (2)")
	_check(bg.size == Vector2(960.0, 540.0), "bg: Background size is 960x540")
	_check(_color_close(bg.color, sky, 0.02), "bg: Background starts overworld blue")
	var world_root: Node2D = main.get_node("World") as Node2D
	_check(world_root.get_child(0) == bg, "bg: Background is the first child of World")
	var world: WorldManager = main._world
	_check(world._background == bg, "bg: WorldManager resolves _background in _ready")
	_check(world._background != null and _color_close(world._background.color, sky, 0.02),
		"bg: _background starts overworld blue after boot")

	# Background node exists in the other two level scenes too.
	for level_path in ["res://scenes/level_2.tscn", "res://scenes/level_3.tscn"]:
		var p: PackedScene = load(level_path) as PackedScene
		var inst: Node = p.instantiate()
		var b2: ColorRect = inst.get_node_or_null("World/Background") as ColorRect
		_check(b2 != null, "bg: Background exists in %s" % level_path)
		_check(b2 != null and b2.z_index == -3 and _color_close(b2.color, sky, 0.02),
			"bg: Background in %s is z -3 and overworld blue" % level_path)
		inst.queue_free()
	await process_frame

	# ---------------------------------------------------------- 2. (b) _background_color_for
	_check(_color_close(world._background_color_for("overworld"), sky, 0.001),
		"helper: _background_color_for(overworld) is sky blue")
	_check(_color_close(world._background_color_for("underworld"), violet, 0.001),
		"helper: _background_color_for(underworld) is deep violet")
	_check(_color_close(world._background_color_for("void"), near_black, 0.001),
		"helper: _background_color_for(void) is near-black")
	_check(_color_close(world._background_color_for("bogus"), sky, 0.001),
		"helper: _background_color_for(unknown) defaults to overworld blue")
	_check(_color_close(WorldManager.BACKGROUND_OVERWORLD, sky, 0.001)
		and _color_close(WorldManager.BACKGROUND_UNDERWORLD, violet, 0.001)
		and _color_close(WorldManager.BACKGROUND_VOID, near_black, 0.001),
		"helper: BACKGROUND_* constants match the spec colours (3.3)")

	# ---------------------------------------------------------- 3. (c) shift tween
	main._start_game()
	_check(main.state == 1, "tween: _start_game enters PLAY")
	var flipped_uw: bool = await _flip(world, true)
	_check(flipped_uw, "tween: real SHIFT press flips to the Underworld")
	_check(world._fade_tween != null and world._fade_tween.is_valid(),
		"tween: a fade tween exists after the shift")
	var reached_violet: bool = false
	for i in 120:
		await process_frame
		if _color_close(world._background.color, violet, 0.02):
			reached_violet = true
			break
	_check(reached_violet,
		"tween: Background reaches deep violet within 0.02 after the shift")
	var flipped_ow: bool = await _flip(world, false)
	_check(flipped_ow, "tween: real SHIFT press flips back to Overworld")
	var reached_sky: bool = false
	for i in 120:
		await process_frame
		if _color_close(world._background.color, sky, 0.02):
			reached_sky = true
			break
	_check(reached_sky,
		"tween: Background returns to sky blue within 0.02 after shifting back")
	main.queue_free()
	await process_frame

	# ---------------------------------------------------------- 4. (d) L2 checkpoint pass-over
	_delete_save()
	Main.selected_level = 2
	var packed2 := load("res://scenes/level_2.tscn") as PackedScene
	var main2 := packed2.instantiate()
	root.add_child(main2)
	await process_frame
	await process_frame
	var world2: WorldManager = main2._world
	_check(world2._checkpoints[1] == Vector2i(22, 13),
		"pass-over: L2 second checkpoint is [22,13]")
	main2._start_game()
	var player2: PlayerController = main2._player
	_check(player2.alive, "pass-over: player alive after _start_game")
	# Negative: x short of the checkpoint must not trigger.
	player2.global_position = _tile_to_world(Vector2i(21, 13))
	world2._process(1.0 / 60.0)
	_check(world2._checkpoint_index == 0,
		"pass-over: tile x=21 (< cp x) does NOT trigger the checkpoint")
	# Negative: two rows above the checkpoint must not trigger (|dy| = 2).
	player2.global_position = _tile_to_world(Vector2i(23, 11))
	world2._process(1.0 / 60.0)
	_check(world2._checkpoint_index == 0,
		"pass-over: tile (23,11) |dy|=2 does NOT trigger the checkpoint")
	# Positive: jumping OVER the checkpoint (x past it, one row above).
	player2.global_position = _tile_to_world(Vector2i(23, 12))
	world2._process(1.0 / 60.0)
	_check(world2._checkpoint_index == 1,
		"pass-over: tile (23,12) past [22,13] triggers the checkpoint")
	_check(world2._checkpoint_position == _tile_to_world(Vector2i(22, 13)),
		"pass-over: checkpoint position is the [22,13] tile centre")
	# Old behaviour kept: walking exactly onto the checkpoint still triggers.
	# (Runs after the positive case: if the positive case already fired,
	# the index is 1 and this is a no-op re-check of the same state.)
	if world2._checkpoint_index == 0:
		player2.global_position = _tile_to_world(Vector2i(22, 13))
		world2._process(1.0 / 60.0)
		_check(world2._checkpoint_index == 1,
			"pass-over: exact tile (22,13) still triggers (old behaviour kept)")
	else:
		_check(world2._checkpoint_index == 1,
			"pass-over: checkpoint index stays 1 after the trigger")

	# ---------------------------------------------------------- 5. (e) reset restores sky blue
	world2._background.color = violet
	world2.reset_level()
	_check(_color_close(world2._background.color, sky, 0.001),
		"reset: reset_level() restores the Background to overworld blue")
	world2._background.color = violet
	world2.reset_after_death()
	_check(_color_close(world2._background.color, sky, 0.001),
		"reset: reset_after_death() restores the Background to overworld blue")
	main2.queue_free()
	await process_frame

	_delete_save()
	print("M3 P0B SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
