class_name StoreApp
extends VBoxContainer
## App "PedroStore": loja de apps do PedroOS.
##
## Lê um catálogo (index.json) — por padrão o que vem junto com o PedroOS em
## res://loja/, ou um endereço na internet (ex.: o GitHub do Pedro). Mostra os
## apps, o que cada um pede (permissões) e instala/atualiza/remove.
## Também abre arquivos .pedroapp tocados no app Arquivos (instalação manual).
##
## Formato do index.json:
## {"loja": "nome", "apps": [{"id","nome","versao","autor","descricao","permissoes",
##   "pacote": "tinta-1.0.pedroapp" (relativo ao catálogo ou URL), "sha256": "..."}]}

## Loja oficial: o repositório público PedroStore no GitHub.
const DEFAULT_CATALOG := "https://raw.githubusercontent.com/PedroHenriqueGuida/PedroStore/main/index.json"
## Reserva sem internet: a lista que vem junto com o PedroOS.
const LOCAL_CATALOG := "res://loja/index.json"
const DOWNLOAD_DIR := "user://downloads"

var desktop
var world
var catalog_url := DEFAULT_CATALOG
var catalog: Array = []        ## apps do catálogo
var list: ItemList
var _ids: Array = []
var _source: Label
var _details: RichTextLabel
var _action: Button
var _remove: Button
var _status: Label
var _local_pkg := ""           ## .pedroapp aberto pelo Arquivos (instalação manual)
var _http: HTTPRequest
var _download_to := ""
var _pending_install := {}     ## item sendo baixado
var _catalog_base := ""        ## pasta/endereço de onde os pacotes relativos são baixados
var offline := false           ## usando a lista local por falta de conexão


static func app_info() -> Dictionary:
	return {"id": "loja", "title": "PedroStore", "icon_label": "PedroStore",
		"size": Vector2(500, 400), "interaction": PedroWorld.Interaction.WORLD,
		"opens": ["pedroapp"]}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c + Vector2(-20, -10), Vector2(40, 32)), Color(0.35, 0.8, 1.0))
	ci.draw_arc(c + Vector2(0, -10), 10, PI, TAU, 16, Color(0.35, 0.8, 1.0), 3.0)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(7, 6), c + Vector2(-6, 12)]), Color.WHITE)


func pedro_init(p_world, _window, p_desktop) -> void:
	world = p_world
	desktop = p_desktop


func _ready() -> void:
	catalog_url = PedroSettings.get_value("loja", "catalogo", DEFAULT_CATALOG)
	add_theme_constant_override("separation", 5)

	var top := HBoxContainer.new()
	add_child(top)
	_source = Label.new()
	_source.clip_text = true
	_source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_source)
	var refresh_btn := Button.new()
	refresh_btn.text = "Atualizar lista"
	refresh_btn.focus_mode = Control.FOCUS_NONE
	refresh_btn.pressed.connect(load_catalog)
	top.add_child(refresh_btn)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	list = StoreList.new()
	list.app = self
	list.custom_minimum_size = Vector2(170, 0)
	list.focus_mode = Control.FOCUS_NONE
	list.item_selected.connect(func(_i): _local_pkg = ""; _show_selected())
	split.add_child(list)
	_details = RichTextLabel.new()
	_details.bbcode_enabled = true
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(_details)

	var bar := HBoxContainer.new()
	add_child(bar)
	_action = Button.new()
	_action.focus_mode = Control.FOCUS_NONE
	_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action.pressed.connect(_on_action)
	bar.add_child(_action)
	_remove = Button.new()
	_remove.text = "Remover"
	_remove.focus_mode = Control.FOCUS_NONE
	_remove.pressed.connect(_on_remove)
	bar.add_child(_remove)
	_status = Label.new()
	_status.clip_text = true
	add_child(_status)

	_http = HTTPRequest.new()
	# o pacote chega em memória e é gravado aqui (download_file e o gzip do Godot
	# não são confiáveis na versão Web: o navegador já descompacta)
	_http.accept_gzip = false
	_http.request_completed.connect(_on_http_done)
	add_child(_http)
	load_catalog()


# ================================================================ catálogo

