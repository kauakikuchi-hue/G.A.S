class_name AgentMarker
extends Node3D
## Anel no chão e placa acima do agente. O agente do jogador ganha anel diferente e seta.

@export var settings: MarkerSettings

var is_player: bool = false
var tag: String = ""
## Lugar do jogador no co-op; 0 é o dono da tela.
var slot: int = 0

var _ring: MeshInstance3D
var _label: Label3D
var _arrow: MeshInstance3D
var _in_fire_line: bool = false


## Cor e espessura do anel para o agente do jogador ou de outro agente.
static func ring_style(s: MarkerSettings, player: bool) -> Dictionary:
	return {
		"color": s.player_color if player else s.ally_color,
		"width": s.player_width if player else s.ally_width,
	}


## Monta anel, placa e (só no jogador) a seta. Chamado pelo agente dono.
func setup(player: bool, agent_tag: String, new_slot: int = 0) -> void:
	is_player = player
	slot = new_slot
	tag = agent_tag
	if settings == null:
		settings = MarkerSettings.new()
	for child: Node in get_children():
		child.queue_free()
	_arrow = null
	var style: Dictionary = ring_style(settings, is_player)
	var tint: Color = color()
	var width: float = style["width"]
	_ring = _make_ring(tint, width)
	add_child(_ring)
	_label = _make_label(tint)
	add_child(_label)
	if is_player:
		_arrow = _make_arrow(tint)
		add_child(_arrow)


## Pisca o anel em amarelo enquanto um tiro amigo aponta para este agente.
func set_in_fire_line(on: bool) -> void:
	_in_fire_line = on
	if not on:
		_paint_ring(color())


func color() -> Color:
	if is_player and slot > 0 and slot <= settings.guest_colors.size():
		return settings.guest_colors[slot - 1]
	return ring_style(settings, is_player)["color"]


func is_in_fire_line() -> bool:
	return _in_fire_line


func _paint_ring(color: Color) -> void:
	((_ring.mesh as TorusMesh).material as StandardMaterial3D).albedo_color = color


func _process(_delta: float) -> void:
	var agent: AgentCube = get_parent() as AgentCube
	_label.visible = agent == null or agent.driven or not agent.in_fight
	if _in_fire_line:
		var on: bool = (Time.get_ticks_msec() / 80) % 2 == 0
		_paint_ring(HitSpark.COLOR_PLAYER if on else Color.WHITE)
	if _arrow == null:
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	_arrow.position.y = settings.marker_height + 0.45 + sin(t * 4.0) * 0.06


func _unshaded(color: Color, on_top: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.no_depth_test = on_top
	if on_top:
		mat.render_priority = 1
	return mat


func _make_ring(color: Color, width: float) -> MeshInstance3D:
	var mesh: TorusMesh = TorusMesh.new()
	mesh.outer_radius = settings.ring_radius
	mesh.inner_radius = settings.ring_radius - width
	mesh.rings = 32
	mesh.ring_segments = 4
	mesh.material = _unshaded(color, false)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Ring"
	node.mesh = mesh
	node.scale = Vector3(1.0, 0.05, 1.0)
	node.position.y = 0.02
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _make_label(color: Color) -> Label3D:
	var label: Label3D = Label3D.new()
	label.name = "Tag"
	label.text = tag
	label.font_size = settings.tag_font_size
	label.pixel_size = 0.005
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = color
	label.outline_size = 12
	label.outline_modulate = Color(0.08, 0.08, 0.1, 1.0)
	label.position.y = settings.marker_height
	return label


func _make_arrow(color: Color) -> MeshInstance3D:
	var mesh: PrismMesh = PrismMesh.new()
	mesh.size = Vector3(0.42, 0.32, 0.08)
	mesh.material = _unshaded(color, true)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Arrow"
	node.mesh = mesh
	node.rotation_degrees = Vector3(180.0, 45.0, 0.0)
	node.position.y = settings.marker_height + 0.45
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
