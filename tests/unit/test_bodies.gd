extends GutTest
## Corpo com cara de material de verdade: relevo, brilho por peça e pé mais escuro que a cabeça.

const MUTANTS: Array[String] = [
	"cube",
	"charger",
	"brute",
	"shooter",
	"binder",
	"stalker",
	"supporter",
	"devourer",
	"henchman_small",
	"henchman_big",
	"villain",
	"villain_doctor",
	"villain_matriarch",
]
const HEROES: Array[String] = ["shark", "quickstep", "meteor"]
## O pé precisa ser mais escuro que a cabeça por pelo menos isto, de 0 a 1.
const STEP: float = 15.0 / 255.0
## Fatias do corpo parado que contam como pé e como cabeça.
const LOW: float = 0.18
const HIGH: float = 0.75
## Roupa de agente nunca passa disto, nem puxa para cor nenhuma.
const BLACK: float = 0.3
const GREY: float = 0.06

var _images: Dictionary[Texture2D, Image] = {}


func after_all() -> void:
	_images.clear()


func test_todo_mutante_tem_relevo_e_brilho_por_material() -> void:
	for kind: String in MUTANTS:
		_check_surface(_mutant(kind), kind)


func test_todo_agente_tem_relevo_e_brilho_por_material() -> void:
	for number: int in range(1, 6):
		_check_surface(_agent(number), "agente %d" % number)


func test_todo_heroi_tem_relevo_e_brilho_por_material() -> void:
	for hero: String in HEROES:
		_check_surface(_hero(hero), hero)


## Herói fica fora: cabelo e bota têm as cores da arte do dono.
func test_pe_mais_escuro_que_a_cabeca() -> void:
	for kind: String in MUTANTS:
		_check_step(_mutant(kind), kind)
	for number: int in range(1, 6):
		_check_step(_agent(number), "agente %d" % number)


func test_agente_so_usa_preto() -> void:
	for number: int in range(1, 6):
		var mesh: MeshInstance3D = _agent(number)
		var skin: Image = _image(_look(mesh).albedo_texture)
		var bright: float = 0.0
		var tinted: float = 0.0
		var uvs: PackedVector2Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		for uv: Vector2 in uvs:
			var tone: Color = _at(skin, uv)
			bright += tone.get_luminance()
			tinted += tone.s * tone.v
		assert_lt(bright / uvs.size(), BLACK, "agente %d claro demais" % number)
		assert_lt(tinted / uvs.size(), GREY, "agente %d com cor" % number)


func test_textura_de_corpo_vai_comprimida() -> void:
	for mesh: MeshInstance3D in [_mutant("brute"), _agent(1), _agent(3), _hero("shark")]:
		var look: BaseMaterial3D = _look(mesh)
		for texture: Texture2D in [look.albedo_texture, look.normal_texture, look.ao_texture]:
			assert_true(texture.get_image().is_compressed(), texture.resource_path)


func _check_surface(mesh: MeshInstance3D, who: String) -> void:
	var look: BaseMaterial3D = _look(mesh)
	assert_true(look.normal_enabled and look.normal_texture != null, who + " sem relevo")
	assert_not_null(look.roughness_texture, who + " sem brilho por peça")
	assert_true(look.ao_enabled and look.ao_texture != null, who + " sem sombra nas dobras")
	assert_eq(look.roughness, 1.0, who + " muda o brilho pintado")
	assert_true(look.rim_enabled, who + " sem luz de contorno")


func _check_step(mesh: MeshInstance3D, who: String) -> void:
	var look: BaseMaterial3D = _look(mesh)
	var skin: Image = _image(look.albedo_texture)
	var arrays: Array = mesh.mesh.surface_get_arrays(0)
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var box: AABB = mesh.mesh.get_aabb()
	var sums: PackedFloat64Array = [0.0, 0.0]
	var counts: PackedInt32Array = [0, 0]
	for i: int in places.size():
		var height: float = (places[i].y - box.position.y) / box.size.y
		if height > LOW and height < HIGH:
			continue
		var end: int = 0 if height <= LOW else 1
		sums[end] += (_at(skin, uvs[i]) * look.albedo_color).get_luminance()
		counts[end] += 1
	var foot: float = sums[0] / maxi(counts[0], 1)
	var head: float = sums[1] / maxi(counts[1], 1)
	var seen: String = "%s: pé %.0f, cabeça %.0f" % [who, foot * 255.0, head * 255.0]
	assert_gt(head - foot, STEP, seen)
	gut.p(seen)


func _at(skin: Image, uv: Vector2) -> Color:
	var side: Vector2i = skin.get_size()
	return skin.get_pixel(posmod(int(uv.x * side.x), side.x), posmod(int(uv.y * side.y), side.y))


func _image(texture: Texture2D) -> Image:
	if not _images.has(texture):
		# Cópia: abrir a imagem do jogo abriria também a que está em uso.
		var image: Image = texture.get_image().duplicate() as Image
		if image.is_compressed():
			image.decompress()
		_images[texture] = image
	return _images[texture]


func _look(mesh: MeshInstance3D) -> BaseMaterial3D:
	return mesh.get_active_material(0) as BaseMaterial3D


## A maior malha é o corpo; capa, lente e arma são menores.
func _largest(root: Node) -> MeshInstance3D:
	var best: MeshInstance3D = null
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var look: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D
		if look == null or look.albedo_texture == null:
			continue
		if best == null or _size(mesh) > _size(best):
			best = mesh
	return best


func _size(mesh: MeshInstance3D) -> int:
	return (mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()


func _mutant(kind: String) -> MeshInstance3D:
	var scene: PackedScene = load("res://enemies/enemy_%s.tscn" % kind)
	var enemy: EnemyCube = scene.instantiate()
	enemy.asleep = true
	add_child_autofree(enemy)
	return _largest(enemy.get_node("Model"))


func _agent(number: int) -> MeshInstance3D:
	var agent: AgentCube = (load("res://agents/agent_cube.tscn") as PackedScene).instantiate()
	agent.tag = "%dF" % number
	add_child_autofree(agent)
	return _largest(agent.find_children("*", "AgentModel", true, false)[0])


func _hero(file: String) -> MeshInstance3D:
	var hero: Hero = Hero.new()
	hero.data = load("res://data/hero_%s.tres" % file) as HeroData
	add_child_autofree(hero)
	return _largest(hero)
