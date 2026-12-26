class_name AgentShot
extends Node3D
## Tiro com laser de mira: segurar mira, soltar atira. A arma automática atira enquanto
## segura. O laser aparece pelo menos a preparação inteira, para o aliado ver.
## Acerta o primeiro corpo, aliado ou não.

signal fired(target: Damageable)

## Amarelo = dano do jogador (código de cores).
const COLOR: Color = Color(1.0, 0.9, 0.52, 0.75)
const TRACER_FRAMES: int = 5
const TRACER_WIDTH: float = 0.3
## Traço do aliado: cinza e fino.
const ALLY_WIDTH: float = 0.12

## Todas as armas; o número do agente escolhe a dele.
@export var weapons: Array[WeaponData] = []

var magazine: WeaponMagazine
## Fração do tempo normal de recarga, em todas as armas.
var reload_time: float = 1.0
## Tiro da arma atual.
var shot: AttackData:
	get:
		return magazine.data.shot

var _magazines: Dictionary = {}
var _aim_frames: int = -1
var _release_asked: bool = false
var _cooldown: int = 0
var _tracer_left: int = 0
var _warned: AgentMarker
var _beam: MeshInstance3D
var _laser: StandardMaterial3D = FxArt.line(COLOR)
var _tracer: ShaderMaterial = FxArt.ink(FxArt.STREAK)
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()
var _sfx_reload: AudioStreamPlayer = AudioStreamPlayer.new()
var _sfx_coin: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _agent: AgentCube = get_parent() as AgentCube
@onready var _aim: AgentAim = $"../Aim"
@onready var _model: AgentLook = $"../Model"


func _ready() -> void:
	_beam = FxArt.strip(_laser)
	_beam.top_level = true
	_beam.visible = false
	add_child(_beam)
	_sfx_coin.name = "Coin"
	Sfx.dress(_sfx_coin, &"coin")
	add_child(_sfx_coin)
	add_child(_sfx)
	Sfx.dress(_sfx_reload, &"reload")
	add_child(_sfx_reload)
	equip_for_number(_agent.number())


## Pega a arma do número. Cada arma guarda as balas que tinha.
func equip_for_number(number: int) -> void:
	if magazine:
		cancel()
		magazine.interrupt()
	var weapon: WeaponData = WeaponData.for_number(weapons, number)
	if not _magazines.has(weapon):
		var fresh: WeaponMagazine = WeaponMagazine.new(weapon)
		fresh.reload_time = reload_time
		_magazines[weapon] = fresh
	magazine = _magazines[weapon]


## Começa a recarregar, soltando a mira. Andar e esquivar não interrompem; golpe, sim.
func reload() -> void:
	if _agent.is_down() or _agent.is_attacking() or not magazine.start_reload():
		return
	cancel()
	_click(0.8)


func interrupt_reload() -> void:
	magazine.interrupt()


func set_reload_time(value: float) -> void:
	reload_time = value
	for m: WeaponMagazine in _magazines.values():
		m.reload_time = value


## Se a arma atual gasta reserva e já gastou alguma.
func needs_ammo() -> bool:
	return magazine.reserve < magazine.data.reserve_size


func refill_reserve() -> void:
	for m: WeaponMagazine in _magazines.values():
		m.reserve = m.data.reserve_size


## Recruta novo: armas cheias e sem melhorias.
func refill() -> void:
	set_reload_time(1.0)
	for m: WeaponMagazine in _magazines.values():
		m.refill()


func is_aiming() -> bool:
	return _aim_frames >= 0


func begin_aim() -> void:
	if is_aiming() or _cooldown > 0 or _agent.is_down() or _agent.is_busy():
		return
	if not magazine.can_fire():
		return
	magazine.interrupt()
	_aim_frames = 0
	_release_asked = false


func release() -> void:
	_release_asked = is_aiming()


func cancel() -> void:
	_end_aim()
	_beam.visible = false


func _physics_process(_delta: float) -> void:
	_cooldown = maxi(_cooldown - 1, 0)
	_fade_tracer()
	_tick_reload()
	if _agent.is_player:
		_read_input()
	if not is_aiming() or _agent.hitstop.is_frozen():
		return
	var dir: Vector3 = _aim.direction()
	_agent.face_now(dir)
	_agent.move_multiplier = shot.move_multiplier
	var hit: Dictionary = _aim.cast(dir, shot.reach)
	_show_laser(dir, hit)
	_aim_frames += 1
	var wants_fire: bool = _release_asked or magazine.data.automatic
	if _agent.skills.gear == GearData.LASER and _ally_in_line(hit):
		return
	if wants_fire and _cooldown == 0 and _aim_frames >= shot.startup_frames:
		_fire(dir, hit)


func _read_input() -> void:
	if _agent.pilot.just_pressed(&"reload"):
		reload()
	if _agent.pilot.just_pressed(&"shoot") and magazine.is_empty():
		if not magazine.has_reserve():
			_click(0.5)
	if _agent.pilot.pressed(&"shoot"):
		# Botão já apertado não corta a recarga de bala em bala; um aperto novo, sim.
		if not magazine.is_reloading() or _agent.pilot.just_pressed(&"shoot"):
			begin_aim()
	elif is_aiming():
		release()


func _ally_in_line(hit: Dictionary) -> bool:
	var target: Damageable = AgentAim.damageable_of(hit)
	return target != null and target.team == Damageable.Team.AGENT


