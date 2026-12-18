extends SceneTree
## Final do jogo (nave caindo, inseto gigante explodindo, créditos, FIM) e o
## Álbum dos Insetos: fotos em vários momentos.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.5).timeout
	root.get_texture().get_image().save_png("/tmp/cmp/menu_album.png")
	for t in ["gosma", "rainha", "aranha", "cerebro", "tatuzinho"]:
		InsectAlbum.mark(t)
	var w = d.world
	w.show_ending(12345)
	var last := 0.0
	for at in [5.9, 6.1, 6.3, 6.5, 6.8, 7.2]:
		await create_timer(at - last).timeout
		last = at
		root.get_texture().get_image().save_png("/tmp/cmp/final_%04.1f.png" % at)
	# álbum
	w.show_album()
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png("/tmp/cmp/album.png")
	var al = null
	for n in root.find_children("*", "AlbumScreen", true, false):
		al = n
	al._open("tatuzinho")
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png("/tmp/cmp/album_cartao.png")
	print("album: ", InsectAlbum.count(), " de ", InsectAlbum.DATA.size(), " zerou=", InsectAlbum.finished())
	quit()
