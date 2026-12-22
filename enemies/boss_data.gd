class_name BossData
extends Resource
## Números de um mini-chefe. Valores reais em data/boss_*.tres.

@export_group("Fases")
@export var phase_two_at: float = 0.5
@export var phase_one: Array[AttackData] = []
@export var phase_two: Array[AttackData] = []
## Golpes que valem nas duas fases.
@export var traits: Array[AttackData] = []
## Sequência: o último golpe sorteia uma destas preparações.
@export var combo: Array[AttackData] = []
@export var endings: PackedInt32Array = [22, 52]

## Quem apanha dele fica lento.
@export var grips: bool = false
@export var grip_frames: int = 75

@export_group("Postura")
@export var posture: float = 100.0
@export var posture_drain: float = 8.0
@export var posture_heavy: float = 20.0
@export var posture_back: float = 6.0
## Sobrecarga do 3: em vez de paralisar, enche isto.
@export var posture_stun: float = 40.0
@export var kneel_frames: int = 180

@export_group("Pune descuido")
@export var punish: AttackData
@export var punish_wait: int = 300
@export var punish_reach: float = 9.0
