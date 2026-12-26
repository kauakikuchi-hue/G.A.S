class_name ShopFront
extends ShopStage
## O balcão visto pelo freguês: o barman atendendo, em cima do balcão o que está escolhido na tela
## e a câmera de frente. O barman fica na origem e o freguês em +Z. Só enfeite: quem compra e
## quanto custa é da loja.

## Quem pode estar na frente da câmera: a equipe e a clientela.
const CROWD: StringName = &"crowd"
const GOODS: String = "res://levels/lobby/props/goods/%s.glb"
const TOP: float = 0.873
## O estrado do barman: sem ele, o corpo pequeno some atrás do balcão.
const STEP: float = 0.42
## A mercadoria fica ao lado do barman, sem tapar o rosto; ele cede este tanto para ela caber.
const SIDE: float = 0.69
const YIELD: float = 0.165
const GROW: float = 1.2
## Peça larga encolhe até caber entre ele e a janela, em qualquer giro.
const WIDEST: float = 0.45
const LENS: float = 36.0
## Altura e distância da câmera, a partir do balcão.
const EYE_HEIGHT: float = 1.86
const EYE_AWAY: float = 2.3
const TILT: float = -0.14
## Do pé do barman até em cima da cabeça, de onde sai o balão.
const HEAD: float = 1.42
const HOP: float = 0.09
const TURN_TIME: float = 0.2
const RESTOCK_TIME: float = 0.82
const STEP_BACK: Vector3 = Vector3(0.0, 0.0, -0.24)

var barman: Patron

var _counter: float = 1.0
var _home: Vector3 = Vector3.ZERO
var _facing: float = 0.0
var _camera: FrontCamera
var _prop: StringName = &""
var _good: Node3D
var _lamp: OmniLight3D = OmniLight3D.new()
var _hidden: Array[Node3D] = []
var _show: Tween
var _time: float = 0.0


## `counter` é a distância do barman ao meio do balcão.
func setup(who: Patron, counter: float) -> ShopFront:
	barman = who
	_counter = counter
	return self


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lamp.light_color = Color(1.0, 0.95, 0.98)
	_lamp.light_energy = 0.0
	_lamp.omni_range = 1.5
	_lamp.position = Vector3(SIDE, TOP + 0.75, _counter + 0.55)
	add_child(_lamp)


## Chama a câmera; quem estiver na frente dela some enquanto durar.
func open() -> void:
	barman.process_mode = Node.PROCESS_MODE_ALWAYS
	_home = barman.position
	_facing = barman.rotation.y
	barman.rest("lean")
	barman.act("greet")
	var away: float = _counter + EYE_AWAY
	for node: Node in get_tree().get_nodes_in_group(CROWD):
		var body: Node3D = node as Node3D
		var at: Vector3 = to_local(body.global_position)
		if body.visible and at.z > _counter and at.z < away + 0.8 and absf(at.x) < 3.5:
			body.visible = false
			_hidden.append(body)
	# Os dois juntos no meio do lado livre da tela de compras.
	var half: float = tan(deg_to_rad(LENS) * 0.5)
	var across: float = ShopScreen.ASIDE * 2.0 * half * away + YIELD
	var eye: Transform3D = Transform3D(
		Basis(Vector3.RIGHT, TILT), Vector3(across, EYE_HEIGHT, away)
	)
	_camera = FrontCamera.new()
	add_child(_camera)
	var lens: float = rad_to_deg(2.0 * atan(half * ShopScreen.stretch(get_viewport())))
	_camera.fly(get_viewport().get_camera_3d(), global_transform * eye, away - 0.3, lens)


func close() -> void:
	for body: Node3D in _hidden:
		if is_instance_valid(body):
			body.visible = true
	_hidden = []
	_take_away()
	if is_instance_valid(_camera):
		_camera.leave()
	if is_instance_valid(barman):
		barman.rest("bartend")
		barman.process_mode = Node.PROCESS_MODE_INHERIT


## Põe no balcão a peça deste cartão, no lugar da que estava. O que já foi vendido não volta.
func pick(row: ShopRow) -> void:
	var prop: StringName = &"" if row.is_gone else row.prop
	if prop == _prop:
		return
	_take_away()
	_prop = prop
	if prop:
		_put(prop)


## Empurra a peça para o freguês e ela sai de cena.
func hand_over() -> void:
	barman.act("serve")
	if not is_instance_valid(_good):
		return
	var good: Node3D = _good
	_good = null
	_prop = &""
	var tween: Tween = good.create_tween()
	tween.tween_interval(0.2)
	tween.tween_property(good, "position", good.position + Vector3(0.0, 0.0, 0.42), 0.16).set_trans(
		Tween.TRANS_QUAD
	)
	tween.tween_property(good, "position:y", TOP + 0.9, 0.24).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_IN
	)
	tween.parallel().tween_property(good, "scale", Vector3.ONE * 0.05, 0.24).set_ease(Tween.EASE_IN)
	tween.tween_callback(good.queue_free)


func refuse() -> void:
	barman.act("refuse")


## Ele recolhe tudo, vira para a estante e volta com outras coisas.
func restock() -> void:
	_take_away()
	if _show:
		_show.kill()
	barman.rest("lean")
	var back: Vector3 = (
		barman.get_parent_node_3d().global_basis.inverse() * global_basis * STEP_BACK
	)
	_show = create_tween()
	_turn(_facing - PI, _home + back)
	_show.tween_callback(barman.act.bind("restock"))
	_show.tween_interval(RESTOCK_TIME)
	_turn(_facing - TAU, _home)
	_show.tween_callback(func() -> void: barman.rotation.y = _facing)
	_show.tween_callback(barman.act.bind("greet"))


func speaks() -> bool:
	return true


func mouth() -> Vector3:
	return global_position + Vector3.UP * (STEP + HEAD)


func _turn(angle: float, at: Vector3) -> void:
	_show.tween_property(barman, "rotation:y", angle, TURN_TIME).set_trans(Tween.TRANS_SINE)
	_show.parallel().tween_property(barman, "position", at, TURN_TIME)


## A peça flutua um pouco e gira devagar, com a luz em cima.
func _process(delta: float) -> void:
	_time += delta
	var lit: bool = is_instance_valid(_good)
	var ease_in: float = 1.0 - exp(-12.0 * delta)
	_lamp.light_energy = lerpf(_lamp.light_energy, 1.1 if lit else 0.0, ease_in)
	if lit:
		var lift: float = HOP + 0.012 * sin(_time * 3.2)
		_good.position.y = lerpf(_good.position.y, TOP + lift, ease_in)
		_good.rotation.y += delta * 1.1


func _put(prop: StringName) -> void:
	_good = (load(GOODS % prop) as PackedScene).instantiate() as Node3D
	add_child(_good)
	var box: Vector3 = InteractGlow.box_of([_good] as Array[Node3D]).size
	var grow: float = minf(GROW, WIDEST / Vector2(box.x, box.z).length())
	_good.position = Vector3(SIDE, TOP + 0.35, _counter + 0.1)
	_good.scale = Vector3.ONE * 0.01
	_good.create_tween().tween_property(_good, "scale", Vector3.ONE * grow, 0.2).set_trans(
		Tween.TRANS_BACK
	)


func _take_away() -> void:
	if is_instance_valid(_good):
		_good.queue_free()
	_good = null
	_prop = &""
