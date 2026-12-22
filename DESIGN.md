# Turmora — Documento de Design

## Casca geral na linguagem do Dabar (2026-12-22, 4.8.0)

A Turmora geral (home/jogos, noite/ambiente, ranking/loja,
missões, perfil/personagem, configurações/som, guia,
capa/modo/configuração/resumo via `party_common`, lobby/host/
join/QR e atualização) usa a mesma linguagem visual do Dabar,
sem copiar marca nem conteúdo dele: fundo escuro de caverna fixo
atravessando as páginas principais (`TurmoraFundoCaverna` em
`lib/ui/brand.dart`, imagem gerada versionada em base64 como as
demais mídias), casca sempre visível sem barra superior fixa
(perfil/personagem à esquerda, logo Turmora no centro,
som/configurações à direita, flutuando em vidro translúcido com
degradê atrás), barra inferior flutuante translúcida só de
ícones um pouco acima da base, páginas principais arrastando
para o lado (`PageView` em `lib/ui/turmora_shell.dart`) com som
ao arrastar e ao tocar na barra, conteúdo rolando por baixo do
topo e da base com degradê, título da página rolando/recolhendo,
filtros escondidos atrás de botão redondo à esquerda simétrico
à ação redonda da direita perto da barra inferior, cards
transparentes de vidro com borda fina chamativa na cor do
jogo/seção, simetria, textos centrados/justificados, poucos
elementos por página, sem letrinha miúda e modais como folha
escura flutuante com medalhão e título centrados
(`mostrarFolhaTurmora`). A identidade colorida própria de cada
jogo é preservada (capa, guia e telas de jogo mantêm a cor do
jogo sobre a caverna); as regras da Turmora continuam: sem
rolagem vertical nas telas de jogo salvo listas/páginas gerais,
vertical para escrita/cartas, horizontal para
confrontos/votação, DEVANEIO só vertical com cartas grandes
passando para o lado, tempo só ao responder, enviar trava e
explicação avança no toque. Não restaurar o catálogo de 25.

## GOLPE: Coup + expansões (2026-12-22, 4.8.0)

GOLPE é exatamente Coup com os nomes em português da edição
brasileira e expansões originais configuráveis (substituições
de elenco e A Reforma), conforme o ROADMAP. Personagens com
retratos gerados próprios (10), capa composta com os cinco da
base, cartas em pé com placa de nome/poder sobre o fundo
caverna com véu esmeralda do jogo.

## Direção vigente: um jogo de cada vez (Cainã, 2026-12-17)

O Cainã decidiu **excluir todos os jogos e focar em um de cada vez**.
O catálogo de 25 jogos saiu do app; o **Complete a frase** é o único
jogo agora e **define o padrão de qualidade** para os próximos. Novos
jogos só entram um por vez, depois da aprovação dele. Versão da virada:
**3.0.0+22** (applicationId e assinatura inalterados). O histórico do
git preserva tudo o que foi removido; `AUDITORIA_JOGOS.md`,
`BALANCEAMENTO.md` e `GUIAS_REVISAO.md` guardam o registro da fase do
catálogo.

O que fica é a **plataforma** mais o jogo atual:

