class_name PedroSettings
extends RefCounted
## Configurações persistentes do PedroOS (user://pedroos.cfg).

const PATH := "user://pedroos.cfg"
const SCALES: Array[float] = [1.0, 1.12, 1.25, 1.5, 2.0]
## Zoom padrão de cada tipo de aparelho (o tablet fica no meio).
const DEVICE_SCALES := {"celular": 1.25, "tablet": 1.12, "computador": 1.0}


## O arquivo fica na memória: antes cada consulta lia e interpretava o
## arquivo do disco (no navegador, do IndexedDB). Só relê se o arquivo mudou
## por fora (data de modificação diferente).
static var _cfg: ConfigFile
static var _mtime := -1


static func _data() -> ConfigFile:
	var mt := FileAccess.get_modified_time(PATH) if FileAccess.file_exists(PATH) else 0
	if _cfg == null or mt != _mtime:
		_cfg = ConfigFile.new()
		_cfg.load(PATH)
		_mtime = mt
	return _cfg


static func get_value(section: String, key: String, default):
	var v = _data().get_value(section, key, default)
	# listas e dicionários saem como cópia: quem mexer não altera o guardado
	if v is Array or v is Dictionary:
		return v.duplicate(true)
	return v


static func set_value(section: String, key: String, value) -> void:
	var cfg := _data()
	cfg.set_value(section, key, value.duplicate(true) if value is Array or value is Dictionary else value)
	cfg.save(PATH)
	_mtime = FileAccess.get_modified_time(PATH)


static func default_scale() -> float:
	return DEVICE_SCALES[device_kind()]


## "celular", "tablet" ou "computador".
## Sem tela de toque é computador. No aplicativo decide pelo tamanho físico
## da tela (menos de 7 polegadas = celular); no navegador, pelo que o próprio
## navegador diz do aparelho (o tamanho em pixels lá não é confiável).
static func device_kind() -> String:
	if not DisplayServer.is_touchscreen_available():
		return "computador"
	if OS.has_feature("web"):
		var ua := str(JavaScriptBridge.eval("navigator.userAgent", true))
		if ua.contains("iPad") or ua.contains("Tablet") or ua.contains("Macintosh") \
				or (ua.contains("Android") and not ua.contains("Mobile")):
			return "tablet"   # iPad novo se apresenta como Mac, mas tem toque
		return "celular"
	var px := Vector2(DisplayServer.screen_get_size())
	var dpi := maxf(float(DisplayServer.screen_get_dpi()), 1.0)
	return "celular" if px.length() / dpi < 7.0 else "tablet"
