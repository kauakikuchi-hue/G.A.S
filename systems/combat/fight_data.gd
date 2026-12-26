class_name FightData
extends Resource
## Ordem na luta: quanto valem os aliados e o que acontece com quem não age. Valores em data/.

## Fração do dano de quem não é comandado por gente.
@export var ally_damage: float = 0.5
## Quadros numa luta sem agir até chamar a atenção.
@export var idle_frames: int = 240
@export var idle_aggro: float = 2.0
## Há luta com um mutante acordado a esta distância.
@export var idle_range: float = 12.0
## Depois de apanhar de um jogador, o mutante não é segurado por aliado por estes quadros.
@export var loose_frames: int = 300


## Fração do dano que vale: o aliado da IA ajuda, mas não resolve.
func share_of(driven: bool) -> float:
	return 1.0 if driven else ally_damage
