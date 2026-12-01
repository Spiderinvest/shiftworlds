# SHIFTWORLDS UI implementation — SEND-READY FreeBuff prompt (pause panel + 0.4s death flash)

## SENDER NOTES — DO NOT PASTE THIS HEADER (paste from "## PROMPT TEXT" below)

- **Send:** paste the PROMPT TEXT section as TEXT into a **NEW** FreeBuff chat, model **Glyph Cluster**, every send a new chat (old threads are locked to Freebuff 1.5). No file attachments (attach failed before; paste works). **0 hours/session hour — never buy hours.**
- **Spec authority:** `docs/UI-SPEC-2026-11-12.md` — frames 4 (Pause) + 5 (Death) are the ONLY net-new work. Figma file (design source): https://www.figma.com/design/73ln6gCNHr02zrwIq9BObG/SHIFTWORLDS-%E2%80%94-UI-Kit — frames 03 Pause + 05 Death geometry is encoded in EDIT 7. The frame-01 TitleArt-slot quirk is Figma-side and NOT part of this prompt.
- **Scope:** pause panel + 0.4s death flash ONLY. Title, HUD bar, tutorial banner, win screen, touch controls already exist in code — do NOT rebuild. No key art wiring. No DEATH_FREEZE / meter / level / audio changes. ASCII-only UI text, no new fonts.
- **What changed vs the draft (`docs/PROMPTS-FREEBUFF-UI.md`):** the draft is DANGEROUS as written — it asks for COMPLETE rewritten existing files (M2-P2 proved blind complete-file returns invent APIs and are not drop-in) and its "verified on disk" anchors predate M3-P1's hud.gd/main.gd changes. This rewrite follows the proven M3 pattern: every OLD block below is copied VERBATIM from disk as of 2026-11-13 (VERSION 0.3.0, after M3-P1), tab-indentation exact; the model returns SURGICAL OLD/NEW edit blocks only. Complete file ONLY for tests/ui_smoke.gd (it is NEW).
- **Anchor verification (done by Dex on the box, 2026-11-13):**
  - VERIFIED UNCHANGED: hud.gd signals list; `_pause_label` var + lookup; `_mute_button` connect block (no `_click` — mute has none); `set_paused` body; `show_play` / `show_title` bodies; main.gd `_ready()` HUD connects; `_restart()` body; `_on_death` (`_deaths += 1` occurs exactly once, line 408); `DEATH_FREEZE = 0.4`; `process_mode = PROCESS_MODE_ALWAYS`; hud.tscn sub-resources `StyleBoxFlat_pill` / `StyleBoxFlat_pill_hover` / `StyleBoxFlat_play` / `StyleBoxFlat_play_hover`; PauseLabel is the LAST node in hud.tscn; no PauseScreen/DeathOverlay/ResumeButton/PauseRestartButton/PauseTitleButton/PauseMuteButton/DeathLabel nodes exist yet (clean namespace); VERSION file is `0.3.0`.
  - VERIFIED CHANGED (draft was wrong — corrected below): (a) draft EDIT 6's anchor "(in show_play next to the `_pause_label` hide, etc.)" does NOT apply to `show_win` — show_win has NO `_pause_label` hide on disk; EDIT 6c now carries show_win's own exact OLD block. (b) Draft palette line omitted the alpha: on disk the constants are 4-component (`Color(1.0, 0.847, 0.302, 1.0)` etc.) — corrected in the prompt. (c) Draft's 4 new pause buttons lacked `focus_mode = 0`; all 10 existing Buttons in hud.tscn set it — added to EDIT 7 (keyboard focus must never land on pause buttons).
  - FIGMA-vs-CODE GAP (flagged, not a blocker — scope kept as the draft): Figma frame 05 also shows "Respawning at checkpoint..." + a DEATHS count + CAUGHT!/FELL! variant chips; this prompt implements reason text only, per UI-SPEC ("a tweened overlay... reason typography"). If Detreck wants the extra labels, that is a follow-up edit, not this send.

