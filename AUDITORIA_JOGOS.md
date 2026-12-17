# Auditoria completa dos 25 jogos — Turmora

> Auditoria de código feita pelo Muse em 2026-12-17, sobre a `main` no
> commit `a4a108b` (versão 2.2.0+19), a pedido do Cainã. Critérios: jogos
> completos, complexos por dentro mas de fácil entendimento; cada jogo com
> estilo artístico próprio e vídeos/animações/imagens nesse estilo (capa,
> cenas, transições, fundos); app moderno com motion graphics e
> microinterações; multiplayer cada um no seu celular via QR code do
> anfitrião na Wi-Fi, com página própria de instalação servida pelo
> anfitrião; regras sólidas e divertidas (equilíbrio, tempos, pontuação
> justa, vitória clara, reconexão, jogar de novo, visão secreta por
> jogador). Fora do catálogo, como manda a direção: Eu nunca, Verdade ou
> desafio e clichês meio adultos — confirmado: nenhum dos 25 é desse tipo.
>
> Método: leitura do catálogo (`lib/ui/catalog_screen.dart`), dos guias
> (`lib/ui/game_guide.dart`), dos motores (`lib/game/`), dos adaptadores
> multiplayer (`lib/multiplayer/`), das telas (`lib/ui/`), dos assets e dos
> testes. Notas de 0 a 5 por dimensão. `flutter analyze` limpo e 156 testes
> passando no estado auditado. Limitações no fim do documento.

## Resumo executivo

O Turmora já é uma plataforma de verdade: sala autoritativa no celular do
anfitrião, QR de instalação (`/install` + APK `/download`) separado do QR de
entrada (`/join`), lobby com prontidão, reconexão por token, visão secreta
por jogador validada nos adaptadores e 25 jogos jogáveis de ponta a ponta.
Isso é a parte difícil — e ela está feita.

O que separa o estado atual da direção do Cainã são quatro lacunas
transversais, nesta ordem:

1. **Mídia e motion só existem em 1 dos 25 jogos.** Só *Última palavra da
   frase* tem vídeos (5), capa e fundo próprios. Os outros 24 têm pôster
   desenhado em código (`CustomPainter`) no catálogo e telas funcionais
   quase sem animação: as telas de festa/dupla/grupo têm praticamente zero
   `Animated*`, e os vídeos antigos da Mansão (`assets/videos/*.mp4`) só são
   usados pelo jogo retirado do catálogo. A regra "vídeos, animações e
   imagens em todos os jogos, cada um no seu estilo" está cumprida em 4%
   do catálogo.
2. **Quase nenhum jogo tem relógio.** Só *Última palavra* tem cronômetro de
   fase. Nos outros 19 multiplayer, quem desconecta, demora ou abandona
   trava a partida para todos (a fase só avança quando todos agem ou quando
   chega a vez de quem sumiu). Não há timeout, avanço forçado pelo
   anfitrião nem substituição por robô fora da Última palavra. Nomes como
   "Relâmpago" e guias que prometem "acertar rápido vale mais" não têm
   correspondência no motor.
3. **"Jogar de novo" falta em 10 dos 20 multiplayer** (Cidade Dorme,
   Telefone Desenhado e os 8 do `board_games_adapter.dart`: Rastro Sombrio,
   Territórios, Mansão 13, Perfil Secreto, Império Urbano, A Grande
   Expedição, Quiz Clássico e Forca Cooperativa). Terminou, a turma
   precisa sair e criar outra sala. Para festa, isso quebra o ritmo.
4. **Bancos de conteúdo pequenos e fixos** em vários jogos (Sintonia: 6
   perguntas sempre na mesma ordem; Duelo de Pistas: 16 palavras; Mímica:
   18 cartas; Quiz em Equipe: 12 perguntas; Infiltrado: 20 pares). Uma
   noite de festa esgota o conteúdo e a segunda partida repete.

Além disso, há **incoerências guia × regras reais** em pelo menos 8 jogos
(detalhadas por jogo): o guia promete tempo real no Desenho, velocidade no
Quiz/Mímica, decisão coletiva na Expedição, "fé" no Conselho de Ferro etc.
E um **vazamento de segredo** no Rastro Sombrio (o nome de quem está
jogando revela quem é o fugitivo).

## Inventário

