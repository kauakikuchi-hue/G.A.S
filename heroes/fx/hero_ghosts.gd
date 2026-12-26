class_name HeroGhosts
extends Node3D
## As cópias que um corpo rápido deixa: o mesmo modelo, na pose daquele instante, em tinta chapada
## que se desfaz do mais antigo para o mais novo. São sempre as mesmas, para não pesar.

const COUNT: int = 9
const LOOK: Shader = preload("res://heroes/fx/ghost.gdshader")

var _models: Array[Node3D] = []
var _players: Array[AnimationPlayer] = []
var _inks: Array[ShaderMaterial] = []
var _ages: Array[float] = []
var _lives: Array[float] = []
var _next: int = 0


func setup(data: HeroData) -> HeroGhosts:
	top_level = true
	for i: int in COUNT:
		var model: Node3D = data.model.instantiate()
		var ink: ShaderMaterial = ShaderMaterial.new()
		ink.shader = LOOK
		ink.set_shader_parameter("tint", data.color if i % 2 == 0 else data.accent)
		ink.set_shader_parameter("noise", FxNoise.swell())
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			mesh.material_override = ink
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.visible = false
		add_child(model)
		_models.append(model)
		_players.append(model.find_children("*", "AnimationPlayer", true, false)[0])
		_inks.append(ink)
		_ages.append(1.0)
		_lives.append(1.0)
	return self


## Deixa uma cópia aqui. `seconds` é quanto ela dura.
func stamp(at: Transform3D, anim: StringName, time: float, seconds: float) -> void:
	var player: AnimationPlayer = _players[_next]
	player.play(anim)
	player.seek(time, true)
	player.pause()
	_models[_next].global_transform = at
	_models[_next].visible = true
	_ages[_next] = 0.0
	_lives[_next] = seconds
	_inks[_next].set_shader_parameter("cut", 0.0)
	_next = (_next + 1) % COUNT


func shown() -> int:
	return _models.filter(func(m: Node3D) -> bool: return m.visible).size()


func _process(delta: float) -> void:
	for i: int in COUNT:
		if not _models[i].visible:
			continue
		_ages[i] += delta / _lives[i]
		_inks[i].set_shader_parameter("cut", clampf(_ages[i], 0.0, 1.0))
		_models[i].visible = _ages[i] < 1.0
