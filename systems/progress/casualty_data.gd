class_name CasualtyData
extends Resource
## Números do formulário de baixa e as palavras do laudo. Valores reais em data/casualties.tres.

@export_group("Pensão")
@export var pension_base: int = 30
@export var pension_per_mission: int = 15
## O máximo por morto.
@export var pension_max: int = 120
## Equipe inteira morta: a parte da soma que o seguro paga.
@export var pension_team_share: float = 0.5

@export_group("Memorial")
## Quadros no chão até o Memorial levantar o primeiro caído.
@export var rise_frames: int = 84
## Parte da vida com que ele levanta.
@export var rise_health: float = 0.4
## Quantas fichas o quadro mostra a quem chega perto.
@export var board_lines: int = 5

@export_group("Laudo")
## Pelo jeito de morrer do golpe (AttackData.Death).
@export var words: Dictionary[int, String] = {}
@export var word_shot: String = ""
## O gás solto no ar, que fere sem ninguém ter batido.
@export var poison: AttackData
@export var word_poison: String = ""
@export var word_friend: String = ""
## O golpe foi dele mesmo.
@export var word_self: String = ""
## Um mutante o terminou no chão.
@export var word_executed: String = ""
@export var word_unknown: String = ""

@export_group("Na base")
## Quadros entre a volta e o primeiro papel, e entre um papel e outro.
@export var first_wait: int = 40
@export var next_wait: int = 12
