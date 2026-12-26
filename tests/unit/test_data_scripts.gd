extends GutTest
## Arquivo de dados não conhece agente, mutante nem equipe: quem o carrega é carregado por
## eles, e a volta quebra a compilação conforme a ordem em que o jogo abre os scripts.

const FOLDERS: Array[String] = ["agents", "enemies", "systems", "heroes", "levels", "ui"]
const ACTORS: Array[String] = ["AgentCube", "EnemyCube", "Squad", "BunkerDirector"]


func test_dados_numericos_nao_citam_quem_os_usa() -> void:
	var seen: int = 0
	for folder: String in FOLDERS:
		for path: String in _scripts("res://" + folder):
			if not path.ends_with("_data.gd") or path.ends_with("shop_data.gd"):
				continue
			seen += 1
			var text: String = FileAccess.get_file_as_string(path)
			for actor: String in ACTORS:
				var word: RegEx = RegEx.create_from_string("\\b%s\\b" % actor)
				assert_null(word.search(text), "%s cita %s" % [path, actor])
	assert_gt(seen, 8)


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(inner)))
	return found
