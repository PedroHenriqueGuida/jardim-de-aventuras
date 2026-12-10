# PedroOS no navegador (versão Web / iPhone)

Endereço: **https://pedrohenriqueguida.github.io/PedroStore/** (GitHub Pages, ramo `gh-pages`
da PedroStore; para atualizar, exporte e substitua os arquivos desse ramo).

Roda no Safari do iPhone, no Chrome do Android ou do PC, sem instalar nada.
No iPhone: abra o link no Safari > Compartilhar > **Adicionar à Tela de Início**:
fica com ícone e em tela cheia.

## Diferenças do navegador
- **Toque para ligar**: o navegador só libera o som depois de um toque.
- **Rede entre aparelhos não funciona** (o navegador não deixa usar UDP): o app Rede avisa.
- **Importar** (Música, Imagens 1.2) abre o seletor de arquivos do navegador
  (PedroWeb.pick_files + PedroFS.import_bytes).
- Celular em pé: aparece "Gire o celular" (no navegador não dá para travar a tela deitada).
- **Desligar** não fecha a aba: fica "Desligado. Toque para ligar de novo" (recarrega a página).
- Arquivos, sessão e apps da loja ficam guardados no próprio navegador (IndexedDB), por site.
  A gravação no navegador leva alguns segundos; trocar de aba ou fechar já salva antes.
- A PedroStore baixa os pacotes em memória e grava (download_file / gzip do Godot não
  são confiáveis na Web).

## Som
O projeto usa `audio/general/default_playback_type.web=0` (stream). No modo "sample" (padrão
do Godot sem threads) o PedroOS fica mudo, porque os canais de som são criados em tempo de execução.

## Gerar
Preset "Web" em `export_presets.cfg`: sem threads (roda em qualquer hospedagem estática,
sem cabeçalhos especiais), texturas para PC e celular, PWA ligado (ícones em `icone/web_*.png`).

```
tools/exportar_web.sh /caminho/do/godot
```

O script exporta e ajusta o service worker do Godot (busca os arquivos sempre conferindo com o
servidor, porque o GitHub Pages manda o navegador guardar cópias por 10 minutos).

## Atualizações e cache
O site guarda uma cópia no aparelho (service worker do PWA). O `<head>` tem um script que, quando
existe versão nova, pede para ela assumir na hora e recarrega a página sozinho (mensagem `update`
do service worker do Godot). Antes desse script, a versão nova só valia depois de fechar todas as
abas do site.

A pasta `build/web/` inteira é o site (index.html + .wasm + .pck + ...). Precisa ser servida
por HTTP (não abre com dois cliques no arquivo).

## Testado
Chrome sem tela simulando iPhone deitado (844×390, densidade 3): toque para ligar, abertura,
desktop, PedroStore online, instalar a Planilha, recarregar e o app continuar instalado.
