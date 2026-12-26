class_name Memorial
extends Node3D
## O quadro de quem não voltou: uma plaquinha por agente enterrado nesta carreira. Quem para ali
## puxa um brinde, e o bar inteiro acompanha. De perto, a folha ao lado lê as últimas fichas.

const TAG: PackedScene = preload("res://levels/base/props/dog_tag.glb")
const TAGS: StringName = &"memorial_tags"
const BOARDS: StringName = &"memorial_boards"
const ROW: int = 8
const HOOKS: int = ROW * 2
## O primeiro gancho e o passo até o próximo, do meio do quadro.
const FIRST: Vector3 = Vector3(-0.66, 0.335, 0.1)
const STEP: Vector2 = Vector2(0.1886, -0.36)
const TOAST: float = 2.2
## A esta distância do lugar do brinde já dá para ler, em metros.
const NEAR: float = 2.6

@export var spot: InteractSpot

var _sheet: GraveSheet = GraveSheet.new()


func _ready() -> void:
	add_to_group(BOARDS)
	add_child(_sheet.setup(self))
	show_lost(0)
	spot.used.connect(_toast.unbind(1))


func _process(_delta: float) -> void:
	_sheet.open(_is_read())


## Quantos ficaram pelo caminho nesta carreira, e as fichas dos últimos.
func refresh() -> void:
	show_lost(Session.buried)
	_sheet.write(Casualties.graves)


func show_lost(count: int) -> void:
	for node: Node in get_children():
		if node.is_in_group(TAGS):
			node.queue_free()
	var honored: int = (
		Casualties.graves.filter(func(g: Dictionary) -> bool: return g["honored"]).size()
	)
	for i: int in mini(count, HOOKS):
		var tag: Node3D = TAG.instantiate() as Node3D
		tag.add_to_group(TAGS)
		tag.position = FIRST + Vector3(STEP.x * (i % ROW), STEP.y * floori(i / float(ROW)), 0.0)
		# Nenhuma pende igual à do lado.
		tag.rotation.z = 0.09 * sin(i * 2.4)
		if i < honored:
			_polish(tag)
		add_child(tag)
	spot.note = "" if count == 0 else "%d não voltaram" % count
	if count == 1:
		spot.note = "1 não voltou"


## Quem foi mandado para o Memorial tem a plaqueta polida, com a mesma luz que levanta o caído.
func _polish(tag: Node3D) -> void:
	var shine: StandardMaterial3D = GasFx.material(Color(GasFx.TECH, 0.45))
	for node: Node in tag.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = shine


## Se alguém que joga nesta tela está em frente ao quadro.
func _is_read() -> bool:
	for node: Node in get_tree().get_nodes_in_group(ShopFront.CROWD):
		var agent: AgentCube = node as AgentCube
		if agent == null or (Online.on() and agent.pilot.slot != Online.my_slot()):
			continue
		if agent.global_position.distance_to(spot.global_position) <= NEAR:
			return true
	return false


func _toast() -> void:
	Sfx.once(self, &"base_toast", -9.0)
	for node: Node in get_tree().get_nodes_in_group(ShopFront.CROWD):
		if node is Patron:
			(node as Patron).cheer(TOAST)
