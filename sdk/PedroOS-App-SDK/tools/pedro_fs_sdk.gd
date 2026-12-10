## Cópia do PedroFS do PedroOS para a janela de teste do SDK (os apps usam desktop.fs).

extends RefCounted
## Sistema de arquivos virtual do PedroOS.
##
## Caminhos do PedroOS começam com "/" (ex.: "/Documentos/nota.txt") e ficam
## guardados de verdade em user://pedrofs/. Nenhum app acessa o disco direto:
## todos passam por aqui (documento mestre: "System" é a ponte controlada).

const ROOT := "user://pedrofs"


## Converte caminho do PedroOS para o caminho real. Recusa "..".
static func real(path: String) -> String:
	var parts := []
	for p in path.split("/", false):
		if p == "..":
			return ""
		if p != ".":
			parts.append(p)
	return ROOT + ("/" + "/".join(parts) if not parts.is_empty() else "")


static func normalize(path: String) -> String:
	var parts := []
	for p in path.split("/", false):
		if p != "." and p != "..":
			parts.append(p)
	return "/" + "/".join(parts)


static func join(dir: String, name: String) -> String:
	return normalize(dir + "/" + name)


static func parent(path: String) -> String:
	var n := normalize(path)
	var i := n.rfind("/")
	return "/" if i <= 0 else n.substr(0, i)


static func file_name(path: String) -> String:
	return normalize(path).get_file()


## Cria as pastas padrão e migra a nota antiga (user://nota.txt).
static func ensure() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT + "/Documentos")
	DirAccess.make_dir_recursive_absolute(ROOT + "/Imagens")
	DirAccess.make_dir_recursive_absolute(ROOT + "/Música")
	if FileAccess.file_exists("user://nota.txt") and not exists("/Documentos/nota.txt"):
		write_text("/Documentos/nota.txt", FileAccess.get_file_as_string("user://nota.txt"))
		DirAccess.remove_absolute("user://nota.txt")


static func exists(path: String) -> bool:
	var r := real(path)
	return r != "" and (FileAccess.file_exists(r) or DirAccess.dir_exists_absolute(r))


static func is_dir(path: String) -> bool:
	var r := real(path)
	return r != "" and DirAccess.dir_exists_absolute(r)


