class_name InteractGlow
extends RefCounted
## Destaque de um objeto do cenário: um clarão leve por cima e um contorno claro em volta.
## O contorno é o próprio objeto deslocado na tela, só fora da silhueta (stencil): serve para
## caixa, corpo e peça feita de vários pedaços, sem falha nos cantos.

const BODY: Shader = preload("res://ui/interact/interact_body.gdshader")
const EDGE: Shader = preload("res://ui/interact/interact_edge.gdshader")
const COLOR: Color = Color(0.9, 0.885, 0.92)
## Cópias em volta: com oito o contorno já sai redondo.
const SIDES: int = 8
## Antes dos letreiros dos agentes, para não passar por cima deles.
const LAYER: int = -2

static var _paint: ShaderMaterial

## Cada malha acesa e o que ela já tinha por cima.
var _before: Dictionary[MeshInstance3D, Material] = {}


func dress(objects: Array[Node3D]) -> void:
	strip()
	for mesh: MeshInstance3D in meshes_of(objects):
		_before[mesh] = mesh.material_overlay
		mesh.material_overlay = _material()


func strip() -> void:
	# Uma malha acesa pode ter sumido do cenário nesse meio-tempo.
	for mesh: Variant in _before.keys():
		if is_instance_valid(mesh):
			(mesh as MeshInstance3D).material_overlay = _before[mesh]
	_before.clear()


func is_on() -> bool:
	return not _before.is_empty()


static func meshes_of(objects: Array[Node3D]) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for object: Node3D in objects:
		if not is_instance_valid(object):
			continue
		if object is MeshInstance3D:
			found.append(object)
		for child: Node in object.find_children("*", "MeshInstance3D", true, false):
			found.append(child)
	return found


## A caixa, no mundo, que cobre todas as peças; com `hidden`, também as que ninguém vê ainda.
static func box_of(objects: Array[Node3D], hidden: bool = false) -> AABB:
	var box: AABB = AABB()
	for mesh: MeshInstance3D in meshes_of(objects):
		if not hidden and not mesh.is_visible_in_tree():
			continue
		var part: AABB = mesh.global_transform * mesh.get_aabb()
		box = box.merge(part) if box.has_surface() else part
	return box


static func _material() -> ShaderMaterial:
	if _paint:
		return _paint
	_paint = ShaderMaterial.new()
	_paint.shader = BODY
	_paint.render_priority = LAYER
	_paint.set_shader_parameter("color", COLOR)
	var last: ShaderMaterial = _paint
	for i: int in SIDES:
		var edge: ShaderMaterial = ShaderMaterial.new()
		edge.shader = EDGE
		edge.render_priority = LAYER + 1
		edge.set_shader_parameter("color", COLOR)
		edge.set_shader_parameter("side", Vector2.from_angle(TAU * i / SIDES))
		edge.set_shader_parameter("width", Interactor.SETTINGS.outline)
		last.next_pass = edge
		last = edge
	return _paint
