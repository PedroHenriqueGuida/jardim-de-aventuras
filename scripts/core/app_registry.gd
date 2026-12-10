class_name AppRegistry
extends RefCounted
## Lista de apps instalados no PedroOS.
##
## Para adicionar um app novo, crie o script dele e coloque-o em APPS.
## Contrato de um app (o script estende algum Control):
##   static func app_info() -> Dictionary   # id, title, icon_label, size, interaction
##   static func draw_icon(ci: CanvasItem, centro: Vector2)
##   func pedro_init(world, window, desktop)   # opcional
##   func on_window_focused()                  # opcional
##   func open_file(caminho)                   # se app_info tiver "opens": [extensões]
##   app_info "audio_spectrum": true           # canal de som com analisador de espectro

const APPS: Array[Script] = [
	preload("res://scripts/apps/ship_game.gd"),
	preload("res://scripts/apps/text_editor_app.gd"),
	preload("res://scripts/apps/calculator_app.gd"),
	preload("res://scripts/apps/files_app.gd"),
	preload("res://scripts/apps/volume_app.gd"),
	preload("res://scripts/apps/music_app.gd"),
	preload("res://scripts/apps/network_app.gd"),
	preload("res://scripts/apps/store_app.gd"),
	preload("res://scripts/apps/settings_app.gd"),
]


static var _installed: Array[Script] = []   ## apps instalados por pacote (.pedroapp)
static var _manifests := {}                  ## id -> manifesto do pacote
static var _parked := {}                     ## id -> script removido nesta sessão (pode voltar)


static func all() -> Array[Script]:
	var out: Array[Script] = APPS.duplicate()
	out.append_array(_installed)
	return out


static func is_builtin(app_id: String) -> bool:
	for s in APPS:
		if s.app_info().id == app_id:
			return true
	return false


## Manifesto do pacote ({} para apps do sistema).
static func manifest(app_id: String) -> Dictionary:
	return _manifests.get(app_id, {})


static func register(s: Script, m: Dictionary) -> void:
	unregister(m.id)
	_parked.erase(m.id)
	_installed.append(s)
	_manifests[m.id] = m


static func unregister(app_id: String) -> void:
	for s in _installed.duplicate():
		if s.app_info().id == app_id:
			_installed.erase(s)
			_parked[app_id] = s


## Reinstalar a mesma versão na mesma sessão: o script já está carregado.
static func restore(app_id: String) -> void:
	if _parked.has(app_id):
		_installed.append(_parked[app_id])
		_parked.erase(app_id)


## App que abre arquivos com esta extensão (campo "opens" do app_info).
static func app_for_extension(ext: String) -> Script:
	ext = ext.to_lower()
	# apps instalados da loja têm preferência (ex.: .csv abre na Planilha, não no Editor)
	var fallback: Script = null
	for s in all():
		if ext in s.app_info().get("opens", []):
			if not is_builtin(s.app_info().id):
				return s
			if fallback == null:
				fallback = s
	return fallback


static func find(app_id: String) -> Script:
	for s in all():
		if s.app_info().id == app_id:
			return s
	return null
