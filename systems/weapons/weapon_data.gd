class_name WeaponData
extends Resource
## Uma arma: tiro, pente e recarga. Valores reais em data/weapon_*.tres.

@export var display_name: String = "Pistola"
## Silhueta branca do cartão da HUD.
@export var figure: Texture2D
## Números de agente que usam esta arma (decidido no GDD).
@export var agent_numbers: PackedInt32Array = [1, 3, 5]
## Preparação = laser mínimo; recuperação = espera entre tiros.
@export var shot: AttackData
@export var magazine_size: int = 10
## Balas fora do pente; -1 = sem limite.
@export var reserve_size: int = -1
## Quadros para encher o pente, ou para cada bala se `reloads_per_round`.
@export var reload_frames: int = 72
## Recarrega bala por bala: atirar no meio aproveita as que já entraram.
@export var reloads_per_round: bool = false
## Atira sem parar enquanto o botão está apertado.
@export var automatic: bool = false
## Desvio máximo de cada tiro, em graus.
@export var spread_deg: float = 0.0
## Fração da velocidade de andar enquanto recarrega.
@export var reload_move_multiplier: float = 0.8
## Distância em que um aliado de IA gosta de lutar.
@export var ai_distance: float = 5.0
## Metros a mais entre o agente e o corpo no tiro final, pelo comprimento da arma.
@export var finish_room: float = 0.0
## Tom do disparo (arma maior = mais grave).
@export var sound: StringName = &"pistol"


## Arma do agente com esse número; a primeira da lista se nenhuma servir.
static func for_number(weapons: Array[WeaponData], number: int) -> WeaponData:
	for weapon: WeaponData in weapons:
		if weapon.agent_numbers.has(number):
			return weapon
	return weapons[0]
