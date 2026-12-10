PEDROOS  |  DOCUMENTO MESTRE

**PEDROOS**

**DOCUMENTO MESTRE**

Arquitetura • Design de programação • Implementação • Roadmap

| **PROPÓSITO  **Documento de continuidade do projeto. Deve ser usado como contexto principal ao migrar o trabalho para outro ambiente Cloud ou outra conversa de desenvolvimento. Preserva decisões confirmadas, registra propostas e explicita o que ainda precisa ser validado. |
| --- |

Versão 1.0  |  22 de novembro de 2026

# 1. Identidade e objetivo do projeto

PedroOS é uma SDK e engine em HolyC, concebida para funcionar no ambiente TempleOS. O projeto procura oferecer uma arquitetura modular, orientada a objetos e reutilizável, inspirada em engines e frameworks modernos, mas respeitando as características, limitações e a filosofia do ambiente de execução.

O objetivo não é apenas criar um conjunto de controles gráficos. PedroOS pretende fornecer uma base de programação consistente para aplicações, interfaces, cenas, recursos, entrada, áudio, renderização e, futuramente, comunicação em rede.

| **PRINCÍPIO CENTRAL  **Separação de responsabilidades: cada módulo deve ter uma função clara. Um módulo pode colaborar com outro por contratos e interfaces, mas não deve absorver responsabilidades que pertencem a outro. |
| --- |

# 2. Como ler este documento

| **Classificação** | **Significado** |
| --- | --- |
| BASE DEFINIDA | Conceito ou decisão arquitetural já estabelecida nas conversas do projeto. |
| PROPOSTA / PLANEJADO | Direção desejada, ainda sujeita a desenho detalhado e implementação. |
| A VALIDAR | Hipótese técnica que exige teste, benchmark ou decisão explícita. |
| IMPLEMENTADO | Só deve ser marcado quando houver código funcional confirmado no repositório/ambiente de desenvolvimento. |

| **CUIDADO COM O ESTADO  **Este documento consolida arquitetura e intenções conhecidas. Não afirma que todos os módulos, classes ou recursos já estejam implementados. O estado real do código deve ser conferido no repositório durante a migração. |
| --- |

# 3. Filosofia e princípios de engenharia

Orientação a objetos: a SDK parte de uma classe base comum e organiza comportamentos por especialização.

Composição por árvore: elementos da engine são organizados em uma hierarquia de Nodes.

Separação entre descrição e execução: Nodes descrevem estado e comportamento; sistemas especializados executam renderização, layout, input, áudio e outras tarefas.

Baixo consumo: estruturas compactas e tipos inteiros adequados devem ser preferidos quando isso não comprometer clareza ou segurança.

Modularidade: cada módulo possui agregador próprio e seus arquivos de implementação.

Extensibilidade: contratos devem permitir novos controles, recursos, backends e integrações sem reescrever o núcleo.

Compatibilidade com TempleOS: evitar pressupor recursos de sistemas operacionais modernos que não existam no ambiente.

Evolução incremental: validar cada subsistema isoladamente antes de integrá-lo ao conjunto.

# 4. Visão geral da arquitetura

PedroOS
│
├── Kernel / integração com o ambiente TempleOS
│
├── SDK
│   ├── Core
│   ├── Engine
│   ├── Graphics
│   ├── GUI
│   ├── Layout
│   ├── Input
│   ├── Resources
│   ├── Audio
│   ├── System
│   ├── Network       (futuro)
│   └── Utils
│
└── Applications

A estrutura é uma visão lógica. A localização exata dos arquivos, os nomes finais dos agregadores e a distribuição definitiva das classes devem ser conferidos e fechados no documento de diretórios e no repositório do projeto.

# 5. Core — fundação comum

BASE DEFINIDA: a SDK nasce de uma classe base chamada Object. Os demais objetos herdam direta ou indiretamente dela.

## Object

Identificador do objeto (ID/UUID ou mecanismo compacto equivalente, a definir conforme custo e limitações do HolyC).

Nome ou identificação legível, quando necessário.

Flags de estado e opções.

Métodos básicos comuns.

Informações de depuração.

Conceitos de apoio discutidos para a evolução do Core incluem Event, Command, Model, Reflection, ListModel e TreeModel. Devem ser tratados como conceitos/propostas de arquitetura até que seus contratos e implementação sejam confirmados. A regra é compartilhar contratos úteis sem criar acoplamento desnecessário entre PedroOS, outras ferramentas ou projetos.