func load_catalog() -> void:
	_source.text = "Loja: " + catalog_url.get_file() if catalog_url.begins_with("res://") else "Loja: " + catalog_url
	offline = false
	if catalog_url.begins_with("http"):
		_pending_install = {}
		_status.text = "Baixando a lista de apps..."
		_http.cancel_request()
		_http.download_file = ""
		_catalog_base = catalog_url.get_base_dir()
		if _http.request(catalog_url) != OK:
			_use_local_catalog()
		return
	_catalog_base = catalog_url.get_base_dir()
	_set_catalog(FileAccess.get_file_as_string(catalog_url))


## Sem internet: mostra a lista que vem com o PedroOS (os pacotes também vêm junto).
func _use_local_catalog() -> void:
	offline = true
	_catalog_base = LOCAL_CATALOG.get_base_dir()
	_set_catalog(FileAccess.get_file_as_string(LOCAL_CATALOG))
	_status.text = "Sem conexão com a loja online: mostrando os apps que vêm com o PedroOS."
	_source.text = "Loja: PedroStore (offline)"


func _set_catalog(text: String) -> void:
	var data = JSON.parse_string(text)
	catalog = []
	if typeof(data) == TYPE_DICTIONARY and data.get("apps") is Array:
		for e in data.apps:
			if typeof(e) == TYPE_DICTIONARY and e.has("id") and e.has("pacote"):
				catalog.append(e)
		if data.has("loja"):
			_source.text = "Loja: " + str(data.loja) + (" (offline)" if offline else " (online)" if catalog_url.begins_with("http") else "")
		_status.text = "%d apps na loja" % catalog.size()
	else:
		_status.text = "Não consegui ler a lista de apps."
	refresh()


func refresh() -> void:
	var sel := _selected_id()
	list.clear()
	_ids.clear()
	# agrupa por categoria ("Apps" primeiro, depois as outras, como "Jogos")
	var groups := {}
	for e in catalog:
		var cat := str(e.get("categoria", "Apps"))
		if not groups.has(cat):
			groups[cat] = []
		groups[cat].append(e)
	var cats := groups.keys()
	cats.sort_custom(func(a, b): return a == "Apps" or (b != "Apps" and a < b))
	for cat in cats:
		if cats.size() > 1:
			var h := list.add_item("— %s —" % cat)
			list.set_item_selectable(h, false)
			list.set_item_custom_fg_color(h, Color(0.6, 0.7, 0.9))
			_ids.append("")
		for e in groups[cat]:
			var mark := ""
			var have := PedroPackages.installed_version(e.id)
			if have == str(e.versao):
				mark = "  [instalado]"
			elif have != "":
				mark = "  [atualizar]"
			list.add_item(str(e.nome) + mark)
			_ids.append(e.id)
			if e.id == sel:
				list.select(list.item_count - 1)
	if list.get_selected_items().is_empty() and list.item_count > 0 and _local_pkg == "":
		var first := _ids.find_custom(func(x): return x != "")
		if first >= 0:
			list.select(first)
	_show_selected()


## Seleciona um app da lista pelo id (as categorias mudam as posições).
func select_app(id: String) -> bool:
	var i := _ids.find(id)
	if i < 0:
		return false
	list.select(i)
	_local_pkg = ""
	_show_selected()
	return true


func _selected_id() -> String:
	var s := list.get_selected_items()
	return str(_ids[s[0]]) if not s.is_empty() and s[0] < _ids.size() else ""


func _entry(id: String) -> Dictionary:
	for e in catalog:
		if e.id == id:
			return e
	return {}


static func describe(m: Dictionary) -> String:
	var perms := []
	for p in m.get("permissoes", []):
		perms.append("  • " + PedroPackages.KNOWN_PERMISSIONS.get(p, str(p)))
	if perms.is_empty():
		perms.append("  • nenhuma (fica fora do World)")
	return "[b]%s[/b]  versão %s\npor %s\n\n%s\n\n[b]Este app pede:[/b]\n%s" % [
		m.get("nome", "?"), m.get("versao", "?"), m.get("autor", "?"),
		m.get("descricao", ""), "\n".join(perms)]


