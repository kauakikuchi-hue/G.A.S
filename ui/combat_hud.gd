class_name CombatHud
extends CanvasLayer
## Borda vermelha de dano, número da onda, balas e dinheiro.

const LOW_HEALTH: float = 0.3
## Fração do pente em que o número muda de cor.
const LOW_AMMO: float = 0.3
const AMMO_COLOR: Color = Color(0.95, 0.95, 0.92)
const LOW_AMMO_COLOR: Color = Color(1.0, 0.55, 0.2)

@export var player_path: NodePath
@export var director_path: NodePath
@export var squad_path: NodePath = ^"../Squad"

var _hurt: float = 0.0

@onready var _overlay: ColorRect = $Hurt
@onready var _wave: Label = $Wave
@onready var _ammo: Label = $Ammo
@onready var _weapon: Label = $Weapon
@onready var _money: Label = $Money
@onready var _player: AgentCube = get_node(player_path)


func _ready() -> void:
	_player.damageable.damaged.connect(_on_damaged)
	var squad: Squad = get_node_or_null(squad_path)
	if squad:
		squad.view_changed.connect(_bind)
		_look_at.call_deferred(squad)
	var director: Node = get_node(director_path)
	if director is WaveDirector:
		(director as WaveDirector).wave_started.connect(_on_wave)
	elif director is BunkerDirector:
		(director as BunkerDirector).announced.connect(announce)


func _look_at(squad: Squad) -> void:
	_bind(squad.party.viewed())


## O jogador trocou de agente.
func _bind(agent: AgentCube) -> void:
	_player.damageable.damaged.disconnect(_on_damaged)
	_player = agent
	_player.damageable.damaged.connect(_on_damaged)
	_hurt = 0.0
	($Gas as GasPanel).bind(agent)


func _process(delta: float) -> void:
	_hurt = move_toward(_hurt, 0.0, delta * 2.2)
	var low: float = 0.0
	var life: Damageable = _player.damageable
	if life.health <= life.max_health * LOW_HEALTH:
		low = 0.3 + 0.12 * sin(Time.get_ticks_msec() / 130.0)
	(_overlay.material as ShaderMaterial).set_shader_parameter("strength", maxf(_hurt, low))
	_update_ammo()
	_money.text = "$ %d" % _player.wallet.money


func _update_ammo() -> void:
	var mag: WeaponMagazine = _player.shot.magazine
	_weapon.text = mag.data.display_name
	if mag.reserve >= 0:
		_weapon.text += "  +%d" % mag.reserve
	_ammo.text = "%d / %d" % [mag.rounds, mag.data.magazine_size]
	var low: bool = mag.rounds <= mag.data.magazine_size * LOW_AMMO
	_ammo.modulate = LOW_AMMO_COLOR if low else AMMO_COLOR


func _on_damaged(_attack: AttackData, _dir: Vector3, _point: Vector3) -> void:
	_hurt = 0.9


func _on_wave(number: int) -> void:
	announce("ONDA %d" % number)


## Escreve grande no alto da tela.
func announce(text: String) -> void:
	_wave.text = text
	_wave.pivot_offset = _wave.size * 0.5
	_wave.scale = Vector2.ONE * 1.8
	_wave.create_tween().tween_property(_wave, "scale", Vector2.ONE, 0.35)
