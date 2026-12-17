# Balanceamento e testes transversais — Turmora

Revisão da frente **Balanceamento e Testes Transversais**, sobre o clone em
`~/workspace/mansao-dos-segredos-clone` (HEAD `a4a108b` no início da análise).
Várias frentes editavam os jogos em paralelo durante esta revisão; onde a
árvore de trabalho já mostrava uma correção em andamento, o item está marcado
como **(em andamento)** e deve ser só conferido na integração, não refeito.

Método: leitura dos motores/adaptadores dos 25 jogos do catálogo
(20 multiplayer + 5 solo), simulações numéricas (Monte Carlo/enumeração em
Python, fora do Flutter) e mapeamento da cobertura de testes existente.
Nenhum código de jogo foi editado por esta frente. Os testes novos estão em
`test/revisao_balanceamento_test.dart` e **só serão executados na integração**
(por regra de coordenação, esta frente não roda `flutter analyze/test/build`).

## Achados prioritários (corrigir antes de entregar)

1. **Perfil Secreto (multiplayer) — exploit da pista 20.** O jogador escolhe
   qualquer número de pista (`availableClueNumbers` 1–20) e as pistas são
   ordenadas do enigmático ao específico; a pista 20 costuma dizer a resposta
   ("Sou as Cataratas do Iguaçu."). Escolher a 20 primeiro = acertar com
   19 pontos para quem adivinha e 1 para o mediador, em toda rodada.
   Correção sugerida: revelar pistas em ordem (1, 2, 3…) ou embaralhar os
   números sem relação com a ordem de especificidade. O total por rodada
   (vencedor + mediador = 20) é bom e deve ser mantido.
2. **A Grande Expedição — vitória rara demais e rota ousada dominada.**
   Dificuldades 3,4,4,5,4,5,5,4 num d6: rota segura acerta 67/50/50/33/50/
   33/33/50%. Monte Carlo (200 mil partidas, só rota segura): vitória em
   ~10% sem bússola e ~20% usando as 2 bússolas nas etapas de dificuldade 5.
   Esperado de tentativas até fechar as 8 etapas ≈ 18,5, mas há só
   12 provisões e 8 de vitalidade — a restrição aperta antes da sorte média.
   A rota ousada (alvo +2 na base; **(em andamento)** +1) rende relíquias que
   não afetam vitória nem placar, ou seja, é estritamente pior que a segura.
   Descansar (−2 provisões, +2 vitalidade) também é quase sempre errado,
   porque provisão é o recurso que falta. Sugestão: provisões 12 → 16–18
   **ou** dificuldades −1 nas etapas 5, e dar função às relíquias
   (ex.: 10+ relíquias = vitória alternativa, ou relíquia vira provisão).
3. **Contagem Silenciosa — dois jogadores fazem tudo.** A única regra é não
   repetir o mesmo jogador em sequência; duas pessoas alternando completam a
   meta (3×n) ignorando o resto da turma. Sugestão: exigir que todos contem
   ao menos uma vez a cada "volta" (janela de n números sem repetir ninguém)
   ou meta por participação mínima.
4. **Sintonia — com 5+ jogadores o "match" é garantido.** São 4 opções; com
   5 pessoas, pelo princípio da casa dos pombos, sempre há coincidência
   (prob. de algum match: 2 jog. 25%, 3 → 62%, 4 → 91%, 5+ → 100%).
   O jogo foi desenhado para dupla, mas aceita até 8. Sugestão: limitar a
   4 jogadores, ou pontuar só a opção majoritária/unanimidade em grupos,
   ou aumentar as opções conforme o tamanho da turma.
5. **Desconexão trava a maioria dos jogos.** Só Complete a Frase tinha
   relógio + avanço forçado do anfitrião na base; os demais esperam todos
   responderem/continuarem, sem timeout nem "forçar" — um celular que cai
   congela a partida. **(em andamento)** timers em quiz/desenho/mímica/
   Cidade Dorme e `forcar_continuar` em desenho/grupo. Conferir na
   integração se **todos** os jogos que esperam "todos" têm saída
   (timeout ou avanço do anfitrião): Sintonia, Duelo, Quiz em Equipe,
   Stop, Telefone, Infiltrado, História, Perfil, Quiz Clássico, Forca.
