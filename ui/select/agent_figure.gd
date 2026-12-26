class_name AgentFigure
extends TextureRect
## O corpo de verdade de um número, vivo, no retrato da seleção. Só o boneco: nenhuma regra mora
## aqui, e ele não entra na lista de agentes do mapa.

## Carregado só na hora de vestir: o código do agente depende desta tela, e o contrário travaria a
## abertura do jogo.
const BODY: String = "res://agents/agent_%d/agent_%d.tscn"
const LOOK: Shader = preload("res://ui/select/figure.gdshader")
const BODY_SCALE: float = 1.4
const CLIP: StringName = &"idle"
## Decidido, ele levanta a arma.
const CLIP_READY: StringName = &"aim"
const CLIP_FADE: float = 0.22
## A lente do retrato: de onde olha, em graus e metros, e para que altura do corpo.
const LENS: float = 20.0
const FAR: float = 6.2
const PITCH: float = 5.0
const YAW: float = 26.0
const YAW_READY: float = 40.0
const CHEST: Vector3 = Vector3(0.0, 0.78, 0.0)
## Altura da vista inteira desta lente, e onde o meio dela cai no retrato, em pontos do desenho.
const VIEW_TALL: float = 1095.0
const AXIS: float = 349.0
const ACROSS: Array[float] = [144.0, 118.0, 144.0, 122.0, 144.0]
## A sombra na parede, em pontos do desenho: para onde cai e o quanto se espalha.
const DROP: Vector2 = Vector2(-16.0, 10.0)
const SPREAD: float = 13.0
## Quanto de um retrato alto demais fica embaixo do corpo.
const SINK: float = 0.55
const DRAWN: Vector2 = Vector2(296.0, 552.0)
const OUT_TIME: float = 0.07
const IN_TIME: float = 0.16
const NEAR: float = 1.0

var number: int = 0

var _stage: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
var _body: Node3D
var _player: AnimationPlayer
var _look: ShaderMaterial = ShaderMaterial.new()
var _is_ready: bool = false
var _yaw: float = YAW
var _slide: Tween
var _swing: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_look.shader = LOOK
	material = _look
	_build_stage()
	texture = _stage.get_texture()
	resized.connect(_frame)
	_frame()


## Troca de corpo. Com `way`, o antigo sai correndo na vertical e o novo entra pelo outro lado.
func wear(new_number: int, way: int = 0) -> void:
	if new_number == number:
		return
	number = new_number
	if _slide:
		_slide.kill()
	if way == 0:
		position.y = 0.0
		_dress()
		return
	_slide = create_tween()
	_slide.tween_property(self, "position:y", -size.y * way, OUT_TIME).set_ease(Tween.EASE_IN)
	_slide.tween_callback(_dress)
	(
		_slide
		. tween_property(self, "position:y", 0.0, IN_TIME)
		. from(size.y * 0.6 * way)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_BACK)
	)


## Decidido, ele se vira e aponta a arma.
func aim(on: bool) -> void:
	if on == _is_ready:
		return
	_is_ready = on
	_play()
	if _swing:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(_turn, _yaw, YAW_READY if on else YAW, CLIP_FADE).set_trans(
		Tween.TRANS_CUBIC
	)


func paint(light: float, gray: float) -> void:
	_look.set_shader_parameter("light", light)
	_look.set_shader_parameter("gray", gray)


## Parado fora de cena não custa nada.
func rest(on: bool) -> void:
	visible = not on
	_stage.render_target_update_mode = (
		SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS
	)
	if _player:
		_player.active = not on


func _dress() -> void:
	if _body:
		_stage.remove_child(_body)
		_body.queue_free()
	_body = (load(BODY % [number, number]) as PackedScene).instantiate() as Node3D
	var skin: Texture2D = _body.get(&"skin") as Texture2D
	# Sem o código que o liga a um agente de verdade, nem o nó que esse código já trazia.
	var spare: Node = _body.get(&"_tree") as Node
	_body.set_script(null)
	if spare and not spare.is_inside_tree():
		spare.free()
	_body.scale = Vector3.ONE * BODY_SCALE
	_stage.add_child(_body)
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		BodySkin.wear(part, Color.WHITE, skin if part.name.begins_with("agente") else null)
	_player = _body.get_node("Rig/AnimationPlayer") as AnimationPlayer
	for clip: StringName in [CLIP, CLIP_READY]:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_play()
	_player.seek(_player.current_animation_length * number / 6.0, true)
	_frame()


func _play() -> void:
	if _player:
		_player.play(CLIP_READY if _is_ready else CLIP, CLIP_FADE)


## A lente continua a mesma em qualquer formato de vaga: muda só a janela por onde se olha.
func _frame() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var seen: Vector2 = get_viewport().get_screen_transform().get_scale()
	_stage.size = Vector2i((size * seen).ceil())
	var room: Vector2 = size / SelectSlot.UNIT
	# Retrato baixo, o da vaga de canto: a lente se afasta para o capacete caber inteiro.
	room *= maxf(DRAWN.y / room.y, 1.0)
	var extra: Vector2 = room - DRAWN
	var axis: Vector2 = Vector2(ACROSS[maxi(number, 1) - 1] + extra.x * 0.5, AXIS)
	axis.y += extra.y * (1.0 - SINK)
	var point: float = 2.0 * NEAR * tan(deg_to_rad(LENS) * 0.5) / VIEW_TALL
	var middle: Vector2 = room * 0.5
	_camera.set_frustum(
		room.y * point, Vector2(middle.x - axis.x, axis.y - middle.y) * point, NEAR, 20.0
	)
	_look.set_shader_parameter("drop", DROP / room)
	_look.set_shader_parameter("spread", Vector2.ONE * SPREAD / room)


func _turn(yaw: float) -> void:
	_yaw = yaw
	var from: Vector3 = Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(PITCH))
	from = from.rotated(Vector3.UP, -deg_to_rad(yaw))
	_camera.look_at_from_position(CHEST + from * FAR, CHEST)


## A mesma luz das figuras do balcão: clara de um lado, roxa do outro e uma forte por trás.
func _build_stage() -> void:
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.handle_input_locally = false
	_stage.gui_disable_input = true
	add_child(_stage)
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.84, 0.8, 0.92)
	air.ambient_light_energy = 0.75
	_camera.environment = air
	_stage.add_child(_camera)
	_turn(YAW)
	_lamp(Vector3(-40.0, -40.0, 0.0), Color(1.0, 0.97, 0.94), 1.7)
	_lamp(Vector3(-14.0, 70.0, 0.0), Color(0.72, 0.52, 1.0), 1.3)
	_lamp(Vector3(-32.0, 165.0, 0.0), Color(0.9, 0.84, 1.0), 3.4)


func _lamp(turn: Vector3, color: Color, energy: float) -> void:
	var lamp: DirectionalLight3D = DirectionalLight3D.new()
	lamp.rotation_degrees = turn
	lamp.light_color = color
	lamp.light_energy = energy
	_stage.add_child(lamp)
