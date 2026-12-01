class_name Main
extends Node2D

## SHIFTWORLDS flow: TITLE -> PLAY -> WIN, plus pause, mute, deaths, scoring and
## the three-step first-run tutorial. Drives the HUD, audio and touch layers.

enum State { TITLE, PLAY, WIN }

const DEATH_FREEZE: float = 0.4

# Lantern cosmetics (Day 3): rank order mirrors SaveManager._RANK_ORDER;
# lantern order gold < violet < ember < ghost.
const _LANTERN_RANK_ORDER: Dictionary = {"": 0, "bronze": 1, "silver": 2, "gold": 3, "platinum": 4}
const _LANTERN_ORDER: Dictionary = {"gold": 0, "violet": 1, "ember": 2, "ghost": 3}
const _LANTERN_COLORS: Dictionary = {
	"gold": Color(1.00, 0.80, 0.25),
	"violet": Color(0.62, 0.42, 0.95),
	"ember": Color(1.00, 0.55, 0.15),
	"ghost": Color(0.92, 0.94, 1.00),
}

const TUTORIAL_MARKERS: Array = [
	Vector2(208.0, 432.0),   # [6, 13]  "reach the glowing marker"
	Vector2(432.0, 432.0),   # [13, 13] just past the 2-tile gap
	Vector2(720.0, 336.0),   # [22, 10] the Underworld shard
]
const TUTORIAL_VERBS: Array = ["MOVE", "JUMP", "SHIFT"]
const TUTORIAL_HINTS: Array = [
	"Reach the glowing marker.",
	"Clear the gap in the floor.",
	"Shift, then grab the ghosted shard.",
]

## Set right before the level reloads so the fresh copy skips the title card.
static var _auto_start: bool = false
## 1-based: 1..15.
static var selected_level: int = 1

var state: int = State.TITLE

var _elapsed: float = 0.0
var _deaths: int = 0
var _phase_crashes: int = 0
var _shards_collected: int = 0
var _shards_total: int = 0
var _par_time: float = 60.0
var _death_lock: bool = false
var _muted: bool = false

var _tutorial_active: bool = false
var _tutorial_step: int = 0
var _marker: Sprite2D = null
var _marker_time: float = 0.0
var _particles: Particles = null
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_strength: float = 0.0
var _lantern_name: String = "gold"
var _lantern_color: Color = Color(1.00, 0.80, 0.25)
var _trail_timer: float = 0.0

var _save: SaveManager = SaveManager.new()
var _missions: Missions = null
var _shards: Array[Shard] = []
var _spikes: Array[RiftSpike] = []
var _chasers: Array[Chaser] = []
var _platforms: Array[MovingPlatform] = []
var _gates: Array[TimedGate] = []

@onready var _hud: HUD = $UI
@onready var _audio: AudioManager = $Audio
@onready var _touch: TouchControls = $TouchControls
@onready var _world: WorldManager = $World/WorldManager
@onready var _world_root: Node2D = $World
@onready var _player: PlayerController = $World/Player
@onready var _rift_gate: RiftGate = $World/Gate
@onready var _shards_root: Node2D = $World/Shards


func _ready() -> void:
	# Main keeps ticking so pause, mute and UI keep working while paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

	_missions = Missions.new(_save)

	_player.died.connect(_on_death)
	_player.jumped.connect(_on_player_jumped)
	_world.world_changed.connect(_on_world_changed)
	_world.meter_changed.connect(_on_meter_changed)
	_world.phase_crash.connect(_on_phase_crash)
	_world.forced_shift.connect(_on_forced_shift)
	_world.checkpoint_reached.connect(_on_checkpoint_reached)
	_rift_gate.entered.connect(_on_gate_entered)

	_hud.play_pressed.connect(_start_game)
	_hud.pause_pressed.connect(_toggle_pause)
	_hud.mute_pressed.connect(_toggle_mute)
	_hud.replay_pressed.connect(_restart)
	_hud.next_pressed.connect(_on_next_pressed)
	_hud.skip_step_pressed.connect(_skip_tutorial)
	_hud.level_selected.connect(_on_level_selected)
	_hud.resume_pressed.connect(_toggle_pause)
	_hud.restart_pressed.connect(_restart)
	_hud.title_pressed.connect(_go_title)

	_shards_total = 0
	for child in _shards_root.get_children():
		var shard: Shard = child as Shard
		if shard == null:
			continue
		if shard.lantern:
			# Lantern shards refill the meter; they never count toward the total.
			shard.collected.connect(_on_lantern_collected)
		else:
			shard.collected.connect(_on_shard_collected)
			_shards_total += 1
		_shards.append(shard)
	_hud.set_shards(0, _shards_total)

	_spikes.clear()
	var spikes_root: Node = get_node_or_null("World/Spikes")
	if spikes_root != null:
		for child in spikes_root.get_children():
			var spike: RiftSpike = child as RiftSpike
			if spike == null:
				continue
			spike.hit.connect(_on_spike_hit)
			_spikes.append(spike)

	_setup_chasers()
	_setup_platforms_and_gates()

	_muted = _audio.is_muted()
	_hud.set_muted(_muted)
	_audio.set_world("overworld")

	_par_time = _world.get_par()
	_hud.set_par_time(_par_time)

	_marker = _make_marker()
	_world_root.add_child(_marker)
	_marker.visible = false
	_particles = Particles.new()
	_particles.z_index = 10
	_world_root.add_child(_particles)

	_on_world_changed(_world.get_active_world_name())
	_on_meter_changed(_world.meter)
	_hud.set_timer(0.0)

	_apply_saved_lantern()

	var autostart: bool = _auto_start
	_auto_start = false
	_set_state(State.TITLE)
	if autostart:
		_start_game()


