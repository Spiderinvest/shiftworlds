class_name RiftGate
extends Area2D

## The exit. Always reachable and always open — in the Overworld.
## Touching it emits entered and Main takes it from there (win screen,
## best-time save).
##
## BUILD-BOX FIX (parent, 2026-11-11): as returned, the gate fired in
## either world. The Underworld floor runs the full width, so the player
## could walk straight to it in the Underworld and win in ~4s without
## ever shifting back — the whole level collapses. The gate now only
## opens while the Overworld is active ("shift back to finish").

signal entered

const TILE_SIZE: int = 32

@export var world_manager_path: NodePath = NodePath("../WorldManager")

var _sprite: Sprite2D = null
var _time: float = 0.0
var _used: bool = false
var _world: WorldManager = null


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	_world = get_node_or_null(world_manager_path) as WorldManager
	if _world != null:
		_world.world_changed.connect(_on_world_changed)
	_sprite = _build_sprite()
	add_child(_sprite)


func _process(delta: float) -> void:
	_time += delta
	if _sprite == null or _used:
		return
	_sprite.scale = Vector2.ONE * (1.0 + sin(_time * 3.0) * 0.05)
	_sprite.modulate.a = 0.85 + 0.15 * sin(_time * 4.0)


func _on_body_entered(body: Node2D) -> void:
	if _used:
		return
	if not body is PlayerController:
		return
	# The gate only opens in the Overworld. (If no WorldManager is
	# found, fall back to firing — the gate must never be dead.)
	if _world != null and _world.is_underworld:
		return
	_used = true
	# Inside the body_entered signal the physics server blocks direct
	# monitoring changes; defer it (was a console ERROR on every win).
	set_deferred("monitoring", false)
	entered.emit()


## The player can shift into the Overworld while ALREADY standing in the
## gate (body_entered only fires on entry, not on continued overlap), so
## re-check whenever the world flips back to the Overworld.
func _on_world_changed(world_name: String) -> void:
	if world_name != "overworld":
		return
	call_deferred("_check_overlap")


func _check_overlap() -> void:
	if _used:
		return
	if _world != null and _world.is_underworld:
		return
	for body in get_overlapping_bodies():
		if body is PlayerController:
			_used = true
			monitoring = false
			entered.emit()
			return


# ------------------------------------------------------------------- the art

## 32x32 rift: a gold ring around a violet portal with a bright heart.
func _build_sprite() -> Sprite2D:
	var image: Image = Image.create_empty(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var gold: Color = Color(1.00, 0.82, 0.28, 1.0)
	var gold_light: Color = Color(1.00, 0.96, 0.72, 1.0)
	var violet: Color = Color(0.62, 0.40, 0.96, 0.92)
	var violet_deep: Color = Color(0.30, 0.14, 0.52, 1.0)
	var heart: Color = Color(0.88, 0.78, 1.00, 0.95)

	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var dx: float = float(x) - 15.5
			var dy: float = float(y) - 15.5
			var r: float = sqrt(dx * dx + dy * dy)
			if r <= 3.0:
				image.set_pixel(x, y, heart)
			elif r <= 7.5:
				image.set_pixel(x, y, violet)
			elif r <= 9.5:
				image.set_pixel(x, y, violet_deep)
			elif r <= 10.5:
				image.set_pixel(x, y, gold_light)
			elif r <= 12.5:
				image.set_pixel(x, y, gold)

	# Chunky corner sparks.
	_paint(image, Rect2i(15, 0, 2, 2), gold_light)
	_paint(image, Rect2i(15, 30, 2, 2), gold_light)
	_paint(image, Rect2i(0, 15, 2, 2), gold_light)
	_paint(image, Rect2i(30, 15, 2, 2), gold_light)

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
