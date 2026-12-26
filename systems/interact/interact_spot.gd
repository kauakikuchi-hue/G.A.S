class_name InteractSpot
extends Marker3D
## Onde o agente para, na frente de um objeto do cenário, para usá-lo. O marcador fica no chão;
## o objeto acende quando o agente chega perto e o botão dele aparece logo acima.
## Funciona em qualquer cena que tenha um Interactor.

## O jogador apertou o botão. Quem abre a tela é quem ouve.
signal used(agent: AgentCube)

const GROUP: StringName = &"interact_spots"

## Nome curto no botão, ex.: "VESTIÁRIO".
@export var title: String = ""
## Linha menor embaixo do nome: preço, pontos. Vazia não aparece.
@export var note: String = ""
## As peças do cenário que acendem. O botão fica acima delas.
@export var objects: Array[Node3D] = []
## Alcance só deste objeto; zero usa o de data/interact.tres.
@export var reach: float = 0.0
## Altura do botão a partir do chão; zero deixa logo acima do objeto.
@export var prompt_height: float = 0.0
## Falso = não acende nem responde.
@export var enabled: bool = true
## De fábrica só o dono da sala usa. Verdadeiro libera os convidados também.
@export var for_guests: bool = false
## Por que ainda não dá para usar, ex.: "grau C". Com isto o botão aparece apagado e só avisa.
@export var refusal: String = ""

var _glow: InteractGlow = InteractGlow.new()


func _ready() -> void:
	add_to_group(GROUP)


func _exit_tree() -> void:
	light(false)


## Se este agente pode usar o objeto agora, sem contar a distância.
func serves(agent: AgentCube) -> bool:
	return enabled and is_visible_in_tree() and (for_guests or not agent.pilot.is_guest())


func light(on: bool) -> void:
	if on:
		_glow.dress(objects)
	else:
		_glow.strip()


func is_lit() -> bool:
	return _glow.is_on()


## Ponto do mundo em que o botão se apoia: o meio do objeto, logo acima dele.
func prompt_point() -> Vector3:
	var box: AABB = InteractGlow.box_of(objects)
	var point: Vector3 = global_position + Vector3.UP
	if box.has_surface():
		point = box.get_center()
		point.y = box.end.y
	if prompt_height > 0.0:
		point.y = global_position.y + prompt_height
	return point
