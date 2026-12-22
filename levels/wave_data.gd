class_name WaveData
extends Resource
## Quantos inimigos de cada tipo vêm em cada onda. Valores reais em data/waves.tres.

@export var grunts: PackedInt32Array = [3]
@export var chargers: PackedInt32Array = [0]
@export var brutes: PackedInt32Array = [0]
@export var shooters: PackedInt32Array = [0]
@export var binders: PackedInt32Array = [0]
## Reforço que entra pelas costas da equipe quando metade do grupo caiu. Fora da conta do grupo.
@export var flank: PackedInt32Array = [0]
## Onda em que o Devorador entra no lugar de um perseguidor, uma vez por missão; 0 = nunca.
@export var devourer_wave: int = 0
## Ondas até a missão terminar.
@export var mission_waves: int = 5
## Quadros de respiro entre uma onda e outra.
@export var pause_frames: int = 90
## Vida que o jogador recupera ao vencer uma onda.
@export var heal_on_clear: float = 35.0


## Quantidade na onda (a partir de 1). Depois do fim da tabela, repete a última.
static func count_at(table: PackedInt32Array, wave: int) -> int:
	if table.is_empty():
		return 0
	return table[clampi(wave - 1, 0, table.size() - 1)]


## Tamanho do grupo na onda.
func total_at(wave: int) -> int:
	var total: int = 0
	for table: PackedInt32Array in [grunts, chargers, brutes, shooters, binders]:
		total += count_at(table, wave)
	return total
