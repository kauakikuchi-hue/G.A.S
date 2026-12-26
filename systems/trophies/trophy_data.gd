class_name TrophyData
extends Resource
## Um troféu do Hall da Fama: o que conta, quanto precisa e a peça que vai no pedestal.
## Valores em data/trophies/.

@export var id: StringName = &""
## Nome na placa depois de ganho.
@export var title: String = ""
## A conta que ele acompanha (ver TrophyBook).
@export var fact: StringName = &""
@export var goal: int = 1
## O que está sendo contado, em poucas palavras. Aparece embaixo do progresso.
@export var deed: String = ""
## Ordem no salão.
@export var place: int = 0
@export_group("Peça")
@export_file("*.glb", "*.tscn") var body: String = ""
@export var pose: StringName = &"idle"
## Segundo da animação em que a peça congela.
@export var pose_at: float = 0.0
## Altura da peça, em metros.
@export var height: float = 1.35
## Giro em graus: zero olha para a câmera.
@export var turn: float = 0.0
@export var metal: Color = Color(0.72, 0.5, 0.3)
