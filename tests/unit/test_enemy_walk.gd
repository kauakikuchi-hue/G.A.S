extends GutTest
## O andar das ameaças: braço pendurado, pé que não patina, ritmo próximo do natural e ninguém
## no mesmo passo.

const KINDS: Array[String] = [
	"cube",
	"stalker",
	"charger",
	"brute",
	"shooter",
	"supporter",
	"binder",
	"devourer",
	"henchman_small",
	"henchman_big",
	"villain",
	"villain_doctor",
	"villain_matriarch",
]
## Braço para fora do corpo, em graus, na média do passo.
const OPEN: float = 20.0
## Quanto o pé de apoio pode andar no chão, em fração da velocidade.
const SLIDE: float = 0.15
const SAMPLES: int = 48


func _stats(kind: String) -> EnemyStats:
	return load("res://data/enemy_%s_stats.tres" % kind) as EnemyStats


func _rig(stats: EnemyStats) -> Dictionary:
	var rig: Node3D = autofree(stats.model.instantiate()) as Node3D
	add_child(rig)
	var anim: AnimationPlayer = rig.find_children("*", "AnimationPlayer", true, false)[0]
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return {"anim": anim, "bones": rig.find_children("*", "Skeleton3D", true, false)[0]}


func _pose(anim: AnimationPlayer, clip: StringName, part: float) -> void:
	anim.play(clip)
	anim.seek(anim.get_animation(clip).length * part, true)
	anim.advance(0.0)


func _arm_open(bones: Skeleton3D, side: String) -> float:
	var shoulder: Vector3 = _bone(bones, side + "_Upperarm")
	var hand: Vector3 = _bone(bones, side + "_Hand")
	var way: Vector3 = hand - shoulder
	var out: float = way.x if side == "L" else -way.x
	return rad_to_deg(atan2(out, Vector2(way.y, way.z).length()))


func _bone(bones: Skeleton3D, bone: String) -> Vector3:
	return bones.get_bone_global_pose(bones.find_bone(bone)).origin


## As pontas que pisam: nos de muitas patas, o último osso de cada pata que chega ao chão.
func _feet(bones: Skeleton3D) -> Array[String]:
	if bones.find_bone("L_ToeBase") >= 0:
		return ["L_ToeBase", "R_ToeBase"]
	var feet: Array[String] = []
	for i: int in bones.get_bone_count():
		var low: bool = bones.get_bone_global_rest(i).origin.y < 0.13
		if low and bones.get_bone_children(i).is_empty():
			feet.append(bones.get_bone_name(i))
	return feet


func test_ninguem_anda_de_braco_aberto() -> void:
	for kind: String in KINDS:
		var stats: EnemyStats = _stats(kind)
		var rig: Dictionary = _rig(stats)
		var bones: Skeleton3D = rig["bones"]
		if bones.find_bone("L_Upperarm") < 0:
			continue
		for gait: GaitData in stats.gaits:
			for side: String in ["L", "R"]:
				var total: float = 0.0
				for i: int in SAMPLES:
					_pose(rig["anim"], gait.clip, float(i) / SAMPLES)
					total += _arm_open(bones, side)
				var name: String = "%s %s %s" % [kind, gait.clip, side]
				assert_lt(total / SAMPLES, OPEN, name + " anda de braço aberto")


## O pé que está no chão volta na mesma velocidade em que o corpo vai.
func test_pe_de_apoio_nao_patina() -> void:
	for kind: String in KINDS:
		var stats: EnemyStats = _stats(kind)
		var rig: Dictionary = _rig(stats)
		for gait: GaitData in stats.gaits:
			var slide: float = _slide(rig, gait)
			assert_lt(slide, SLIDE, "%s %s patina" % [kind, gait.clip])


