extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await GardenScene.export(root, ProjectSettings.globalize_path("res://gerado/"))
	quit()
