class_name WaterGrid
extends RefCounted
## A conta das ondas na placa de vídeo. Tudo aqui roda na linha de desenho. Sem placa que faça
## contas (testes sem tela, celular antigo), a água só fica sem ondas.

const CODE: RDShaderFile = preload("res://levels/bunker/surface/ondas.glsl")
## Pontos de cada lado da grade.
const SIDE: int = 512
const GROUP: int = 8

## O que a água lê.
var picture: Texture2DRD = Texture2DRD.new()

var _solid: ImageTexture
var _map: Vector2
var _device: RenderingDevice
var _shader: RID
var _pipeline: RID
var _sampler: RID
var _heights: Array[RID] = []
## Um por sentido: lê de uma e escreve na outra.
var _sets: Array[RID] = []
var _turn: int = 0


static func works() -> bool:
	return RenderingServer.get_rendering_device() != null


## `solid` é claro onde há parede; `map` é o tamanho do andar em pontos da grade.
func _init(solid: Image, map: Vector2) -> void:
	_solid = ImageTexture.create_from_image(solid)
	_map = map
	RenderingServer.call_on_render_thread(_build)


## Um passo, com as pancadas dele: meio em x e y, raio e força.
func advance(drops: PackedVector4Array, focus: Vector2) -> void:
	RenderingServer.call_on_render_thread(_advance.bind(drops, focus))


func clear() -> void:
	picture.texture_rd_rid = RID()
	RenderingServer.call_on_render_thread(_clear)


func _build() -> void:
	_device = RenderingServer.get_rendering_device()
	_shader = _device.shader_create_from_spirv(CODE.get_spirv())
	_pipeline = _device.compute_pipeline_create(_shader)
	_sampler = _device.sampler_create(RDSamplerState.new())
	var format: RDTextureFormat = RDTextureFormat.new()
	format.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.width = SIDE
	format.height = SIDE
	format.usage_bits = (
		RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
		| RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	)
	for i: int in 2:
		var made: RID = _device.texture_create(format, RDTextureView.new())
		_device.texture_clear(made, Color(0.0, 0.0, 0.0, 0.0), 0, 1, 0, 1)
		_heights.append(made)
	for i: int in 2:
		var parts: Array[RDUniform] = [
			_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 0, [_heights[i]]),
			_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 1, [_heights[1 - i]]),
			_uniform(
				RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,
				2,
				[_sampler, RenderingServer.texture_get_rd_texture(_solid.get_rid())]
			),
		]
		_sets.append(_device.uniform_set_create(parts, _shader, 0))


func _uniform(kind: RenderingDevice.UniformType, binding: int, ids: Array[RID]) -> RDUniform:
	var made: RDUniform = RDUniform.new()
	made.uniform_type = kind
	made.binding = binding
	for id: RID in ids:
		made.add_id(id)
	return made


func _advance(drops: PackedVector4Array, focus: Vector2) -> void:
	if _sets.is_empty():
		return
	var list: int = _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipeline)
	_device.compute_list_bind_uniform_set(list, _sets[_turn], 0)
	for drop: Vector4 in drops:
		_run(list, drop, focus, ceili((drop.z * 4.0 + 1.0) / GROUP))
	if not drops.is_empty():
		_device.compute_list_add_barrier(list)
	_run(list, Vector4.ZERO, focus, SIDE / GROUP)
	_device.compute_list_end()
	_turn = 1 - _turn
	picture.texture_rd_rid = _heights[_turn]


func _run(list: int, drop: Vector4, focus: Vector2, groups: int) -> void:
	var params: PackedByteArray = (
		PackedFloat32Array([drop.x, drop.y, drop.z, drop.w, focus.x, focus.y, _map.x, _map.y])
		. to_byte_array()
	)
	_device.compute_list_set_push_constant(list, params, params.size())
	_device.compute_list_dispatch(list, groups, groups, 1)


func _clear() -> void:
	for made: RID in _sets + _heights + ([_sampler, _shader] as Array[RID]):
		if made.is_valid():
			_device.free_rid(made)
	_sets = []
	_heights = []
