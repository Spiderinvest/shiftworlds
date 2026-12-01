class_name HUD
extends CanvasLayer

## All the chunky UI: top bar, toasts, tutorial banner, title card and win card.
## Nodes are looked up by name, so the same script drives both scenes/hud.tscn
## and the UI instance inside the level scenes.

signal play_pressed
signal pause_pressed
signal mute_pressed
signal replay_pressed
signal next_pressed
signal skip_step_pressed
signal level_selected(index: int)
signal resume_pressed
signal restart_pressed
signal title_pressed

const METER_BAR_WIDTH: float = 234.0
const METER_BAR_HEIGHT: float = 18.0
const PAR_TIME: float = 60.0

const GOLD: Color = Color(1.0, 0.847, 0.302, 1.0)
const VIOLET: Color = Color(0.68, 0.48, 1.0, 1.0)
const VOID_AMBER: Color = Color(1.0, 0.72, 0.0, 1.0)
const PALE: Color = Color(1.0, 0.94, 0.72, 1.0)
# Win-rank badge colors (frame 08 ladder, extended to Platinum):
# Bronze/Silver/Gold as on the kit ladder; Platinum is bright cyan-white.
const RANK_BRONZE: Color = Color(0.85, 0.55, 0.3, 1.0)
const RANK_SILVER: Color = Color(0.85, 0.87, 0.92, 1.0)
const RANK_PLATINUM: Color = Color(0.65, 0.95, 1.0, 1.0)
const DIM_GREY: Color = Color(0.55, 0.54, 0.6, 1.0)

var _play_bar: Control = null
var _world_label: Label = null
var _shard_label: Label = null
var _meter_fill: ColorRect = null
var _timer_label: Label = null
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
var _pause_button: Button = null

var _tutorial_banner: Control = null
var _tutorial_title: Label = null
var _tutorial_hint: Label = null
var _skip_button: Button = null

var _title_screen: Control = null
var _play_button: Button = null
var _best_label: Label = null

var _win_screen: Control = null
var _win_time_label: Label = null
var _win_stats_label: Label = null
var _win_best_label: Label = null
var _win_rank_label: Label = null
var _win_new_best_label: Label = null
var _replay_button: Button = null
var _next_button: Button = null
var _next_note_label: Label = null

var _level_buttons: Array[Button] = []
var _level_info_labels: Array[Label] = []
var _mission_lines: Array[Label] = []
var _levels_data: Array = []
var _selected_level_index: int = 0
var _par_time: float = 60.0

var _shards_total: int = 3
var _toast_tween: Tween = null

# Low-meter warning pulse: set_meter records the latest value + world.
var _meter_value: float = 100.0
var _meter_world: String = "overworld"
var _pulse_time: float = 0.0


func _process(delta: float) -> void:
	if _meter_fill == null:
		return
	# Pulse only while low AND draining (Underworld/Void, meter < 25).
	if _meter_value < 25.0 and (_meter_world == "underworld" or _meter_world == "void"):
		_pulse_time += delta
		var alpha: float = 0.725 + 0.275 * sin(_pulse_time * TAU * 6.0)
		_meter_fill.modulate.a = clampf(alpha, 0.45, 1.0)
	elif _meter_fill.modulate.a != 1.0:
		_meter_fill.modulate.a = 1.0