| # | Jogo | Modo | Jogadores | Motor/adaptador | Tela | Mídia própria |
|---|------|------|-----------|-----------------|------|---------------|
| 1 | Cidade Dorme | Multi | 4–12 | `simple_engine.dart` + `cidade_dorme_adapter.dart` | `party_game_screens.dart` | Pôster pintado |
| 2 | Última palavra da frase | Multi | 3–12 | `complete_frase_engine.dart` + adapter | `complete_frase_screen.dart` | 5 vídeos, capa, fundo |
| 3 | Sintonia | Multi | 2–8 | `dupla_games_adapter.dart` | `dupla_game_screens.dart` | Pôster pintado |
| 4 | Duelo de Pistas | Multi | 2–8 | `dupla_games_adapter.dart` | `dupla_game_screens.dart` | Pôster pintado |
| 5 | Quiz em Equipe | Multi (+solo) | 2–12 | `group_games_adapter.dart` | `group_game_screens.dart` | Pôster (= Quiz Clássico) |
| 6 | Quiz Clássico | Multi (+solo) | 2–8 | `board_games_adapter.dart` + `quiz_content.dart` (80 perguntas) | `board_games_screen.dart` | Pôster (= Quiz em Equipe) |
| 7 | Forca Cooperativa | Multi (+solo) | 2–8 | `board_games_adapter.dart` + `word_content.dart` (40 palavras) | `board_games_screen.dart` | Pôster genérico kind 6 |
| 8 | Mímica Relâmpago | Multi | 2–12 | `group_games_adapter.dart` (18 cartas) | `group_game_screens.dart` | Pôster pintado |
| 9 | Stop da Turma | Multi | 2–12 | `group_games_adapter.dart` | `group_game_screens.dart` | Pôster pintado |
| 10 | Desenho Relâmpago | Multi | 2–12 | `drawing_games_adapter.dart` (24 cartas) | `group_game_screens.dart` | Pôster pintado |
| 11 | Telefone Desenhado | Multi | 3–12 | `drawing_games_adapter.dart` | `group_game_screens.dart` | Pôster pintado |
| 12 | Infiltrado | Multi | 4–12 | `party_adapters.dart` (20 pares) | `party_game_screens.dart` | Pôster pintado |
| 13 | Contagem Silenciosa | Multi | 2–12 | `party_adapters.dart` | `party_game_screens.dart` | Pôster pintado |
| 14 | História em Cadeia | Multi | 3–12 | `party_adapters.dart` | `party_game_screens.dart` | Pôster pintado |
| 15 | Rastro Sombrio | Multi | 2–6 | `board_games_adapter.dart` | `board_games_screen.dart` | Pôster genérico kind 0 |
| 16 | Territórios | Multi | 2–5 | `board_games_adapter.dart` | `board_games_screen.dart` | Pôster genérico kind 1 |
| 17 | Mansão 13 | Multi | 3–6 | `board_games_adapter.dart` | `board_games_screen.dart` | Pôster genérico kind 2 |
| 18 | Perfil Secreto | Multi (+solo) | 2–8 | `board_games_adapter.dart` (35 cartas × 20 pistas) | `board_games_screen.dart` | Pôster genérico kind 3 + fotos remotas Unsplash |
| 19 | Império Urbano | Multi | 2–6 | `board_games_adapter.dart` | `board_games_screen.dart` | Pôster genérico kind 4 |
| 20 | A Grande Expedição | Multi | 2–6 | `board_games_adapter.dart` | `board_games_screen.dart` | Pôster genérico kind 5 |
| 21 | Crônicas de Valedorn | Solo | 1 | estado na própria tela | `solo_classics_screen.dart` | Pintura em código (battle painter) |
| 22 | Memória | Solo | 1 | estado na própria tela | `solo_classics_screen.dart` | Pôster reaproveitado do Stop |
| 23 | Dossiê Véspera | Solo | 1 | `solo_campaign_engines.dart` | `solo_games_screen.dart` | — |
| 24 | Linha de Ruptura | Solo | 1 | `solo_campaign_engines.dart` | `solo_games_screen.dart` | — |
| 25 | Conselho de Ferro | Solo | 1 | `solo_campaign_engines.dart` | `solo_games_screen.dart` | — |

Fora do catálogo, mas ainda no código: o jogo de investigação antigo
(`engine.dart`, `screens.dart`, `simple_mode.dart`, vídeos da Mansão,
`capa.webp`, retratos) e telas solo reaproveitadas (Quiz, Forca/Palavra
Oculta e Perfil têm modo solo acessível pelo seletor de modo do pôster).

## Tabela-resumo (notas 0–5)

Dimensões: **Regras** (completude/casos extremos), **Diversão** (equilíbrio,
ritmo, replay), **Arte/Mídia** (estilo próprio, capa/cenas/vídeos/fundos),
**Motion** (animações/efeitos/transições dentro do jogo), **Guia**
(facilidade de entendimento e coerência guia × regras).

| Jogo | Regras | Diversão | Arte/Mídia | Motion | Guia | Média |
|------|-------:|---------:|-----------:|-------:|-----:|------:|
| Cidade Dorme | 4 | 4 | 2 | 1 | 3 | 2,8 |
| Última palavra da frase | 5 | 5 | 5 | 4 | 5 | 4,8 |
| Sintonia | 3 | 2 | 2 | 1 | 3 | 2,2 |
| Duelo de Pistas | 3 | 3 | 2 | 1 | 4 | 2,6 |
| Quiz em Equipe | 3 | 3 | 2 | 1 | 3 | 2,4 |
| Quiz Clássico | 4 | 3 | 2 | 1 | 3 | 2,6 |
| Forca Cooperativa | 3 | 3 | 2 | 1 | 4 | 2,6 |
| Mímica Relâmpago | 3 | 4 | 2 | 1 | 3 | 2,6 |
| Stop da Turma | 4 | 4 | 2 | 1 | 4 | 3,0 |
| Desenho Relâmpago | 3 | 4 | 2 | 2 | 2 | 2,6 |
| Telefone Desenhado | 3 | 3 | 2 | 1 | 2 | 2,2 |
| Infiltrado | 4 | 4 | 2 | 1 | 4 | 3,0 |
| Contagem Silenciosa | 3 | 3 | 2 | 1 | 4 | 2,6 |
| História em Cadeia | 3 | 3 | 2 | 1 | 3 | 2,4 |
| Rastro Sombrio | 3 | 3 | 2 | 2 | 3 | 2,6 |
| Territórios | 4 | 3 | 2 | 2 | 3 | 2,8 |
| Mansão 13 | 4 | 4 | 2 | 2 | 4 | 3,2 |
| Perfil Secreto | 4 | 4 | 3 | 2 | 4 | 3,4 |
| Império Urbano | 4 | 3 | 2 | 2 | 3 | 2,8 |
| A Grande Expedição | 3 | 3 | 2 | 1 | 3 | 2,4 |
| Crônicas de Valedorn | 3 | 3 | 3 | 3 | 3 | 3,0 |
| Memória | 3 | 2 | 2 | 2 | 5 | 2,8 |
| Dossiê Véspera | 4 | 4 | 1 | 1 | 4 | 2,8 |
| Linha de Ruptura | 4 | 3 | 1 | 1 | 4 | 2,6 |
| Conselho de Ferro | 4 | 3 | 1 | 1 | 3 | 2,4 |
| **Média do catálogo** | **3,5** | **3,3** | **2,1** | **1,5** | **3,5** | **2,8** |

