class_name BarSet
extends Node3D
## O barman de plantão entre os andares: balcãozinho, estrado e a estante de garrafas atrás.
## De frente para +Z.

const COUNTER: PackedScene = preload("res://levels/lobby/props/counter.glb")
const SHELF: PackedScene = preload("res://levels/lobby/props/back_bar.glb")
const STOOL: PackedScene = preload("res://levels/lobby/props/bar_stool.glb")
const FOOD: String = "res://third_party/kenney_food/%s.glb"
const BARMAN: String = "5F"
const BARMAN_AT: float = 0.25
const COUNTER_AT: float = 1.0
const SHELF_AT: float = -0.7
const TOP: float = 0.873
## Garrafa ou copo e o lugar no balcão, ao longo dele.
const BOTTLES: Dictionary[String, float] = {
	"wine-red": -1.34, "bottle-oil": -1.14, "wine-white": 1.36, "cocktail": 1.14
}
## As alturas da estante, e as garrafas de cada vão.
const BOARDS: Array[float] = [0.88, 1.323, 1.823]
const BAYS: Array[float] = [-1.1, 0.0, 1.1]
const STOCK: Array[String] = ["wine-red", "wine-white", "bottle-oil", "wine-red", "cocktail"]
const PER_BAY: int = 4
## O balcão só fica sólido quando não há ninguém em cima dele.
const CLEAR: float = 2.4
const WOOD: Color = Color(0.12, 0.112, 0.13)

var barman: Patron = Patron.new()
var front: ShopFront

var _team: Array[AgentCube] = []
var _body: StaticBody3D


## Com equipe, o balcão vira obstáculo assim que todos saírem de perto.
func setup(team: Array[AgentCube] = []) -> BarSet:
	_team = team
	return self


## O estrado que põe um barman deste tamanho na altura do balcão.
static func platform(length: float, deep: float) -> MeshInstance3D:
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_color = WOOD
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(length, ShopFront.STEP, deep)
	box.material = wood
	var step: MeshInstance3D = MeshInstance3D.new()
	step.mesh = box
	return step


func _ready() -> void:
	barman.tag = BARMAN
	barman.activity = Patron.Activity.BARTEND
	barman.seated = false
	barman.solid = false
	barman.rotation.y = PI
	barman.position = Vector3(0.0, ShopFront.STEP, BARMAN_AT)
	add_child(barman)
	var step: MeshInstance3D = platform(2.7, 1.0)
	step.position = Vector3(0.0, ShopFront.STEP * 0.5, 0.1)
	add_child(step)
	for i: int in 3:
		var piece: Node3D = COUNTER.instantiate() as Node3D
		piece.position = Vector3(i - 1.0, 0.0, COUNTER_AT)
		piece.rotation.y = -PI * 0.5
		add_child(piece)
	for id: String in BOTTLES:
		_bottle(id, Vector3(BOTTLES[id], TOP, COUNTER_AT - 0.12), 0.55)
	for side: float in [-1.0, 1.0]:
		var stool: Node3D = STOOL.instantiate() as Node3D
		stool.position = Vector3(side * 1.75, 0.0, COUNTER_AT + 0.45)
		add_child(stool)
	_fill_shelf()
	ClubPaint.dress(self)
	_light()
	front = ShopFront.new().setup(barman, COUNTER_AT)
	add_child(front)


func is_solid() -> bool:
	return _body != null


func _physics_process(_delta: float) -> void:
	if _team.is_empty() or _body:
		return
	for agent: AgentCube in _team:
		if is_instance_valid(agent) and agent.global_position.distance_to(_middle()) < CLEAR:
			return
	_solidify()


func _fill_shelf() -> void:
	var shelf: Node3D = SHELF.instantiate() as Node3D
	shelf.position.z = SHELF_AT
	add_child(shelf)
	for row: int in BOARDS.size():
		for bay: int in BAYS.size():
			for i: int in PER_BAY:
				var pick: int = (row * 7 + bay * 3 + i * 2) % STOCK.size()
				# Uma falha aqui e ali: estante de quem vende.
				if (row * 5 + bay * 2 + i) % 7 == 3:
					continue
				var x: float = BAYS[bay] + (i - (PER_BAY - 1) * 0.5) * 0.235
				var bottle: Node3D = _bottle(
					STOCK[pick], Vector3(x, BOARDS[row], SHELF_AT - 0.06), 0.56
				)
				bottle.rotation.y = (row + bay * 2 + i * 3) * 0.7


func _bottle(id: String, at: Vector3, size: float) -> Node3D:
	var bottle: Node3D = (load(FOOD % id) as PackedScene).instantiate() as Node3D
	bottle.position = at
	bottle.scale = Vector3.ONE * size
	add_child(bottle)
	return bottle


## Um canto aceso no meio do concreto: luz branca no balcão e roxa atrás das garrafas.
func _light() -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.25, 0.55)
	lamp.light_color = Color(1.0, 0.95, 0.98)
	lamp.light_energy = 1.25
	lamp.omni_range = 4.2
	add_child(lamp)
	var glow: OmniLight3D = OmniLight3D.new()
	glow.position = Vector3(0.0, 1.55, SHELF_AT + 0.42)
	glow.light_color = Color(0.62, 0.3, 1.0)
	glow.light_energy = 1.1
	glow.omni_range = 1.15
	add_child(glow)


func _middle() -> Vector3:
	return to_global(Vector3(0.0, 0.0, 0.2))


func _solidify() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(3.6, 1.4, 2.4)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3(0.0, 0.7, 0.2)
	_body = StaticBody3D.new()
	_body.add_child(shape)
	add_child(_body)
	if PathGrid.current == null:
		return
	for x: float in [-1.7, -1.0, -0.35, 0.35, 1.0, 1.7]:
		for z: float in [-0.9, -0.3, 0.3, 0.8, 1.3]:
			PathGrid.current.set_solid(PathGrid.tile_of(to_global(Vector3(x, 0.0, z))), true)
