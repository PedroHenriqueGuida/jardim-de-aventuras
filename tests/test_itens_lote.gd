extends SceneTree
## Itens da fase bônus em lote (uma imagem pronta por tipo, MultiMesh).

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

class FakeMission:
	const LOOT := {"moeda": {}}
	var type_pack := {"@peca": null}
	func loot_motion(_p):
		return [0.0, Vector2(0.5, 1.0)]

func _run() -> void:
	var es := EnemySprites.new()
	root.add_child(es)
	var m := FakeMission.new()
	var batch := {}
	var p := {"kind": "doce", "t": 0.0, "seed": 0.2, "pos": Vector2.ZERO}
	_ok("sem imagem pronta: desenha do jeito antigo", not es.pickup_batch(batch, p, Vector2(10, 20), m))
	var img := Image.create(EnemySprites.PK_CELL, EnemySprites.PK_CELL, false, Image.FORMAT_RGBA8)
	for k in ["doce2", "peca:1"]:
		es._pk[k] = ImageTexture.create_from_image(img)
	_ok("doce entra no lote da cor dele", es.pickup_batch(batch, p, Vector2(10, 20), m) and batch.has("doce2"))
	var b: Array = batch["doce2"]
	_ok("posição e tamanho certos no lote", b.size() == 12 and is_equal_approx(b[3], 10.0) and is_equal_approx(b[7], 20.0) and absf(Vector2(b[0], b[4]).length() - EnemySprites.PK_CELL) < 0.01)
	for i in 99:
		es.pickup_batch(batch, p, Vector2(i, 0), m)
	_ok("100 doces da mesma cor num lote só", batch.size() == 1 and (batch["doce2"] as Array).size() == 100 * 12)
	var pc := {"kind": "peca", "t": 1.0, "seed": 0.15, "pos": Vector2.ZERO}
	_ok("coletável de pacote também (variação pela semente)", es.pickup_batch(batch, pc, Vector2.ZERO, m) and batch.has("peca:1"))
	es._pk["loot:moeda"] = ImageTexture.create_from_image(img)
	var mo := {"kind": "moeda", "t": 0.0, "seed": 0.3, "pos": Vector2.ZERO}
	_ok("moeda do chefão também vai no lote (girando: largura pela metade)", es.pickup_batch(batch, mo, Vector2.ZERO, m) and is_equal_approx((batch["loot:moeda"] as Array)[0], EnemySprites.LOOT_CELL * 0.5))
	var pw := {"kind": "escudo", "t": 0.0, "seed": 0.1, "pos": Vector2.ZERO}
	_ok("power-up continua com o desenho próprio", not es.pickup_batch(batch, pw, Vector2.ZERO, m))
	print("RESULT fails=%d" % fails)
	quit(1 if fails > 0 else 0)
