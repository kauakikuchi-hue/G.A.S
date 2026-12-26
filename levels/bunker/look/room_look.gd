class_name RoomLook
extends Node3D
## Uma sala desenhada: paredes, chão, pintura, peças e lâmpadas. A origem é o canto dela, então
## tudo aqui vai de 0 a 17 metros.

const SIDE: int = FloorMap.CELL
const RAISE_FRAMES: float = 12.0
## Quanto a parede do fundo desce para ficar da altura da parede da frente.
const DROP: float = WallShape.FULL - WallShape.LOW
const LAMP_TILT: float = deg_to_rad(25.0)
const LAMP_ENERGY: float = 1.9
const LAMP_REACH: float = 5.4
const LAMP_GAP: float = 3.2
## Chão e pintura ficam fora do alcance das lâmpadas da parede: a sala inteira é uma malha só, e
## cada ponto dela pagaria por todas. A luz delas já vem calculada em `_glow_on_floor`.
const FLOOR_LAYER: int = 1 << 4
const GLOW_STEPS: int = SIDE * 2
## Luz da cor da sala no chão inteiro, além da que cai perto da parede.
const FILL: float = 0.3
const WATER: ShaderMaterial = preload("res://levels/bunker/surface/agua_sala.tres")
## Quantas lâmpadas a água reflete: o tamanho da lista no shader dela.
const MIRRORED: int = 8
const WORN: ShaderMaterial = preload("res://levels/bunker/surface/tinta_grande.tres")
const CRISP: ShaderMaterial = preload("res://levels/bunker/surface/tinta_fina.tres")

## 1 = parede do fundo inteira; 0 = cortada.
var raised: float = 0.0
## Canos, lâmpadas e o que mais estiver preso na parede do fundo.
var fittings: Node3D = Node3D.new()

var _theme: RoomTheme
var _back: Node3D = Node3D.new()
var _lamps: Array[Light3D] = []
## Tubos acesos, para a água refletir: meio dele em x e z, e 1 se a parede olha para +z.
var _tubes: PackedVector4Array = PackedVector4Array()
var _on_ground: ImageTexture
## Materiais que recebem a luz calculada.
var _lit: Array[ShaderMaterial] = []
var _power: bool = true
## Tubo aceso, da cor da sala.
var _glow: StandardMaterial3D = StandardMaterial3D.new()


## Lâmpada de foco bem aberto. Não é redonda porque cada malha só recebe oito luzes redondas, e as
## da luta (tiro, explosão) precisam delas.
static func lamp(color: Color, energy: float, reach: float) -> SpotLight3D:
	var light: SpotLight3D = SpotLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.spot_range = reach
	light.spot_attenuation = 1.1
	light.spot_angle = 88.0
	# Quanto menor, mais reta a luz vai até a beirada do foco.
	light.spot_angle_attenuation = 0.13
	light.rotation.x = -PI * 0.5
	return light


## O que esta lâmpada joga num chão liso neste ponto, na mesma conta do Godot.
static func light_at(light: SpotLight3D, spot: Vector3) -> float:
	var to: Vector3 = light.position - spot
	var far: float = to.length()
	if far >= light.spot_range:
		return 0.0
	var fade: float = pow(1.0 - pow(far / light.spot_range, 4.0), 2.0)
	fade *= pow(far, -light.spot_attenuation)
	var edge: float = cos(deg_to_rad(light.spot_angle))
	var ahead: float = maxf((to / far).dot(light.basis.z), edge)
	var rim: float = maxf(0.0001, (1.0 - ahead) / (1.0 - edge))
	fade *= 1.0 - pow(rim, 1.0 / light.spot_angle_attenuation)
	return light.light_energy * fade * to.y / far


## 1 onde não se anda: parede, móvel e máquina.
static func solid_mask(plan: FloorPlan, room: FloorRoom) -> PackedByteArray:
	var mask: PackedByteArray = PackedByteArray()
	for y: int in SIDE:
		for x: int in SIDE:
			mask.append(int(RoomLayouts.is_solid(FloorMap.letter_at(plan, room, x, y))))
	return mask


## A pintura do chão com tudo que vem antes do nome e do número da sala.
static func paint_of(
	theme: RoomTheme,
	solid: PackedByteArray,
	steel: PackedByteArray,
	pieces: Array[RoomPiece],
	way: Vector2i
) -> FloorPaint:
	var paint: FloorPaint = FloorPaint.new(solid, steel)
	paint.outline_walkway()
	if theme.middle:
		paint.reserve(Rect2i(7, 7, 3, 3))
	for piece: RoomPiece in pieces:
		if theme.hatch and piece.key == "m":
			paint.hatch(piece.area)
		elif theme.bays and piece.key.begins_with("c"):
			paint.bay(piece.area)
	paint.arrow(way)
	return paint


