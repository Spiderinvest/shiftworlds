class_name MovingPlatform
extends AnimatableBody2D

## A chunky ride that shuttles between tile waypoints, carries the player, and
## only exists in one world at a time (ghosted and non-solid in the others).

@export var waypoints: Array[Vector2] = []
@export var speed: float = 40.0
@export var wait_time: float = 0.5
@export var platform_world: String = "overworld"
@export var float_bob: float = 0.0

const TILE_SIZE: int = 32
const PLATFORM_WIDTH: float = 96.0
const PLATFORM_HEIGHT: float = 16.0
const BOB_PERIOD: float = 1.2
const GHOST_ALPHA: float = 0.35

var _world_points: Array[Vector2] = []
var _target_index: int = 1
var _direction: int = 1
var _wait_left: float = 0.0
var _bob_time: float = 0.0
var _active: bool = true

var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null


func _ready() -> void:
	# sync_to_physics = FALSE on purpose (verified in Godot 4.7.2): with
	# sync_to_physics = true the physics server moves the BODY by
	# constant_linear_velocity but never writes the new transform back to
	# the node — global_position reads the spawn position forever, so the
	# arrival check never fires and the platform sails past its waypoint
	# without ever ping-ponging. With sync_to_physics = false the script
	# moves the node directly AND sets constant_linear_velocity to the
	# same velocity, which is what the server uses to carry a rider.
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	_build_shape()
	_build_sprite()
	_build_points()

	if not _world_points.is_empty():
		global_position = _world_points[0]
	_target_index = 1 if _world_points.size() > 1 else 0
	_direction = 1
	_wait_left = 0.0
	_update_bob(0.0)


func _physics_process(delta: float) -> void:
	_update_bob(delta)

	if _world_points.size() < 2:
		constant_linear_velocity = Vector2.ZERO
		return
	if _wait_left > 0.0:
		_wait_left = maxf(_wait_left - delta, 0.0)
		constant_linear_velocity = Vector2.ZERO
		return

	var base: Vector2 = _world_points[_target_index]
	var target: Vector2 = base + Vector2(0.0, _current_bob_offset())
	var to_target: Vector2 = target - global_position
	var distance: float = to_target.length()
	var step: float = speed * delta

	if distance <= step or is_zero_approx(distance):
		global_position = target
		constant_linear_velocity = Vector2.ZERO
		_wait_left = wait_time
		_advance_target()
		return

	var direction_vec: Vector2 = to_target / distance
	var motion: Vector2 = direction_vec * step
	global_position += motion
	constant_linear_velocity = motion / delta


func set_active(value: bool) -> void:
	_active = value
	if _collision != null:
		_collision.set_deferred("disabled", not value)
	modulate = Color(1.0, 1.0, 1.0, 1.0 if value else GHOST_ALPHA)


# ----------------------------------------------------------------- internals

func _build_points() -> void:
	_world_points.clear()
	for point in waypoints:
		var tile: Vector2 = point
		_world_points.append(Vector2(
			tile.x * float(TILE_SIZE) + float(TILE_SIZE) * 0.5,
			tile.y * float(TILE_SIZE) + float(TILE_SIZE) * 0.5
		))


func _advance_target() -> void:
	if _world_points.size() < 2:
		return
	var next_index: int = _target_index + _direction
	if next_index < 0 or next_index >= _world_points.size():
		_direction *= -1
		next_index = clampi(_target_index + _direction, 0, _world_points.size() - 1)
	_target_index = next_index


func _current_bob_offset() -> float:
	if float_bob <= 0.0:
		return 0.0
	return sin((_bob_time / BOB_PERIOD) * TAU) * float_bob


func _update_bob(delta: float) -> void:
	if float_bob <= 0.0:
		return
	_bob_time += delta
	# Keep the platform glued to its path's bobbed position between moves.
	if _world_points.size() < 2 or _wait_left > 0.0:
		# BUILD-BOX FIX (Q14 battery, 2026-11-11): during a dwell the
		# platform waits AT the waypoint it just arrived at. _advance_target()
		# already moved _target_index to the NEXT waypoint and flipped
		# _direction, so the arrival waypoint is _target_index - _direction.
		# Using _target_index here teleported the float platform to the far
		# end on every dwell (probe: x snapped 880 -> 656 -> 880 every 0.5s
		# and it never travelled back at all).
		var base_index: int = clampi(_target_index - _direction, 0, maxi(_world_points.size() - 1, 0))
		if not _world_points.is_empty():
			var base: Vector2 = _world_points[base_index]
			global_position = Vector2(base.x, base.y + _current_bob_offset())


func _build_shape() -> void:
	_collision = CollisionShape2D.new()
	_collision.name = "CollisionShape2D"
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(PLATFORM_WIDTH, PLATFORM_HEIGHT)
	_collision.shape = shape
	add_child(_collision)


func _build_sprite() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = _make_texture()
	add_child(_sprite)


func _make_texture() -> ImageTexture:
	var width: int = int(PLATFORM_WIDTH)
	var height: int = int(PLATFORM_HEIGHT)
	var image: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var face: Color = Color(0.96, 0.74, 0.24, 1.0)
	var top: Color = Color(1.00, 0.93, 0.62, 1.0)
	var rim: Color = Color(0.63, 0.38, 0.10, 1.0)

	if platform_world == "underworld":
		face = Color(0.34, 0.20, 0.54, 1.0)
		top = Color(0.64, 0.46, 0.94, 1.0)
		rim = Color(0.15, 0.08, 0.26, 1.0)
	elif platform_world == "void":
		face = Color(0.08, 0.07, 0.10, 1.0)
		top = Color(1.00, 0.80, 0.25, 1.0)
		rim = Color(0.00, 0.00, 0.00, 1.0)

	_paint(image, Rect2i(0, 0, width, height), face)
	_paint(image, Rect2i(0, 0, width, 4), top)
	_paint(image, Rect2i(0, height - 3, width, 3), rim)
	_paint(image, Rect2i(0, 0, 1, height), rim)
	_paint(image, Rect2i(width - 1, 0, 1, height), rim)

	# Chunky rivets along the top edge.
	for x in [10, 30, 50, 70, 86]:
		_paint(image, Rect2i(x, 2, 2, 2), rim.lightened(0.15))

	return ImageTexture.create_from_image(image)


func _paint(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped: Rect2i = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	image.fill_rect(clipped, color)
