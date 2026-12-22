class_name AttackData
extends Resource
## Tabela de um golpe, em quadros de física (60 por segundo). Valores reais em data/.

## Como a kill cam mostra quem morre deste golpe.
enum Death { BITE, FLAT, HOLE, SWALLOW, ZAP, FRIEND, METEOR }

## Quadros de preparação antes de o golpe valer.
@export var startup_frames: int = 4
## Quadros em que o golpe acerta.
@export var active_frames: int = 3
## Quadros de recuperação depois do golpe.
@export var recovery_frames: int = 14
## A partir de quantos quadros de recuperação dá para cancelar com outro golpe.
@export var cancel_after_frames: int = 6
@export var damage: float = 10.0
## Alcance do golpe, em metros, a partir do centro do agente.
@export var reach: float = 1.6
## Abertura do golpe, em graus, à frente do agente.
@export var arc_deg: float = 110.0
## Quadros de hitstop em quem bate e em quem apanha (leve: 2 a 4; pesado: 6 a 10).
@export var hitstop_frames: int = 3
## Trauma somado à câmera no acerto (0 a 1; o tremor usa o quadrado).
@export var shake_trauma: float = 0.35
## Velocidade do empurrão no alvo, em m/s.
@export var knockback: float = 4.0
## Fração da velocidade de andar permitida durante o golpe.
@export var move_multiplier: float = 0.25
## Passo à frente durante preparação e golpe, em m/s.
@export var lunge_speed: float = 2.5
## Se interrompe o ataque de inimigos comuns (golpe pesado).
@export var staggers: bool = false
## Largura da faixa, em metros; 0 = o golpe é em arco ou círculo.
@export var lane_width: float = 0.0
## Se a marca segue um alvo só, e só ele leva dano.
@export var tracks_target: bool = false
## Quadros finais do aviso em que a marca para de seguir e o inimigo dá o bote.
@export var lock_frames: int = 0
## Distância em que o inimigo começa este golpe; 0 = usa a dele.
@export var start_distance: float = 0.0
## Golpe grande de inimigo: marca o chão durante o aviso. Golpe comum (falso) é lido
## só pela pose e pelo tempo, e ocupa uma das vagas de atacante do alvo.
@export var ground_mark: bool = true
## Tiro: o bloqueio frontal do tanque para.
@export var is_shot: bool = false
## Golpe de inimigo que também fere outros mutantes no caminho.
@export var hurts_mutants: bool = false
@export var death: Death = Death.BITE


## Golpe pesado pela regra da aba Qualidade (6 a 10 quadros de hitstop).
func is_heavy() -> bool:
	return hitstop_frames >= 6