Leitura: regras e guias estão razoáveis (3,5); arte/mídia (2,1) e motion
(1,5) são o gargalo frente à direção do Cainã. Nenhum jogo está quebrado;
vários estão "corretos, mas sem alma" — funcionam como formulário, não como
festa.

## Achados transversais do app

### Catálogo
- 25 pôsteres em rolagem única, sem busca, filtro por jogadores/duração ou
  seção "para agora" (ex.: filtrar pelo tamanho da turma presente). Com 25
  jogos, achar o certo na festa vira rolagem longa.
- Entrada dos pôsteres animada (subida+fade), microinteração de escala ao
  tocar e guia "Como jogar" em cada pôster (2.2.0) — bom. Mas o pôster é
  pintura em código, não capa ilustrada; vários reaproveitam o mesmo
  desenho: Quiz em Equipe = Quiz Clássico (mesmo painter e mesmas cores),
  Memória usa o painter do Stop, os 7 jogos de tabuleiro e 3 solo usam o
  `_BoardGameScenePainter` genérico (kinds 0–6), Crônicas reusa o kind 0 do
  Rastro e Dossiê o kind 2 da Mansão 13. "Cada jogo com estilo próprio"
  hoje é, em boa parte, troca de paleta.
- Sem placar geral da noite, sem cadastro de jogadores reaproveitável entre
  jogos (nome é digitado por sala; só fica salvo no aparelho), sem histórico
  de vencedores. Era direção registrada do Cainã e continua ausente.

### Sala, instalação e reconexão
- Pontos fortes: anfitrião autoritativo, visão por jogador (segredo não
  viaja para quem não deve), QR `/install` × `/join` separados, página e APK
  servidos pelo anfitrião (offline), lobby com "estou pronto", reconexão por
  token com ping de 15s, código de sala como alternativa ao QR.
- **Sem timeout de fase nem avanço forçado** (exceto Última palavra): um
  celular que dorme, sai do Wi-Fi ou é abandonado congela 19 dos 20 jogos
  multiplayer. A reconexão existe, mas se a pessoa não voltar, a festa para.
- **Anfitrião é ponto único de falha**: `Room.disconnect` ignora o
  anfitrião; se o celular dele cair/fechar o app, não há migração de
  anfitrião nem retomada da partida. Aceitável para festa, mas precisa ser
  decisão consciente e comunicada na tela.
- **Sem "jogar de novo" em 10 multiplayer** (listados no resumo): a sala
  morre no fim e todos precisam reentrar — justamente o momento em que a
  turma quer revanche imediata.
- Atualização do app consulta o GitHub (online) — convive com a instalação
  offline, mas vale deixar claro na tela que são caminhos diferentes.
- Perfil Secreto carrega fotos de `images.unsplash.com`: exige internet no
  meio de um jogo pensado para Wi-Fi local sem internet, e levanta questão
  de licença/atribuição. Trocar por arte própria embutida.

### Motion, som e sensação
- Motion de verdade só no catálogo, no guia e na Última palavra (cascata de
  cards, contagem pulsante, confetes, pódio que cresce, vídeos de fase).
  Nas demais telas: trocas de fase secas, sem revelação animada, sem pódio,
  sem contagem regressiva, sem microinteração de botão consistente.
- Sem som em nenhum jogo do catálogo e háptica só no modo simples antigo
  (`simple_mode.dart`) e no jogo retirado. Festa pede som/háptica nos
  momentos-chave (acerto, eliminação, vitória) — com opção de silenciar.
- Sem tela de pódio/celebração padronizada: cada jogo termina do seu jeito,
  vários só com texto de resultado.

### Conteúdo
- Bancos pequenos (ver resumo) e, em alguns, ordem fixa sem embaralhar
  (Sintonia). Replay de uma noite inteira exige bancos 5–10× maiores ou
  geração procedural.
- Normalização de texto (acentos) duplicada em pelo menos 5 adaptadores,
  com coberturas diferentes — palpites equivalentes podem ser aceitos num
  jogo e recusados noutro. Extrair utilitário único com sinônimos.

## Jogo a jogo

### 1. Cidade Dorme (4–12) — média 2,8
- **Regras (evidência):** motor sólido (`simple_engine.dart`): papéis por
  tamanho de grupo (ladrões 1/2/3; detetive e guardião dobram com 10+;
  vidente 6+, caçador 8+), noite simultânea validada, guardião não repete
  alvo, vidente 1×, caçador retalia, vitória por eliminação/paridade,
  visão privada com aliados só para ladrões. Votação por pluralidade: 1 voto
  basta se não houver empate no topo — em grupo grande isso expulsa por
  minoria, o que pode parecer injusto (o motor complexo usava maioria
  absoluta; aqui foi escolha deliberada, mas vale testar em festa).
- **Equilíbrio/diversão:** com 4 jogadores (1 ladrão, detetive, guardião, 1
  cidadão) a partida é muito volátil; só o primeiro ladrão registra o ataque
  (os outros ladrões esperam sem agir — no celular de cada um, isso é tempo
  morto e pode entregar quem é ladrão pelo comportamento). Guardião não pode
  proteger a si mesmo (alvos excluem o próprio ator) — decisão não
  comunicada. Sem cronômetro de discussão/noite: a fase espera todo mundo.
- **Arte/motion/mídia:** pôster noturno bonito no catálogo, mas a tela do
  jogo (`CidadeDormeView`) não tem animação nem usa os vídeos de
  noite/manhã que já existem nos assets. É o jogo-símbolo da festa e deveria
  ser o mais cinematográfico (anoitecer, amanhecer, eliminação).
- **Guia × regras:** guia fala "lobos" e "médico"; o jogo usa "ladrões" e
  "guardião", e omite vidente e caçador. Corrigir nomenclatura e papéis.
