class_name WorldManager
extends Node2D

## Owns three worlds now. Exactly one is solid at any moment; the others
## are drawn as 35% ghosts so the player can read the layout they are
## about to flip into. The shadow meter drains in the Underworld (12.5/s)
## and twice as fast in the Void (25.0/s), and refills in the Overworld.

signal world_changed(world_name: String)
signal meter_changed(value: float)
signal phase_crash
signal forced_shift
signal checkpoint_reached

const METER_MAX: float = 100.0
const DRAIN: float = 12.5
const DRAIN_VOID: float = 25.0
const REFILL: float = 25.0
const CROSSFADE_TIME: float = 0.25
const GHOST_ALPHA: float = 0.35

const LEVEL_PATH: String = "res://data/levels.json"
const TILE_SIZE: int = 32
const TILE_VARIANTS: int = 4

const OVERWORLD_FACE: Color = Color(0.96, 0.74, 0.24, 1.0)
const OVERWORLD_TOP: Color = Color(1.00, 0.93, 0.62, 1.0)
const OVERWORLD_SHADOW: Color = Color(0.63, 0.38, 0.10, 1.0)
const OVERWORLD_ACCENT: Color = Color(0.38, 0.72, 0.25, 1.0)
const OVERWORLD_ACCENT_DARK: Color = Color(0.25, 0.52, 0.16, 1.0)

const UNDERWORLD_FACE: Color = Color(0.34, 0.20, 0.54, 1.0)
const UNDERWORLD_TOP: Color = Color(0.64, 0.46, 0.94, 1.0)
const UNDERWORLD_SHADOW: Color = Color(0.15, 0.08, 0.26, 1.0)
const UNDERWORLD_ACCENT: Color = Color(0.78, 0.62, 1.00, 1.0)
const UNDERWORLD_ACCENT_DARK: Color = Color(0.45, 0.28, 0.78, 1.0)

const VOID_FACE: Color = Color(0.08, 0.07, 0.10, 1.0)
const VOID_TOP: Color = Color(1.00, 0.80, 0.25, 1.0)
const VOID_SHADOW: Color = Color(0.00, 0.00, 0.00, 1.0)
const VOID_ACCENT: Color = Color(1.00, 0.85, 0.35, 1.0)
const VOID_ACCENT_DARK: Color = Color(0.75, 0.55, 0.10, 1.0)
const BACKGROUND_OVERWORLD: Color = Color(0.31, 0.69, 0.91)
const BACKGROUND_UNDERWORLD: Color = Color(0.16, 0.08, 0.32)
const BACKGROUND_VOID: Color = Color(0.04, 0.03, 0.06)

@export var level_index: int = 0
@export var overworld_layer_path: NodePath = NodePath("../OverworldLayer")
@export var underworld_layer_path: NodePath = NodePath("../UnderworldLayer")
@export var void_layer_path: NodePath = NodePath("../VoidLayer")
@export var player_path: NodePath = NodePath("../Player")
@export var background_path: NodePath = NodePath("../Background")

var current_world: String = "overworld"
var is_underworld: bool = false
var is_void: bool = false
var meter: float = METER_MAX

var _overworld_layer: TileMapLayer = null
var _underworld_layer: TileMapLayer = null
var _void_layer: TileMapLayer = null
var _player: PlayerController = null
var _background: ColorRect = null

var _grids: Dictionary = {}
var _worlds: Array[String] = ["overworld", "underworld"]
var _par: float = 60.0
var _checkpoints: Array[Vector2i] = [Vector2i(2, 13)]
var _checkpoint_index: int = 0
var _spawn_position: Vector2 = Vector2(80.0, 432.0)
var _checkpoint_position: Vector2 = Vector2(80.0, 432.0)
var _gate_tile: Vector2i = Vector2i(28, 13)
var _fade_tween: Tween = null


