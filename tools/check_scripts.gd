extends SceneTree
## Compila cada script .gd do projeto (fora de addons/ e tools/) e sai com código 1 se algum falhar.
## Uso: godot --headless --path . -s res://tools/check_scripts.gd [-- res://caminho/arquivo.gd ...]

const SKIP_DIRS: Array[String] = ["res://addons", "res://tools", "res://.godot"]


func _initialize() -> void:
	var files: Array[String] = []
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		_collect("res://", files)
	else:
		for a: String in args:
			files.append(a)
	var failed: int = 0
	for path: String in files:
		if not _compiles(path):
			failed += 1
			printerr("CHECK FALHOU: ", path)
	print("check_scripts: ", files.size(), " scripts, ", failed, " com erro")
	quit(1 if failed > 0 else 0)


func _compiles(path: String) -> bool:
	if not FileAccess.file_exists(path):
		printerr("CHECK FALHOU: arquivo não existe ", path)
		return false
	var script: GDScript = (
		ResourceLoader.load(path, "GDScript", ResourceLoader.CACHE_MODE_IGNORE) as GDScript
	)
	return script != null and script.can_instantiate()


func _collect(dir_path: String, out: Array[String]) -> void:
	if dir_path.trim_suffix("/") in SKIP_DIRS:
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	if dir.file_exists(".gdignore"):
		return
	for f: String in dir.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for d: String in dir.get_directories():
		_collect(dir_path.path_join(d), out)