func _ready() -> void:
	_play_bar = find_child("PlayBar", true, false) as Control
	_world_label = find_child("WorldLabel", true, false) as Label
	_shard_label = find_child("ShardLabel", true, false) as Label
	_meter_fill = find_child("MeterFill", true, false) as ColorRect
	_timer_label = find_child("TimerLabel", true, false) as Label
	_toast_label = find_child("ToastLabel", true, false) as Label
	_pause_label = find_child("PauseLabel", true, false) as Label
	_pause_screen = find_child("PauseScreen", true, false) as Control
	_resume_button = find_child("ResumeButton", true, false) as Button
	_pause_restart_button = find_child("PauseRestartButton", true, false) as Button
	_pause_title_button = find_child("PauseTitleButton", true, false) as Button
	_pause_mute_button = find_child("PauseMuteButton", true, false) as Button
	_death_overlay = find_child("DeathOverlay", true, false) as Control
	_death_label = find_child("DeathLabel", true, false) as Label

	_mute_button = find_child("MuteButton", true, false) as Button
	_pause_button = find_child("PauseButton", true, false) as Button

	_tutorial_banner = find_child("TutorialBanner", true, false) as Control
	_tutorial_title = find_child("TutorialTitle", true, false) as Label
	_tutorial_hint = find_child("TutorialHint", true, false) as Label
	_skip_button = find_child("SkipButton", true, false) as Button

	_title_screen = find_child("TitleScreen", true, false) as Control
	_play_button = find_child("PlayButton", true, false) as Button
	_best_label = find_child("BestLabel", true, false) as Label

	_win_screen = find_child("WinScreen", true, false) as Control
	_win_time_label = find_child("WinTimeLabel", true, false) as Label
	_win_stats_label = find_child("WinStatsLabel", true, false) as Label
	_win_best_label = find_child("WinBestLabel", true, false) as Label
	_win_rank_label = find_child("WinRankLabel", true, false) as Label
	_win_new_best_label = find_child("WinNewBestLabel", true, false) as Label
	_replay_button = find_child("ReplayButton", true, false) as Button
	_next_button = find_child("NextButton", true, false) as Button
	_next_note_label = find_child("NextNoteLabel", true, false) as Label

	_level_buttons.clear()
	_level_info_labels.clear()
	for i in range(1, 16):
		var button: Button = find_child("LevelButton_%d" % i, true, false) as Button
		var info: Label = find_child("LevelInfo_%d" % i, true, false) as Label
		_level_buttons.append(button)
		_level_info_labels.append(info)
		if button != null:
			button.pressed.connect(_emit_level_selected.bind(i))
			button.button_down.connect(_click)

	_mission_lines.clear()
	for i in range(1, 7):
		var mission_line: Label = find_child("MissionLine_%d" % i, true, false) as Label
		_mission_lines.append(mission_line)

	if _play_button != null:
		_play_button.pressed.connect(_emit_play)
		_play_button.button_down.connect(_click)
	if _replay_button != null:
		_replay_button.pressed.connect(_emit_replay)
		_replay_button.button_down.connect(_click)
	if _next_button != null:
		_next_button.pressed.connect(_emit_next)
		_next_button.button_down.connect(_click)
	if _pause_button != null:
		_pause_button.pressed.connect(_emit_pause)
		_pause_button.button_down.connect(_click)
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
		_skip_button.pressed.connect(_emit_skip)
		_skip_button.button_down.connect(_click)

	hide_step()
	if _title_screen != null:
		_title_screen.visible = true
	if _win_screen != null:
		_win_screen.visible = false
	if _pause_label != null:
		_pause_label.visible = false


# ------------------------------------------------------------------- HUD API

func set_meter(value: float, world_name: String) -> void:
	_meter_value = value
	_meter_world = world_name
	var ratio: float = clampf(value / 100.0, 0.0, 1.0)
	var tint: Color = GOLD
	var word: String = "OVERWORLD"
	if world_name == "underworld":
		tint = VIOLET
		word = "UNDERWORLD"
	elif world_name == "void":
		tint = VOID_AMBER
		word = "VOID"

	if _meter_fill != null:
		_meter_fill.size = Vector2(METER_BAR_WIDTH * ratio, METER_BAR_HEIGHT)
		_meter_fill.color = tint
	if _world_label != null:
		_world_label.text = word
		_world_label.add_theme_color_override("font_color", tint)


func set_shards(got: int, total: int) -> void:
	_shards_total = maxi(total, 0)
	if _shard_label != null:
		_shard_label.text = "SHARDS  %d / %d" % [got, _shards_total]


