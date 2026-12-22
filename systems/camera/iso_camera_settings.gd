class_name IsoCameraSettings
extends Resource
## Números da câmera isométrica. Valores reais ficam em data/camera_iso.tres.

## Inclinação acima do chão, em graus (a aba Qualidade pede 30 a 45).
@export_range(30.0, 45.0) var pitch_deg: float = 35.0
## Giro em volta do eixo vertical, em graus.
@export var yaw_deg: float = 45.0
## Distância da câmera ao alvo.
@export var distance: float = 20.0
## Tamanho da vista ortográfica (altura visível em metros).
@export var ortho_size: float = 14.0
## Quão rápido a câmera alcança o alvo (maior = mais grudada).
@export var follow_sharpness: float = 8.0
