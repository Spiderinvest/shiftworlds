# SHIFTWORLDS UI build — FreeBuff prompt (pause screen + death flash)

Paste the section below as TEXT into a NEW FreeBuff chat (Glyph Cluster, NEW chat
every send — old threads are locked to Freebuff 1.5). No file attachments
(attach failed before; paste works). 0 hours/session hour, never buy hours.
Dex verifies the reply on the box (grep/mtime, never trust "saved").

Spec authority: `docs/UI-SPEC-2026-11-12.md` (frames 4 + 5 are the net-new work;
frames 1–3, 6, 7 already exist in code and must not be rebuilt).

---

## PROMPT TEXT (paste from here)

You are building the UI screens for SHIFTWORLDS, a 2D Godot 4.7 platformer
(960x540 canvas, ASCII-only UI text — the web export has no font fallback, so
no arrow glyphs or unicode punctuation in any new UI text). One-button world
flip (Overworld/Underworld). The HUD code already exists; you are adding the
two missing screens only: a real PAUSE panel and a lightweight DEATH flash.
Do NOT rebuild the title, HUD bar, tutorial banner, win screen, or touch
controls. Do NOT wire in any key art. Do NOT change DEATH_FREEZE timing,
meter math, or any gameplay numbers.

Palette (copy exact, from scripts/hud.gd): GOLD Color(1, 0.847, 0.302),
VIOLET Color(0.68, 0.48, 1), VOID_AMBER Color(1, 0.72, 0),
PALE Color(1, 0.94, 0.72). Text labels keep dark outline overrides
(outline_size 6-12) — that is what makes gold readable over gameplay.
Chunky, bright, playful: pill buttons with depth, thick outlines.

### EDIT LIST — scripts/hud.gd

Current state you can rely on (verified on disk):
- Signals: play_pressed, pause_pressed, mute_pressed, replay_pressed,
  next_pressed, skip_step_pressed, level_selected(index: int).
- `set_paused(paused: bool)` only toggles a bare "PAUSED" Label (PauseLabel).
- `_ready()` looks up nodes by name via find_child, connects buttons.
- `show_play()`, `show_title(levels)`, `show_win(...)` switch screens.
- PauseLabel node exists in the scene; keep the node (tests may reference
  the name) but it stays hidden forever after this change.

EDIT 1 — add three signals after `signal level_selected(index: int)`:
```
signal resume_pressed
signal restart_pressed
signal title_pressed
```

EDIT 2 — add member vars with the other node vars (after `_pause_label`):
```
var _pause_screen: Control = null
var _resume_button: Button = null
var _pause_restart_button: Button = null
var _pause_title_button: Button = null
var _pause_mute_button: Button = null
var _death_overlay: Control = null
var _death_label: Label = null
var _death_tween: Tween = null
```

EDIT 3 — in `_ready()`, after the `_pause_label` lookup line, add:
```
	_pause_screen = find_child("PauseScreen", true, false) as Control
	_resume_button = find_child("ResumeButton", true, false) as Button
	_pause_restart_button = find_child("PauseRestartButton", true, false) as Button
	_pause_title_button = find_child("PauseTitleButton", true, false) as Button
	_pause_mute_button = find_child("PauseMuteButton", true, false) as Button
	_death_overlay = find_child("DeathOverlay", true, false) as Control
	_death_label = find_child("DeathLabel", true, false) as Label
```
And after the existing `_mute_button` connect block, add:
```
	if _resume_button != null:
		_resume_button.pressed.connect(_emit_resume)
		_resume_button.button_down.connect(_click)
	if _pause_restart_button != null:
		_pause_restart_button.pressed.connect(_emit_restart)
		_pause_restart_button.button_down.connect(_click)
	if _pause_title_button != null:
		_pause_title_button.pressed.connect(_emit_title)
		_pause_title_button.button_down.connect(_click)
	if _pause_mute_button != null:
		_pause_mute_button.pressed.connect(_emit_mute)
```
(Tab indentation, matching the file. The pause MUTE button reuses the
existing mute_pressed signal — Main already handles mute.)

EDIT 4 — replace the body of `set_paused` with:
```
func set_paused(paused: bool) -> void:
	if _pause_screen != null:
		_pause_screen.visible = paused
	if _pause_label != null:
		_pause_label.visible = false
```
Keep the function name/signature — Main calls it.

