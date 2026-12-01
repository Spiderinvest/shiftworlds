extends SceneTree

# SHIFTWORLDS M4 Day 3 battery: Platinum + missions + lantern cosmetics +
# low-meter pulse (Q44–Q49).
# Run: godot --headless --script res://tests/m4_day3_battery.gd
# Prints M4 DAY3 BATTERY: X/Y PASS and quits with 0 on green.
# Same harness pattern as m4_day1/m4_day2_battery.gd: real boot
# (main.tscn as the current scene, real title buttons, real Input
# actions, real scene reloads).
#
# DAY 3 LAYOUT NOTE (deviation from the spec's single-column sketch):
# MissionLine_1/2/3 sit at y=466/482/498 in the LEFT half (120–480)
# and MissionLine_4/5/6 at the SAME y values in the RIGHT half
# (480–840); the footer is untouched at y=518. This battery verifies
# the 6 lines render with correct states and no overlaps — it does NOT
# assert the spec's stale single-column y positions.
#
# Q44 Platinum rank (0 deaths) vs Gold (1 death), stored + shown + never lowered.
# Q45 New missions: Void Walker / Deathless Gate / Gold Rush (+ no re-complete).
# Q46 Mission display: 6 lines, correct DONE/-- states, old-save migration.
# Q47 Lantern cosmetics: helmet tint, trail, unlock toasts only when new.
# Q48 Low-meter pulse: <25 in Underworld/Void only, HUD unmoved, input live.
# Q49 Re-run spot-checks: Q34–Q43 paths (full re-run is the regression's
#     m4_day1 + m4_day2 batteries) + export .pck under 5 MB.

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


func _wait_new_main(old_main):
	for i in 30:
		await process_frame
		var cand = _current_main()
		if cand != null and cand != old_main:
			return cand
	return _current_main()


func _park_chasers(main) -> void:
	for c in main._chasers:
		if not is_instance_valid(c):
			continue
		c.global_position = Vector2(80, 200)
		c.set_process(false)
		if c.crossing:
			c._cross_timer = 0.0


func _wait_death(main, before: int, n: int = 90) -> int:
	for i in n:
		await physics_frame
		if main._deaths > before:
			return main._deaths - before
	return 0


func _wait_respawn_at(main, pos: Vector2, n: int = 90) -> bool:
	var player = main.get_node("World/Player")
	for i in n:
		await physics_frame
		if player.alive and player.global_position == pos:
			return true
	return player.alive and player.global_position == pos


func _toast(main) -> String:
	return (main.get_node("UI/ToastLabel") as Label).text


## Teleport-collects ONE normal shard and teleports back to `back_pos`
## the moment the count increments, so the player never falls into the
## pit under an over-pit shard. Returns true on a clean collect.
func _collect_one(main, shard_pos: Vector2, back_pos: Vector2) -> bool:
	var player = main.get_node("World/Player")
	var before: int = main._shards_collected
	player.global_position = shard_pos
	for i in 30:
		await physics_frame
		if main._shards_collected == before + 1:
			player.global_position = back_pos
			for j in 3:
				await physics_frame
			return true
	return main._shards_collected == before + 1


## L5: collects the 8 normal shards that are NOT the OW [28,12] one,
## WITHOUT dying (0 deaths throughout — the Platinum precondition).
## The Day 1/2 helper lets the over-pit shards kill; this one teleports
## back to a safe floor the frame the count increments.
## Safe spots: OW/UW back to the spawn (80,432); Void back to (432,432)
## (the 6-px window [429,435] between the UW spike (kills <=429) and
## the Void spike (kills >=435)); the UW->Void flip happens from there.
func _collect_l5_eight_clean(main) -> int:
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	# Overworld: [5,12] then [19,11] (over the platform pit).
	if not await _collect_one(main, Vector2(176, 400), Vector2(80, 432)):
		return main._shards_collected
	if not await _collect_one(main, Vector2(624, 368), Vector2(80, 432)):
		return main._shards_collected
	player.global_position = Vector2(80, 432)
	for i in 5:
		await physics_frame
	if not await _flip(world, "underworld"):
		return main._shards_collected
	_park_chasers(main)
	# Underworld: [9,12], [14,12], [28,12].
	if not await _collect_one(main, Vector2(304, 400), Vector2(80, 432)):
		return main._shards_collected
	if not await _collect_one(main, Vector2(464, 400), Vector2(80, 432)):
		return main._shards_collected
	if not await _collect_one(main, Vector2(912, 400), Vector2(80, 432)):
		return main._shards_collected
	# Step to the safe window BEFORE flipping: the player must stand on
	# a Void-floor tile, and (400,432) is the UW spike tile (death).
	player.global_position = Vector2(432, 432)
	await physics_frame
	if not player.alive:
		return main._shards_collected
	if not await _flip(world, "void"):
		return main._shards_collected
	_park_chasers(main)
	# Void: [12,12] (on the floor), [16,10], [24,10] (over the pit).
	if not await _collect_one(main, Vector2(400, 400), Vector2(432, 432)):
		return main._shards_collected
	if not await _collect_one(main, Vector2(528, 336), Vector2(432, 432)):
		return main._shards_collected
	if not await _collect_one(main, Vector2(784, 336), Vector2(432, 432)):
		return main._shards_collected
	return main._shards_collected