6. **`viewFor` de jogador desconhecido quebra em alguns adaptadores**
   (Perfil Secreto e Quiz Clássico usam `firstWhere` sem `orElse`; Mansão 13
   usa `_hands[playerId]!`). Os demais devolvem visão de "aguardando".
   Padronizar: visão vazia/aguardando, nunca exceção — a visão é montada a
   partir de ids que vêm da rede. (Não virou teste ativo para não travar a
   integração; virar teste depois da correção.)
7. **Sem "jogar de novo"** nos 8 jogos de tabuleiro, Telefone Desenhado e
   Cidade Dorme (na base): ao terminar, a sala precisa ser recriada.
   Padronizar `jogar_de_novo` do anfitrião em todos, como já existe nos
   jogos de festa/dupla/grupo/desenho e no Complete a Frase.

## Transversais

- **Empates sem tratamento explícito** na base: Territórios (fim por
  rodadas), Império Urbano (patrimônio), Quiz em Equipe (8 rodadas, placar
  par — empate frequente), Duelo/Desenho/Mímica/Stop (placar final),
  Quiz Clássico. **(em andamento)** `isTie` em Territórios/Império.
  Recomendação: todo placar final expõe `isTie`/lista de vencedores, como o
  Complete a Frase já faz (`winnerNames` com empate e Robô incluído).
- **Vantagem de quem começa / ordem fixa**: papéis de "quem dá a pista/ator/
  desenhista" giram a partir do anfitrião; com rodadas fixas e n que não
  divide as rodadas (Duelo: 8 rodadas, n=3 → 3/3/2 turnos de pista; n=5 →
  2/2/2/1/1), os primeiros têm mais turnos de pontuar como mediador.
  Jogos com rodadas = n (Desenho, Mímica, Perfil) são justos nisso.
  Sugestão: sortear quem começa ou rodadas = múltiplo de n.
- **Validação de `start`**: vários adaptadores de tabuleiro/festa não
  validam min/max dentro de `start` (confiam na sala). A sala impõe os
  limites (coberto por teste novo), mas `start` direto com 1 jogador gera
  estados absurdos. Padronizar `ArgumentError` como Sintonia/Duelo já fazem.
- **Determinismo**: adaptadores sem injeção de `Random` na base
  (Infiltrado, Contagem, História, Cidade Dorme via `SimpleGame` sem semente
  exposta) dificultam teste de balanceamento. **(em andamento)** vários já
  aceitam `random`. Manter o padrão em todos.
- **Tempos**: na base, só Complete a Frase tinha cronômetro (60s escrita /
  30s voto / 15s resultados, configurável). Jogos chamados "Relâmpago"
  (Desenho, Mímica) não tinham relógio — a corrida era só "primeiro acerto".
  **(em andamento)** timers adicionados; conferir se o tempo por rodada
  escala com o tamanho da turma (mais gente = mais palpites para ler).
- **Pontuação nunca negativa**: confirmado em todos os jogos multiplayer
  (só somam pontos; dinheiro do Império nunca fica negativo porque
  falência zera). Coberto por teste transversal na visão inicial e durante
  partidas simuladas de Expedição/Império.

## Por jogo (multiplayer)

### Cidade Dorme (4–12, `simple_engine.dart`)
Papéis: ladrões 1 (4–6), 2 (7–9), 3 (10–12); detetive e guardião 1 (2 a
partir de 10); vidente ≥6; caçador ≥8. Ladrões sempre em minoria no início
(teste novo). Com 4 jogadores (1 ladrão, detetive, guardião, cidadão) a
informação dos especiais é muito forte e a margem é curta: um linchamento
errado + ataque noturno pode fechar paridade rápido. Votação por pluralidade
com `requiredVotes = 1`: se todos se abstêm menos um, esse voto elimina —
estratégia de abstenção em massa decide a partida; considerar mínimo de
votos (ex.: maioria dos vivos ou ≥2) ou tratar abstenção como voto em
ninguém com peso. Guardião não repetir alvo e vidente de uso único estão
bem dosados. Sem cronômetro de discussão na base **(em andamento)**.