EDIT 5 — add these functions (place them right after `set_paused`):
```
func show_death(reason: String) -> void:
	if _death_overlay == null or _death_label == null:
		return
	var text: String = "FELL!"
	if reason == "phase_crash":
		text = "SHIFT CRASH!"
	elif reason == "caught":
		text = "CAUGHT!"
	_death_label.text = text
	_death_overlay.visible = true
	_death_overlay.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _death_tween != null and _death_tween.is_valid():
		_death_tween.kill()
	_death_tween = create_tween()
	_death_tween.tween_interval(0.12)
	_death_tween.tween_property(_death_overlay, "modulate:a", 0.0, 0.28)
	_death_tween.tween_callback(_hide_death)


func _hide_death() -> void:
	if _death_overlay != null:
		_death_overlay.visible = false


func _emit_resume() -> void:
	resume_pressed.emit()


func _emit_restart() -> void:
	restart_pressed.emit()


func _emit_title() -> void:
	title_pressed.emit()
```
The death overlay is a 0.4s flash ONLY. It must never block respawn or
input: mouse_filter stays ignore (set in the scene), and Main's
DEATH_FREEZE timing is untouched. Total overlay life ~0.4s matches it.

EDIT 6 — in `show_play()`, `show_title()`, and `show_win()`, also hide the
pause screen and death overlay. Add these lines to each of the three
functions (in show_play next to the `_pause_label` hide, etc.):
```
	if _pause_screen != null:
		_pause_screen.visible = false
	if _death_overlay != null:
		_death_overlay.visible = false
```

### EDIT LIST — scenes/hud.tscn

Append these two node blocks at the END of the file (after PauseLabel).
Copy exactly (same style as WinScreen/Backdrop above them):

```
[node name="PauseScreen" type="Control" parent="."]
visible = false
offset_right = 960.0
offset_bottom = 540.0

[node name="PauseBackdrop" type="ColorRect" parent="PauseScreen"]
offset_right = 960.0
offset_bottom = 540.0
color = Color(0.05, 0.04, 0.09, 0.78)

[node name="PauseLabel2" type="Label" parent="PauseScreen"]
offset_top = 96.0
offset_right = 960.0
offset_bottom = 164.0
theme_override_colors/font_color = Color(1, 0.82, 0.25, 1)
theme_override_colors/font_outline_color = Color(0.22, 0.1, 0.02, 1)
theme_override_constants/outline_size = 10
theme_override_font_sizes/font_size = 48
text = "PAUSED"
horizontal_alignment = 1
vertical_alignment = 1

[node name="ResumeButton" type="Button" parent="PauseScreen"]
offset_left = 360.0
offset_top = 210.0
offset_right = 600.0
offset_bottom = 268.0
theme_override_styles/normal = SubResource("StyleBoxFlat_play")
theme_override_styles/hover = SubResource("StyleBoxFlat_play_hover")
theme_override_styles/pressed = SubResource("StyleBoxFlat_play_hover")
theme_override_colors/font_color = Color(0.15, 0.08, 0.02, 1)
theme_override_font_sizes/font_size = 26
text = "RESUME"

[node name="PauseRestartButton" type="Button" parent="PauseScreen"]
offset_left = 360.0
offset_top = 286.0
offset_right = 600.0
offset_bottom = 330.0
theme_override_styles/normal = SubResource("StyleBoxFlat_pill")
theme_override_styles/hover = SubResource("StyleBoxFlat_pill_hover")
theme_override_styles/pressed = SubResource("StyleBoxFlat_pill_hover")
theme_override_colors/font_color = Color(1, 0.94, 0.72, 1)
theme_override_font_sizes/font_size = 22
text = "RESTART"

[node name="PauseTitleButton" type="Button" parent="PauseScreen"]
offset_left = 360.0
offset_top = 344.0
offset_right = 600.0
offset_bottom = 388.0
theme_override_styles/normal = SubResource("StyleBoxFlat_pill")
theme_override_styles/hover = SubResource("StyleBoxFlat_pill_hover")
theme_override_styles/pressed = SubResource("StyleBoxFlat_pill_hover")
theme_override_colors/font_color = Color(1, 0.94, 0.72, 1)
theme_override_font_sizes/font_size = 22
text = "TITLE"

[node name="PauseMuteButton" type="Button" parent="PauseScreen"]
offset_left = 360.0
offset_top = 402.0
offset_right = 600.0
offset_bottom = 440.0
theme_override_styles/normal = SubResource("StyleBoxFlat_pill")
theme_override_styles/hover = SubResource("StyleBoxFlat_pill_hover")
theme_override_styles/pressed = SubResource("StyleBoxFlat_pill_hover")
theme_override_colors/font_color = Color(1, 0.94, 0.72, 1)
theme_override_font_sizes/font_size = 22
text = "MUTE"

[node name="DeathOverlay" type="Control" parent="."]
visible = false
offset_right = 960.0
offset_bottom = 540.0
mouse_filter = 2

[node name="DeathBackdrop" type="ColorRect" parent="DeathOverlay"]
offset_right = 960.0
offset_bottom = 540.0
color = Color(0.16, 0.05, 0.2, 0.85)

[node name="DeathLabel" type="Label" parent="DeathOverlay"]
offset_top = 220.0
offset_right = 960.0
offset_bottom = 300.0
mouse_filter = 2
theme_override_colors/font_color = Color(1, 0.35, 0.3, 1)
theme_override_colors/font_outline_color = Color(0.1, 0.02, 0.05, 1)
theme_override_constants/outline_size = 10
theme_override_font_sizes/font_size = 44
text = "FELL!"
horizontal_alignment = 1
vertical_alignment = 1
```

