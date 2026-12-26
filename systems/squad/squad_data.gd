class_name SquadData
extends Resource
## Números de cair e levantar. Valores reais em data/squad.tres.

## Quadros para salvar quem cai pela primeira vez; cada queda corta pela metade.
@export var first_window_frames: int = 3600
@export var min_window_frames: int = 180
## Quadros que o 5 precisa ficar perto para levantar alguém.
@export var revive_frames: int = 120
@export var revive_radius: float = 1.7
## Parte da vida máxima com que o agente levanta.
@export var revive_health: float = 0.4
## Atenção que o 5 chama (o jogador vale 1).
@export var medic_aggro: float = 0.45

## Cura do 5: vida devolvida, alcance e espera em quadros.
@export var heal_amount: float = 30.0
@export var heal_radius: float = 6.0
@export var heal_cooldown_frames: float = 600.0
## O médico de IA cura quem está abaixo desta parte da vida.
@export var ai_heal_below: float = 0.65
## Campo de visão a mais quando o jogador é o 2.
@export var sniper_vision: float = 1.15

## Formações na ordem em que o 1 troca.
@export var formations: Array[FormationData] = []
## Distância do lugar em que a formação ainda conta.
@export var hold_distance: float = 2.2
## Aliados na posição para a formação valer.
@export var hold_count: int = 2
## O líder de IA fecha a retranca quando a vida média cai abaixo disto.
@export var ai_turtle_below: float = 0.6

## Quanto o aliado se afasta do lugar com a ordem de avançar ou focar, recuar e defender.
@export var advance_leash: float = 9.0
@export var retreat_leash: float = 0.8
@export var defend_leash: float = 2.5
## Recuando, o grupo se fecha: fração da distância normal da formação.
@export var retreat_scale: float = 0.6

## Espera da mecânica do 3 (suprimento, sobrecarga) e da granada do 4, em quadros.
@export var radio_wait: float = 1080.0
@export var grenade_wait: float = 720.0
## Dano de cada mordida do frasco do 5, por nível do caminho Química.
@export var flask_damage: float = 6.0
