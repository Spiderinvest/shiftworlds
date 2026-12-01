class_name PlayerController
extends CharacterBody2D

## SHIFTWORLDS hero: run, jump with coyote time + jump buffering, and die
## cleanly so Main can respawn it. The sprite is drawn pixel by pixel in
## _ready() — no external art, no imported textures.

signal died(reason: String)
signal jumped

const SPEED: float = 220.0
const JUMP_VELOCITY: float = -520.0
const GRAVITY: float = 1400.0

## Coyote time: you may still jump this long after walking off a ledge.
const COYOTE_TIME: float = 0.1
## Jump buffer: a jump pressed this long before landing still fires.
const JUMP_BUFFER_TIME: float = 0.1
## Releasing jump early cuts the rise, for chunky variable-height jumps.
const JUMP_CUT: float = 0.45

const TILE_SIZE: int = 32
## Where the level floor ends; below this the player has fallen out of the world.
const FALL_DEATH_Y: float = 660.0

var alive: bool = true
## Lantern cosmetic: the equipped helmet palette ("gold" default).
var lantern: String = "gold"

const LANTERN_PALETTES: Dictionary = {
	"gold": [Color(1.00, 0.80, 0.25), Color(1.00, 0.95, 0.65), Color(0.70, 0.43, 0.09)],
	"violet": [Color(0.62, 0.42, 0.95), Color(0.92, 0.84, 1.00), Color(0.28, 0.15, 0.48)],
	"ember": [Color(1.00, 0.55, 0.15), Color(1.00, 0.85, 0.55), Color(0.65, 0.25, 0.05)],
	"ghost": [Color(0.92, 0.94, 1.00), Color(1.00, 1.00, 1.00), Color(0.55, 0.58, 0.70)],
}

var _coyote: float = 0.0
var _buffer: float = 0.0
var _sprite: Sprite2D = null


func _ready() -> void:
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50.0)
	_sprite = _build_hero_sprite()
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	if not alive:
		return

	# --- horizontal movement ------------------------------------------------
	var direction: float = Input.get_axis("move_left", "move_right")
	velocity.x = direction * SPEED

	# --- gravity + coyote timer --------------------------------------------
	if is_on_floor():
		_coyote = COYOTE_TIME
		if velocity.y > 0.0:
			velocity.y = 0.0
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		velocity.y += GRAVITY * delta

	# --- jump buffer --------------------------------------------------------
	if Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER_TIME
	else:
		_buffer = maxf(_buffer - delta, 0.0)

	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_buffer = 0.0
		_coyote = 0.0
		jumped.emit()

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	move_and_slide()

	# --- facing -------------------------------------------------------------
	if _sprite != null:
		if direction > 0.01:
			_sprite.flip_h = false
		elif direction < -0.01:
			_sprite.flip_h = true

	# --- fell out of the level ---------------------------------------------
	if global_position.y > FALL_DEATH_Y:
		die("fall")