func build(data: FloorData, plan: FloorPlan, room: FloorRoom, walls: PackedByteArray) -> void:
	position = Vector3(room.cell.x, 0.0, room.cell.y) * SIDE
	_theme = data.rooms.theme_of(room)
	_glow.albedo_color = Color.BLACK
	_glow.emission_enabled = true
	_glow.emission = _theme.tone
	_glow.emission_energy_multiplier = 2.4
	add_child(_back)
	_back.add_child(fittings)
	var parts: PackedByteArray = WallShape.parts(walls, SIDE)
	var pieces: Array[RoomPiece] = RoomPiece.find(plan, room, parts)
	_add_wall(_back, WallShape.blocks(parts, SIDE, WallShape.Part.BACK), WallShape.FULL)
	_add_wall(self, WallShape.blocks(parts, SIDE, WallShape.Part.FRONT), WallShape.LOW)
	_add_pieces(pieces, parts)
	_dress_walls(WallRun.find(parts), room.feature == &"marks")
	var solid: PackedByteArray = solid_mask(plan, room)
	var steel: PackedByteArray = FloorPaint.walkway(solid, _doors_of(plan, room), _theme.walkway)
	var shade: ImageTexture = _shade(solid)
	var glow: ImageTexture = _glow_on_floor()
	_on_ground = glow
	_add_ground(data, steel, shade, glow)
	_add_middle()
	_add_paint(data, plan, room, solid, steel, pieces, shade, glow)
	_settle()


## A água desta sala, com as lâmpadas dela refletidas.
func water() -> ShaderMaterial:
	var mat: ShaderMaterial = WATER.duplicate()
	mat.set_shader_parameter("origin", Vector2(position.x, position.z))
	mat.set_shader_parameter("glow", _on_ground)
	_lit.append(mat)
	var tubes: PackedVector4Array = _tubes.duplicate()
	tubes.resize(MIRRORED)
	mat.set_shader_parameter("tubes", tubes)
	mat.set_shader_parameter("tube_count", mini(_tubes.size(), MIRRORED))
	mat.set_shader_parameter("tone", _theme.tone)
	mat.set_shader_parameter("noise", FxNoise.swell())
	_settle()
	return mat


## Um quadro da troca de altura. `sudden` pula direto para o fim.
func raise(on: bool, sudden: bool) -> void:
	var goal: float = 1.0 if on else 0.0
	if raised == goal:
		return
	raised = goal if sudden else move_toward(raised, goal, 1.0 / RAISE_FRAMES)
	_settle()


func set_power(on: bool) -> void:
	_power = on
	_glow.emission_energy_multiplier = 2.4 if on else 0.0
	_settle()


func _settle() -> void:
	_back.position.y = -DROP * (1.0 - raised)
	fittings.visible = raised > 0.0
	var on: bool = _power and raised > 0.0
	for light: Light3D in _lamps:
		light.visible = on
	for mat: ShaderMaterial in _lit:
		mat.set_shader_parameter("lit", raised if on else 0.0)


## Lados que têm porta.
func _doors_of(plan: FloorPlan, room: FloorRoom) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for side: Vector2i in FloorPlan.SIDES:
		if plan.link_between(room.cell, room.cell + side):
			found.append(side)
	return found


func _add_wall(parent: Node3D, rects: Array[Rect2i], tall: float) -> void:
	if rects.is_empty():
		return
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rect: Rect2i in rects:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(rect.size.x, tall, rect.size.y)
		var middle: Vector2 = Vector2(rect.position) + rect.size * 0.5
		tool.append_from(
			box, 0, Transform3D(Basis.IDENTITY, Vector3(middle.x, tall * 0.5, middle.y))
		)
	_add_mesh(parent, tool.commit(), BunkerLook.WALL)


