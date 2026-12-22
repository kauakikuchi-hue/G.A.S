class_name HeroMeteor
extends Hero
## Resolve tudo: cai do céu e acaba com o vilão, com a equipe e com a run.

const HEIGHT: float = 46.0
const SHADOW: float = 8.0

var _frame: int = 0
var _shadow: MeshInstance3D = MeshInstance3D.new()
var _shadow_mat: StandardMaterial3D = GasFx.material(Color(0.0, 0.0, 0.0, 0.0))


func _ready() -> void:
	super()
	_drop_left = 0
	_body.position.y = HEIGHT
	var fire: SphereMesh = SphereMesh.new()
	fire.radius = 1.5
	fire.height = 3.0
	fire.material = GasFx.material(Color(1.0, 0.5, 0.1, 0.55))
	var flame: MeshInstance3D = MeshInstance3D.new()
	flame.mesh = fire
	flame.position.y = 1.0
	_body.add_child(flame)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = SHADOW
	disc.bottom_radius = SHADOW
	disc.height = 0.01
	disc.material = _shadow_mat
	_shadow.mesh = disc
	_shadow.position.y = 0.05
	_shadow.scale = Vector3(0.05, 1.0, 0.05)
	add_child(_shadow)
	_play("fall")


func _act(_delta: float) -> void:
	_frame += 1
	var t: float = minf(float(_frame) / data.fall_frames, 1.0)
	_body.position.y = HEIGHT * (1.0 - t * t)
	_shadow.scale = Vector3(maxf(t, 0.05), 1.0, maxf(t, 0.05))
	_shadow_mat.albedo_color.a = 0.65 * t
	if _frame % 12 == 0:
		_quake(0.12 + 0.3 * t)
	if _frame == data.fall_frames:
		_impact()


## Acerta todo mundo, sem perguntar de que lado cada um está.
func _impact() -> void:
	_done = true
	_shadow.visible = false
	_quake(1.0)
	for size: float in [4.0, 8.0, 13.0]:
		GasFx.ring(get_parent(), global_position, size, data.color)
	fight.whiteout()
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		life.invulnerable = false
		life.take_hit(data.strike, Vector3.ZERO, life.body().global_position)
	_play("cheer")