func _show_selected() -> void:
	if _local_pkg != "":
		return
	var e := _entry(_selected_id())
	if e.is_empty():
		_details.text = "Escolha um app na lista."
		_action.disabled = true
		_remove.visible = false
		return
	_details.text = describe(e)
	var have := PedroPackages.installed_version(e.id)
	_action.disabled = have == str(e.versao)
	_action.text = "Instalado" if have == str(e.versao) else ("Atualizar" if have != "" else "Instalar")
	_remove.visible = have != ""


# ================================================================ instalar

func _on_action() -> void:
	if _local_pkg != "":
		_finish_install(_local_pkg, "")
		return
	var e := _entry(_selected_id())
	if e.is_empty():
		return
	var url := _resolve(str(e.pacote))
	if url.begins_with("http"):
		DirAccess.make_dir_recursive_absolute(DOWNLOAD_DIR)
		_pending_install = e
		_http.cancel_request()
		_http.download_file = ""
		_download_to = DOWNLOAD_DIR.path_join(url.get_file())
		_status.text = "Baixando %s..." % e.nome
		_http.request(url)
	else:
		_finish_install(url, str(e.get("sha256", "")))


## Endereço do pacote: absoluto, ou relativo à pasta do catálogo.
func _resolve(pkg: String) -> String:
	if pkg.contains("://"):
		return pkg
	return _catalog_base.path_join(pkg)


func _on_http_done(result: int, code: int, _headers, body: PackedByteArray) -> void:
	if _pending_install.is_empty():
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_set_catalog(body.get_string_from_utf8())
		else:
			_use_local_catalog()
		return
	var e := _pending_install
	_pending_install = {}
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var f := FileAccess.open(_download_to, FileAccess.WRITE)
		if f == null:
			_status.text = "Não consegui gravar o pacote baixado."
			PedroAudio.play_event("erro")
			return
		f.store_buffer(body)
		f.close()
		print("PedroStore: baixado %s (%d bytes)" % [_download_to.get_file(), body.size()])
		_finish_install(_download_to, str(e.get("sha256", "")))
	else:
		_status.text = "Falha ao baixar (erro %d/%d)." % [result, code]
		PedroAudio.play_event("erro")


func _finish_install(pkg_path: String, sha: String) -> void:
	var r := PedroPackages.install(pkg_path, sha)
	if not r.ok:
		_status.text = "Não instalou: " + r.erro
		PedroAudio.play_event("erro")
		return
	PedroAudio.play_event("instalar")
	if r.reiniciar:
		_status.text = "Atualizado! A nova versão vale quando o PedroOS reiniciar."
	else:
		_status.text = "Instalado! O ícone já está no desktop."
	_local_pkg = ""
	if desktop:
		desktop.refresh_apps()
	refresh()


func _on_remove() -> void:
	var id := _selected_id()
	if id == "" or not PedroPackages.uninstall(id):
		return
	_status.text = "Removido. Os arquivos somem quando o PedroOS reiniciar."
	PedroAudio.play_event("fechar_janela")
	if desktop:
		desktop.refresh_apps()
	refresh()


# ================================================================ instalação manual

## .pedroapp tocado no app Arquivos: mostra o que o app pede e o botão Instalar.
func open_file(path: String) -> void:
	var real := PedroFS.real(path)
	var m := PedroPackages.read_manifest(real)
	var why := PedroPackages.validate(m)
	list.deselect_all()
	_local_pkg = real
	if why != "":
		_details.text = "[b]Pacote: %s[/b]\n\nNão dá para instalar: %s" % [path.get_file(), why]
		_action.disabled = true
		_action.text = "Instalar"
		_remove.visible = false
		_local_pkg = ""
		PedroAudio.play_event("erro")
		return
	_details.text = "[b]Instalar do arquivo[/b] %s\n[color=#ffcc66]Atenção: só instale apps de quem você confia.[/color]\n\n%s" % [path.get_file(), describe(m)]
	_action.disabled = false
	_action.text = "Instalar"
	_remove.visible = false


## Lista que reage ao World: o nome do app atingido cai em letras azuis.
class StoreList extends ItemList:
	var app: StoreApp

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		force_update_list_size()
		var i := get_item_at_position(get_global_transform().affine_inverse() * global_pt, true)
		if i >= 0 and app.world:
			app.world.spawn_glyphs(global_pt, get_item_text(i).get_slice("  [", 0), Color(0.4, 0.85, 1.0), 18, PedroAudio.app_bus("loja"))