- **Refinamentos:** vídeos/cenas noite-dia-eliminação no estilo próprio;
  cronômetros configuráveis (noite/discussão/votação) com avanço forçado;
  todos os ladrões votam na vítima (maioria/primeiro confirmado); jogar de
  novo na mesma sala; tela de fim com revelação animada de papéis; guia
  corrigido; avaliar maioria mínima na votação em grupos grandes.

### 2. Última palavra da frase (3–12) — média 4,8
- **Regras:** o jogo mais completo do catálogo e referência de padrão:
  motor puro com relógio injetado, fases cronometradas (escrita 60s, voto
  30s, resultados 15s, configurável), respostas anônimas embaralhadas, sem
  voto na própria, 100/voto + bônus 50 com empate dividindo, Robô substitui
  quem não responde (resolve desconexão), avanço forçado do anfitrião,
  jogar de novo, ~132 frases em 6 categorias sem repetição na partida,
  serialização completa.
- **Equilíbrio/diversão:** vários ausentes viram várias respostas do mesmo
  Robô somando num placar só — ele pode vencer com folga em turma distraída
  (engraçado uma vez, frustrante se repetir). Resultados avançam sozinhos em
  15s, pouco para ler 12 respostas e rir.
- **Arte/motion/mídia:** único com o pacote completo: 5 vídeos, capa, fundo,
  cartazes tipográficos, cascatas, confetes, pódio. É o modelo a replicar.
- **Guia:** coerente.
- **Refinamentos:** renomear "Robô da Mansão" para algo da Turmora; placar do
  robô por resposta ou teto; botão "continuar" nos resultados além do tempo;
  categorias escolhíveis; prêmio de "adivinhou o autor" como modo opcional.

### 3. Sintonia (2–8) — média 2,2
- **Regras:** 6 perguntas fixas, sempre na mesma ordem, sem embaralhar;
  ponto para quem escolhe igual a pelo menos outro. Funciona, mas uma
  partida esgota o jogo para sempre (mesmas perguntas, mesmas opções).
- **Equilíbrio/diversão:** pensado para dupla, aceita até 8 sem mudar a
  lógica: com 8 pessoas e 4 opções, quase sempre alguém combina — o placar
  perde sentido. Sem relógio, sem níveis de sintonia com graça, resultado
  final é uma frase seca. Bug menor: `partnerName` devolve o id, não o nome;
  "parceiro" é só o primeiro outro jogador da lista.
- **Arte/motion/mídia:** pôster próprio; tela sem animação, revelação seca.
- **Guia × regras:** guia fala em dupla ("responder igual ao parceiro");
  catálogo anuncia 2–8. Alinhar.
- **Refinamentos:** banco grande de perguntas embaralhadas por categoria
  (casal, amigos, família), modo dupla × grupo com pontuação distinta,
  revelação animada das escolhas, termômetro de sintonia com títulos
  engraçados, vídeo/cena de abertura no estilo (ondas que se encontram).

### 4. Duelo de Pistas (2–8) — média 2,6
- **Regras:** 8 rodadas, quem dá pista alterna, 3 tentativas por
  palpiteiro, pista não pode conter a palavra, categoria visível. Banco de
  só 16 palavras.
- **Equilíbrio/diversão:** incentivo torto — se ninguém acerta, quem deu a
  pista ganha +2 (mais que os +1 de quando acertam): pista obscura rende
  mais que pista boa. Sem relógio; sem segunda pista; empate final sem
  desempate nem vencedor declarado além do placar.
- **Arte/motion/mídia:** pôster próprio; tela estática.
- **Guia:** coerente ("quem acerta com menos tentativas pontua mais" é só
  parcialmente verdade: vale 2 para o primeiro que acertar, sem gradação).
- **Refinamentos:** corrigir incentivo (pista boa ≥ pista obscura), banco
  10× maior com dificuldades, segunda pista opcional custando ponto,
  cronômetro, revelação animada, mídia própria (detetive de palavras).

### 5. Quiz em Equipe (2–12) — média 2,4
- **Regras:** 8 rodadas de um banco de 12 perguntas; equipes Sol/Lua pela
  ordem de entrada (par/ímpar) — ninguém escolhe equipe e grupo ímpar fica
  desequilibrado. Primeiro acerto da equipe trava o ponto da rodada.
- **Equilíbrio/diversão:** sem cronômetro, apesar de o guia dizer "certo e
  rápido" e "velocidade conta": na prática, quem pensa mais tempo leva
  vantagem e a rodada espera todos responderem. Empate final sem desempate.
  Banco esgota em duas partidas.
- **Arte/motion/mídia:** pôster e cores idênticos aos do Quiz Clássico —
  os dois quizzes se confundem no catálogo. Tela sem motion de programa de
  auditório.
- **Guia × regras:** velocidade não conta; "chutar errado entrega a rodada"
  também não (o colega ainda pode acertar).
- **Refinamentos:** cronômetro com bônus de velocidade real, escolha/sorteio
  de equipes equilibradas, banco compartilhado com o Quiz Clássico (80
  perguntas) e categorias, identidade visual distinta (auditório × clássico),
  desempate, vídeos de abertura/revelação.

### 6. Quiz Clássico (2–8) — média 2,6
- **Regras:** 10 perguntas sorteadas do banco de 80 (10 categorias × 8),
  correção só quando todos respondem, sequência de acertos dá bônus
  (100 + até 75), fato curioso na revelação. Sem jogar de novo; só o
  anfitrião avança a rodada.
- **Equilíbrio/diversão:** guia promete "acertos rápidos valem mais", mas
  não há relógio nem bônus de velocidade — quem responde por último, depois
  de ouvir a turma, leva vantagem. Categorias podem vir repetidas e
  desbalanceadas no sorteio; posição da resposta certa não é embaralhada.
- **Arte/motion/mídia:** mesmo pôster do Quiz em Equipe; tela funcional sem
  celebração de acerto/pódio.
