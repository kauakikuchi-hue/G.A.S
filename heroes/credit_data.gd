class_name CreditData
extends Resource
## Números de quem assina a glória. O bônus de cada herói está em data/hero_*.tres; o resto, em
## data/hero_credit.tres.

const PATH: String = "res://data/hero_credit.tres"

## Quanto a verdade custa; leva o que houver, se faltar.
@export var truth_fine: int = 40
## Pontos de caminho para cada sobrevivente.
@export var truth_points: int = 1
## Quadros vendo o vilão cair antes de o papel chegar.
@export var beat_frames: int = 70


static func load_data() -> CreditData:
	return load(PATH) as CreditData