## PROMPT TEXT (paste from here)

You are building the UI screens for SHIFTWORLDS, a 2D Godot 4.7 platformer
(960x540 canvas, ASCII-only UI text — the web export has no font fallback, so
no arrow glyphs or unicode punctuation in any new UI text). One-button world
flip (Overworld/Underworld). The HUD code already exists; you are adding the
two missing screens only: a real PAUSE panel and a lightweight DEATH flash.
Do NOT rebuild the title, HUD bar, tutorial banner, win screen, or touch
controls. Do NOT wire in any key art. Do NOT change DEATH_FREEZE timing,
meter math, or any gameplay numbers.

Design source: Figma "SHIFTWORLDS — UI Kit",
https://www.figma.com/design/73ln6gCNHr02zrwIq9BObG/SHIFTWORLDS-%E2%80%94-UI-Kit
— frames 03 Pause + 05 Death. Their geometry is encoded exactly in EDIT 7
below; do not redesign it.

Palette (copy exact, from scripts/hud.gd on disk — 4-component Colors):
GOLD Color(1.0, 0.847, 0.302, 1.0), VIOLET Color(0.68, 0.48, 1.0, 1.0),
VOID_AMBER Color(1.0, 0.72, 0.0, 1.0), PALE Color(1.0, 0.94, 0.72, 1.0).
Text labels keep dark outline overrides (outline_size 6-12) — that is what
makes gold readable over gameplay. Chunky, bright, playful: pill buttons
with depth, thick outlines.

### HOW TO REPLY — READ THIS FIRST, IT OVERRIDES ANY OTHER FORMAT

Return SURGICAL EDITS ONLY, in this exact format, one block per edit, in
order. Do NOT return complete rewritten copies of scripts/hud.gd,
scenes/hud.tscn, scripts/main.gd, VERSION, or CHANGELOG.md — the verifier
applies your edits mechanically to the files on disk, and a complete-file
return will be rejected outright. The ONLY complete file you return is
tests/ui_smoke.gd (it is NEW).

```
EDIT N — <file> — <what it does>
OLD:
<exact current text, copied from below, TAB-indented exactly as shown>
NEW:
<replacement text, TAB-indented exactly like the file>
```

Every OLD block below is copied VERBATIM from the files on disk as of
2026-11-13 (VERSION 0.3.0, after M3). Tabs are significant: GDScript uses
TAB indentation, and .tscn uses no indentation on node lines. If ANY OLD
block does not match the file EXACTLY — including tabs, blank lines, and
trailing spaces — say which EDIT number and which line, and STOP. Do not
guess a replacement. Do not "fix" anything outside the listed edits.

### ANCHORS — verified on disk 2026-11-13 (VERSION 0.3.0, after M3)

Confirm each of these before editing; they are the ground truth your OLD
blocks must match. If one does not match, STOP and report it.

- hud.gd signals, in order: play_pressed, pause_pressed, mute_pressed,
  replay_pressed, next_pressed, skip_step_pressed, level_selected(index: int).
- hud.gd member vars include `var _toast_label: Label = null` then
  `var _pause_label: Label = null`, blank line, then
  `var _mute_button: Button = null`.
- hud.gd _ready(): `_pause_label = find_child("PauseLabel", true, false) as Label`
  is followed by a blank line, then the _mute_button lookup. The
  _mute_button connect block is exactly:
  `if _mute_button != null:` / `_mute_button.pressed.connect(_emit_mute)`
  (mute has NO button_down connect — unlike the other buttons).
- hud.gd set_paused body is exactly:
  `if _pause_label != null:` / `_pause_label.visible = paused`.
- hud.gd show_win does NOT hide _pause_label anywhere — its visibility
  block ends at `_win_screen.visible = true`.
