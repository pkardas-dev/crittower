class_name ParticlePool
extends Node2D
## Pooled one-shot hit sparks (CPUParticles2D works on the Compatibility renderer).

const POOL_SIZE: int = 32

var _emitters: Array[CPUParticles2D] = []
var _next: int = 0


func _ready() -> void:
	z_index = 50
	for i: int in range(POOL_SIZE):
		var p := CPUParticles2D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = 16
		p.lifetime = 0.4
		p.explosiveness = 1.0
		p.direction = Vector2(0, -1)
		p.spread = 180.0
		p.initial_velocity_min = 250.0
		p.initial_velocity_max = 750.0
		p.gravity = Vector2(0, 1600)
		p.damping_min = 200.0
		p.damping_max = 400.0
		p.scale_amount_min = 6.0
		p.scale_amount_max = 14.0
		p.local_coords = false
		add_child(p)
		_emitters.append(p)


func burst(pos: Vector2, color: Color, speed_mult: float = 1.0) -> void:
	var p: CPUParticles2D = _emitters[_next]
	_next = (_next + 1) % POOL_SIZE
	p.global_position = pos
	p.color = color
	p.speed_scale = 1.0
	p.initial_velocity_max = 750.0 * speed_mult
	p.restart()