func set_timer(t: float) -> void:
	if _timer_label == null:
		return
	var total: float = maxf(t, 0.0)
	var minutes: int = int(total) / 60
	var seconds: float = total - float(minutes * 60)
	_timer_label.text = "%d:%04.1f" % [minutes, seconds]


func show_toast(text: String) -> void:
	if _toast_label == null:
		return
	_toast_label.text = text
	_toast_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_toast_label.visible = true

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(0.35)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(_hide_toast)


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
			# Badge color follows the rank (frame 08 ladder + Platinum).
			match rank.to_lower():
				"bronze":
					_win_rank_label.add_theme_color_override("font_color", RANK_BRONZE)
				"silver":
					_win_rank_label.add_theme_color_override("font_color", RANK_SILVER)
				"platinum":
					_win_rank_label.add_theme_color_override("font_color", RANK_PLATINUM)
				_:
					_win_rank_label.add_theme_color_override("font_color", GOLD)
	if _win_new_best_label != null:
		_win_new_best_label.visible = new_best_rank
		if new_best_rank:
			_win_new_best_label.text = "NEW BEST RANK!"
	if _next_note_label != null:
		_next_note_label.visible = false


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

	for i in range(15):
		var entry: Dictionary = {}
		if i < levels.size() and typeof(levels[i]) == TYPE_DICTIONARY:
			entry = levels[i] as Dictionary
		_apply_level_row(i, entry)

	_update_best_label_for_selected()


func set_missions(status: Array) -> void:
	for i in range(6):
		if i >= _mission_lines.size():
			return
		var line: Label = _mission_lines[i]
		if line == null:
			continue
		var entry: Dictionary = {}
		if i < status.size() and typeof(status[i]) == TYPE_DICTIONARY:
			entry = status[i] as Dictionary
		var mission_name: String = str(entry.get("name", ""))
		var done: bool = bool(entry.get("done", false))
		if mission_name.is_empty():
			line.text = ""
		else:
			line.text = "%s — %s" % [mission_name, "DONE" if done else "--"]
			# Completed missions read gold (frame 08 mission cards);
			# pending ones stay pale. Copy is unchanged.
			line.add_theme_color_override("font_color", GOLD if done else PALE)


## Back to the in-game HUD (after START, REPLAY or a finished tutorial).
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


func set_paused(paused: bool) -> void:
	if _pause_screen != null:
		_pause_screen.visible = paused
	if _pause_label != null:
		_pause_label.visible = false


func show_death(reason: String) -> void:
	if _death_overlay == null or _death_label == null:
		return
	var text: String = "FELL!"
	if reason == "phase_crash":
		text = "SHIFT CRASH!"
	elif reason == "caught":
		text = "CAUGHT!"
	elif reason == "spikes":
		text = "SPIKED!"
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
	if _mute_button == null:
		return
	_mute_button.text = "MUTED" if muted else "MUTE"
	_mute_button.modulate = Color(0.55, 0.55, 0.6, 1.0) if muted else Color(1.0, 1.0, 1.0, 1.0)
	# The pause panel's MUTE button shows the same state (frame 03).
	if _pause_mute_button != null:
		_pause_mute_button.text = "MUTED" if muted else "MUTE"


func show_next_note(text: String) -> void:
	if _next_note_label == null:
		return
	_next_note_label.text = text
	_next_note_label.visible = true


# --------------------------------------------------------------- tutorial UI

func show_step(title: String, hint: String, allow_skip: bool) -> void:
	if _tutorial_banner != null:
		_tutorial_banner.visible = true
	if _tutorial_title != null:
		_tutorial_title.text = title
	if _tutorial_hint != null:
		_tutorial_hint.text = hint
	if _skip_button != null:
		_skip_button.visible = allow_skip


func hide_step() -> void:
	if _tutorial_banner != null:
		_tutorial_banner.visible = false