- **Tela inicial** (`lib/ui/home_screen.dart`): só o Complete a frase —
  capa, como jogar, criar sala, entrar na sala, som, apresentador Turi
  e atualização no app. Nenhum outro jogo na superfície (nem "em
  breve" com lista de removidos).
- **Sala multiplayer local**: anfitrião cria a sala na rede Wi-Fi, QR
  de entrada `/join` e QR de instalação `/install` separados, página
  própria de instalação e APK servidos pelo celular anfitrião, lobby
  com prontidão, reconexão com token e visão secreta por jogador.
- **Contrato de jogo**: `GameAdapter` (`lib/multiplayer/room.dart`) —
  `start(jogadores)`, `handleAction`, `viewFor` serializável por
  jogador. A sala exige um adaptador; quando o próximo jogo for
  aprovado, ele pluga pelo mesmo contrato sem mudar a plataforma.
- **Identidade Turmora**: índigo/roxo profundo, amarelo, azul, coral e
  menta; motion compartilhado (`lib/ui/motion.dart`); apresentador
  Turi e som (trilha/efeitos, volume e mudo) conduzindo sem travar.
- **Complete a frase**: cartazes tipográficos coloridos, vídeos de
  transição/ambiente, capa e cenas próprias, guia visual "Como jogar"
  coerente com as regras reais. Regras e direção artística detalhadas
  na seção "Complete a frase" mais abaixo neste documento.

### Direção completa do Complete a frase (Cainã, 2026-12-17)

- **Muito divertido, acima de tudo**: arrancar risada a cada rodada;
  profundidade por dentro, fácil entendimento por fora.
- **Frases engraçadas e polêmicas leves, por categoria**: banco grande
  em pt-BR por categoria/tema, polêmica leve do dia a dia para debater
  e rir, **sem ofensa** e sem clichê meio adulto; sorteio sem repetição
  na mesma partida.
- **Climas/modos de partida**: o anfitrião escolhe o clima da noite —
  **família** (leve, todas as idades), **polêmico** (polêmicas leves) ou
  **misto** — e frases e quadros sorteados são coerentes com o clima.
- **Cada rodada é um quadro/desafio diferente**: programa de TV com
  quadros de regra própria em uma frase, em ordem crescente de
  diversão, quadro final em dobro e pódio com celebração. A variedade
  de quadros é o coração do replay.
- **Apresentador guiando por etapas**: o **Turi** conduz abertura,
  anúncio de quadro, escrita, votação, suspense, revelação, placar e
  pódio, com vinhetas e falas no estilo do jogo, sempre puláveis e sem
  deixar o fluxo lento — o jogo ensina jogando.
- **Cinematográfico**: cenas por fase, luz de palco/auditório,
  parallax e profundidade, motion graphics, vídeos de
  transição/ambiente e cartazes tipográficos coloridos como identidade.
  Moderno, flutuante, sem cara de IA.
- **Som completo**: trilha do programa (clima cartaz) + tema nas telas
  neutras, efeito próprio por momento (vinheta, escrita, envio, voto,
  suspense, revelação, contagem, vitória/derrota), ducking de programa
  de TV, volume/mudo persistentes; tudo sintetizado pelo projeto
  (`assets/audio/README.md`, `tool/gerar_sons.py`).
- **Personalização do jogador**: nome e identidade própria
  (avatar/cor/personagem) no lobby, na revelação, no placar e no
  pódio; preferências persistem no aparelho.
- **Configurações do anfitrião**: clima, número de rodadas, tempos de
  escrita/votação e ajustes da partida, com padrões bons para começar
  sem configurar nada.

O restante deste documento é o **registro histórico** das fases
anteriores (A Mansão dos Segredos, catálogo de jogos de festa, marca
Turmora). Vale como memória de decisões; onde conflitar com a direção
acima, vale a direção acima.

---


Jogo de festa de investigação para **4 a 12 jogadores num único celular** passando de mão em mão. Complexo, com suspense crescente, surpresas e várias rodadas, mas descontraído e divertido. Mistura de **Cidade Dorme** (papéis secretos, noite/dia, votação), **Scotland Yard** (ladrão se move em segredo num mapa de cômodos, revelações periódicas, cerco fechando) e **Detetive** (cartas de pista, acusação formal quem/onde/com qual objeto, refutação secreta, dedução anotada em caderno físico).

## Princípios

- **Um único celular** é o mestre do jogo: sabe a verdade, sorteia tudo, narra cada etapa e entrega informação nova a cada vez que passa de mão em mão.
- **Caderno físico**: cada jogador anota no próprio caderno as informações importantes que lê quando pega o celular. A dedução acontece no papel.
- **Decisões, não só história**: toda ação tem custo e troca. Nada de apenas ouvir narrativa em etapas.
- **Replay infinito**: cenário, objeto roubado, personagens, papéis, objetivos secretos, eventos, cartas e pistas são sorteados e combinados a cada partida. As pistas são geradas a partir dos movimentos e ações reais do ladrão, então sempre fazem sentido e nunca repetem a mesma história.
- **Fluxo guiado e intuitivo**: cada tela diz uma coisa só — quem pega o celular agora, o que aconteceu, o que decidir. Telas de "Passe o celular para [nome]" escondem os segredos. Ninguém precisa conhecer as regras antes: o jogo ensina jogando.
- **Visual imersivo**: pintura a óleo clássica/barroca, escuro e ambientado — fundos escuros, vermelho profundo e dourado, molduras douradas ornamentadas, retratos emoldurados, tipografia serifada elegante, luz de vela, vinheta, névoa sutil, transições dramáticas, som e vibração nos momentos de tensão. Sem "cara de IA" e sem visual genérico de app.

## Cenários e mapas

O jogo possui cinco mapas com dez cômodos e conexões próprias: **A Mansão**, **Trem Noturno**, **Navio de Passageiros**, **Teatro Imperial** e **Museu de Antiguidades**. Cada mapa define as coordenadas para desenho, suas ligações, os cômodos elegíveis para o crime, uma locução natural do cenário (por exemplo, “na mansão”, “no trem” ou “no navio”) e um catálogo de contextos narrativos próprios. O sorteio do contexto passa a respeitar o mapa escolhido. A seleção é identificada por `mapId`; o motor expõe `mapName`, `mapRooms` e `mapLinks` para a interface representar o mapa ativo. O padrão inicial permanece na mansão até a interface concluir a integração, evitando desenhar os nomes de um mapa sobre outro.

## Estrutura da partida

1. **Cadastro**: 4 a 12 jogadores (nomes) e duração (número de noites: curta/normal/longa).
2. **Sorteio procedural**:
   - Cenário e objeto roubado sorteados de listas.
   - Personagens com profissão, segredinho bobo e motivo possível (listas grandes).
   - Papéis secretos ajustados ao tamanho do grupo (ver abaixo).
   - Objetivo secreto pessoal para cada jogador.
   - Cartas de pista (personagens/cômodos/objetos) distribuídas entre os jogadores; o trio verdadeiro (ladrão/cômodo/objeto) fica fora das mãos de todos.
   - Mapa de 9 a 12 cômodos conectados (biblioteca, salão de baile, cozinha, jardim, escritório, adega, quarto de hóspedes etc.), legível no celular.
3. **Revelação secreta inicial**: o celular passa de mão em mão; cada jogador vê seu personagem, papel, objetivo secreto e suas cartas, com lembrete para anotar no caderno.
4. **Rodadas** repetidas até o fim:
   - **Noite**: o celular passa jogador a jogador. Cada um lê informação nova importante, gerada a partir da verdade do jogo, e escolhe sua ação em segredo (ver papéis).
   - **Manhã**: anúncio dramático do que aconteceu — novo roubo, alguém silenciado, em noites determinadas o ladrão foi visto perto de um cômodo, pista publicada pelo jornalista. A mansão dispõe de 24 eventos surpresa diferentes, com consequências mecânicas e narrativas.
   - **Evento surpresa** sorteado a cada rodada, com efeito real no jogo: apagão, carta anônima acusando alguém, segundo objeto some, passagem secreta se abre (nova ligação no mapa), convidado desmaia e perde a memória da noite, troca secreta de cartas entre dois jogadores, relógio adiantado (menos tempo de discussão) etc.
   - **Dia**: cronômetro de discussão; **interrogatório formal** opcional (o celular faz perguntas factuais — localização, passagem pelo trajeto e presença no local do crime — ou perguntas de opinião. Só uma resposta incompatível com um fato verificável gera contradição; “Não me lembro” não conta como mentira. As contradições ficam ocultas até a manhã seguinte: revela-se a mais antiga, no máximo uma por manhã, em ordem de criação); **acusação formal** estilo Detetive (quem/onde/com qual objeto) com **refutação secreta** (quem tiver carta que desmente mostra em segredo ao acusador, via passagem do celular); **votação** para expulsar um suspeito. Acusação/voto errado custa **reputação**; reputação baixa faz o voto valer menos. Expulso vira **fantasma da mansão**: continua jogando, envia uma dica anônima por noite e vota com peso menor.
5. **Escalada e fim**: o ladrão fica mais ousado a cada noite (mais movimento, novos roubos), mas deixa mais rastros (pistas melhores). Se sobreviver até o amanhecer da última noite, escapa. A noite final é uma **perseguição pelo mapa** (investigadores declaram cômodos para cercar). Investigadores vencem com acusação formal correta completa ou encurralando o ladrão no mapa.
6. **Tela final**: revelação dramática de papéis e objetivos, placar de pontos (acusações certas, pistas compartilhadas/publicadas, objetivos cumpridos, sobrevivência, reputação) e botão "Jogar de novo" com sorteio completo novo.

## Papéis e ações

Cada personagem tem função e ação específicas:

- **Ladrão**: move-se em segredo para um cômodo vizinho por noite (mais movimentos conforme as noites passam); pode plantar pista falsa ou silenciar um jogador (que perde a ação da noite seguinte ou uma carta). Ao plantar uma pista falsa, escolhe-se um inocente como isca: naquela noite, o detetive vê o ladrão como inocente e a isca como suspeita. O engano termina após essa investigação noturna.
- **Cúmplice** (grupos grandes, ex.: 8+): ajuda o ladrão sem necessariamente saber quem ele é (ex.: uma vez por partida desvia uma investigação ou troca uma carta).
- **Detetive**: investiga um jogador (suspeito/inocente, com limitação) ou um cômodo por noite.
- **Guardião**: protege um jogador de ser silenciado.
- **Mordomo**: descobre quem passou por um cômodo escolhido.
- **Testemunha**: recebe um fragmento de pista verdadeiro a cada noite.
- **Jornalista**: pode publicar uma pista para todos, ganhando pontos.
- **Convidado**: escolhe entre vasculhar um cômodo (acha pista, mas faz barulho e o ladrão fica sabendo), seguir um suspeito (aprende onde ele esteve, com risco de ser silenciado se for o ladrão) ou ficar em segurança (sem informação, sem risco).
- **Fantasma** (expulso na votação): continua no jogo, envia dica anônima por noite, vota com peso menor.
- **Vidente** (a partir de 10 jogadores): uma vez por partida, escolhe um participante vivo e vê em segredo uma carta aleatória da mão dele. A carta não muda de dono.
- **Herdeiro** (a partir de 11 jogadores): uma vez por partida, escolhe um dos oito objetos do caso e descobre em segredo se ele é o objeto roubado.
- **Colecionador** (a partir de 12 jogadores): aliado do ladrão sem saber quem ele é. Uma vez por partida, furta uma carta aleatória da mão de um participante vivo e a incorpora à sua própria mão. O alvo recebe aviso de que perdeu uma carta.

## Catálogo de eventos surpresa

O sorteio escolhe um dos 24 eventos sem repetição até que todo o catálogo tenha sido percorrido. Cada evento altera o estado do jogo ou entrega informação com efeito na dedução:

1. **Apagão na mansão** — prejudica a próxima investigação do detetive e o fragmento da testemunha.
2. **Carta anônima** — acusa publicamente um personagem, sem confirmar se o boato é verdadeiro.
3. **Segundo roubo** — acrescenta um objeto roubado e pontos ao ladrão.
4. **Passagem secreta** — abre uma nova ligação entre dois cômodos.
5. **Desmaio misterioso** — um participante perde as informações da próxima noite.
6. **Cartas trocadas** — dois jogadores trocam uma carta em segredo.
7. **Relógio adiantado** — reduz a discussão para 90 segundos.
8. **Tempestade** — limita o movimento do ladrão e impede que vasculhar faça barulho na próxima noite.
9. **Visita inesperada** — divulga um fragmento verdadeiro do trajeto.
10. **Sino da capela** — revela publicamente uma carta inocente da mão de um jogador.
11. **Vinho derramado** — amplia a discussão para quatro minutos.
12. **Retrato caído** — revela que um objeto não é o objeto roubado.
13. **Ronda dos guardas** — protege um investigador contra silenciamento na próxima noite.
14. **Bilhete da governanta** — entrega a um investigador uma pista privada sobre o cômodo atual do ladrão.
15. **Herança inesperada** — aumenta a reputação e a pontuação de um participante.
16. **Escândalo na varanda** — reduz a reputação de um participante.
17. **Juramento de silêncio** — impede o ladrão de silenciar alguém na próxima noite.
18. **Janela iluminada** — publica um relato verdadeiro sobre o cômodo em que o ladrão passou.
19. **Baile de máscaras** — troca os últimos registros de localização de dois inocentes, criando álibis confusos.
20. **Diário rasgado** — retira uma carta da mão de um jogador e a torna pública.
21. **Voto suspenso** — anula o voto de um participante naquela votação.
22. **Relógio enlouquecido** — reduz a discussão para 60 segundos.
23. **Conselho dos fantasmas** — dobra o peso dos votos dos fantasmas naquela votação.
24. **Rumor contraditório** — entrega em segredo um falso rastro de cômodo a um investigador.

Os efeitos temporários são consumidos na fase apropriada: proteções e bloqueios na noite seguinte; suspensão e reforço de votos na votação do mesmo dia. Cartas reveladas deixam de permanecer na mão do jogador.


## Habilidades especiais de uso único

O Vidente (a partir de 10 participantes) vê uma carta não pública da mão de outro jogador vivo, sem removê-la. O Herdeiro (a partir de 11 participantes) examina um objeto ainda não descartado e descobre se é o objeto roubado. O Colecionador (12 participantes) pertence ao lado do ladrão e furta uma carta não pública da mão de outro jogador vivo, recebendo-a para si e avisando a vítima. Cada poder é usado uma única vez; apagões impedem as habilidades informativas do Vidente e do Herdeiro sem consumi-las.

## Validação de ações e casos extremos

O motor valida cada ação recebida de acordo com o papel, o estado do jogador e o alvo. Fantasmas só podem enviar um sussurro ou descansar; jogadores silenciados ou desmaiados não executam ação naquela noite; o cúmplice só pode desviar uma investigação uma vez e enquanto estiver vivo. O ladrão só pode se mover para um cômodo alcançável naquela noite. Índices inválidos ou ações fora do papel são ignorados sem interromper a partida. Ações que selecionam cartas ou opções de sussurro não são confundidas com deslocamento físico no mapa. Na perseguição final, apenas investigadores vivos e distintos do ladrão podem cercá-lo.

## Objetivos secretos

Cada participante recebe um objetivo pessoal além do papel coletivo. O sorteio deve considerar as ações que o papel realmente pode executar: o detetive recebe objetivos de investigação; o guardião, de proteção ou de ações comuns disponíveis a ele; o mordomo, de vigilância; o jornalista, de publicação; testemunhas e convidados, de exploração ou acompanhamento; o ladrão, de roubo adicional ou silenciamento; e o cúmplice, de ajudar o ladrão a escapar.

Objetivos que dependem de uma ação exclusiva de outro papel não podem ser sorteados. O motor registra a execução das ações relevantes e só concede os pontos do objetivo quando a condição correspondente for cumprida. Objetivos universais, como sobreviver sem ser expulso ou manter reputação alta, podem ser sorteados para qualquer papel.


## Interrogatório e contradições

O interrogatório mistura perguntas factuais, calculadas a partir dos registros da partida, e perguntas subjetivas, destinadas à discussão. Perguntas factuais podem verificar o último cômodo ocupado, a presença no local do crime, a passagem por um cômodo do trajeto do ladrão, a co-localização com outro participante e o contato com o objeto roubado. Perguntas subjetivas não têm resposta verdadeira armazenada e nunca criam contradições automaticamente.

Uma resposta diferente da verdade de uma pergunta factual gera uma contradição privada. A opção “Não me lembro” não gera contradição. A mentira não é exposta no mesmo dia: na manhã seguinte, o motor revela a contradição não revelada mais antiga; no máximo uma contradição aparece por manhã. Assim, várias mentiras ficam numa fila de pistas, em ordem de criação.

## Pistas derivadas do trajeto

Fragmentos recebidos pela testemunha devem apontar para cômodos registrados no histórico real de deslocamento do ladrão (`thiefPath`). Quando houver mais de uma posição registrada, o motor pode sortear um trecho percorrido; quando ainda não houve deslocamento, a pista se refere ao cômodo inicial do crime. Assim, textos de pegadas, portas, ruídos e marcas de passagem não devem apontar para locais aleatórios sem relação com a partida. Pistas sobre o objeto podem complementar esse rastro, mas não devem contradizer o inventário sorteado.

Um evento de desmaio impede que a testemunha receba o fragmento daquela noite. A informação não deve ser entregue retroativamente na rodada seguinte.

## Tecnologia e padrões

- **Flutter** (Android), igual aos outros apps do Cainã. `applicationId`: `br.com.mansaodossegredos.mansao_dos_segredos`.
- Trabalhar **só na branch `main`**. Código modular, `main.dart` pequeno.
- Interface em **português brasileiro**.
- Testes automatizados passando e `flutter analyze` limpo antes de cada envio.
- APK release via CI do GitHub, com **assinatura fixa** (keystore restaurado do cache do Actions) e release publicada no GitHub a cada versão, para atualizar por cima sem perder dados.
- Backlog priorizado em `ROADMAP.md`; decisões de design registradas neste arquivo.

## Nova direção do Cainã (2026-12-13)

Depois de testar a primeira versão, o Cainã definiu três mudanças de rumo:

1. **Simplificar**: o jogo ficou complexo demais. Fluxo mais direto, uma decisão por tela, menos sistemas simultâneos para aprender; profundidade concentrada nos grupos grandes. Expansão de conteúdo pausada até a base ficar simples e divertida.
2. **Visual moderno**: cards e botões com cantos bem arredondados, elementos flutuantes sobre o conteúdo, transparências e desfoque, barras flutuantes — mantendo a identidade de pintura a óleo clássica escura, vermelho profundo e dourado.
3. **Multiplayer cada um no seu celular**: o celular do anfitrião gera um QR code para os amigos baixarem o jogo e entrarem na partida. O modo de um único celular passando de mão em mão continua existindo.


## Simplificação aprovada pelo Cainã (2026-12-13)

A experiência passa a ter um ciclo curto e previsível: **informação secreta → decisão noturna → notícia da manhã → discussão e voto → próxima noite**. A dedução continua centrada nas cartas, no trajeto secreto do ladrão, nas pistas e na acusação. A partida termina pela identificação do ladrão, pelo cerco na perseguição ou pela fuga ao fim das noites.

### Cortes e fusões registrados

1. **Interrogatório formal e contradições — removidos.** A etapa de perguntas e respostas, a geração de verdades factuais, a fila de mentiras e a revelação atrasada de uma contradição foram retiradas. A conversa presencial durante a discussão continua livre, sem sistema de interrogatório dentro do app.
2. **Objetivos secretos individuais e pontuação paralela — removidos.** Não haverá um segundo conjunto de missões individuais nem cálculo de objetivos no fim. A condição de vitória coletiva e a revelação dos papéis encerram a partida.
3. **Reputação e voto ponderado — removidos.** Todo participante ativo tem exatamente um voto. Não há ajuste de peso por reputação, nem bônus/penalidades de pontuação.
4. **Fantasma como papel ativo — removido.** Quem for expulso deixa de agir e votar; não recebe ação noturna, sussurro nem voto especial.
5. **Refutação secreta da acusação — removida.** A acusação passa a ser uma decisão direta: se o trio estiver correto, os investigadores vencem; se estiver errado, o jogo continua. Não há etapa de passagem do aparelho para mostrar uma carta ao acusador.
6. **Habilidades especiais do ladrão — removidas.** O ladrão mantém o movimento secreto no mapa como sua decisão central. Silenciamento, pista falsa com alvo-isca e roubo adicional deixam de ser ações distintas. Com isso também saem proteção contra silenciamento, desvio por silêncio, desmaio, bloqueios temporários e estados correlatos.
7. **Eventos de efeito encadeado — fundidos.** O catálogo de 24 eventos com alterações de mapa, troca/retirada de cartas, relógios, reputação, suspensões, proteções e condições para a noite seguinte deixa de existir. Será substituído por poucos acontecimentos imediatos e transparentes, limitados a acrescentar uma pista pública ou divulgar uma informação verdadeira. Não haverá efeitos que precisem ser lembrados várias fases depois.
8. **Configuração de duração — simplificada.** A partida padrão passa a ter cinco noites; durações alternativas ficam fora do fluxo principal enquanto a base é validada.

### Elementos preservados

- 4 a 12 participantes e modo de um único aparelho.
- Cinco mapas existentes, sem criar novos cenários.
- Sorteio secreto do ladrão, local e objeto; cartas distribuídas e trio verdadeiro fora das mãos.
- Deslocamento noturno secreto do ladrão e histórico de trajeto.
- Informações privadas por papel e pistas públicas de manhã.
- Investigação, exploração e habilidades já existentes ficam congeladas nesta etapa, salvo remoção de dependência direta dos sistemas cortados.
- Acusação direta, votação simples e perseguição final como formas de encerrar a investigação.
- No multiplayer local, o anfitrião mantém o estado autoritativo; cada aparelho recebe somente a visão pública e as informações privadas do próprio jogador.

A simplificação não autoriza expansão de conteúdo. Não criar papéis, cenários, eventos ou catálogos novos nesta etapa.

## Estado serializável e multiplayer local

O aparelho anfitrião é a autoridade da partida na rede Wi-Fi local. O estado integral é persistido apenas nele; os dispositivos dos participantes recebem projeções filtradas.

- `Game.toJson()` registra o snapshot privado completo, com versão de esquema, estado do gerador aleatório, solução, cartas, mensagens privadas, fase e decisões recebidas. `Game.fromJson()` reconstrói a partida e permite continuar sem novo sorteio.
- O gerador pseudoaleatório tem estado exportável, para que eventos e escolhas posteriores permaneçam reproduzíveis após reconexão.
- Cada jogador tem ID estável (`p0`, `p1` etc.) dentro da partida. A camada de rede do anfitrião associa cada conexão autenticada ao ID; o cliente não pode declarar outro ID no corpo da ação.
- `publicView()` omite ladrão, local e objeto verdadeiros, papéis, personagens privados, mãos, caixas postais e localização secreta do ladrão até o fim.
- `privateViewFor(playerId)` acrescenta somente papel, identidade narrativa, cartas, mensagens e estado de habilidades do próprio jogador.
- `submitPlayerAction()` aceita ações por identidade estável e só na fase noturna; valida papel, alvo vivo, alcance, uso único e duplicidade.
- `submitPlayerAccusation()` valida identidade, fase, alvo e uma acusação por participante na rodada. `submitVote()` aceita um voto/abstenção por participante ativo. `submitChaseChoice()` valida uma posição por participante na perseguição.
- O anfitrião chama `resolveSubmittedNight()`, `resolveSubmittedVotes()` e `resolveSubmittedChase()` apenas quando todos os participantes ativos enviaram a decisão da fase. Envios pendentes são incluídos no snapshot para permitir retomada.
- **Segurança:** `toJson()` contém a solução e todos os segredos; nunca transmiti-lo aos clientes. A rede transmite `publicView()` e apenas a `privateViewFor()` do jogador autenticado.

### Ajuste de equilíbrio — maioria absoluta

A votação continua tendo um voto por participante ativo, mas só expulsa alguém quando o candidato alcança maioria absoluta do total de participantes ativos: `floor(ativos / 2) + 1`. Empate ou votos insuficientes não expulsam ninguém; a partida segue. `VoteResult.requiredVotes` informa o número mínimo necessário. A intenção é evitar expulsões por voto isolado/minoria, que na primeira simulação favoreciam excessivamente os investigadores.

## Dois modos de jogo (direção do Cainã, 2026-12-13)

Depois de testar a 1.2.0, o Cainã definiu que o app terá **dois modos**:

1. **Modo simples — um celular, estilo Cidade Dorme tradicional**, com mais
   opções de personagens e ações: à noite cada papel acorda e age (ladrão
   faz uma vítima sumir, detetive investiga, guardião protege, etc.); de dia,
   discussão e votação para expulsar um suspeito. Vitória clara: convidados
   vencem expulsando todos os ladrões; ladrões vencem ao igualar os
   convidados. Sem mapa, cartas ou reputação: rápido de aprender e jogar.
2. **Modo complexo — cada um no seu celular**: o jogo de investigação
   completo (mapa de cômodos, cartas de pista, acusação quem/onde/com o quê,
   eventos surpresa, perseguição final), com multiplayer por QR code na
   mesma rede Wi-Fi e o celular do anfitrião gerando a sala.

O refinamento de estilo visual fica com o ChatGPT, mantendo pintura
clássica escura, vermelho profundo e dourado, elementos flutuantes, cantos
arredondados e transparências.

Além do round-trip integral, testes de reconexão restauram fases incompletas: votos recebidos parcialmente e escolhas parciais de perseguição. Após reconstruir `Game.fromJson()`, o anfitrião recebe as decisões restantes e resolve a fase uma única vez, sem perder ou duplicar envios.

## App completo de jogos de festa (direção do Cainã, 2026-12-13)

O app passa a ser um **app completo de jogos de festa em grupo, com várias
opções de jogos**, na mesma identidade de pintura clássica escura, vermelho
profundo e dourado, elementos flutuantes, cantos arredondados,
transparências e vídeos de transição.

- Tela inicial como **catálogo de jogos**: cards grandes por jogo,
  jogadores cadastrados uma vez e reaproveitados, placar geral da noite.
- Jogos: **Cidade Dorme** (simples, um celular), **investigação complexa**
  (cada um no seu celular, QR code na rede Wi-Fi) e, em seguida,
  **Impostor**, **Quem sou eu?**, **Mímica**, **Eu nunca**,
  **Verdade ou desafio** e **Quiz**, na ordem que o Cainã escolher.

### Ajuste: jogos divertidos, cada um com arte própria (2026-12-13)

"Eu nunca" e "Verdade ou desafio" **não entram**: nada de jogos clichês
meio adultos. O catálogo é de jogos de grupo divertidos e competitivos:
**Stop**, **desenho** (desenhar e adivinhar), **complete a frase**
competitivo, **Impostor**, **Quem sou eu?**, **Mímica** e **Quiz**, além
dos dois modos da Mansão.

**Cada jogo tem direção artística própria** (paleta, tipografia, texturas e
clima distintos), dentro de um app coeso: pintura clássica escura para
Cidade Dorme/investigação; papel pautado e tinta para o Stop; caderno de
esboços em aquarela para o desenho; cartazes tipográficos coloridos para o
complete a frase; noir para o Impostor; palco de teatro para a Mímica;
programa de auditório dourado para o Quiz; retratos em cores vivas para o
Quem sou eu?.

### Todos os jogos cada um no seu celular, via QR code (2026-12-13)

Todos os jogos do catálogo são para **cada um jogar no seu próprio
celular**, entrando pelo **QR code** do anfitrião na mesma rede Wi-Fi: o
celular do anfitrião cria a sala, mostra QR code para baixar o jogo e QR
code/código para entrar, e coordena a partida como autoridade, enviando a
cada jogador só a sua visão secreta. O modo de um celular passando de mão
em mão é apenas reserva. Todo motor de jogo nasce com estado
serializável, visão por jogador e ações validadas.

### Vídeos, animações e imagens em todos os jogos (2026-12-13)

**Vídeos de transição, animações de interface e imagens fazem parte de
todos os jogos do catálogo**, cada um seguindo a direção artística própria
do jogo: abertura, fases principais e desfecho com vídeo curto pulável,
cards e revelações animados, capa e fundos ilustrados no estilo do jogo.

## Complete a frase — primeiro jogo novo (2026-12-13)

> Registro da construção original. A direção vigente do jogo é a da
> seção "Direção completa do Complete a frase (Cainã, 2026-12-17)" no
> topo deste documento; onde esta seção conflitar com ela (banco de
> frases, quadros, climas, personalização, configurações), vale o topo.

Construído de ponta a ponta pelo Muse (ChatGPT descansando), já no
formato definitivo: cada um no seu próprio celular, entrando pelo QR
code do anfitrião, sobre a infraestrutura multiplayer existente.

### Regras

- De 3 a 12 jogadores. Rodadas configuráveis pelo anfitrião (padrão 5),
  tempo de escrita (padrão 60s) e de votação (padrão 30s).
- A cada rodada, uma frase incompleta engraçada aparece para todos ao
  mesmo tempo. Cada um escreve a continuação no próprio celular e pode
  trocar a resposta até o tempo acabar. A fase encerra quando todos
  respondem ou o cronômetro zera.
- Quem não responde a tempo é substituído pelo **Robô da Mansão**, com
  uma resposta automática engraçada que entra na votação e acumula
  pontos no placar como qualquer jogador (pode até vencer).
- Votação: respostas embaralhadas e anônimas em cards; cada um vota na
  mais engraçada, sem poder votar na própria, podendo trocar o voto até
  o fim da fase.
- Pontos: 100 por voto recebido e bônus de 50 para a(s) resposta(s)
  mais votada(s) da rodada; em empate, todas as empatadas ganham o
  bônus. Resultados revelam autores, votos e pontos; placar acumulado e
  pódio final, com "jogar de novo" na mesma sala pelo anfitrião.
- Banco de 132 frases em pt-BR em 6 categorias (cotidiano, escola e
  trabalho, família, animais, comida, tecnologia), sorteio sem repetição
  na mesma partida.

### Direção artística própria

**Cartazes tipográficos coloridos**: letras grandes e expressivas,
paleta vibrante (amarelo, rosa choque, turquesa, laranja, verde, azul)
sobre roxo profundo, cards como cartazes de papel creme com borda grossa
de tinta, sombra dura deslocada e leve rotação de cartaz colado na
parede, clima de programa de humor. Distinta do vermelho/dourado da
mansão.

Mídia no estilo do jogo: vídeos de transição de abertura, votação,
resultados e pódio, vídeo ambiente na fase de escrita
(`assets/videos/complete-frase/`), capa/cartaz e fundo próprios
(`assets/images/complete-frase/`). Animações: cards de respostas entram
em cascata, contagem regressiva pulsante com barra, revelação de votos
com confetes e pódio com colunas que crescem.


## Marca geral da plataforma — Turmora (direção do Cainã, 2026-12-13)

**Turmora** é o nome da plataforma e do aplicativo como um todo. **A Mansão dos Segredos** é apenas um dos jogos do catálogo, não a identidade do aplicativo. A marca Turmora deve aparecer no ícone, nome instalado, tela inicial, navegação geral, página de instalação e infraestrutura compartilhada.

- Símbolo próprio: três participantes reunidos em torno de uma estrela/ideia. Wordmark **TURMORA** e assinatura “Jogos para jogar junto”.
- Paleta da plataforma: índigo e roxo profundo como base; amarelo, azul, coral e menta como cores de jogo. A linguagem é moderna, social, clara e acolhedora; não usa molduras góticas nem a pintura escura da Mansão como identidade geral.
- O catálogo Turmora apresenta cada jogo como uma experiência independente. Cada jogo mantém sua própria direção artística: a pintura clássica escura, vermelho e dourado continuam pertencendo a **A Mansão dos Segredos**; **Complete a frase** e os demais títulos preservam suas paletas e ilustrações próprias.
- O nome público no Android é **Turmora**. O modo Cidade Dorme tem paleta noturna própria (azul-marinho, luz de lua, azul, coral e menta), enquanto o lobby, leitor de QR e salas compartilhadas usam a identidade Turmora. O applicationId técnico continua br.com.mansaodossegredos.mansao_dos_segredos para não quebrar atualizações instaladas; não confundir o identificador legado do pacote com o nome da marca.
- **Instalação durante partidas — somente rede local:** o celular anfitrião serve a página HTML `/install` e o APK em `/download` pelo mesmo servidor HTTP da sala. Nenhuma página pública, Netlify, domínio, acesso à internet ou link do GitHub é usado.
- **QRs distintos:** instalação usa `/install?code=CODIGO`; entrada usa `/join?code=CODIGO`. O leitor interno reconhece apenas o caminho `/join`, para que um QR de instalação nunca seja confundido com um convite de sala.
- **APK embarcado:** o workflow faz um primeiro build de bootstrap, copia o APK gerado para `assets/installer/Turmora.apk` e executa um segundo build. O APK final contém a cópia de instalação. O anfitrião carrega esse asset e o transmite com `Content-Type: application/vnd.android.package-archive` e nome `Turmora.apk`.
- O pacote Android continua com o applicationId e a assinatura estáveis. O APK compartilhado é a versão de bootstrap correspondente ao mesmo código, versão e assinatura do APK final; ele não contém a si próprio, evitando uma dependência recursiva.
- O QR de instalação só é mostrado quando o asset está presente no build. Em builds locais sem o asset, a tela informa a indisponibilidade sem oferecer um endereço externo.