func _show_laser(dir: Vector3, hit: Dictionary) -> void:
	var target: Damageable = AgentAim.damageable_of(hit)
	var ally: bool = _ally_in_line(hit)
	_warn(target.body().get_node_or_null("Marker") as AgentMarker if ally else null)
	var s: AimSettings = _aim.settings
	if _tracer_left > 0:
		return
	# A mira do aliado da IA não aparece: ele já atira sem ninguém na linha.
	if _agent.driven:
		_beam.material_override = _laser
		_place_beam(dir, hit, s.laser_warn_width if ally else s.laser_width)


func _tick_reload() -> void:
	if _agent.is_down():
		return
	if magazine.is_empty() and not magazine.is_reloading() and _cooldown == 0:
		reload()
	match magazine.tick():
		WeaponMagazine.Event.ROUND_IN:
			_click(1.0)
		WeaponMagazine.Event.DONE:
			_click(1.3)


func play_coin() -> void:
	_sfx_coin.volume_db = -14.0 if _agent.is_player else -24.0
	_sfx_coin.play()


func _click(pitch: float) -> void:
	_sfx_reload.pitch_scale = pitch
	_sfx_reload.volume_db = -8.0 if _agent.is_player else -24.0
	_sfx_reload.play()


## Um tiro. Com desvio, o raio é refeito na direção torta.
func _fire(dir: Vector3, hit: Dictionary) -> void:
	if not magazine.spend():
		_end_aim()
		return
	_agent.idle.act()
	if _release_asked or not magazine.data.automatic or magazine.is_empty():
		_end_aim()
	var spread: float = magazine.data.spread_deg + _agent.gas.state.aim_spread_deg()
	if spread > 0.0:
		var bent: Vector3 = dir.rotated(Vector3.UP, deg_to_rad(randf_range(-spread, spread)))
		var bent_hit: Dictionary = _aim.cast(bent, shot.reach)
		# A IA já conferiu a linha reta: o desvio dela nunca acerta um amigo.
		if _agent.driven or not _ally_in_line(bent_hit):
			dir = bent
			hit = bent_hit
	_cooldown = shot.recovery_frames
	_draw_tracer(dir, hit)
	_tracer_left = TRACER_FRAMES
	_agent.recoil(dir)
	Sfx.dress(_sfx, magazine.data.sound, -7.0 if _agent.is_player else -17.0)
	_sfx.play()
	var target: Damageable = AgentAim.damageable_of(hit)
	var stopped: bool = target != null and shot.is_shot and target.blocks(dir)
	if target:
		target.take_hit(shot, dir, hit["position"], _agent.skills.power(), _agent)
	if target and not stopped:
		_pierce(dir, hit)
	if not hit.is_empty() and not stopped:
		_mark_hit(hit["position"], dir)
		GasPatch.light(get_tree(), hit["position"], GasPatch.SPARK)
	if _agent.get_camera():
		_agent.get_camera().add_trauma(shot.shake_trauma, -dir)
	_agent.skills.after_shot(target if not stopped else null)
	fired.emit(target)


## Caminho Longo alcance: segue pelos inimigos atrás do primeiro. Nunca chega em aliado.
func _pierce(dir: Vector3, first: Dictionary) -> void:
	var skip: Array[RID] = []
	var hit: Dictionary = first
	for i: int in int(_agent.skills.value(&"pierce")):
		skip.append(hit["rid"])
		hit = _aim.cast(dir, shot.reach, skip)
		var target: Damageable = AgentAim.damageable_of(hit)
		if target == null or target.team == Damageable.Team.AGENT or target.blocks(dir):
			break
		target.take_hit(shot, dir, hit["position"], _agent.skills.power(), _agent)
		_mark_hit(hit["position"], dir)
		_draw_tracer(dir, hit)


func _mark_hit(point: Vector3, dir: Vector3) -> void:
	if _agent.driven:
		HitSpark.spawn(_agent.get_parent(), point, HitSpark.COLOR_PLAYER, 0.8, -dir)
	else:
		HitSpark.dust(_agent.get_parent(), point)


func _draw_tracer(dir: Vector3, hit: Dictionary) -> void:
	FxArt.paint(_beam, COLOR if _agent.driven else HitSpark.DUST)
	FxArt.erode(_beam, 0.0)
	_beam.material_override = _tracer
	_place_beam(dir, hit, TRACER_WIDTH if _agent.driven else ALLY_WIDTH)


func _end_aim() -> void:
	if is_aiming():
		_agent.move_multiplier = 1.0
	_aim_frames = -1
	_release_asked = false
	_warn(null)


func _warn(marker: AgentMarker) -> void:
	if _warned == marker:
		return
	if _warned:
		_warned.set_in_fire_line(false)
	_warned = marker
	if _warned:
		_warned.set_in_fire_line(true)


func _fade_tracer() -> void:
	if _tracer_left <= 0:
		return
	_tracer_left -= 1
	FxArt.erode(_beam, 1.0 - float(_tracer_left) / TRACER_FRAMES)
	_beam.visible = _tracer_left > 0


func _place_beam(dir: Vector3, hit: Dictionary, width: float) -> void:
	var from: Vector3 = _agent.global_position + AgentAim.EYE
	var to: Vector3 = from + dir * shot.reach
	if not hit.is_empty():
		to = hit["position"]
	# Na tela o traço sai do cano; encostado no alvo, volta para o peito.
	var muzzle: Vector3 = _model.muzzle_position() if _model.is_shown() else from
	if (to - muzzle).dot(dir) > 0.3:
		from = muzzle
	_beam.visible = FxArt.stretch(_beam, from, to, width)
