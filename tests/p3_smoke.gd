extends SceneTree

# SHIFTWORLDS P3 smoke test: HUD, touch, audio, tutorial.
# Run: godot --headless --script res://tests/p3_smoke.gd
# Prints P3 SMOKE: X/Y PASS and quits with 0 on green.
# NOTE: REPLAY (scene reload) is NOT testable here — the test script is the
# tree, so there is no current scene to reload. It is covered by the Q-battery
# through the real boot (main.tscn as current scene).

var _pass := 0
var _fail := 0

var _saw_play := false
var _saw_pause := false
var _saw_mute := false
var _saw_replay := false
var _saw_next := false
var _saw_skip := false


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _on_play() -> void:
	_saw_play = true


func _on_pause() -> void:
	_saw_pause = true


func _on_mute() -> void:
	_saw_mute = true


func _on_replay() -> void:
	_saw_replay = true


func _on_next() -> void:
	_saw_next = true


func _on_skip() -> void:
	_saw_skip = true


func _init() -> void:
	# Clean slate: earlier smoke runs may have left a best / tutorial_seen.
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")

	# ---------------------------------------------------------- standalone HUD
	var hud_packed := load("res://scenes/hud.tscn") as PackedScene
	var hud := hud_packed.instantiate()
	root.add_child(hud)
	await process_frame
	await process_frame

	_check(hud is HUD, "hud.tscn instantiates as HUD")
	var fill: ColorRect = hud.get_node("PlayBar/MeterBack/MeterFill")
	var world_label: Label = hud.get_node("PlayBar/WorldLabel")
	var shard_label: Label = hud.get_node("PlayBar/ShardLabel")
	var timer_label: Label = hud.get_node("PlayBar/TimerLabel")
	var best_label: Label = hud.get_node("TitleScreen/BestLabel")
	var title_screen: Control = hud.get_node("TitleScreen")
	var win_screen: Control = hud.get_node("WinScreen")
	var play_bar: Control = hud.get_node("PlayBar")
	var toast_label: Label = hud.get_node("ToastLabel")
	var mute_button: Button = hud.get_node("MuteButton")
	var pause_label: Label = hud.get_node("PauseLabel")
	var banner: Control = hud.get_node("TutorialBanner")
	var tut_title: Label = hud.get_node("TutorialBanner/TutorialTitle")
	var tut_hint: Label = hud.get_node("TutorialBanner/TutorialHint")
	var skip_button: Button = hud.get_node("TutorialBanner/SkipButton")

	hud.set_meter(100.0, "overworld")
	_check(fill.size == Vector2(234.0, 18.0), "meter full in Overworld (234 wide)")
	_check(fill.color == Color(1.0, 0.847, 0.302, 1.0), "meter gold in Overworld")
	_check(world_label.text == "OVERWORLD", "world word OVERWORLD")
	hud.set_meter(50.0, "underworld")
	_check(fill.size == Vector2(117.0, 18.0), "meter half in Underworld (117 wide)")
	_check(fill.color == Color(0.68, 0.48, 1.0, 1.0), "meter violet in Underworld")
	_check(world_label.text == "UNDERWORLD", "world word UNDERWORLD")
	hud.set_meter(0.0, "overworld")
	_check(fill.size.x == 0.0, "meter empty at 0")

	hud.set_shards(2, 3)
	_check(shard_label.text == "SHARDS  2 / 3", "shard label 2 / 3")
	hud.set_timer(75.5)
	_check(timer_label.text == "1:15.5", "timer formats 75.5s as 1:15.5")
	hud.set_timer(5.0)
	_check(timer_label.text == "0:05.0", "timer formats 5s as 0:05.0")

	# P1: show_title now takes a levels array (M1 best-dict signature is gone).
	hud.show_title([])
	_check(best_label.text == "NO RUNS YET", "title with no save says NO RUNS YET")
	_check(title_screen.visible and not play_bar.visible and not win_screen.visible,
		"title shows, play bar + win hidden")
	hud.show_title([
		{"index": 1, "name": "Level 1", "best": {"time": 39.8, "shards": 2, "deaths": 1}, "rank": "gold", "unlocked": true, "shards_total": 3},
		{"index": 2, "name": "Level 2", "best": {}, "rank": "", "unlocked": false},
		{"index": 3, "name": "Level 3", "best": {}, "rank": "", "unlocked": false},
	])
	_check("39.8s" in best_label.text and "2 / 3" in best_label.text,
		"title best line shows 39.8s and 2 / 3 shards")
	_check(hud.get_node("TitleScreen/LevelSelect/LevelButton_2").disabled,
		"level select: locked Level 2 button is disabled")
	_check(hud.get_node("TitleScreen/LevelSelect/LevelInfo_2").text == "LOCKED",
		"level select: locked Level 2 row reads LOCKED")
	_check("GOLD" in hud.get_node("TitleScreen/LevelSelect/LevelInfo_1").text,
		"level select: Level 1 row shows its rank")

	hud.show_win(45.2, 3, 1, {"time": 39.8, "shards": 2, "deaths": 1})
	_check(win_screen.visible and not title_screen.visible and not play_bar.visible,
		"win shows, title + play bar hidden")
	_check(hud.get_node("WinScreen/WinTimeLabel").text == "TIME  45.2s   (PAR  60.0s)",
		"win time line with par")
	_check("3 / 3" in hud.get_node("WinScreen/WinStatsLabel").text
		and "DEATHS  1" in hud.get_node("WinScreen/WinStatsLabel").text,
		"win stats line shards + deaths")
	_check(hud.get_node("WinScreen/WinBestLabel").text == "BEST  39.8s",
		"win best line 39.8s")
	hud.show_win(10.0, 0, 0, {})
	_check(hud.get_node("WinScreen/WinBestLabel").text == "BEST  --",
		"win best line -- with no best")
	# P1: the HUD no longer stubs NEXT itself — the button emits next_pressed
	# and Main drives it; show_next_note renders the "all cleared" text.
	hud.next_pressed.connect(_on_next)
	hud.get_node("WinScreen/NextButton").emit_signal("pressed")
	_check(_saw_next, "NEXT button emits next_pressed (Main drives the flow)")
	hud.show_next_note("All levels cleared!")
	_check(hud.get_node("WinScreen/NextNoteLabel").visible
		and hud.get_node("WinScreen/NextNoteLabel").text == "All levels cleared!",
		"show_next_note reveals the all-cleared text")

	hud.show_play()
	_check(play_bar.visible and not title_screen.visible and not win_screen.visible,
		"show_play restores the in-game HUD")

	hud.show_toast("TEST!")
	_check(toast_label.visible and toast_label.text == "TEST!", "toast shows text")

	hud.set_muted(true)
	_check(mute_button.text == "MUTED", "mute button reads MUTED when muted")
	hud.set_muted(false)
	_check(mute_button.text == "MUTE", "mute button reads MUTE when unmuted")

	hud.show_step("MOVE", "Reach the glowing marker.", false)
	_check(banner.visible and tut_title.text == "MOVE"
		and tut_hint.text == "Reach the glowing marker." and not skip_button.visible,
		"tutorial step 1 banner, no SKIP on step 1")
	hud.show_step("JUMP", "Clear the gap in the floor.", true)
	_check(skip_button.visible, "SKIP appears from step 2 onward")
	hud.hide_step()
	_check(not banner.visible, "hide_step hides the banner")

	hud.set_paused(true)
	_check(hud.get_node("PauseScreen").visible, "pause screen shows when paused")
	_check(not pause_label.visible, "old PAUSED label stays hidden")
	hud.set_paused(false)
	_check(not hud.get_node("PauseScreen").visible, "pause screen hides when unpaused")
	_check(not pause_label.visible, "PAUSED label hides when unpaused")

	hud.play_pressed.connect(_on_play)
	hud.pause_pressed.connect(_on_pause)
	hud.mute_pressed.connect(_on_mute)
	hud.replay_pressed.connect(_on_replay)
	hud.skip_step_pressed.connect(_on_skip)
	hud.get_node("TitleScreen/PlayButton").emit_signal("pressed")
	_check(_saw_play, "PLAY button emits play_pressed")
	hud.get_node("PauseButton").emit_signal("pressed")
	_check(_saw_pause, "PAUSE button emits pause_pressed")
	hud.get_node("MuteButton").emit_signal("pressed")
	_check(_saw_mute, "MUTE button emits mute_pressed")
	hud.get_node("WinScreen/ReplayButton").emit_signal("pressed")
	_check(_saw_replay, "REPLAY button emits replay_pressed")
	hud.show_step("SHIFT", "Shift, then grab the ghosted shard.", true)
	hud.get_node("TutorialBanner/SkipButton").emit_signal("pressed")
	_check(_saw_skip, "SKIP button emits skip_step_pressed")
	hud.hide_step()
	hud.queue_free()

	# ------------------------------------------------------- standalone touch
	var tc_packed := load("res://scenes/touch_controls.tscn") as PackedScene
	var tc := tc_packed.instantiate()
	root.add_child(tc)
	await process_frame

	_check(tc is TouchControls, "touch_controls.tscn instantiates as TouchControls")
	_check(TouchControls.should_show() == false, "should_show false headless (no touchscreen)")
	_check(tc.visible == false, "touch layer hidden headless")
	_check("move_left" in TouchControls.ACTIONS and "shift" in TouchControls.ACTIONS,
		"touch ACTIONS cover move_left/move_right/jump/shift")

	# The real wiring path: _wire connects button_down/up to action_press/release.
	tc._wire("BtnShift", "shift")
	var btn_shift: Button = tc.get_node("BtnShift")
	_check(btn_shift.button_down.get_connections().size() >= 1,
		"BtnShift wired to an action on button_down")
	btn_shift.emit_signal("button_down")
	_check(Input.is_action_pressed("shift"), "BtnShift down presses the real shift action")
	btn_shift.emit_signal("button_up")
	_check(not Input.is_action_pressed("shift"), "BtnShift up releases the shift action")
	tc._wire("BtnLeft", "move_left")
	var btn_left: Button = tc.get_node("BtnLeft")
	btn_left.emit_signal("button_down")
	_check(Input.is_action_pressed("move_left"), "BtnLeft down presses the real move_left action")
	btn_left.emit_signal("button_up")
	_check(not Input.is_action_pressed("move_left"), "BtnLeft up releases move_left")

	tc._press("jump")
	_check(Input.is_action_pressed("jump"), "_press dispatches jump")
	tc._press("move_right")
	_check(Input.is_action_pressed("move_right"), "_press dispatches move_right")
	tc._release_all()
	_check(not Input.is_action_pressed("jump") and not Input.is_action_pressed("move_right"),
		"_release_all clears held actions (no stuck keys)")
	tc.queue_free()

	# ------------------------------------------------------- standalone audio
	var am := AudioManager.new()
	root.add_child(am)
	await process_frame
	await process_frame

	_check(am._sfx_players.size() == 4, "audio SFX pool built (4 players)")
	_check(am._sfx_streams.size() == 9, "all 9 SFX pre-rendered to WAV")
	var sfx_wav_ok := true
	for sfx_name in ["shift", "jump", "shard", "hiss", "crash", "fanfare", "click", "tick", "cross"]:
		var w: AudioStreamWAV = am._sfx_streams[sfx_name]
		if w == null or w.data.size() == 0 or w.mix_rate != AudioManager.MIX_RATE:
			sfx_wav_ok = false
			print("  sfx wav bad: ", sfx_name)
	_check(sfx_wav_ok, "each SFX WAV is non-empty at 22050 Hz")
	_check(am._music_bright.stream != null and am._music_bright.stream.data.size() > 0,
		"bright music loop rendered (non-empty WAV)")
	_check(am._music_shadow.stream != null and am._music_shadow.stream.data.size() > 0,
		"shadow music loop rendered (non-empty WAV)")
	_check(am._music_bright.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"music loops forward")
	var sfx_lengths: Dictionary = {
		"shift": 0.35, "jump": 0.14, "shard": 0.5, "hiss": 0.45,
		"crash": 0.35, "fanfare": 0.9, "click": 0.06,
		"tick": 0.06, "cross": 0.35,
	}
	var sfx_ok := true
	for sfx_name in sfx_lengths.keys():
		var buf: PackedVector2Array = am._make_sfx(sfx_name)
		var want: int = int(float(AudioManager.MIX_RATE) * float(sfx_lengths[sfx_name]))
		if buf.size() != want:
			sfx_ok = false
			print("  sfx ", sfx_name, " size ", buf.size(), " want ", want)
	_check(sfx_ok, "all 9 SFX synthesize at the right frame counts")
	_check(am._make_sfx("nope").is_empty(), "unknown SFX name returns an empty buffer")
	var shard_buf: PackedVector2Array = am._make_sfx("shard")
	var peak := 0.0
	for i in mini(200, shard_buf.size()):
		peak = maxf(peak, absf(shard_buf[i].x))
	_check(peak > 0.05 and peak <= 1.0, "shard chime has audible, non-clipping samples")

	_check(not am._unlocked, "audio locked before the first input (web policy)")
	am._unlock()
	am.play_sfx("shard")
	_check(am._unlocked, "first input unlocks audio, SFX plays without error")
	# Rapid SFX overlap: 5 plays in one frame must not error and must
	# round-robin through the pool (index wraps: 1 shard + 5 clicks = 6).
	for i in 5:
		am.play_sfx("click")
	_check(am._sfx_index == 2, "SFX pool round-robins (6 plays -> index 2)")

	am.set_world("underworld")
	_check(am._underworld, "set_world(\"underworld\") switches to the shadow side")
	await create_timer(0.4).timeout
	_check(is_equal_approx(am._music_shadow.volume_db, 0.0)
		and is_equal_approx(am._music_bright.volume_db, -60.0),
		"music crossfades to shadow after 0.25s")
	am.set_world("overworld")
	await create_timer(0.4).timeout
	_check(is_equal_approx(am._music_bright.volume_db, 0.0)
		and is_equal_approx(am._music_shadow.volume_db, -60.0),
		"music crossfades back to bright")
	_check(absf(am.CROSSFADE_TIME - 0.25) < 0.001, "crossfade time is the frozen 0.25s")

	am.set_muted(true)
	_check(am.is_muted() and AudioServer.is_bus_mute(0), "mute silences the master bus")
	am.set_muted(false)
	_check(not am.is_muted() and not AudioServer.is_bus_mute(0), "unmute restores the bus")
	am.queue_free()

	# ------------------------------------------------- level instance: wiring
	var packed := load("res://scenes/level_1.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	_check(main.get_node("UI") is HUD, "level UI node is the HUD instance")
	_check(main.get_node("Audio") is AudioManager, "level has the Audio node")
	_check(main.get_node("TouchControls") is TouchControls, "level has TouchControls")
	_check(main.state == 0, "level boots to TITLE")
	_check(main.get_node("UI/TitleScreen/PlayButton").text == "PLAY",
		"title PLAY button present")
	_check(main.get_node("UI/TitleScreen/BestLabel").text == "NO RUNS YET",
		"title best line NO RUNS YET on a fresh save")

	main._start_game()
	_check(main.state == 1, "game starts in PLAY")
	_check(main._tutorial_active and main._tutorial_step == 1,
		"tutorial starts on step 1 on first play")
	_check(main.get_node("UI/TutorialBanner/TutorialTitle").text == "MOVE",
		"tutorial step 1 banner says MOVE")
	_check(main._marker.visible, "tutorial marker glows at step 1")
	var meter_fill: ColorRect = main.get_node("UI/PlayBar/MeterBack/MeterFill")
	_check(meter_fill.size.x > 230.0, "meter fill full at run start")

	# Step 1: reach the marker at [6, 13].
	var player := main.get_node("World/Player")
	player.global_position = Vector2(208, 432)
	await process_frame
	await process_frame
	await physics_frame
	_check(main._tutorial_step == 2, "tutorial advances to step 2 at tile x >= 6")
	_check(main.get_node("UI/TutorialBanner/TutorialTitle").text == "JUMP",
		"tutorial step 2 banner says JUMP")

	# Step 2: stand past the 2-tile gap at x = 11..12.
	player.global_position = Vector2(432, 432)
	await physics_frame
	await physics_frame
	await process_frame
	await process_frame
	_check(main._tutorial_step == 3, "tutorial advances to step 3 past the gap")
	_check(main.get_node("UI/TutorialBanner/TutorialTitle").text == "SHIFT",
		"tutorial step 3 banner says SHIFT")
	_check(main.get_node("UI/TutorialBanner/SkipButton").visible,
		"SKIP visible by step 3")

	# Meter drains in the Underworld; HUD fill follows it.
	var world := main.get_node("World/WorldManager")
	world.shift()
	await process_frame
	await process_frame
	_check(world.is_underworld, "shift flips to the Underworld")
	world._process(1.0)
	_check(world.meter < 100.0 and world.meter > 80.0,
		"meter drains 12.5/s in the Underworld (1s step)")
	_check(meter_fill.size.x < 234.0 and meter_fill.size.x > 190.0,
		"HUD meter fill shrinks with the drain")
	_check(main.get_node("UI/PlayBar/WorldLabel").text == "UNDERWORLD",
		"HUD world word follows the shift")

	# Step 3: collect the Underworld shard at [22, 10].
	player.global_position = Vector2(720, 336)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main._shards_collected == 1, "Underworld shard collects in the Underworld")
	_check(main.get_node("UI/PlayBar/ShardLabel").text == "SHARDS  1 / 3",
		"HUD shard counter follows the collect")
	_check(not main._tutorial_active, "tutorial ends after the Underworld shard")
	_check(not main.get_node("UI/TutorialBanner").visible,
		"tutorial banner hides when the tutorial ends")
	_check(bool(SaveManager.new().get_settings().get("tutorial_seen", false)),
		"tutorial_seen persists after finishing the tutorial")

	# Pause + mute through Main.
	main._toggle_pause()
	_check(paused and main.get_node("UI/PauseScreen").visible,
		"pause freezes the tree and shows pause screen")
	main._toggle_pause()
	_check(not paused and not main.get_node("UI/PauseScreen").visible,
		"unpause resumes and hides pause screen")
	main._toggle_mute()
	_check(main.get_node("UI/MuteButton").text == "MUTED", "Main mute flips the HUD button")
	main._toggle_mute()
	_check(main.get_node("UI/MuteButton").text == "MUTE", "Main unmute flips it back")

	# Win through the gate, in the Overworld, via the P3 HUD.
	world.shift()
	await process_frame
	player.global_position = Vector2(912, 432)
	await physics_frame
	await physics_frame
	await physics_frame
	_check(main.state == 2, "touching the gate in the Overworld wins (P3 main)")
	_check(main.get_node("UI/WinScreen").visible, "win screen shows via the HUD")
	_check("TIME" in main.get_node("UI/WinScreen/WinTimeLabel").text,
		"win screen shows the time")
	var best: Dictionary = SaveManager.new().get_best()
	_check(float(best.get("time", 0.0)) > 0.0, "best time saved on win (P3 flow)")

	main.queue_free()
	await process_frame

	# ------------------------------------------- second instance: SKIP path
	if dir != null and dir.file_exists("shiftworlds.save.v1"):
		dir.remove("shiftworlds.save.v1")
	var main2 := packed.instantiate()
	root.add_child(main2)
	await process_frame
	await process_frame
	main2._start_game()
	_check(main2._tutorial_active and main2._tutorial_step == 1,
		"fresh save starts the tutorial again")
	var player2 := main2.get_node("World/Player")
	player2.global_position = Vector2(208, 432)
	await process_frame
	await process_frame
	await physics_frame
	_check(main2._tutorial_step == 2, "second run reaches step 2")
	main2._skip_tutorial()
	_check(not main2._tutorial_active, "SKIP ends the tutorial")
	_check(not main2.get_node("UI/TutorialBanner").visible, "SKIP hides the banner")
	_check(bool(SaveManager.new().get_settings().get("tutorial_seen", false)),
		"SKIP persists tutorial_seen")
	main2._set_state(0)
	main2._start_game()
	_check(not main2._tutorial_active, "second play skips the tutorial entirely")
	main2.queue_free()

	print("P3 SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
