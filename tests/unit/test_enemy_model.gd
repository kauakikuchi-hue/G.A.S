extends GutTest
## O corpo animado do inimigo só observa: mostra a pose certa e não muda nenhuma regra.

const KINDS: Array[String] = [
	"cube",
	"charger",
	"brute",
	"shooter",
	"binder",
	"supporter",
	"stalker",
	"devourer",
	"henchman_small",
	"henchman_big",
	"villain",
	"villain_doctor",
	"villain_matriarch",
]
const CLIPS: Array[String] = [
	"idle",
	"walk",
	"sleep",
	"slam",
	"lunge",
	"pounce",
	"cast",
	"hurt",
	"kneel",
	"roar",
	"death",
	"fallen",
	"rise",
	"finished",
]
const HERO_CLIPS: Dictionary[String, Array] = {
	"Shark": ["idle", "fall", "land", "leap", "twist", "bite", "cheer", "scorn", "sulk", "launch"],
	"Quickstep":
	[
		"idle",
		"fall",
		"land",
		"run",
		"haul",
		"dash",
		"jab",
		"hook",
		"kick",
		"upper",
		"carry",
		"cheer",
		"scorn",
		"sulk",
		"launch"
	],
	"Meteoro":
	["idle", "fall", "land", "rise", "cheer", "scorn", "sulk", "launch", "orbit", "dive"],
}
## Mãos que vão ao chão no pouso, e até que altura do corpo fica o pulso de quem se apoia nela.
const HANDS_DOWN: Dictionary[String, Array] = {
	"Shark": ["L_Hand", "R_Hand"],
	"Quickstep": ["R_Hand"],
	"Meteoro": ["R_Hand"],
}
const PALM: float = 0.14
## As partes que o olho segue, e o mínimo que alguma delas anda a cada terço de segundo, em alturas
## do corpo. Os modelos que o dono achou duros faziam de 0 a 0,009 na espera, na bronca e na saída.
const WATCHED: Array[String] = ["Head", "L_Hand", "R_Hand", "Hip"]
const LIVELY: float = 0.011
const WINDOW: int = 20


func _spawn(kind: String) -> EnemyCube:
	var scene: PackedScene = load("res://enemies/enemy_%s.tscn" % kind)
	var enemy: EnemyCube = scene.instantiate()
	enemy.asleep = true
	add_child_autofree(enemy)
	return enemy


func _model(enemy: EnemyCube) -> EnemyModel:
	return enemy.get_node("Model") as EnemyModel


func test_todo_inimigo_tem_corpo_e_todas_as_animacoes() -> void:
	for kind: String in KINDS:
		var enemy: EnemyCube = _spawn(kind)
		var model: EnemyModel = _model(enemy)
		assert_not_null(model, kind)
		assert_false((enemy.get_node("Body/Mesh") as MeshInstance3D).visible, kind)
		var player: AnimationPlayer = (
			model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		)
		for clip: String in CLIPS:
			assert_true(player.has_animation(clip), kind + " " + clip)


func test_o_golpe_cai_no_quadro_do_dano() -> void:
	var attack: AttackData = AttackData.new()
	attack.startup_frames = 40
	attack.active_frames = 4
	attack.recovery_frames = 20
	assert_almost_eq(EnemyModel.strike_time(attack, 0), 0.0, 0.001)
	assert_almost_eq(EnemyModel.strike_time(attack, 40), EnemyModel.READY, 0.001)
	assert_almost_eq(EnemyModel.strike_time(attack, 44), EnemyModel.HIT, 0.001)
	assert_almost_eq(EnemyModel.strike_time(attack, 64), EnemyModel.END, 0.001)
	assert_almost_eq(EnemyModel.strike_time(attack, 999), EnemyModel.END, 0.001)


func test_dorme_e_cai_sem_segurar_o_inimigo() -> void:
	var enemy: EnemyCube = _spawn("cube")
	var model: EnemyModel = _model(enemy)
	await wait_physics_frames(45)
	assert_eq(model.clip(), &"sleep")
	var blow: AttackData = AttackData.new()
	blow.damage = 9999.0
	(enemy.get_node("Damageable") as Damageable).take_hit(blow, Vector3.RIGHT, Vector3.ZERO)
	await wait_physics_frames(50)
	assert_eq(model.clip(), &"fallen")
	enemy.life.finish()
	await wait_physics_frames(20)
	assert_false(is_instance_valid(enemy), "o inimigo some no tempo de sempre")
	assert_true(is_instance_valid(model), "o corpo fica no chão")
	model.queue_free()


func test_heroi_tem_as_suas_poses() -> void:
	for data: HeroData in HeroBook.load_heroes():
		var player: AnimationPlayer = _player_of(data)
		for clip: String in HERO_CLIPS[data.display_name]:
			assert_true(player.has_animation(clip), data.display_name + " " + clip)


func test_heroi_nunca_congela_numa_pose() -> void:
	for data: HeroData in HeroBook.load_heroes():
		var body: Node3D = data.model.instantiate()
		add_child_autofree(body)
		for clip: String in HERO_CLIPS[data.display_name]:
			assert_gt(_least_moved(body, clip), LIVELY, data.display_name + " " + clip)


