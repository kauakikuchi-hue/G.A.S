class_name AgentStage
extends ShopStage
## O próprio agente ao lado da tela: a câmera do mapa chega perto e ele se vira para ela. O corpo
## continua vivo com o jogo parado, para a troca de número aparecer na hora.

const ZOOM: float = 0.3
const TURN_TIME: float = 0.35
## Do pé até o meio do corpo.
const MIDDLE: float = 0.75

var _agent: AgentCube
var _look: Node3D
var _camera: IsoCamera
var _spot: Node3D = Node3D.new()


func setup(agent: AgentCube) -> AgentStage:
	_agent = agent
	return self


func open() -> void:
	_agent.velocity = Vector3.ZERO
	_look = _agent.get_node("Model") as Node3D
	_look.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_spot)
	_spot.global_position = _agent.global_position + Vector3.UP * MIDDLE
	_camera = get_viewport().get_camera_3d() as IsoCamera
	if _camera == null:
		return
	var stretch: float = ShopScreen.stretch(get_viewport())
	_camera.show_aside(_spot, ZOOM * stretch, ShopScreen.ASIDE / stretch)
	var body: Node3D = _agent.get_node("Body") as Node3D
	var away: float = wrapf(
		deg_to_rad(_camera.get_yaw_deg()) - body.global_rotation.y + PI, -PI, PI
	)
	_turn(away)


func close() -> void:
	if is_instance_valid(_camera):
		_camera.end_focus()
	if is_instance_valid(_look):
		_look.process_mode = Node.PROCESS_MODE_INHERIT
		_turn(0.0)


## Só o corpo desenhado gira; para onde o agente olha no jogo não muda.
func _turn(angle: float) -> void:
	var tween: Tween = _look.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_look, "rotation:y", angle, TURN_TIME).set_trans(Tween.TRANS_CUBIC)
