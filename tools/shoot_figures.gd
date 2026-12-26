extends SceneTree
## Silhuetas brancas das armas e equipamentos do jogo, para os cartões da HUD.
##
##     tools/godot/Godot_v4.8-stable_win64_console.exe --path . -s tools/shoot_figures.gd

const OUT: String = "res://ui/hud/figures/%s.png"
const WEAPONS: Array[String] = ["pistol", "assault_rifle", "sniper_rifle"]
const WEAPON: String = "res://agents/weapons/%s.glb"
## As habilidades da tecla E usam a mesma figura do cartão em que foram compradas.
const SKILLS: Dictionary[String, String] = {"grenade": "grenade", "jam": "radio"}
const SKILL: String = "res://ui/shop/cards/%s.png"
const VIEW: Vector2i = Vector2i(1024, 1024)
## Tamanho final: mais que o dobro do que a HUD usa em 1080p. O mipmap cuida do resto.
const FIT: Vector2 = Vector2(240.0, 120.0)


func _initialize() -> void:
	create_timer(40.0).timeout.connect(quit)
	_shoot_all.call_deferred()


func _shoot_all() -> void:
	for weapon: String in WEAPONS:
		_save(await _shoot(WEAPON % weapon), weapon)
	for skill: String in SKILLS:
		_save((load(SKILL % skill) as Texture2D).get_image(), SKILLS[skill])
	quit()


## Olha a arma pelo lado mais fino, com o cano deitado.
func _shoot(path: String) -> Image:
	var view: SubViewport = SubViewport.new()
	view.size = VIEW
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var node: Node3D = (load(path) as PackedScene).instantiate()
	view.add_child(node)
	var bounds: AABB = _whiten(node)
	var thin: int = bounds.size.min_axis_index()
	var long: int = bounds.size.max_axis_index()
	var look: Vector3 = Vector3.ZERO
	look[thin] = 1.0
	var up: Vector3 = Vector3.ZERO
	up[3 - thin - long] = 1.0
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = bounds.size[long] * 1.1
	camera.near = 0.001
	view.add_child(camera)
	var middle: Vector3 = bounds.get_center()
	camera.look_at_from_position(middle + look * 3.0, middle, up)
	for i: int in 4:
		await process_frame
	var image: Image = view.get_texture().get_image()
	view.queue_free()
	return image


func _whiten(node: Node3D) -> AABB:
	var white: StandardMaterial3D = StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bounds: AABB = AABB()
	var parts: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	for part: Node in parts:
		var mesh: MeshInstance3D = part
		mesh.material_override = white
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	return bounds


## Corta a sobra, encolhe e deixa branco puro, com a borda suave só na transparência.
func _save(image: Image, name: String) -> void:
	image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	image.clear_mipmaps()
	for y: int in image.get_height():
		for x: int in image.get_width():
			var solid: float = image.get_pixel(x, y).a
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, solid if solid > 0.05 else 0.0))
	var cut: Image = image.get_region(image.get_used_rect())
	var share: float = minf(FIT.x / cut.get_width(), FIT.y / cut.get_height())
	cut.resize(roundi(cut.get_width() * share), roundi(cut.get_height() * share))
	cut.save_png(ProjectSettings.globalize_path(OUT % name))
	print("%s: %d x %d" % [name, cut.get_width(), cut.get_height()])