# 6. Engine — árvore de Nodes e cenas

BASE DEFINIDA: Node é a classe central da árvore de objetos da engine. Todo elemento visual/espacial gerido pela engine deriva de Node.

## Node

Parent

FirstChild

NextSibling

Transform

Eventos

Update()

Draw()

Node descreve estado, relações hierárquicas e comportamento. Node não deve desenhar diretamente nem chamar primitivas gráficas do TempleOS. A execução de desenho pertence ao subsistema Graphics/Renderer.

## Hierarquia conceitual

Object
└── Node
    ├── Window
    ├── Button
    ├── Label
    ├── ImageView
    ├── CanvasView
    └── outros elementos visuais e espaciais

## Scene

Scene representa a composição/ambiente lógico de uma aplicação. A proposta inicial associa uma Scene à área de conteúdo de uma Window, mas a relação exata Window–Scene deve ser formalizada: uma janela pode hospedar uma Scene, e a Scene mantém seus Nodes e a lógica interna da aplicação.

# 7. World — espaço global compartilhado

| **NOVA PROPOSTA ARQUITETURAL  **Introduzir World como camada de coordenação espacial/global acima das Scenes, sem substituir Scene e sem fazer aplicações dependerem diretamente umas das outras. |
| --- |

A ideia nasceu de um cenário: em um jogo de nave, um projétil pode sair dos limites da janela do jogo, atravessar a área do desktop e atingir um botão ou outro elemento pertencente a uma aplicação diferente. O efeito desejado é que as aplicações coexistam em um espaço global compartilhado.

World
├── Desktop / área global
├── Window A
│   └── Scene A
├── Window B
│   └── Scene B
└── Window C
    └── Scene C

## Responsabilidades propostas para World

Manter ou consultar o conjunto de janelas/Scenes participantes do espaço global.

Conhecer os limites e transformações entre coordenadas locais de cada Scene e coordenadas globais do desktop.

Coordenar a continuidade de objetos autorizados a ultrapassar os limites da sua janela.

Executar ou coordenar consultas de colisão entre objetos de Scenes diferentes.

Encaminhar eventos de interação global aos Nodes envolvidos.

Gerir efeitos que pertençam ao desktop como um todo, quando esse comportamento for desejado.

## Regra de desacoplamento

O projétil não precisa conhecer a aplicação de destino; o botão não precisa conhecer o jogo. Ambos são Nodes. O World identifica a interação e encaminha um evento/resultado para o Node atingido. O Node decide se reage, ignora ou delega a reação. Exemplos de callbacks/eventos discutidos: OnHit(), OnExplosion(), OnLaser(). Os nomes e a assinatura final ainda precisam ser definidos.

## Política de participação e segurança

É recomendável que a participação no World seja explícita e configurável. Foi sugerida uma propriedade conceitual como InteractionLayer ou WorldInteraction, com níveis semelhantes a NONE, LOCAL, WORLD e GLOBAL. Esses nomes são ilustrativos, não uma API congelada.

NONE: não participa de interações externas.

LOCAL: interage apenas dentro da própria Scene/Window.

WORLD: pode participar de interações no espaço global do desktop.

GLOBAL: categoria reservada a interações privilegiadas ou controladas pelo sistema.

A implementação deve definir permissões, filtros de colisão, limites de frequência e regras para impedir que uma aplicação destrua, altere ou manipule arbitrariamente controles de outra aplicação. A interação visual divertida não deve implicar acesso irrestrito ao estado interno de outro programa.

## Questões técnicas a resolver

Se World é um objeto da Engine, um serviço do sistema ou um subsistema coordenador integrado à Engine.

Como mapear coordenadas locais, coordenadas de janela e coordenadas globais.

Como tratar janelas movidas, redimensionadas, minimizadas, ocultas ou parcialmente cobertas.

Como distinguir colisão visual de interação semântica com controles.

Como sincronizar Update das Scenes com o ciclo global do World.

Como limitar custo de colisões: broad phase, filtros, áreas de interesse e atualização seletiva.

Como tratar foco, z-order, janelas modais e objetos que cruzam a área visível.

# 8. Graphics — renderização independente

BASE DEFINIDA: renderização separada da GUI e dos Nodes.

Window / Scene / Node
        ↓ descreve o que deve aparecer
     Renderer
        ↓ produz desenho
      Canvas
        ↓ operações de pixels/primitivas
    TempleOS Graphics
    (GrRect, GrLine, GrPlot...)

## Canvas

