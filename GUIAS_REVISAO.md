# Revisão dos guias "Como jogar" — divergências e pendências

Revisão dos 25 guias de `lib/ui/game_guide.dart` contra as regras reais do
código (motores em `lib/game/`, adaptadores em `lib/multiplayer/` e telas
solo em `lib/ui/solo_*_screen.dart`), incluindo as alterações que as outras
frentes já tinham feito na árvore de trabalho no momento da revisão.
Estrutura visual do guia mantida: objetivo em uma frase, 4 passos
numerados, "Como vence" e "Dica", em pt-BR simples.

## Divergências corrigidas no guia

### Regras erradas (o guia ensinava outra regra)

- **Cidade Dorme**: dizia "lobos, vidente e médico". O jogo tem ladrões,
  detetive, guardião e cidadão; vidente só com 6+ jogadores e caçador só
  com 8+. Empate na votação não elimina ninguém.
- **Sintonia**: era descrito como jogo de dupla. É de 2 a 8 pessoas, 6
  perguntas, e quem combina com mais gente pontua mais (par = 1, trio = 2…).
- **Duelo de Pistas**: dizia "quem acerta com menos tentativas pontua
  mais" e rodada encerrando no primeiro acerto. Na regra atual todos
  podem acertar (3/2/1 pontos pela tentativa) e quem deu a pista ganha 2
  se alguém descobrir, nada se ninguém descobrir.
- **Quiz em Equipe**: a dica dizia "chutar errado entrega a rodada". Errar
  não pune; as duas equipes (Sol e Lua, automáticas) podem pontuar na
  mesma pergunta, 8 perguntas no total.
- **Quiz Clássico**: dizia "acertos rápidos valem mais". Não há
  cronômetro: 100 pontos por acerto + bônus de sequência de até 75.
- **Forca Cooperativa**: não é "cada um sugere quando quer" — é um turno
  por vez, 8 erros da equipe, letra certa dá 2 pontos por ocorrência e dá
  para arriscar a palavra inteira (erro custa 2 erros). Placar acumula
  entre rodadas.
- **Mímica Relâmpago / Desenho Relâmpago**: pontuação refeita pelas
  frentes de jogo (relógio de 60s nos palpites, acerto nos primeiros 20s
  vale 3, depois 2; ator/desenhista ganha 2 só se o grupo acertar; duas
  voltas com até 6 pessoas). O desenho **não** é em tempo real: o
  desenhista desenha sem cronômetro, envia, e só então os palpites abrem.
- **Telefone Desenhado**: dizia "cada pessoa escreve uma frase inicial".
  É uma cadeia só, um de cada vez, vendo apenas o passo anterior, por
  duas voltas.
- **Infiltrado**: agora o infiltrado não sabe que é ele e as pistas só
  aparecem quando todos enviaram; empate não elimina e abre nova rodada
  de pistas; a chance final de adivinhar a palavra só existe se ele for
  pego na votação.
- **Contagem Silenciosa**: a meta não é mais "3× o nº de jogadores" —
  vai de 10 a 24 conforme a turma e sobe de nível a cada vitória.
- **História em Cadeia**: ganhou título e abertura sorteados, reviravolta
  secreta no meio e missão de fechar no último trecho; todos veem a
  história inteira até aqui (não só "o fim do trecho anterior").
- **Rastro Sombrio**: a identidade do fugitivo é pública (o segredo é a
  posição), ele pode ficar parado, a posição é revelada a cada 3
  movimentos e o limite de rodadas diminui com mais investigadores.
- **Territórios**: vitória é controlar 10 dos 12 territórios ou ter mais
  territórios após 20 rodadas (não "dominar o mapa"); empate no dado
  favorece a defesa, exército maior dá bônus e região completa rende +2
  reforços.
- **Mansão 13**: a sugestão é suspeito + objeto na sala onde você está
  (não escolhe a sala); quem acusa errado continua mostrando cartas.
- **Perfil Secreto**: faltava o mediador (sabe a resposta, gira a cada
  rodada, pontua por pista revelada). O jogador escolhe o número da
  pista (1–20); acerto vale 20 menos as pistas reveladas.
- **Império Urbano**: termina após 8 **turnos** de cada jogador (não 8
  voltas no tabuleiro); grupo de cor completo dobra o aluguel; dívida sem
  caixa vende bens ao banco antes da falência. Começa com 1.500 moedas.
