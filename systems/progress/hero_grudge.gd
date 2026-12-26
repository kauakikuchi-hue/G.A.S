class_name HeroGrudge
extends RefCounted
## O herói ofendido: quem perdeu a glória não atende na missão seguinte.

## Nome do herói que não atende na próxima missão; vazio = todos atendem.
static var offended: String = ""

## A ofensa é desta missão: ainda falta a próxima inteira.
static var _is_fresh: bool = false


static func clear() -> void:
	offended = ""
	_is_fresh = false


static func offend(hero: HeroData) -> void:
	offended = hero.display_name
	_is_fresh = true


## Fim de missão: a mágoa dura a missão seguinte à ofensa, e só ela.
static func end_mission() -> void:
	if _is_fresh:
		_is_fresh = false
	else:
		offended = ""


static func pack() -> Dictionary:
	return {"offended": offended, "fresh": _is_fresh}


static func read(raw: Variant) -> void:
	clear()
	if raw is Dictionary:
		var data: Dictionary = raw
		offended = str(data.get("offended", ""))
		_is_fresh = data.get("fresh") is bool and data["fresh"]