### Última palavra da frase / Complete a frase (3–12)
100/voto + 50 de bônus para todas as empatadas no topo: empate reparte bem.
Teto por rodada cresce com n ((n−1)×100+50; 250 com 3, 1150 com 12), mas é
igual para todos na mesma mesa. Risco: o **Robô da Mansão acumula num placar
único** as respostas de todos os ausentes — com muita gente sem responder,
o robô tem várias respostas na votação e pode vencer "sozinho"; é engraçado,
mas vale limitar (ex.: robô só entra com 1 resposta por rodada). Config sem
validação na base (`rounds`/tempos ≤ 0 geram fases estranhas) —
**(em andamento)** limites na configuração; conferir.

### Sintonia (2–8)
Ver achado 4. Além disso, `partnerName` na visão devolve o **id**, não o
nome (bug cosmético). Com 2 jogadores, 6 perguntas e match de 25% ao acaso,
o placar esperado é ~1,5 matches — bom para dupla.

### Duelo de Pistas (2–8, 8 rodadas, 3 tentativas)
Acerto: quem adivinha +2, quem deu a pista +1; ninguém acerta: pista +2.
Ou seja, pista obscura rende mais ao autor (2) que pista boa (1) — incentivo
a dificultar, parcialmente compensado porque com muitos adivinhadores
(3 tentativas cada) alguém quase sempre acerta. Com 2 jogadores o autor tem
vantagem estrutural maior. Rotação desigual quando n não divide 8 (ver
transversais). `partnerScore` com >2 jogadores mostra um parceiro arbitrário.

### Quiz em Equipe (2–12, 8 rodadas)
Equipes por paridade da ordem de entrada: com n ímpar, a Equipe Sol tem um
jogador a mais (mais chances de ser o primeiro acerto da equipe). Sortear as
equipes ou compensar. As duas equipes podem pontuar na mesma rodada (não é
corrida entre equipes), então 8–8 é desfecho comum sem desempate. Ponto
pessoal só para o primeiro acerto da equipe incentiva responder rápido sem
pensar; ok para festa, mas registrar que chute rápido é dominante.

### Quiz Clássico (2–8, 10 rodadas)
100 + bônus de sequência até +75 (teto 1600 com 10 acertos seguidos).
Sem pontos por velocidade na base **(em andamento)** timer de 20s — se o
timer só encerra a rodada, quem responde por último tem mais tempo de
pensar; considerar bônus por rapidez ou revelar só no fim do tempo.
Banco de perguntas precisa ter ≥10 por partida sem repetir (deck embaralhado
de todas as categorias, ok).

### Forca Cooperativa (2–8, 8 erros compartilhados)
Pontos individuais (2 por ocorrência da letra) dentro de jogo cooperativo:
incentiva chutar vogais/letras repetidas para farmar ponto em vez da letra
que a equipe precisa. Palavras do banco variam muito de tamanho
(4 a 18 letras): palavra longa = mais pontos disponíveis e mais turnos.
Considerar normalizar por palavra ou placar só da equipe. 8 erros para
palavras de 18 letras com muitas letras distintas é apertado; escalar erros
com o tamanho da palavra.

### Mímica Relâmpago (2–12) e Desenho Relâmpago (2–12)
Mesma economia: acerto +2 para quem adivinha, +1 para ator/desenhista;
ninguém acerta: +2 para ator/desenhista (mesmo incentivo a dificultar do
Duelo). Rodadas = n (justo). Tentativas 2 (mímica) vs 3 (desenho) sem
justificativa aparente — padronizar ou documentar. Sem relógio na base
apesar do nome **(em andamento)**.