- **A Grande Expedição**: não é "todos decidem juntos" — um de cada vez
  decide pela equipe. Atalho arriscado: dificuldade +1, 2 relíquias;
  bússola +2 no dado; descanso 2 provisões por +2 de vida; falhar custa
  1 de vida e repete a etapa.
- **Crônicas de Valedorn**: não há exploração nem escolhas que mudam a
  história — são 4 capítulos de batalha por turnos (ataque, especial com
  energia, defender, 2 poções), com progresso salvo.
- **Memória**: são 6 pares; virar duas cartas conta 1 movimento; recorde
  salvo no aparelho.
- **Dossiê Véspera**: acusação exige no mínimo 4 evidências, 2
  interrogatórios e 2 conexões, e é uma só (culpado, motivo e método);
  investigar mais aumenta a pontuação.
- **Linha de Ruptura**: o objetivo real é levar o sinal do rádio a 100%
  em 10 dias, com 3 ações por dia e água/comida/saúde/energia/moral —
  não só "sobreviver".
- **Conselho de Ferro**: indicadores reais são ouro, grãos, autoridade,
  exército e revolta (não "tesouro, povo, exército e fé"); são 8 anos de
  crises com 3 decretos cada e condições claras de colapso e de final
  estável.

### Clareza e consistência

- Todos os guias agora trazem os números que importam para a primeira
  partida: rodadas, tentativas, tempos, pontos e condição de vitória,
  sempre no mesmo formato (objetivo → 4 passos → como vence → dica).
- **Última palavra da frase**: incluídos os pontos (100 por voto, bônus
  de 50), o Robô da Mansão substituindo quem não responde e os pontos em
  dobro na última rodada.
- **Stop da Turma**: STOP só com as cinco categorias válidas na letra;
  categorias e letra mudam a cada uma das 5 rodadas; única = 10,
  repetida = 5, inválida/vazia = 0.

## Pendências para a integração (regras ainda mudando nas outras frentes)

Os guias refletem a árvore de trabalho no momento desta revisão. Como as
frentes de jogo seguem refinando em paralelo, **reconfirmar estes pontos
na integração final** antes de publicar:

1. **Cidade Dorme** (`simple_engine.dart` em alteração): ação de "passar"
   a noite e detetive sem repetir alvo entraram durante a revisão; se a
   frente mudar papéis/limites (vidente 6+, caçador 8+), ajustar o guia.
2. **Última palavra** (`complete_frase_engine.dart` em alteração): pontos
   em dobro na rodada final e regra de pontuação do Robô foram incluídos
   a partir do código em andamento; confirmar se ficam.
3. **Sintonia, Duelo de Pistas, Mímica, Desenho, Stop** (adaptadores
   dupla/grupo/desenho em alteração): tempos (60s/20s), pontos e nº de
   rodadas foram lidos do código atual dessas frentes.
4. **Tabuleiro** (`board_games_adapter.dart` em alteração): Rastro
   Sombrio, Territórios, Mansão 13, Império Urbano, Grande Expedição e
   Forca mudaram durante a revisão; Perfil Secreto e Quiz Clássico
   estavam estáveis.
5. **Infiltrado, Contagem, História** (`party_adapters.dart` em
   alteração): infiltrado sem saber que é ele, níveis da contagem e
   reviravolta da história entraram durante a revisão.
6. **Campanhas solo** (`solo_campaign_engines.dart` em alteração):
   mínimos de acusação do Dossiê, constantes da Linha de Ruptura e
   limiares do Conselho foram conferidos; saves/retomada não entraram no
   guia (detalhe de interface, não de regra).

## Observações para as frentes de jogo (não corrigidas aqui)

- **Perfil Secreto**: escolher a pista nº 20 logo de cara revela a
  resposta com poucas pistas reveladas e rende quase o máximo de pontos.
  Se isso não for intencional, a frente do jogo pode limitar a ordem das
  pistas; o guia apenas avisa que números maiores são mais diretos.
- **Dossiê Véspera**: a mensagem de erro de `accuse()` cita só evidências
  e interrogatórios, mas a regra também exige 2 conexões — vale alinhar o
  texto na frente solo.
- **Catálogo × adaptadores**: faixas de jogadores do catálogo conferem
  com `minPlayers`/`maxPlayers` dos adaptadores nos 20 jogos
  multiplayer; manter essa conferência se alguma frente mudar limites.
