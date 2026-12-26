class_name ExitPost
extends WorkObject
## O posto com o botão que leva a equipe adiante: chama o elevador ou a próxima onda. Só o dono da
## partida aperta.

const KIND: WorkKind = preload("res://data/work/elevador.tres")

var spot: InteractSpot = InteractSpot.new()


func setup() -> ExitPost:
	furnish(KIND)
	spot.title = kind.title
	spot.objects = [prop] as Array[Node3D]
	spot.enabled = false
	add_child(spot)
	return self


func stand(room: Node3D, where: WorkPlace) -> void:
	super(room, where)
	spot.global_position = place.spot()