### Stop da Turma (2–12, 5 rodadas, 5 categorias)
Único 10, repetido 5, teto 50/rodada, 250/partida. Validade é só a letra
inicial: palavra inventada com a letra certa pontua — sem validação nem
votação de contestação. Sem cronômetro: a rodada só acaba quando alguém
preenche tudo e aperta STOP; letra difícil (H, K, U, V estão no sorteio)
pode travar a rodada para sempre. Sugestão: timeout de rodada e/ou tirar
letras muito difíceis para as categorias atuais. Rascunhos dos outros são
pontuados mesmo incompletos — quem aperta STOP rápido corta os outros, que
é a alma do Stop, ok.

### Telefone Desenhado (3–12) e História em Cadeia (3–12)
Sem placar, turnos = 2n, ordem fixa começando pelo anfitrião. No Telefone,
a tarefa final (frase/desenho/interpretação) depende da paridade de n.
Sem "jogar de novo" no Telefone (achado 7) e sem saída se o jogador da vez
desconecta (achado 5) — são os jogos mais frágeis a queda de conexão,
porque só um joga por vez.

### Infiltrado (4–12)
Empate na votação não elimina e consome rodada; após 5 rodadas o infiltrado
vence por sobrevivência. Com turma grande (10–12), 5 votações são poucas
para achar 1 em 12 só com pistas — infiltrado muito favorecido; com 4,
dois linchamentos errados já entregam o jogo ao infiltrado (restam 2).
Escalar o limite de rodadas com n (ex.: n−2, mínimo 4) ou eliminar também
em empate (sorteio entre empatados). A última chance de adivinhar a palavra
do grupo é um bom contrapeso. Pares de palavras próximos (Praia/Piscina)
estão bem escolhidos.

### Contagem Silenciosa (2–12)
Ver achado 3. Sem limite de falhas nem relógio: a turma pode tentar para
sempre; considerar placar por falhas/tempo para dar tensão.

### Rastro Sombrio (2–6)
Na base: fugitivo resiste 12 rodadas independente de haver 1 ou 5
investigadores (12 vs 60 movimentos de cerco) — com 6 jogadores o fugitivo
está muito desfavorecido, com 2 o investigador sozinho quase não cerca.
**(em andamento)** limite de rodadas escalando com n e poder ficar parado.
Avistamento a cada 3 movimentos é um bom ritmo. Identidade do fugitivo é
pública (só a posição é secreta) — confirmar se é a intenção no guia.

### Territórios (2–5, 12 territórios)
Ataque d6 contra d6, empate da defesa: 15/36 ≈ 41,7% por ataque, sem
limite de ataques por turno — dá para moer o vizinho enquanto houver
tropas ≥2. Reforço `max(2, territórios/3)` + 2 por região completa:
região completa cedo vira bola de neve. Na base, distribuição inicial fixa
pela ordem (`index % n`): com 5 jogadores, 3/3/2/2/2 sempre para os mesmos
e geografias sempre iguais; 35 rodadas é partida longa demais para festa.
**(em andamento)** sorteio da distribuição com compensação de tropas, bônus
de ataque por exército concentrado, limite de 20 rodadas e `isTie`.

### Mansão 13 (3–6)
12 cartas (5 suspeitos, 5 salas, 2… na prática 4+4+4 fora a solução) —
mãos de 4/4/4 (n=3), 3/3/3/3 (n=4), 3/3/2/2/2 (n=5: primeiros com mais
informação), 2×6 (n=6). Sem limite de rodadas: quem já deduziu pode esperar
o turno perfeito; acusação errada elimina mas o eliminado continua
respondendo sugestões com as cartas dele (clássico, ok). Acusar é permitido
já na fase de movimento, antes de sugerir — chute inicial tem 1/125, mas
com a própria mão a chance real é maior; ok como risco calculado.
Considerar embaralhar quem começa para compensar a mão maior com n=5.

### Perfil Secreto (2–8)
Ver achado 1 (pista 20). Fora isso, a economia é elegante: cada rodada
distribui exatamente 20 pontos entre mediador e quem acerta, todos mediam
uma vez (rodadas = n) — justo. `totalRounds = 8` estático não é usado
(rodadas reais = n); remover ou usar. Com 2 jogadores, o mesmo adivinhador
escolhe todas as pistas e chuta sempre — funciona, mas é outro jogo.