- **Refinamentos:** cronômetro + pontos por velocidade, embaralhar
  alternativas, equilibrar categorias, jogar de novo, pódio animado,
  identidade própria com vídeos de auditório.

### 7. Forca Cooperativa (2–8) — média 2,6
- **Regras:** uma palavra por partida, 8 erros da equipe, turnos alternados
  de letra, dica e categoria visíveis, pontos por ocorrência da letra.
  Banco de 40 palavras (várias longas/difíceis: INTEROPERABILIDADE,
  ELETROMAGNETISMO).
- **Equilíbrio/diversão:** partida única e curta; sem rodadas, sem jogar de
  novo, sem dificuldade escolhível. Com dica explícita, palavras curtas
  ficam fáceis demais; as longas, frustrantes. Placar individual num jogo
  cooperativo gera competição escondida (pode ser graça ou ruído).
- **Guia:** coerente ("oito tentativas"), mas "a equipe divide as letras"
  sugere simultaneidade; é um por vez.
- **Refinamentos:** série de palavras com placar da equipe, dificuldades,
  desenho da forca animado (ou tema próprio sem enforcamento), jogar de
  novo, mídia de papel pautado/giz.

### 8. Mímica Relâmpago (2–12) — média 2,6
- **Regras:** ator alterna, 18 cartas, 2 palpites por pessoa, palavra só no
  celular do ator. Rodadas = número de jogadores (todos atuam uma vez).
- **Equilíbrio/diversão:** "Relâmpago" sem relógio: a mímica dura até
  esgotarem os palpites. Ator ganha +2 se ninguém acertar (incentivo a
  mimar mal/confuso) contra +1 se acertarem. Palpite precisa ser exato
  (normalizado): "escovar dente" não vale para "escovar os dentes" — sem
  sinônimos nem aceite manual do ator. Banco pequeno.
