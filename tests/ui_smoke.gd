extends SceneTree

# SHIFTWORLDS UI smoke: pause screen + death flash wiring.
# Run: godot --headless --script res://tests/ui_smoke.gd
# Prints UI SMOKE: X/Y PASS and quits with 0 on green.

var _pass := 0
var _fail := 0
var _resume_count := 0
var _restart_count := 0
var _title_count := 0
var _mute_count := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS ", label)
	else:
		_fail += 1
		print("FAIL ", label)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var hud_scene: PackedScene = load("res://scenes/hud.tscn")
	_check(hud_scene != null, "hud scene loads")
	if hud_scene == null:
		_finish()
		return
	var hud: HUD = hud_scene.instantiate() as HUD
	root.add_child(hud)
	await process_frame

	var pause_screen: Control = hud.find_child("PauseScreen", true, false) as Control
	var death_overlay: Control = hud.find_child("DeathOverlay", true, false) as Control
	var death_label: Label = hud.find_child("DeathLabel", true, false) as Label
	_check(pause_screen != null, "PauseScreen exists")
	_check(death_overlay != null, "DeathOverlay exists")
	_check(death_label != null, "DeathLabel exists")
	if pause_screen == null or death_overlay == null or death_label == null:
		_finish()
		return

	_check(pause_screen.visible == false, "pause screen hidden at boot")
	_check(death_overlay.visible == false, "death overlay hidden at boot")

	hud.set_paused(true)
	_check(pause_screen.visible == true, "set_paused(true) shows pause screen")
	var old_label: Label = hud.find_child("PauseLabel", true, false) as Label
	_check(old_label == null or old_label.visible == false, "old PAUSED label stays hidden")
	hud.set_paused(false)
	_check(pause_screen.visible == false, "set_paused(false) hides pause screen")

	hud.resume_pressed.connect(func() -> void: _resume_count += 1)
	hud.restart_pressed.connect(func() -> void: _restart_count += 1)
	hud.title_pressed.connect(func() -> void: _title_count += 1)
	hud.mute_pressed.connect(func() -> void: _mute_count += 1)

	var resume_button: Button = hud.find_child("ResumeButton", true, false) as Button
	var restart_button: Button = hud.find_child("PauseRestartButton", true, false) as Button
	var title_button: Button = hud.find_child("PauseTitleButton", true, false) as Button
	var mute_button: Button = hud.find_child("PauseMuteButton", true, false) as Button
	_check(resume_button != null and restart_button != null and title_button != null and mute_button != null, "all pause buttons exist")
	if resume_button != null:
		resume_button.pressed.emit()
	_check(_resume_count == 1, "resume button emits resume_pressed")
	if restart_button != null:
		restart_button.pressed.emit()
	_check(_restart_count == 1, "restart button emits restart_pressed")
	if title_button != null:
		title_button.pressed.emit()
	_check(_title_count == 1, "title button emits title_pressed")
	if mute_button != null:
		mute_button.pressed.emit()
	_check(_mute_count == 1, "pause mute button emits mute_pressed")

	hud.show_death("phase_crash")
	_check(death_overlay.visible == true, "show_death shows overlay")
	_check(death_label.text == "SHIFT CRASH!", "phase_crash reason text")
	hud.show_death("caught")
	_check(death_label.text == "CAUGHT!", "caught reason text")
	hud.show_death("fall")
	_check(death_label.text == "FELL!", "fall reason text")
	hud.show_death("spikes")
	_check(death_label.text == "SPIKED!", "spikes reason text")
	_check(death_overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "death overlay never eats input")
	var death_sub: Label = hud.find_child("DeathSubLabel", true, false) as Label
	_check(death_sub != null and death_sub.text == "Respawning at checkpoint...", "death flash has respawn line (frame 05)")
	if death_sub != null:
		_check(death_sub.mouse_filter == Control.MOUSE_FILTER_IGNORE, "death respawn line never eats input")

	# Overlay must fade itself out (matches DEATH_FREEZE ~0.4s, never blocks).
	await create_timer(0.7).timeout
	_check(death_overlay.visible == false, "death overlay fades out on its own")

	hud.set_paused(true)
	hud.show_play()
	_check(pause_screen.visible == false, "show_play hides pause screen")
	hud.show_death("fall")
	hud.show_title([])
	_check(death_overlay.visible == false, "show_title hides death overlay")

	# --- v0.6.1 Figma-kit conformance (style only, copy unchanged) ---
	# Locked level buttons use the greyed disabled pill, not the normal pill.
	var locked_btn: Button = hud.find_child("LevelButton_2", true, false) as Button
	var locked_info: Label = hud.find_child("LevelInfo_2", true, false) as Label
	_check(locked_btn != null and locked_btn.disabled, "locked level button is disabled")
	if locked_btn != null:
		var normal_sb: StyleBoxFlat = locked_btn.get_theme_stylebox("normal") as StyleBoxFlat
		var disabled_sb: StyleBoxFlat = locked_btn.get_theme_stylebox("disabled") as StyleBoxFlat
		_check(normal_sb != null and disabled_sb != null and disabled_sb.bg_color != normal_sb.bg_color,
			"locked button disabled pill differs from normal pill")
		_check(locked_btn.get_theme_color("font_disabled_color") == Color(0.55, 0.54, 0.6, 1),
			"locked button disabled font is dim grey")
	if locked_info != null:
		_check(locked_info.text == "LOCKED", "locked info label still reads LOCKED")
		_check(locked_info.get_theme_color("font_color") == Color(0.55, 0.54, 0.6, 1),
			"locked info label is dim grey")

	# Mission DONE lines read gold; pending lines stay pale. Copy unchanged.
	hud.set_missions([{"name": "Shadow Collector", "done": true}, {"name": "Clean Run", "done": false}])
	var mission_1: Label = hud.find_child("MissionLine_1", true, false) as Label
	var mission_2: Label = hud.find_child("MissionLine_2", true, false) as Label
	if mission_1 != null:
		_check(mission_1.text == "Shadow Collector — DONE", "done mission copy unchanged")
		_check(mission_1.get_theme_color("font_color") == Color(1.0, 0.847, 0.302, 1),
			"done mission line reads gold")
	if mission_2 != null:
		_check(mission_2.text == "Clean Run — --", "pending mission copy unchanged")
		_check(mission_2.get_theme_color("font_color") == Color(1.0, 0.94, 0.72, 1),
			"pending mission line stays pale")

	# Win rank badge colors: Platinum is bright cyan-white (frame 08 ladder).
	var win_rank: Label = hud.find_child("WinRankLabel", true, false) as Label
	hud.show_win(48.2, 3, 0, {"time": 48.2}, "platinum", 60.0, true)
	if win_rank != null:
		_check(win_rank.text == "RANK: PLATINUM", "platinum rank text")
		_check(win_rank.get_theme_color("font_color") == Color(0.65, 0.95, 1.0, 1.0),
			"platinum rank badge is cyan-white")
	hud.show_win(48.2, 3, 0, {"time": 48.2}, "bronze", 60.0, false)
	if win_rank != null:
		_check(win_rank.text == "RANK: BRONZE", "bronze rank text")
		_check(win_rank.get_theme_color("font_color") == Color(0.85, 0.55, 0.3, 1.0),
			"bronze rank badge is bronze")

	# Pause-panel MUTE mirrors the HUD mute state (frame 03).
	hud.set_muted(true)
	if mute_button != null:
		_check(mute_button.text == "MUTED", "pause mute button shows MUTED")
	hud.set_muted(false)
	if mute_button != null:
		_check(mute_button.text == "MUTE", "pause mute button shows MUTE again")

	# Meter ratio math is untouched by the pulse (234px bar, 18px tall).
	hud.set_meter(50.0, "overworld")
	var meter_fill: ColorRect = hud.find_child("MeterFill", true, false) as ColorRect
	if meter_fill != null:
		_check(is_equal_approx(meter_fill.size.x, 117.0), "set_meter(50) still fills half the 234px bar")
		_check(is_equal_approx(meter_fill.size.y, 18.0), "meter fill still 18px tall")

	# Title art v2 wired behind the scrim (0.6.2): TextureRect with the
	# corrected kit, scrim alpha still 0.95 so the subtitle stays legible.
	var title_art: TextureRect = hud.find_child("TitleArt", true, false) as TextureRect
	_check(title_art != null and title_art.texture != null and title_art.texture.resource_path == "res://art/ui-forgegui/title-screen-kit-v2.png", "title art v2 wired as TextureRect")
	var backdrop: ColorRect = hud.find_child("Backdrop", true, false) as ColorRect
	_check(backdrop != null and is_equal_approx(backdrop.color.a, 0.95), "title scrim still 0.95 alpha")

	_finish()


func _finish() -> void:
	print("UI SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