## Modelos no lugar dos objetos do desenho. Bloco de parede sem modelo é de concreto mesmo.
func _add_pieces(pieces: Array[RoomPiece], parts: PackedByteArray) -> void:
	var used: Dictionary[String, int] = {}
	var plain: Array[Rect2i] = []
	for piece: RoomPiece in pieces:
		if piece.key.begins_with("#") and not _theme.pieces.has(piece.key):
			plain.append(piece.area)
			_place_piece(self, piece, piece.key.replace("#", "+"), WallShape.COVER, used)
		else:
			_place_piece(self, piece, piece.key, 0.0, used)
	_add_wall(self, plain, WallShape.COVER)
	# O que há em cima dos blocos do fundo desce com eles.
	var inner: PackedByteArray = parts.duplicate()
	for i: int in SIDE:
		inner[i] = WallShape.Part.NONE
		inner[i * SIDE] = WallShape.Part.NONE
	for rect: Rect2i in WallShape.blocks(inner, SIDE, WallShape.Part.BACK):
		var block: RoomPiece = RoomPiece.of_block(rect)
		_place_piece(_back, block, block.key.replace("#", "+"), WallShape.FULL, used)


func _place_piece(
	parent: Node3D, piece: RoomPiece, key: String, up: float, used: Dictionary[String, int]
) -> void:
	if not _theme.pieces.has(key):
		return
	var options: Array = _theme.pieces[key]
	var turn: int = used.get(key, 0)
	used[key] = turn + 1
	var node: Node3D = (options[turn % options.size()] as PackedScene).instantiate()
	node.position = piece.middle() + Vector3.UP * up
	node.rotation.y = piece.yaw
	parent.add_child(node)


## Colunas, canos, lâmpadas e um equipamento em cada vão que ficou sem lâmpada. Com `marked`, o
## trecho mais comprido fica só com a lâmpada, porque a pista da senha está riscada nele.
func _dress_walls(runs: Array[WallRun], marked: bool) -> void:
	if runs.is_empty():
		return
	var bare: WallRun = WallRun.widest(runs) if marked else null
	var steel: SurfaceTool = SurfaceTool.new()
	var pipe: SurfaceTool = SurfaceTool.new()
	var tubes: SurfaceTool = SurfaceTool.new()
	for tool: SurfaceTool in [steel, pipe, tubes]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube: BoxMesh = BoxMesh.new()
	tube.size = Vector3(1.1, 0.08, 0.1)
	var hung: int = 0
	for i: int in runs.size():
		var run: WallRun = runs[i]
		if run != bare:
			run.build(steel, pipe, _theme.walls)
		for bay: int in run.bays():
			var along: float = run.bay_middle(bay)
			# A primeira lâmpada fica longe da porta nos dois lados dela.
			var here: Transform3D = run.place(along, WallRun.LAMP_HEIGHT - 0.1, WallRun.LAMP_OUT)
			if (run.bays() == 1 or bay % 2 == i % 2) and _is_dark(here.origin):
				var hung_at: Transform3D = run.place(along, WallRun.LAMP_HEIGHT, 0.06)
				tubes.append_from(tube, 0, hung_at)
				_tubes.append(Vector4(hung_at.origin.x, hung_at.origin.z, float(run.faces_z), 0.0))
				_add_lamp(here)
			elif _theme.gear and run != bare:
				var gear: Node3D = _theme.gear[hung % _theme.gear.size()].instantiate()
				gear.transform = run.place(along, 0.0, 0.0)
				fittings.add_child(gear)
				hung += 1
	_add_mesh(fittings, steel.commit(), WallRun.STEEL)
	if _theme.walls == WallRun.Kind.PIPES:
		_add_mesh(fittings, pipe.commit(), WallRun.PIPE)
	var lit: MeshInstance3D = _add_mesh(fittings, tubes.commit(), _glow)
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nenhuma lâmpada por perto.
func _is_dark(at: Vector3) -> bool:
	return _lamps.all(
		func(other: Light3D) -> bool: return other.position.distance_to(at) > LAMP_GAP
	)


## `place` olha para a sala; a luz desce inclinada para a parede, que é o que ela mais mostra.
func _add_lamp(place: Transform3D) -> void:
	var light: SpotLight3D = lamp(_theme.tone, LAMP_ENERGY, LAMP_REACH)
	light.light_cull_mask &= ~FLOOR_LAYER
	light.transform = place * Transform3D(Basis(Vector3.RIGHT, LAMP_TILT - PI * 0.5), Vector3.ZERO)
	add_child(light)
	_lamps.append(light)