- main.gd _ready() connects HUD signals in this order: play_pressed,
  pause_pressed, mute_pressed, replay_pressed, next_pressed,
  skip_step_pressed, level_selected — the level_selected line is followed
  by a blank line, then `for child in _shards_root.get_children():`.
- main.gd `_restart()` body is exactly: comment line, `get_tree().paused
  = false`, `_auto_start = true`, `_audio.play_sfx("click")`,
  `get_tree().reload_current_scene()`, followed by a blank line and
  `func _on_win() -> void:`.
- main.gd `_on_death` contains `_deaths += 1` exactly ONCE, on the line
  after `_death_lock = true`, followed by `_hud.show_toast(_toast_for(reason))`.
- main.gd `const DEATH_FREEZE: float = 0.4` and Main is
  `process_mode = Node.PROCESS_MODE_ALWAYS` (UI keeps working while paused).
- hud.tscn header is `[gd_scene load_steps=6 format=3]` — do NOT change
  it: no new sub-resources are added, so the count stays 6. The four
  sub-resources StyleBoxFlat_pill, StyleBoxFlat_pill_hover,
  StyleBoxFlat_play, StyleBoxFlat_play_hover already exist — reuse those
  IDs exactly, do not create new StyleBox resources.
- hud.tscn PauseLabel is the LAST node in the file. No PauseScreen,
  DeathOverlay, ResumeButton, PauseRestartButton, PauseTitleButton,
  PauseMuteButton, or DeathLabel node exists yet.

### EDIT LIST — scripts/hud.gd

EDIT 1 — scripts/hud.gd — add three signals after level_selected:
OLD:
signal level_selected(index: int)

const METER_BAR_WIDTH: float = 234.0
NEW:
signal level_selected(index: int)
signal resume_pressed
signal restart_pressed
signal title_pressed

const METER_BAR_WIDTH: float = 234.0

EDIT 2 — scripts/hud.gd — add member vars after _pause_label:
OLD:
var _toast_label: Label = null
var _pause_label: Label = null

var _mute_button: Button = null
NEW:
var _toast_label: Label = null
var _pause_label: Label = null
var _pause_screen: Control = null
var _resume_button: Button = null
var _pause_restart_button: Button = null
var _pause_title_button: Button = null
var _pause_mute_button: Button = null
var _death_overlay: Control = null
var _death_label: Label = null
var _death_tween: Tween = null

var _mute_button: Button = null

EDIT 3a — scripts/hud.gd — look up the new nodes in _ready(), after the
_pause_label lookup line:
OLD:
	_pause_label = find_child("PauseLabel", true, false) as Label

	_mute_button = find_child("MuteButton", true, false) as Button
NEW:
	_pause_label = find_child("PauseLabel", true, false) as Label
	_pause_screen = find_child("PauseScreen", true, false) as Control
	_resume_button = find_child("ResumeButton", true, false) as Button
	_pause_restart_button = find_child("PauseRestartButton", true, false) as Button
	_pause_title_button = find_child("PauseTitleButton", true, false) as Button
	_pause_mute_button = find_child("PauseMuteButton", true, false) as Button
	_death_overlay = find_child("DeathOverlay", true, false) as Control
	_death_label = find_child("DeathLabel", true, false) as Label

	_mute_button = find_child("MuteButton", true, false) as Button

EDIT 3b — scripts/hud.gd — connect the new buttons in _ready(), after the
existing _mute_button connect block (the pause MUTE button reuses the
existing mute_pressed signal — Main already handles mute):
OLD:
	if _mute_button != null:
		_mute_button.pressed.connect(_emit_mute)
	if _skip_button != null:
NEW:
	if _mute_button != null:
		_mute_button.pressed.connect(_emit_mute)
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
	if _skip_button != null:

EDIT 4 — scripts/hud.gd — replace the body of set_paused (whole function;
keep the name/signature — Main calls it):
OLD:
func set_paused(paused: bool) -> void:
	if _pause_label != null:
		_pause_label.visible = paused