Armazena pixels e oferece operações básicas de desenho/superfície.

## Renderer

Desenha primitivas e formas.

Desenha controles e elementos visuais.

Desenha texto.

Converte as descrições dos Nodes em chamadas gráficas do TempleOS.

Centraliza decisões de renderização e evita que Window/controles chamem GrRect() diretamente.

A arquitetura deve permitir otimizações futuras sem espalhar chamadas gráficas pelo código da GUI. O Renderer deve ser o ponto principal para investigar desempenho, invalidação de regiões, redraw e eventuais estratégias de buffer.

# 9. GUI — controles e janelas

Os controles da GUI derivam de Node e descrevem seu estado e comportamento.

Window

Button

Label

ImageView

TextBox

TreeView

Menu

CanvasView

Cada controle fornece ao Renderer as informações necessárias para desenhar. A GUI não deve assumir responsabilidades de carregamento direto de arquivos, cálculo de layout global ou acesso ao hardware de áudio.

# 10. Layout — cálculo de geometria

O módulo Layout calcula posições e dimensões. Os controles possuem/participam de um layout, mas não implementam todos os algoritmos de posicionamento.

VBox

HBox

Grid

Dock

Anchor

Flow

Stack

A API final deverá definir medidas, margens, alinhamento, restrições, tamanho mínimo/máximo e comportamento durante resize.

# 11. Input — entrada e despacho de eventos

Keyboard

Mouse

Clipboard

Shortcuts

Cursor

O sistema de eventos passa pelo EventDispatcher. Deve haver uma separação clara entre captura de entrada do ambiente, normalização dos eventos, identificação do alvo e entrega ao Node/controle correspondente.

O Input local de uma janela e as interações globais coordenadas pelo World devem ter contratos definidos para evitar que um evento seja processado duas vezes ou entregue a uma aplicação indevida.

# 12. Resources — recursos e carregamento

O ResourceManager centraliza o acesso a recursos. A GUI não acessa arquivos diretamente.

Imagens

Fontes

Temas

Sons

Caches

Loaders

O desenho futuro deve considerar ciclo de vida, referências, cache, liberação de memória, erros de carregamento e compatibilidade com os formatos que o ambiente realmente consegue processar.

# 13. Audio — subsistema de áudio

AudioDevice

Mixer

AudioPlayer

Listener

AudioStream

O áudio é independente da GUI. A camada deve permitir que aplicações solicitem reprodução sem conhecer detalhes do dispositivo ou do mecanismo de mixagem. Formatos suportados, latência, concorrência, streaming e integração real com o hardware do TempleOS precisam ser investigados e documentados.

# 14. System — serviços básicos

Application

File

Directory

FileSystem

Timer

Logger

Environment

Settings

O módulo System reúne abstrações de serviços do ambiente operacional. Deve atuar como ponte controlada entre a SDK e os recursos nativos, sem permitir que cada módulo implemente sua própria versão de acesso ao sistema.

# 15. Network — visão futura

Network está planejado para uma fase futura. A arquitetura conceitual considera abstrações de comunicação e a possibilidade de usar um ESP32 como gateway entre o TempleOS/PedroOS e uma rede externa.

Socket

TCP

UDP

HTTP

DNS

WebSocket

Não assumir que esses protocolos já existem ou são diretamente suportados pelo TempleOS. Primeiro será necessário definir o transporte físico/lógico, o protocolo entre PedroOS e o gateway, serialização, limites de pacote, timeouts, filas, reconexão, tratamento de erros e segurança.

Em discussões relacionadas ao ecossistema Pedral surgiu também um modelo de mensagens com identificadores, sender/receiver, TTL, flags e payload, além de mensagens de descoberta e dados. Esse material é uma referência exploratória separada; não deve ser incorporado como protocolo oficial do PedroOS sem uma decisão explícita.

# 16. Utils — estruturas auxiliares

List

Queue

Stack

Vector

HashMap

Dictionary

RingBuffer

JSON

XML

INI

Config

As estruturas devem ser dimensionadas com atenção ao consumo de memória e às capacidades do HolyC. Quando uma estrutura genérica exigir custo ou complexidade excessivos, avaliar uma implementação especializada.

Foi discutida em contexto mais amplo a ideia de uma biblioteca reutilizável PedroUtils, com algoritmos, matemática, geometria, dados e funções configuráveis. A relação entre PedroUtils e o módulo Utils do PedroOS precisa ser decidida para evitar duplicação ou dependência desnecessária.

