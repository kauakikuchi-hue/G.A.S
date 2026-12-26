class_name Paper
extends RefCounted
## Uma ficha da mesa: o que ela propõe e o carimbo que leva se for escolhida.

var title: String = ""
## O que muda, em uma ou duas linhas.
var effect: String = ""
## O valor exato, quando há: "$ 60", "+1 ponto".
var gain: String = ""
## Linha pequena no alto da folha: o número do formulário, o nome do morto.
var head: String = ""
## Ilustração de `ui/paper/cards`, ou `art` no lugar dela.
var image: StringName = &""
var art: Texture2D
var stamp: String = "APROVADO"
var ink: Color = MenuStyle.LILAC
## Por que esta folha não pode ser escolhida; vazio = pode.
var refusal: String = ""


static func make(
	new_title: String, new_effect: String, new_gain: String = "", new_image: StringName = &""
) -> Paper:
	var paper: Paper = Paper.new()
	paper.title = new_title
	paper.effect = new_effect
	paper.gain = new_gain
	paper.image = new_image
	return paper


func stamped(text: String, color: Color = MenuStyle.LILAC) -> Paper:
	stamp = text
	ink = color
	return self


func headed(text: String) -> Paper:
	head = text
	return self


## Fica guardada na ficha: solta, a figura sairia da memória antes de aparecer.
func picture() -> Texture2D:
	var path: String = "res://ui/paper/cards/%s.jpg" % image
	if art == null and image and ResourceLoader.exists(path):
		art = load(path)
	return art
