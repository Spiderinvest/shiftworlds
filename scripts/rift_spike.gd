class_name RiftSpike
extends Area2D

## A spike cluster that is deadly ONLY in its own world — ghosted and
## harmless in the other two, exactly like a shard's active/ghost rule.
## Unlike a shard it is never consumed: it stays lethal every time the
## hero walks into it while its world is active.

signal hit

const TILE_SIZE: int = 32
const GHOST_ALPHA: float = 0.35

const OVERWORLD_COLOR: Color = Color(1.00, 0.80, 0.25, 1.0)
const UNDERWORLD_COLOR: Color = Color(0.62, 0.42, 0.95, 1.0)
const VOID_COLOR: Color = Color(1.00, 0.72, 0.00, 1.0)
const BASE_COLOR: Color = Color(0.12, 0.10, 0.14, 1.0)

@export var world: String = "overworld"

var active: bool = true

var _sprite: Sprite2D = null


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	_refresh_look()


## Places the spike and tells it which world it lives in.
func setup(pos: Vector2, world_name: String) -> void:
	position = pos
	world = world_name
	if is_inside_tree():
		_refresh_look()
		set_active(active)


## Gates both the ghost look and whether the hero can be hurt by it.
func set_active(value: bool) -> void:
	active = value
	if not is_inside_tree():
		return
	monitoring = value
	modulate = Color(1.0, 1.0, 1.0, 1.0 if value else GHOST_ALPHA)
	if value:
		# Becoming active while the hero already overlaps us must still hurt.
		call_deferred("_check_overlap")


# ---------------------------------------------------------------------- hit

func _on_body_entered(body: Node2D) -> void:
	if body is PlayerController and (body as PlayerController).alive:
		_try_hit()


func _check_overlap() -> void:
	if not active:
		return
	# STALE-BROADPHASE GUARD (M4 Day 3 battery, 2026-11-16): this runs
	# deferred from set_active, i.e. in idle time. A respawn teleport
	# (Main._on_death) moves the hero in idle time too, so the physics
	# overlap list can still name the PRE-teleport position — the hero
	# standing on this spike at death would be "still overlapping" after
	# respawning at the checkpoint, and one spike touch killed twice.
	# Veto with the real geometry: the hero's 32x32 body vs this 26x20
	# hitbox at +3y, so a hit needs |dx| < 29 and |dy| < 26 right now.
	for body in get_overlapping_bodies():
		if body is PlayerController and (body as PlayerController).alive:
			var hero: PlayerController = body as PlayerController
			var d: Vector2 = hero.global_position - (global_position + Vector2(0, 3))
			if absf(d.x) < 29.0 and absf(d.y) < 26.0:
				_try_hit()
				return


func _try_hit() -> void:
	if not active:
		return
	hit.emit()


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
	var color: Color = OVERWORLD_COLOR
	if world_name == "underworld":
		color = UNDERWORLD_COLOR
	elif world_name == "void":
		color = VOID_COLOR

	var image: Image = Image.create_empty(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Dark base the spikes sit on.
	image.fill_rect(Rect2i(1, 26, 30, 5), BASE_COLOR)
	image.fill_rect(Rect2i(1, 26, 30, 1), BASE_COLOR.lightened(0.25))

	# Three triangles: the middle one tallest.
	var spikes: Array = [
		[Vector2(8, 5), Vector2(2, 27), Vector2(14, 27)],
		[Vector2(16, 1), Vector2(10, 27), Vector2(22, 27)],
		[Vector2(24, 5), Vector2(18, 27), Vector2(30, 27)],
	]
	for tri in spikes:
		_fill_triangle(image, tri[0], tri[1], tri[2], color)

	# Tip glints: one bright pixel just under each apex.
	for tip in [Vector2(8, 5), Vector2(16, 1), Vector2(24, 5)]:
		image.set_pixel(int(tip.x), int(tip.y) + 1, color.lightened(0.35))

	return ImageTexture.create_from_image(image)


func _fill_triangle(image: Image, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	var min_x: int = int(minf(a.x, minf(b.x, c.x)))
	var max_x: int = int(ceilf(maxf(a.x, maxf(b.x, c.x))))
	var min_y: int = int(minf(a.y, minf(b.y, c.y)))
	var max_y: int = int(ceilf(maxf(a.y, maxf(b.y, c.y))))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			if _in_triangle(p, a, b, c):
				# Facet shading: light on the left of the apex, dark on the right.
				var shade: Color = color.lightened(0.12) if p.x < a.x else color.darkened(0.12)
				image.set_pixel(x, y, shade)


func _in_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1: float = _sign(p, a, b)
	var d2: float = _sign(p, b, c)
	var d3: float = _sign(p, c, a)
	var has_neg: bool = (d1 < 0.0) or (d2 < 0.0) or (d3 < 0.0)
	var has_pos: bool = (d1 > 0.0) or (d2 > 0.0) or (d3 > 0.0)
	return not (has_neg and has_pos)


func _sign(p1: Vector2, p2: Vector2, p3: Vector2) -> float:
	return (p1.x - p3.x) * (p2.y - p3.y) - (p2.x - p3.x) * (p1.y - p3.y)
