class_name GasBar
extends ReloadBar
## Barra roxa que esvazia enquanto o poder do gás está ativo.

@onready var _gas: AgentGas = $"../Gas"


func progress() -> float:
	return _gas.time_left()
