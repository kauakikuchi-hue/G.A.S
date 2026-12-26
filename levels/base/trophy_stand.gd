class_name TrophyStand
extends Node3D
## Um lugar no Hall da Fama: a peça em cima do pedestal e o que a placa diz. Por ganhar, a peça é
## uma silhueta e a placa mostra quanto falta; ganha, vira metal e a placa traz o nome.

const LOCKED: ShaderMaterial = preload("res://levels/surface/bunker/silhueta.tres")
const WON: ShaderMaterial = preload("res://levels/surface/bunker/bronze.tres")
const SPIN: float = 1.5
## Quanto a placa leva para crescer ou sumir, em segundos.
const PLATE_TIME: float = 0.16
const FOLDED: Vector3 = Vector3(0.01, 0.01, 0.01)

@export var trophy: TrophyData
@export var spot: InteractSpot

var _piece: StillFigure = StillFigure.new()
var _spin: Tween
var _fold: Tween
var _open: bool = false

@onready var _top: Marker3D = $Top
@onready var _plate: Node3D = $Plate
@onready var _words: Label3D = $Plate/Words


func _ready() -> void:
	_piece.body = trophy.body
	_piece.pose = trophy.pose
	_piece.pose_at = trophy.pose_at
	_piece.height = trophy.height
	_piece.rotation.y = deg_to_rad(trophy.turn)
	_top.add_child(_piece)
	_plate.visible = false
	refresh()
	if spot:
		spot.used.connect(_touch.unbind(1))


func is_won() -> bool:
	return TrophyBook.is_won(trophy)


## Relê o livro de troféus.
func refresh() -> void:
	var won: bool = is_won()
	_paint(won)
	_words.text = two_lines(trophy.title) if won else TrophyBook.progress_text(trophy)
	_words.font_size = _size_for(_words.text)
	_words.modulate = trophy.metal.lightened(0.5) if won else Color(0.72, 0.7, 0.68)
	if spot:
		spot.title = trophy.title if won else trophy.deed.to_upper()
		spot.note = trophy.deed if won else TrophyBook.progress_text(trophy)


## A placa fica de frente para a câmera, então só existe para quem está no Hall: vista da sala
## vizinha, ela pareceria um cartão solto no meio da tela.
func show_plate(shown: bool) -> void:
	if shown == _open:
		return
	_open = shown
	if _fold:
		_fold.kill()
	_plate.visible = true
	_plate.scale = FOLDED if shown else Vector3.ONE
	# Corre mesmo com o Hall apagado, para não sobrar placa pela metade.
	_fold = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fold.tween_property(_plate, "scale", Vector3.ONE if shown else FOLDED, PLATE_TIME)
	if not shown:
		_fold.tween_callback(_plate.hide)


## Nome comprido quebra no espaço mais perto do meio.
static func two_lines(words: String) -> String:
	if words.length() < 9 or not " " in words:
		return words
	var best: int = -1
	for i: int in words.length():
		if (
			words[i] == " "
			and (best < 0 or absi(i * 2 - words.length()) < absi(best * 2 - words.length()))
		):
			best = i
	return words.left(best) + "\n" + words.substr(best + 1)


## A letra maior que ainda cabe na placa.
static func _size_for(words: String) -> int:
	var lines: PackedStringArray = words.split("\n")
	var longest: int = 1
	for line: String in lines:
		longest = maxi(longest, line.length())
	return clampi(floori(1180.0 / longest), 96, 240 if lines.size() == 1 else 140)


## Tocar na peça: a ganha dá uma volta no pedestal; a outra só treme.
func _touch() -> void:
	if _spin and _spin.is_running():
		return
	var home: float = deg_to_rad(trophy.turn)
	_spin = create_tween()
	if is_won():
		Sfx.once(self, &"coin", -12.0)
		_piece.rotation.y = home
		_spin.tween_property(_piece, "rotation:y", home + TAU, SPIN).set_trans(Tween.TRANS_CUBIC)
		_spin.tween_property(_piece, "rotation:y", home, 0.0)
		return
	Sfx.once(self, &"block", -18.0)
	for side: float in [1.0, -1.0, 0.6, 0.0]:
		_spin.tween_property(_piece, "rotation:z", 0.035 * side, 0.05)


func _paint(won: bool) -> void:
	if not won:
		_piece.paint(LOCKED)
		return
	var mat: ShaderMaterial = WON.duplicate() as ShaderMaterial
	mat.set_shader_parameter(&"metal", trophy.metal)
	_piece.paint(mat)