NEW:
func set_paused(paused: bool) -> void:
	if _pause_screen != null:
		_pause_screen.visible = paused
	if _pause_label != null:
		_pause_label.visible = false

EDIT 5 — scripts/hud.gd — add show_death + _hide_death + the three emit
helpers, right after set_paused (insert before set_muted):
OLD:
func set_muted(muted: bool) -> void:
NEW:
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


func set_muted(muted: bool) -> void:

The death overlay is a 0.4s flash ONLY (0.12s hold + 0.28s fade = 0.40s,
matching DEATH_FREEZE). It must never block respawn or input:
mouse_filter stays ignore (set in the scene), and Main's DEATH_FREEZE
timing is untouched. The tween pattern mirrors the existing show_toast
_toast_tween code in this same file.

EDIT 6a — scripts/hud.gd — show_play() also hides the pause screen and
death overlay (whole function):
OLD:
func show_play() -> void:
	if _title_screen != null:
		_title_screen.visible = false
	if _win_screen != null:
		_win_screen.visible = false
	if _play_bar != null:
		_play_bar.visible = true
	if _pause_label != null:
		_pause_label.visible = false
	hide_step()
NEW:
func show_play() -> void:
	if _title_screen != null:
		_title_screen.visible = false
	if _win_screen != null:
		_win_screen.visible = false
	if _play_bar != null:
		_play_bar.visible = true
	if _pause_label != null:
		_pause_label.visible = false
	if _pause_screen != null:
		_pause_screen.visible = false
	if _death_overlay != null:
		_death_overlay.visible = false
	hide_step()

EDIT 6b — scripts/hud.gd — show_title() also hides the pause screen and
death overlay (whole function):
OLD:
func show_title(levels: Array) -> void:
	hide_step()
	_levels_data = levels.duplicate(true)
	if _play_bar != null:
		_play_bar.visible = false
	if _win_screen != null:
		_win_screen.visible = false
	if _title_screen != null:
		_title_screen.visible = true
	if _pause_label != null:
		_pause_label.visible = false

	for i in range(4):
		var entry: Dictionary = {}
		if i < levels.size() and typeof(levels[i]) == TYPE_DICTIONARY:
			entry = levels[i] as Dictionary
		_apply_level_row(i, entry)

	_update_best_label_for_selected()
NEW:
func show_title(levels: Array) -> void:
	hide_step()
	_levels_data = levels.duplicate(true)
	if _play_bar != null:
		_play_bar.visible = false
	if _win_screen != null:
		_win_screen.visible = false
	if _title_screen != null:
		_title_screen.visible = true
	if _pause_label != null:
		_pause_label.visible = false
	if _pause_screen != null:
		_pause_screen.visible = false
	if _death_overlay != null:
		_death_overlay.visible = false

	for i in range(4):
		var entry: Dictionary = {}
		if i < levels.size() and typeof(levels[i]) == TYPE_DICTIONARY:
			entry = levels[i] as Dictionary
		_apply_level_row(i, entry)

	_update_best_label_for_selected()

EDIT 6c — scripts/hud.gd — show_win() also hides the pause screen and
death overlay (whole function; note this function has NO _pause_label hide
on disk — do not invent one, insert the hides after _win_screen.visible =
true):
OLD:
func show_win(time: float, shards: int, deaths: int, best: Dictionary, rank: String = "", par: float = 60.0, new_best_rank: bool = false) -> void:
	hide_step()
	if _play_bar != null:
		_play_bar.visible = false
	if _title_screen != null:
		_title_screen.visible = false
	if _win_screen != null:
		_win_screen.visible = true

	if _win_time_label != null:
		_win_time_label.text = "TIME  %s   (PAR  %s)" % [_fmt(time), _fmt(par)]
	if _win_stats_label != null:
		_win_stats_label.text = "SHARDS  %d / %d          DEATHS  %d" % [
			shards, _shards_total, deaths,
		]
	if _win_best_label != null:
		var best_time: float = float(best.get("time", 0.0))
		_win_best_label.text = "BEST  %s" % (_fmt(best_time) if best_time > 0.0 else "--")
	if _win_rank_label != null:
		if rank.is_empty():
			_win_rank_label.visible = false
		else:
			_win_rank_label.text = "RANK: %s" % rank.to_upper()
			_win_rank_label.visible = true
	if _win_new_best_label != null:
		_win_new_best_label.visible = new_best_rank
		if new_best_rank:
			_win_new_best_label.text = "NEW BEST RANK!"
	if _next_note_label != null:
		_next_note_label.visible = false