func _ready() -> void:
	_overworld_layer = get_node_or_null(overworld_layer_path) as TileMapLayer
	_underworld_layer = get_node_or_null(underworld_layer_path) as TileMapLayer
	_void_layer = get_node_or_null(void_layer_path) as TileMapLayer
	_player = get_node_or_null(player_path) as PlayerController
	_background = get_node_or_null(background_path) as ColorRect

	# v0.6.4: gradient sky FX, created at runtime so no scene file
	# changes and no test assertions move (Background ColorRect stays
	# exactly as m3_p0b_smoke asserts it). Draws above the ColorRect,
	# below every tile layer. Bare-manager test harnesses have no
	# parent World, so the guard keeps them FX-free.
	if get_parent() != null and get_parent().get_node_or_null("BackgroundFX") == null:
		var fx_script: GDScript = load("res://scripts/background_fx.gd")
		var fx: Node2D = fx_script.new()
		fx.name = "BackgroundFX"
		fx.z_index = -2
		# Deferred: _ready runs while the scene is still adding its
		# children, so a direct add_child errors ("Parent node is busy
		# setting up children"). Both calls queue in order at idle time.
		get_parent().add_child.call_deferred(fx)
		get_parent().move_child.call_deferred(fx, 1)

	_load_level()
	_build_worlds()
	_place_player()
	reset_level()


func _process(delta: float) -> void:
	if current_world == "underworld":
		meter = maxf(meter - DRAIN * delta, 0.0)
		meter_changed.emit(meter)
		if meter <= 0.0:
			# Out of shadow: snap back to the Overworld. This rescue never kills.
			_apply_shift(true)
	elif current_world == "void":
		meter = maxf(meter - DRAIN_VOID * delta, 0.0)
		meter_changed.emit(meter)
		if meter <= 0.0:
			# Out of the Void: snap straight back to the Overworld.
			_apply_shift(true)
	else:
		if meter < METER_MAX:
			meter = minf(meter + REFILL * delta, METER_MAX)
			meter_changed.emit(meter)

	# Checkpoints are one-way: reaching a later one never moves the
	# respawn point backwards.
	if _player != null and _player.alive:
		var tile: Vector2i = _player.get_tile_pos()
		for i in range(_checkpoint_index + 1, _checkpoints.size()):
			if tile.x >= _checkpoints[i].x and absi(tile.y - _checkpoints[i].y) <= 1:
				_checkpoint_index = i
				_checkpoint_position = _tile_to_world(_checkpoints[i])
				checkpoint_reached.emit()
				break


# ------------------------------------------------------------------ public

## Flips the world: advances to the next world in the level's cycle.
func shift() -> void:
	_apply_shift(false)


## True if `tile` is solid in `world` ("overworld", "underworld" or "void").
func is_solid_at(tile: Vector2i, world: String) -> bool:
	var rows: Array = _grids.get(world, [])
	if tile.y < 0 or tile.y >= rows.size():
		return false
	var row: String = rows[tile.y]
	if tile.x < 0 or tile.x >= row.length():
		return false
	return row[tile.x] == "#"


## Back to the Overworld with a full meter. Used on start and on restart.
func reset_level() -> void:
	current_world = "overworld"
	_checkpoint_index = 0
	_checkpoint_position = _tile_to_world(_checkpoints[0])
	meter = METER_MAX
	_sync_world_flags()
	_update_solidity()

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _overworld_layer != null:
		_overworld_layer.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _underworld_layer != null:
		_underworld_layer.modulate = Color(1.0, 1.0, 1.0, GHOST_ALPHA)
	if _void_layer != null:
		_void_layer.modulate = Color(1.0, 1.0, 1.0, GHOST_ALPHA)
	if _background != null:
		_background.color = BACKGROUND_OVERWORLD

	world_changed.emit(current_world)
	meter_changed.emit(meter)


## Back to the Overworld with a full meter after a death, KEEPING the
## current checkpoint: dying must respawn the hero where they had
## reached, not back at spawn (Q17). reset_level() is only for a fresh
## run, where wiping the checkpoints is correct.
## BUILD-BOX FIX (Q12-Q22 battery, 2026-11-11): Main._on_death called
## reset_level(), so every death on L2/L3 respawned at the spawn tile
## even after the mid checkpoint was reached. L1 never caught it: its
## only checkpoint IS the spawn.
func reset_after_death() -> void:
	current_world = "overworld"
	meter = METER_MAX
	_sync_world_flags()
	_update_solidity()

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _overworld_layer != null:
		_overworld_layer.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _underworld_layer != null:
		_underworld_layer.modulate = Color(1.0, 1.0, 1.0, GHOST_ALPHA)
	if _void_layer != null:
		_void_layer.modulate = Color(1.0, 1.0, 1.0, GHOST_ALPHA)
	if _background != null:
		_background.color = BACKGROUND_OVERWORLD

	world_changed.emit(current_world)
	meter_changed.emit(meter)


