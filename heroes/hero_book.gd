class_name HeroBook
extends RefCounted
## Os heróis que o rádio alcança e quem atende.

const PATHS: Array[String] = [
	"res://data/hero_shark.tres",
	"res://data/hero_quickstep.tres",
	"res://data/hero_meteor.tres",
]


static func load_heroes() -> Array[HeroData]:
	var all: Array[HeroData] = []
	for path: String in PATHS:
		all.append(load(path) as HeroData)
	return all


## As letras vão de F a A: quanto menor, mais alto o grau.
static func is_unlocked(data: HeroData, letter: String) -> bool:
	return data.unlock_letter.is_empty() or letter <= data.unlock_letter


## Se ele atende: liberado e sem mágoa. Se for o único liberado, atende ofendido mesmo.
static func answers(data: HeroData, letter: String, heroes: Array[HeroData]) -> bool:
	if not is_unlocked(data, letter):
		return false
	if data.display_name != HeroGrudge.offended:
		return true
	return not heroes.any(
		func(other: HeroData) -> bool: return other != data and is_unlocked(other, letter)
	)


## Por que ele não atende; vazio se atende.
static func refusal(data: HeroData, letter: String, heroes: Array[HeroData]) -> String:
	if answers(data, letter, heroes):
		return ""
	return "ofendido" if is_unlocked(data, letter) else "grau %s" % data.unlock_letter
