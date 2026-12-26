class_name MemorialTag
extends Node3D
## A plaqueta do Memorial desce sobre o caído, com um facho frio no chão, e ele levanta. Só desenho.

const TAG: PackedScene = preload("res://levels/base/props/dog_tag.glb")
const HALO: Shader = preload("res://systems/fx/halo.gdshader")
const TAG_SCALE: float = 5.0
## De onde ela vem e onde para, acima de quem está deitado.
const HIGH: float = 5.6
const LOW: float = 3.5
const POOL: float = 3.4
## Para no fim com a face para a câmera do jogo.
const FRONT: float = PI * 0.25
const TURNS: float = 2.0
## Quadros além do prazo até desistir dele.
const LATE: int = 10
## Depois de ele levantar, em segundos.
const GONE: float = 0.45

var _agent: AgentCube
var _frames: int = 1
var _start: int = 0
var _risen: bool = false
var _tag: Node3D
var _pool: MeshInstance3D = MeshInstance3D.new()
var _light: ShaderMaterial = ShaderMaterial.new()
var _flare: MeshInstance3D
var _lamp: OmniLight3D = OmniLight3D.new()


static func hang_over(agent: AgentCube, frames: int) -> MemorialTag:
	var sign_node: MemorialTag = MemorialTag.new()
	sign_node._agent = agent
	sign_node._frames = maxi(frames, 1)
	agent.get_parent().add_child(sign_node)
	return sign_node


func _ready() -> void:
	name = "MemorialTag"
	_start = SimClock.now()
	_tag = TAG.instantiate() as Node3D
	_tag.scale = Vector3.ONE * TAG_SCALE
	add_child(_tag)
	for node: Node in _tag.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = _steel()
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.shader = HALO
	_light.set_shader_parameter(&"tint", GasFx.TECH)
	_pool.mesh = FxArt.plane()
	_pool.material_override = _light
	_pool.position.y = 0.06
	_pool.scale = Vector3.ONE * POOL
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)
	_flare = FxArt.card(FxArt.FLARE, Color(GasFx.TECH, 0.5))
	add_child(_flare)
	_lamp.light_color = GasFx.TECH
	_lamp.omni_range = 4.0
	add_child(_lamp)
	Sfx.once(self, &"base_toast", -7.0)
	_process(0.0)


func _process(_delta: float) -> void:
	if _risen or not is_instance_valid(_agent):
		return
	global_position = Vector3(_agent.global_position.x, 0.0, _agent.global_position.z)
	var t: float = clampf(float(SimClock.now() - _start) / _frames, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	_tag.position.y = lerpf(HIGH, LOW, eased)
	_tag.rotation.y = FRONT + TAU * TURNS * (eased - 1.0)
	_flare.position = _tag.position
	_flare.scale = Vector3.ONE * lerpf(0.6, 1.5, t)
	_pool.set_instance_shader_parameter(&"strength", 0.7 * eased)
	_lamp.position = _tag.position
	_lamp.light_energy = 2.2 * eased
	var late: bool = SimClock.now() - _start > _frames + LATE
	if late or not _agent.is_down() or not _agent.down_clock.promised:
		_go()


## Aço frio que brilha por dentro: contra o piso claro, a plaqueta de verdade some.
func _steel() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = GasFx.TECH.darkened(0.45)
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = GasFx.TECH
	mat.emission_energy_multiplier = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Ele levantou: a luz abre uma vez e apaga.
func _go() -> void:
	_risen = true
	if not _agent.is_down():
		GasFx.ring(get_parent(), global_position, 2.2, GasFx.TECH)
		Sfx.once(self, &"heal", -4.0)
	var fade: Callable = func(t: float) -> void:
		_pool.set_instance_shader_parameter(&"strength", 0.7 * (1.0 - t))
		_lamp.light_energy = 2.2 * (1.0 - t)
		_tag.scale = Vector3.ONE * TAG_SCALE * maxf(1.0 - t, 0.01)
		_flare.scale = Vector3.ONE * lerpf(1.5, 2.6, t)
		FxArt.erode(_flare, t)
	var tween: Tween = create_tween()
	tween.tween_method(fade, 0.0, 1.0, GONE)
	# O som ainda toca mais um pouco.
	tween.tween_interval(1.5)
	tween.tween_callback(queue_free)
