class_name EnemyCord
extends RefCounted
## O tendão que liga dois corpos: a proteção do Suporte e a prisão do Controlador.

const LOOK: Shader = preload("res://enemies/fx/cord.gdshader")
const TICK: float = 1.0 / 60.0


static func make(color: Color) -> MeshInstance3D:
	var cord: MeshInstance3D = FxArt.stroke(LOOK, color)
	cord.extra_cull_margin = 2.0
	cord.top_level = true
	cord.visible = false
	return cord


## Liga os dois pontos; o pulso corre de `from` para `to`.
static func tie(cord: MeshInstance3D, from: Vector3, to: Vector3, pull: float = 1.0) -> void:
	cord.visible = FxArt.stretch(cord, to, from, 1.0)
	cord.set_instance_shader_parameter(&"length_m", from.distance_to(to))
	cord.set_instance_shader_parameter(&"age", SimClock.now() * TICK)
	cord.set_instance_shader_parameter(&"pull", pull)
