class_name IsoCamera
extends Camera3D
## Câmera isométrica fixa que segue o alvo suavemente.

const VISION_SHARPNESS: float = 3.0
## Foco num mutante: aproxima e chega rápido.
const FOCUS_ZOOM: float = 0.6
const FOCUS_SHARPNESS: float = 9.0
## Distância entre jogadores que ainda cabe sem abrir, e o máximo que a câmera abre.
const GROUP_FIT: float = 7.0
const GROUP_MAX: float = 1.5
## Metros além do chão do alto da tela: poço e buraco também aparecem.
const BELOW_FLOOR: float = 10.0

@export var settings: IsoCameraSettings
@export var target_path: NodePath

## Quanto o campo de visão abre (1 = normal); a câmera desliza até lá.
var vision: float = 1.0

## Abertura a mais numa cena, por cima do campo de visão; 1 = nenhuma.
var pull_back: float = 1.0

## O foco já aconteceu nesta sala.
var focus_used: bool = false

## Outros corpos que precisam caber na tela (co-op).
var companions: Array[Node3D] = []

## No online, o agente desta máquina: a câmera o segue no lugar do agente do host.
var viewed: AgentCube

var _target: Node3D
var _focus: Node3D
## No foco: quanto do campo normal aparece, e quanto o corpo sai do meio, em alturas de tela.
var _focus_zoom: float = FOCUS_ZOOM
var _focus_side: float = 0.0
var _offset: Vector3 = Vector3.ZERO
var _trauma: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _noise: FastNoiseLite = FastNoiseLite.new()
var _time: float = 0.0


## Posição da câmera relativa ao alvo, a partir de inclinação, giro e distância.
static func compute_offset(pitch_deg: float, yaw_deg: float, dist: float) -> Vector3:
	var pitch: float = deg_to_rad(pitch_deg)
	var back: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw_deg))
	return (back * cos(pitch) + Vector3.UP * sin(pitch)) * dist


## Tamanho do tremor para um trauma (0 a 1): cresce ao quadrado.
static func shake_amount(trauma: float) -> float:
	var t: float = clampf(trauma, 0.0, 1.0)
	return t * t


## Trauma depois de um quadro de decaimento.
static func decay_trauma(trauma: float, rate: float, delta: float) -> float:
	return maxf(trauma - rate * delta, 0.0)


func _ready() -> void:
	if settings == null:
		settings = IsoCameraSettings.new()
	_noise.seed = 3
	_noise.frequency = 1.0
	projection = PROJECTION_ORTHOGONAL
	size = settings.ortho_size
	_offset = compute_offset(settings.pitch_deg, settings.yaw_deg, settings.distance)
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	var focus: Vector3 = _target.global_position if _target else Vector3.ZERO
	look_at_from_position(focus + _offset, focus, Vector3.UP)
	_fit_reach()


func _physics_process(delta: float) -> void:
	_fit_reach()
	if is_focused():
		var near: float = 1.0 - exp(-FOCUS_SHARPNESS * delta)
		var tall: float = settings.ortho_size * _focus_zoom
		var aside: Vector3 = global_basis.x * tall * _focus_side
		global_position = global_position.lerp(_focus.global_position + _offset + aside, near)
		size = lerpf(size, tall, near)
		return
	if _target != null:
		# Aberta, ela também se afasta, para nada alto passar por trás dela.
		var wanted: Vector3 = _center() + _offset * pull_back
		var weight: float = 1.0 - exp(-settings.follow_sharpness * delta)
		global_position = global_position.lerp(wanted, weight)
	var wide: float = settings.ortho_size * vision * _spread() * pull_back
	size = lerpf(size, wide, 1.0 - exp(-VISION_SHARPNESS * delta))
	_update_shake(delta)


## Enxerga só até o chão do alto da tela. Sem perspectiva, o Godot reparte a sombra do sol por todo
## este alcance: com o padrão de 4000 m ela vira um pontilhado em volta dos pés.
func _fit_reach() -> void:
	var pitch: float = deg_to_rad(settings.pitch_deg)
	far = (global_position.y + size * 0.5 * cos(pitch)) / sin(pitch) + BELOW_FLOOR


## Passa a seguir outro corpo, deslizando até ele.
func follow(target: Node3D) -> void:
	_target = target
	companions = []


func is_following(target: Node3D) -> bool:
	return _target == target


## Meio do grupo: o alvo e quem joga junto.
func _center() -> Vector3:
	if is_instance_valid(viewed) and _target is AgentCube:
		return viewed.global_position
	var sum: Vector3 = _target.global_position
	for other: Node3D in companions:
		sum += other.global_position
	return sum / (companions.size() + 1)


func _spread() -> float:
	var far: float = 0.0
	for other: Node3D in companions:
		far = maxf(far, other.global_position.distance_to(_target.global_position))
	return clampf(far / GROUP_FIT, 1.0, GROUP_MAX)


## Mostra um corpo de perto, mesmo com o jogo parado, até `end_focus`.
func focus_on(body: Node3D) -> void:
	show_aside(body, FOCUS_ZOOM, 0.0)
	focus_used = true


## O mesmo, com outra aproximação e o corpo fora do meio, ao lado de uma tela aberta.
func show_aside(body: Node3D, zoom: float, side: float) -> void:
	_focus = body
	_focus_zoom = zoom
	_focus_side = side
	process_mode = Node.PROCESS_MODE_ALWAYS


func end_focus() -> void:
	_focus = null
	process_mode = Node.PROCESS_MODE_INHERIT


func is_focused() -> bool:
	return is_instance_valid(_focus)


## Soma trauma (tremor) e um chute curto na direção do golpe, no plano do chão.
func add_trauma(amount: float, world_dir: Vector3 = Vector3.ZERO) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)
	if world_dir.length_squared() > 0.0001:
		var local: Vector3 = global_basis.inverse() * world_dir.normalized()
		_kick = Vector2(local.x, local.y).normalized() * settings.kick_distance


func get_trauma() -> float:
	return _trauma


func _update_shake(delta: float) -> void:
	_time += delta
	_trauma = decay_trauma(_trauma, settings.shake_decay, delta)
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-25.0 * delta))
	var amount: float = shake_amount(_trauma) * settings.shake_max_offset
	var f: float = _time * settings.shake_frequency
	var share: float = GameSettings.value("shake")
	h_offset = (_noise.get_noise_2d(f, 0.0) * amount + _kick.x) * share
	v_offset = (_noise.get_noise_2d(0.0, f) * amount + _kick.y) * share


## Giro da câmera em graus, usado para transformar a entrada em direção no mundo.
func get_yaw_deg() -> float:
	return settings.yaw_deg if settings else 45.0
