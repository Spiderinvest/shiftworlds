class_name Shard
extends Area2D

## A collectible world-shard. Each shard belongs to one world; while the other
## world is active it sits there as a 35% ghost and cannot be picked up.
## There is no audio yet, so collection only emits the signal — Main turns it
## into sound in P3.

signal collected(shard: Shard)

const TILE_SIZE: int = 32
const BOB_HEIGHT: float = 4.0
const BOB_SPEED: float = 2.4
const SPIN_SPEED: float = 2.2
const GHOST_ALPHA: float = 0.35
const POP_TIME: float = 0.18

const OVERWORLD_BODY: Color = Color(1.00, 0.80, 0.25, 1.0)
const OVERWORLD_CORE: Color = Color(1.00, 0.97, 0.72, 1.0)
const OVERWORLD_RIM: Color = Color(0.70, 0.43, 0.09, 1.0)

const UNDERWORLD_BODY: Color = Color(0.62, 0.42, 0.95, 1.0)
const UNDERWORLD_CORE: Color = Color(0.92, 0.84, 1.00, 1.0)
const UNDERWORLD_RIM: Color = Color(0.28, 0.15, 0.48, 1.0)

const LANTERN_BODY: Color = Color(0.35, 0.85, 1.0, 1.0)
const LANTERN_CORE: Color = Color(0.85, 0.97, 1.0, 1.0)
const LANTERN_RIM: Color = Color(0.10, 0.35, 0.55, 1.0)

@export var world: String = "overworld"
@export var lantern: bool = false

var active: bool = true

var _sprite: Sprite2D = null
var _time: float = 0.0
var _taken: bool = false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	_refresh_look()


func _process(delta: float) -> void:
	if _taken:
		return
	_time += delta
	if _sprite == null:
		return
	# Bob up and down, and spin by squeezing the diamond on its X axis.
	_sprite.position.y = sin(_time * BOB_SPEED) * BOB_HEIGHT
	_sprite.scale.x = cos(_time * SPIN_SPEED)


## Places the shard and tells it which world it lives in.
func setup(pos: Vector2, world_name: String) -> void:
	position = pos
	world = world_name
	if is_inside_tree():
		_refresh_look()
		set_active(active)


## Gates both the ghost look and whether the hero can pick it up.
func set_active(value: bool) -> void:
	active = value
	if not is_inside_tree() or _taken:
		return
	monitoring = value
	modulate = Color(1.0, 1.0, 1.0, 1.0 if value else GHOST_ALPHA)
	if value:
		# Becoming active while the hero already overlaps us must still collect.
		call_deferred("_check_overlap")


# ---------------------------------------------------------------- collecting

func _on_body_entered(body: Node2D) -> void:
	if body is PlayerController:
		_try_collect()


func _check_overlap() -> void:
	if _taken or not active:
		return
	# STALE-BROADPHASE GUARD (M4 Day 3 battery, 2026-11-16): same hazard
	# as RiftSpike._check_overlap — this runs deferred from set_active,
	# and a respawn teleport moves the hero in idle time, so the physics
	# overlap list can still name the pre-teleport position. Only collect
	# when the hero's 32x32 body really overlaps this 26x26 pickup now.
	for body in get_overlapping_bodies():
		if body is PlayerController:
			var hero: PlayerController = body as PlayerController
			var d: Vector2 = hero.global_position - global_position
			if absf(d.x) < 29.0 and absf(d.y) < 29.0:
				_try_collect()
				return


func _try_collect() -> void:
	if _taken or not active:
		return
	_taken = true
	collected.emit(self)
	set_deferred("monitoring", false)

	if _sprite == null:
		visible = false
		return

	var pop: Tween = create_tween()
	pop.set_parallel(true)
	pop.tween_property(_sprite, "scale", Vector2.ZERO, POP_TIME)
	pop.tween_property(_sprite, "modulate:a", 0.0, POP_TIME)
	pop.set_parallel(false)
	pop.tween_callback(_hide_after_pop)


func _hide_after_pop() -> void:
	visible = false


# ------------------------------------------------------------------- the art

func _refresh_look() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sprite)
	_sprite.texture = _make_texture(world)
	_sprite.scale = Vector2.ONE
	_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _make_texture(world_name: String) -> ImageTexture:
	var body: Color = OVERWORLD_BODY
	var core: Color = OVERWORLD_CORE
	var rim: Color = OVERWORLD_RIM
	if lantern:
		body = LANTERN_BODY
		core = LANTERN_CORE
		rim = LANTERN_RIM
	elif world_name == "underworld":
		body = UNDERWORLD_BODY
		core = UNDERWORLD_CORE
		rim = UNDERWORLD_RIM
	elif world_name == "void":
		body = Color(0.85, 0.65, 0.15)
		core = Color(1.0, 0.95, 0.65)
		rim = Color(0.05, 0.04, 0.08)

	var image: Image = Image.create_empty(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var center: float = float(TILE_SIZE) * 0.5 - 0.5
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var distance: float = absf(float(x) - center) + absf(float(y) - center)
			if distance <= 7.5:
				image.set_pixel(x, y, core if distance < 3.5 else body)
			elif distance <= 9.5:
				image.set_pixel(x, y, rim)

	# Chunky glints so the gem reads at 32x32 — plus a bright core.
	_paint(image, Rect2i(12, 9, 2, 2), Color(1.0, 1.0, 1.0, 0.95))
	_paint(image, Rect2i(10, 12, 1, 2), Color(1.0, 1.0, 1.0, 0.7))
	_paint(image, Rect2i(15, 15, 2, 2), Color(1.0, 1.0, 1.0, 0.5))
	_paint(image, Rect2i(19, 18, 1, 1), Color(1.0, 1.0, 1.0, 0.7))

	return ImageTexture.create_from_image(image)


func _paint(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped: Rect2i = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	image.fill_rect(clipped, color)
