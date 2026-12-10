class_name PedroWeb
extends RefCounted
## Coisas que só existem quando o PedroOS roda no navegador (versão Web / iPhone).
## - Escolher arquivos do aparelho: o navegador não deixa o Godot ver as pastas,
##   então abre o seletor do próprio navegador (<input type="file">) e entrega os
##   bytes de cada arquivo.
## - Recarregar a página (ligar de novo depois de desligar).

static var _inst: PedroWeb
var _cb_file: JavaScriptObject
var _cb_done: JavaScriptObject
var _on_file: Callable
var _on_done: Callable

const PICK_JS := """(function(){
var i=document.createElement('input');i.type='file';i.accept=%s;i.multiple=%s;
i.style.display='none';document.body.appendChild(i);
i.onchange=async function(){var fs=Array.from(i.files||[]);
for(var k=0;k<fs.length;k++){var b=await fs[k].arrayBuffer();window.pedroFileCb(fs[k].name,b);}
window.pedroDoneCb(fs.length);i.remove();};
i.click();})();"""


static func is_web() -> bool:
	return OS.has_feature("web")


## Abre o seletor de arquivos do navegador. on_file(nome, bytes) para cada arquivo,
## depois on_done(quantos). Se a pessoa cancelar, nada é chamado.
static func pick_files(accept: String, multiple: bool, on_file: Callable, on_done: Callable) -> bool:
	if not is_web():
		return false
	if _inst == null:
		_inst = PedroWeb.new()
	_inst._pick(accept, multiple, on_file, on_done)
	return true


func _pick(accept: String, multiple: bool, on_file: Callable, on_done: Callable) -> void:
	_on_file = on_file
	_on_done = on_done
	if _cb_file == null:
		_cb_file = JavaScriptBridge.create_callback(_js_file)
		_cb_done = JavaScriptBridge.create_callback(_js_done)
		var w = JavaScriptBridge.get_interface("window")
		w.pedroFileCb = _cb_file
		w.pedroDoneCb = _cb_done
	JavaScriptBridge.eval(PICK_JS % [JSON.stringify(accept), "true" if multiple else "false"])


func _js_file(args: Array) -> void:
	if args.size() < 2 or not _on_file.is_valid():
		return
	var data := JavaScriptBridge.js_buffer_to_packed_byte_array(args[1])
	_on_file.call(str(args[0]), data)


func _js_done(args: Array) -> void:
	if _on_done.is_valid():
		_on_done.call(int(args[0]) if not args.is_empty() else 0)


static func reload_page() -> void:
	if is_web():
		JavaScriptBridge.eval("location.reload()")