## Adds `amount` to the shadow meter, clamped at METER_MAX. Lantern
## shards refill +40; the HUD is told via meter_changed.
func refill_meter(amount: float) -> void:
	meter = minf(meter + amount, METER_MAX)
	meter_changed.emit(meter)


func get_spawn_position() -> Vector2:
	return _spawn_position


func get_checkpoint_position() -> Vector2:
	return _checkpoint_position


func get_gate_tile() -> Vector2i:
	return _gate_tile


func get_active_world_name() -> String:
	return current_world


func get_worlds() -> Array[String]:
	return _worlds.duplicate()


func get_par() -> float:
	return _par


# ---------------------------------------------------------------- shifting

func _apply_shift(forced: bool) -> void:
	if forced:
		# Out of meter in the dark: snap straight home to the Overworld.
		# This rescue never kills, and never phase-crashes.
		current_world = "overworld"
		_sync_world_flags()
		_update_solidity()
		_crossfade()
		world_changed.emit(current_world)
		forced_shift.emit()
		return

	# A manual SHIFT advances to the next world in the level's cycle.
	var worlds: Array[String] = get_worlds()
	var index: int = worlds.find(current_world)
	var next_index: int = (index + 1) % worlds.size()
	current_world = worlds[next_index]
	_sync_world_flags()
	_update_solidity()
	_crossfade()
	world_changed.emit(current_world)

	_check_phase_crash()


## is_underworld / is_void are derived from current_world, so listeners
## that only know the old two-world shape keep working.
func _sync_world_flags() -> void:
	is_underworld = current_world != "overworld"
	is_void = current_world == "void"


func _update_solidity() -> void:
	if _overworld_layer != null:
		_overworld_layer.collision_enabled = current_world == "overworld"
	if _underworld_layer != null:
		_underworld_layer.collision_enabled = current_world == "underworld"
	if _void_layer != null:
		_void_layer.collision_enabled = current_world == "void"


func _crossfade() -> void:
	# A bare manager (test harness) has no layers at all - a tween with
	# no tweeners logs an error when it starts, so skip it entirely.
	if _overworld_layer == null and _underworld_layer == null and _void_layer == null:
		return

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	_fade_tween.set_trans(Tween.TRANS_SINE)
	_fade_tween.set_ease(Tween.EASE_IN_OUT)

	if _overworld_layer != null:
		_fade_tween.tween_property(_overworld_layer, "modulate:a", 1.0 if current_world == "overworld" else GHOST_ALPHA, CROSSFADE_TIME)
	if _underworld_layer != null:
		_fade_tween.tween_property(_underworld_layer, "modulate:a", 1.0 if current_world == "underworld" else GHOST_ALPHA, CROSSFADE_TIME)
	if _void_layer != null:
		_fade_tween.tween_property(_void_layer, "modulate:a", 1.0 if current_world == "void" else GHOST_ALPHA, CROSSFADE_TIME)
	if _background != null:
		_fade_tween.tween_property(_background, "color", _background_color_for(current_world), CROSSFADE_TIME)

func _background_color_for(world_name: String) -> Color:
	if world_name == "underworld":
		return BACKGROUND_UNDERWORLD
	elif world_name == "void":
		return BACKGROUND_VOID
	return BACKGROUND_OVERWORLD


## If the hero is standing inside a tile that is solid in the world they just
## flipped into, they have phased into rock.
func _check_phase_crash() -> void:
	if _player == null or not _player.alive:
		return
	if is_solid_at(_player.get_tile_pos(), get_active_world_name()):
		phase_crash.emit()


# ------------------------------------------------------------ level building

