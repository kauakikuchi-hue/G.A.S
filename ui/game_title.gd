class_name GameTitle
extends CanvasLayer
## A abertura: a gravura da capa na tela toda, o nome do jogo e as primeiras escolhas, na parte
## vazia do desenho. O clube espera atrás e aparece quando o jogador escolhe jogar.

const ART: Texture2D = preload("res://ui/title/capa.jpg")
const PRINT: Shader = preload("res://ui/title/print.gdshader")
const FADE: float = 0.6
const LEFT: float = 52.0
const WIDE: float = 316.0
## Quanto a gravura cresce ao sair: a câmera entra no corredor.
const PUSH: float = 1.12

## Aparece uma vez por abertura do jogo, não a cada volta ao clube.
static var shown: bool = false

var _player: AgentCube
var _menu: GameMenu
var _art: TextureRect = TextureRect.new()
var _box: Control = Control.new()
var _rows: VBoxContainer = VBoxContainer.new()
var _leaving: bool = false


func setup(player: AgentCube, menu: GameMenu) -> GameTitle:
	_player = player
	_menu = menu
	return self


func _ready() -> void:
	shown = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 15
	# O agente não anda pelo clube enquanto as setas escolhem aqui.
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_draw_art()
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.theme = MenuStyle.theme()
	add_child(_box)
	_line("GAS", 181, MenuStyle.INK, Rect2(LEFT - 6.0, 34.0, WIDE + 20.0, 190.0))
	_line("GRUPAMENTO ANTI-SUPERS", 25, MenuStyle.RED, Rect2(LEFT, 214.0, WIDE + 20.0, 34.0))
	_rows.position = Vector2(LEFT - 14.0, 276.0)
	_rows.custom_minimum_size.x = WIDE + 14.0
	_box.add_child(_rows)
	_row("Jogar", choose).grab_focus.call_deferred()
	_row("Jogar online", _menu.open_at.bind(_menu.online_page))
	_row("Opções", _menu.open_at.bind(_menu.options_page))
	_row("Créditos", _menu.open_at.bind(_menu.credits_page))
	_row("Sair do jogo", get_tree().quit)
	_menu.visibility_changed.connect(_on_menu)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.process_mode = Node.PROCESS_MODE_INHERIT


## Jogar: primeiro, quem vai. Voltar de lá sem escolher cai aqui de novo.
func choose() -> void:
	if _leaving or not _box.visible:
		return
	_box.visible = false
	var screen: SelectScreen = SelectScreen.open(get_parent(), _player)
	screen.parting.connect(_on_chosen)


## Some e mostra o clube.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_rows.visible = false
	_art.pivot_offset = _art.size * Vector2(0.72, 0.6)
	var tween: Tween = create_tween()
	tween.tween_property(_art, "scale", Vector2.ONE * PUSH, FADE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_art, "modulate:a", 0.0, FADE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_box, "modulate:a", 0.0, FADE * 0.5)
	tween.tween_callback(queue_free)


## Com uma página do menu aberta, só a gravura fica. Quem entrou numa sala vai direto ao clube.
func _on_menu() -> void:
	_box.visible = not _menu.visible
	if _menu.visible or _leaving:
		return
	if Online.on():
		leave()
	else:
		(_rows.get_child(0) as Control).grab_focus()


## A gravura da seleção é esta mesma, mais escura: decidido, é ela que se apaga sobre o clube.
func _on_chosen(chosen: bool) -> void:
	_box.visible = not chosen
	_art.visible = not chosen
	if chosen:
		leave()
	else:
		(_rows.get_child(0) as Control).grab_focus()


func _draw_art() -> void:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = PRINT
	paint.set_shader_parameter("noise", FxNoise.cloud())
	paint.set_shader_parameter("shake", GameSettings.value("shake"))
	_art.texture = ART
	_art.material = paint
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_art)


func _line(text: String, font_size: int, color: Color, box: Rect2) -> void:
	var label: Label = MenuStyle.painted(text, font_size, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = box.position
	label.size = box.size
	_box.add_child(label)


func _row(text: String, action: Callable) -> MenuRow:
	var row: MenuRow = MenuRow.new()
	row.text = text
	row.pressed.connect(
		func() -> void:
			Sfx.once(self, &"ui_ok", -8.0)
			action.call()
	)
	row.focus_entered.connect(Sfx.once.bind(self, &"ui_move", -12.0))
	_rows.add_child(row)
	return row
