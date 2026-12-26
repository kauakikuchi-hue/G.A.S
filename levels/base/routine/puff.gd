class_name Puff
extends RefCounted
## Nuvens da base: poeira, fumaça de charuto e vapor, com a fumaça do jogo (systems/fx).

const PAINT: Shader = preload("res://systems/fx/puff_particle.gdshader")

static var _ink: ShaderMaterial


## Troca a malha destas partículas por uma nuvem de `size` metros, que o ruído desfaz com a idade.
static func dress(spray: CPUParticles3D, size: float, tint: Color) -> void:
	if _ink == null:
		_ink = ShaderMaterial.new()
		_ink.shader = PAINT
		_ink.set_shader_parameter(&"noise", FxNoise.swell())
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = _ink
	spray.mesh = quad
	spray.color = tint
	# O giro sorteado escolhe o desenho de cada uma.
	spray.angle_min = 0.0
	spray.angle_max = 360.0
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
