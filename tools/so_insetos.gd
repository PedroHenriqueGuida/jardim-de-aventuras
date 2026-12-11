extends SceneTree
## Só refaz as folhas prontas dos insetos do jogador (res://gerado/inseto_*.png).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await InsectArt.export_sheets(root, ProjectSettings.globalize_path("res://gerado/"))
	print("insetos: ok")
	quit()
