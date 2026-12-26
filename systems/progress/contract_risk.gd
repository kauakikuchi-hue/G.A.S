class_name ContractRisk
extends Resource
## O que vem junto com o serviço: deixa a missão pior e o pagamento melhor.

@export var id: StringName = &""
@export var line: String = ""
## Quanto o dinheiro do serviço multiplica.
@export var pay: float = 1.0
## Degraus a mais nos grupos de mutantes.
@export var steps: int = 0
## O andar 1 começa sem luz.
@export var dark: bool = false
## Quanto da cura da sala limpa e do elevador chega de verdade.
@export var heal: float = 1.0
