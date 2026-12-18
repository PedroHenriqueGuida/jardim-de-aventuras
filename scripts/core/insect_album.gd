class_name InsectAlbum
extends RefCounted
## Álbum dos Insetos: cada bicho derrotado entra no álbum, com o nome e uma
## curiosidade. Os bichos que não são insetos dizem isso (aranha tem 8 pernas,
## tatuzinho é crustáceo...). Os alienígenas são inventados para o jogo.
##
## Guardado em PedroSettings ("album", "vistos"): lista de tipos já derrotados.

## tipo: [nome, curiosidade]. Na ordem em que aparecem nas fases.
const DATA := {
	"gosma": ["Formiga-vermelha", "Uma formiga consegue carregar muitas vezes o próprio peso: algumas, até 50 vezes!"],
	"olhudo": ["Vespa", "Só as vespas fêmeas têm ferrão. Os machos não picam."],
	"mastigador": ["Besouro-verde", "Os besouros são o maior grupo de animais do mundo: já se conhecem mais de 350 mil tipos."],
	"rainha": ["Rainha Formiga", "A rainha de algumas formigas vive mais de 20 anos e é mãe de todas as formigas do ninho."],
	"lagarta": ["Lagarta", "A lagarta come sem parar e cresce muito antes de virar casulo e depois borboleta ou mariposa."],
	"minhoca": ["Minhoca", "Não é inseto! A minhoca não tem pulmão: ela respira pela pele."],
	"minhoca_terra": ["Minhoca-da-terra", "Não é inseto! Cavando, a minhoca deixa a terra fofa e cheia de adubo para as plantas."],
	"lesminha": ["Lesma", "Não é inseto! A lesma desliza sobre uma camada de baba que ela mesma faz."],
	"lagarta_gigante": ["Lagarta Gigante", "Existem lagartas enormes: a da mariposa-atlas pode passar de 10 cm."],
	"mosquito": ["Mosquito", "Só a fêmea do mosquito pica. O macho se alimenta de néctar das flores."],
	"caramujo": ["Caramujo", "Não é inseto! O caramujo tem uma língua cheia de dentinhos, chamada rádula."],
	"sapo": ["Sapo", "Não é inseto! O sapo pega insetos com a língua grudenta num piscar de olhos."],
	"sapo_guloso": ["Sapo Guloso", "Muitos sapos fecham os olhos para engolir: os olhos afundam e ajudam a empurrar a comida."],
	"aranha": ["Aranha", "Não é inseto! Aranhas têm 8 pernas; insetos têm 6."],
	"centopeia": ["Centopeia", "Não é inseto! Apesar do nome, a centopeia pode ter de 30 a mais de 300 pés."],
	"aranha_tecela": ["Aranha Tecelã", "O fio da teia é fininho, mas muito forte: para o seu peso, é mais forte que o aço."],
	"passarinho": ["Passarinho", "Não é inseto! Muitos passarinhos levam centenas de lagartas por dia para os filhotes."],
	"tatuzinho": ["Tatuzinho", "Não é inseto! O tatuzinho-de-jardim é um crustáceo, parente do camarão."],
	"gaviao": ["Gavião", "Não é inseto! O gavião enxerga lá do alto bichos bem pequenos no chão."],
	"mariposa": ["Mariposa", "As mariposas rodam em volta da lâmpada porque tentam manter as costas viradas para a luz."],
	"grilo": ["Grilo", "O grilo canta esfregando uma asa na outra e escuta com 'ouvidos' nas pernas da frente."],
	"morcego": ["Morcegão", "Não é inseto! Um morcego pode comer centenas de insetos em uma noite."],
	"mede_palmo": ["Mede-palmo", "Ele anda dobrando o corpo em arco, como se medisse o caminho com palmos."],
	"lesmao": ["Lesmão de Lama", "Não é inseto! Algumas lesmas chegam a 20 cm de comprimento."],
	"vespinha": ["Vespinha", "Algumas vespas fazem o ninho mastigando madeira com saliva: é um tipo de papel!"],
	"rola_mel": ["Rola-mel", "Inspirado no rola-bosta, besouro que rola bolas maiores que ele e se guia pelas estrelas."],
	"vespa_rainha": ["Vespa-Rainha", "Na primavera, a vespa-rainha começa o ninho sozinha, antes de nascerem as operárias."],
	"formiga_soldado": ["Formiga-soldado", "As formigas-soldado têm cabeça grande e mandíbulas fortes para defender o ninho."],
	"formiga_alada": ["Formiga-de-asa", "As formigas com asas são futuras rainhas e machos: saem voando para fundar ninhos novos."],
	"larvinha": ["Larvinha", "As larvas de formiga não têm pernas: as operárias limpam e dão comida a cada uma."],
	"besouro_rino": ["Besouro-Rinoceronte", "Para o seu tamanho, o besouro-rinoceronte é um dos animais mais fortes do mundo."],
	"morceguinho": ["Morceguinho", "Não é inseto! O morcego 'enxerga' no escuro ouvindo o eco dos próprios gritinhos."],
	"toupeira": ["Toupeira", "Não é inseto! A toupeira cava túneis enormes com as patas da frente, que parecem pás."],
	"barata": ["Barata", "As baratas existem há mais de 300 milhões de anos: antes até dos dinossauros!"],
	"mosca_fruta": ["Mosquinha-das-frutas", "A mosquinha-das-frutas ajudou os cientistas a descobrir como funcionam os genes."],
	"formiga_acucar": ["Formiga-doceira", "As formigas deixam um rastro de cheiro para as amigas acharem o caminho da comida."],
	"baratao": ["Baratão Voador", "Algumas baratas correm mais de um metro por segundo: são muito rápidas para o tamanho delas."],
	"pernilongo": ["Pernilongo", "O zumbido do pernilongo é o barulho das asas batendo centenas de vezes por segundo."],
	"patinador": ["Patinador", "O patinador anda em cima da água sem afundar, graças a pelinhos nas patas."],
	"libelula_noite": ["Libélula", "A libélula é uma das melhores caçadoras do mundo: quase sempre pega o inseto que persegue."],
	"barata_dagua": ["Barata-d'água", "A barata-d'água gigante vive em lagos e caça até girinos e peixinhos."],
	"bicho_folha": ["Bicho-folha", "O bicho-folha imita uma folha tão bem que até balança como se fosse o vento."],
	"percevejo": ["Percevejo", "Quando se assusta, o percevejo solta um cheiro forte para espantar quem quer comê-lo."],
	"taturana": ["Taturana", "Não encoste! Os pelinhos da taturana queimam a pele."],
	"louva_deus": ["Louva-a-deus", "O louva-a-deus é o único inseto que consegue virar a cabeça para olhar para trás."],
	"aranhinha": ["Aranhinha", "Não é inseto! Aranhas filhotes 'voam' penduradas num fio de seda levado pelo vento."],
	"opiliao": ["Opilião", "Não é inseto nem aranha! O opilião tem o corpo de uma peça só e não faz teia."],
	"mosca_presa": ["Mosca", "As moscas sentem o gosto da comida com os pés."],
	"aranha_rainha": ["Aranha-Rainha", "Algumas aranhas fazem teias tão grandes que atravessam riachos."],
	"mosca_varejeira": ["Mosca-varejeira", "Os olhos da mosca são feitos de milhares de lentes pequenininhas."],
	"borboleta": ["Borboleta", "As borboletas sentem o gosto das flores com as patas."],
	"formiguinha": ["Formiguinha", "As formigas cortadeiras não comem as folhas: usam elas para plantar um fungo, que é a comida."],
	"formigao": ["Formigão", "Num formigueiro pode haver milhões de formigas, quase todas filhas da mesma rainha."],
	"general_formigao": ["General Formigão", "As formigas trabalham juntas sem chefe dando ordens: cada uma faz a sua parte."],
	"pulga_neve": ["Pulga-da-neve", "Não é pulga: é um colêmbolo, que pula com uma 'mola' embaixo do corpo."],
	"mariposa_inverno": ["Mariposa-de-inverno", "Algumas mariposas voam no frio do inverno, quando quase nenhum inseto aparece."],
	"besouro_gelo": ["Besouro-de-gelo", "Inventado para o jogo! Mas existem besouros que aguentam o frio do inverno e acordam na primavera."],
	"grilo_toupeira": ["Grilo-Toupeira", "O grilo-toupeira existe de verdade: cava túneis com as patas da frente, como uma toupeira."],
	"tripes": ["Tripes", "Os tripes são minúsculos, com cerca de 1 milímetro, e têm asas de franjinha."],
	"vespa_joia": ["Vespa-joia", "As vespas-cuco brilham como joias de metal, verdes e azuis."],
	"besouro_polen": ["Besourinho-do-pólen", "Muitos besouros ajudam as flores levando pólen de uma para outra."],
	"besouro_joia": ["Besouro-Joia", "Os besouros-joia têm a carapaça tão brilhante que já foram usados como enfeite."],
	"alien_guerreiro": ["Guerreiro Alienígena", "Do planeta dos insetos (inventado para o jogo): corre com quatro pernas pontudas como lanças."],
	"alien_voador": ["Voador Alienígena", "Do planeta dos insetos: voa com asas de pele, como um morcego."],
	"alien_plasma": ["Cuspidor de Plasma", "Do planeta dos insetos: guarda plasma brilhante num saco na barriga e cospe para cima."],
	"alien_tanque": ["Besouro-Canhão", "Do planeta dos insetos: a casca dele é grossa como uma armadura."],
	"alien_farol": ["Farol", "Do planeta dos insetos: solta luz pela bunda. Aqui na Terra, o vaga-lume faz luz sem esquentar."],
	"alien_cortador": ["Cortador", "Do planeta dos insetos: parece um louva-a-deus e corta com lâminas de foice."],
	"cortador_rei": ["Cortador-Rei", "O rei dos cortadores: usa uma coroa de espinhos e quatro lâminas."],
	"ovo_alien": ["Ovo Alienígena", "Se não for destruído a tempo, dele nasce um guerreiro."],
	"alien_guarda": ["Guarda Alienígena", "Protege o Cérebro-Mestre: enquanto houver guardas, o Cérebro não se machuca."],
	"cerebro": ["Cérebro-Mestre", "O chefe dos insetos alienígenas: pensa nas estratégias e dá as ordens a todos."],
}