# 17. Organização dos arquivos e inclusão

BASE DEFINIDA: cada classe deve ficar em seu próprio arquivo; cada módulo possui um arquivo agregador responsável por incluir os arquivos daquele módulo.

SDK/
├── Core/
│   ├── Object.HC
│   ├── UUID.HC
│   ├── Vector2.HC
│   ├── Rect.HC
│   └── Color.HC
│
├── Engine/
│   ├── Node.HC
│   ├── Scene.HC
│   ├── World.HC       (proposta a integrar)
│   └── Engine.HC
│
├── Core.HC
├── Graphics.HC
├── GUI.HC
└── EngineSDK.HC

O exemplo acima é ilustrativo e parcial. Os agregadores finais (por exemplo Core.HC, Graphics.HC, GUI.HC e EngineSDK.HC) devem ser conferidos com a árvore real de diretórios. O sistema principal deve incluir os agregadores, evitando uma lista dispersa de includes em cada aplicação.

# 18. Memória, tipos e flags

A filosofia de implementação prioriza baixo consumo de memória. Tipos I8/U8, I16/U16 e outros tamanhos devem ser escolhidos conforme faixa necessária, alinhamento, custo e clareza. Não se deve reduzir tipos cegamente: evitar overflow e preservar contratos corretos é mais importante do que economizar poucos bytes.

Estados booleanos relacionados podem ser compactados em campos de flags.

#define NODE_VISIBLE   0x01
#define NODE_ENABLED   0x02
#define NODE_SELECTED  0x04
#define NODE_FOCUSED   0x08
#define NODE_DIRTY     0x10
#define NODE_HOVER     0x20
/* bits restantes reservados conforme evolução */

A largura do campo (U8/U16/U32) deve ser escolhida conforme a quantidade de estados. As operações de set, clear e test devem ser centralizadas em helpers para reduzir erros.

# 19. Ciclo de execução — proposta a formalizar

O ciclo de execução precisa ser especificado e medido. Uma sequência de referência para orientar o desenho:

1. Capturar e normalizar Input
2. Atualizar serviços/temporizadores
3. Atualizar lógica das Applications e Scenes
4. Atualizar objetos participantes do World
5. Processar consultas de interação/colisão global
6. Encaminhar eventos resultantes
7. Calcular Layout quando necessário
8. Renderizar Scenes/Windows
9. Compor/apresentar o resultado na superfície do desktop

Essa ordem é uma proposta de trabalho, não uma implementação confirmada. Será necessário decidir se o World executa antes ou depois das Scenes, como evitar dependência circular e como tratar eventos gerados durante uma atualização.

# 20. Desempenho, vídeo e frame rate

| **OBSERVAÇÃO DE TESTE  **Durante um teste pelo emulador/maquina virtual, o frame rate do ambiente TempleOS pareceu baixo em algumas situações. Ainda não há evidência suficiente para concluir se o gargalo está no TempleOS, no emulador, na máquina hospedeira, no caminho de apresentação gráfica ou no código. |
| --- |

A percepção de baixa fluidez deve ser registrada como uma observação inicial. Não se deve assumir que o desempenho em hardware real será igual ao da máquina virtual, nem assumir que a virtualização seja a única causa.

## Linha de investigação de vídeo

Criar uma aplicação de benchmark mínima que desenhe formas simples em quantidades controladas.

Medir tempo por frame e frames por segundo, separando atualização lógica, desenho e apresentação.

Comparar diferentes resoluções, áreas de desenho, quantidades de Nodes e níveis de sobreposição.

Testar redraw completo versus redraw apenas de regiões alteradas (dirty regions), se tecnicamente viável.

Avaliar buffers, cópias de memória e custo das primitivas gráficas nativas.

Comparar execução no emulador com execução em hardware compatível, quando disponível.

Definir um orçamento de tempo por frame e registrar resultados reproduzíveis.

Evitar otimizações prematuras antes de identificar o gargalo.

## Questões de vídeo para roadmap

Qual é o caminho gráfico real utilizado pelo TempleOS e quais operações são mais caras?

Existe possibilidade prática de aceleração ou acesso mais eficiente ao framebuffer?

Como desenhar vídeo/animação com menor número de cópias?

Como separar taxa de atualização lógica da taxa de renderização?

Como tratar aplicações que atualizam em frequências diferentes?

# 21. Áudio — validação e roadmap

Confirmar quais capacidades de áudio estão disponíveis no ambiente alvo e no emulador.

