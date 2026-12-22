class_name BodyType
extends Resource
## Tipo de corpo do recruta: define que poderes o gás pode dar e que
## doença ele pode deixar.

@export var display_name: String = ""
@export var powers: Array[GasPower] = []
@export var disease: Disease
