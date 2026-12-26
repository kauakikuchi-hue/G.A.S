class_name MeteorRuins
extends Node3D
## O que sobra do mapa: chão queimado de ponta a ponta, cratera, fogo, fumaça e entulho.

## Lado da mancha queimada, em pontos: ela é larga e macia, não precisa de mais.
const BURN: int = 96
## A brasa tem rachas finas.
const EMBER: int = 128
## Por sala aberta.
const FIRES: int = 7
const ROCKS: int = 16
## Metade da sala, sem encostar na parede, e o miolo livre em volta dele.
const ROOM: float = 6.6
const CLEAR: float = 4.2
## O queimado pinta o cenário, não quem está em cima dele.
const SCENERY: int = 1 | RoomLook.FLOOR_LAYER
const COOL_FRAMES: float = 150.0
## Em volta de quem morreu, em metros: nem pedra nem fogo por cima.
const BODY_ROOM: float = 1.5

static var _burnt: ImageTexture
static var _embers: ImageTexture

## Meio de cada sala que o fogo alcança, no mundo.
var rooms: Array[Vector3] = []
## Onde a equipe caiu.
var bodies: Array[Vector3] = []

var _fires: Array[MeteorFire] = []
var _glow: Decal
var _light: OmniLight3D = OmniLight3D.new()
var _age: int = 0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_dice.seed = 3
	_decal(burnt(), Color(0.02, 0.015, 0.015, 0.6), 40.0)
	_decal(burnt(), Color(0.0, 0.0, 0.0, 0.92), 17.0)
	_glow = _decal(embers(), Color(0.0, 0.0, 0.0, 0.0), 16.0)
	_glow.cull_mask = RoomLook.FLOOR_LAYER
	_glow.texture_emission = embers()
	_glow.modulate = Color(1.0, 0.2, 0.08)
	_glow.albedo_mix = 0.0
	for middle: Vector3 in rooms:
		for i: int in FIRES:
			_add_fire(middle)
	for i: int in ROCKS:
		_add_rock(i)
	_add_debris()
	_light.light_color = Color(1.0, 0.3, 0.24)
	_light.omni_range = 26.0
	_light.position.y = 4.0
	add_child(_light)


## O chão queimado: preto no meio, raiado para fora e comido pelo ruído na borda.
static func burnt() -> Texture2D:
	if _burnt:
		return _burnt
	var rough: Image = FxNoise.cloud().get_image()
	var wide: int = rough.get_width()
	var image: Image = Image.create(BURN, BURN, false, Image.FORMAT_RGBA8)
	for y: int in BURN:
		for x: int in BURN:
			var at: Vector2 = Vector2(x + 0.5, y + 0.5) * 2.0 / BURN - Vector2.ONE
			var away: float = at.length()
			var turn: int = int((at.angle() / TAU + 0.5) * wide) % wide
			var ray: float = rough.get_pixel(turn, int(away * 20.0) % wide).r - 0.5
			var dirt: float = rough.get_pixel(x % wide, y % wide).r - 0.5
			var dark: float = smoothstep(0.98, 0.3, away - ray * 0.55 - dirt * 0.3)
			dark *= smoothstep(1.0, 0.85, away)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, dark))
	image.generate_mipmaps()
	_burnt = ImageTexture.create_from_image(image)
	return _burnt


## A brasa no meio do queimado: só onde o ruído racha o chão. Preto não acende.
static func embers() -> Texture2D:
	if _embers:
		return _embers
	var rough: Image = FxNoise.cloud().get_image()
	var wide: int = rough.get_width()
	var image: Image = Image.create(EMBER, EMBER, false, Image.FORMAT_RGBA8)
	for y: int in EMBER:
		for x: int in EMBER:
			var away: float = (Vector2(x + 0.5, y + 0.5) * 2.0 / EMBER - Vector2.ONE).length()
			var crack: float = absf(rough.get_pixel(x * 4 % wide, y * 4 % wide).r - 0.5)
			var lit: float = smoothstep(0.045, 0.0, crack) * smoothstep(0.8, 0.25, away)
			image.set_pixel(x, y, Color(lit, lit, lit, lit))
	image.generate_mipmaps()
	_embers = ImageTexture.create_from_image(image)
	return _embers


func _physics_process(_delta: float) -> void:
	_age += 1
	MeteorFire.burn(_age)
	for fire: MeteorFire in _fires:
		fire.step(_age)
	var hot: float = maxf(1.0 - _age / COOL_FRAMES, 0.0)
	_glow.emission_energy = 0.4 + 5.0 * hot
	_light.light_energy = 2.2 + 5.0 * hot + 0.5 * sin(_age * 0.31) + 0.3 * sin(_age * 0.83)


func _decal(picture: Texture2D, color: Color, size: float) -> Decal:
	var node: Decal = Decal.new()
	node.texture_albedo = picture
	node.modulate = color
	node.size = Vector3(size, 7.0, size)
	node.rotation.y = _dice.randf() * TAU
	node.cull_mask = SCENERY
	add_child(node)
	return node


func _add_fire(middle: Vector3) -> void:
	var spot: Vector3 = Vector3(_dice.randf_range(-ROOM, ROOM), 0, _dice.randf_range(-ROOM, ROOM))
	spot += middle - global_position
	if spot.length() < CLEAR or _is_on_body(spot):
		return
	var tall: float = _dice.randf_range(1.6, 4.2)
	var fire: MeteorFire = MeteorFire.new().setup(tall, _dice.randi() % 97)
	fire.position = spot
	add_child(fire)
	_fires.append(fire)


func _is_on_body(spot: Vector3) -> bool:
	for body: Vector3 in bodies:
		var off: Vector3 = body - global_position - spot
		if Vector2(off.x, off.z).length() <= BODY_ROOM:
			return true
	return false


func _add_rock(index: int) -> void:
	var angle: float = index * TAU / ROCKS + _dice.randf_range(-0.1, 0.1)
	var spot: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * _dice.randf_range(2.6, 3.8)
	if _is_on_body(spot):
		return
	var shape: BoxMesh = BoxMesh.new()
	shape.size = Vector3(1.1, 0.9, 1.4) * _dice.randf_range(0.5, 1.2)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = Color(0.13, 0.12, 0.12)
	shape.material = look
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = shape
	node.position = spot
	# Placas do chão levantadas para fora.
	node.rotation = Vector3(_dice.randf_range(0.4, 0.9), -angle + PI * 0.5, 0.0)
	add_child(node)


func _add_debris() -> void:
	var shape: BoxMesh = BoxMesh.new()
	shape.size = Vector3(0.5, 0.35, 0.6)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = Color(0.19, 0.18, 0.2)
	shape.material = look
	var bits: CPUParticles3D = CPUParticles3D.new()
	bits.mesh = shape
	bits.one_shot = true
	bits.explosiveness = 0.95
	bits.amount = 70
	bits.lifetime = 2.6
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 5.0
	bits.direction = Vector3.UP
	bits.spread = 55.0
	bits.initial_velocity_min = 10.0
	bits.initial_velocity_max = 24.0
	bits.gravity = Vector3.DOWN * 18.0
	bits.particle_flag_rotate_y = true
	bits.angle_max = 360.0
	bits.scale_amount_min = 0.4
	bits.scale_amount_max = 1.5
	add_child(bits)
	bits.emitting = true