NEW:
func show_win(time: float, shards: int, deaths: int, best: Dictionary, rank: String = "", par: float = 60.0, new_best_rank: bool = false) -> void:
	hide_step()
	if _play_bar != null:
		_play_bar.visible = false
	if _title_screen != null:
		_title_screen.visible = false
	if _win_screen != null:
		_win_screen.visible = true
	if _pause_screen != null:
		_pause_screen.visible = false
	if _death_overlay != null:
		_death_overlay.visible = false

	if _win_time_label != null:
		_win_time_label.text = "TIME  %s   (PAR  %s)" % [_fmt(time), _fmt(par)]
	if _win_stats_label != null:
		_win_stats_label.text = "SHARDS  %d / %d          DEATHS  %d" % [
			shards, _shards_total, deaths,
		]
	if _win_best_label != null:
		var best_time: float = float(best.get("time", 0.0))
		_win_best_label.text = "BEST  %s" % (_fmt(best_time) if best_time > 0.0 else "--")
	if _win_rank_label != null:
		if rank.is_empty():
			_win_rank_label.visible = false
		else:
			_win_rank_label.text = "RANK: %s" % rank.to_upper()
			_win_rank_label.visible = true
	if _win_new_best_label != null:
		_win_new_best_label.visible = new_best_rank
		if new_best_rank:
			_win_new_best_label.text = "NEW BEST RANK!"
	if _next_note_label != null:
		_next_note_label.visible = false

### EDIT LIST — scenes/hud.tscn

EDIT 7 — scenes/hud.tscn — append the PauseScreen + DeathOverlay node
blocks at the END of the file, after the PauseLabel block (PauseLabel is
the last node on disk). Geometry is Figma frames 03 + 05, exact:
PauseBackdrop #0D0A17 @0.78; PAUSED 48 at y96-164; RESUME 240x58 at
(360,210); RESTART 240x44 at (360,286); TITLE 240x44 at (360,344); MUTE
240x38 at (360,402). DeathBackdrop #290D33 @0.85; reason label 44 at
y220-300, red #FF5959. Reuse the four existing StyleBoxFlat sub-resources
by their exact IDs — do NOT create new StyleBox resources and do NOT
change the `[gd_scene load_steps=6 format=3]` header. All four new buttons
set `focus_mode = 0`, matching every other Button in this file (keyboard
focus must never land on pause buttons). PauseScreen has NO mouse_filter
set (default STOP — it is a modal panel that blocks clicks to the game
behind it). DeathOverlay and DeathLabel set mouse_filter = 2 (IGNORE —
the flash must never eat input).

