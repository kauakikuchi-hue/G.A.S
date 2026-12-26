class_name ReactionMark
extends Node3D
## Corte roxo aberto num corpo marcado pela Ceifa; anda com ele até o golpe que o derruba.

const SIZE: float = 2.2

var _target: Damageable
var _cuts: Array[MeshInstance3D] = []


static func put(target: Damageable) -> ReactionMark:
	var mark: ReactionMark = ReactionMark.new()
	mark._target = target
	mark.top_level = true
	target.body().get_parent().add_child(mark)
	return mark


func _ready() -> void:
	for color: Color in [ReactionFx.HOT, Color.WHITE]:
		var cut: MeshInstance3D = FxArt.stroke(FxArt.STREAK, color)
		add_child(cut)
		_cuts.append(cut)
	_follow()


func _process(_delta: float) -> void:
	if not is_instance_valid(_target) or not _target.is_alive():
		queue_free()
		return
	_follow()


func _follow() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var right: Vector3 = camera.global_basis.x if camera else Vector3.RIGHT
	var near: Vector3 = camera.global_basis.z if camera else Vector3.BACK
	var enemy: EnemyCube = _target.body() as EnemyCube
	var tall: float = enemy.stats.body_size.y if enemy else 1.0
	# Um pouco para o lado da câmera, para o corpo não engolir o corte.
	var at: Vector3 = (
		_target.body().global_position + Vector3.UP * tall * 0.6 + near * ReactionFx.LIFT
	)
	var half: Vector3 = (right + Vector3.UP * 0.8).normalized() * SIZE * 0.5
	FxArt.stretch(_cuts[0], at + half, at - half, 0.7)
	FxArt.stretch(_cuts[1], at + half * 0.8, at - half * 0.8, 0.25)
