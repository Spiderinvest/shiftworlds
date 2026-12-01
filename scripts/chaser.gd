class_name Chaser
extends Area2D

## The shadow that hunts you in the Underworld. Regular chasers wake on the
## first shift, drift toward the hero while the Underworld is active, freeze in
## the Overworld and give up after 3 seconds of light. Crossing chasers patrol
## across worlds on a timed rhythm and never freeze or fade.

signal caught
signal cross_telegraph

const SPEED: float = 60.0
const TILE_SIZE: int = 32
const LINGER_TIME: float = 3.0
const FADE_TIME: float = 0.45
const FROZEN_ALPHA: float = 0.55
const CATCH_COOLDOWN: float = 0.6

@export var player_path: NodePath = NodePath("../Player")
@export var crossing: bool = false
@export var cross_interval: float = 6.0
@export var telegraph_time: float = 1.0
@export var cross_worlds: Array[String] = ["overworld", "underworld"]
@export var wake_x: int = 0

## False until the hero's first shift (or wake_x) wakes it up.
var is_active: bool = false
var current_world: String = "underworld"

var _player: PlayerController = null
var _sprite: Sprite2D = null
var _spawn_position: Vector2 = Vector2.ZERO
var _frozen: bool = false
var _frozen_time: float = 0.0
var _caught_cooldown: float = 0.0
var _fading: bool = false
var _time: float = 0.0

var _cross_timer: float = 0.0
var _telegraphed: bool = false
var _flash_time: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	monitoring = false
	visible = false
	_spawn_position = position
	_player = get_node_or_null(player_path) as PlayerController
	if crossing and not cross_worlds.is_empty():
		current_world = cross_worlds[0]
	body_entered.connect(_on_body_entered)
	_sprite = _build_sprite()
	add_child(_sprite)


func _process(delta: float) -> void:
	_time += delta
	if _sprite != null:
		_sprite.position.y = sin(_time * 3.0) * 1.5

	if _caught_cooldown > 0.0:
		_caught_cooldown -= delta

	if crossing:
		_process_crossing(delta)
		return

	if not is_active or _fading:
		return

	if _frozen:
		_frozen_time += delta
		if _frozen_time >= LINGER_TIME:
			fade_out()
		return

	_drift_toward_player(delta)


# ------------------------------------------------------------------ public

## Wakes the chaser up (or thaws it after a shift back into the Underworld).
func activate() -> void:
	if crossing:
		if wake_x == 0:
			_wake_crossing()
		return
	if _fading:
		return
	is_active = true
	_frozen = false
	_frozen_time = 0.0
	visible = true
	monitoring = true
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	set_process(true)
	call_deferred("_check_overlap")


## Stops it dead while the Overworld is active and starts the 3s give-up clock.
func freeze() -> void:
	if crossing:
		return
	if not is_active or _fading or _frozen:
		return
	_frozen = true
	_frozen_time = 0.0
	monitoring = false
	modulate = Color(1.0, 1.0, 1.0, FROZEN_ALPHA)


## Fades the shadow away and removes it from the level for good.
func fade_out() -> void:
	if crossing:
		return
	if _fading:
		return
	_fading = true
	is_active = false
	monitoring = false

	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)


## Matches a crossing chaser's solidity/visibility to the active world.
func sync_to_world(active_world: String) -> void:
	if not crossing:
		return
	var matched: bool = current_world == active_world
	monitoring = is_active and matched
	if matched:
		modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		modulate = Color(1.0, 1.0, 1.0, FROZEN_ALPHA)


# --------------------------------------------------------------- crossing

func _process_crossing(delta: float) -> void:
	# Wake rule.
	if not is_active:
		if wake_x > 0:
			if _player != null and is_instance_valid(_player):
				if _player.get_tile_pos().x >= wake_x:
					_wake_crossing()
			return
		else:
			return

	if _flash_time > 0.0:
		_flash_time = maxf(_flash_time - delta, 0.0)
		_apply_flash()
	else:
		# sync_to_world owns steady-state modulate; keep current tint intact.
		pass

	_drift_toward_player(delta)

	_cross_timer += delta
	var telegraph_at: float = maxf(cross_interval - telegraph_time, 0.0)
	if not _telegraphed and _cross_timer >= telegraph_at:
		_telegraphed = true
		_flash_time = telegraph_time
		cross_telegraph.emit()
	if _cross_timer >= cross_interval:
		_cross_timer = 0.0
		_telegraphed = false
		_flash_time = 0.0
		_advance_cross_world()


