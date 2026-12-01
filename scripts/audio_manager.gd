class_name AudioManager
extends Node

## Zero-asset audio. SFX are synthesized once at boot into AudioStreamWAVs
## and played from a small pool; music is three pre-rendered looping tone
## patterns (bright major / shadow minor / void low minor) crossfaded on every shift.
##
## BUILD-BOX FIX (parent, 2026-11-11): the SFX path was one
## AudioStreamGenerator fed on demand. On the web export the audio worklet
## pulls before the first push_buffer lands, and the browser console logs
## "trying to play a sample from a stream that cannot be sampled" on the
## first click (Q11: zero console errors). Pre-rendered WAVs have no such
## race, and the pool lets rapid SFX overlap instead of cutting each other off.

const MIX_RATE: int = 22050
const CROSSFADE_TIME: float = 0.25
const SILENT_DB: float = -60.0
const SFX_POOL_SIZE: int = 4

var _muted: bool = false
var _underworld: bool = false
var _void: bool = false
var _unlocked: bool = false

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _sfx_streams: Dictionary = {}

var _music_bright: AudioStreamPlayer = null
var _music_shadow: AudioStreamPlayer = null
var _music_void: AudioStreamPlayer = null
var _music_tween: Tween = null

var _save: SaveManager = SaveManager.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_sfx_player()
	_build_music_players()

	var settings: Dictionary = _save.get_settings()
	_muted = bool(settings.get("muted", false))
	AudioServer.set_bus_mute(0, _muted)

	# Desktop can start straight away; browsers refuse until a real gesture.
	_start_music()


func _input(event: InputEvent) -> void:
	if _unlocked:
		return
	if event is InputEventKey or event is InputEventMouseButton \
			or event is InputEventScreenTouch or event is InputEventJoypadButton:
		_unlock()


# ------------------------------------------------------------------ public

func play_sfx(sfx_name: String) -> void:
	if _muted or not _unlocked:
		return
	if not _sfx_streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = _sfx_streams[sfx_name] as AudioStreamWAV
	p.play()


func set_muted(m: bool) -> void:
	if _muted == m:
		return
	_muted = m
	AudioServer.set_bus_mute(0, _muted)

	var settings: Dictionary = _save.get_settings()
	settings["muted"] = _muted
	_save.save_settings(settings)


func is_muted() -> bool:
	return _muted


func set_world(world_name: String) -> void:
	var new_underworld: bool = world_name != "overworld"
	var new_void: bool = world_name == "void"
	if _underworld == new_underworld and _void == new_void:
		return
	_underworld = new_underworld
	_void = new_void
	_start_music()

	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _music_bright == null or _music_shadow == null or _music_void == null:
		return

	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(
		_music_bright, "volume_db", 0.0 if world_name == "overworld" else SILENT_DB, CROSSFADE_TIME
	)
	_music_tween.tween_property(
		_music_shadow, "volume_db", 0.0 if _underworld and not _void else SILENT_DB, CROSSFADE_TIME
	)
	_music_tween.tween_property(
		_music_void, "volume_db", 0.0 if _void else SILENT_DB, CROSSFADE_TIME
	)


# ------------------------------------------------------------------ unlock

func _unlock() -> void:
	_unlocked = true
	_start_music()


func _start_music() -> void:
	if _music_bright == null:
		return
	_music_bright.volume_db = 0.0 if not _underworld and not _void else SILENT_DB
	_music_shadow.volume_db = 0.0 if _underworld and not _void else SILENT_DB
	if _music_void != null:
		_music_void.volume_db = 0.0 if _void else SILENT_DB
	if not _music_bright.playing:
		_music_bright.play()
	if not _music_shadow.playing:
		_music_shadow.play()
	if _music_void != null and not _music_void.playing:
		_music_void.play()



# --------------------------------------------------------------- generators

func _build_sfx_player() -> void:
	for sfx_name in ["shift", "jump", "shard", "hiss", "crash", "fanfare", "click", "tick", "cross"]:
		_sfx_streams[sfx_name] = _make_sfx_wav(sfx_name)
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer%d" % i
		p.volume_db = -4.0
		add_child(p)
		_sfx_players.append(p)


