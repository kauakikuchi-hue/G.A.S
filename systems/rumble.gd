class_name Rumble
extends RefCounted
## Vibração do controle de quem joga com este agente. É só um reforço: tudo o que ela diz já
## aparece na tela e no som.

const LIGHT: float = 0.3
const HEAVY: float = 0.7


## Um pulso curto. `strength` de 0 a 1 muda a força e a duração.
static func pulse(agent: AgentCube, strength: float) -> void:
	if not GameSettings.value("rumble"):
		return
	var pad: int = pad_of(agent)
	if pad != Pilot.NO_DEVICE:
		Input.start_joy_vibration(pad, strength * 0.6, strength, length(strength))


static func length(strength: float) -> float:
	return 0.06 + 0.16 * strength


## O controle ligado nesta máquina a quem manda no agente; NO_DEVICE se não há.
static func pad_of(agent: AgentCube) -> int:
	if not agent.is_player:
		return Pilot.NO_DEVICE
	if Online.on():
		return Party.main_pad if agent.pilot.slot == Online.my_slot() else Pilot.NO_DEVICE
	return agent.pilot.device if agent.pilot.is_guest() else Party.main_pad
