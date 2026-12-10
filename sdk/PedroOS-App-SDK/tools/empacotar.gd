@tool
extends EditorScript
## Empacotar pelo editor: abra este arquivo no editor de scripts, troque APP_ID
## e use Arquivo > Executar (Ctrl+Shift+X). O pacote vai para res://dist/.

const APP_ID := "tinta"

func _run() -> void:
	var r: Dictionary = load("res://tools/empacotador.gd").build(APP_ID)
	if r.ok:
		print("Pacote pronto: ", r.arquivo)
		print("sha256 (para o index.json da loja): ", r.sha256)
	else:
		push_error("Não empacotou: " + r.erro)