func _process(delta: float) -> void:
	if state != State.PLAY or get_tree().paused:
		return

	if _shake_time > 0.0:
		_shake_time -= delta
		if _shake_time <= 0.0:
			_shake_time = 0.0
			_shake_strength = 0.0
			_shake_duration = 0.0
			_world_root.position = Vector2.ZERO
		else:
			var k: float = clampf(_shake_time / _shake_duration, 0.0, 1.0)
			_world_root.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_strength * k

	if not _death_lock:
		_elapsed += delta
		_hud.set_timer(_elapsed)

	if _death_lock:
		return

	# Lantern trail: PLAY only, player alive and moving, every 0.12s.
	# Cosmetic only — never affects gameplay.
	if _player != null and _player.alive and absf(_player.velocity.x) > 1.0:
		_trail_timer += delta
		if _trail_timer >= 0.12:
			_trail_timer = 0.0
			if _particles != null:
				_particles.burst(_player.position, _lantern_color, 2, 10.0, 0.30, 0.0)
	else:
		_trail_timer = 0.0

	# Polling instead of an InputEvent keeps touch (Input.action_press) and the
	# keyboard on exactly the same code path.
	if Input.is_action_just_pressed("shift"):
		_world.shift()

	if _tutorial_active:
		_update_tutorial()
		_update_marker(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		_toggle_mute()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause"):
		if state == State.PLAY:
			_toggle_pause()
		get_viewport().set_input_as_handled()
		return

	if state == State.TITLE:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("shift"):
			_start_game()
			get_viewport().set_input_as_handled()
	elif state == State.WIN:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("shift"):
			# BUILD-BOX FIX (M3-P2): _restart() reloads the scene and frees
			# this Main; set the input handled FIRST, while the viewport
			# is still valid. (A WIN-state SHIFT press used to hit
			# get_viewport() on the freed Main -> script error.)
			get_viewport().set_input_as_handled()
			_restart()


# ------------------------------------------------------------- setup helpers

func _setup_chasers() -> void:
	_chasers.clear()
	var container: Node = get_node_or_null("World/Chasers")
	if container != null:
		for child in container.get_children():
			var chaser: Chaser = child as Chaser
			if chaser != null:
				_chasers.append(chaser)
	else:
		var single: Node = get_node_or_null("World/Chaser")
		var single_chaser: Chaser = single as Chaser
		if single_chaser != null:
			_chasers.append(single_chaser)

	for chaser in _chasers:
		chaser.caught.connect(_on_chaser_caught)
		chaser.cross_telegraph.connect(_on_cross_telegraph)


func _setup_platforms_and_gates() -> void:
	_platforms.clear()
	_gates.clear()

	var platform_container: Node = get_node_or_null("World/Platforms")
	if platform_container != null:
		for child in platform_container.get_children():
			var platform: MovingPlatform = child as MovingPlatform
			if platform != null:
				_platforms.append(platform)

	var gate_container: Node = get_node_or_null("World/Gates")
	if gate_container != null:
		for child in gate_container.get_children():
			var gate: TimedGate = child as TimedGate
			if gate != null:
				_gates.append(gate)
				gate.tick.connect(_on_gate_tick)


# ------------------------------------------------------------------- states

func _start_shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = duration
	_shake_time = duration


func _set_state(new_state: int) -> void:
	state = new_state
	_world_root.position = Vector2.ZERO
	var playing: bool = state == State.PLAY

	_player.set_physics_process(playing)
	_world.set_process(playing)
	get_tree().paused = false
	_hud.set_paused(false)

	if state == State.TITLE:
		_hud.show_title(_build_level_select())
		if _missions != null:
			_hud.set_missions(_missions.get_status())
	elif state == State.PLAY:
		_hud.show_play()
	# WIN is drawn by _on_win() once the numbers are known.


func _start_game() -> void:
	if state == State.PLAY:
		return

	_audio.play_sfx("click")
	_elapsed = 0.0
	_deaths = 0
	_phase_crashes = 0
	_shards_collected = 0
	_death_lock = false
	_tutorial_active = false
	_tutorial_step = 0

	_hud.set_shards(0, _shards_total)
	_hud.set_timer(0.0)

	_world.reset_level()
	_player.respawn(_world.get_spawn_position())
	_set_state(State.PLAY)

	if selected_level == 1:
		var settings: Dictionary = _save.get_settings()
		if not bool(settings.get("tutorial_seen", false)):
			_tutorial_active = true
			_advance_tutorial()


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
	if state != State.PLAY:
		return

	_end_tutorial()
	var level_id: String = "level_%d" % selected_level
	var rank_before: String = _save.get_rank(level_id)
	var lantern_before: String = _highest_unlocked_lantern()
	var best: Dictionary = _save_best_for_level()
	var rank: String = "bronze"
	if _shards_collected == _shards_total:
		rank = "silver"
		if _elapsed < _par_time:
			rank = "gold"
			if _deaths == 0:
				rank = "platinum"
	var new_best_rank: bool = _save.get_rank(level_id) != rank_before
	_start_shake(3.0, 0.40)
	if _particles != null:
		var gate_tile: Vector2i = _world.get_gate_tile()
		_particles.burst(Vector2(float(gate_tile.x) * 32.0 + 16.0, float(gate_tile.y) * 32.0 + 16.0), Color(1.0, 0.847, 0.302), 26, 140.0, 0.70, 120.0)
	_set_state(State.WIN)
	_hud.show_win(_elapsed, _shards_collected, _deaths, best, rank, _par_time, new_best_rank)
	_audio.play_sfx("fanfare")
	_audio.set_world("overworld")
	if _missions != null:
		_complete_missions(_missions.check_win(level_id, _elapsed, _phase_crashes, _deaths))
	# Lantern unlock toast: only when this run earned a higher lantern
	# than the run started with. Shown last so it is the visible toast.
	var lantern_after: String = _highest_unlocked_lantern()
	if int(_LANTERN_ORDER.get(lantern_after, 0)) > int(_LANTERN_ORDER.get(lantern_before, 0)):
		_lantern_name = lantern_after
		_lantern_color = _lantern_color_for(lantern_after)
		if _player != null:
			_player.set_lantern(lantern_after)
		_hud.show_toast("NEW LANTERN: %s!" % lantern_after.to_upper())


# ---------------------------------------------------------------- tutorial

func _advance_tutorial() -> void:
	_tutorial_step += 1
	if _tutorial_step > TUTORIAL_VERBS.size():
		_end_tutorial()
		return
	_show_tutorial_step()


func _show_tutorial_step() -> void:
	var index: int = _tutorial_step - 1
	_hud.show_step(
		str(TUTORIAL_VERBS[index]),
		str(TUTORIAL_HINTS[index]),
		_tutorial_step > 1
	)
	var marker_pos: Vector2 = TUTORIAL_MARKERS[index]
	_marker.position = marker_pos
	_marker.visible = true
	_marker_time = 0.0


func _update_tutorial() -> void:
	var tile: Vector2i = _player.get_tile_pos()
	match _tutorial_step:
		1:
			# Step 1: reach the marker on the flat starting ground.
			if _player.alive and tile.x >= 6:
				_advance_tutorial()
		2:
			# Step 2: be standing past the 2-tile gap at x = 11..12.
			if _player.alive and _player.is_on_floor() and tile.x >= 13:
				_advance_tutorial()
		3:
			# Step 3 completes in _on_shard_collected (Underworld shard only).
			pass


func _skip_tutorial() -> void:
	if not _tutorial_active:
		return
	_audio.play_sfx("click")
	_end_tutorial()


func _end_tutorial() -> void:
	if not _tutorial_active:
		return
	_tutorial_active = false
	_hud.hide_step()
	if _marker != null:
		_marker.visible = false

	var settings: Dictionary = _save.get_settings()
	if not bool(settings.get("tutorial_seen", false)):
		settings["tutorial_seen"] = true
		_save.save_settings(settings)


func _make_marker() -> Sprite2D:
	var size: int = 48
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center: float = float(size) * 0.5 - 0.5
	for y in size:
		for x in size:
			var distance: float = Vector2(float(x) - center, float(y) - center).length()
			if distance <= 16.0 and distance >= 12.0:
				image.set_pixel(x, y, Color(1.0, 0.88, 0.35, 0.95))
			elif distance < 12.0:
				image.set_pixel(x, y, Color(1.0, 0.88, 0.35, 0.18))

	var marker: Sprite2D = Sprite2D.new()
	marker.name = "TutorialMarker"
	marker.texture = ImageTexture.create_from_image(image)
	marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marker.z_index = 5
	return marker


func _update_marker(delta: float) -> void:
	if _marker == null or not _marker.visible:
		return
	_marker_time += delta
	var pulse: float = 1.0 + sin(_marker_time * 4.0) * 0.12
	_marker.scale = Vector2(pulse, pulse)
	_marker.modulate.a = 0.75 + 0.25 * sin(_marker_time * 4.0)


# ------------------------------------------------------------------ deaths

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


func _on_phase_crash() -> void:
	_phase_crashes += 1
	_start_shake(8.0, 0.35)
	_on_death("phase_crash")


func _on_chaser_caught() -> void:
	_start_shake(6.0, 0.30)
	_on_death("caught")


func _on_spike_hit() -> void:
	_start_shake(6.0, 0.30)
	_on_death("spikes")


func _toast_for(reason: String) -> String:
	match reason:
		"phase_crash":
			return "PHASE CRASH!"
		"caught":
			return "CAUGHT!"
		"spikes":
			return "SPIKED!"
		_:
			return "WHOOSH!"


# ----------------------------------------------------------------- signals

func _on_player_jumped() -> void:
	_audio.play_sfx("jump")


func _on_world_changed(world_name: String) -> void:
	var is_underworld: bool = world_name != "overworld"
	_hud.set_meter(_world.meter, world_name)
	_audio.set_world(world_name)
	if _particles != null:
		var shift_color: Color = Color(1.0, 0.847, 0.302)
		if world_name == "underworld":
			shift_color = Color(0.68, 0.48, 1.0)
		elif world_name == "void":
			shift_color = Color(1.0, 0.72, 0.0)
		_particles.burst(_player.position, shift_color, 14, 120.0, 0.45, 0.0)

	var active_world: String = _world.get_active_world_name()
	for shard in _shards:
		if is_instance_valid(shard):
			shard.set_active(shard.world == active_world)

	for spike in _spikes:
		if is_instance_valid(spike):
			spike.set_active(spike.world == active_world)

	for chaser in _chasers:
		if not is_instance_valid(chaser):
			continue
		if chaser.crossing:
			if chaser.wake_x == 0 and is_underworld:
				chaser.activate()
			chaser.sync_to_world(world_name)
		else:
			if is_underworld:
				chaser.activate()
			else:
				chaser.freeze()

	for platform in _platforms:
		if is_instance_valid(platform):
			platform.set_active(world_name == platform.platform_world)

	for gate in _gates:
		if is_instance_valid(gate):
			gate.on_world_changed(world_name)


func _on_meter_changed(value: float) -> void:
	_hud.set_meter(value, _world.get_active_world_name())


func _on_shard_collected(shard: Shard) -> void:
	_shards_collected += 1
	_hud.set_shards(_shards_collected, _shards_total)
	_hud.show_toast("SHARD GET!")
	_audio.play_sfx("shard")
	if _particles != null:
		var active_world: String = _world.get_active_world_name()
		var shard_color: Color = Color(1.0, 0.847, 0.302)
		if active_world == "underworld":
			shard_color = Color(0.68, 0.48, 1.0)
		elif active_world == "void":
			shard_color = Color(1.0, 0.72, 0.0)
		_particles.burst(shard.position, shard_color, 10, 90.0, 0.40, 0.0)

	var tile: Vector2i = Vector2i(int(shard.position.x / 32.0), int(shard.position.y / 32.0))
	var shard_id: String = "L%d_%s_%d_%d" % [selected_level, shard.world, tile.x, tile.y]
	_save.record_shard(shard_id)

	if selected_level == 1 and _tutorial_active and _tutorial_step == 3 and shard.world == "underworld":
		_advance_tutorial()

	if _missions != null:
		_complete_missions(_missions.check_shard())


## Lantern shards refill the meter instead of counting: no save record,
## no mission progress, no shard-count increment, no tutorial advance.
func _on_lantern_collected(shard: Shard) -> void:
	_world.refill_meter(40.0)
	_hud.show_toast("LANTERN LIT!")
	_audio.play_sfx("shard")
	if _particles != null:
		_particles.burst(shard.position, Color(0.35, 0.85, 1.0), 10, 90.0, 0.40, 0.0)


func _complete_missions(newly_done: Array) -> void:
	if _missions == null:
		return
	var status: Array = _missions.get_status()
	for mission_id in newly_done:
		var mission_name: String = str(mission_id)
		for entry in status:
			if str(entry.get("id", "")) == str(mission_id):
				mission_name = str(entry.get("name", mission_name))
				break
		_hud.show_toast("MISSION COMPLETE: %s" % mission_name)
		_audio.play_sfx("fanfare")


func _on_gate_entered() -> void:
	_on_win()


func _on_forced_shift() -> void:
	# The meter emptied: the world pushed us home. No death, just a warning.
	_hud.show_toast("OUT OF SHADOW!")


func _on_checkpoint_reached() -> void:
	_hud.show_toast("CHECKPOINT!")
	if _particles != null:
		_particles.burst(_world.get_checkpoint_position(), Color(1.0, 0.847, 0.302), 8, 70.0, 0.40, 0.0)


func _on_cross_telegraph() -> void:
	_hud.show_toast("IT CROSSES!")
	_audio.play_sfx("cross")


func _on_gate_tick() -> void:
	_audio.play_sfx("tick")


# ------------------------------------------------------------- pause / mute

func _toggle_pause() -> void:
	if state != State.PLAY:
		return
	var now_paused: bool = not get_tree().paused
	get_tree().paused = now_paused
	if now_paused:
		_world_root.position = Vector2.ZERO
		_shake_time = 0.0
	_hud.set_paused(now_paused)
	_audio.play_sfx("click")


func _toggle_mute() -> void:
	_muted = not _muted
	_audio.set_muted(_muted)
	_hud.set_muted(_muted)
	if not _muted:
		_audio.play_sfx("click")


# ------------------------------------------------------------ level select

func _on_level_selected(index: int) -> void:
	Main.selected_level = index
	_auto_start = true
	_audio.play_sfx("click")
	get_tree().reload_current_scene()


func _on_next_pressed() -> void:
	if selected_level < 15:
		selected_level += 1
		_auto_start = true
		get_tree().reload_current_scene()
	else:
		_hud.show_next_note("All levels cleared!")


func _build_level_select() -> Array:
	var levels: Array = []
	var unlocked_level: int = _save.get_unlocked_level()
	for i in range(1, 16):
		var level_id: String = "level_%d" % i
		var entry: Dictionary = {
			"index": i,
			"name": "Level %d" % i,
			"best": _save.get_best_for(level_id),
			"rank": _save.get_rank(level_id),
			"unlocked": i <= unlocked_level,
			# Frozen: 9 shards on L1-L14, 11 on the L15 finale (data/levels.json).
			"shards_total": 11 if i == 15 else 9,
		}
		levels.append(entry)
	return levels


# ------------------------------------------------------------ lanterns

## Highest lantern unlocked by the saved ranks: any Silver -> violet,
## any Gold -> ember, any Platinum -> ghost; otherwise gold (default).
## Derives from the save every call — no new save keys.
func _highest_unlocked_lantern() -> String:
	var best_rank: int = 0
	for i in range(1, 16):
		var rank: String = _save.get_rank("level_%d" % i)
		best_rank = maxi(best_rank, int(_LANTERN_RANK_ORDER.get(rank, 0)))
	if best_rank >= 4:
		return "ghost"
	if best_rank >= 3:
		return "ember"
	if best_rank >= 2:
		return "violet"
	return "gold"


func _lantern_color_for(lantern_name: String) -> Color:
	return _LANTERN_COLORS.get(lantern_name, _LANTERN_COLORS["gold"]) as Color


func _apply_saved_lantern() -> void:
	_lantern_name = _highest_unlocked_lantern()
	_lantern_color = _lantern_color_for(_lantern_name)
	if _player != null:
		_player.set_lantern(_lantern_name)


# ------------------------------------------------------------------ scoring

func _save_best_for_level() -> Dictionary:
	var level_id: String = "level_%d" % selected_level
	_save.set_best_for(level_id, _elapsed, _shards_collected, _deaths)

	var rank: String = "bronze"
	if _shards_collected == _shards_total:
		rank = "silver"
		if _elapsed < _par_time:
			rank = "gold"
			if _deaths == 0:
				rank = "platinum"
	_save.set_rank(level_id, rank)

	if selected_level < 15:
		_save.set_unlocked_level(selected_level + 1)

	return _save.get_best_for(level_id)
