class_name HeroCredit
extends Node3D
## O vilão caiu na mão da equipe, e o herói se ofende: um papel pergunta quem salvou o dia. Quem
## decide é o dono da partida.

## Verdadeiro se a equipe assinou que foi o herói.
signal settled(signed: bool)

const SIGN: int = 0
const TRUTH: int = 1

var _director: BunkerDirector
var _data: CreditData = CreditData.load_data()
var _wait: int = 0
## Placa de quem deu o último golpe.
var _striker: String = ""


## Se o golpe que derrubou o vilão foi de um agente. O do herói e o do bunker não têm dono.
static func is_from_team(villain: EnemyCube) -> bool:
	var by: Variant = villain.life.last_attacker
	return is_instance_valid(by) and by is AgentCube


## Ninguém chamou herói nenhum: a câmera já vai para a equipe.
static func applaud(director: BunkerDirector) -> void:
	var credit: HeroCredit = HeroCredit.new()
	credit._director = director
	director.add_child(credit)
	credit.show_team(director.squad.player.camera)


func setup(director: BunkerDirector) -> HeroCredit:
	_director = director
	_wait = _data.beat_frames
	_striker = (director.fight.villain.life.last_attacker as AgentCube).tag
	return self


## Quadros até o papel, para o fim da missão esperar por ele.
func wait() -> int:
	return _wait


func papers() -> Array[Paper]:
	var hero: HeroData = _director.radio.hero.data
	var name_now: String = hero.display_name
	# Cada herói tem as suas duas ilustrações.
	var who: String = name_now.to_lower()
	var sign_paper: Paper = Paper.make(
		"ASSINAR",
		"Foi o %s. Ninguém aqui viu nada." % name_now,
		"$ %d" % hero.credit_bonus,
		StringName("sign_" + who)
	)
	var truth: Paper = Paper.make(
		"A VERDADE",
		"Cada vivo ganha 1 ponto. %s não vem na próxima." % name_now,
		"- $ %d" % fine(_money()),
		StringName("truth_" + who)
	)
	return [sign_paper.stamped("ASSINADO"), truth.stamped("MULTADO")]


## A multa leva o que houver, se faltar.
func fine(money: int) -> int:
	return clampi(_data.truth_fine, 0, maxi(money, 0))


func settle(index: int) -> void:
	var hero: Hero = _director.radio.hero
	if index == TRUTH:
		_squad().player.wallet.spend(fine(_money()))
		for agent: AgentCube in survivors():
			agent.skills.learned.points += _data.truth_points
		HeroGrudge.offend(hero.data)
	else:
		_squad().player.wallet.add(hero.data.credit_bonus)
	settled.emit(index != TRUTH)


## Quem volta para a base.
func survivors() -> Array[AgentCube]:
	var squad: Squad = _squad()
	return squad.members.filter(func(a: AgentCube) -> bool: return not squad.is_lost(a))


## A câmera deixa o herói e enquadra quem fez o trabalho; quem está de pé levanta o braço.
func show_team(camera: IsoCamera) -> void:
	var team: Array[AgentCube] = _squad().standing()
	var middle: Vector3 = Vector3.ZERO
	for agent: AgentCube in team:
		middle += agent.global_position / team.size()
		agent.gestured.emit(AgentGesture.ORDER)
		GasFx.ring(get_parent(), agent.global_position, 1.5, HitSpark.COLOR_PLAYER)
	if camera == null or team.is_empty():
		return
	global_position = middle
	camera.follow(self)
	camera.companions.assign(team)


func _physics_process(_delta: float) -> void:
	if _wait <= 0:
		return
	_wait -= 1
	if _wait == 0:
		var note: String = "Golpe final: %s" % _striker
		var screen: PaperScreen = PaperScreen.open(self, "QUEM SALVOU O DIA?", papers(), note)
		screen.picked.connect(settle)


func _squad() -> Squad:
	return _director.squad


func _money() -> int:
	return _squad().player.wallet.money