func _load_level() -> void:
	var file: FileAccess = FileAccess.open(LEVEL_PATH, FileAccess.READ)
	if file == null:
		push_error("WorldManager: cannot open %s." % LEVEL_PATH)
		return
	var text: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		push_error("WorldManager: bad JSON in %s (%s)." % [LEVEL_PATH, json.get_error_message()])
		return

	var root: Variant = json.data
	if typeof(root) != TYPE_DICTIONARY:
		push_error("WorldManager: %s must contain an object." % LEVEL_PATH)
		return

	var root_dict: Dictionary = root as Dictionary
	# BUILD-BOX FIX (parent, 2026-11-11): as returned, this expected a
	# top-level "levels" array, but the P0 levels.json on disk holds the
	# single level object at the top level. Accept both shapes.
	var level: Dictionary = {}
	var levels_value: Variant = root_dict.get("levels", null)
	if typeof(levels_value) == TYPE_ARRAY:
		var levels: Array = levels_value as Array
		if levels.is_empty():
			push_error("WorldManager: %s has no levels." % LEVEL_PATH)
			return
		var picked: Variant = levels[clampi(level_index, 0, levels.size() - 1)]
		if typeof(picked) != TYPE_DICTIONARY:
			push_error("WorldManager: level %d is not an object." % level_index)
			return
		level = picked as Dictionary
	elif root_dict.has("overworld") and root_dict.has("underworld"):
		level = root_dict
	else:
		push_error("WorldManager: %s has neither a levels array nor a level object." % LEVEL_PATH)
		return

	_grids["overworld"] = _to_rows(level.get("overworld", []))
	_grids["underworld"] = _to_rows(level.get("underworld", []))
	_grids["void"] = _to_rows(level.get("void", []))
	_par = _safe_float(level.get("par", 60.0), 60.0)
	_checkpoints = _to_tiles(level.get("checkpoints", [[2, 13]]), [Vector2i(2, 13)])

	_spawn_position = _tile_to_world(_to_tile(level.get("player_spawn", null), Vector2i(2, 13)))
	_checkpoint_position = _tile_to_world(_checkpoints[0])
	_gate_tile = _to_tile(level.get("gate", null), Vector2i(28, 13))

	# The worlds in the level: the Void only counts when the level
	# actually has a "void" grid.
	_worlds = ["overworld", "underworld"]
	if level.has("void"):
		_worlds.append("void")


func _build_worlds() -> void:
	if _overworld_layer != null:
		_overworld_layer.tile_set = _make_tile_set(OVERWORLD_FACE, OVERWORLD_TOP, OVERWORLD_SHADOW, OVERWORLD_ACCENT, OVERWORLD_ACCENT_DARK)
		_paint_grid(_overworld_layer, "overworld")
	if _underworld_layer != null:
		_underworld_layer.tile_set = _make_tile_set(UNDERWORLD_FACE, UNDERWORLD_TOP, UNDERWORLD_SHADOW, UNDERWORLD_ACCENT, UNDERWORLD_ACCENT_DARK)
		_paint_grid(_underworld_layer, "underworld")
	if _void_layer != null:
		_void_layer.tile_set = _make_tile_set(VOID_FACE, VOID_TOP, VOID_SHADOW, VOID_ACCENT, VOID_ACCENT_DARK)
		_paint_grid(_void_layer, "void")


func _paint_grid(layer: TileMapLayer, world: String) -> void:
	layer.clear()
	var rows: Array = _grids.get(world, [])
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "#":
				layer.set_cell(Vector2i(x, y), 0, Vector2i(_tile_variant(x, y), 0))


## Deterministic per-tile variant: same layout every run, no RNG state.
## Visual only — every variant has the identical collision square.
func _tile_variant(x: int, y: int) -> int:
	return (x * 7 + y * 13) % TILE_VARIANTS


## A chunky 32x32 block, now in 4 textured variants: bright top band,
## shadowed bottom, 1px dark sides, deterministic speckle in the face,
## plus one feature per variant (tuft / crack / glint / bloom).
## Pure pixels — same palette, same collision, no gameplay touch.
func _make_tile_set(face: Color, top: Color, shadow: Color, accent: Color, accent_dark: Color) -> TileSet:
	var image: Image = Image.create_empty(TILE_SIZE * TILE_VARIANTS, TILE_SIZE, false, Image.FORMAT_RGBA8)
	for v in TILE_VARIANTS:
		_paint_tile_variant(image, v * TILE_SIZE, face, top, shadow, accent, accent_dark, v)

	var texture: ImageTexture = ImageTexture.create_from_image(image)

	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)

	# The TileSet MUST own its physics layer BEFORE any tile gets a
	# collision polygon: TileData.add_collision_polygon(0) errors with
	# "physics.size() = 0" and leaves the tile non-solid if the layer
	# does not exist yet (v0.6.3 first attempt broke every floor this way).
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.add_source(source, 0)

	var half: float = float(TILE_SIZE) * 0.5
	var square: PackedVector2Array = PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])
	for v in TILE_VARIANTS:
		source.create_tile(Vector2i(v, 0))
		var data: TileData = source.get_tile_data(Vector2i(v, 0), 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)

	return tile_set


