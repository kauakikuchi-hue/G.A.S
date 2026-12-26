class_name RoomSet
extends Resource
## As salas de um lugar: que tema veste cada planta de RoomLayouts, na mesma ordem.

@export var start: RoomTheme
@export var exit: RoomTheme
@export var rooms: Array[RoomTheme] = []
@export var halls: Array[RoomTheme] = []


func theme_of(room: FloorRoom) -> RoomTheme:
	match room.kind:
		FloorRoom.Kind.START:
			return start
		FloorRoom.Kind.EXIT:
			return exit
		FloorRoom.Kind.HALL:
			return halls[room.number]
	return rooms[room.number]
