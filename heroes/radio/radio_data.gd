class_name RadioData
extends Resource
## Números da chamada do herói. Valores reais em data/radio.tres. Tempo em quadros.

static var _shared: RadioData

## Quanto o acerto tira da espera e quanto o erro soma.
@export var hit_frames: int = 180
@export var miss_frames: int = 60
## De quanto em quanto tempo o 3 da IA acerta um.
@export var ally_every: int = 600
## Quanto o resultado de uma rodada fica na tela do rádio.
@export var result_frames: int = 26
## Quanto segurar o E para abrir o rádio.
@export var hold_frames: int = 22

@export_group("Hordas")
@export var horde_every: int = 480
@export var horde_first: int = 2
@export var horde_step: int = 1
## Mutantes da chamada de pé ao mesmo tempo.
@export var horde_limit: int = 10
## Quem vem, na ordem: as letras dos grupos do andar.
@export var horde_letters: String = "ppippeipp"

@export_group("Visita")
## O herói que veio à toa fica este tempo, e o que venceu a luta também.
@export var scorn_frames: int = 170
@export var cheer_frames: int = 130
## Metros livres entre o corpo do vilão e o pouso: mais perto, ele esconde a chegada.
@export var landing_room: float = 1.8


static func load_data() -> RadioData:
	if _shared == null:
		_shared = load("res://data/radio.tres") as RadioData
	return _shared
