class_name FloorDoor
extends StaticBody3D
## Porta entre duas salas. Desce para o chão quando um agente chega perto. Trancada, pisca
## vermelho; o atalho só abre para quem vem do lado fundo.

signal opened

const REACH: float = 2.4
const WIDTH: float = 3.0
const HEIGHT: float = 1.9
const OPEN_SECONDS: float = 0.28
## O que sobra da folha acima do chão quando ela abre.
const SILL: float = 0.03
## Quanto o batente desce para sumir inteiro.
const FRAME: float = 2.4
const LOCKED: Color = Color(0.85, 0.1, 0.17)
const FREE: Color = Color(0.86, 0.84, 0.92)
const BLOCKED: Color = Color(0.45, 0.45, 0.48)
## O alto da verga do batente e a profundidade da placa, na verga e na folha.
const BEAM: float = 2.13
const SIGN_DEPTH: Vector2 = Vector2(0.86, 0.22)

var link: FloorLink
## Fechada pela luta: não abre para ninguém.
var sealed: bool = false
## Luz de aviso: livre, trancada ou atalho visto do lado errado.
var light: StandardMaterial3D = GasFx.material(FREE)
## O que a sala do outro lado paga; a placa mostra.
var prize: FloorRoom.Prize = FloorRoom.Prize.NONE:
	set(value):
		prize = value
		refresh()
var plate: DoorSign = DoorSign.new()

var _open: bool = false
var _was_open: bool = false
## 1 = no fundo da sala de quem joga, inteira; 0 = na frente dela, cortada como a parede.
var _raised: float = 1.0
## Quanto a folha já desceu para abrir, de 0 a 1.
var _sunk: float = 0.0
var _panel: Node3D = Node3D.new()
var _frame: Node3D = Node3D.new()
var _lamp: Light3D
var _power: bool = true
var _shape: CollisionShape3D = CollisionShape3D.new()
var _sfx: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func setup(new_link: FloorLink) -> void:
	link = new_link
	collision_layer = 1
	collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(WIDTH, HEIGHT, 0.5)
	_shape.shape = box
	_shape.position.y = HEIGHT * 0.5
	add_child(_shape)
	add_child(_panel)
	add_child(_frame)
	add_child(plate)
	Sfx.dress(_sfx, &"door", -6.0)
	add_child(_sfx)
	refresh()


## Peça que desce quando a porta abre.
func add_leaf(mesh: Mesh, at: Vector3) -> void:
	_panel.add_child(_part(mesh, at))


## Batente: só aparece com a parede do fundo inteira.
func add_frame(part: Node3D) -> void:
	_frame.add_child(part)


## Lâmpada do batente, da cor do aviso.
func add_lamp(light_node: Light3D, at: Vector3) -> void:
	_lamp = light_node
	_lamp.position = at
	add_child(_lamp)
	refresh()


func set_raised(amount: float) -> void:
	if amount != _raised:
		_raised = amount
		_settle()


func set_power(on: bool) -> void:
	_power = on
	_settle()


func is_open() -> bool:
	return _open


## Se quem está neste ponto consegue abrir.
func lets_through(from: Vector2i) -> bool:
	if sealed or link.kind == FloorLink.Kind.LOCKED:
		return false
	return link.kind != FloorLink.Kind.SHORTCUT or from == link.to


func unlock() -> void:
	link.kind = FloorLink.Kind.OPEN
	refresh()


func refresh() -> void:
	var color: Color = FREE
	var shown: DoorSign.Kind = prize as int as DoorSign.Kind
	if sealed or link.kind == FloorLink.Kind.LOCKED:
		color = LOCKED
		shown = DoorSign.Kind.LOCK
	elif prize != FloorRoom.Prize.NONE:
		color = DoorSign.color_of(shown)
	elif link.kind == FloorLink.Kind.SHORTCUT:
		color = BLOCKED
	plate.show_kind(shown)
	_place_sign()
	light.albedo_color = Color(color, 0.95)
	if _lamp:
		_lamp.light_color = color


func open() -> void:
	if _open:
		return
	# Aberto uma vez, o atalho vale dos dois lados.
	link.kind = FloorLink.Kind.OPEN
	refresh()
	_move(true)
	opened.emit()


## Fecha para a luta. Depois dela, só reabre a que já estava aberta: a sala que ninguém viu
## continua por descobrir.
func seal(on: bool) -> void:
	if sealed == on:
		return
	sealed = on
	refresh()
	if on:
		_was_open = _open
		if _open:
			_move(false)
	elif _was_open:
		_move(true)


func _move(down: bool) -> void:
	_open = down
	_shape.set_deferred("disabled", down)
	_sfx.play()
	create_tween().tween_method(_sink, _sunk, 1.0 if down else 0.0, OPEN_SECONDS)


func _sink(amount: float) -> void:
	_sunk = amount
	_settle()


## A folha fica na mais baixa das duas alturas: a da porta aberta e a da parede cortada. Ela
## encolhe em vez de descer, porque na beirada do mapa não há piso para esconder o resto.
func _settle() -> void:
	var tall: float = minf(lerpf(WallShape.LOW, HEIGHT, _raised), lerpf(HEIGHT, SILL, _sunk))
	_panel.scale.y = tall / HEIGHT
	_panel.visible = _sunk < 1.0
	_frame.position.y = -FRAME * (1.0 - _raised)
	_frame.visible = _raised > 0.0
	if _lamp:
		_lamp.visible = _power and _raised > 0.0
	_place_sign()


func _place_sign() -> void:
	var framed: bool = _raised > 0.0 and _frame.get_child_count() > 0
	var beam: float = BEAM - FRAME * (1.0 - _raised) if framed else 0.0
	var leaf: float = HEIGHT * _panel.scale.y if _panel.visible else 0.0
	plate.settle(maxf(beam, 0.0), leaf, SIGN_DEPTH.x if beam > leaf else SIGN_DEPTH.y)


func _part(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	return node