## Instantly puts the hero back on their feet at `pos`.
func respawn(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_coyote = 0.0
	_buffer = 0.0
	alive = true
	visible = true
	set_physics_process(true)


## The tile the hero's centre is standing in.
func get_tile_pos() -> Vector2i:
	return Vector2i(
		floori(global_position.x / float(TILE_SIZE)),
		floori(global_position.y / float(TILE_SIZE))
	)


## Kills the hero once and reports why ("fall", "phase_crash", "chaser", ...).
func die(reason: String) -> void:
	if not alive:
		return
	alive = false
	velocity = Vector2.ZERO
	set_physics_process(false)
	died.emit(reason)


# ------------------------------------------------------------------- the art

## 32x32 hand-built pixels: black dreads, gold helmet, big grin.
## Helmet colours are parameters so set_lantern() can rebuild the sprite
## in another palette; dreads/skin/face never change.
func _build_hero_sprite(helmet: Color = Color(1.00, 0.80, 0.25), helmet_light: Color = Color(1.00, 0.95, 0.65), helmet_dark: Color = Color(0.70, 0.43, 0.09)) -> Sprite2D:
	var image: Image = Image.create_empty(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var skin: Color = Color(0.72, 0.50, 0.34, 1.0)
	var skin_shadow: Color = Color(0.55, 0.35, 0.22, 1.0)
	var hair: Color = Color(0.09, 0.08, 0.10, 1.0)
	var hair_highlight: Color = Color(0.22, 0.20, 0.26, 1.0)
	var gold: Color = helmet
	var gold_light: Color = helmet_light
	var gold_dark: Color = helmet_dark
	var ink: Color = Color(0.07, 0.06, 0.09, 1.0)

	# --- dreads: a solid mass behind the head, with loose strands hanging off
	_ink(image, Rect2i(7, 8, 18, 14), hair)
	_ink(image, Rect2i(5, 10, 3, 12), hair)
	_ink(image, Rect2i(24, 10, 3, 12), hair)
	_ink(image, Rect2i(4, 20, 3, 8), hair)
	_ink(image, Rect2i(25, 20, 3, 8), hair)
	_ink(image, Rect2i(8, 24, 4, 6), hair)
	_ink(image, Rect2i(20, 24, 4, 6), hair)
	_ink(image, Rect2i(6, 13, 2, 4), hair_highlight)
	_ink(image, Rect2i(24, 13, 2, 4), hair_highlight)

	# --- face
	_ink(image, Rect2i(10, 13, 12, 10), skin)
	_ink(image, Rect2i(10, 20, 12, 3), skin_shadow)
	_ink(image, Rect2i(9, 16, 1, 3), skin)
	_ink(image, Rect2i(22, 16, 1, 3), skin)

	# --- eyes, brow, grin — plus glints and cheek light so the face reads
	_ink(image, Rect2i(12, 15, 2, 1), hair)
	_ink(image, Rect2i(18, 15, 2, 1), hair)
	_ink(image, Rect2i(12, 16, 2, 2), ink)
	_ink(image, Rect2i(18, 16, 2, 2), ink)
	_ink(image, Rect2i(12, 16, 1, 1), Color(1.0, 1.0, 1.0, 0.9))
	_ink(image, Rect2i(18, 16, 1, 1), Color(1.0, 1.0, 1.0, 0.9))
	_ink(image, Rect2i(11, 19, 2, 1), skin.lightened(0.15))
	_ink(image, Rect2i(19, 19, 2, 1), skin.lightened(0.15))
	_ink(image, Rect2i(14, 21, 5, 1), Color(0.36, 0.18, 0.12, 1.0))
	_ink(image, Rect2i(5, 16, 1, 2), hair_highlight)
	_ink(image, Rect2i(26, 16, 1, 2), hair_highlight)

	# --- gold helmet: dome, shine, brim, crest, rivets
	_ink(image, Rect2i(8, 9, 16, 4), gold)
	_ink(image, Rect2i(9, 8, 14, 2), gold_light)
	_ink(image, Rect2i(6, 12, 20, 2), gold_dark)
	_ink(image, Rect2i(15, 3, 3, 6), gold)
	_ink(image, Rect2i(16, 2, 1, 2), gold_light)
	_ink(image, Rect2i(9, 10, 1, 1), gold_dark)
	_ink(image, Rect2i(22, 10, 1, 1), gold_dark)

	var texture: ImageTexture = ImageTexture.create_from_image(image)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


## Rebuilds the hero sprite with the named lantern palette.
## Unknown names fall back to gold. Auto-equip only — no picker UI.
func set_lantern(color_name: String) -> void:
	var palette: Array = LANTERN_PALETTES.get(color_name, LANTERN_PALETTES["gold"])
	lantern = color_name if LANTERN_PALETTES.has(color_name) else "gold"
	var was_flipped: bool = _sprite != null and _sprite.flip_h
	if _sprite != null:
		remove_child(_sprite)
		_sprite.free()
		_sprite = null
	_sprite = _build_hero_sprite(palette[0], palette[1], palette[2])
	_sprite.flip_h = was_flipped
	add_child(_sprite)


func _ink(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped: Rect2i = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	image.fill_rect(clipped, color)
