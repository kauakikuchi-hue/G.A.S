class_name FloorLook
extends RefCounted
## Como um andar aparece. Planta, colisão, caminhos e portas são do FloorMap; aqui só há desenho,
## que pode ser diferente em cada máquina.

var data: FloorData
var plan: FloorPlan


func setup(new_data: FloorData, new_plan: FloorPlan) -> void:
	data = new_data
	plan = new_plan
	_prepare()


## Monta o desenho de uma sala dentro do nó dela, que está na origem do mapa.
func build_room(_node: Node3D, _room: FloorRoom, _walls: PackedByteArray) -> void:
	pass


## Veste a porta: batente, folhas e luz de aviso.
func build_door(_door: FloorDoor) -> void:
	pass


## O material da água desta sala. `shared` é o do andar inteiro.
func water_of(_room: FloorRoom, shared: ShaderMaterial) -> ShaderMaterial:
	return shared


## Prende algo na parede do fundo, no meio do trecho mais comprido dela. `holder` é o nó da sala.
func hang(node: Node3D, room: FloorRoom, holder: Node3D) -> void:
	var corner: Vector3 = Vector3(room.cell.x, 0.0, room.cell.y) * FloorMap.CELL
	node.transform = Transform3D(Basis.IDENTITY, corner) * _spot_on_wall(room)
	holder.add_child(node)


## A cada quadro: os agentes de jogadores e o desta tela.
func follow(_people: Array[AgentCube], _viewed: AgentCube) -> void:
	pass


## Luz elétrica do andar.
func set_power(_on: bool) -> void:
	pass


func _prepare() -> void:
	pass


## Medido do canto da sala, um pouco para fora da parede.
func _spot_on_wall(room: FloorRoom) -> Transform3D:
	var walls: PackedByteArray = FloorMap.wall_mask(plan, room)
	var run: WallRun = WallRun.widest(WallRun.find(WallShape.parts(walls, FloorMap.CELL)))
	return run.place(run.length * 0.5, 0.0, 0.03)
