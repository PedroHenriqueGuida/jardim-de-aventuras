class_name PedroEdition
extends RefCounted
## Edição do programa. A normal é o PedroOS inteiro. A "Nave para a Play"
## (preset "Nave Play", recurso de exportação `nave_play`) é só o jogo de nave:
##
## - abre direto na Nave, sem ícones, sem barra de tarefas e sem tela de abertura;
##   fechar a Nave fecha o app;
## - sem atualização própria (quem atualiza é a Google Play) e sem baixar nada
##   da PedroStore: os grupos de fases vêm dentro do app e se instalam sozinhos;
## - no "Jogar junto", só falas rápidas (nada de texto livre, nem recebido);
## - nomes de piloto passam por um filtro de palavrões.
##
## Para testar a edição Play sem exportar: `--edicao-play` na linha de comando
## (depois de `--`) ou `PedroEdition.force = true`.

const FEATURE := "nave_play"
const APP := "nave"

static var force := false


static func play() -> bool:
	return true   # Jardim de Aventuras: é sempre só o jogo (sem área de trabalho, loja nem atualizador)


## Instala (ou atualiza) os grupos de fases que vêm dentro do app. Chamar ANTES
## de PedroPackages.load_all(), para a versão nova já valer nesta abertura.
## Versão de teste publicada em .../PedroStore/teste/ (só na Web).
static func test_site() -> bool:
	if not OS.has_feature("web"):
		return false
	var href = JavaScriptBridge.eval("window.location.pathname", true)
	return str(href).contains("/teste/")


## only_installed: só atualiza grupos que já estão instalados (versão de teste).
static func install_bundled_groups(only_installed := false) -> Array:
	var erros: Array = []
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://loja/index.json"))
	if not data is Dictionary:
		return erros
	for a in data.get("apps", []):
		var id := str(a.get("id", ""))
		if not id.begins_with("missoes"):
			continue
		var path := "res://loja/" + str(a.get("pacote", ""))
		if not FileAccess.file_exists(path):
			continue   # este app não trouxe esse grupo
		if PedroPackages.installed_version(id) == str(a.get("versao", "")):
			continue
		if only_installed and PedroPackages.installed_version(id) == "":
			continue
		var r := PedroPackages.install(path, str(a.get("sha256", "")))
		if not r.ok:
			erros.append("%s: %s" % [id, r.erro])
	return erros


# ---------------------------------------------------------------- nomes

## Palavrões (pt e en), comparados sem acento e com 0→o, 1→i, 3→e, 4→a,
## 5→s, @→a, $→s. _STEMS valem dentro de qualquer palavra ("caralhoo");
## _WORDS só a palavra inteira (para não pegar "Rolando" ou "Fagundes").
const _STEMS := ["porra", "caralh", "buceta", "boceta", "merda", "foder", "fodid", "arrombad",
	"vagabund", "fuck", "shit", "bitch", "cunt", "pussy", "nigg", "whore", "hitler"]
const _WORDS := ["puta", "puto", "putas", "viado", "rola", "cu", "cuzao", "pau", "piroca", "cacete",
	"otario", "foda", "dick", "fag", "slut", "nazi", "ass", "sex", "sexo"]


static func _plain(n: String) -> String:
	var t := n.to_lower()
	var from := ["á", "à", "â", "ã", "é", "ê", "í", "ó", "ô", "õ", "ú", "ü", "ç", "0", "1", "3", "4", "5", "@", "$"]
	var to := ["a", "a", "a", "a", "e", "e", "i", "o", "o", "o", "u", "u", "c", "o", "i", "e", "a", "s", "a", "s"]
	for i in from.size():
		t = t.replace(from[i], to[i])
	var out := ""
	for ch in t:
		out += ch if (ch >= "a" and ch <= "z") else " "
	return out


static func is_bad_name(n: String) -> bool:
	var p := _plain(n)
	var joined := p.replace(" ", "")
	for b in _STEMS:
		if b in joined:
			return true
	for w in p.split(" ", false):
		if w in _WORDS:
			return true
	return false


## Na edição Play, nome ofensivo vira "Piloto".
static func safe_name(n: String) -> String:
	return "Piloto" if play() and is_bad_name(n) else n


# ---------------------------------------------------------------- sair

## Pergunta antes de fechar o app (toque sem querer no "Sair" ou no voltar).
## Chamar de novo com a pergunta aberta não abre outra.
static func ask_quit(parent: Node) -> void:
	for c in parent.get_children():
		if c is ConfirmationDialog and c.name == "SairDaNave":
			c.grab_focus()
			return
	var dlg := ConfirmationDialog.new()
	dlg.name = "SairDaNave"
	dlg.title = "Sair"
	dlg.dialog_text = "Sair do Jardim de Aventuras?"
	dlg.ok_button_text = "Sair"
	dlg.cancel_button_text = "Continuar jogando"
	dlg.exclusive = true
	parent.add_child(dlg)
	dlg.confirmed.connect(func():
		parent.get_tree().root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)   # salva tudo
		parent.get_tree().quit())
	dlg.canceled.connect(dlg.queue_free)
	dlg.popup_centered()


## Área da tela sem o entalhe da câmera e os cantos arredondados (celular),
## em coordenadas da janela do jogo. Fora do celular é a tela toda.
static func safe_rect(full: Rect2) -> Rect2:
	if not OS.has_feature("mobile"):
		return full
	var safe := DisplayServer.get_display_safe_area()
	var win := Vector2(DisplayServer.window_get_size())
	if safe.size.x <= 0 or win.x <= 0.0:
		return full
	var k := full.size / win
	var r := Rect2(Vector2(safe.position) * k, Vector2(safe.size) * k).intersection(full)
	return r if r.size.x > 100.0 and r.size.y > 100.0 else full
