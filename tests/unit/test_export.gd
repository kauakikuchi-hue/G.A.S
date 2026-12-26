extends GutTest
## O jogo exportado precisa levar os mesmos números do projeto.


## No Godot 4.8, converter para binário apaga as listas compactas dos dados: as salas ficavam
## sem mutantes e os chefes, com o tempo errado.
func test_exportar_nao_converte_os_dados() -> void:
	var name: String = "editor/export/convert_text_resources_to_binary"
	assert_false(ProjectSettings.get_setting(name, true))
