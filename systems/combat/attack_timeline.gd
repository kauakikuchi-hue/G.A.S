class_name AttackTimeline
extends RefCounted
## Em que tempo do golpe está um quadro. Sem nada visual, para testar sem cena.

enum Phase { IDLE, STARTUP, ACTIVE, RECOVERY }


static func total_frames(d: AttackData) -> int:
	return d.startup_frames + d.active_frames + d.recovery_frames


static func phase_at(d: AttackData, frame: int) -> Phase:
	if frame < 0:
		return Phase.IDLE
	if frame < d.startup_frames:
		return Phase.STARTUP
	if frame < d.startup_frames + d.active_frames:
		return Phase.ACTIVE
	if frame < total_frames(d):
		return Phase.RECOVERY
	return Phase.IDLE


## Se o jogador já pode emendar outro golpe neste quadro.
static func can_cancel(d: AttackData, frame: int) -> bool:
	if frame < 0:
		return true
	return frame >= d.startup_frames + d.active_frames + d.cancel_after_frames
