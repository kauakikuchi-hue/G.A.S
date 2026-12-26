class_name FxArt
extends RefCounted
## Efeitos de combate, na técnica do RiME: forma feita por conta no shader, borda rasgada por ruído
## e três degraus de cor. Nenhum é figura pronta. Somem se desfazendo, sem ficar transparentes.

const SLASH: Shader = preload("res://systems/combat/fx/slash.gdshader")
const BURST: Shader = preload("res://systems/combat/fx/burst.gdshader")
const CHIP: Shader = preload("res://systems/combat/fx/chip.gdshader")
const FLASH: Shader = preload("res://systems/combat/fx/flash.gdshader")
const STREAK: Shader = preload("res://systems/combat/fx/streak.gdshader")
const WAVE: Shader = preload("res://systems/combat/fx/wave.gdshader")
const DUST: Shader = preload("res://systems/fx/puff_top.gdshader")
## Estes quatro encaram a câmera sozinhos.
const PUFF: Shader = preload("res://systems/fx/puff.gdshader")
const GLINT: Shader = preload("res://systems/fx/glint.gdshader")
const FLARE: Shader = preload("res://systems/fx/flare.gdshader")
const BOLT: Shader = preload("res://systems/fx/bolt.gdshader")
const ON_TOP: Array[Shader] = [BURST, DUST, GLINT, FLARE]

## Sorteio só da aparência: não mexe no do jogo, que é igual em todas as máquinas do online.
static var dice: RandomNumberGenerator = RandomNumberGenerator.new()
static var _plane: PlaneMesh
static var _quad: QuadMesh
static var _inks: Dictionary[Shader, ShaderMaterial] = {}


## Material deste efeito. O mesmo serve a todas as peças: criar um por golpe pesa.
static func ink(look: Shader) -> ShaderMaterial:
	if not _inks.has(look):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = look
		mat.set_shader_parameter(&"noise", FxNoise.swell())
		mat.render_priority = 1 if look in ON_TOP else 0
		_inks[look] = mat
	return _inks[look]


static func paint(node: GeometryInstance3D, color: Color) -> void:
	node.set_instance_shader_parameter(&"tint", color)


## 0 = inteiro; 1 = sumiu.
static func erode(node: GeometryInstance3D, amount: float) -> void:
	node.set_instance_shader_parameter(&"cut", clampf(amount, 0.0, 1.0))


## Outro desenho da mesma forma.
static func vary(node: GeometryInstance3D) -> void:
	node.set_instance_shader_parameter(&"seed", dice.randf())


static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
	return _quad


## Fumaça, brilho ou raio solto, sempre de frente para a câmera.
static func card(look: Shader, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = quad()
	node.material_override = ink(look)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint(node, color)
	vary(node)
	return node


## Linha lisa, para mira: não é golpe, então não é tinta.
static func line(color: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = GasFx.material(color)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Folha deitada de 1 por 1 metro, com o alto do efeito para a frente (-Z).
static func plane() -> PlaneMesh:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2.ONE
	return _plane


static func strip(mat: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = plane()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Tira já pintada.
static func stroke(look: Shader, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = strip(ink(look))
	paint(node, color)
	vary(node)
	return node


## Estica uma tira de um ponto ao outro. Falso se estão perto demais.
static func stretch(node: Node3D, from: Vector3, to: Vector3, width: float) -> bool:
	var way: Vector3 = to - from
	if way.length() < 0.05 or absf(way.normalized().y) > 0.98:
		return false
	node.global_position = (from + to) * 0.5
	node.global_basis = (
		Basis.looking_at(way, Vector3.UP) * Basis.from_scale(Vector3(width, 1.0, way.length()))
	)
	return true
