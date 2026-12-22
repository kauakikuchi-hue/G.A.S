class_name FloorData
extends Resource
## Um andar do bunker: tamanho, grupos de inimigos, o que o vilão apronta e a aparência.
## Valores reais em data/floor_*.tres.

@export var display_name: String = ""
@export var room_count: int = 11
## Um grupo por palavra, do mais fácil ao mais difícil: p perseguidor, i investida, a atirador,
## c controlador, b bruto, d devorador.
@export var groups: PackedStringArray = []
## Capanga que guarda a saída.
@export var boss: PackedScene
## Quantos contratempos o andar sorteia.
@export var mishaps: int = 1
## Módulos de equipe: &"wounded", &"dark", &"sealed", &"watch", &"lasers", &"vault", &"toxic".
@export var modules: Array[StringName] = []
## Saída com senha, porta pesada ou nada.
@export_enum("senha", "porta", "nenhuma") var gate: String = "senha"
@export var heal_on_clear: float = 25.0

@export_group("Aparência")
## Som de fundo do andar, em audio/ambience.
@export_enum("concrete", "water", "flesh", "lab", "tunnel") var ambience: String = "concrete"
## Água parada no chão desde o começo, só de aparência.
@export var wet: bool = false
@export var floor_a: Color = Color(0.42, 0.43, 0.45)
@export var floor_b: Color = Color(0.37, 0.38, 0.4)
@export var seam: Color = Color(0.25, 0.26, 0.28)
@export var wall: Color = Color(0.5, 0.52, 0.54)
@export var wall_top: Color = Color(0.66, 0.68, 0.7)
@export var band: Color = Color(0.2, 0.36, 0.4)
@export var flesh_color: Color = Color(0.33, 0.15, 0.14)
@export_range(0.0, 1.0) var grime: float = 0.15
@export_range(0.0, 1.0) var flesh: float = 0.0
@export var ambient: Color = Color(0.62, 0.66, 0.72)
@export var ambient_energy: float = 0.7
@export var sun: Color = Color(1.0, 0.97, 0.92)
@export var sun_energy: float = 1.0
