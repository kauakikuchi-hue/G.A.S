class_name CapeSprings
extends SpringBoneSimulator3D
## Três filas de ossos da capa balançando atrás do corpo. As cápsulas evitam que ela entre nele.

const ROWS: Array[String] = ["L", "C", "R"]
## Osso, raio e altura de cada cápsula.
const BODY: Array[Array] = [
	["Waist", 0.115, 0.26],
	["Hip", 0.12, 0.25],
	["L_Thigh", 0.07, 0.2],
	["R_Thigh", 0.07, 0.2],
	["L_Calf", 0.065, 0.2],
	["R_Calf", 0.065, 0.2],
]


func _ready() -> void:
	for part: Array in BODY:
		_add_capsule(part[0], part[1], part[2])
	setting_count = ROWS.size()
	for i: int in ROWS.size():
		set_root_bone_name(i, "Cape_%s1" % ROWS[i])
		set_end_bone_name(i, "Cape_%s3" % ROWS[i])
		set_extend_end_bone(i, true)
		set_end_bone_length(i, 0.12)
		set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		set_stiffness(i, 1.6)
		set_drag(i, 0.45)
		set_gravity(i, 1.2)
		set_radius(i, 0.03)
		set_enable_all_child_collisions(i, true)


func _add_capsule(bone: String, thick: float, tall: float) -> void:
	var capsule: SpringBoneCollisionCapsule3D = SpringBoneCollisionCapsule3D.new()
	add_child(capsule)
	capsule.bone_name = bone
	capsule.radius = thick
	capsule.height = tall
	capsule.position_offset = Vector3(0.0, tall * 0.35, 0.0)
