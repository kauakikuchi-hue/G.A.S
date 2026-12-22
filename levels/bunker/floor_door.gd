class_name FloorDoor
extends StaticBody3D
## Porta entre duas salas. Desce para o chão quando um agente chega perto. Trancada, pisca
## vermelho; o atalho só abre para quem vem do lado fundo.

signal opened

const REACH: float = 2.4
const WIDTH: float = 3.0
const HEIGHT: float = 1.9
const OPEN_SECONDS: float = 0.28
const LOCKED: Color = Color(0.85, 0.2, 0.15)
const FREE: Color = Color(0.55, 0.85, 1.0)
const BLOCKED: Color = Color(0.45, 0.45, 0.48)

var link: FloorLink
## Fechada pela luta: não abre para ninguém.
var sealed: bool = false

var _open: bool = false
var _was_open: bool = false
var _light: StandardMaterial3D = GasFx.material(FREE)
var _panel: Node3D = Node3D.new()
var _shape: CollisionShape3D = CollisionShape3D.new()
var _sfx: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func setup(new_link: FloorLink, wall: Material) -> void:
	link = new_link
	collision_layer = 1
	collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(WIDTH, HEIGHT, 0.5)
	_shape.shape = box
	_shape.position.y = HEIGHT * 0.5
	add_child(_shape)
	for side: float in [-1.0, 1.0]:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(WIDTH * 0.5 - 0.03, HEIGHT, 0.36)
		mesh.material = wall
		_part(mesh, Vector3(side * WIDTH * 0.25, HEIGHT * 0.5, 0.0))
	var strip: BoxMesh = BoxMesh.new()
	strip.size = Vector3(WIDTH * 0.8, 0.1, 0.42)
	strip.material = _light
	_part(strip, Vector3(0.0, HEIGHT * 0.72, 0.0))
	add_child(_panel)
	_sfx.stream = SfxSynth.make_gas()
	_sfx.pitch_scale = 1.8
	_sfx.volume_db = -12.0
	add_child(_sfx)
	refresh()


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
	if sealed or link.kind == FloorLink.Kind.LOCKED:
		color = LOCKED
	elif link.kind == FloorLink.Kind.SHORTCUT:
		color = BLOCKED
	_light.albedo_color = Color(color, 0.95)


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
	var tween: Tween = create_tween()
	var to: float = -HEIGHT + 0.03 if down else 0.0
	tween.tween_property(_panel, "position:y", to, OPEN_SECONDS)
	tween.tween_callback(func() -> void: _panel.visible = not down)
	_panel.visible = true


func _part(mesh: Mesh, at: Vector3) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	_panel.add_child(node)