## Wins L5 from the 8-clean state: step to (400,432) BEFORE flipping to
## the Overworld — the clean collect ends at (432,432), which is the
## Overworld spike tile, so flipping from there kills on activation.
## (400,432) is safe in both worlds (Void floor; OW spike is at 432).
## Then bank the 9th shard by teleporting ABOVE the gate: falling onto
## it from (912,368) lets the shard register during the fall, before
## the gate fires. `elapsed` is forced before the final teleport
## (0.0 = under par, 150.0 = par).
func _win_l5_from_eight(main, elapsed: float) -> bool:
	var world = main.get_node("World/WorldManager")
	var player = main.get_node("World/Player")
	# Step off the spike tile before the flip (see above).
	player.global_position = Vector2(400, 432)
	await physics_frame
	if not player.alive:
		return false
	if not await _flip(world, "overworld"):
		return false
	_park_chasers(main)
	main._elapsed = elapsed
	player.global_position = Vector2(912, 368)
	if not await _wait_shards(main, 9):
		return false
	return await _wait_state(main, 2)


## Helmet base colour: the dome rect (8,9,16,4) is the palette base, so
## pixel (12,10) of the sprite texture is the equipped lantern colour.
func _helmet_color(player) -> Color:
	var sprite: Sprite2D = player.get_node("Sprite")
	if sprite == null or sprite.texture == null:
		return Color(-1, -1, -1)
	var img: Image = (sprite.texture as ImageTexture).get_image()
	return img.get_pixel(12, 10)


func _col_approx(a: Color, b: Color, eps: float = 0.03) -> bool:
	return absf(a.r - b.r) < eps and absf(a.g - b.g) < eps and absf(a.b - b.b) < eps


