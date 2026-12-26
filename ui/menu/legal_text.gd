class_name LegalText
extends RefCounted
## Créditos e licenças. O texto do Godot e das bibliotecas dele sai do próprio motor, para nunca
## ficar velho.

const CREDITS: String = """GAS - Grupamento Anti-Supers

Motor: Godot Engine
Móveis, objetos, civis, efeitos e parte dos sons: Kenney (kenney.nl), domínio público (CC0)
Letras: GAS Grotesk, versão modificada da Inter, © 2016 The Inter Project Authors,
SIL Open Font License 1.1 (texto no fim)
Foto da Terra: NASA, Blue Marble, domínio público
Corpos dos agentes, mutantes, vilões e heróis: feitos com ajuda de IA (Tripo e Codex) e
acabados no Blender
Música: sintetizada no projeto"""


static func full() -> String:
	var parts: PackedStringArray = [CREDITS, "GODOT ENGINE", Engine.get_license_text()]
	parts.append("BIBLIOTECAS DENTRO DO GODOT")
	for component: Dictionary in Engine.get_copyright_info():
		parts.append(_component(component))
	parts.append("TEXTO DAS LICENÇAS")
	var licenses: Dictionary = Engine.get_license_info()
	for title: String in licenses:
		parts.append("%s\n\n%s" % [title, licenses[title]])
	return "\n\n".join(parts)


static func _component(component: Dictionary) -> String:
	var lines: PackedStringArray = [component["name"]]
	for part: Dictionary in component["parts"]:
		for owner: String in part["copyright"]:
			lines.append("  © " + owner)
		lines.append("  Licença: " + str(part["license"]))
	return "\n".join(lines)
