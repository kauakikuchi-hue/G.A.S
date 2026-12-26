class_name CasualtyDesk
extends Node
## A mesa das baixas: na volta à base, um papel por morto, um atrás do outro. Quem decide é o dono
## da partida. O que ficou sem carimbo espera aqui, mesmo com o jogo fechado.

const RECRUIT: int = 0
const PENSION: int = 1
const MEMORIAL: int = 2

var _map: Node
var _player: AgentCube
var _wait: int = 0
var _signed: int = 0
var _screen: PaperScreen


func setup(map: Node, player: AgentCube) -> CasualtyDesk:
	_map = map
	_player = player
	name = "CasualtyDesk"
	return self


func _ready() -> void:
	# Com a equipe inteira morta não há volta para mostrar: a escolha já está na mesa.
	_wait = 0 if Casualties.whole_team else Casualties.DATA.first_wait


func _physics_process(_delta: float) -> void:
	if Casualties.pending.is_empty():
		return
	if not _player.can_process():
		# Na abertura do jogo o agente está parado atrás da capa: o papel espera ela sair da tela.
		_wait = Casualties.DATA.first_wait
		return
	if is_instance_valid(_screen) or ShopScreen.is_open:
		return
	_wait -= 1
	if _wait <= 0:
		_open()


func papers(dead: Array[Dictionary]) -> Array[Paper]:
	var team: bool = Casualties.whole_team
	var head: String = _head(dead)
	var path: SkillPath = Casualties.path_of(Casualties.heir(dead, _player.number()))
	var recruit: Paper = Paper.make("RECRUTA", "Quem entra traz um ponto a mais.", "+1 ponto")
	if path:
		recruit.effect = "Quem entra já sabe um nível de %s." % path.display_name
		recruit.gain = "%s 1" % path.display_name
	if team:
		recruit.effect = recruit.effect.replace("Quem entra", "O novo %d" % _player.number())
	recruit.image = &"recruta"
	var money: String = "$ %d" % Casualties.pension(dead, team)
	var pension: Paper = Paper.make("PENSÃO", "A família não vem buscar.", money, &"pensao")
	if team:
		pension.effect = "Morte coletiva: o seguro paga a metade."
	var memorial: Paper = Paper.make(
		"MEMORIAL", "O primeiro que cair na próxima missão levanta sozinho.", "", &"memorial"
	)
	if Casualties.vigil:
		memorial.effect = "Só a plaqueta. O próximo caído já levanta."
	return [
		recruit.headed(head),
		pension.headed(head).stamped("PAGO"),
		memorial.headed(head).stamped("ARQUIVE-SE"),
	]


## O carimbo bateu: o efeito vale e a run é guardada na hora.
func settle(index: int, dead: Array[Dictionary]) -> void:
	var team: bool = Casualties.whole_team
	match index:
		RECRUIT:
			Casualties.train(Casualties.heir(dead, _player.number()), _player)
		PENSION:
			_player.wallet.add(Casualties.pension(dead, team))
		MEMORIAL:
			Casualties.honor(dead)
	Casualties.sign_form(dead)
	_signed += 1
	_wait = Casualties.DATA.next_wait
	HubScreens.keep(_map, _player)
	get_tree().call_group(Memorial.BOARDS, &"refresh")


## Quem morreu, em uma linha.
func _head(dead: Array[Dictionary]) -> String:
	if Casualties.whole_team:
		return "Equipe %s, %d baixas." % [dead[0]["letter"], dead.size()]
	return Casualties.line(dead[0])


func _open() -> void:
	var dead: Array[Dictionary] = Casualties.next_form()
	var title: String = "BAIXA DO %d" % dead[0]["number"]
	var note: String = _head(dead)
	if Casualties.whole_team:
		title = "BAIXA DA EQUIPE"
	elif _signed + Casualties.pending.size() > 1:
		note += "   %d de %d" % [_signed + 1, _signed + Casualties.pending.size()]
	_screen = PaperScreen.open(_map, title, papers(dead), note)
	_screen.picked.connect(settle.bind(dead))