Construir teste mínimo de saída de áudio antes de desenhar um mixer complexo.

Medir latência, estabilidade, interrupções e comportamento com reprodução contínua.

Definir formatos iniciais e estratégia de carregamento por ResourceManager.

Implementar AudioDevice e AudioPlayer mínimos antes de Mixer/AudioStream avançados.

Validar coexistência de múltiplas aplicações solicitando áudio.

# 22. Desenvolvimento e fluxo de compilação

A premissa de trabalho registrada é que o TempleOS permite carregar/compilar código durante a sessão, por meio de includes e execução no próprio ambiente, sem assumir um pipeline tradicional de build externo. O fluxo descrito é: editar arquivo, salvar, incluir/carregar e testar.

| **A VALIDAR  **Confirmar no ambiente e na versão efetivamente utilizada quais regras de include, recompilação, redefinição de símbolos e recarga se aplicam. Não presumir que toda alteração possa ser carregada sem reiniciar ou limpar estado. |
| --- |

O fluxo de desenvolvimento deve favorecer testes pequenos, exemplos independentes por módulo e uma aplicação de demonstração que sirva como integração contínua manual.

# 23. Roadmap proposto

| **Fase** | **Objetivo** | **Entregáveis / critérios de saída** |
| --- | --- | --- |
| 0 — Migração e inventário | Transferir contexto e identificar estado real. | Repositório/arquivos organizados; diretórios conferidos; lista de classes existentes; lacunas e decisões pendentes registradas. |
| 1 — Fundação Core | Consolidar contratos básicos. | Object, identificadores, flags, tipos geométricos e utilitários mínimos; exemplos de criação/liberação e testes. |
| 2 — Engine básica | Validar árvore de Nodes e ciclo de vida. | Node, relações parent/child/sibling, Update, eventos e Scene; testes de árvore e atualização. |
| 3 — Graphics mínimo | Validar desenho e medir desempenho. | Canvas/Renderer mínimos, primitivas, texto se suportado; benchmark com métricas reproduzíveis. |
| 4 — GUI e Layout | Construir controles e posicionamento. | Window, Button, Label, ImageView, layouts básicos, input e foco. |
| 5 — World | Integrar espaço global entre Scenes. | Transformações local/global, registro de janelas, política de participação, colisão/encaminhamento de eventos e demo entre duas janelas. |
| 6 — Resources e System | Formalizar recursos e serviços. | ResourceManager, loaders, cache, File/Directory, Timer, Logger e Settings conforme APIs confirmadas. |
| 7 — Audio | Validar e implementar áudio progressivamente. | Teste de dispositivo, player básico, mixer e streaming conforme capacidade do ambiente. |
| 8 — Network / ESP32 | Investigar conectividade externa. | Prova de conceito de transporte e gateway; protocolo documentado; erros, timeouts e reconexão. |
| 9 — Otimização e estabilidade | Consolidar desempenho e qualidade. | Benchmarks, perfis de memória, testes de stress, documentação e exemplos completos. |

As fases são uma ordem sugerida, não um compromisso de prazo. Algumas atividades podem ocorrer em paralelo, mas dependências fundamentais (Core, Engine e Graphics) devem ser estabilizadas antes de recursos avançados.

# 24. Plano de testes e demonstrações

| **Teste** | **O que comprova** |
| --- | --- |
| Core object test | Criação, identificação, flags e ciclo de vida de objetos. |
| Node tree test | Parent/child/sibling, inserção, remoção e travessia da árvore. |
| Scene test | Atualização independente de uma Scene. |
| Renderer benchmark | Custo de desenho por primitiva, por área e por quantidade de Nodes. |
| GUI interaction test | Mouse, teclado, foco, botão e despacho de eventos. |
| World crossing demo | Um objeto sai de uma janela e entra na área global, interagindo com outra Scene autorizada. |
| Resource test | Carregamento, cache, falhas e liberação de recursos. |
| Audio test | Reprodução estável e latência básica. |
| Network gateway test | Troca de mensagens com ESP32, caso a prova de conceito seja aprovada. |

Cada teste deve ter resultado observável, passos de reprodução e registro do ambiente: versão do TempleOS, emulador ou hardware, resolução, configuração e métricas.

# 25. Decisões em aberto e riscos

Inventário real do código: quais classes e módulos já existem, quais são protótipos e quais ainda são apenas planos.

Definição formal da relação entre Application, Window, Scene e World.

