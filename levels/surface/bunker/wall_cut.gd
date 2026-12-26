class_name WallCut
extends RefCounted
## O recorte pontilhado do que fica entre a câmera e os agentes. Os materiais desta pasta com `cut`
## ligado furam sozinhos; quem monta o mapa só diz, a cada quadro, onde estão os agentes.

## Lugares que o shader tem; ele usa só os que forem preenchidos.
const PLACES: int = 5
## Todo material desta pasta com `cut` ligado, e só eles. Quem ficar de fora tapa o agente.
const MATERIALS: Array[ShaderMaterial] = [
	preload("res://levels/surface/bunker/parede_salao.tres"),
	preload("res://levels/surface/bunker/parede_dormitorio.tres"),
	preload("res://levels/surface/bunker/parede_treino.tres"),
	preload("res://levels/surface/bunker/parede_saida.tres"),
	preload("res://levels/surface/bunker/parede_bar.tres"),
	preload("res://levels/surface/bunker/parede_azulejo.tres"),
	preload("res://levels/surface/bunker/azulejo.tres"),
	preload("res://levels/surface/bunker/painel.tres"),
	preload("res://levels/surface/bunker/lambri.tres"),
	preload("res://levels/surface/bunker/aco_parede.tres"),
	preload("res://levels/surface/bunker/aco_claro_parede.tres"),
	preload("res://levels/surface/bunker/ferro_parede.tres"),
	preload("res://levels/surface/bunker/cano.tres"),
	preload("res://levels/surface/bunker/luz_quente.tres"),
	preload("res://levels/surface/bunker/luz_fria.tres"),
]
## Menos que isto, em metros, não muda o recorte de ninguém.
const STEP: float = 0.02

static var _sent: PackedVector3Array = []
static var _count: int = -1


## Pés dos agentes, no mundo. Além de cinco, os outros ficam de fora. Com todo mundo parado não
## escreve nada: cada material mexido vai de novo inteiro para a placa de vídeo.
static func update(at: PackedVector3Array) -> void:
	var count: int = mini(at.size(), PLACES)
	var sent: PackedVector3Array = at.slice(0, count)
	sent.resize(PLACES)
	for i: int in count:
		sent[i] = sent[i].snappedf(STEP)
	if count == _count and sent == _sent:
		return
	_sent = sent
	_count = count
	for mat: ShaderMaterial in MATERIALS:
		mat.set_shader_parameter(&"agent_pos", sent)
		mat.set_shader_parameter(&"agent_count", count)