### Império Urbano (2–6, 8 voltas por jogador)
Aluguel/preço ≈ 11–15% por parada; casa custa 80/120/160 e soma 1× aluguel
base ao aluguel, mas o patrimônio conta casa sempre a 80: construir a 2ª/3ª
casa **reduz** o patrimônio na hora (−40/−80) e só compensa se alguém parar
lá — decisão interessante, mas invisível para o jogador. Comprar é neutro
em patrimônio (caixa vira imóvel a preço cheio), então comprar sempre que
der é dominante, exceto pelo risco de liquidez: quem não tem caixa para o
aluguel fali **mesmo tendo imóveis** (sem hipoteca/venda), e o credor fica
com tudo (bola de neve). Turno de quem faliu não conta no limite de
rodadas, alongando a partida. Empate de patrimônio sem tratamento na base
**(em andamento)** `isTie` e aluguel de grupo. Sugestões: permitir vender/
hipotecar para pagar aluguel, contar patrimônio de casa pelo custo real ou
explicar na tela, e bônus de grupo completo (em andamento) para dar sentido
aos grupos, que na base não faziam nada.

### A Grande Expedição (2–6)
Ver achado 2. Recursos compartilhados e decisão alternada são bons para
cooperativo; o problema é só a calibragem (provisões/vitalidade/dificuldade)
e relíquias sem função.

## Por jogo (solo)

### Crônicas de Valedorn (RPG, 4 capítulos)
Classes: Guardião 125 HP / básico 23 / especial 35 (custo 2); Arcanista
90 HP / 17 / 42 (custo 2, energia 8); Batedor 105 / 20 / 38 (custo 3 —
o mais caro sem ser o mais forte). Guardião parece dominante (mais vida e
maior básico); Arcanista compensa no especial. Defender (+2 energia, metade
do dano) e poção (cura 38) consomem o turno e o inimigo bate mesmo assim.
XP e ouro são ganhos mas **não têm uso** (sem loja/nível) — moeda morta.
Cura de +20 entre capítulos e 2 poções para 4 chefes (42/58/76/110 HP,
dano ~10/13/16/19) é apertado para Arcanista. Lógica dentro da tela
(`solo_classics_screen.dart`), sem motor testável — extrair motor puro
facilitaria balancear com simulação, como nas campanhas.

### Memória (6 pares)
Mínimo de 6 movimentos, recorde salvo. Sem timer nem dificuldade; 6 pares é
rápido demais para recorde ter significado (muita gente empata perto do
mínimo). Considerar níveis (6/8/10 pares) ou contar tempo.

### Dossiê Véspera
Placar: evidências 4×10=40 + conexões 5×5=25 + acerto 35 = 100, e
entrevistas +3 cada estouram o teto (clamp em 100) — entrevistar todo mundo
não muda o placar de quem já coletou tudo. Acusação liberada com 4
evidências + 2 entrevistas + 2 conexões: dá para chutar cedo com placar
decente. Caso único e determinístico (replay = decorar a resposta);
placar deveria premiar eficiência (menos cenas revisitadas) para replay.

### Linha de Ruptura (10 dias, 3 ações/dia)
Fácil demais no rush: 5 buscas (peças+bateria) + 5 reparos (+20% cada) =
10 ações das 30 disponíveis, vitória por volta do dia 4 ignorando
água/comida/moral. Moral nunca causa derrota (só saúde/sinal/prazo) e
"reconhecer a encosta" é ação dominada. Texto da tela diz reparo +25% e o
motor aplica +20 (divergência tela/motor — conferir na integração, pois o
motor ganhou constante `repairSignalGain`). Sugestões: sinal por reparo
menor ou custo crescente, consumo diário maior, moral com efeito real.

