class_name Lobby
extends Node3D
## A base entre duas missões: o clube de jazz, com o balcão e a banda, e as outras salas do bunker
## (`HomeBase`). Aqui ninguém luta.

const PROMOTION_DELAY: int = 54
const CHEER_SECONDS: float = 2.5
## Chegar ao topo é a vitória da run: a festa dura mais e a conta aparece.
const ALPHA_SECONDS: float = 8.0
const CLUB_SHOP: ShopData = preload("res://data/shop_club.tres")
## Do barman do clube ao meio do balcão.
const COUNTER_REACH: float = 0.75
const COMBAT_NODES: Array[String] = ["Attack", "Shot", "Gas", "AimMarker"]

var _front: ShopFront
var _restocks: int = 0
## Letra nova que ainda não apareceu na placa.
var _pending_letter: String = ""
var _promotion_left: int = 0
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _player: AgentCube = $Player
@onready var _money: Label = $Hud/Money
@onready var _team: Label = $Hud/Team
@onready var _barman: Patron = $Patrons/Barman
@onready var _music: AudioStreamPlayer3D = $Music
## Cada tela mora num objeto do cenário. Armários e treino são da base, que já os liga.
@onready var _base: HomeBase = $Base
@onready var _gate: InteractSpot = _base.spots(HomeBase.EXIT)[0]
@onready var _training: InteractSpot = _base.spots(HomeBase.TRAINING)[0]
@onready var _bar: InteractSpot = $BarSpot


func _ready() -> void:
	if get_tree().current_scene == self:
		Session.resume(_player.gas.settings)
	Session.restore(_player)
	GameSettings.apply()
	KeyBinds.apply()
	var menu: GameMenu = GameMenu.new()
	add_child(menu)
	Lobby.disarm(_player)
	add_child(LobbyParty.new().setup(_player))
	# O som é ouvido de onde o agente está, não da câmera.
	var ears: AudioListener3D = AudioListener3D.new()
	_player.add_child(ears)
	ears.make_current()
	_base.setup(self, _player)
	_play_music()
	_set_bar()
	_gate.used.connect(_start_mission.unbind(1))
	_bar.used.connect(_browse.unbind(1))
	Interactor.watch(self, _player)
	Sfx.dress(_sfx, &"fanfare", -6.0)
	add_child(_sfx)
	_show_old_letter()
	_update_board()
	if get_tree().current_scene == self and not GameTitle.shown:
		add_child(GameTitle.new().setup(_player, menu))
	# A promoção já foi mostrada: reabrir o jogo não a repete.
	if get_tree().current_scene == self:
		Session.save()


## Na base ninguém bate, atira nem usa gás. No estande quem atira é a bancada.
static func disarm(agent: AgentCube) -> void:
	for id: String in COMBAT_NODES:
		agent.get_node(id).process_mode = Node.PROCESS_MODE_DISABLED
	agent.steps.set_ground(&"step_wood")
	(agent.get_node("AimMarker") as Node3D).visible = false


func _physics_process(_delta: float) -> void:
	if _promotion_left > 0:
		_promotion_left -= 1
		if _promotion_left == 0:
			promote()


func _process(_delta: float) -> void:
	_money.text = "$ %d" % _player.wallet.money
	_bar.note = _to_spend(_player.skills.learned.points, "ponto")
	_training.note = _to_spend(_player.skills.learned.training, "treino")


func _play_music() -> void:
	# A banda não para com o menu nem com o balcão abertos.
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	_music.stream = Score.looping("res://audio/music/club.ogg")
	_music.play()


## O que há para gastar, no botão de cada objeto. Sem nada, o botão fica só com o nome.
func _to_spend(count: int, unit: String) -> String:
	return SkillShelf.amount(count, unit) if count > 0 else ""


## O barman do clube já está no lugar dele, em cima do estrado; entra o balcão de vendas.
func _set_bar() -> void:
	_front = ShopFront.new().setup(_barman, COUNTER_REACH)
	_front.position = Vector3(_barman.position.x, 0.0, _barman.position.z)
	_front.rotation.y = PI * 0.5
	add_child(_front)


func _browse() -> void:
	var purse: Callable = func() -> String: return "$ %d" % _player.wallet.money
	var goods: ShopPart = ShopPart.make("ITENS", gear_rows, wear, purse)
	var parts: Array[ShopPart] = [goods, HubScreens.skills(self, _player)]
	add_child(ShopScreen.new().setup(parts, _front))


