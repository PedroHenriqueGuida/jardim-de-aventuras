# Placar online da Nave Espacial

O placar funciona em dois níveis:

- **Local** (sempre): os 10 melhores deste aparelho ficam em `PedroSettings` (`nave/placar_local`).
- **Online** (quando configurado): banco Postgres no Supabase, lido e gravado pelo jogo via REST (`scripts/core/pedro_placar.gd`).

## O que conta como pontuação

Uma **partida** começa em "Iniciar missões" (ou ao escolher uma fase) e soma os pontos de todas as fases vencidas em sequência. Ela vai para o placar quando:
- dá fim de jogo,
- termina a última fase,
- o jogador sai da missão no meio (Esc / "Sair da missão").

"Tentar de novo" depois do fim de jogo começa uma partida nova.

**Jogando em grupo** (Jogar junto): cada um manda para o placar os **seus** pontos (o que ele
derrubou e pegou, mais os bônus de combo), com o seu nome — não a soma da equipe. O total da
equipe aparece na tela ("Você X • Equipe Y") e no placar da equipe do fim de cada fase.

## Ligar o placar online (uma vez)

1. Crie uma conta grátis em https://supabase.com e um projeto novo (região: Europa, ex. Frankfurt).
2. No projeto, abra **SQL Editor**, cole todo o conteúdo de `docs/placar_supabase.sql` e clique em **Run**.
3. Em **Project Settings → API** copie:
   - **Project URL** (`https://xxxx.supabase.co`)
   - a chave **anon public**
4. Coloque os dois em `SUPABASE_URL` e `SUPABASE_KEY` no topo de `scripts/core/pedro_placar.gd` e publique uma versão nova.

A chave **anon** é pública de propósito (vai dentro do jogo). As regras do SQL (RLS) só deixam essa chave **ler** e **inserir**; editar e apagar só pelo painel do Supabase. Um gatilho limita a 30 envios por minuto, e as colunas têm limites (nome até 12 letras, pontos até 500 mil).

**Nunca** coloque no jogo a chave `service_role`.

## Limpar pontuação falsa

No painel: **Table Editor → placar**, selecione a linha e apague.