static var _seen := {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	for t in PedroSettings.get_value("album", "vistos", []):
		_seen[str(t)] = true
	if not PedroSettings.get_value("album", "semeado", false):   # quem já jogava: fases vencidas contam
		PedroSettings.set_value("album", "semeado", true)
		var open := PedroMission.unlocked()
		var all := PedroMission.levels()
		for i in mini(open - 1, all.size()):
			for wv in all[i].get("waves", []):
				for k in range(0, wv.size(), 2):
					if DATA.has(wv[k]):
						_seen[wv[k]] = true
			if DATA.has(all[i].get("boss", "")):
				_seen[all[i].boss] = true
		_save()


static func _save() -> void:
	PedroSettings.set_value("album", "vistos", _seen.keys())


## Um bicho foi derrotado: entra no álbum (guarda só quando é novo).
static func mark(type: String) -> bool:
	_load()
	if not DATA.has(type) or _seen.has(type):
		return false
	_seen[type] = true
	_save()
	return true


static func seen(type: String) -> bool:
	_load()
	return _seen.has(type)


static func count() -> int:
	_load()
	return _seen.size()


## Zerou o jogo (venceu o Cérebro-Mestre): o final pode ser visto de novo no álbum.
static func finished() -> bool:
	return bool(PedroSettings.get_value("album", "zerou", false))


static func set_finished() -> void:
	PedroSettings.set_value("album", "zerou", true)


## Imagem pronta do bicho (primeiro quadro da folha em res://gerado/).
static var _index := {}

static func icon(type: String) -> Texture2D:
	if _index.is_empty():
		var f := FileAccess.open("res://gerado/sprites.json", FileAccess.READ)
		if f:
			_index = JSON.parse_string(f.get_as_text())
	var best := ""
	for k in _index:
		if str(k).get_slice("@", 0) == type:
			best = k
			break
	if best == "":
		return null
	var d: Dictionary = _index[best]
	var tex := load("res://gerado/" + str(d.file)) as Texture2D
	if tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = tex
	var c := float(d.cell)
	at.region = Rect2(c * 0.14, c * 0.14, c * 0.72, c * 0.72)   # corta a sobra em volta do bicho
	return at
