# Nave Espacial na Google Play

App separado do PedroOS, só com o jogo de nave:

- package `io.github.pedrohenriqueguida.nave`, nome "Nave Espacial";
- AAB, target API 36, só arm64.

A versão acompanha a do PedroOS (mesmo código e mesmo nome). Para gerar:

```
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=...  _USER=...  _PASSWORD=...
tools/exportar_play.sh <godot>
```

Sai em `build/play/NaveEspacial.aab`. Antes de exportar, rode o teste `tests/test_edicao_play.gd`.

## O que muda na edição Play (`PedroEdition.play()`, recurso `nave_play`)

| PedroOS | Nave da Play | Por quê |
|---|---|---|
| desktop, ícones, barra de tarefas, abertura | a Nave abre direto em tela cheia; fechar a Nave fecha o app | é um jogo, não um sistema |
| PedroUpdate baixa e instala APK | não existe | a Play proíbe o app se atualizar fora dela |
| grupos de fases baixados da PedroStore | vêm dentro do app e se instalam sozinhos; grupo novo = atualização na Play | a Play proíbe baixar código de fora |
| falas: rápidas e texto livre | só falas rápidas, marcas e presentes; texto livre de outros jogadores também é descartado | evita conteúdo gerado por usuário sem moderação |
| nome do piloto livre | palavrões viram "Piloto" (também no placar online e nas salas) | idem |

Para testar no PC sem exportar: `-- --edicao-play` na linha de comando.

## Assinatura

- Chave de upload: a mesma do PedroOS (`pedroos-release.keystore`, alias `pedroos`).
- Na Play, ative o **Play App Signing**: a Google guarda a chave do app e você só usa a de upload.
- Se perder a chave de upload, dá para pedir a troca no Console.
- **Guarde uma cópia do keystore e da senha fora deste ambiente.**

## Passo a passo no Play Console

1. Criar app: nome "Nave Espacial", Jogo, Gratuito.
2. **Teste fechado**: criar a faixa e enviar `NaveEspacial.aab`.
   - Testers: uma lista de e-mails ou um Google Group.
   - Depois que a Google aprovar a versão, aparece o link de inscrição.
3. Ficha da loja (textos abaixo). Imagens em `docs/play/`:
   - ícone 512×512;
   - destaque 1024×500;
   - telas (o mínimo são 2).
4. Conteúdo do app:
   - **Política de privacidade:** https://pedrohenriqueguida.github.io/PedroStore/nave/privacidade.html
   - **Anúncios:** não.
   - **Acesso ao app:** tudo liberado, sem login.
   - **Classificação de conteúdo:** questionário IARC.
     - Violência: tiros em alienígenas, desenho, sem sangue.
     - Usuários interagem: sim, só com frases prontas.
     - Compras: não.
   - **Público-alvo:** recomendado **13+**. Se incluir menores de 13, entram as regras de Famílias, que são bem mais rígidas.
   - **Segurança dos dados:**
     - Coleta: "Informações pessoais > Outras (apelido)" e "Atividade no app > Outros conteúdos gerados (pontuação)".
     - Finalidade: funcionalidade do app.
     - Compartilhamento: não.
     - Criptografia em trânsito: sim.
     - Pedido de exclusão: pelo link da política.
5. Depois de **12 testers por 14 dias seguidos** (contas pessoais criadas depois de 13/11/2023): pedir acesso à produção no Painel.

## Textos da ficha

**Descrição curta (até 80):**
Defenda a galáxia de ondas de alienígenas, sozinho ou com até 7 amigos.

**Descrição completa:**
Pilote sua nave e enfrente ondas de alienígenas em fases cheias de cor, cada uma com um chefão no final.

• Fases em dois grupos, de pântanos de gosma a cidades neon
• Power-ups, bombas, escudos e combos
• Jogue junto: até 8 naves no mesmo Wi-Fi ou pela internet
• Em grupo, cada um tem suas vidas, armas e pontos. Quem cai vira fantasma e um amigo pode trazer de volta
• Falas rápidas, marcar um lugar e dar power-up ao amigo
• Placar online dos melhores pilotos
• Controle por toque: arraste o dedo para pilotar, a nave mira sozinha

Sem anúncios e sem cadastro.

## Convite para os testers

> Oi! Estou lançando meu jogo **Nave Espacial** na Google Play e preciso de testers por 14 dias. É só:
> 1. Me mandar o e-mail da sua conta Google (a do celular).
> 2. Quando eu avisar, abrir o link de inscrição no celular e tocar em "Tornar-se testador".
> 3. Instalar pela Play Store e jogar de vez em quando.
>
> Importante: **não saia do teste nem desinstale antes de 14 dias**, senão a contagem recomeça para mim. Dá para jogar junto comigo pela internet no botão "Jogar junto". Valeu!

## Antes de pedir acesso à produção (pendências)

- [ ] **Motor do Godot enxuto, para diminuir o app.**
  - Hoje o app tem 81 MB instalado (31 MB de download), e 71 MB disso são o `libgodot_android.so` completo.
  - Compilar um template de exportação Android só com o que a Nave usa:
    - `disable_3d=yes`;
    - física 3D, navegação, vídeo, XR e OpenXR desligados;
    - `optimize=size`, LTO;
    - um perfil de build (`.build`) gerado pelo editor ("Detectar do projeto").
  - Meta: 40–50 MB instalado.
  - Testar o jogo inteiro com o template novo: missões, Jogar junto (WebRTC), placar e sons.
- [ ] Trocar as capturas da ficha por telas tiradas no celular.
- [ ] E-mail de contato próprio na política de privacidade (hoje aponta para as issues da PedroStore).