Definição de ownership e ciclo de vida dos Nodes, especialmente ao mover objetos entre Scenes.

Modelo de coordenadas, transformações, z-order e clipping.

Segurança e permissões para interação entre aplicações.

Estratégia de colisão compatível com baixo consumo de CPU/memória.

Desempenho gráfico real em hardware versus emulador.

Capacidades reais de áudio e de rede disponíveis no ambiente alvo.

Limitações do HolyC, do compilador e das APIs nativas utilizadas.

Compatibilidade e manutenção dos formatos de recursos.

# 26. Diretrizes para a migração para Cloud

O objetivo da migração é preservar continuidade de arquitetura e decisões, não declarar que o ambiente Cloud substitui o ambiente de execução TempleOS. O desenvolvimento assistido pode ocorrer no Cloud, mas a validação do código precisa continuar considerando o ambiente alvo.

Criar um espaço de projeto chamado PedroOS e usar este documento como contexto mestre inicial.

Adicionar o repositório e os arquivos reais do projeto ao ambiente de trabalho, mantendo a estrutura de diretórios.

Separar documentação de arquitetura, documentação de APIs, roadmap e código-fonte.

Manter um changelog de decisões: data, decisão, motivo, impacto e estado.

Não alterar contratos centrais sem registrar a mudança e avaliar dependências.

Quando o assistente sugerir uma classe ou módulo novo, indicar responsabilidade, dependências, arquivo previsto e estado (proposto/implementado).

Não inventar APIs do TempleOS/HolyC: conferir documentação ou testar no ambiente.

Ao concluir uma etapa, atualizar este documento ou produzir uma revisão numerada.

# 27. Instruções para o próximo assistente / chat

| **CONTEXTO DE CONTINUIDADE  **Você está dando continuidade ao projeto PedroOS. Leia este documento como mapa arquitetural e histórico de decisões, mas confira o repositório para saber o que está efetivamente implementado. |
| --- |

Preserve a filosofia de separação de responsabilidades e a arquitetura baseada em Object e Node.

Não confunda Scene com World: Scene representa a composição de uma aplicação; World coordena o espaço global e as interações autorizadas entre Scenes.

World é uma proposta arquitetural importante já discutida, mas sua posição exata na árvore de diretórios e seu contrato final ainda precisam ser integrados ao projeto.

Renderer é responsável pelo desenho; GUI e Window não chamam diretamente as primitivas gráficas do TempleOS.

Layout calcula geometria; Input captura e despacha eventos; Resources centraliza carregamento; Audio e Network permanecem subsistemas independentes.

Trate vídeo/frame rate como investigação técnica: o teste em máquina virtual levantou uma suspeita, não uma conclusão.

Priorize benchmarks simples e testes reproduzíveis antes de otimizações.

Diferencie sempre decisões confirmadas, propostas, hipóteses e código implementado.

Antes de criar diretórios ou renomear classes, compare com a estrutura real existente e evite duplicações.

# 28. Glossário resumido

| **Termo** | **Definição no contexto do PedroOS** |
| --- | --- |
| Object | Base comum dos objetos da SDK. |
| Node | Objeto da Engine organizado em árvore, com relações hierárquicas, estado e comportamento. |
| Scene | Composição lógica de uma aplicação, contendo Nodes e sua lógica interna. |
| World | Espaço global proposto para coordenar janelas/Scenes e interações autorizadas entre elas. |
| Window | Janela visual que hospeda ou apresenta uma Scene. |
| Canvas | Superfície/estrutura de desenho usada pelo Renderer. |
| Renderer | Subsistema que converte descrições visuais em operações gráficas. |
| EventDispatcher | Componente responsável por encaminhar eventos aos alvos adequados. |
| ResourceManager | Serviço central de carregamento e gestão de recursos. |
| Gateway ESP32 | Possível ponte futura entre o ambiente TempleOS e uma rede externa. |

# 29. Nota de versão e manutenção

Este documento é a versão inicial do Documento Mestre do PedroOS, consolidada em 22/11/2026 a partir da arquitetura fornecida e das decisões conceituais recuperadas das conversas do projeto. Deve evoluir junto com o código. Toda alteração relevante de arquitetura deve registrar o que mudou, por que mudou, quais módulos são afetados e se a decisão substitui uma definição anterior.

Próxima atualização recomendada: após importar o repositório/estrutura atual, preencher um inventário por arquivo e marcar cada classe como inexistente, protótipo, implementada ou validada.

PedroOS • Arquitetura, implementação e roadmap