extends GutTest
## O corpo animado do inimigo só observa: mostra a pose certa e não muda nenhuma regra.

const KINDS: Array[String] = [
	"cube",
	"charger",
	"brute",
	"shooter",
	"binder",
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
]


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
	await wait_physics_frames(20)
	assert_false(is_instance_valid(enemy), "o inimigo some no tempo de sempre")
	assert_true(is_instance_valid(model), "o corpo fica no chão")
	model.queue_free()


func test_heroi_tem_as_suas_poses() -> void:
	for data: HeroData in HeroCall.load_heroes():
		var body: Node3D = autofree(data.model.instantiate())
		var player: AnimationPlayer = (
			body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		)
		for clip: String in ["idle", "run", "leap", "bite", "strike", "carry", "cheer", "fall"]:
			assert_true(player.has_animation(clip), data.display_name + " " + clip)