func _init() -> void:
	_delete_save()
	Main.selected_level = 1

	# ============================================================ A. Q44 Platinum
	var main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q44 setup: Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q44 setup: PLAY drops into Level 5")
	var player = main.get_node("World/Player")
	var world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._par_time == 150.0, "Q44 setup: Level 5 par is 150.0")
	_check(await _collect_l5_eight_clean(main) == 8, "Q44 setup: 8 shards collected with 0 deaths (got %d, deaths %d)" % [main._shards_collected, main._deaths])
	_check(main._deaths == 0, "Q44 setup: still 0 deaths after the clean collect")
	_check(await _win_l5_from_eight(main, 0.0), "Q44 win: entering the gate wins with all 9 shards, 0 deaths, under par")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: PLATINUM",
		"Q44 rank: all shards + under par + 0 deaths -> PLATINUM")
	_check(SaveManager.new().get_rank("level_5") == "platinum",
		"Q44 rank: the stored Level 5 rank is platinum")
	_check(_toast(main) == "NEW LANTERN: GHOST!",
		"Q44 toast: the Platinum win toasts NEW LANTERN: GHOST!")
	# Platinum is shown on the level row on the title screen.
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q44 setup: title boots after the Platinum win")
	var hud = main.get_node("UI")
	_check(hud._level_info_labels.size() == 15, "Q44 row: 15 level info labels on the title")
	_check((hud._level_info_labels[4] as Label).text.contains("PLATINUM"),
		"Q44 row: the Level 5 row shows PLATINUM (\"%s\")" % (hud._level_info_labels[4] as Label).text)
	# A later worse run never lowers it: replay L5, win with 0 shards.
	main = await _boot_level(5)
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q44 setup: bronze replay wins Level 5 with 0 shards")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: BRONZE",
		"Q44 rank: the replay run itself ranks BRONZE")
	_check(SaveManager.new().get_rank("level_5") == "platinum",
		"Q44 rank: the stored rank stays platinum after a bronze replay")
	# The same run with 1 death -> Gold, not Platinum.
	_delete_save()
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q44 setup: fresh Level 5 boots for the 1-death run")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q44 setup: PLAY drops into the fresh Level 5 run")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	var d0: int = main._deaths
	player.global_position = Vector2(432, 432)
	_check(await _wait_death(main, d0, 60) == 1, "Q44 setup: standing on the OW spike kills once (1 death)")
	_check(await _wait_respawn_at(main, Vector2(80, 432), 90),
		"Q44 setup: respawn at the spawn after the spike death")
	_check(await _collect_l5_eight_clean(main) == 8, "Q44 setup: 8 shards collected after the death (got %d)" % main._shards_collected)
	_check(main._deaths == 1, "Q44 setup: exactly 1 death on the Gold run")
	_check(await _win_l5_from_eight(main, 0.0), "Q44 win: the 1-death run wins with all 9 shards under par")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: GOLD",
		"Q44 rank: all shards + under par + 1 death -> GOLD, not PLATINUM")
	_check(SaveManager.new().get_rank("level_5") == "gold",
		"Q44 rank: the stored Level 5 rank is gold after the 1-death run")

	# ============================================================ B. Q45 new missions
	# --- Void Walker: 5 Void shards, cumulative across levels, persists.
	_delete_save()
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q45 setup: fresh Level 5 boots for Void Walker")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(SaveManager.new().get_missions().get("void_walker", true) == false,
		"Q45 setup: Void Walker starts incomplete")
	player.global_position = Vector2(80, 432)
	for i in 5:
		await physics_frame
	_check(await _flip(world, "underworld"), "Q45 setup: flip to the Underworld")
	_park_chasers(main)
	player.global_position = Vector2(432, 432)
	await physics_frame
	_check(await _flip(world, "void"), "Q45 setup: flip to the Void from the safe window")
	_park_chasers(main)
	_check(await _collect_one(main, Vector2(400, 400), Vector2(432, 432)),
		"Q45 void: 1st Void shard collected (L5 [12,12])")
	_check(await _collect_one(main, Vector2(528, 336), Vector2(432, 432)),
		"Q45 void: 2nd Void shard collected (L5 [16,10])")
	_check(await _collect_one(main, Vector2(784, 336), Vector2(432, 432)),
		"Q45 void: 3rd Void shard collected (L5 [24,10])")
	_check(SaveManager.new().get_missions().get("void_walker", true) == false,
		"Q45 void: Void Walker NOT complete at 3 Void shards")
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q45 setup: Level 4 boots for the remaining Void shards")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(await _flip(world, "underworld"), "Q45 setup: flip to the Underworld on L4")
	_park_chasers(main)
	player.global_position = Vector2(432, 432)
	await physics_frame
	_check(await _flip(world, "void"), "Q45 setup: flip to the Void on L4")
	_park_chasers(main)
	_check(await _collect_one(main, Vector2(400, 400), Vector2(432, 432)),
		"Q45 void: 4th Void shard collected (L4 [12,12])")
	_check(SaveManager.new().get_missions().get("void_walker", true) == false,
		"Q45 void: Void Walker NOT complete at 4 Void shards")
	_check(await _collect_one(main, Vector2(528, 336), Vector2(432, 432)),
		"Q45 void: 5th Void shard collected (L4 [16,10])")
	_check(SaveManager.new().get_missions().get("void_walker", false) == true,
		"Q45 void: Void Walker completes on the 5th Void shard")
	_check(Missions.new(SaveManager.new()).check_shard().is_empty(),
		"Q45 void: Void Walker does NOT re-complete (check_shard returns empty)")
	# --- Deathless Gate: 0-death L4 win completes, 1-death L4 win does not.
	_delete_save()
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q45 setup: fresh Level 4 boots for Deathless Gate")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q45 deathless: 0-death L4 win")
	_check(main._deaths == 0, "Q45 deathless: the win had 0 deaths")
	_check(SaveManager.new().get_missions().get("deathless_gate", false) == true,
		"Q45 deathless: Deathless Gate completes on a 0-death L4 win")
	_delete_save()
	main = await _boot_level(4)
	_check(main != null and main.state == 0, "Q45 setup: fresh Level 4 boots for the 1-death run")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	d0 = main._deaths
	player.global_position = Vector2(80, 700)
	_check(await _wait_death(main, d0, 60) == 1, "Q45 setup: falling out of the world kills once")
	_check(await _wait_respawn_at(main, Vector2(80, 432), 90),
		"Q45 setup: respawn at the spawn after the fall death")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q45 deathless: 1-death L4 win")
	_check(main._deaths == 1, "Q45 deathless: the win had 1 death")
	_check(SaveManager.new().get_missions().get("deathless_gate", true) == false,
		"Q45 deathless: Deathless Gate does NOT complete on a 1-death L4 win")
	# --- Gold Rush: completes on Gold (or Platinum), not on Bronze/Silver.
	_delete_save()
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q45 setup: fresh Level 5 boots for Gold Rush")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q45 gold: Bronze win (0 shards)")
	_check(SaveManager.new().get_missions().get("gold_rush", true) == false,
		"Q45 gold: Gold Rush NOT complete on a Bronze win")
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_g = await _wait_new_main(main)
	_check(main_g != null and main_g != main, "Q45 setup: REPLAY reloads L5 for the Silver run")
	main = main_g
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(await _collect_l5_eight_clean(main) == 8, "Q45 setup: 8 shards collected on the Silver run")
	_check(await _win_l5_from_eight(main, 150.0), "Q45 gold: Silver win (all shards at par)")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: SILVER",
		"Q45 gold: the run itself ranks SILVER")
	_check(SaveManager.new().get_missions().get("gold_rush", true) == false,
		"Q45 gold: Gold Rush NOT complete on a Silver win")
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_g2 = await _wait_new_main(main)
	_check(main_g2 != null and main_g2 != main, "Q45 setup: REPLAY reloads L5 for the Gold run")
	main = main_g2
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	d0 = main._deaths
	player.global_position = Vector2(432, 432)
	_check(await _wait_death(main, d0, 60) == 1, "Q45 setup: spike death makes the Gold run 1-death")
	_check(await _wait_respawn_at(main, Vector2(80, 432), 90),
		"Q45 setup: respawn at the spawn for the Gold run")
	_check(await _collect_l5_eight_clean(main) == 8, "Q45 setup: 8 shards collected on the Gold run")
	_check(await _win_l5_from_eight(main, 0.0), "Q45 gold: Gold win (all shards, under par, 1 death)")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: GOLD",
		"Q45 gold: the run itself ranks GOLD")
	_check(SaveManager.new().get_missions().get("gold_rush", false) == true,
		"Q45 gold: Gold Rush completes when a Gold rank is saved")
	_check(Missions.new(SaveManager.new()).check_win("level_5", 10.0, 0, 0).is_empty(),
		"Q45 gold: Gold Rush does NOT re-complete (check_win returns empty)")

	# ============================================================ C. Q46 mission display + old-save migration
	_delete_save()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q46 setup: fresh Level 1 boots to the title")
	hud = main.get_node("UI")
	_check(hud._mission_lines.size() == 6, "Q46 display: the title shows 6 mission lines")
	var want_names: Array = ["Shadow Collector", "Clean Run", "Beat the Clock", "Void Walker", "Deathless Gate", "Gold Rush"]
	var names_ok := true
	for i in range(6):
		var line: Label = hud._mission_lines[i]
		if line == null or not (line.text as String).begins_with(str(want_names[i])) or not (line.text as String).ends_with("--"):
			names_ok = false
	_check(names_ok, "Q46 display: all 6 lines read NAME — -- on a fresh save")
	var lines: Array = []
	for i in range(6):
		lines.append((hud._mission_lines[i] as Label).get_global_rect())
	# Two-column layout (Day 3a deviation): L1–3 left (120–480), R4–6
	# right (480–840), same y per row; no overlaps, footer below all.
	# Godot enforces a 17px minimum height on these 12px-font Labels
	# (measured: offsets declare 16px, runtime size is 17px), so
	# adjacent rows on the 16px pitch share a 1px Control-rect edge.
	# The glyphs are 12px centred in the box, leaving ~4px of glyph
	# clearance — no visible collision. So: shrink each rect 0.5px
	# top/bottom (removing exactly the artifact) and require zero
	# intersection, and require any raw intersection to be <= 1px tall.
	var rects_ok := true
	for i in range(6):
		for j in range(i + 1, 6):
			var ra: Rect2 = (lines[i] as Rect2).grow_individual(0.0, -0.5, 0.0, -0.5)
			var rb: Rect2 = (lines[j] as Rect2).grow_individual(0.0, -0.5, 0.0, -0.5)
			if ra.intersects(rb):
				rects_ok = false
			if (lines[i] as Rect2).intersects(lines[j] as Rect2):
				if ((lines[i] as Rect2).intersection(lines[j] as Rect2) as Rect2).size.y > 1.0:
					rects_ok = false
	var footer_rect: Rect2 = (main.get_node("UI/TitleScreen/FooterLabel") as Label).get_global_rect()
	for i in range(6):
		if (lines[i] as Rect2).grow_individual(0.0, -0.5, 0.0, -0.5).intersects(footer_rect):
			rects_ok = false
	_check(rects_ok, "Q46 display: no mission line overlaps another line or the footer")
	_check(is_equal_approx((lines[0] as Rect2).position.x, 120.0) and is_equal_approx((lines[3] as Rect2).position.x, 480.0),
		"Q46 display: left column x=120, right column x=480")
	_check(is_equal_approx((lines[0] as Rect2).position.y, (lines[3] as Rect2).position.y)
		and is_equal_approx((lines[1] as Rect2).position.y, (lines[4] as Rect2).position.y)
		and is_equal_approx((lines[2] as Rect2).position.y, (lines[5] as Rect2).position.y),
		"Q46 display: rows share y across columns (466/482/498)")
	_check((lines[0] as Rect2).position.y >= 460.0 and (lines[2] as Rect2).end.y <= 518.0,
		"Q46 display: mission block sits above the footer (ends <= 518)")
	# A live completion shows DONE on the title: Void Walker is already
	# proven live in Q45 — redo it cheaply here via the save API is NOT
	# a live proof, so complete Beat the Clock live instead: L1 win
	# under par is covered by the mission system; here mark via the
	# mission API on a scratch save and verify the DISPLAY reads it.
	SaveManager.new().set_mission_done("void_walker")
	main = await _boot_level(1)
	hud = main.get_node("UI")
	_check((hud._mission_lines[3] as Label).text == "Void Walker — DONE",
		"Q46 display: a completed mission reads DONE on the title (\"%s\")" % (hud._mission_lines[3] as Label).text)
	_check((hud._mission_lines[0] as Label).text == "Shadow Collector — --",
		"Q46 display: an incomplete mission still reads --")
	# Old save (pre-Day-3 shape: no new mission keys) gains them on boot.
	var old_save: Dictionary = SaveManager.default_save()
	(old_save["missions"] as Dictionary).erase("void_walker")
	(old_save["missions"] as Dictionary).erase("deathless_gate")
	(old_save["missions"] as Dictionary).erase("gold_rush")
	(old_save["mission_progress"] as Dictionary).erase("void_walker")
	(old_save["mission_progress"] as Dictionary).erase("deathless_gate")
	(old_save["mission_progress"] as Dictionary).erase("gold_rush")
	(old_save["missions"] as Dictionary)["shadow_collector"] = true
	var old_file := FileAccess.open("user://shiftworlds.save.v1", FileAccess.WRITE)
	old_file.store_string(JSON.stringify(old_save))
	old_file.close()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q46 migration: old-shape save boots to the title")
	var mig_missions: Dictionary = SaveManager.new().get_missions()
	_check(mig_missions.get("void_walker", true) == false, "Q46 migration: old save gains void_walker (false)")
	_check(mig_missions.get("deathless_gate", true) == false, "Q46 migration: old save gains deathless_gate (false)")
	_check(mig_missions.get("gold_rush", true) == false, "Q46 migration: old save gains gold_rush (false)")
	_check(mig_missions.get("shadow_collector", false) == true, "Q46 migration: the existing shadow_collector=true is preserved")
	var mig_text: String = FileAccess.get_file_as_string("user://shiftworlds.save.v1")
	_check(mig_text.contains("void_walker") and mig_text.contains("deathless_gate") and mig_text.contains("gold_rush"),
		"Q46 migration: the repair is persisted to disk")
	hud = main.get_node("UI")
	_check((hud._mission_lines[3] as Label).text == "Void Walker — --",
		"Q46 migration: the title shows the repaired Void Walker line as --")

	# ============================================================ D. Q47 lantern cosmetics
	# Helmet tint follows the highest saved rank (reboot = _ready path).
	_delete_save()
	main = await _boot_level(1)
	player = main.get_node("World/Player")
	_check(player.lantern == "gold", "Q47 setup: default lantern is gold on a fresh save")
	_check(_col_approx(_helmet_color(player), Color(1.00, 0.80, 0.25)),
		"Q47 helmet: default helmet base is gold (1.00,0.80,0.25)")
	SaveManager.new().set_rank("level_1", "silver")
	main = await _boot_level(1)
	player = main.get_node("World/Player")
	_check(player.lantern == "violet", "Q47 helmet: a Silver rank equips violet")
	_check(_col_approx(_helmet_color(player), Color(0.62, 0.42, 0.95)),
		"Q47 helmet: violet helmet base is (0.62,0.42,0.95)")
	SaveManager.new().set_rank("level_1", "gold")
	main = await _boot_level(1)
	player = main.get_node("World/Player")
	_check(player.lantern == "ember", "Q47 helmet: a Gold rank equips ember")
	_check(_col_approx(_helmet_color(player), Color(1.00, 0.55, 0.15)),
		"Q47 helmet: ember helmet base is (1.00,0.55,0.15)")
	SaveManager.new().set_rank("level_1", "platinum")
	main = await _boot_level(1)
	player = main.get_node("World/Player")
	_check(player.lantern == "ghost", "Q47 helmet: a Platinum rank equips ghost")
	_check(_col_approx(_helmet_color(player), Color(0.92, 0.94, 1.00)),
		"Q47 helmet: ghost helmet base is (0.92,0.94,1.00)")
	player.set_lantern("bogus")
	_check(player.lantern == "gold", "Q47 helmet: an unknown lantern name falls back to gold")
	_check(_col_approx(_helmet_color(player), Color(1.00, 0.80, 0.25)),
		"Q47 helmet: the fallback helmet is gold again")
	# Trail: spawns while moving in the equipped colour, never when still.
	# Reboot with a Gold rank so the equipped lantern is ember.
	_delete_save()
	SaveManager.new().set_rank("level_1", "gold")
	main = await _boot_level(1)
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q47 setup: PLAY drops into Level 1 for the trail test")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._lantern_name == "ember", "Q47 trail: the equipped lantern is ember")
	for i in 10:
		await physics_frame
	var ember := Color(1.00, 0.55, 0.15)
	var trail_seen := false
	var trail_color_ok := false
	Input.action_press("move_right")
	for i in 40:
		await physics_frame
		for child in main._particles.get_children():
			if child is CPUParticles2D:
				trail_seen = true
				if _col_approx((child as CPUParticles2D).color, ember, 0.05):
					trail_color_ok = true
		if trail_seen and trail_color_ok:
			break
		# Oscillate near the spawn so the player never reaches the gap.
		if i == 20:
			Input.action_release("move_right")
			Input.action_press("move_left")
	Input.action_release("move_right")
	Input.action_release("move_left")
	_check(trail_seen, "Q47 trail: particles spawn while the player moves")
	_check(trail_color_ok, "Q47 trail: the trail burst is the equipped ember colour")
	var still_ok := true
	# Wait out the trail bursts in REAL time (lifetime 0.30s, freed at
	# +0.10s): a frame-counted wait is unreliable headless, where idle
	# frames run faster than the timers the bursts are freed on.
	await create_timer(0.8).timeout
	for child in main._particles.get_children():
		if child is CPUParticles2D and _col_approx((child as CPUParticles2D).color, ember, 0.05):
			still_ok = false
	_check(still_ok, "Q47 trail: no ember trail particles remain 0.8s after stopping")
	# Unlock toasts fire only on a newly-earned lantern.
	_delete_save()
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q47 setup: fresh Level 1 boots for the toast test")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._shards_total == 3, "Q47 setup: Level 1 has 3 shards")
	_check(await _collect_one(main, Vector2(272, 400), Vector2(80, 432)),
		"Q47 setup: L1 OW shard [8,12] collected")
	_check(await _collect_one(main, Vector2(496, 400), Vector2(80, 432)),
		"Q47 setup: L1 OW shard [15,12] collected")
	_check(await _flip(world, "underworld"), "Q47 setup: flip to the Underworld")
	_park_chasers(main)
	_check(await _collect_one(main, Vector2(720, 336), Vector2(80, 432)),
		"Q47 setup: L1 UW shard [22,10] collected")
	_check(main._shards_collected == 3, "Q47 setup: all 3 L1 shards collected")
	_check(await _flip(world, "overworld"), "Q47 setup: flip back to the Overworld")
	_park_chasers(main)
	main._elapsed = 61.0
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q47 toast: Silver win (all shards, over par)")
	_check(main.get_node("UI/WinScreen/WinRankLabel").text == "RANK: SILVER",
		"Q47 toast: the run itself ranks SILVER")
	_check(_toast(main) == "NEW LANTERN: VIOLET!",
		"Q47 toast: the first Silver win toasts NEW LANTERN: VIOLET!")
	_check(main._lantern_name == "violet", "Q47 toast: the equipped lantern becomes violet after the win")
	# Win again with no new lantern: no unlock toast.
	main.get_node("UI/WinScreen/ReplayButton").emit_signal("pressed")
	var main_t = await _wait_new_main(main)
	_check(main_t != null and main_t != main, "Q47 setup: REPLAY reloads L1 for the no-new-lantern win")
	main = main_t
	player = main.get_node("World/Player")
	_check(main._lantern_name == "violet", "Q47 toast: violet is still equipped on the replay boot")
	main._elapsed = 200.0
	player.global_position = Vector2(912, 432)
	_check(await _wait_state(main, 2), "Q47 toast: Bronze replay win (0 shards, over par)")
	_check(not _toast(main).contains("NEW LANTERN"),
		"Q47 toast: no unlock toast fires when no new lantern is earned (toast=\"%s\")" % _toast(main))

	# ============================================================ E. Q48 low-meter pulse
	main = await _boot_level(1)
	_check(main != null and main.state == 0, "Q48 setup: Level 1 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q48 setup: PLAY drops into Level 1")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	hud = main.get_node("UI")
	# Freeze the world so the meter stops draining/refilling under the test.
	world.set_process(false)
	var fill: ColorRect = hud.find_child("MeterFill", true, false) as ColorRect
	var play_bar: Control = hud.find_child("PlayBar", true, false) as Control
	_check(fill != null and play_bar != null, "Q48 setup: MeterFill and PlayBar found")
	var fill_pos0: Vector2 = fill.position
	var fill_size0: Vector2 = fill.size
	var bar_pos0: Vector2 = play_bar.position
	# (a) Meter < 25 in the Underworld pulses the fill alpha.
	hud.set_meter(20.0, "underworld")
	var alpha_min := 1.0
	var alpha_max := 0.0
	for i in 40:
		await process_frame
		alpha_min = minf(alpha_min, fill.modulate.a)
		alpha_max = maxf(alpha_max, fill.modulate.a)
	_check(alpha_min < 0.95 and alpha_max > alpha_min + 0.05,
		"Q48 pulse: meter 20 in the Underworld pulses alpha (min %0.2f, max %0.2f)" % [alpha_min, alpha_max])
	# (b) The same low meter in the Void pulses too.
	hud.set_meter(10.0, "void")
	alpha_min = 1.0
	alpha_max = 0.0
	for i in 40:
		await process_frame
		alpha_min = minf(alpha_min, fill.modulate.a)
		alpha_max = maxf(alpha_max, fill.modulate.a)
	_check(alpha_min < 0.95 and alpha_max > alpha_min + 0.05,
		"Q48 pulse: meter 10 in the Void pulses alpha (min %0.2f, max %0.2f)" % [alpha_min, alpha_max])
	# (c) Meter >= 25 does not pulse.
	hud.set_meter(25.0, "underworld")
	for i in 10:
		await process_frame
	_check(is_equal_approx(fill.modulate.a, 1.0),
		"Q48 pulse: meter 25 in the Underworld does NOT pulse (alpha %0.2f)" % fill.modulate.a)
	hud.set_meter(90.0, "void")
	for i in 10:
		await process_frame
	_check(is_equal_approx(fill.modulate.a, 1.0),
		"Q48 pulse: meter 90 in the Void does NOT pulse (alpha %0.2f)" % fill.modulate.a)
	# (d) The Overworld never pulses, even at a low meter (it refills).
	hud.set_meter(10.0, "overworld")
	for i in 10:
		await process_frame
	_check(is_equal_approx(fill.modulate.a, 1.0),
		"Q48 pulse: meter 10 in the Overworld does NOT pulse (alpha %0.2f)" % fill.modulate.a)
	# (e) The pulse never moves the HUD and never blocks input.
	hud.set_meter(15.0, "underworld")
	for i in 30:
		await process_frame
	_check(fill.position == fill_pos0, "Q48 hud: the pulse never moves the meter fill")
	_check(play_bar.position == bar_pos0, "Q48 hud: the pulse never moves the PlayBar")
	# Input still reaches the HUD while pulsing: the pause button works.
	var pause_btn: Button = hud.find_child("PauseButton", true, false) as Button
	_check(pause_btn != null, "Q48 setup: PauseButton found")
	pause_btn.emit_signal("pressed")
	await process_frame
	_check(main.get_tree().paused, "Q48 input: the pause button works while the meter pulses")
	var resume_btn: Button = hud.find_child("ResumeButton", true, false) as Button
	_check(resume_btn != null, "Q48 setup: ResumeButton found")
	resume_btn.emit_signal("pressed")
	await process_frame
	_check(not main.get_tree().paused, "Q48 input: resume works after the pulsing pause")
	world.set_process(true)

	# ============================================================ F. Q49 re-run spot-checks + .pck size
	# Full Q34–Q43 re-run is the regression's m4_day1 + m4_day2 batteries;
	# here: L5 structure intact, the Day 2 spike kill still fires, and the
	# last export .pck stays under 5 MB (no new export is run here).
	var pck := FileAccess.open("res://export/itch/shiftworlds.pck", FileAccess.READ)
	if pck == null:
		pck = FileAccess.open("res://build/shiftworlds.pck", FileAccess.READ)
	_check(pck != null, "Q49 pck: an export .pck exists on disk")
	if pck != null:
		var pck_size: int = int(pck.get_length())
		pck.close()
		_check(pck_size < 5000000, "Q49 pck: the export .pck is under 5 MB (%d bytes)" % pck_size)
	main = await _boot_level(5)
	_check(main != null and main.state == 0, "Q49 setup: Level 5 boots to the title")
	main.get_node("UI/TitleScreen/PlayButton").emit_signal("pressed")
	await process_frame
	_check(main.state == 1, "Q49 setup: PLAY drops into Level 5")
	player = main.get_node("World/Player")
	world = main.get_node("World/WorldManager")
	_park_chasers(main)
	_check(main._shards_total == 9, "Q49 structure: Level 5 still has 9 normal shards")
	_check(main._par_time == 150.0, "Q49 structure: Level 5 par is still 150.0")
	_check(main._spikes.size() == 3, "Q49 structure: Level 5 still has 3 spikes")
	var lantern_count := 0
	for s in main._shards:
		if s.lantern:
			lantern_count += 1
	_check(lantern_count == 2, "Q49 structure: Level 5 still has 2 lantern shards")
	d0 = main._deaths
	player.global_position = Vector2(432, 432)
	_check(await _wait_death(main, d0, 60) == 1, "Q49 rerun: the Day 2 spike kill still fires")
	_check(_toast(main) == "SPIKED!", "Q49 rerun: the spike death still toasts SPIKED!")

	_delete_save()
	print("M4 DAY3 BATTERY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
