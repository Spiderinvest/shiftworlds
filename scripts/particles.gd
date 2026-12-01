class_name Particles
extends Node2D

var _tex: ImageTexture = null


func _ready() -> void:
	var img: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_tex = ImageTexture.create_from_image(img)


func burst(pos: Vector2, color: Color, count: int, speed: float, lifetime: float, gravity: float) -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 6.0
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.initial_velocity_min = speed
	p.initial_velocity_max = speed
	p.gravity = Vector2(0.0, gravity)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	p.color = color
	p.texture = _tex
	add_child(p)
	p.emitting = true
	var t: SceneTreeTimer = get_tree().create_timer(lifetime + 0.1)
	t.timeout.connect(p.queue_free)
