extends RefCounted
## Monta o .pedroapp de um app: app.json + app.pck (arquivos de res://apps/<id>/).
## Mesmo formato que o PedroOS instala (veja PedroPackages no PedroOS).

## Devolve {"ok", "erro", "arquivo", "sha256"}.
static func build(app_id: String) -> Dictionary:
	var res := {"ok": false, "erro": "", "arquivo": "", "sha256": ""}
	var src := ProjectSettings.globalize_path("res://apps/" + app_id)
	var m = JSON.parse_string(FileAccess.get_file_as_string(src.path_join("app.json")))
	if typeof(m) != TYPE_DICTIONARY:
		res.erro = "apps/%s/app.json não existe ou não é JSON válido" % app_id
		return res
	if str(m.get("id", "")) != app_id:
		res.erro = "o id do app.json (%s) é diferente da pasta (%s)" % [m.get("id", ""), app_id]
		return res
	var v := Engine.get_version_info()
	m["godot"] = "%d.%d" % [v.major, v.minor]
	var out_dir := ProjectSettings.globalize_path("res://dist")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out := out_dir.path_join("%s-%s.pedroapp" % [app_id, str(m.versao)])
	var tmp := OS.get_temp_dir().path_join("%s_%d.pck" % [app_id, Time.get_ticks_usec()])
	var packer := PCKPacker.new()
	packer.pck_start(tmp)
	for rel in _walk(src, ""):
		if rel.ends_with(".import") or rel.ends_with(".uid"):
			continue
		packer.add_file("res://apps/%s/%s" % [app_id, rel], src.path_join(rel))
	packer.flush()
	var zp := ZIPPacker.new()
	if zp.open(out) != OK:
		res.erro = "não consegui criar " + out
		return res
	zp.start_file("app.json")
	zp.write_file(JSON.stringify(m, " ").to_utf8_buffer())
	zp.close_file()
	zp.start_file("app.pck")
	zp.write_file(FileAccess.get_file_as_bytes(tmp))
	zp.close_file()
	zp.close()
	DirAccess.remove_absolute(tmp)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(FileAccess.get_file_as_bytes(out))
	res.ok = true
	res.arquivo = out
	res.sha256 = ctx.finish().hex_encode()
	return res


static func _walk(root: String, rel: String) -> Array:
	var out := []
	var d := DirAccess.open(root.path_join(rel))
	if d == null:
		return out
	for f in d.get_files():
		out.append(rel.path_join(f) if rel != "" else f)
	for sub in d.get_directories():
		out.append_array(_walk(root, rel.path_join(sub) if rel != "" else sub))
	return out