## Shark cai de quatro, Quickstep freia com a mão no chão e Meteoro soca o piso.
func test_no_pouso_a_mao_encosta_no_chao() -> void:
	for data: HeroData in HeroBook.load_heroes():
		var body: Node3D = data.model.instantiate()
		add_child_autofree(body)
		var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
		var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
		var tall: float = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y
		player.play("land")
		for frame: int in [6, 12, 18]:
			player.seek(frame / 60.0, true)
			for hand: String in HANDS_DOWN[data.display_name]:
				var wrist: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(hand)).origin
				assert_lt(
					wrist.y / tall, PALM, "%s %s quadro %d" % [data.display_name, hand, frame]
				)


func test_cada_heroi_comemora_do_seu_jeito() -> void:
	var looks: Array[Quaternion] = []
	for data: HeroData in HeroBook.load_heroes():
		var anim: Animation = _player_of(data).get_animation("cheer")
		for track: int in anim.get_track_count():
			var bone: String = String(anim.track_get_path(track)).get_slice(":", 1)
			if anim.track_get_type(track) == Animation.TYPE_ROTATION_3D and bone == "R_Upperarm":
				looks.append(anim.rotation_track_interpolate(track, anim.length * 0.5))
	assert_eq(looks.size(), 3)
	for i: int in looks.size():
		assert_gt(rad_to_deg(looks[i].angle_to(looks[(i + 1) % looks.size()])), 15.0)


func _player_of(data: HeroData) -> AnimationPlayer:
	var body: Node3D = autofree(data.model.instantiate())
	return body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


## O trecho mais parado do clipe: quanto andou, nele, a parte que mais andou.
func _least_moved(body: Node3D, clip: String) -> float:
	var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var tall: float = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y
	var frames: int = roundi(player.get_animation(clip).length * 60.0)
	var window: int = mini(WINDOW, frames)
	# Caminho somado de cada parte até cada quadro.
	var ways: Array[PackedFloat32Array] = []
	var last: Array[Vector3] = []
	player.play(clip)
	for frame: int in frames + 1:
		player.seek(frame / 60.0, true)
		var row: PackedFloat32Array = []
		for i: int in WATCHED.size():
			var spot: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(WATCHED[i])).origin
			row.append(0.0 if frame == 0 else ways[-1][i] + spot.distance_to(last[i]) / tall)
			if frame == 0:
				last.append(spot)
			last[i] = spot
		ways.append(row)
	var least: float = INF
	for frame: int in frames - window + 1:
		var most: float = 0.0
		for i: int in WATCHED.size():
			most = maxf(most, ways[frame + window][i] - ways[frame][i])
		least = minf(least, most)
	return least


## A placa é uma peça que ele segura: a mão esquerda fica na alça, parado, andando e batendo.
func test_a_mao_esquerda_segura_a_placa() -> void:
	for kind: String in ["brute", "henchman_big"]:
		var enemy: EnemyCube = _spawn(kind)
		enemy.asleep = false
		await wait_physics_frames(40)
		assert_lt(_hand_gap(enemy), 0.12, kind)


## Abrir a guarda não enterra mais a placa: ela gira na mão e o pé dela fica acima do piso.
func test_no_golpe_a_placa_abre_como_porta() -> void:
	var enemy: EnemyCube = _spawn("brute")
	var closed: Vector3 = enemy.plate.grip()
	for i: int in 60:
		enemy.plate.swing(true)
	assert_almost_eq(enemy.plate.rotation.y, EnemyPlate.SWING, 0.01)
	assert_lt(enemy.plate.grip().distance_to(closed), 0.01)
	assert_gt((enemy.plate.global_transform * enemy.plate.mesh.get_aabb()).position.y, 0.0)


func test_caido_ele_larga_a_placa() -> void:
	var enemy: EnemyCube = _spawn("brute")
	enemy.asleep = false
	await wait_physics_frames(30)
	var blow: AttackData = AttackData.new()
	blow.damage = 1.0
	enemy.life.health = 1.0
	enemy.life.take_hit(blow, -enemy._body.global_basis.z, enemy.global_position)
	await wait_physics_frames(50)
	assert_true(enemy.life.is_fallen())
	assert_eq(_model(enemy)._hold, 0.0)


func test_o_braco_alcanca_o_ponto_pedido() -> void:
	var enemy: EnemyCube = _spawn("brute")
	var bones: Skeleton3D = _model(enemy)._skeleton
	var shoulder: Vector3 = _joint(bones, EnemyModel.SHIELD_ARM[0])
	for way: Vector3 in [Vector3(0.3, -0.4, 1.0), Vector3(1.0, 0.2, 0.3), Vector3(0.1, -1.0, 0.4)]:
		var spot: Vector3 = shoulder + way.normalized() * 0.2
		BoneTurn.reach(bones, EnemyModel.SHIELD_ARM, spot, EnemyModel.ELBOW)
		assert_lt(_joint(bones, EnemyModel.SHIELD_ARM[2]).distance_to(spot), 0.005, str(way))


func _joint(bones: Skeleton3D, bone: String) -> Vector3:
	return bones.get_bone_global_pose(bones.find_bone(bone)).origin


## Distância da mão esquerda até a alça, em metros.
func _hand_gap(enemy: EnemyCube) -> float:
	var bones: Skeleton3D = _model(enemy)._skeleton
	var hand: Vector3 = bones.to_global(_joint(bones, EnemyModel.SHIELD_ARM[2]))
	return hand.distance_to(enemy.plate.grip())