Note: StyleBoxFlat_play and StyleBoxFlat_pill already exist as sub-resources
at the top of hud.tscn — reuse those IDs exactly as written. Do not create
new StyleBox resources. Keep PauseLabel as-is (hidden by code now).

### EDIT LIST — scripts/main.gd

Current state you can rely on: `_ready()` connects HUD signals
(play_pressed, pause_pressed, mute_pressed, replay_pressed, next_pressed,
skip_step_pressed, level_selected). `_toggle_pause()` flips
get_tree().paused (only in State.PLAY) and calls _hud.set_paused.
`_restart()` sets _auto_start=true and reloads the scene.
`_on_death(reason)` increments _deaths, shows a toast, plays sfx, freezes
0.4s (DEATH_FREEZE), respawns at checkpoint. Main is
PROCESS_MODE_ALWAYS so UI keeps working while paused.

EDIT 7 — in `_ready()`, after the level_selected connect line, add:
```
	_hud.resume_pressed.connect(_toggle_pause)
	_hud.restart_pressed.connect(_restart)
	_hud.title_pressed.connect(_go_title)
```

EDIT 8 — add this function right after `_restart()`:
```
func _go_title() -> void:
	get_tree().paused = false
	_auto_start = false
	_audio.play_sfx("click")
	get_tree().reload_current_scene()
```
(A fresh copy boots to the TITLE state — that is the existing boot path.)

EDIT 9 — in `_on_death(reason)`, right after `_deaths += 1`, add:
```
	_hud.show_death(reason)
```
Keep the existing toast, sfx, particles, freeze, and respawn code exactly
as-is. Do not touch DEATH_FREEZE or _death_lock logic.

### NEW FILE — tests/ui_smoke.gd (complete file, write it whole)

```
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
	_check(death_overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "death overlay never eats input")

	# Overlay must fade itself out (matches DEATH_FREEZE ~0.4s, never blocks).
	await create_timer(0.7).timeout
	_check(death_overlay.visible == false, "death overlay fades out on its own")

	hud.set_paused(true)
	hud.show_play()
	_check(pause_screen.visible == false, "show_play hides pause screen")
	hud.show_death("fall")
	hud.show_title([])
	_check(death_overlay.visible == false, "show_title hides death overlay")

	_finish()


func _finish() -> void:
	print("UI SMOKE: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
```

### Version stamp
- VERSION file: 0.3.0 -> 0.3.1
- CHANGELOG.md: add a 0.3.1 entry: "UI: real pause panel (RESUME /
  RESTART / TITLE / MUTE) + 0.4s death flash with reason text. Pause
  label retired. No gameplay changes."

### What NOT to change
- No key art wiring (gated on Detreck's verdict).
- No changes to DEATH_FREEZE, _death_lock, meter math, levels, audio.
- No new fonts, no non-ASCII in new UI text.
- Do not touch scenes/level_*.tscn, world_manager, player_controller.

### Reply format
Return the COMPLETE new/changed files in full (scripts/hud.gd,
scenes/hud.tscn, scripts/main.gd, tests/ui_smoke.gd, VERSION,
CHANGELOG.md) — never diffs. If an anchor line does not match exactly,
say which one and stop instead of guessing.

## PROMPT TEXT ENDS

## Verification battery (Dex runs on the box after the reply lands)

1. Save files, verify by grep/mtime (never trust "saved").
2. `godot --headless --import` first, then `--check-only` on changed scripts.
   Godot binary: `~/workspace/infinite-living-world/toolchain/godot` (4.7.2).
3. Delete `user://shiftworlds.save.v1` before smoke runs (canary pollution).
4. Run `tests/ui_smoke.gd`, then the FULL regression (all smoke suites +
   Q-battery + Q12-Q22 + Q23-Q32). Previous green: 1115/1115 (M3 v0.3.0,
   run twice) + new ui_smoke checks. Re-run, don't trust the old number.
   ONE Godot verification at a time (concurrent runs corrupt user:// save).
5. Web export rebuild + Chromium play check (title -> PLAY -> pause panel
   -> RESUME -> death flash -> respawn), itch DRAFT update only
   (project 5340389, never publish), fresh phone link to Detreck.
6. Phone verdict (audio + touch + feel) is the gate — headless green is
   not done. M2-era fixes, if flagged, jump ahead of everything else.