- **Guia × regras:** "acertar rápido vale mais" não existe no motor.
- **Refinamentos:** cronômetro de atuação com pontos por velocidade,
  corrigir incentivo do ator, aceite de sinônimo/variação (ou botão "quase!
  aceitar"), banco grande por categoria/dificuldade, cena de palco com
  cortina/vídeo, som de sino/buzina.

### 9. Stop da Turma (2–12) — média 3,0
- **Regras:** 5 categorias fixas, 5 rodadas, 19 letras, rascunho sincronizado
  (quem para congela o rascunho de todos — boa solução), 10 pontos resposta
  única / 5 repetida, STOP exige todas as categorias preenchidas.
- **Equilíbrio/diversão:** STOP não exige respostas válidas (pode parar com
  lixo preenchido para travar os outros); sem validação de palavra real,
  plural/artigo contam como respostas diferentes; letra pode repetir entre
  rodadas; sem cronômetro máximo — se ninguém parar, a rodada não acaba.
  Categorias fixas cansam; clássico pede categorias sorteadas/customizáveis.
- **Arte/motion/mídia:** pôster de papel pautado; tela sem a tensão visual do
  STOP (sem contagem, sem carimbo animado).
- **Guia:** coerente.
- **Refinamentos:** validar mínimo (letra certa para poder parar), tempo
  máximo por rodada, categorias sorteáveis e pacotes temáticos, revisão/
  contestação de respostas pela turma, carimbo STOP animado + som, mídia de
  caderno pautado com vídeos curtos.

### 10. Desenho Relâmpago (2–12) — média 2,6
- **Regras:** desenhista alterna, 24 cartas, traços vetoriais normalizados
  (limites sãos: 40 traços/700 pontos), 3 palpites por pessoa.
- **Equilíbrio/diversão:** não é em tempo real: desenha, envia, depois
  palpitam — perde a graça clássica de adivinhar enquanto surge. Sem
  relógio; desenhista ganha +2 se ninguém acertar (incentivo torto, igual à
  Mímica). Palpite exato sem sinônimos.
- **Guia × regras:** guia promete "desenho aparece em tempo real" e
  "palpites enquanto o desenho surge" — falso hoje. Corrigir guia ou,
  melhor, implementar o tempo real.
- **Refinamentos:** transmissão de traços ao vivo com palpites simultâneos e
  cronômetro, pontos por velocidade, corrigir incentivo, banco maior,
  ferramentas de desenho (cores/espessuras já existem no protocolo),
  aquarela/caderno de esboços como arte com vídeos.

### 11. Telefone Desenhado (3–12) — média 2,2
- **Regras:** cadeia única sequencial de 2×N etapas (frase → desenho →
  interpretação…), cada um só vê a etapa anterior, revelação completa no fim.
  Sem jogar de novo, sem relógio.
- **Equilíbrio/diversão:** o desenho clássico do gênero é cadeias paralelas
  (todos jogam ao mesmo tempo); aqui, com 12 pessoas, são 24 etapas em fila
  e 11 pessoas esperando em cada uma — o jogo mais lento do catálogo.
- **Guia × regras:** guia diz "cada pessoa escreve uma frase inicial" —
  falso: só a primeira escreve; os demais alternam desenho/interpretação.
- **Refinamentos:** cadeias paralelas (um álbum por jogador circulando),
  cronômetro por etapa, revelação animada álbum a álbum com reação/voto na
  transformação mais absurda, jogar de novo, mídia própria.

### 12. Infiltrado (4–12) — média 3,0
- **Regras:** palavra do grupo × palavra próxima, pistas simultâneas,
  votação com empate sem eliminação, infiltrado eliminado tem chance final
  de adivinhar, teto de 5 rodadas, vitória do infiltrado se sobrarem 2.
  20 pares de palavras. Jogar de novo existe.
- **Equilíbrio/diversão:** o infiltrado sabe que é infiltrado (`isInfiltrator`
  na própria visão) — é uma escolha de design (blefe consciente), mas o guia
  não deixa isso claro e parte da graça clássica é a dúvida. Pista pode
  conter a palavra como parte de outra (só igualdade exata é barrada). Sem
  relógio de pista/votação; sem placar acumulado entre partidas.
- **Arte/motion/mídia:** pôster noir; tela sem tensão visual (sem revelação
  dramática do infiltrado).
- **Refinamentos:** banco de pares muito maior com categorias, modo
  "infiltrado não sabe" opcional, cronômetros, revelação cinematográfica,
  placar da noite, vídeos noir.

### 13. Contagem Silenciosa (2–12) — média 2,6
- **Regras:** alvo = 3× jogadores, mesma pessoa não conta duas seguidas,
  erro zera e conta falha, falhas ilimitadas, jogar de novo existe.
- **Equilíbrio/diversão:** "colisão" é detectada pela ordem de chegada ao
  servidor — dois toques quase simultâneos viram um acerto e um erro que
  zera tudo, o que pode parecer injusto sem janela de simultaneidade
  visível. Duas pessoas podem alternar sozinhas e carregar o grupo (sem
  exigir participação de todos). Sem níveis, tempo ou placar: acertou uma
  vez, acabou o desafio.
- **Arte/motion/mídia:** pôster próprio; tela mínima sem pulso/ritmo visual.
- **Guia:** coerente.
- **Refinamentos:** janela de colisão com feedback claro, exigir que todos
  participem (ou rodízio mínimo), níveis progressivos com recorde da turma,
  visual de pulso/onda e som suave por número, vídeo de abertura.

### 14. História em Cadeia (3–12) — média 2,4
- **Regras:** trechos de até 90 caracteres em ordem circular, 2 voltas,
  história completa visível para todos o tempo todo, jogar de novo existe.
- **Equilíbrio/diversão:** sequencial puro: N−1 pessoas esperam cada trecho,
  sem relógio — um distraído trava a história. Sem tema/gancho inicial
  sorteado, sem votação no trecho mais engraçado, sem leitura final
  encenada. 90 caracteres é pouco para "trecho".
- **Guia × regras:** guia diz "você vê o fim do trecho anterior"; na verdade
  vê a história inteira (o que, aliás, pode ser melhor — alinhar o guia).
- **Refinamentos:** tema/personagem sorteado, cronômetro por trecho com
  avanço, limite maior, revelação final página a página com ilustração/
  vídeo, voto no melhor trecho, modo "só vê o fim" opcional.

### 15. Rastro Sombrio (2–6) — média 2,6
- **Regras:** cidade de 20 estações em grade 5×4 + 4 atalhos, fugitivo move
  primeiro a cada rodada, avistamento a cada 3 movimentos, captura ao cair
  na mesma estação, fugitivo vence sobrevivendo a 12 movimentos.
- **Problema grave de segredo:** a visão expõe `currentPlayerName`; como o
  fugitivo sempre joga primeiro na rodada, o nome de quem está jogando
  entrega quem é o fugitivo para todos os investigadores. A posição é
  secreta, a identidade não. Corrigir antes de qualquer refinamento visual.
- **Equilíbrio/diversão:** com 2 jogadores (1 detetive) a caçada é muito
  difícil; fugitivo é obrigado a mover (não pode ficar), sem tipos de
  transporte/bilhetes como no gênero clássico; sem jogar de novo.
- **Arte/motion/mídia:** mapa desenhado em código com alguma animação;
  pôster genérico. Pede cidade noturna ilustrada, rastro luminoso, vídeo de
  perseguição (já existe `perseguicao.mp4` nos assets antigos).
- **Guia:** coerente no geral, omite o limite de 12 rodadas.
- **Refinamentos:** corrigir vazamento de identidade, bilhetes/transporte,
  balancear por nº de detetives, jogar de novo, arte/mídia de cidade noir.

### 16. Territórios (2–5) — média 2,8
- **Regras:** 12 territórios em 3 regiões, fases mobilizar/atacar/
  reposicionar, reforço por territórios + bônus de região, combate 1d6×1d6
  (defesa vence empate), vitória com 10 territórios ou por pontos em 35
  rodadas. Sem jogar de novo.
- **Equilíbrio/diversão:** distribuição inicial determinística em rodízio
  (sem sorteio/draft, vantagens de posição fixas por ordem de entrada);
  ataques ilimitados por turno com dado único = muita sorte, pouca
  estratégia; eliminado espera o resto da partida longa; 35 rodadas é teto
  alto para festa.
- **Guia × regras:** guia diz "dominar o mapa ou terminar com mais
  territórios"; a regra real é 10 de 12 ou limite de rodadas.
- **Refinamentos:** draft/sorteio inicial, combate com mais dados/escolhas,
  objetivos secretos ou cartas, ritmo mais curto (mapa/metas por duração),
  espectador com algo para fazer, jogar de novo, mapa ilustrado com
  animações de conquista e vídeos.

### 17. Mansão 13 (3–6) — média 3,2
- **Regras:** dedução estilo Detetive bem implementada: solução secreta
  (suspeito/sala/objeto de listas de 5), 12 cartas distribuídas, movimento
  entre salas vizinhas, sugestão na sala atual, resposta privada em ordem,
  caderno privado de cartas vistas, acusação errada elimina (mas o eliminado
  continua respondendo sugestões, como no clássico). Sem jogar de novo.
- **Equilíbrio/diversão:** só 5 salas e movimento de 1 passo tornam a
  locomoção lenta e previsível; sem dados/passagens secretas; mãos
  desiguais com 3–6 jogadores (12 cartas não dividem igual); caderno é lista,
  não grade de dedução marcável.
- **Arte/motion/mídia:** pôster genérico; a mansão pede pintura clássica
  escura própria (a identidade visual já existe nos assets antigos), retratos
  dos suspeitos, vídeo de abertura.
- **Guia:** coerente.
- **Refinamentos:** grade de dedução tocável, passagens/atalhos, jogar de
  novo, arte completa da mansão com cenas por sala, revelação dramática da
  solução.

### 18. Perfil Secreto (2–8) — média 3,4
- **Regras:** 35 cartas autorais × 20 pistas progressivas, mediador rotativo
  que vê a resposta, palpiteiros escolhem pista e arriscam em ordem, pontos
  inversos ao nº de pistas (quem acerta ganha 20−pistas; mediador ganha as
  pistas usadas). Rodadas = nº de jogadores (todos medeiam uma vez).
- **Equilíbrio/diversão:** pontuação bem pensada; mas sem jogar de novo,
  avanço só pelo anfitrião, e a constante `totalRounds = 8` não é usada
  (rodadas reais = jogadores) — confusão interna. Com 2 jogadores, um medeia
  e o outro adivinha sozinho: funciona, mas perde a disputa.
- **Arte/mídia:** fotos remotas do Unsplash reveladas no fim — dependem de
  internet (contra o espírito offline) e de licença de terceiros. Pôster
  genérico.
- **Guia:** coerente, omite o papel do mediador.
- **Refinamentos:** imagens próprias embutidas no estilo do jogo, jogar de
  novo, mais cartas/categorias, revelação animada da carta, guia com
  mediador, vídeos de programa de auditório elegante.

### 19. Império Urbano (2–6) — média 2,8
- **Regras:** tabuleiro de 24 casas, 15 propriedades em grupos, compra/
  aluguel/melhoria (até 3), impostos, fundos e eventos, falência com
  transferência ao credor, fim em 8 voltas por jogador por patrimônio.
  Sem jogar de novo.
- **Equilíbrio/diversão:** melhorar não exige completar o grupo (a dica do
  guia, "propriedades da mesma cor juntas rendem mais", não tem regra
  correspondente); patrimônio conta melhoria a custo fixo (80) embora o
  custo real escale; sem leilão, troca entre jogadores, prisão ou dados
  duplos — as decisões são poucas para a duração. Empate de patrimônio
  resolve pelo primeiro da lista.
- **Arte/motion/mídia:** tabuleiro desenhado em código, pôster genérico.
  Pede cidade ilustrada, dados animados, construção subindo.
- **Refinamentos:** bônus de grupo completo, leilão quando recusar compra,
  trocas, dados/peças animados, jogar de novo, arte urbana própria com
  vídeos.

### 20. A Grande Expedição (2–6) — média 2,4
- **Regras:** cooperativa em 8 etapas fixas, recursos compartilhados
  (vida 8, provisões 12, bússolas 2), teste de dado contra dificuldade 3–5,
  rota segura/ousada, descansar e preparar (+2). Sem jogar de novo.
- **Equilíbrio/diversão:** decisão é de um jogador por vez em rodízio, não
  do grupo — os outros assistem. Etapas sempre na mesma ordem e texto;
  relíquias acumulam sem uso; falha custa só 1 de vida, então o risco é
  baixo e a tensão, pouca.
- **Guia × regras:** guia diz "todos decidem juntos nos próprios celulares"
  — falso hoje.
- **Refinamentos:** votação do grupo em cada decisão (ou papéis com ações
  simultâneas), encontros sorteados de um baralho maior, relíquias com
  efeito/placar, jogar de novo, arte de expedição com mapa animado e vídeos
  por região.

### 21. Crônicas de Valedorn (solo) — média 3,0
- **Regras:** RPG de batalha em 4 capítulos, 3 classes com atributos
  próprios, ataque/especial/defesa/poção, XP e ouro, progresso salvo no
  aparelho. Estado mora na tela (sem motor testável separado).
- **Equilíbrio/diversão:** só batalha — sem exploração, escolhas de história,
  loja ou uso para XP/ouro além de placar. Guia promete "explore, lute e
  tome decisões" e "escolhas mudam o caminho": não mudam.
- **Arte/motion/mídia:** o solo mais bem servido: pintura de batalha em
  código por capítulo/classe e transições animadas. Ainda sem imagens/vídeos
  próprios.
- **Refinamentos:** extrair motor, escolhas entre capítulos com consequência,
  loja/níveis usando XP/ouro, mais capítulos/inimigos, arte ilustrada e
  vídeos de capítulo.

### 22. Memória (solo) — média 2,8
- **Regras:** 6 pares de ícones, movimentos contados, recorde salvo.
  Correto e simples.
- **Diversão:** tamanho único e fácil, sem dificuldade, tempo, temas ou
  progressão; esgota em minutos. Pôster reaproveita o desenho do Stop.
- **Refinamentos:** dificuldades (6/8/12/18 pares), temas ilustrados no
  estilo próprio, cronômetro e estrelas, animação de virar carta em 3D,
  modo 2 jogadores no mesmo aparelho ou via sala.

### 23. Dossiê Véspera (solo) — média 2,8
- **Regras:** investigação bem construída: 4 cenas, 10 evidências, 4
  suspeitos, conexões válidas entre evidências, interrogatórios com
  contradições que dependem do que já foi achado, acusação com
  culpado/motivo/método e pontuação. Motor puro e testado.
- **Diversão:** um único caso com solução fixa — jogou, acabou (replay só
  para otimizar pontuação). Sem arte de cenas/personagens, sem motion.
- **Refinamentos:** novos casos (estrutura já suporta), arte noir de dossiê
  com fotos/ilustrações dos suspeitos e cenas, vídeos de abertura/veredito,
  dicas graduais.

### 24. Linha de Ruptura (solo) — média 2,6
- **Regras:** sobrevivência/gestão em 10 dias, 3 ações/dia, recursos
  (água/comida/saúde/energia/moral/peças/sinal), bateria e transmissor como
  objetivo, 4 eventos com escolha em dias fixos. Motor puro e testado.
- **Diversão:** tudo determinístico — existe caminho ótimo decorável; sem
  aleatoriedade, sem salvar progresso, sem arte/motion.
- **Guia:** fala em "comida, energia e moral do grupo"; o jogo tem mais
  recursos e um objetivo concreto (sinal de resgate) que o guia não conta.
- **Refinamentos:** eventos sorteados de baralho, dificuldade, salvar
  partida, arte de região remota com cenas por dia e vídeos, guia com
  objetivo.

### 25. Conselho de Ferro (solo) — média 2,4
- **Regras:** 8 crises anuais × 3 decretos, indicadores (ouro, grãos,
  autoridade, exército, insatisfação), colapso por limites e final estável
  por critérios. Motor puro e testado.
- **Diversão:** determinístico e curto; sem aleatoriedade, personagens do
  conselho, salvar ou rejogabilidade além de testar outra combinação.
- **Guia × regras:** guia cita indicador "fé", que não existe no motor.
- **Arte/motion/mídia:** nenhuma mídia própria; telas de texto e barras.
- **Refinamentos:** conselheiros com retratos e opiniões, crises sorteadas,
  arte de corte medieval com vídeos, corrigir guia, salvar campanha.

## Priorização em ondas (programa de revisão jogo a jogo)

Critério: primeiro os jogos mais centrais para festa em grupo (os que a
turma abre primeiro e joga mais), corrigindo em cada um o pacote completo —
regras/equilíbrio, tempos e anti-travamento, jogar de novo, guia coerente,
arte própria com capa/cenas/vídeos e motion. A sugestão inicial do Cainã
(Cidade Dorme, Última palavra, Stop, Quiz, Mímica, Desenho) se confirma na
auditoria, com dois ajustes: **Infiltrado** entra na onda 1 no lugar de um
dos quizzes (é o blefe social mais forte depois do Cidade Dorme e está a um
pacote de mídia/tempos de ficar excelente), e os dois quizzes são tratados
juntos na onda 1 porque compartilham banco, pôster e identidade — separar
os dois é trabalho único. Última palavra entra como referência/padrão e só
recebe os refinamentos finos listados.

### Onda 1 — núcleo da festa (8 jogos, 7 frentes)
1. **Cidade Dorme** — símbolo da festa; mídia noite/dia, cronômetros, todos
   os ladrões agindo, jogar de novo, guia corrigido.
2. **Última palavra da frase** — padrão de qualidade; refinamentos finos.
3. **Stop da Turma** — validação, tempo máximo, categorias, carimbo/mídia.
4. **Mímica Relâmpago** — relógio, incentivo do ator, sinônimos, banco, palco.
5. **Desenho Relâmpago** — tempo real de verdade, relógio, incentivo, banco.
6. **Quiz em Equipe + Quiz Clássico** — velocidade real, equipes, identidades
   visuais distintas, jogar de novo, auditório com vídeos.
7. **Infiltrado** — banco, cronômetros, revelação dramática, mídia noir.

### Onda 2 — sociais e criativos (7 jogos)
8. **Telefone Desenhado** — cadeias paralelas (mudança estrutural).
9. **Duelo de Pistas** — incentivo, banco, segunda pista.
10. **Sintonia** — banco embaralhado, dupla × grupo.
11. **Contagem Silenciosa** — colisão justa, participação, níveis.
12. **História em Cadeia** — tema, relógio, leitura final encenada.
13. **Forca Cooperativa** — série de palavras, dificuldades, arte.
14. **Perfil Secreto** — imagens próprias offline, jogar de novo, mais cartas.

### Onda 3 — tabuleiro e estratégia (5 jogos)
15. **Rastro Sombrio** — corrigir vazamento de identidade já na onda 1 como
    correção pontual; pacote completo aqui.
16. **Mansão 13** — grade de dedução, arte da mansão, jogar de novo.
17. **Territórios** — draft, combate, ritmo, jogar de novo.
18. **Império Urbano** — grupo completo, leilão/trocas, jogar de novo.
19. **A Grande Expedição** — decisão coletiva de verdade, encontros sorteados.

### Onda 4 — individuais/campanhas (5 jogos)
20. **Crônicas de Valedorn** — motor, escolhas, uso de XP/ouro, arte.
21. **Dossiê Véspera** — novos casos, arte noir.
22. **Linha de Ruptura** — aleatoriedade, salvar, arte.
23. **Conselho de Ferro** — conselheiros, crises sorteadas, arte, guia.
24. **Memória** — dificuldades, temas, virada 3D.

### Transversais (em paralelo às ondas)
- **Anti-travamento:** timeout/avanço forçado do anfitrião e, onde fizer
  sentido, substituto automático — em todos os multiplayer.
- **Jogar de novo na mesma sala** como contrato do adaptador (10 jogos).
- **Placar geral da noite** e jogadores reaproveitáveis entre jogos.
- **Catálogo:** busca/filtro por nº de jogadores e duração; capas próprias
  por jogo substituindo painters reaproveitados.
- **Som e háptica** padronizados com opção de silenciar; pódio/celebração
  comum.
- **Utilitário único de normalização/sinônimos** para palpites.

## Estado base e limitações honestas

- `flutter analyze`: limpo. `flutter test`: 156 testes, todos passando
  (estado da `main` em `a4a108b`; outras frentes editavam o clone em
  paralelo durante a auditoria e esses arquivos não foram auditados).
- Auditoria é de código: **não** houve teste com aparelhos reais. Não dá
  para avaliar sem isso: latência e estabilidade do Wi-Fi local, QR de
  instalação em rede doméstica real, reconexão com troca de rede/tela
  bloqueada, desempenho dos vídeos em aparelhos fracos, legibilidade das
  telas em tamanhos variados e, principalmente, diversão/equilíbrio reais
  com uma turma — notas de diversão são inferência das regras, não medição.
- Tempos de partida citados são estimativas a partir de rodadas/turnos.
- Nenhum código de jogo foi alterado nesta etapa; só documentação
  (`AUDITORIA_JOGOS.md`, `COLABORACAO.md`, `ROADMAP.md`).
