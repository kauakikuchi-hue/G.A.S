class_name DownMarker
extends Label3D
## Segundos que restam para levantar quem caiu, e a barra azul do levantar.

const TECH: Color = Color(0.66, 0.84, 1.0)
## Um mutante veio finalizar: pisca nesta cor.
const DANGER: Color = Color(1.0, 0.2, 0.12)
const BLINK_FRAMES: int = 8

var clock: DownClock

var _bar: MeshInstance3D = MeshInstance3D.new()
var _mat: ShaderMaterial = ShaderMaterial.new()
var _alarm: AudioStreamPlayer = AudioStreamPlayer.new()
var _was_hunted: bool = false


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	font_size = 72
	outline_size = 18
	pixel_size = 0.008
	position.y = 2.5
	modulate = TECH
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.3, 0.2)
	_bar.mesh = quad
	_bar.position.y = -1.45
	_mat.shader = ReloadBar.SHADER
	_mat.render_priority = 2
	_mat.set_shader_parameter("color", TECH)
	_mat.set_shader_parameter("trail", 0.0)
	_bar.material_override = _mat
	add_child(_bar)
	Sfx.dress(_alarm, &"warn_pounce", -5.0)
	add_child(_alarm)


func _process(_delta: float) -> void:
	visible = clock.down and not clock.promised
	if not visible:
		_was_hunted = false
		return
	var agent: AgentCube = get_parent() as AgentCube
	var hunted: bool = agent != null and is_instance_valid(agent.executioner)
	if hunted and not _was_hunted:
		_alarm.play()
	_was_hunted = hunted
	var blink: bool = hunted and SimClock.now() / BLINK_FRAMES % 2 == 0
	modulate = DANGER if blink else TECH
	text = str(ceili(float(clock.left) / Engine.physics_ticks_per_second))
	_bar.visible = clock.progress() > 0.0
	_mat.set_shader_parameter("health", clock.progress())