## Lista uma pasta: pastas primeiro, depois arquivos, em ordem alfabética.
static func list(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(real(dir))
	if d == null:
		return out
	var dirs := Array(d.get_directories())
	var files := Array(d.get_files())
	dirs.sort_custom(func(a, b): return a.naturalnocasecmp_to(b) < 0)
	files.sort_custom(func(a, b): return a.naturalnocasecmp_to(b) < 0)
	for n in dirs:
		out.append({"name": n, "is_dir": true})
	for n in files:
		out.append({"name": n, "is_dir": false})
	return out


static func read_text(path: String) -> String:
	var r := real(path)
	return FileAccess.get_file_as_string(r) if r != "" and FileAccess.file_exists(r) else ""


static func write_text(path: String, text: String) -> bool:
	var r := real(path)
	if r == "":
		return false
	DirAccess.make_dir_recursive_absolute(r.get_base_dir())
	var f := FileAccess.open(r, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	return true


static func read_bytes(path: String) -> PackedByteArray:
	var r := real(path)
	return FileAccess.get_file_as_bytes(r) if r != "" and FileAccess.file_exists(r) else PackedByteArray()


static func write_bytes(path: String, data: PackedByteArray) -> bool:
	var r := real(path)
	if r == "":
		return false
	DirAccess.make_dir_recursive_absolute(r.get_base_dir())
	var f := FileAccess.open(r, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	return true


## Traz um arquivo de FORA do PedroOS (pasta do aparelho/PC) para dentro do
## PedroFS. É a única porta de entrada de arquivos externos. Devolve o caminho
## novo no PedroOS, ou "" se não conseguiu ler.
## Nome do arquivo a partir do caminho do aparelho. No Android o seletor do sistema
## devolve endereços "content://...": decodifica e pega o fim ("primary:Download/a.mp3" -> "a.mp3").
static func device_name(device_path: String) -> String:
	var s := device_path
	if s.begins_with("content://"):
		s = s.uri_decode()
	s = s.get_file()
	if s.contains(":"):
		s = s.get_slice(":", s.get_slice_count(":") - 1)
	return s


## Tipo pelo conteúdo (quando o nome não diz): png, jpg, gif, webp, svg, wav, ogg, mp3 ou "".
static func sniff_ext(data: PackedByteArray) -> String:
	if data.size() < 12:
		return ""
	var h := data.slice(0, 12)
	if h[0] == 0x89 and h[1] == 0x50 and h[2] == 0x4E and h[3] == 0x47:
		return "png"
	if h[0] == 0xFF and h[1] == 0xD8 and h[2] == 0xFF:
		return "jpg"
	if h.slice(0, 3).get_string_from_ascii() == "GIF":
		return "gif"
	if h.slice(0, 4).get_string_from_ascii() == "RIFF":
		var kind := h.slice(8, 12).get_string_from_ascii()
		return "webp" if kind == "WEBP" else ("wav" if kind == "WAVE" else "")
	if h.slice(0, 4).get_string_from_ascii() == "OggS":
		return "ogg"
	if h.slice(0, 3).get_string_from_ascii() == "ID3" or (h[0] == 0xFF and (h[1] & 0xE0) == 0xE0):
		return "mp3"
	if data.slice(0, mini(512, data.size())).get_string_from_utf8().contains("<svg"):
		return "svg"
	return ""


## Copia um arquivo do aparelho para o PedroOS. Com "allowed", só aceita essas
## extensões (descobertas pelo nome ou, se não tiver, pelo conteúdo). "" se falhar.
static func import_external(device_path: String, dest_dir: String, allowed: PackedStringArray = PackedStringArray()) -> String:
	return import_bytes(device_name(device_path), FileAccess.get_file_as_bytes(device_path), dest_dir, allowed)


## Grava bytes vindos de fora (arquivo do aparelho, seletor do navegador) no PedroOS.
## Mesmas regras do import_external: nome sem extensão ou fora da lista -> tipo pelo conteúdo.
static func import_bytes(fname: String, data: PackedByteArray, dest_dir: String, allowed: PackedStringArray = PackedStringArray()) -> String:
	if data.is_empty():
		return ""
	var ext := fname.get_extension().to_lower()
	var base := fname.get_basename() if ext != "" else fname
	if ext == "" or (not allowed.is_empty() and not allowed.has(ext)):
		var sniffed := sniff_ext(data)
		if sniffed != "":
			ext = sniffed
	if not allowed.is_empty() and not allowed.has(ext):
		return ""
	if base == "":
		base = "importado"
	var name := unique_name(dest_dir, base, "." + ext if ext != "" else "")
	var dest := join(dest_dir, name)
	return dest if write_bytes(dest, data) else ""


static func make_dir(path: String) -> bool:
	var r := real(path)
	return r != "" and DirAccess.make_dir_recursive_absolute(r) == OK


## Apaga arquivo ou pasta (com tudo dentro). Nunca apaga a raiz.
static func remove(path: String) -> bool:
	var r := real(path)
	if r == "" or r == ROOT:
		return false
	if DirAccess.dir_exists_absolute(r):
		for e in list(path):
			remove(join(path, e.name))
	return DirAccess.remove_absolute(r) == OK


## Motivo para recusar um nome de arquivo/pasta ("" = pode usar).
static func name_problem(name: String) -> String:
	var n := name.strip_edges()
	if n == "":
		return "o nome está vazio"
	if n == "." or n == ".." or n.contains("/") or n.contains("\\"):
		return "o nome não pode ter / nem ser . ou .."
	if not n.is_valid_filename():
		return "o nome tem caracteres que não podem ser usados"
	return ""


## Renomeia arquivo ou pasta dentro da mesma pasta. Devolve "" ou o motivo da recusa.
static func rename(path: String, new_name: String) -> String:
	var why := name_problem(new_name)
	if why != "":
		return why
	var src := normalize(path)
	if src == "/" or not exists(src):
		return "não existe"
	var dest := join(parent(src), new_name.strip_edges())
	if dest == src:
		return ""
	if exists(dest):
		return "já existe \"%s\" nesta pasta" % new_name.strip_edges()
	return "" if DirAccess.rename_absolute(real(src), real(dest)) == OK else "não consegui renomear"


## Nome livre numa pasta: "Nova pasta", "Nova pasta 2", ...
static func unique_name(dir: String, base: String, ext := "") -> String:
	var name := base + ext
	var i := 2
	while exists(join(dir, name)):
		name = "%s %d%s" % [base, i, ext]
		i += 1
	return name
