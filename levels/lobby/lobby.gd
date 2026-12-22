class_name Lobby
extends Node3D
## Clube de jazz onde os agentes esperam a próxima missão. Aqui ninguém luta.

const HOLD_FRAMES: int = 24
const LAST_NUMBER: int = 5
const COMBAT_NODES: Array[String] = ["Attack", "Shot", "Gas", "AimMarker"]

var _lockers: ShopStand

@onready var _player: AgentCube = $Player
@onready var _money: Label = $Hud/Money
@onready var _music: AudioStreamPlayer3D = $Music


func _ready() -> void:
	Session.restore(_player)
	for id: String in COMBAT_NODES:
		_player.get_node(id).process_mode = Node.PROCESS_MODE_DISABLED
	(_player.get_node("AimMarker") as Node3D).visible = false
	# O som é ouvido de onde o agente está, não da câmera.
	var ears: AudioListener3D = AudioListener3D.new()
	_player.add_child(ears)
	ears.make_current()
	_play_music()
	_stand($MissionSpot, "MISSÃO %s" % _player.tag.right(1)).triggered.connect(_start_mission)
	_lockers = _stand($LockerSpot, "")
	_lockers.triggered.connect(_next_number)
	_update_lockers()


func _process(_delta: float) -> void:
	_money.text = "$ %d" % _player.wallet.money


func _play_music() -> void:
	var stream: AudioStreamWAV = _music.stream as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music.play()


func _stand(spot: Node3D, title: String) -> ShopStand:
	var stand: ShopStand = ShopStand.new()
	stand.setup(_player, title, HOLD_FRAMES)
	spot.add_child(stand)
	return stand


func _next_of(number: int) -> int:
	return number % LAST_NUMBER + 1


func _next_number() -> void:
	_player.become_number(_next_of(_player.number()))
	_update_lockers()


func _update_lockers() -> void:
	_lockers.set_title("VESTIÁRIO\nvirar %d" % _next_of(_player.number()))


func _start_mission() -> void:
	Session.travel(self, _player, Session.MISSION)
