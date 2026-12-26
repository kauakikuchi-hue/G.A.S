class_name BodySkin
extends RefCounted
## O material de todo corpo em cena. Cor, relevo e brilho por peça vêm pintados no modelo
## (art_source/corpos); aqui entram a luz de contorno e a sombra das dobras.

## A borda acesa separa o corpo do chão.
const RIM: float = 0.35
const RIM_TINT: float = 0.25
## Quanto a sombra pintada nas dobras também escurece a luz direta.
const FOLDS: float = 0.35

## Um por textura e tom: corpos iguais dividem o mesmo.
static var _made: Dictionary[String, BaseMaterial3D] = {}


## Veste cada parte pintada do corpo; vidro e afins ficam como vieram. `paint` troca a cor
## do modelo por outra, para quem empresta o corpo de outro.
static func wear(mesh: MeshInstance3D, tint: Color = Color.WHITE, paint: Texture2D = null) -> void:
	for surface: int in mesh.mesh.get_surface_count():
		var source: BaseMaterial3D = mesh.mesh.surface_get_material(surface) as BaseMaterial3D
		if source and source.albedo_texture:
			mesh.set_surface_override_material(surface, _look_of(source, tint, paint))


static func _look_of(source: BaseMaterial3D, tint: Color, paint: Texture2D) -> BaseMaterial3D:
	var painted: int = paint.get_instance_id() if paint else 0
	var key: String = "%d %s %d" % [source.get_instance_id(), tint.to_html(), painted]
	if not _made.has(key):
		var look: BaseMaterial3D = source.duplicate() as BaseMaterial3D
		look.albedo_color = tint
		if paint:
			look.albedo_texture = paint
		look.ao_light_affect = FOLDS
		look.rim_enabled = true
		look.rim = RIM
		look.rim_tint = RIM_TINT
		_made[key] = look
	return _made[key]
