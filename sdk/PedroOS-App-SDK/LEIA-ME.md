# PedroOS App SDK

Kit para criar apps para o PedroOS. Vem com um app de exemplo pronto: **Tinta**
(desenhar com o dedo; os tiros do World deixam manchas de tinta).

## 1. Começar
1. Copie esta pasta (`PedroOS-App-SDK`) para fora do projeto do PedroOS e abra no Godot **4.7**.
2. Aperte **F5**: o app abre numa janela de teste (troque `APP_ID` em `tools/testar_app.gd`
   para testar outro app; `desktop.fs` funciona nela, o som não). Botão direito simula um tiro do World,
   Ctrl+Z desfaz.

## 2. Criar o seu app
1. Copie `apps/tinta/` para `apps/<seu_id>/` (id: letras minúsculas, números e `_`).
2. Edite `apps/<seu_id>/app.json`:

```json
{
 "id": "seu_id",
 "nome": "Nome que aparece",
 "versao": "1.0",
 "autor": "Você",
 "descricao": "O que o app faz.",
 "godot": "4.7",
 "principal": "res://apps/seu_id/main.gd",
 "permissoes": ["world", "som"]
}
```

3. Em `main.gd`, troque o `id` dentro de `app_info()` (precisa ser igual ao do app.json).
4. Em `tools/testar_app.gd` e `tools/empacotar.gd`, troque `APP_ID`.

### Regras
- **Tudo** do app fica dentro de `res://apps/<seu_id>/`.
- **Sem `class_name`** nos scripts do app (o PedroOS carrega pelo caminho do manifesto).
  Classes internas (`class Algo extends ...`) podem.
- Imagens/sons: carregue os arquivos crus com `Image.load_from_file(...)`,
  `AudioStreamOggVorbis.load_from_file(...)`, etc. (o empacotador leva os arquivos como estão).
- `world`, `window` e `desktop` chegam em `pedro_init` e podem ser `null` fora do PedroOS:
  sempre confira antes de usar.

## 3. Contrato com o PedroOS (o que o seu script pode ter)

| Função / sinal | Obrigatório | Para quê |
|---|---|---|
| `static func app_info() -> Dictionary` | sim | `id`, `title`, `icon_label`, `size`, `interaction` (0 NONE, 1 LOCAL, 2 WORLD), `opens` (extensões) |
| `static func draw_icon(ci, centro)` | sim | desenha o ícone do desktop |
| `func pedro_init(world, window, desktop)` | não | recebe o PedroOS |
| `func on_world_hit(ponto_global, direcao)` | não | o que acontece quando um tiro/asteroide/a nave acerta (pode ficar em qualquer controle do app) |
| `func accepts_world_hit(ponto_global) -> bool` | não | recusar o impacto naquele ponto (o tiro passa) |
| `signal pedro_changed` + `pedro_undo()` + `pedro_can_undo()` | não | entrar no desfazer da janela e no desfazer geral |
| `pedro_save_state() -> Dictionary` / `pedro_load_state(d)` | não | voltar como estava quando o PedroOS reabre |
| `open_file(caminho)` | não | abrir arquivos das extensões em `opens` |
| `on_window_focused()` | não | a janela ganhou foco |
| `wants_pad() -> bool` | não | mostrar o direcional + FOGO na tela |

### O que dá para usar do PedroOS
- `world.spawn_glyphs(ponto, "texto", cor, tamanho, "App:<id>")` — texto caindo em partículas
- `world.spawn_explosion(ponto, tamanho)`
- `desktop.audio.play("bip" | "tiro" | "explosao" | "clique" | "impacto" | "pedra" | "voar", ponto, "App:<id>", tom, volume_db)`
- O canal de som do seu app se chama `App:<seu_id>` (aparece no app Volume).
- `desktop.audio.play_event("aviso" | "erro" | ...)` — sons do tema do sistema.
- `desktop.fs` — sistema de arquivos do PedroOS (precisa da permissão `arquivos`):
  `list(pasta)`, `read_text`, `write_text`, `read_bytes`, `write_bytes`, `exists`, `is_dir`,
  `make_dir`, `rename`, `remove`, `join`, `parent`, `file_name`, `real(caminho)` (caminho de
  verdade, para `Image.load_from_file` e afins) e `import_external(caminho_do_aparelho, pasta)`.
- `desktop.open_file(caminho)` — abre um arquivo no app que cuida daquela extensão.

No `app.json`, `"categoria"` (opcional, ex.: `"Jogos"`) agrupa o app na lista da PedroStore.
Os jogos `paciencia`, `campominado`, `deslizar`, `quebracabeca` e `memoria` são bons exemplos
de jogo numa janela (tabuleiro desenhado num Control, toque/arrasto, desfazer, sessão, World).

Exemplos prontos em `apps/` (o **breakout** mostra como desenhar por cima de tudo em
`desktop.fx_layer` e usar janelas/ícones como alvos com `desktop.get_windows_topmost_first()`
e `desktop.get_icons()`): **tinta** (desenho, World, desfazer, sessão), **imagens**
(arquivos, importar, miniaturas, zoom, World) **planilha** (grade desenhada à mão,
fórmulas, CSV, abrir pelo Arquivos, World por célula) e **documentos** (Markdown
formatado no RichTextLabel, leitura de .docx com ZIPReader + XMLParser, furos no papel)
e **shell** (terminal desenhado à mão, comandos de arquivo, Lixeira com desfazer, usa o
World com spawn_projectile/spawn_asteroid).

Abrir arquivos: se um app instalado declara a mesma extensão em `opens` que um app
embutido, o instalado ganha (ex.: `.csv` abre na Planilha em vez do Editor). Ao
remover o app, a extensão volta para o embutido.

## 4. Permissões (`permissoes` no app.json)
| Permissão | Significa |
|---|---|
| `world` | a janela participa do World (pode levar tiro). **Sem ela, a janela fica em NONE, travada.** |
| `som` | tocar sons |
| `arquivos` | ler e gravar arquivos do PedroOS |
| `rede` | usar a rede |

Importante: o Godot não isola scripts. As permissões são uma **declaração** que o usuário vê
antes de instalar e uma regra do PedroOS (como a do World), não uma barreira impossível de
furar. Por isso a PedroStore é **curada**: só entra quem o dono da loja aprovar.

## 5. Empacotar
- **No editor:** abra `tools/empacotar.gd`, confira `APP_ID` e use **Arquivo > Executar**
  (Ctrl+Shift+X). O pacote vai para `dist/<id>-<versao>.pedroapp` e o sha256 aparece no console.
- **Linha de comando:** `godot --headless --path . -s res://tools/empacotar_cli.gd -- <seu_id>`

## 6. Instalar e publicar
- **Testar no seu PedroOS:** coloque o `.pedroapp` numa pasta do PedroOS (app Arquivos) e toque
  nele: a PedroStore mostra o que o app pede e o botão **Instalar**.
- **Publicar na loja:** a loja lê um `index.json` (veja `loja-exemplo/index.json`). Coloque o
  `.pedroapp` e o `index.json` num repositório do GitHub e aponte a loja para o endereço "raw"
  do `index.json`. Cada app no índice leva o `sha256` do pacote: a loja confere antes de instalar.

## 7. Atualizar e remover
- Versão nova: aumente `versao`, empacote e troque no índice (com o sha256 novo).
- O Godot não descarrega um pacote já carregado: **atualizar e remover valem ao reiniciar o PedroOS**.