## Renders one synthesized SFX into a WAV once, at boot.
func _make_sfx_wav(sfx_name: String) -> AudioStreamWAV:
	var buffer: PackedVector2Array = _make_sfx(sfx_name)
	var data := PackedByteArray()
	data.resize(buffer.size() * 2)
	for i in buffer.size():
		var value: int = int(clampf(buffer[i].x, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, value)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


func _build_music_players() -> void:
	_music_bright = AudioStreamPlayer.new()
	_music_bright.name = "MusicBright"
	_music_bright.stream = _make_music_stream(
		[523.25, 659.25, 783.99, 659.25, 523.25, 659.25, 783.99, 1046.50], 0.3, 0.2
	)
	_music_bright.volume_db = 0.0
	add_child(_music_bright)

	_music_shadow = AudioStreamPlayer.new()
	_music_shadow.name = "MusicShadow"
	_music_shadow.stream = _make_music_stream(
		[220.00, 261.63, 329.63, 261.63, 196.00, 246.94, 293.66, 246.94], 0.45, 0.22
	)
	_music_shadow.volume_db = SILENT_DB
	add_child(_music_shadow)

	_music_void = AudioStreamPlayer.new()
	_music_void.name = "MusicVoid"
	_music_void.stream = _make_music_stream(
		[110.00, 130.81, 164.81, 130.81, 98.00, 123.47, 146.83, 123.47], 0.6, 0.22
	)
	_music_void.volume_db = SILENT_DB
	add_child(_music_void)


func _make_sfx(sfx_name: String) -> PackedVector2Array:
	var length: float = _sfx_length(sfx_name)
	if length <= 0.0:
		return PackedVector2Array()

	var frames: int = int(float(MIX_RATE) * length)
	var buffer: PackedVector2Array = PackedVector2Array()
	buffer.resize(frames)
	for i in frames:
		var t: float = float(i) / float(MIX_RATE)
		var sample: float = _sample_at(sfx_name, t, length)
		sample = clampf(sample, -1.0, 1.0)
		buffer[i] = Vector2(sample, sample)
	return buffer


func _sfx_length(sfx_name: String) -> float:
	match sfx_name:
		"shift":
			return 0.35
		"jump":
			return 0.14
		"shard":
			return 0.5
		"hiss":
			return 0.45
		"crash":
			return 0.35
		"fanfare":
			return 0.9
		"click":
			return 0.06
		"tick":
			return 0.06
		"cross":
			return 0.35
		_:
			return 0.0


func _sample_at(sfx_name: String, t: float, length: float) -> float:
	var p: float = clampf(t / length, 0.0, 1.0)
	match sfx_name:
		"shift":
			var env: float = sin(PI * p) * (1.0 - p)
			var freq: float = 900.0 - 700.0 * p
			var tone: float = sin(TAU * freq * t) * 0.3
			var wind: float = (randf() * 2.0 - 1.0) * 0.55
			return (tone + wind) * env * 0.7

		"jump":
			var freq_up: float = 420.0 + 560.0 * p
			var square: float = signf(sin(TAU * freq_up * t)) * 0.18
			var sine: float = sin(TAU * freq_up * t) * 0.2
			return (square + sine) * (1.0 - p)

		"shard":
			var env: float = exp(-6.0 * t)
			var chord: float = sin(TAU * 1046.50 * t) * 0.5
			chord += sin(TAU * 1568.00 * t) * 0.3
			chord += sin(TAU * 2093.00 * t) * 0.2
			var sparkle: float = sin(TAU * 3136.0 * t) * 0.1 * maxf(0.0, 1.0 - p * 2.0)
			return (chord + sparkle) * env * 0.45

		"hiss":
			var env_hiss: float = sin(PI * p)
			var tremolo: float = 0.6 + 0.4 * sin(TAU * 18.0 * t)
			var noise: float = randf() * 2.0 - 1.0
			return noise * env_hiss * tremolo * 0.3

		"crash":
			var env_crash: float = 1.0 - p
			var low: float = sin(TAU * (140.0 - 90.0 * p) * t) * 0.7
			var burst: float = (randf() * 2.0 - 1.0) * 0.5 * maxf(0.0, 1.0 - p * 3.0)
			return (low + burst) * env_crash * 0.55

		"fanfare":
			var notes: Array = [523.25, 659.25, 783.99, 1046.50]
			var segment: float = length / 4.0
			var index: int = clampi(int(t / segment), 0, 3)
			var local: float = t - segment * float(index)
			var env_note: float = exp(-5.0 * local)
			var note_freq: float = float(notes[index])
			var brass: float = signf(sin(TAU * note_freq * t)) * 0.22
			brass += sin(TAU * note_freq * t) * 0.2
			return brass * env_note * 0.5

		"click":
			var env_click: float = 1.0 - p
			var noise_click: float = (randf() * 2.0 - 1.0) * 0.2
			return (noise_click + sin(TAU * 1400.0 * t) * 0.18) * env_click

		"tick":
			var env_tick: float = 1.0 - p
			var noise_tick: float = (randf() * 2.0 - 1.0) * 0.2
			return (noise_tick + sin(TAU * 1400.0 * t) * 0.18) * env_tick * 0.6

		"cross":
			var env_cross: float = sin(PI * p) * (1.0 - p)
			var freq_cross: float = 200.0 + 700.0 * p
			var tone_cross: float = sin(TAU * freq_cross * t) * 0.3
			var wind_cross: float = (randf() * 2.0 - 1.0) * 0.55
			return (tone_cross + wind_cross) * env_cross * 0.7

		_:
			return 0.0


func _make_music_stream(freqs: Array, step_time: float, gain: float) -> AudioStreamWAV:
	var step_frames: int = int(float(MIX_RATE) * step_time)
	if step_frames <= 0 or freqs.is_empty():
		return AudioStreamWAV.new()

	var total_frames: int = step_frames * freqs.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_frames * 2)

	for i in total_frames:
		var step_index: int = i / step_frames
		var local_frame: int = i % step_frames
		var local_t: float = float(local_frame) / float(MIX_RATE)
		var freq: float = float(freqs[step_index])
		var env: float = exp(-4.0 * local_t / step_time)
		var attack: float = clampf(local_t / 0.01, 0.0, 1.0)
		var sample: float = sin(TAU * freq * local_t) * 0.6
		sample += sin(TAU * freq * 0.5 * local_t) * 0.25
		sample *= env * attack * gain
		var value: int = int(clampf(sample, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, value)

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = total_frames
	return stream
