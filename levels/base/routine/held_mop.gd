class_name HeldMop
extends Node3D
## O esfregão nas duas mãos de quem limpa: o cabo segue a linha entre elas.

const MOP: PackedScene = preload("res://levels/base/props/mop.glb")
## Da mão de baixo até a franja, em metros.
const SHORT: float = 0.45
const LONG: float = 0.8
const FLOOR: float = 0.015

var _who: Patron


func setup(who: Patron) -> HeldMop:
	_who = who
	add_child(MOP.instantiate())
	return self


func _process(_delta: float) -> void:
	visible = _who.on_screen and not _who.is_away
	if not visible:
		return
	var top: Vector3 = _who.bone_point("L_Hand")
	var low: Vector3 = _who.bone_point("R_Hand")
	var up: Vector3 = (top - low).normalized()
	var reach: float = LONG
	if up.y > 0.3:
		reach = clampf((low.y - FLOOR) / up.y, SHORT, LONG)
	var side: Vector3 = up.cross(Vector3.FORWARD).normalized()
	var turn: Basis = Basis(side, up, side.cross(up))
	global_transform = Transform3D(turn, low - up * reach)
