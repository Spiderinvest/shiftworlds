class_name TimedGate
extends StaticBody2D

## A 2-tile-tall portcullis that opens only in one world, for a short window.
## It never crushes the player: if the timer runs out while someone is inside,
## it blinks and stays passable until they step clear.

signal window_opened
signal tick
signal window_closed

@export var open_world: String = "void"
@export var window: float = 3.0

const TILE_SIZE: int = 32
const GATE_WIDTH: int = 32
const GATE_HEIGHT: int = 64
const GHOST_ALPHA: float = 0.35

var _open: bool = false
var _time_left: float = 0.0
var _last_whole: int = -1
var _blink_waiting: bool = false
var _blink_time: float = 0.0
var _player_inside: bool = false

var _sprite: Sprite2D = null
var _collision: CollisionShape2D = null
var _pip_holder: Node2D = null
var _area: Area2D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build_collision()
	_build_area()
	_build_visuals()
	_apply_closed()


func _process(delta: float) -> void:
	if _open:
		_time_left = maxf(_time_left - delta, 0.0)
		var whole: int = int(ceil(_time_left))
		if whole != _last_whole:
			_last_whole = whole
			if whole > 0:
				tick.emit()
		_update_pips(whole)
		if _time_left <= 0.0:
			_open = false
			_time_left = 0.0
			if _player_inside:
				_blink_waiting = true
			else:
				_apply_closed()
				window_closed.emit()
	elif _blink_waiting:
		_blink_time += delta
		var blink_on: bool = int(floor(_blink_time * 8.0)) % 2 == 0
		if _sprite != null:
			_sprite.modulate.a = 0.2 if blink_on else 0.5
		if not _player_inside:
			_blink_waiting = false
			_apply_closed()
			window_closed.emit()


func on_world_changed(world_name: String) -> void:
	if world_name == open_world:
		_open_window()
	else:
		_close_immediately()


# --------------------------------------------------------------- window

func _open_window() -> void:
	_open = true
	_blink_waiting = false
	_time_left = window
	_last_whole = int(ceil(_time_left))
	_apply_open()
	window_opened.emit()
	if _last_whole > 0:
		tick.emit()
	_update_pips(_last_whole)


func _close_immediately() -> void:
	if not _open and not _blink_waiting:
		_apply_closed()
		return
	_open = false
	_blink_waiting = false
	_time_left = 0.0
	_apply_closed()
	window_closed.emit()


func _apply_open() -> void:
	if _collision != null:
		_collision.set_deferred("disabled", true)
	if _sprite != null:
		_sprite.position = Vector2(0.0, -48.0)
		_sprite.modulate = Color(1.0, 1.0, 1.0, GHOST_ALPHA)
	if _pip_holder != null:
		_pip_holder.visible = true


func _apply_closed() -> void:
	if _collision != null:
		_collision.set_deferred("disabled", false)
	if _sprite != null:
		_sprite.position = Vector2.ZERO
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _pip_holder != null:
		_pip_holder.visible = false
		_clear_pips()


# ---------------------------------------------------------------- visuals

func _build_collision() -> void:
	_collision = CollisionShape2D.new()
	_collision.name = "CollisionShape2D"
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(float(GATE_WIDTH), float(GATE_HEIGHT))
	_collision.shape = shape
	add_child(_collision)


func _build_area() -> void:
	_area = Area2D.new()
	_area.name = "PlayerSense"
	_area.collision_layer = 0
	_area.collision_mask = 1
	var sense_shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(float(GATE_WIDTH - 4), float(GATE_HEIGHT - 4))
	sense_shape.shape = rect
	_area.add_child(sense_shape)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area)


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = _make_portcullis_texture()
	add_child(_sprite)

	_pip_holder = Node2D.new()
	_pip_holder.name = "Pips"
	_pip_holder.position = Vector2(0.0, -38.0)
	_pip_holder.visible = false
	add_child(_pip_holder)


func _make_portcullis_texture() -> ImageTexture:
	var image: Image = Image.create_empty(GATE_WIDTH, GATE_HEIGHT, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var bar: Color = Color(1.00, 0.82, 0.28, 1.0)
	var bar_light: Color = Color(1.00, 0.95, 0.70, 1.0)
	var bar_dark: Color = Color(0.65, 0.40, 0.08, 1.0)
	var shadow: Color = Color(0.10, 0.06, 0.02, 0.85)

	# Solid frame and vertical bars.
	_paint(image, Rect2i(0, 0, GATE_WIDTH, GATE_HEIGHT), shadow)
	for x in [3, 10, 17, 24]:
		_paint(image, Rect2i(x, 1, 4, GATE_HEIGHT - 2), bar)
		_paint(image, Rect2i(x, 1, 1, GATE_HEIGHT - 2), bar_light)
		_paint(image, Rect2i(x + 3, 1, 1, GATE_HEIGHT - 2), bar_dark)
	# Horizontal crossbars.
	for y in [6, 22, 38, 54]:
		_paint(image, Rect2i(1, y, GATE_WIDTH - 2, 3), bar_dark)
		_paint(image, Rect2i(1, y, GATE_WIDTH - 2, 1), bar_light)

	return ImageTexture.create_from_image(image)


func _update_pips(whole_seconds: int) -> void:
	if _pip_holder == null:
		return
	_clear_pips()
	if whole_seconds <= 0 or not _pip_holder.visible:
		return
	var count: int = clampi(whole_seconds, 0, 10)
	var spacing: float = 8.0
	var start_x: float = -0.5 * float(count - 1) * spacing
	for i in count:
		var pip: ColorRect = ColorRect.new()
		pip.size = Vector2(6.0, 6.0)
		pip.position = Vector2(start_x + float(i) * spacing - 3.0, -3.0)
		pip.color = Color(1.0, 0.92, 0.55, 1.0)
		_pip_holder.add_child(pip)


func _clear_pips() -> void:
	if _pip_holder == null:
		return
	for child in _pip_holder.get_children():
		child.queue_free()


func _paint(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped: Rect2i = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	image.fill_rect(clipped, color)


# --------------------------------------------------------------- overlap

func _on_body_entered(body: Node2D) -> void:
	if body is PlayerController:
		_player_inside = true


func _on_body_exited(body: Node2D) -> void:
	if body is PlayerController:
		_player_inside = false