func _add_ground(
	data: FloorData, steel: PackedByteArray, shade: ImageTexture, glow: ImageTexture
) -> void:
	var ground: ShaderMaterial = _on_floor(_theme.ground, shade, glow)
	ground.set_shader_parameter("steel", _picture(steel))
	ground.set_shader_parameter("grime", data.grime)
	ground.set_shader_parameter("flesh", data.flesh)
	ground.set_shader_parameter("flesh_color", data.flesh_color)
	ground.set_shader_parameter("noise", FxNoise.cloud())
	var tiles: Array[Rect2] = [Rect2(0, 0, SIDE, SIDE)]
	if _theme.pit:
		# O poço ocupa os nove quadrados do meio.
		tiles = [Rect2(0, 0, 17, 7), Rect2(0, 10, 17, 7), Rect2(0, 7, 7, 3), Rect2(10, 7, 7, 3)]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tile: Rect2 in tiles:
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = tile.size
		var middle: Vector2 = tile.get_center()
		tool.append_from(plane, 0, Transform3D(Basis.IDENTITY, Vector3(middle.x, 0.0, middle.y)))
	var part: MeshInstance3D = _add_mesh(self, tool.commit(), ground)
	part.layers = FLOOR_LAYER
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Cópia de um material de chão presa a esta sala.
func _on_floor(from: ShaderMaterial, shade: ImageTexture, glow: ImageTexture) -> ShaderMaterial:
	var mat: ShaderMaterial = from.duplicate()
	mat.set_shader_parameter("origin", Vector2(position.x, position.z))
	mat.set_shader_parameter("contact", shade)
	mat.set_shader_parameter("glow", glow)
	_lit.append(mat)
	return mat


func _add_middle() -> void:
	if _theme.middle == null:
		return
	var node: Node3D = _theme.middle.instantiate()
	node.position = Vector3(SIDE * 0.5, 0.0, SIDE * 0.5)
	add_child(node)
	if _theme.pit:
		var deep: OmniLight3D = OmniLight3D.new()
		deep.light_color = _theme.tone
		deep.light_energy = 1.6
		deep.omni_range = 2.4
		deep.position = node.position + Vector3(0.2, -1.1, 0.2)
		add_child(deep)
		_lamps.append(deep)


func _add_paint(
	data: FloorData,
	plan: FloorPlan,
	room: FloorRoom,
	solid: PackedByteArray,
	steel: PackedByteArray,
	pieces: Array[RoomPiece],
	shade: ImageTexture,
	glow: ImageTexture
) -> void:
	var way: Vector2i = FloorPaint.way_out(plan, room.cell)
	var paint: FloorPaint = paint_of(_theme, solid, steel, pieces, way)
	paint.title(_theme.title)
	paint.sign_floor(data.sign_text)
	for pair: Array in [[paint.worn, WORN], [paint.crisp, CRISP]]:
		var mesh: ArrayMesh = FloorPaint.mesh_of(pair[0])
		if mesh == null:
			continue
		var mat: ShaderMaterial = _on_floor(pair[1] as ShaderMaterial, shade, glow)
		# Embaixo de sangue, marca de golpe e sombra de agente.
		mat.render_priority = -10
		var node: MeshInstance3D = _add_mesh(self, mesh, mat)
		node.layers = FLOOR_LAYER
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Um ponto por quadrado do chão: claro onde a máscara tem 1.
func _picture(mask: PackedByteArray) -> ImageTexture:
	var bytes: PackedByteArray = PackedByteArray()
	for bit: int in mask:
		bytes.append(bit * 255)
	return ImageTexture.create_from_image(
		Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_L8, bytes)
	)


## Contato: claro no chão livre e escurecendo perto do que está em cima dele.
func _shade(solid: PackedByteArray) -> ImageTexture:
	var free: PackedByteArray = PackedByteArray()
	for bit: int in solid:
		free.append(255 - bit * 255)
	var image: Image = Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_L8, free)
	image.resize(SIDE * 4, SIDE * 4, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(image)


## A luz das lâmpadas da parede no chão, com a cor da sala.
func _glow_on_floor() -> ImageTexture:
	var tone: Color = _theme.tone.srgb_to_linear()
	var sums: PackedFloat32Array = PackedFloat32Array()
	for y: int in GLOW_STEPS:
		for x: int in GLOW_STEPS:
			var spot: Vector3 = Vector3(x + 0.5, 0.0, y + 0.5) * SIDE / GLOW_STEPS
			var sum: float = FILL
			for light: Light3D in _lamps:
				sum += light_at(light as SpotLight3D, spot)
			sums.append_array([sum * tone.r, sum * tone.g, sum * tone.b])
	var image: Image = Image.create_from_data(
		GLOW_STEPS, GLOW_STEPS, false, Image.FORMAT_RGBF, sums.to_byte_array()
	)
	image.convert(Image.FORMAT_RGBAH)
	return ImageTexture.create_from_image(image)


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)
	return node
