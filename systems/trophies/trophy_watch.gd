class_name TrophyWatch
extends Node
## Acompanha a missão de fora e soma o que vale troféu. Mora na raiz da árvore, de um mapa para o
## outro. Só lê a partida, nunca mexe nela: no online cada máquina conta o seu.

const GRADES: String = "FEDCBA"

static var live: TrophyWatch

var notice: TrophyNotice = TrophyNotice.new()

var _director: BunkerDirector
var _closed: bool = false
var _dirty: bool = false


## O vigia desta partida; na primeira vez, cria.
static func ensure(tree: SceneTree) -> TrophyWatch:
	if not is_instance_valid(live):
		live = TrophyWatch.new()
		tree.root.add_child.call_deferred(live)
	return live


## De 1 (F) a 6 (A); zero se a placa não tem letra.
static func rank_of(tag: String) -> int:
	return GRADES.find(tag.right(1)) + 1 if not tag.is_empty() else 0


## O tipo do mutante, tirado do nome da cena: enemy_brute.tscn vira "brute".
static func kind_of(enemy: EnemyCube) -> String:
	return enemy.scene_file_path.get_file().trim_prefix("enemy_").trim_suffix(".tscn")


func _ready() -> void:
	name = "TrophyWatch"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(notice)


func _exit_tree() -> void:
	_keep()


func _physics_process(_delta: float) -> void:
	var map: Node = get_tree().current_scene
	if map and not is_instance_valid(_director):
		var director: BunkerDirector = map.get_node_or_null("Director") as BunkerDirector
		if director and director.is_node_ready():
			follow(director)
	look()


## Passa a acompanhar esta missão.
func follow(director: BunkerDirector) -> void:
	_director = director
	_closed = false
	director.floor_started.connect(_on_floor_started)
	for agent: AgentCube in director.squad.members:
		agent.finish.landed.connect(_on_finished.bind(agent))


## Vê se a missão acabou. Conta uma vez só.
func look() -> void:
	if _closed or not is_instance_valid(_director):
		return
	if _director.stage != BunkerDirector.Stage.LEAVING:
		return
	_closed = true
	if _director.won:
		_count(TrophyBook.FLOORS)
		_count(TrophyBook.MISSIONS)
		if _director.squad.falls == 0:
			_count(TrophyBook.CLEAN)
		if _director.radio.hero:
			_count(TrophyBook.SHADOW)
		if _director.fight:
			_count(StringName(TrophyBook.BEAT_KIND + kind_of(_director.fight.villain)))
	_keep()


## Recorde de grau, visto na placa de quem joga aqui.
func see_grade(tag: String) -> void:
	_announce(TrophyBook.reach(TrophyBook.GRADE, rank_of(tag)))


func _on_floor_started(_map: FloorMap) -> void:
	if _director.floor_index > 0:
		_count(TrophyBook.FLOORS)
		_keep()


func _on_finished(enemy: EnemyCube, agent: AgentCube) -> void:
	if Online.on() and agent.pilot.slot != Online.my_slot():
		return
	_count(TrophyBook.FINISHED)
	_count(StringName(TrophyBook.FINISHED_KIND + kind_of(enemy)))


func _count(fact: StringName) -> void:
	_dirty = true
	_announce(TrophyBook.add(fact))


func _announce(fresh: Array[TrophyData]) -> void:
	if fresh.is_empty():
		return
	_dirty = true
	_keep()
	notice.show_all(fresh)


func _keep() -> void:
	if _dirty:
		TrophyBook.save()
	_dirty = false