func _wake_crossing() -> void:
	is_active = true
	visible = true
	_cross_timer = 0.0
	_telegraphed = false
	_flash_time = 0.0
	# Main will call sync_to_world on the next world change; start ghosted.
	monitoring = false
	modulate = Color(1.0, 1.0, 1.0, FROZEN_ALPHA)


func _advance_cross_world() -> void:
	if cross_worlds.is_empty():
		return
	var index: int = cross_worlds.find(current_world)
	if index == -1:
		index = 0
	current_world = cross_worlds[(index + 1) % cross_worlds.size()]
	# Main will sync visibility/monitoring on its next world_changed, but keep
	# state coherent immediately if we happen to be in the matching world.
	if _player != null and _player.has_method("get_tile_pos"):
		pass


func _apply_flash() -> void:
	if _sprite == null:
		return
	var blink_on: bool = int(floor(_time * 16.0)) % 2 == 0
	var tint: Color = Color(1.0, 0.85, 0.2, 1.0) if blink_on else Color(1.0, 0.25, 0.2, 1.0)
	_sprite.modulate = tint


# ---------------------------------------------------------------- behaviour

func _drift_toward_player(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or not _player.alive:
		return
	var to_player: Vector2 = _player.global_position - global_position
	if to_player.length() < 1.0:
		return
	global_position += to_player.normalized() * SPEED * delta


func _on_body_entered(body: Node2D) -> void:
	if not is_active or _fading or _frozen:
		return
	if _caught_cooldown > 0.0:
		return
	if not body is PlayerController:
		return
	var hero: PlayerController = body as PlayerController
	if not hero.alive:
		return
	_caught_cooldown = CATCH_COOLDOWN
	caught.emit()


func _check_overlap() -> void:
	if not is_active or _fading or _frozen or _caught_cooldown > 0.0:
		return
	for body in get_overlapping_bodies():
		if body is PlayerController:
			_caught_cooldown = CATCH_COOLDOWN
			caught.emit()
			return


# ------------------------------------------------------------------- the art

## 32x32 shadow blob: deep violet core, glowing rim, two bright eyes, wisps.
func _build_sprite() -> Sprite2D:
	var image: Image = Image.create_empty(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var core: Color = Color(0.10, 0.05, 0.18, 1.0)
	var body: Color = Color(0.22, 0.12, 0.38, 1.0)
	var rim: Color = Color(0.56, 0.34, 0.92, 1.0)
	var eye: Color = Color(1.00, 0.92, 0.55, 1.0)
	var ink: Color = Color(0.08, 0.04, 0.10, 1.0)

	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var dx: float = (float(x) - 15.5) / 12.0
			var dy: float = (float(y) - 14.0) / 10.0
			var d: float = dx * dx + dy * dy
			if d <= 0.55:
				image.set_pixel(x, y, core)
			elif d <= 1.0:
				image.set_pixel(x, y, body)
			elif d <= 1.4:
				image.set_pixel(x, y, rim)

	# Ragged wisps trailing off the bottom.
	_paint(image, Rect2i(6, 24, 3, 5), body)
	_paint(image, Rect2i(12, 25, 3, 6), body)
	_paint(image, Rect2i(18, 25, 3, 5), body)
	_paint(image, Rect2i(24, 24, 3, 4), body)

	# Eyes with pinprick pupils.
	_paint(image, Rect2i(10, 13, 3, 3), eye)
	_paint(image, Rect2i(19, 13, 3, 3), eye)
	_paint(image, Rect2i(11, 14, 1, 1), ink)
	_paint(image, Rect2i(20, 14, 1, 1), ink)
	# Top rim highlight so the blob reads round, not flat.
	_paint(image, Rect2i(11, 4, 10, 1), rim.lightened(0.25))
	_paint(image, Rect2i(13, 3, 6, 1), Color(1.0, 1.0, 1.0, 0.35))

	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func _paint(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped: Rect2i = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	image.fill_rect(clipped, color)