OLD (the exact last block of the file — append after it, do not replace it):
[node name="PauseLabel" type="Label" parent="."]
visible = false
offset_top = 236.0
offset_right = 960.0
offset_bottom = 300.0
mouse_filter = 2
theme_override_colors/font_color = Color(1, 0.85, 0.3, 1)
theme_override_colors/font_outline_color = Color(0.1, 0.05, 0.0, 1)
theme_override_constants/outline_size = 10
theme_override_font_sizes/font_size = 48
text = "PAUSED"
horizontal_alignment = 1
vertical_alignment = 1
NEW (the same PauseLabel block, unchanged, followed by the new blocks):
[node name="PauseLabel" type="Label" parent="."]
visible = false
offset_top = 236.0
offset_right = 960.0
offset_bottom = 300.0
mouse_filter = 2
theme_override_colors/font_color = Color(1, 0.85, 0.3, 1)
theme_override_colors/font_outline_color = Color(0.1, 0.05, 0.0, 1)
theme_override_constants/outline_size = 10
theme_override_font_sizes/font_size = 48
text = "PAUSED"
horizontal_alignment = 1
vertical_alignment = 1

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
focus_mode = 0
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
focus_mode = 0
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
focus_mode = 0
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
focus_mode = 0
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

Keep the old PauseLabel node as-is (hidden by code now; tests may
reference the name). PauseScreen is a sibling of PlayBar/TitleScreen/
WinScreen under HUD, NOT nested inside any of them.

### EDIT LIST — scripts/main.gd

Current state you can rely on (verified on disk): `_ready()` connects HUD
signals (play_pressed, pause_pressed, mute_pressed, replay_pressed,
next_pressed, skip_step_pressed, level_selected). `_toggle_pause()` flips
get_tree().paused (only in State.PLAY) and calls _hud.set_paused.
`_restart()` sets _auto_start=true and reloads the scene. `_on_death(reason)`
increments _deaths, shows a toast, plays sfx, freezes 0.4s (DEATH_FREEZE),
respawns at checkpoint. Main is PROCESS_MODE_ALWAYS so UI keeps working
while paused.

EDIT 8 — scripts/main.gd — connect the three new pause signals in
_ready(), after the level_selected connect line:
OLD:
	_hud.level_selected.connect(_on_level_selected)

	for child in _shards_root.get_children():
NEW:
	_hud.level_selected.connect(_on_level_selected)
	_hud.resume_pressed.connect(_toggle_pause)
	_hud.restart_pressed.connect(_restart)
	_hud.title_pressed.connect(_go_title)

	for child in _shards_root.get_children():

RESUME reuses _toggle_pause (it toggles: paused -> unpaused). No new
pause state is introduced anywhere.

EDIT 9 — scripts/main.gd — add _go_title right after _restart() (whole
_restart function as the OLD anchor):
OLD:
func _restart() -> void:
	# A full reload is the cleanest reset: fresh shards, chasers, timer and HUD.
	get_tree().paused = false
	_auto_start = true
	_audio.play_sfx("click")
	get_tree().reload_current_scene()


func _on_win() -> void:
NEW:
func _restart() -> void:
	# A full reload is the cleanest reset: fresh shards, chasers, timer and HUD.
	get_tree().paused = false
	_auto_start = true
	_audio.play_sfx("click")
	get_tree().reload_current_scene()


func _go_title() -> void:
	get_tree().paused = false
	_auto_start = false
	_audio.play_sfx("click")
	get_tree().reload_current_scene()


func _on_win() -> void:

(A fresh copy boots to the TITLE state with _auto_start=false — that is
the existing boot path. get_tree().paused = false comes FIRST because
the button fires while the tree is paused.)

EDIT 10 — scripts/main.gd — in _on_death(reason), show the death flash
right after _deaths += 1 (whole function as the OLD anchor):
OLD:
func _on_death(reason: String) -> void:
	if state != State.PLAY or _death_lock:
		return
	_death_lock = true
	_deaths += 1
	_hud.show_toast(_toast_for(reason))
	_audio.play_sfx("crash" if reason != "caught" else "hiss")
	if _particles != null:
		_particles.burst(_player.position, Color(1.0, 0.25, 0.35), 18, 160.0, 0.55, 260.0)

	_player.set_physics_process(false)
	_world.set_process(false)

	# 0.4s of freeze, then the hero is simply back at the checkpoint.
	await get_tree().create_timer(DEATH_FREEZE).timeout
	if not is_inside_tree() or state != State.PLAY:
		_death_lock = false
		return

	# BUILD-BOX FIX (Q12-Q22 battery, 2026-11-11): reset_level() wipes the
	# checkpoint back to spawn, so a death after the mid checkpoint
	# respawned at spawn instead of the checkpoint (Q17). Death keeps the
	# checkpoint; only a fresh run resets it.
	_world.reset_after_death()
	_player.respawn(_world.get_checkpoint_position())
	_world.set_process(true)
	_death_lock = false
