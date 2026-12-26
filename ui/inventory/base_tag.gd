class_name BaseTag
extends HudCard
## Na base não há o cartão grande da luta: fica a placa de quem está nesta tela, com a tecla do
## inventário. Clicar ou tocar nela abre a bancada.

const PLATE: Vector2 = Vector2(118.0, 56.0)
const NUMBER: int = 36
const PATCH: Rect2 = Rect2(38.0, 21.0, 15.0, 15.0)
const CAP: Rect2 = Rect2(78.0, 16.0, 24.0, 24.0)

var _layer: CanvasLayer = CanvasLayer.new()


## Uma camada pronta com a placa, para o mapa pendurar.
static func layered() -> CanvasLayer:
	var tag: BaseTag = BaseTag.new()
	tag._layer.name = "BaseTag"
	tag._layer.layer = 6
	tag._layer.add_to_group(ShopScreen.HUD)
	tag._layer.add_child(tag)
	return tag._layer


func _ready() -> void:
	super()
	size = PLATE
	get_viewport().size_changed.connect(_place)
	_place()


## No canto do cartão da luta: na base da tela, ou no alto se os polegares moram embaixo.
func _place() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var touch: bool = DisplayServer.is_touchscreen_available()
	var top: float = HudLayout.EDGE if touch else screen.y - HudLayout.EDGE - PLATE.y
	position = Vector2(HudLayout.EDGE, top)


## Quem está nesta tela; ninguém enquanto o título segura a base.
func agent() -> AgentCube:
	var who: AgentCube = InventoryScreen.agent_of(get_tree(), null, InventoryScreen.mine())
	return who if who and who.process_mode != PROCESS_MODE_DISABLED else null


func _input(event: InputEvent) -> void:
	if _is_tap(event) or InventoryScreen.is_click(event, self):
		if InventoryScreen.open(_layer.get_parent()):
			get_viewport().set_input_as_handled()


func _face() -> Array:
	var who: AgentCube = agent()
	return [
		who.tag if who else "",
		KeyBinds.on_pad,
		KeyBinds.on_touch,
		HudDraw.stripe(who) if who else Color.WHITE
	]


func _draw() -> void:
	var who: AgentCube = agent()
	if who == null:
		return
	HudDraw.plate(
		self, Rect2(Vector2.ZERO, PLATE), HudDraw.stripe(who), Color(MenuStyle.PAPER, 0.88)
	)
	HudDraw.text(self, Vector2(13.0, 40.0), str(who.number()), NUMBER, MenuStyle.INK)
	HudDraw.patch(self, PATCH, who.tag.substr(1), MenuStyle.INK)
	if KeyBinds.on_touch or KeyBinds.on_pad:
		return
	var key: String = KeyBinds.short(InventoryScreen.ACTION, false)
	var wide: float = KeyCap.width(key, CAP.size.y, 14)
	KeyCap.paint(self, Rect2(CAP.end.x - wide, CAP.position.y, wide, CAP.size.y), key, 14)
