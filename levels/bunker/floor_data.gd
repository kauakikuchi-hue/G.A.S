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
## Salas com marco, luz e parede baixa. Vazio = o desenho antigo, com as cores daqui de baixo.
@export var rooms: RoomSet
## Número do andar pintado no chão.
@export var sign_text: String = ""
## Som de fundo do andar, em audio/ambience.
@export_enum("concrete", "water", "flesh", "lab", "tunnel") var ambience: String = "concrete"
## Água parada no chão desde o começo, só de aparência.
@export var wet: bool = false
## Material da parede: concreto pintado ou azulejo.
@export var skin: Texture2D = preload("res://levels/surface/parede.jpg")
## Metros que uma repetição do material cobre.
@export var skin_size: float = 3.0
@export var floor_a: Color = Color(0.406, 0.402, 0.413)
@export var floor_b: Color = Color(0.36, 0.356, 0.367)
@export var seam: Color = Color(0.157, 0.154, 0.164)
@export var wall: Color = Color(0.372, 0.367, 0.378)
@export var wall_top: Color = Color(0.462, 0.458, 0.468)
@export var band: Color = Color(0.33, 0.07, 0.1)
@export var flesh_color: Color = Color(0.54, 0.5, 0.54)
@export_range(0.0, 1.0) var grime: float = 0.15
@export_range(0.0, 1.0) var flesh: float = 0.0
@export var ambient: Color = Color(0.653, 0.646, 0.671)
@export var ambient_energy: float = 0.7
@export var sun: Color = Color(0.986, 0.974, 0.978)
@export var sun_energy: float = 1.0
