extends SceneTree

# SHIFTWORLDS M3-P0a smoke test: particles core (scripts/particles.gd) +
# Main juice wiring (shake state vars, Particles node, burst call sites).
# Run: godot --headless --script res://tests/m3_p0a_smoke.gd
# Prints M3 P0A SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: scene reloads (REPLAY / NEXT) are NOT testable here — the test script
# is the tree, so there is no current scene to reload. Covered by the
# Q-battery through the real boot (main.tscn as current scene).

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


func _burst_children(p: Node) -> Array:
	var out: Array = []
	for child in p.get_children():
		if child is CPUParticles2D:
			out.append(child)
	return out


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


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ---------------------------------------------------------- 1. Particles standalone
	var parts := Particles.new()
	root.add_child(parts)
	await process_frame
	await process_frame
	_check(parts._tex != null, "particles: 4x4 white texture generated in _ready")
	var before: int = _burst_children(parts).size()
	parts.burst(Vector2(100.0, 200.0), Color(1.0, 0.25, 0.35), 10, 90.0, 0.40, 0.0)
	var bursts: Array = _burst_children(parts)
	_check(bursts.size() == before + 1, "particles: burst spawns one CPUParticles2D child")
	var b: CPUParticles2D = bursts[bursts.size() - 1]
	_check(b.amount == 10, "particles: burst amount is the passed count (10)")
	_check(b.position == Vector2(100.0, 200.0), "particles: burst at the passed position")
	_check(b.color == Color(1.0, 0.25, 0.35), "particles: burst tinted the passed colour")
	_check(b.one_shot and b.emitting, "particles: burst is one-shot and emitting")
	_check(b.texture != null, "particles: burst uses the generated texture")
	_check(b.lifetime == 0.40, "particles: burst lifetime is the passed value")
	_check(b.gravity == Vector2(0.0, 0.0), "particles: burst gravity is the passed value")
	await create_timer(0.7).timeout
	_check(_burst_children(parts).is_empty(), "particles: burst node freed by lifetime + 0.1s")
	parts.queue_free()
	await process_frame

	# ---------------------------------------------------------- 2. Main: _particles wiring
	_delete_save()
	Main.selected_level = 1
	var packed := load("res://scenes/level_1.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check(main._particles != null, "Main: _particles created in _ready")
	_check(main._particles.get_parent() == main._world_root,
		"Main: _particles is a child of $World (world space, shakes with it)")
	_check(main._particles.z_index == 10, "Main: _particles z_index is 10")
	_check(main._shake_time == 0.0 and main._shake_duration == 0.0
		and main._shake_strength == 0.0, "Main: shake state vars start at 0")
	main._start_game()
	_check(main.state == 1, "Main: _start_game enters PLAY")

	# ---------------------------------------------------------- 3. Shift burst (real input)
	var world: WorldManager = main._world
	var shift_before: int = _burst_children(main._particles).size()
	var flipped_uw: bool = await _flip(world, true)
	_check(flipped_uw, "shift: real SHIFT press flips to the Underworld")
	var shift_bursts: Array = _burst_children(main._particles)
	_check(shift_bursts.size() == shift_before + 1,
		"shift: world change spawns one burst at the player")
	var sb: CPUParticles2D = shift_bursts[shift_bursts.size() - 1]
	_check(sb.amount == 14, "shift: burst is 14 particles (spec 3.1)")
	_check(sb.color == Color(0.68, 0.48, 1.0), "shift: burst tinted Underworld violet")
	_check(sb.position == main._player.position, "shift: burst at the player position")
	_check(main._shake_time == 0.0 and main._world_root.position == Vector2.ZERO,
		"shift: SHIFT does NOT shake (shake_time stays 0, $World unmoved)")
	var flipped_ow: bool = await _flip(world, false)
	_check(flipped_ow, "shift: real SHIFT press flips back to Overworld")
	_check(main._shake_time == 0.0 and main._world_root.position == Vector2.ZERO,
		"shift: three SHIFTs in a row move $World by exactly 0 px")

	# ---------------------------------------------------------- 4. Shard burst
	var shard_before: int = _burst_children(main._particles).size()
	main._on_shard_collected(main._shards[0])
	var shard_bursts: Array = _burst_children(main._particles)
	_check(shard_bursts.size() == shard_before + 1, "shard: collect spawns one burst")
	var shb: CPUParticles2D = shard_bursts[shard_bursts.size() - 1]
	_check(shb.amount == 10, "shard: burst is 10 particles (spec 3.1)")
	_check(shb.position == main._shards[0].position, "shard: burst at the shard position")
	_check(main._shards_collected == 1, "shard: counter still increments (burst is cosmetic)")

	# ---------------------------------------------------------- 5. Checkpoint burst
	var cp_before: int = _burst_children(main._particles).size()
	main._on_checkpoint_reached()
	var cp_bursts: Array = _burst_children(main._particles)
	_check(cp_bursts.size() == cp_before + 1, "checkpoint: toast path spawns one burst")
	var cpb: CPUParticles2D = cp_bursts[cp_bursts.size() - 1]
	_check(cpb.amount == 8, "checkpoint: burst is 8 particles (spec 3.1)")
	_check(cpb.color == Color(1.0, 0.847, 0.302), "checkpoint: burst tinted gold")

	# ---------------------------------------------------------- 6. Shake: _start_shake + _process
	main._start_shake(8.0, 0.35)
	_check(main._shake_strength == 8.0 and main._shake_duration == 0.35
		and main._shake_time == 0.35, "shake: _start_shake sets strength/duration/time")
	var max_off := 0.0
	for i in 6:
		main._process(1.0 / 60.0)
		max_off = maxf(max_off, absf(main._world_root.position.x))
		max_off = maxf(max_off, absf(main._world_root.position.y))
	_check(max_off > 0.0 and max_off <= 8.5,
		"shake: phase-crash strength moves $World in (0, 8.5] px")
	for i in 40:
		main._process(1.0 / 60.0)
	_check(main._shake_time == 0.0, "shake: _shake_time decays to 0")
	_check(main._shake_strength == 0.0 and main._shake_duration == 0.0,
		"shake: strength/duration reset to 0 when the shake ends (max-wins is per-shake)")
	_check(main._world_root.position == Vector2.ZERO,
		"shake: $World returns to exactly (0,0) when the shake ends")

	# ---------------------------------------------------------- 7. Pause resets the shake
	main._start_shake(8.0, 0.35)
	main._process(1.0 / 60.0)
	_check(main._world_root.position != Vector2.ZERO, "pause: shake is offset before pausing")
	main._toggle_pause()
	_check(main._shake_time == 0.0, "pause: pausing mid-shake clears _shake_time")
	_check(main._world_root.position == Vector2.ZERO,
		"pause: pausing mid-shake resets $World to (0,0)")
	_check(paused, "pause: tree is paused after _toggle_pause")
	main._toggle_pause()
	_check(not paused, "pause: second _toggle_pause resumes")

	# ---------------------------------------------------------- 8. Death burst + crash shake
	var deaths_before: int = main._deaths
	var death_before: int = _burst_children(main._particles).size()
	main._on_phase_crash()
	_check(main._shake_strength == 8.0 and main._shake_time == 0.35,
		"death: phase crash triggers shake 8 / 0.35s")
	var death_bursts: Array = _burst_children(main._particles)
	_check(death_bursts.size() == death_before + 1, "death: phase crash spawns one burst")
	var db: CPUParticles2D = death_bursts[death_bursts.size() - 1]
	_check(db.amount == 18, "death: burst is 18 particles (spec 3.1)")
	_check(db.color == Color(1.0, 0.25, 0.35), "death: burst tinted crash red")
	_check(main._deaths == deaths_before + 1, "death: counter still increments")
	await create_timer(0.7).timeout
	_check(not main._death_lock, "death: freeze ends and the death lock clears")

	# ---------------------------------------------------------- 9. Caught shake
	# Drive the crash shake to a full decay first, so the catch starts clean.
	for i in 30:
		main._process(1.0 / 60.0)
	_check(main._shake_strength == 0.0, "caught: crash strength reset after its decay")
	main._on_chaser_caught()
	_check(main._shake_strength == 6.0 and main._shake_time == 0.30,
		"caught: chaser catch triggers shake 6 / 0.30s")
	await create_timer(0.7).timeout
	_check(not main._death_lock, "caught: freeze ends and the death lock clears")

	# ---------------------------------------------------------- 10. Win burst + win shake (last: WIN state)
	for i in 30:
		main._process(1.0 / 60.0)
	_check(main._shake_strength == 0.0, "win: catch strength reset after its decay")
	var win_before: int = _burst_children(main._particles).size()
	main._on_win()
	_check(main.state == 2, "win: _on_win enters WIN")
	_check(main._shake_strength == 3.0 and main._shake_time == 0.40,
		"win: win triggers shake 3 / 0.40s")
	var win_bursts: Array = _burst_children(main._particles)
	_check(win_bursts.size() == win_before + 1, "win: win spawns one burst")
	var wb: CPUParticles2D = win_bursts[win_bursts.size() - 1]
	_check(wb.amount == 26, "win: burst is 26 particles (spec 3.1)")
	_check(wb.color == Color(1.0, 0.847, 0.302), "win: burst tinted gold")
	_check(main._world_root.position == Vector2.ZERO,
		"win: _set_state resets $World to (0,0) on the WIN transition")
	main.queue_free()
	await process_frame

	_delete_save()
	print("M3 P0A SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