# --------------------------------------------------------------- level rows

func _apply_level_row(i: int, entry: Dictionary) -> void:
	if i < 0 or i >= _level_buttons.size():
		return
	var button: Button = _level_buttons[i]
	var info: Label = _level_info_labels[i] if i < _level_info_labels.size() else null
	if button == null:
		return

	var unlocked: bool = bool(entry.get("unlocked", i == 0))
	var name: String = str(entry.get("name", "Level %d" % (i + 1)))
	button.text = name
	button.disabled = not unlocked

	if info == null:
		return
	if not unlocked:
		info.text = "LOCKED"
		info.add_theme_color_override("font_color", DIM_GREY)
		return
	info.add_theme_color_override("font_color", PALE)

	var best_variant: Variant = entry.get("best", null)
	var best: Dictionary = {}
	if typeof(best_variant) == TYPE_DICTIONARY:
		best = best_variant as Dictionary
	var best_time: float = float(best.get("time", 0.0))
	var best_shards: int = int(best.get("shards", 0))
	var rank: String = str(entry.get("rank", ""))
	var rank_text: String = rank.to_upper() if not rank.is_empty() else "-"
	# Compact form ("45.0s 3/3 SILVER"): the full "BEST 45.0s 3 SHARDS
	# SILVER" is 197px in the 144px info label and bled into the next
	# level's label (caught by the v0.6.0 web play check). Worst case
	# ("300.0s 11/11 PLATINUM", 137px at 12px) still fits.
	var shards_total: int = int(entry.get("shards_total", 9))
	if best_time > 0.0:
		info.text = "%s %d/%d %s" % [_fmt(best_time), best_shards, shards_total, rank_text]
	else:
		info.text = "NO RUNS YET"


func set_par_time(t: float) -> void:
	_par_time = t


func _update_best_label_for_selected() -> void:
	if _best_label == null:
		return
	# Show the SELECTED level's best on the title card.
	var entry: Dictionary = {}
	var idx: int = clampi(_selected_level_index, 0, maxi(_levels_data.size() - 1, 0))
	if not _levels_data.is_empty() and typeof(_levels_data[idx]) == TYPE_DICTIONARY:
		entry = _levels_data[idx] as Dictionary
	var best_variant: Variant = entry.get("best", null)
	var best: Dictionary = {}
	if typeof(best_variant) == TYPE_DICTIONARY:
		best = best_variant as Dictionary
	var best_time: float = float(best.get("time", 0.0))
	var best_shards: int = int(best.get("shards", 0))
	if best_time > 0.0:
		# The level's own total (entry carries it since the v0.6.0 row
		# fix); the old maxi(_shards_total, 3) showed "3 / 3" on the title
		# before any level had loaded, because the in-play total was 0.
		_best_label.text = "BEST  %s      %d / %d SHARDS" % [
			_fmt(best_time), best_shards, int(entry.get("shards_total", 9)),
		]
	else:
		_best_label.text = "NO RUNS YET"


# ------------------------------------------------------------------ internal

func _emit_play() -> void:
	play_pressed.emit()


func _emit_pause() -> void:
	pause_pressed.emit()


func _emit_mute() -> void:
	mute_pressed.emit()


func _emit_replay() -> void:
	replay_pressed.emit()


func _emit_next() -> void:
	next_pressed.emit()


func _emit_skip() -> void:
	skip_step_pressed.emit()


func _emit_level_selected(index: int) -> void:
	_selected_level_index = clampi(index - 1, 0, 14)
	_update_best_label_for_selected()
	level_selected.emit(index)


func _click() -> void:
	# The HUD does not own audio; Main connects this through the click sound.
	pass


func _hide_toast() -> void:
	if _toast_label != null:
		_toast_label.visible = false


func _fmt(seconds: float) -> String:
	var total: float = maxf(seconds, 0.0)
	return "%0.1fs" % total
