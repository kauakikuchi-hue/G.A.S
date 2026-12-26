class_name MarkerSettings
extends Resource
## Aparência do anel no chão e do marcador acima da cabeça. Valores em data/agent_markers.tres.

## Cor do anel do agente do jogador (fora do código de cores de efeitos).
@export var player_color: Color = Color(0.95, 0.95, 0.92, 1.0)
## Cor do anel dos outros agentes.
@export var ally_color: Color = Color(0.66, 0.64, 0.7, 1.0)
## Cor de cada convidado do co-op, longe do vermelho, roxo, azul-gelo e amarelo das regras.
@export var guest_colors: Array[Color] = [
	Color(1.0, 0.5, 0.78), Color(0.62, 1.0, 0.25), Color(1.0, 0.62, 0.35), Color(0.35, 0.85, 0.7)
]
## Raio do anel, em metros.
@export var ring_radius: float = 0.62
## Espessura do anel dos aliados.
@export var ally_width: float = 0.06
## Espessura do anel do jogador (mais grosso, para achar rápido).
@export var player_width: float = 0.12
## Altura do marcador acima do chão.
@export var marker_height: float = 1.55
## Tamanho do texto da placa (número e nota, ex.: 3B).
@export var tag_font_size: int = 48