## Meio dos deslizes de todos os pés de apoio, em fração da velocidade do passo.
func _slide(rig: Dictionary, gait: GaitData) -> float:
	var bones: Skeleton3D = rig["bones"]
	var anim: AnimationPlayer = rig["anim"]
	var feet: Array[String] = _feet(bones)
	assert_gt(feet.size(), 1)
	var way: Vector3 = Vector3.LEFT if gait.sideways else Vector3.BACK
	var tick: float = anim.get_animation(gait.clip).length / SAMPLES
	var track: Dictionary[String, PackedVector3Array] = {}
	for foot: String in feet:
		track[foot] = PackedVector3Array()
	for i: int in SAMPLES + 1:
		_pose(anim, gait.clip, float(i) / SAMPLES * 0.999)
		for foot: String in feet:
			track[foot].append(_bone(bones, foot) + way * gait.speed * tick * i)
	var slips: Array[float] = []
	for foot: String in feet:
		var spots: PackedVector3Array = track[foot]
		var low: float = INF
		for spot: Vector3 in spots:
			low = minf(low, spot.y)
		for i: int in SAMPLES:
			if maxf(spots[i].y, spots[i + 1].y) < low + 0.012:
				var moved: Vector3 = spots[i + 1] - spots[i]
				slips.append(Vector2(moved.x, moved.z).length() / tick / gait.speed)
	slips.sort()
	return slips[slips.size() / 2] if not slips.is_empty() else 1.0


## Correndo a toda, o passo não roda nem muito rápido nem em câmera lenta.
func test_a_velocidade_maxima_tem_um_andar_feito_para_ela() -> void:
	for kind: String in KINDS:
		var stats: EnemyStats = _stats(kind)
		var walk: EnemyWalk = EnemyWalk.new(stats.gaits, stats.model_scale, true)
		walk.step(stats.move_speed, 0.0, 1.0, func(_clip: StringName) -> float: return 1.0)
		assert_between(walk.rate(stats.move_speed), 0.8, 1.2, kind)


func test_dois_iguais_comecam_em_passos_diferentes() -> void:
	var stats: EnemyStats = _stats("cube")
	var one: EnemyWalk = EnemyWalk.new(stats.gaits, stats.model_scale, true)
	var two: EnemyWalk = EnemyWalk.new(stats.gaits, stats.model_scale, true)
	assert_gt(absf(one.phase - two.phase), 0.1)


func test_o_passo_anda_o_que_o_corpo_andou() -> void:
	var stats: EnemyStats = _stats("henchman_small")
	var walk: EnemyWalk = EnemyWalk.new(stats.gaits, stats.model_scale, true)
	var before: float = walk.phase
	walk.step(5.0, 0.0, 1.0, func(_clip: StringName) -> float: return 0.6)
	var share: float = fposmod(walk.phase - before, 1.0)
	assert_almost_eq(share * 0.6 * walk.gait.speed * stats.model_scale, 5.0 / 60.0, 0.001)


## Rondando de lado, o quadril vai para onde anda; de costas, o passo volta.
func test_o_quadril_vai_para_onde_anda() -> void:
	var stats: EnemyStats = _stats("cube")
	var length: Callable = func(_clip: StringName) -> float: return 1.0
	var walk: EnemyWalk = EnemyWalk.new(stats.gaits, stats.model_scale, true)
	for i: int in 60:
		walk.step(3.0, PI * 0.4, 1.0, length)
	assert_almost_eq(walk.twist, PI * 0.4, 0.01)
	for i: int in 60:
		walk.step(3.0, PI, 1.0, length)
	assert_true(walk.backwards)
	assert_almost_eq(walk.twist, 0.0, 0.01)


## Bicho de muitas patas anda de lado como caranguejo, sem virar.
func test_muitas_patas_andam_de_lado() -> void:
	var stats: EnemyStats = _stats("shooter")
	var length: Callable = func(_clip: StringName) -> float: return 1.0
	var walk: EnemyWalk = EnemyWalk.new(stats.gaits, stats.model_scale, false)
	for i: int in 60:
		walk.step(2.2, -PI * 0.5, 1.0, length)
	assert_true(walk.gait.sideways)
	assert_false(walk.backwards, "direita é o passo como foi feito")
	assert_almost_eq(walk.twist, 0.0, 0.01)
	walk.step(2.2, PI * 0.5, 1.0, length)
	assert_true(walk.backwards)


## Todo corpo tem as animações que o jogo pede.
func test_todo_andar_existe_no_corpo() -> void:
	for kind: String in KINDS:
		var stats: EnemyStats = _stats(kind)
		var rig: Dictionary = _rig(stats)
		var anim: AnimationPlayer = rig["anim"]
		assert_false(stats.gaits.is_empty(), kind)
		for gait: GaitData in stats.gaits:
			assert_true(anim.has_animation(gait.clip), "%s %s" % [kind, gait.clip])
		for clip: StringName in [&"walk", &"notice", stats.model_idle]:
			assert_true(anim.has_animation(clip), "%s %s" % [kind, clip])
