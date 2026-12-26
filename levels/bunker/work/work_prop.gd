class_name WorkProp
extends Node3D
## O objeto em que se trabalha, visto de fora: a peça, o que se mexe nela e as réguas de luzes. Só
## desenho. A frente é +Z.

## Quanto leva para abrir o que só se mexe no fim, e a velocidade do que segue girando.
const OPEN_SECONDS: float = 0.55
const RUN_TURNS: float = 2.5

var kind: WorkKind
var parts: Array[Node3D] = []
var strips: Array[LampStrip] = []
## O lugar da mesa em que se trabalha agora.
var section: int = 0:
	set(value):
		if value != section:
			show_section(section, 0.0)
			section = value
			_shown = -1.0

var _shown: float = -1.0
var _busy: bool = false


static func make(new_kind: WorkKind) -> WorkProp:
	var prop: WorkProp = WorkProp.new()
	prop.kind = new_kind
	if new_kind.model:
		prop.add_child(new_kind.model.instantiate())
		for i: int in new_kind.sections if new_kind.lamps_wide > 0.0 else 0:
			var strip: LampStrip = LampStrip.make(new_kind.lamps_wide)
			strip.position = new_kind.lamps_at + Vector3.RIGHT * new_kind.section_at(i)
			strip.rotation.x = -deg_to_rad(new_kind.lamps_tilt)
			prop.add_child(strip)
			prop.strips.append(strip)
	for part: WorkPart in new_kind.parts:
		var node: Node3D = part.model.instantiate()
		node.transform = part.pose(0.0)
		var holder: Node3D = prop if part.carried_by < 0 else prop.parts[part.carried_by]
		holder.add_child(node)
		prop.parts.append(node)
	prop.set_process(false)
	return prop


## `done` de 0 a 1; `busy` se alguém trabalha nele agora.
func show_work(done: float, busy: bool) -> void:
	if done == _shown and busy == _busy:
		return
	_shown = done
	_busy = busy
	if kind.sections > 1:
		show_section(section, done, busy)
		return
	if not strips.is_empty():
		strips[0].show_part(done, busy)
	for i: int in parts.size():
		if not kind.parts[i].at_end:
			parts[i].transform = kind.parts[i].pose(done)


## Onde a pessoa para na frente deste lugar da mesa.
func section_spot(index: int) -> Vector3:
	return to_global(Vector3(kind.section_at(index), 0.0, kind.size.y * 0.5 + 0.5))


## O que acende neste lugar da mesa.
func section_objects(index: int) -> Array[Node3D]:
	return [parts[index], strips[index]] as Array[Node3D]


func show_section(index: int, done: float, busy: bool = false) -> void:
	strips[index].show_part(done, busy)
	parts[index].transform = kind.parts[index].pose(done)


## O trabalho acabou: abre o que era para abrir e deixa girando o que é motor.
func finish() -> void:
	show_work(1.0, false)
	for i: int in parts.size():
		if kind.parts[i].at_end:
			var open: Tween = create_tween().set_trans(Tween.TRANS_CUBIC)
			open.tween_method(_pose.bind(i), 0.0, 1.0, OPEN_SECONDS)
	set_process(kind.parts.any(func(part: WorkPart) -> bool: return part.runs_on))


func _process(delta: float) -> void:
	for i: int in parts.size():
		if kind.parts[i].runs_on:
			parts[i].rotate_object_local(kind.parts[i].turn.normalized(), TAU * RUN_TURNS * delta)


func _pose(done: float, index: int) -> void:
	parts[index].transform = kind.parts[index].pose(done)