func _paint_tile_variant(image: Image, ox: int, face: Color, top: Color, shadow: Color, accent: Color, accent_dark: Color, v: int) -> void:
	# Base bands — identical to the old single tile.
	_ink(image, Rect2i(ox, 0, TILE_SIZE, TILE_SIZE), face)
	_ink(image, Rect2i(ox, 0, TILE_SIZE, 5), top)
	_ink(image, Rect2i(ox, 5, TILE_SIZE, 2), face.darkened(0.12))
	_ink(image, Rect2i(ox, TILE_SIZE - 6, TILE_SIZE, 6), shadow)
	_ink(image, Rect2i(ox, 0, 1, TILE_SIZE), shadow)
	_ink(image, Rect2i(ox + TILE_SIZE - 1, 0, 1, TILE_SIZE), shadow)
	# 1px top highlight so the band reads as a lit edge.
	_ink(image, Rect2i(ox + 1, 0, TILE_SIZE - 2, 1), top.lightened(0.15))
	# Deterministic speckle in the face band (y 8..24): no RNG, same
	# pixels every run, so replays and screenshots are stable.
	for y in range(8, 25):
		for x in range(2, 30):
			var h: int = (x * 31 + y * 57 + v * 131) % 89
			if h < 5:
				image.set_pixel(ox + x, y, face.lightened(0.10) if h % 2 == 0 else face.darkened(0.10))
	# One feature per variant.
	if v == 0:
		# Tufts sprouting from the top band.
		for tx in [6, 15, 24]:
			_ink(image, Rect2i(ox + tx, 2, 1, 3), accent)
			_ink(image, Rect2i(ox + tx - 1, 4, 3, 1), accent_dark)
	elif v == 1:
		# Diagonal crack + a pebble.
		for i in range(5):
			image.set_pixel(ox + 8 + i, 12 + i, face.darkened(0.35))
		_ink(image, Rect2i(ox + 20, 18, 2, 2), face.darkened(0.20))
	elif v == 2:
		# Glinting crystal / mote.
		_ink(image, Rect2i(ox + 13, 11, 2, 2), accent)
		_ink(image, Rect2i(ox + 13, 11, 1, 1), top.lightened(0.20))
		_ink(image, Rect2i(ox + 22, 19, 1, 1), accent_dark)
	else:
		# Little bloom / star: dark centre, accent arms.
		image.set_pixel(ox + 16, 14, accent_dark)
		image.set_pixel(ox + 15, 14, accent)
		image.set_pixel(ox + 17, 14, accent)
		image.set_pixel(ox + 16, 13, accent)
		image.set_pixel(ox + 16, 15, accent)


func _place_player() -> void:
	if _player == null:
		return
	_player.global_position = _spawn_position


func _ink(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped: Rect2i = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	image.fill_rect(clipped, color)


# ------------------------------------------------------------------- helpers

func _to_rows(value: Variant) -> Array:
	var rows: Array = []
	if typeof(value) != TYPE_ARRAY:
		return rows
	var raw_rows: Array = value as Array
	for entry in raw_rows:
		rows.append(str(entry))
	return rows


func _to_tile(value: Variant, fallback: Vector2i) -> Vector2i:
	if typeof(value) != TYPE_ARRAY:
		return fallback
	var pair: Array = value as Array
	if pair.size() < 2:
		return fallback
	return Vector2i(_safe_int(pair[0], fallback.x), _safe_int(pair[1], fallback.y))


func _to_tiles(value: Variant, fallback: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if typeof(value) != TYPE_ARRAY:
		return fallback
	var raw: Array = value as Array
	for entry in raw:
		result.append(_to_tile(entry, Vector2i(2, 13)))
	if result.is_empty():
		return fallback
	return result


func _tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(
		float(tile.x) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5,
		float(tile.y) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5
	)


func _safe_int(value: Variant, fallback: int) -> int:
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(round(float(value)))
		TYPE_STRING, TYPE_STRING_NAME:
			return str(value).to_int()
		_:
			return fallback


func _safe_float(value: Variant, fallback: float) -> float:
	match typeof(value):
		TYPE_FLOAT:
			return float(value)
		TYPE_INT:
			return float(value)
		TYPE_STRING, TYPE_STRING_NAME:
			return str(value).to_float()
		_:
			return fallback