## Primeiro o que está à venda, depois o que já é da equipe. A tela põe as finalizações e a troca de
## mercadoria em seguida.
func _gears() -> Array[GearData]:
	var found: Array[GearData] = []
	for id: StringName in GearShelf.on_sale(CLUB_SHOP.offers):
		found.append(GearData.find(id))
	for gear: GearData in GearData.load_all():
		if Session.owns(gear.id) and not gear in found:
			found.append(gear)
	return found


func gear_rows() -> Array[ShopRow]:
	var rows: Array[ShopRow] = []
	for gear: GearData in _gears():
		var worn: bool = _player.skills.gear == gear.id
		var owned: bool = Session.owns(gear.id)
		var state: String = "$ %d" % gear.price
		if worn:
			state = "com o %d" % _player.number()
		elif owned:
			state = "vestir"
		var pays: bool = owned or _player.wallet.money >= gear.price
		var row: ShopRow = ShopRow.make(gear.display_name, gear.effect, state, not worn, pays)
		if owned:
			row.verb = "VESTIR"
		rows.append(row.with_prop(gear.id, worn))
	rows.append_array(FinisherShelf.rows(_player))
	if GearShelf.has_more():
		var cost: int = CLUB_SHOP.restock_cost(_restocks)
		rows.append(ShopRow.fresh(cost, true, _player.wallet.money >= cost))
	return rows


## Compra e veste; o que já é da equipe só troca de dono. Depois vêm as
## finalizações e, na última linha, a troca de mercadoria.
func wear(index: int) -> bool:
	var gears: Array[GearData] = _gears()
	if index >= gears.size():
		var after: int = index - gears.size()
		if after == FinisherShelf.on_sale().size():
			return _restock()
		return HubScreens.keep(self, _player, FinisherShelf.take(_player, after))
	if _player.skills.gear == gears[index].id or not Session.wear(_player, gears[index]):
		return false
	return HubScreens.keep(self, _player)


func _restock() -> bool:
	if not GearShelf.has_more():
		return false
	if not _player.wallet.spend(CLUB_SHOP.restock_cost(_restocks)):
		return false
	_restocks += 1
	GearShelf.restock(CLUB_SHOP.offers)
	return HubScreens.keep(self, _player)


## A placa chega com o grau antigo e troca na frente do jogador.
func _show_old_letter() -> void:
	var old: String = Session.take_promotion()
	if old.is_empty():
		return
	_pending_letter = _player.tag.right(1)
	_player.become("%d%s" % [_player.number(), old])
	_promotion_left = PROMOTION_DELAY


## Mostra a promoção que estiver esperando.
func promote() -> void:
	if _pending_letter.is_empty():
		return
	_player.become("%d%s" % [_player.number(), _pending_letter])
	_team.text = "EQUIPE %s" % _pending_letter
	var party_time: float = CHEER_SECONDS
	if _pending_letter == "A":
		_team.text = "ESQUADRÃO ALPHA\n" + Session.career()
		party_time = ALPHA_SECONDS
	_pending_letter = ""
	_update_board()
	_sfx.play()
	var above: Vector3 = _player.global_position + Vector3.UP * 0.9
	HitSpark.spawn(self, above, GasFx.NEUTRAL, 2.0)
	for patron: Node in find_children("*", "Patron", true, false):
		(patron as Patron).cheer(party_time)
	_team.pivot_offset = _team.size * 0.5
	_team.scale = Vector2.ONE * 1.8
	var tween: Tween = _team.create_tween()
	tween.tween_property(_team, "scale", Vector2.ONE, 0.35)
	tween.tween_interval(party_time)
	tween.tween_callback(func() -> void: _team.text = "")


func _update_board() -> void:
	var grade: GradeData = GradeTable.load_table().of_tag(_player.tag)
	_gate.title = MissionData.for_letter(grade.letter).display_name.to_upper()
	_gate.note = ("$ %d   %s" % [grade.reward, grade.goal(Session.streak())]).strip_edges()


## Chamar o elevador põe os três papéis na mesa. Fechar sem assinar não leva ninguém.
func _start_mission() -> void:
	promote()
	if ContractBoard.deal(SimClock.dice()):
		# Gravado já: reabrir o jogo não troca os papéis.
		HubScreens.keep(self, _player)
	var table: PaperScreen = PaperScreen.open(
		self, "SERVIÇO DO DIA", ContractBoard.papers(), _gate.title
	)
	table.closable().picked.connect(_depart)


func _depart(index: int) -> void:
	if index == PaperScreen.NONE:
		return
	ContractBoard.accept(index)
	Session.travel(self, _player, Session.MISSION)
