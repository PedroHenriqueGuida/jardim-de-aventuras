extends SceneTree
## Processo B: aceita a ligação e conta os tiros que chegam pela esquerda.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.net.my_name = "PedroOS-B"
	d.net.my_id = "processoB"
	for icon in d.get_icons(): icon.interaction = PedroWorld.Interaction.NONE   # tiros passam livres pela tela
	var seen := 0
	var accepted := false
	for i in 80:
		await create_timer(0.1).timeout
		if not d.net.pending.is_empty() and not accepted:
			d.net.accept_link(d.net.pending.keys()[0]); accepted = true
		seen = maxi(seen, d.world.projectile_count())
	print("B aceitou: ", accepted, "  B viu tiros na tela (máx. simultâneos): ", seen)
	quit()