NEW:
func _on_death(reason: String) -> void:
	if state != State.PLAY or _death_lock:
		return
	_death_lock = true
	_deaths += 1
	_hud.show_death(reason)
	_hud.show_toast(_toast_for(reason))
	_audio.play_sfx("crash" if reason != "caught" else "hiss")
	if _particles != null:
		_particles.burst(_player.position, Color(1.0, 0.25, 0.35), 18, 160.0, 0.55, 260.0)

	_player.set_physics_process(false)
	_world.set_process(false)

	# 0.4s of freeze, then the hero is simply back at the checkpoint.
	await get_tree().create_timer(DEATH_FREEZE).timeout
	if not is_inside_tree() or state != State.PLAY:
		_death_lock = false
		return

	# BUILD-BOX FIX (Q12-Q22 battery, 2026-11-11): reset_level() wipes the
	# checkpoint back to spawn, so a death after the mid checkpoint
	# respawned at spawn instead of the checkpoint (Q17). Death keeps the
	# checkpoint; only a fresh run resets it.
	_world.reset_after_death()
	_player.respawn(_world.get_checkpoint_position())
	_world.set_process(true)
	_death_lock = false

Keep the existing toast, sfx, particles, freeze, and respawn code exactly
as-is. Do not touch DEATH_FREEZE or _death_lock logic.

### NEW FILE — tests/ui_smoke.gd (complete file — the ONLY complete file
in your reply; write it whole)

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

### Version stamp (surgical edits, same OLD/NEW format)

EDIT 11 — VERSION — file content is exactly `0.3.0` + newline:
OLD:
0.3.0
NEW:
0.3.1

EDIT 12 — CHANGELOG.md — insert the 0.3.1 entry at the top, above 0.3.0
(the file currently starts `# SHIFTWORLDS — Changelog`, blank line,
`## 0.3.0 — 2026-11-12`):
OLD:
# SHIFTWORLDS — Changelog

## 0.3.0 — 2026-11-12
NEW:
# SHIFTWORLDS — Changelog

## 0.3.1 — 2026-11-13
- UI: real pause panel (RESUME / RESTART / TITLE / MUTE) + 0.4s death flash with reason text. Pause label retired. No gameplay changes.

## 0.3.0 — 2026-11-12

### What NOT to change
- No key art wiring (gated on Detreck's verdict — the Figma title frame
  holds a dashed placeholder slot only).
- No changes to DEATH_FREEZE, _death_lock, meter math, levels, audio.
- No new fonts, no non-ASCII in new UI text.
- Do not touch scenes/level_*.tscn, world_manager, player_controller.
- Do not rebuild title, HUD bar, tutorial banner, win screen, or touch
  controls — they already exist and are out of scope.
- Do not change the hud.tscn `[gd_scene load_steps=6 format=3]` header
  or any existing node. Do not create new StyleBox sub-resources.

### Reply format (restated — this is binding)
Surgical OLD/NEW blocks for EDITs 1–12, in order, then the ONE complete
new file tests/ui_smoke.gd. Nothing else. No complete rewritten copies of
hud.gd, hud.tscn, main.gd, VERSION, or CHANGELOG.md. If any OLD block
does not match exactly, say which EDIT number and which line, and STOP
instead of guessing.

## PROMPT TEXT ENDS

## Verification battery (Dex runs on the box after the reply lands — DO NOT PASTE)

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
