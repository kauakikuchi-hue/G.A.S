class_name WallRun
extends RefCounted
## Um trecho reto de parede do fundo, de canto a porta, e o que vai preso nele: colunas, cano ou
## duto, lâmpadas e um equipamento a cada vão.

enum Kind { PIPES, DUCT, BARE }

const SIDE: int = FloorMap.CELL
const HOME: String = "res://levels/bunker/surface/"
const STEEL: Material = preload(HOME + "aco_sala.tres")
const PIPE: Material = preload(HOME + "cano_sala.tres")
## Um vão entre colunas.
const BAY: float = 3.0
const TALL: float = WallShape.FULL
const LAMP_HEIGHT: float = 1.86
## A luz sai da parede: assim ela também clareia a própria parede.
const LAMP_OUT: float = 1.3

## Começo do trecho, no chão da sala.
var from: Vector2 = Vector2.ZERO
var length: float = 0.0
## Virado para +z; senão, para +x.
var faces_z: bool = true


## Todos os trechos de parede alta que olham para a câmera e têm chão na frente.
static func find(parts: PackedByteArray) -> Array[WallRun]:
	var found: Array[WallRun] = []
	for faces_z: bool in [true, false]:
		for line: int in SIDE - 1:
			var open: WallRun = null
			for i: int in range(1, SIDE):
				var at: Vector2i = Vector2i(i, line) if faces_z else Vector2i(line, i)
				var ahead: Vector2i = at + (Vector2i.DOWN if faces_z else Vector2i.RIGHT)
				var clear: bool = (
					parts[at.y * SIDE + at.x] == WallShape.Part.BACK
					and parts[ahead.y * SIDE + ahead.x] == WallShape.Part.NONE
				)
				if not clear:
					open = null
					continue
				if open == null:
					open = WallRun.new()
					open.faces_z = faces_z
					open.from = Vector2(i, line + 1) if faces_z else Vector2(line + 1, i)
					found.append(open)
				open.length += 1.0
	return found.filter(func(run: WallRun) -> bool: return run.length >= 2.0)


## O trecho mais comprido, onde cabe o que precisa ser lido na parede.
static func widest(runs: Array[WallRun]) -> WallRun:
	var best: WallRun = runs[0]
	for run: WallRun in runs:
		if run.length > best.length:
			best = run
	return best


## Lugar a `along` metros do começo, `out` da parede e `up` do chão, já virado para a sala.
func place(along: float, up: float, out: float) -> Transform3D:
	if faces_z:
		return Transform3D(Basis.IDENTITY, Vector3(from.x + along, up, from.y + out))
	# Virada para +x, o comprimento da peça corre para -z.
	return Transform3D(
		Basis(Vector3.UP, PI * 0.5), Vector3(from.x + out, up, from.y + length - along)
	)


func bays() -> int:
	return maxi(roundi(length / BAY), 1)


## Meio de cada vão, contado do começo.
func bay_middle(i: int) -> float:
	return (i + 0.5) * length / bays()


## Colunas e canos, somados na malha da sala.
func build(steel: SurfaceTool, pipe: SurfaceTool, kind: Kind) -> void:
	for i: int in bays() + 1:
		var along: float = clampf(i * length / bays(), 0.28, length - 0.28)
		_box(steel, along, Vector3(0.2, TALL, 0.2), TALL * 0.5, 0.1)
		_box(steel, along, Vector3(0.3, 0.1, 0.28), 0.05, 0.14)
	if kind == Kind.PIPES:
		_tube(pipe, 1.56, 0.17, 0.2)
		_tube(pipe, 1.25, 0.08, 0.16)
		for i: int in bays() * 2 + 1:
			var along: float = clampf(i * length / (bays() * 2), 0.06, length - 0.06)
			_ring(pipe, along, 1.56, 0.215, 0.2)
			_ring(pipe, along, 1.25, 0.11, 0.16)
	elif kind == Kind.DUCT:
		_box(steel, length * 0.5, Vector3(length - 0.1, 0.36, 0.34), 1.6, 0.19)
		for i: int in bays() * 2 + 1:
			var along: float = clampf(i * length / (bays() * 2), 0.08, length - 0.08)
			_box(steel, along, Vector3(0.05, 0.42, 0.38), 1.6, 0.2)


func _box(tool: SurfaceTool, along: float, size: Vector3, up: float, out: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	tool.append_from(box, 0, place(along, up, out))


func _tube(tool: SurfaceTool, up: float, radius: float, out: float) -> void:
	_cylinder(tool, length * 0.5, up, radius, length, out)


func _ring(tool: SurfaceTool, along: float, up: float, radius: float, out: float) -> void:
	_cylinder(tool, along, up, radius, 0.07, out)


func _cylinder(
	tool: SurfaceTool, along: float, up: float, radius: float, long: float, out: float
) -> void:
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = long
	tube.radial_segments = 12
	tube.rings = 0
	tool.append_from(tube, 0, place(along, up, out).rotated_local(Vector3.BACK, PI * 0.5))
