class_name BoneTurn
extends RefCounted
## Pose feita por código, por cima da animação do quadro. Direções no espaço do esqueleto: frente
## é +Z e esquerda é +X.


## Gira o osso até a ponta dele olhar para `wanted`; `weight` vai de 0 (nada) a 1 (inteiro).
static func point(
	skeleton: Skeleton3D, bone: String, tip: String, wanted: Vector3, weight: float = 1.0
) -> void:
	var from: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	var to: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(tip)).origin
	var full: Quaternion = Quaternion((to - from).normalized(), wanted.normalized())
	turn(skeleton, bone, Quaternion.IDENTITY.slerp(full, weight))


## Leva a mão até `spot`, dobrando o cotovelo para o lado de `elbow`. `arm` traz os três ossos:
## braço, antebraço e mão. Longe demais, o braço estica na direção certa.
static func reach(
	skeleton: Skeleton3D, arm: Array[String], spot: Vector3, elbow: Vector3, weight: float = 1.0
) -> void:
	var joints: Array[Vector3] = []
	for bone: String in arm:
		joints.append(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)
	var upper: float = joints[0].distance_to(joints[1])
	var lower: float = joints[1].distance_to(joints[2])
	var way: Vector3 = (spot - joints[0]).normalized()
	var far: float = clampf(
		joints[0].distance_to(spot), absf(upper - lower) + 0.001, (upper + lower) * 0.999
	)
	var along: float = (upper * upper + far * far - lower * lower) / (2.0 * far)
	var aside: Vector3 = (
		elbow.slide(way).normalized() * sqrt(maxf(upper * upper - along * along, 0.0))
	)
	point(skeleton, arm[0], arm[1], way * along + aside, weight)
	var bent: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(arm[1])).origin
	point(skeleton, arm[1], arm[2], joints[0] + way * far - bent, weight)


static func turn(skeleton: Skeleton3D, bone_name: String, by: Quaternion) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	var parent: int = skeleton.get_bone_parent(bone)
	var above: Quaternion = skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	var local: Quaternion = skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, above.inverse() * by * above * local)