### Conselho de Ferro (8 crises, 3 decretos cada)
Enumeração completa dos 3^8 = 6561 caminhos: **54,9% vencem**, 11,4% caem
antes do fim — calibragem boa para estratégia casual (nem trivial, nem
punitiva). Ouro/grãos podem ficar negativos (derrota só abaixo de −25 de
ouro ou grãos ≤ 0), o que permite "comprar" vitória com dívida moderada;
o índice de estabilidade exibido não entra na condição de vitória, o que
pode confundir. Todos os caminhos terminam em ≤8 decretos (teste novo).

### Solo embutidos em outros cartões (Quiz, Palavra Oculta, Perfil solo)
Quiz solo: 8 perguntas, bônus de sequência **sem teto** (100+25×sequência)
e recorde único entre categorias — diferente do Quiz Clássico multiplayer
(teto +75); padronizar. Palavra Oculta solo: 7 erros (cooperativo usa 8),
placar `max(10, 70−10×erros)`. Perfil solo: pistas em ordem (correto!),
19→0 pontos, um chute por pista sem penalidade além de avançar a pista —
chutar toda pista é dominante, ok. A inconsistência Perfil solo (ordem
fixa) × multiplayer (escolha livre) reforça o achado 1.

## Cobertura de testes: lacunas encontradas

- **Sem nenhum teste** na base: Rastro Sombrio, Territórios, Mansão 13
  (os três jogos de tabuleiro mais complexos). Os testes transversais novos
  cobrem o básico deles (grafos, distribuição, serialização), mas falta
  teste de partida completa/condição de vitória de cada um.
- Crônicas de Valedorn e Memória: lógica na tela, sem teste de regra
  (só widget de catálogo). Extrair motores puros como os de campanha.
- Balanceamento simulado existente cobre só o motor antigo de investigação
  (`engine.dart`, fora do catálogo atual) e o modo simples
  (`balance_simulation_test.dart`, `simple_balance_simulation_test.dart`).
  Nenhuma simulação dos 20 adaptadores multiplayer — recomenda-se, pós-
  integração, simulação com jogadores aleatórios/gulosos por jogo medindo
  duração (ações até terminar), taxa de empate e vantagem do primeiro
  jogador, usando a injeção de `Random`.
- Casos extremos sem cobertura: desconexão no meio de cada jogo, empate
  final em cada placar, turma no mínimo/máximo jogando até o fim,
  `viewFor`/ação de jogador desconhecido (achado 6), jogar de novo em todos.

## Testes adicionados nesta frente

`test/revisao_balanceamento_test.dart` (novo, prefixo `revisao_`):

1. Catálogo: 20 adaptadores, limites 2–12 sãos, ids únicos.
2. Início no mínimo e no máximo de jogadores de cada jogo: não encerrado,
   visão JSON serializável, nenhum placar/dinheiro negativo na visão.
3. Ação de jogador desconhecido rejeitada com erro em todos os jogos.
4. Sala respeita mínimo (não começa) e máximo (não entra) do adaptador.
5. Cidade Dorme: ladrões em minoria e especiais presentes de 4 a 12.
6. Mansão 13: 12 cartas únicas, mãos diferindo no máximo 1 (3–6 jog.).
7. Territórios: contagens parelhas, guarnição ≥1, fronteiras simétricas.
8. Rastro Sombrio: grafo simétrico, sem auto-laço/duplicatas.
9. Grande Expedição: partida só com rota segura termina, recursos nos
   limites a cada passo.
10. Império Urbano: partida completa (rolar/passar/encerrar) termina e
    saldo/patrimônio nunca negativos.
11. Perfil Secreto: rodada distribui entre 0 e 20 pontos no total.
12. Dossiê: placar final entre 0 e 100 mesmo coletando tudo.
13. Linha de Ruptura: recursos nos limites até o desfecho, prazo respeitado.
14. Conselho de Ferro: os 6561 caminhos terminam, índices em 0–100.

Propostas comentadas para depois das correções (não ativas para não travar
a integração): `viewFor` de desconhecido não lança exceção em nenhum jogo;
Perfil Secreto não permite revelar a pista 20 antes das anteriores;
Contagem Silenciosa exige participação de todos; empate final exposto em
todos os placares.
