extends SceneTree
## Empacotar pela linha de comando:
##   godot --headless --path . -s res://tools/empacotar_cli.gd -- tinta

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var app_id: String = args[0] if not args.is_empty() else "tinta"
	var r: Dictionary = load("res://tools/empacotador.gd").build(app_id)
	if r.ok:
		print("Pacote pronto: ", r.arquivo)
		print("sha256: ", r.sha256)
	else:
		printerr("Não empacotou: ", r.erro)
	quit(0 if r.ok else 1)
