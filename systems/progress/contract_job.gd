class_name ContractJob
extends Resource
## Um serviço do elevador: o que fazer além de derrubar o vilão, e quanto rende antes do risco.

## Também é o nome da ilustração da ficha.
@export var id: StringName = &""
@export var title: String = ""
## O serviço em poucas palavras, na ficha.
@export var line: String = ""
## Pago só com a missão vencida.
@export var money: int = 0
## Treinos para cada agente que voltar.
@export var training: int = 0
## Usos de gás para cada um, na hora em que o serviço é cumprido.
@export var gas_uses: int = 0
