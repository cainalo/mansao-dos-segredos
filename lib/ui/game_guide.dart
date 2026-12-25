/// Guia visual "Como jogar" dos jogos da Turmora (REMATE, STOP,
/// RABISCO, FARSANTE, CORPO FALA e CODINOME — nomes criativos
/// decididos pelo Cainã em 2026-12-19, sempre com subtítulo
/// descritivo pequeno junto; ids/slugs internos não mudam).
///
/// Direção do Cainã: profundidade por dentro, fácil entendimento por
/// fora — e apresentação cinematográfica, como o resto do programa.
/// O guia é visual e por etapas: objetivo em uma frase, passos
/// numerados em cartazes,
/// seções sobre modos, configurações do anfitrião, personalização,
/// quadros, climas, robô e rodada final, como vence e uma dica — no
/// mesmo estilo de cartazes tipográficos coloridos do jogo: papel
/// creme, borda grossa de tinta, sombra dura e leve rotação.
///
/// A API pública é a mesma de antes ([GameGuide], [turmoraGameGuides],
/// [gameGuideBySlug] e [showGameGuide]); a busca aceita os dois slugs
/// do Complete a frase (`ultima-palavra`, usado pelo catálogo, e
/// `complete-a-frase`, o identificador da sala).
///
/// Cada guia carrega a [GuiaIdentidade] do próprio jogo (fundo,
/// destaque, papel, tinta e acentos) — a mesma paleta da tela do jogo
/// e do card na home. É essa identidade que pinta a folha do guia:
/// Desenho em verde-petróleo/guache de ateliê, Impostor em noir
/// preto/vermelho/dourado, Mímica em bordô/dourado de teatro e Quem
/// sou eu? no verde-gaveta do arquivo de identidades.
library;

import 'package:material_ui/material_ui.dart';

/// Identidade visual de um jogo para a folha do guia e o card da home.
///
/// Os valores espelham as paletas das telas de cada jogo (ateliê do
/// Desenho, noir do Impostor, teatro da Mímica, arquivo do Quem sou
/// eu?) sem importar as telas — assim home, guia e jogo falam a mesma
/// cor e nenhum dos três volta ao molde genérico.
///
/// Nomes exibidos (2026-12-19): Complete a frase → REMATE, Stop →
/// STOP, Desenho → RABISCO, Impostor → FARSANTE, Mímica → CORPO
/// FALA, Quem sou eu? → CODINOME. [GameGuide.title] é o nome
/// criativo e [GameGuide.subtitle] o descritivo pequeno; slug,
/// gameId, rotas e protocolo continuam os antigos.
class GuiaIdentidade {
  const GuiaIdentidade({
    required this.fundo,
    required this.fundoClaro,
    required this.destaque,
    required this.destaqueSecundario,
    required this.papel,
    required this.tinta,
    required this.acentos,
  });

  /// Fundo escuro da folha/card (véu da base do card na home).
  final Color fundo;

  /// Fundo claro do gradiente da folha.
  final Color fundoClaro;

  /// Cor-assinatura: borda/sombra do card, chip, botão e filetes.
  final Color destaque;

  /// Segunda cor-assinatura (título do guia, detalhes do card).
  final Color destaqueSecundario;

  /// Papel dos passos/cartazes do guia.
  final Color papel;

  /// Tinta do texto sobre [papel] e dos contornos.
  final Color tinta;

  /// Acentos que giram pelos passos e notas, na paleta do jogo.
  final List<Color> acentos;

  Color acento(int index) => acentos[index % acentos.length];
}

/// Guia curto de um jogo.
class GameGuide {
  const GameGuide({
    required this.slug,
    required this.title,
    this.subtitle = '',
    required this.objective,
    required this.steps,
    required this.win,
    required this.tip,
    this.sections = const [],
    this.capa = 'assets/images/complete-frase/capa.webp',
    this.identidade = const GuiaIdentidade(
      fundo: Color(0xFF2B1055),
      fundoClaro: Color(0xFF3D1A78),
      destaque: Color(0xFFFFC400),
      destaqueSecundario: Color(0xFFFF2E88),
      papel: Color(0xFFFFF6E5),
      tinta: Color(0xFF1D1440),
      acentos: [
        Color(0xFFFF2E88),
        Color(0xFF00C2C7),
        Color(0xFFFF7A1A),
        Color(0xFF7ED957),
        Color(0xFF3E7BFA),
        Color(0xFFFFC400),
      ],
    ),
  });

  /// Identificador estável, usado também nos testes de cobertura.
  final String slug;

  /// Nome criativo exibido (ex.: REMATE, RABISCO).
  final String title;

  /// Subtítulo descritivo pequeno exibido junto do nome
  /// (ex.: "complete a frase", "desenho em cadeia").
  final String subtitle;

  /// Objetivo em uma frase.
  final String objective;

  /// Passos numerados de como a partida acontece.
  final List<String> steps;

  /// Como se vence (ou como termina bem).
  final String win;

  /// Dica rápida para a primeira partida.
  final String tip;

  /// Seções extras do guia (modos, configurações, personalização…),
  /// exibidas depois dos passos, cada uma em seu cartaz.
  final List<({String title, String body, IconData icon})> sections;

  /// Capa do jogo exibida no topo da folha do guia.
  final String capa;

  /// Paleta própria do jogo (folha do guia + card da home).
  final GuiaIdentidade identidade;
}

/// Guia do Complete a frase, coerente com as regras atuais do motor e
/// da tela: sem apresentador, uma tela de explicação por rodada,
/// votação cinematográfica confronto por confronto, 5 modos de partida (clássico, polêmica, família, relâmpago e
/// maratona) com climas próprios, configurações completas do anfitrião
/// por etapas, personalização com avatar e cor visível nas revelações
/// e no pódio, 3 a 12 jogadores, pontos por voto e bônus configuráveis
/// (padrão 100/+50), rodada final em dobro opcional e o Robô da Mansão
/// opcional substituindo quem não responde a tempo.
const GameGuide completeFraseGuide = GameGuide(
  slug: 'ultima-palavra',
  title: 'REMATE',
  subtitle: 'complete a frase',
  objective: 'Vencer confrontos um contra um com o final mais engraçado e conquistar os votos da turma.',
  steps: [
    'De 3 a 12 pessoas, cada uma no seu celular, na mesma rede Wi-Fi. '
        'Antes de entrar, escolha seu personagem e sua cor: é o seu '
        'avatar que aparece nas revelações, no placar e no pódio!',
    'O anfitrião monta a partida por etapas: modo '
        'da noite (clássico de clima misto, família sem polêmica, '
        'polêmico, relâmpago ou maratona), ritmo (rodadas e relógios), '
        'temas e regras da casa '
        'e um resumo final — ou toca em Jogar rápido e começa já. '
        'Depois mostra os QR codes para a turma entrar.',
    'Cada rodada é um quadro diferente, explicado numa tela só '
        'antes de começar: a regra em uma frase, sem pressa para ler '
        '— o relógio só corre depois do seu toque. Os quadros vão '
        'ficando mais divertidos!',
    'Etapa Escreva: cada jogador recebe DUAS frases secretas e '
        'pode trocar entre elas quando quiser — travou numa, vai '
        'para a outra e volta depois. Outra pessoa recebeu a mesma '
        'frase que você, mas ninguém sabe quem. Travou de vez? Use '
        'a resposta pronta, escrita para aquela frase, valendo '
        'metade dos pontos. Quem não responder pode ser substituído '
        'pelo Robô da Mansão, se ele estiver ligado.',
    'Etapa Vote: um contra um, em cena de programa! Primeiro '
        'aparece a frase, depois as duas respostas como cartazes '
        'anônimos, sem dizer quem escreveu — a turma vota na mais '
        'engraçada e só na revelação descobre os autores. Os dois '
        'autores não votam no próprio confronto. No padrão, cada '
        'voto vale 100 pontos e quem vence o confronto ganha um '
        'bônus de 50. Perdeu mas recebeu votos? Pontua também.',
    'Etapa Revele: logo depois de votar, a cena revela quem '
        'escreveu cada resposta, quem votou em quem, um a um, e a '
        'distribuição de pontos do confronto. '
        'Só então entra o próximo confronto — tudo é mostrado na '
        'hora, sem ficar para depois.',
    'Na rodada tripla, cada frase pede TRÊS itens — tipo três '
        'coisas que você diria para um assaltante não te assaltar. '
        'A final também é tripla e, se o dobro estiver ligado, vale '
        'o dobro: virada possível até o fim. Depois vem o pódio!',
  ],
  sections: [
    (
      title: 'Modos de partida',
      icon: Icons.live_tv_rounded,
      body:
          'Clássico: o programa completo, clima misto, 5 rodadas. '
          'Polêmica: opiniões leves em destaque, para debater e rir. '
          'Família: sem polêmica, para todas as idades. '
          'Relâmpago: 3 rodadas e relógio apertado. '
          'Maratona: 12 rodadas, passando por todos os quadros. '
          'Escolher o modo já acerta clima, rodadas e tempos.',
    ),
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Depois do modo, o anfitrião ajusta o ritmo (rodadas, tempo '
          'de escrita e de votação), os temas das frases (tudo ligado '
          'é o padrão), o robô ligado ou desligado, a rodada final em '
          'dobro e a pontuação (pontos por voto e bônus da mais '
          'votada). No fim, um resumo mostra o programa da noite '
          'antes de criar a sala.',
    ),
    (
      title: 'Seu avatar no palco',
      icon: Icons.emoji_emotions_rounded,
      body:
          'Personagem, cor e apelido ficam salvos no seu celular e '
          'valem para todas as partidas. Na apresentação de cada '
          'confronto, na revelação, no placar e no pódio, seu avatar '
          'aparece com destaque. Capriche!',
    ),
    (
      title: 'Quadros e climas',
      icon: Icons.auto_awesome_rounded,
      body:
          'Cada rodada é um quadro: completar a frase, rodada tripla '
          '(três itens), uma palavra só, a pior desculpa, título de '
          'filme, legenda, slogan absurdo e muito mais, sem repetir '
          'em sequência. Algumas frases citam o nome de quem está '
          'jogando — aí a brincadeira é com a própria turma! O clima filtra o tom: '
          'família barra as polêmicas leves, polêmica as coloca em '
          'destaque e misto libera tudo.',
    ),
    (
      title: 'Robô e rodada final',
      icon: Icons.smart_toy_rounded,
      body:
          'Com o Robô da Mansão ligado, quem não responde a tempo '
          'entra com a resposta dele — mas só a melhor resposta do '
          'robô pontua, e pela metade, para ele não dominar. '
          'Desligado, quem não responde fica sem resposta. E a '
          'rodada final em dobro multiplica tudo, bônus incluído.',
    ),
  ],
  win:
      'Vence quem somar mais pontos ao fim das rodadas — e cuidado: '
      'se o Robô da Mansão estiver ligado e pontuar mais que todo '
      'mundo, ele vence a noite.',
  tip:
      'Respostas curtas e absurdas costumam ganhar da explicação longa. '
      'E guarde uma ideia boa para a rodada final!',
);

/// Guia do Stop, coerente com as regras e as telas do jogo: letra
/// sorteada com suspense na explicação da rodada (só avança no
/// toque, relógio pausado), escrita simultânea cada um no seu
/// celular, botão STOP com graça curta para os outros terminarem,
/// validação pela turma categoria por categoria, pontos por
/// resposta única/repetida/inválida e bônus de quem deu STOP, modos
/// clássico/família/polêmico leve/relâmpago/maratona, configurações
/// do anfitrião por etapas e solo simulado com bots.
const GameGuide stopGuide = GameGuide(
  slug: 'stop',
  title: 'STOP',
  subtitle: 'categorias com a letra',
  capa: 'assets/images/stop/capa.webp',
  identidade: GuiaIdentidade(
    fundo: Color(0xFF120D2B),
    fundoClaro: Color(0xFF211744),
    destaque: Color(0xFFD62839),
    destaqueSecundario: Color(0xFFFFC83D),
    papel: Color(0xFFFFF8EB),
    tinta: Color(0xFF1B2A5C),
    acentos: [
      Color(0xFFD62839),
      Color(0xFF1976D2),
      Color(0xFF2EA471),
      Color(0xFFFFC83D),
      Color(0xFF7B2FF7),
      Color(0xFF0097A7),
    ],
  ),
  objective:
      'Preencher todas as categorias com a letra sorteada antes da '
      'turma, apertar STOP e somar mais pontos que todo mundo.',
  steps: [
    'De 1 a 12 pessoas: sozinho contra a turma simulada ou cada um '
        'no seu celular, na mesma rede Wi-Fi. Antes de entrar, '
        'escolha seu personagem e sua cor: é o seu avatar que '
        'aparece na validação, no placar e no pódio!',
    'O anfitrião monta a partida por etapas: modo (clássico, '
        'família, polêmico leve, relâmpago ou maratona), as '
        'categorias (ele marca as que entram a partir das '
        'sugestões do jogo e das categorias da turma — nada entra '
        'imposto), ritmo (rodadas, tempo de escrita e categorias '
        'por rodada) e regras (letras difíceis ou não). No lobby, '
        'cada jogador pode sugerir uma categoria para o anfitrião '
        'incluir ou não, e a partida só começa com categorias '
        'suficientes escolhidas.',
    'Cada rodada começa com uma tela só de explicação: a roleta '
        'sorteia a letra com suspense e mostra as categorias da '
        'rodada, sem pressa para ler — o relógio só corre depois '
        'do seu toque.',
    'Escreva uma resposta começando com a letra sorteada para cada '
        'categoria, contra o relógio. Pode trocar de categoria '
        'quando quiser: travou numa, vai para outra e volta depois.',
    'Preencheu tudo? Aperte o botão STOP! A rodada entra numa graça '
        'curta para os outros terminarem o que der — e quem deu '
        'STOP ganha bônus — e enviar é enviar: suas respostas '
        'travam na tela, sem editar depois. Se o tempo acabar '
        'antes, a rodada fecha do mesmo jeito.',
    'Na validação, a turma confere categoria por categoria, com '
        'o celular deitado: toda resposta respondida já nasce '
        'valendo (só a letra sozinha nasce inválida, e quem não '
        'respondeu nem aparece). Ninguém vê quem escreveu: respostas '
        'iguais aparecem uma vez só, e o toque vale para todas elas '
        'de uma vez. Toque numa resposta para derrubar ou recuperar '
        '— a maioria decide — e toque em Confirmar. '
        'Sem relógio empurrando: só avança quando todo mundo '
        'confirmar.',
    'Pontos: resposta válida que só você deu vale mais; se outra '
        'pessoa deu a mesma, vale menos; inválida não pontua. '
        'Depois vem o placar da rodada, que também só avança '
        'quando todos confirmarem — e, no fim das rodadas, o '
        'pódio!',
  ],
  sections: [
    (
      title: 'Modos de partida',
      icon: Icons.edit_note_rounded,
      body:
          'Clássico: a adedonha de sempre, categorias variadas. '
          'Família: categorias leves para todas as idades. Polêmico '
          'leve: categorias de opinião boba para a validação virar '
          'debate. Relâmpago: poucas rodadas e relógio apertado. '
          'Maratona: muitas rodadas e cartela cheia. Escolher o '
          'modo já acerta rodadas, tempo e categorias.',
    ),
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Depois do modo, o anfitrião monta a lista de categorias '
          'marcando as sugestões do jogo e as categorias da turma '
          'guardadas no aparelho (dá para criar e apagar), ajusta '
          'o ritmo (rodadas, tempo de escrita e categorias por '
          'rodada) e decide se as letras difíceis (K, W, X, Y, Z) '
          'entram no sorteio. No lobby, cada jogador sugere uma '
          'categoria e o anfitrião inclui ou não; o sorteio das '
          'rodadas fica dentro da lista escolhida, sem repetir '
          'enquanto houver categorias novas.',
    ),
    (
      title: 'Jogar sozinho',
      icon: Icons.smart_toy_rounded,
      body:
          'Sem turma por perto, jogue contra jogadores simulados: '
          'eles sugerem categorias antes da partida (você escolhe '
          'quais entram), escrevem, apertam STOP e clicam na '
          'validação como gente de verdade. Escolha quantos bots '
          'entram e o ritmo da partida.',
    ),
    (
      title: 'Seu avatar na cartela',
      icon: Icons.emoji_emotions_rounded,
      body:
          'Personagem, cor e apelido ficam salvos no seu celular e '
          'valem para todas as partidas. Na validação, no placar e '
          'no pódio, seu avatar aparece junto das suas respostas.',
    ),
  ],
  win:
      'Vence quem somar mais pontos ao fim das rodadas — respostas '
      'únicas e STOPs bem dados fazem a diferença.',
  tip:
      'Resposta óbvia todo mundo dá: pense na segunda ideia, a que '
      'ninguém vai repetir. E não enrole na última categoria: '
      'alguém pode dar STOP antes de você!',
);

/// Guia do Desenho (telefone desenhado), noite de 2026-12-17.
const GameGuide desenhoGuide = GameGuide(
  slug: 'desenho',
  title: 'RABISCO',
  subtitle: 'desenho em cadeia',
  capa: 'assets/images/desenho/capa.webp',
  // Ateliê/galeria: parede verde-petróleo e guaches.
  identidade: GuiaIdentidade(
    fundo: Color(0xFF14332E),
    fundoClaro: Color(0xFF2A6157),
    destaque: Color(0xFF2AA198),
    destaqueSecundario: Color(0xFFE9B44C),
    papel: Color(0xFFF7ECD2),
    tinta: Color(0xFF2B2620),
    acentos: [
      Color(0xFFD64541),
      Color(0xFFE9B44C),
      Color(0xFF2AA198),
      Color(0xFF2E5EAA),
      Color(0xFFE85D8A),
      Color(0xFF3E9B6B),
    ],
  ),
  objective:
      'Desenhar, palpitar e ver a corrente virar outra coisa: o '
      'telefone desenhado da turma, cada um no seu celular.',
  steps: [
    'De 3 a 12 pessoas, cada uma no seu celular na mesma Wi-Fi — '
        'ou sozinho contra a turma simulada, que desenha de verdade.',
    'Cada jogador começa uma corrente: escolha um dos 3 temas '
        'sorteados ou escreva o seu, e envie. Enviar é enviar: '
        'travou.',
    'As correntes giram: você recebe um tema (ou o palpite de '
        'alguém) e desenha no canvas, com cores, espessuras, '
        'borracha e desfazer. Depois recebe o desenho de outra '
        'pessoa e escreve o que acha que é — sem ver o tema!',
    'Desenho e palpite alternam até fechar a corrente. O relógio '
        'só corre na hora de desenhar e palpitar; quem já enviou '
        'espera a turma.',
    'Na revelação, com o celular deitado, cada corrente aparece '
        'passo a passo: tema, desenho, palpite, desenho… A turma '
        'confirma para passar ao próximo passo, sem pressa.',
    'No fim, vote no desenho ou palpite mais engraçado (um '
        'finalista de cada corrente). Cada voto vale 100 pontos '
        'para o autor, e palpite que acerta o tema original rende '
        'bônus para quem palpitou e para quem desenhou.',
  ],
  sections: [
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Comprimento da corrente (curta, média ou completa), '
          'tempo de desenho e de palpite, categorias de temas '
          'ligadas ou desligadas, tema próprio e votação. Temas '
          'criados pela turma ficam guardados no aparelho e entram '
          'no sorteio das próximas partidas.',
    ),
    (
      title: 'Jogar sozinho',
      icon: Icons.smart_toy_rounded,
      body:
          'Os bots escolhem temas, desenham com traço próprio '
          '(casa, gato, foguete…), palpitam e votam com viés de '
          'personalidade. Dá para testar o jogo inteiro sozinho.',
    ),
  ],
  win: 'Vence quem somar mais pontos entre votos e acertos de tema.',
  tip:
      'Desenho simples e grande se entende melhor que desenho '
      'detalhado e pequeno. E palpite absurdo costuma render o '
      'voto mais engraçado!',
);

/// Guia do Impostor, noite de 2026-12-17.
const GameGuide impostorGuide = GameGuide(
  slug: 'impostor',
  title: 'FARSANTE',
  subtitle: 'quem está blefando?',
  capa: 'assets/images/impostor/capa.webp',
  // Suspense noir: preto quente, vermelho de carimbo, dourado.
  identidade: GuiaIdentidade(
    fundo: Color(0xFF0C0906),
    fundoClaro: Color(0xFF1D150D),
    destaque: Color(0xFFC1272D),
    destaqueSecundario: Color(0xFFD9A441),
    papel: Color(0xFFEADFC2),
    tinta: Color(0xFF241A10),
    acentos: [
      Color(0xFFC1272D),
      Color(0xFFD9A441),
      Color(0xFF7E161C),
      Color(0xFF6B4A2F),
      Color(0xFFB3A184),
    ],
  ),
  objective:
      'Todo mundo sabe a palavra secreta, menos o impostor. Dê '
      'pistas sem entregar o jogo e descubra quem está blefando.',
  steps: [
    'De 4 a 12 pessoas, cada uma no seu celular — ou sozinho '
        'contra a turma simulada. Você pode ser o impostor!',
    'A rodada sorteia uma palavra de uma categoria. Todos veem a '
        'palavra, menos o impostor, que só vê a categoria (se o '
        'anfitrião deixar a dica ligada).',
    'Um por vez, cada jogador escreve UMA palavra de pista, '
        'contra o relógio. Não pode ser a palavra secreta nem '
        'repetir pista já dada. Enviar trava a pista.',
    'Depois das pistas, a turma discute ao vivo: quem deu pista '
        'vaga demais? Quem parecia não saber de nada? A etapa só '
        'avança quando todo mundo confirmar.',
    'Vote em quem você acha que é o impostor. Se ele for o único '
        'mais votado, foi pego — mas ainda pode chutar a palavra '
        'secreta e roubar os pontos. Empate no topo: ele escapou!',
    'Pontos: votou no impostor, +100. Impostor escapou, +200. '
        'Pego mas acertou o chute, +150. A última rodada vale o '
        'dobro.',
  ],
  sections: [
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Rodadas, tempo de pista, dica de categoria para o '
          'impostor, duas voltas de pistas, dois impostores (com '
          '7 ou mais jogadores), última rodada em dobro e as '
          'categorias que entram. Palavras criadas pela turma '
          'ficam guardadas no aparelho.',
    ),
    (
      title: 'Jogar sozinho',
      icon: Icons.smart_toy_rounded,
      body:
          'Os bots dão pistas das associações da palavra, o '
          'impostor disfarça com pista vaga e a votação julga a '
          'suspeita de cada pista — inclusive a sua. Se você for '
          'o impostor, deduza a palavra pelas pistas e disfarce.',
    ),
  ],
  win: 'Vence quem somar mais pontos ao fim das rodadas.',
  tip:
      'Pista boa é específica para quem sabe e vaga para quem não '
      'sabe. Pista óbvia demais entrega a palavra para o impostor!',
);

/// Guia da Mímica, noite de 2026-12-17.
const GameGuide mimicaGuide = GameGuide(
  slug: 'mimica',
  title: 'CORPO FALA',
  subtitle: 'mímica e palpite',
  capa: 'assets/images/mimica/capa.webp',
  // Palco de teatro: veludo bordô, dourado da marquise, marfim.
  identidade: GuiaIdentidade(
    fundo: Color(0xFF42060F),
    fundoClaro: Color(0xFF7A0E22),
    destaque: Color(0xFFA81C34),
    destaqueSecundario: Color(0xFFE3B341),
    papel: Color(0xFFF7EBD2),
    tinta: Color(0xFF33200F),
    acentos: [
      Color(0xFFA81C34),
      Color(0xFFE3B341),
      Color(0xFF7B3FA0),
      Color(0xFF1F7A6D),
      Color(0xFFC25E2E),
      Color(0xFF37579E),
    ],
  ),
  objective:
      'Um atua sem falar, a turma adivinha digitando: acerte '
      'rápido e faça sua vez valer pontos para você e para o ator.',
  steps: [
    'De 3 a 12 pessoas, cada uma no seu celular — ou sozinho: '
        'os bots atuam com pistas visuais e palpitam na sua vez.',
    'Na sua vez de atuar, só você vê a palavra, a categoria e a '
        'dificuldade. Respire, pense no gesto e toque em começar '
        'quando estiver pronto: o relógio só corre atuando.',
    'Atue sem falar nem escrever no ar! A turma digita os '
        'palpites no feed ao vivo; quem acertar primeiro encerra '
        'a vez na hora.',
    'Travou numa palavra? Passe (há um limite por vez) e receba '
        'outra. Na metade do tempo, uma dica extra pode aparecer '
        'para quem palpita.',
    'Na revelação, com o celular deitado, aparecem a palavra, '
        'quem acertou e os pontos. Todo mundo confirma para '
        'passar ao próximo ator.',
    'Pontos: quem acerta leva 100 mais bônus de velocidade; o '
        'ator leva 80 quando alguém acerta. A última volta vale '
        'o dobro.',
  ],
  sections: [
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Voltas, tempo por vez, categorias, dificuldade, dica '
          'de categoria, dica na metade do tempo, passes por vez '
          'e última volta em dobro. Palavras criadas pela turma '
          'ficam guardadas no aparelho.',
    ),
    (
      title: 'Jogar sozinho',
      icon: Icons.smart_toy_rounded,
      body:
          'Quando o bot atua, as pistas visuais aparecem em '
          'sequência e você digita o palpite — mas os outros bots '
          'também palpitam e podem acertar antes. Na sua vez, '
          'atue de verdade: os bots assistem e palpitam no feed.',
    ),
  ],
  win: 'Vence quem somar mais pontos ao fim das voltas.',
  tip:
      'Comece pela categoria com um gesto grande e só depois '
      'detalhe. Quem palpita: digite rápido, palpite errado não '
      'tira ponto!',
);

/// Guia do Quem sou eu?, noite de 2026-12-17.
const GameGuide quemSouEuGuide = GameGuide(
  slug: 'quem-sou-eu',
  title: 'CODINOME',
  subtitle: 'descubra quem você é',
  capa: 'assets/images/quem-sou-eu/capa.webp',
  // Arquivo de identidades: verde-gaveta, papel manila, carimbos.
  identidade: GuiaIdentidade(
    fundo: Color(0xFF0C2B27),
    fundoClaro: Color(0xFF14453C),
    destaque: Color(0xFF177E70),
    destaqueSecundario: Color(0xFFE9B44C),
    papel: Color(0xFFF6E7C8),
    tinta: Color(0xFF20304A),
    acentos: [
      Color(0xFFE9B44C),
      Color(0xFF5FA88F),
      Color(0xFFE07856),
      Color(0xFF6C9BC5),
      Color(0xFFD96C85),
      Color(0xFF9B8BD4),
    ],
  ),
  objective:
      'Todo mundo vê a identidade na sua testa, menos você. '
      'Pergunte sim ou não, deduza e adivinhe quem você é.',
  steps: [
    'De 3 a 12 pessoas, cada uma no seu celular — ou sozinho '
        'contra bots que deduzem por eliminação de verdade.',
    'Cada jogador recebe uma identidade secreta: na sua tela '
        'aparecem as identidades de todos os outros, e a sua '
        'fica como ??? até você acertar.',
    'Na sua vez, faça UMA pergunta de sim ou não: escolha uma '
        'pergunta pronta (o app responde na hora) ou escreva a '
        'sua, que a turma responde votando Sim, Não ou Não sei.',
    'Em vez de perguntar, você pode palpitar quem você é. '
        'Acertou: pontos conforme as perguntas usadas. Errou: '
        'perde a vez e o palpite fica no seu histórico.',
    'O histórico de perguntas e respostas de todo mundo fica '
        'visível — use o dos outros para não repetir pergunta.',
    'A rodada acaba quando todos acertarem ou baterem o teto '
        'de perguntas. Na revelação deitada, todas as '
        'identidades aparecem e a turma confirma para seguir.',
  ],
  sections: [
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Rodadas, categorias de identidades, teto de perguntas '
          'por jogador, tempo por vez e pergunta livre ligada ou '
          'desligada. Identidades criadas pela turma ficam '
          'guardadas no aparelho; para elas, pergunta pronta '
          'responde "não sei".',
    ),
    (
      title: 'Jogar sozinho',
      icon: Icons.smart_toy_rounded,
      body:
          'Os bots eliminam candidatos do banco a cada resposta e '
          'perguntam o que melhor divide as opções — eles acertam '
          'rápido se você enrolar. Pergunta livre sua eles '
          'respondem pelo que sabem da sua identidade.',
    ),
  ],
  win:
      'Vence quem somar mais pontos: acertar com poucas perguntas '
      'vale mais, e o primeiro da rodada ganha bônus.',
  tip:
      'Comece pelas perguntas que dividem o mundo no meio: ser '
      'vivo? humano? de verdade? Só depois afunila.',
);

/// Guia do DEVANEIO (dica, carta e sonho), pedido do Cainã em
/// 2026-12-22: jogo de cartas ilustradas inspirado no clássico de
/// dica e adivinhação, com 192 cartas próprias geradas por IA a
/// pedido do Cainã — nenhuma arte de terceiros.
const GameGuide devaneioGuide = GameGuide(
  slug: 'devaneio',
  title: 'DEVANEIO',
  subtitle: 'dica, carta e sonho',
  capa: 'assets/images/devaneio/capa.webp',
  // Arquipélago de sonhos: noite índigo, lua dourada, coral e turquesa.
  identidade: GuiaIdentidade(
    fundo: Color(0xFF141033),
    fundoClaro: Color(0xFF2A1B5E),
    destaque: Color(0xFFF6C453),
    destaqueSecundario: Color(0xFFFF7A66),
    papel: Color(0xFFFFF3DC),
    tinta: Color(0xFF221243),
    acentos: [
      Color(0xFFF6C453),
      Color(0xFFFF7A66),
      Color(0xFF2EC4B6),
      Color(0xFFB8A9E8),
      Color(0xFF7ED957),
      Color(0xFFFF8FAB),
    ],
  ),
  objective:
      'O narrador dá uma dica para a carta dele. Ache essa carta '
      'no meio das iscas da turma — sem deixar todo mundo achar.',
  steps: [
    'De 3 a 12 pessoas, cada uma no seu celular — ou sozinho '
        'contra bots que dão dica, escolhem isca e votam pelas '
        'etiquetas das cartas.',
    'Cada jogador tem uma mão de cartas ilustradas: cenas de '
        'sonho com ilhas flutuantes, baleias, portas suspensas e '
        'luas douradas, desenhadas pelo próprio app.',
    'Na rodada, o narrador escolhe uma carta da mão e dá uma '
        'dica: uma palavra, uma frase ou um verso. O relógio só '
        'corre respondendo.',
    'Cada outro jogador escolhe da própria mão a carta que '
        'melhor combina com a dica e envia — enviou, travou. '
        'Essas são as iscas.',
    'As cartas vão para a mesa embaralhadas, sem dono, com o '
        'celular deitado. Cada um vota na que acha ser a do '
        'narrador; não vale votar na própria.',
    'Revelação: donos e votos aparecem. Se alguns acharam, '
        'narrador e acertadores ganham +3. Se todo mundo ou '
        'ninguém achou, o narrador não pontua e os outros '
        'ganham +2. Voto na sua isca vale +1.',
  ],
  sections: [
    (
      title: 'Configurações do anfitrião',
      icon: Icons.tune_rounded,
      body:
          'Meta de pontos, teto de rodadas, tempo para responder, '
          'tamanho da mão, mundos do baralho (céu, mar, floresta, '
          'deserto, cidade e gelo) e o modo da dica: livre, uma '
          'palavra só ou frase poética.',
    ),
    (
      title: 'Na noite de jogos',
      icon: Icons.nights_stay_rounded,
      body:
          'O DEVANEIO entra na votação da noite como qualquer '
          'outro jogo: a turma vota nos mundos do baralho e o '
          'anfitrião monta meta e ritmo.',
    ),
  ],
  win:
      'Vence quem bater a meta de pontos primeiro — ou quem '
      'tiver mais ao fim das rodadas.',
  tip:
      'Dica boa é a que alguns acham: óbvia demais entrega o '
      'jogo, impossível demais deixa o narrador sem ponto.',
);

/// Guia do GOLPE — Coup com os nomes em português da edição
/// brasileira e as expansões configuráveis (substituições de
/// elenco e A Reforma), retratos gerados dos 10 personagens.
const GameGuide golpeGuide = GameGuide(
  slug: 'golpe',
  title: 'GOLPE',
  subtitle: 'blefe, moedas e poder',
  capa: 'assets/images/golpe/capa.webp',
  // Corte esmeralda e dourada sobre a caverna da casca.
  identidade: GuiaIdentidade(
    fundo: Color(0xFF06231A),
    fundoClaro: Color(0xFF0E4D38),
    destaque: Color(0xFFF2C14E),
    destaqueSecundario: Color(0xFF2EC4A6),
    papel: Color(0xFFFFF6E0),
    tinta: Color(0xFF12241C),
    acentos: [
      Color(0xFFF2C14E),
      Color(0xFF2EC4A6),
      Color(0xFFB8324A),
      Color(0xFF7A5CFF),
      Color(0xFFFFF6E0),
      Color(0xFF1B1B22),
    ],
  ),
  objective:
      'Você tem duas influências secretas e 2 moedas. Blefe '
      'sobre quem você é, derrube as influências dos outros e '
      'seja o último de pé na Corte.',
  steps: [
    'De 3 a 10 pessoas, cada uma no seu celular — ou sozinho '
        'contra bots que blefam, contestam e bloqueiam.',
    'Na sua vez, as ações normais ficam diretas: Renda +1, '
        'Ajuda Externa +2 ou Golpe de Estado por 7 moedas '
        'derrubando uma influência de alguém.',
    'Para ação de personagem, toque em Usar uma carta, '
        'escolha a carta que vai alegar e depois a ação dela: '
        'Duque taxa +3, Assassino paga 3 e assassina, Capitão '
        'extorque 2, Embaixador troca cartas com a Corte e '
        'Condessa só bloqueia Assassinato. Você não precisa '
        'ter a carta: pode blefar!',
    'Sem tempo: primeiro vem a fase de contestação — todos '
        'contestam ou passam. Blefe perde influência; verdade '
        'faz quem contestou perder e a carta revelada troca '
        'com a Corte.',
    'Depois vem a fase de bloqueio: Ajuda Externa, '
        'Assassinato e Extorsão podem ser bloqueados alegando '
        'o personagem certo — e o bloqueio também pode ser '
        'contestado, com todos contestando ou passando.',
    'Com 10 moedas ou mais, o Golpe de Estado é obrigatório. '
        'Perdeu as duas influências, saiu. O último com '
        'influência vence.',
  ],
  sections: [
    (
      title: 'Expansões',
      icon: Icons.extension_rounded,
      body:
          'Na configuração, troque o Duque por Especulador '
          '(Apostar) ou Burocrata (Cooperar) e o Embaixador por '
          'Inquisidor (Examinar), Bobo da Corte (Desordem) ou '
          'Socialista (Compartilhar).',
    ),
    (
      title: 'A Reforma',
      icon: Icons.account_balance_rounded,
      body:
          'Católicos e Protestantes alternados e o Asilo: mesma '
          'religião não ataca nem bloqueia a Ajuda Externa do '
          'outro. Conversão paga ao Asilo; Corrupção alega não '
          'ter o Duque/substituto e leva o Asilo.',
    ),
    (
      title: 'Na noite de jogos',
      icon: Icons.nights_stay_rounded,
      body:
          'O GOLPE entra na votação da noite como qualquer outro '
          'jogo: a turma vota nas expansões. Sem relógio: cada '
          'fase espera todo mundo responder.',
    ),
  ],
  win: 'Vence o último jogador com influência na Corte.',
  tip:
      'Conte as cartas reveladas: se os três Duques já '
      'apareceram, quem taxar está blefando. Conteste!',
);

/// Guia do PERFIL — baralho de cartas digital para um celular só,
/// passando de mão em mão, para usar com o tabuleiro físico.
const GameGuide perfilGuide = GameGuide(
  slug: 'perfil',
  title: 'PERFIL',
  subtitle: 'só as cartas, um celular só',
  capa: 'assets/images/perfil/capa.webp',
  // Dossiê confidencial: azul tinta, kraft, carimbo vermelho e dourado.
  identidade: GuiaIdentidade(
    fundo: Color(0xFF0E1E33),
    fundoClaro: Color(0xFF1D3A5F),
    destaque: Color(0xFFD9A441),
    destaqueSecundario: Color(0xFFC0392B),
    papel: Color(0xFFF7ECD2),
    tinta: Color(0xFF22303F),
    acentos: [
      Color(0xFFD9A441),
      Color(0xFFC0392B),
      Color(0xFF2E6DA4),
      Color(0xFFC8A165),
      Color(0xFFF7ECD2),
      Color(0xFF7FB069),
    ],
  ),
  objective:
      'Um celular só, passando de mão em mão: o leitor anuncia '
      'a categoria, cada jogador pede um número de dica e tenta '
      'adivinhar pessoa, lugar, coisa ou ano.',
  steps: [
    'De 2 a 6 jogadores, com o tabuleiro físico de vocês. '
        'Monte o baralho no app: categorias e dificuldade.',
    'O leitor pega a carta no celular e anuncia só a categoria: '
        'pessoa, lugar, coisa ou ano. A resposta fica só com ele.',
    'O jogador da vez escolhe um número de 1 a 20 ainda não '
        'escolhido. O leitor toca nesse número e lê o que saiu: '
        'dica ou instrução.',
    'Quem pediu pode dar um palpite. Errou ou passou, o '
        'próximo escolhe outro número, rodando até alguém acertar.',
    'Quem acerta anda no tabuleiro uma casa por dica não usada; '
        'o leitor anda uma casa por dica usada. O contador na '
        'tela mostra usadas e restantes.',
    'Depois, o jogador à esquerda do leitor vira o novo leitor: '
        'toque em próxima carta e passe o celular.',
  ],
  sections: [
    (
      title: 'Com o tabuleiro de vocês',
      icon: Icons.casino_rounded,
      body:
          'O app é só as cartas: casas especiais, fichas e a '
          'chegada ao fim do tabuleiro seguem as regras da '
          'edição que vocês têm.',
    ),
    (
      title: 'Instruções nas cartas',
      icon: Icons.assignment_rounded,
      body:
          'Entre os 20 números há instruções misturadas: avance '
          'ou volte casas, escolha um jogador para avançar ou '
          'voltar, perca sua vez ou ganhe um palpite a qualquer '
          'hora (ficha azul). Nas de avançar e voltar, depois de '
          'cumprir, o jogador palpita normalmente.',
    ),
    (
      title: 'Categorias e dificuldade',
      icon: Icons.tune_rounded,
      body:
          'Pessoa, lugar, coisa e ano, do fácil ao difícil. '
          'Desligue categorias ou limite a dificuldade para '
          'crianças e para a primeira partida.',
    ),
  ],
  win:
      'Vence quem chegar ao fim do tabuleiro; no empate, '
      'decide quem acertar a última carta.',
  tip:
      'Peça números variados: a maior parte das dicas é '
      'indireta, e juntar duas ou três vale mais que chutar '
      'na primeira.',
);

/// Guias exibidos no app, na ordem do catálogo.
const List<GameGuide> turmoraGameGuides = [
  completeFraseGuide,
  stopGuide,
  desenhoGuide,
  impostorGuide,
  mimicaGuide,
  quemSouEuGuide,
  devaneioGuide,
  golpeGuide,
  perfilGuide,
];

/// Busca o guia pelo slug; retorna null se o jogo não tiver guia.
/// Aceita `ultima-palavra` (catálogo), `complete-a-frase` (sala) e
/// `stop`.
GameGuide? gameGuideBySlug(String slug) {
  if (slug == 'complete-a-frase') return completeFraseGuide;
  for (final guide in turmoraGameGuides) {
    if (guide.slug == slug) return guide;
  }
  return null;
}

/// Texto legível sobre [fundo]: tinta do jogo nos acentos claros
/// (dourado, mostarda, guache claro), branco nos escuros.
Color _textoSobre(Color fundo, Color tinta) =>
    fundo.computeLuminance() > 0.32 ? tinta : Colors.white;

/// Abre a folha visual "Como jogar" na identidade do próprio jogo,
/// paginada sem rolagem vertical, com o botão de jogar agora no fim.
///
/// Sem [colors]/[accent], a folha usa a [GuiaIdentidade] do guia
/// (fundo, destaque, papel e acentos do jogo). Quem chama de dentro
/// do jogo pode passar o fundo/destaque da tela; o interior da folha
/// continua na paleta do guia, nunca no molde genérico.
Future<void> showGameGuide(
  BuildContext context,
  GameGuide guide, {
  List<Color>? colors,
  Color? accent,
  VoidCallback? onPlay,
}) {
  final identidade = guide.identidade;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _GameGuideSheet(
      guide: guide,
      colors: colors ?? [identidade.fundoClaro, identidade.fundo],
      accent: accent ?? identidade.destaque,
      onPlay: onPlay == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              onPlay();
            },
    ),
  );
}

/// Folha do guia **paginada** (integração 4.4.0): nada rola na
/// vertical — capa+objetivo, passos agrupados por tamanho, seções
/// e como vence/dica viram páginas com Anterior/Próximo e dots.
/// O REMATE usa a arte vetorial do mural no topo, na paleta do
/// jogo, no lugar da imagem antiga.
class _GameGuideSheet extends StatefulWidget {
  const _GameGuideSheet({
    required this.guide,
    required this.colors,
    required this.accent,
    required this.onPlay,
  });

  final GameGuide guide;
  final List<Color> colors;
  final Color accent;
  final VoidCallback? onPlay;

  @override
  State<_GameGuideSheet> createState() => _GameGuideSheetState();
}

class _GameGuideSheetState extends State<_GameGuideSheet> {
  final _pageController = PageController();
  int _pagina = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _irPara(int pagina, int total) {
    final destino = pagina.clamp(0, total - 1);
    _pageController.animateToPage(
      destino,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  /// Páginas do guia: capa+objetivo, passos (agrupados até ~430
  /// caracteres por página, para caber sem encolher a fonte),
  /// seções uma a uma e o fechamento (como vence + dica).
  List<Widget> _paginas() {
    final guide = widget.guide;
    final identidade = guide.identidade;
    final paginas = <Widget>[_paginaCapa()];

    var grupo = <int>[];
    var tamanho = 0;
    void fecharGrupo() {
      if (grupo.isEmpty) return;
      final indices = grupo;
      paginas.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = 0; j < indices.length; j++) ...[
              _StepPoster(
                number: indices[j] + 1,
                text: guide.steps[indices[j]],
                color: identidade.acento(indices[j]),
                rotation: indices[j].isEven ? -0.01 : 0.01,
                identidade: identidade,
              ),
              if (j < indices.length - 1) const SizedBox(height: 14),
            ],
          ],
        ),
      );
      grupo = [];
      tamanho = 0;
    }

    for (var i = 0; i < guide.steps.length; i++) {
      if (grupo.isNotEmpty && tamanho + guide.steps[i].length > 430) {
        fecharGrupo();
      }
      grupo.add(i);
      tamanho += guide.steps[i].length;
    }
    fecharGrupo();

    // Seções em pares por página: menos páginas, sem rolagem.
    for (var i = 0; i < guide.sections.length; i += 2) {
      paginas.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = i; j < i + 2 && j < guide.sections.length; j++) ...[
              _GuideNote(
                icon: guide.sections[j].icon,
                label: guide.sections[j].title,
                text: guide.sections[j].body,
                color: identidade.acento(j + 2),
                identidade: identidade,
              ),
              if (j == i && i + 1 < guide.sections.length)
                const SizedBox(height: 14),
            ],
          ],
        ),
      );
    }

    paginas.add(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GuideNote(
            icon: Icons.emoji_events_rounded,
            label: 'Como vence',
            text: guide.win,
            color: identidade.destaqueSecundario,
            identidade: identidade,
          ),
          const SizedBox(height: 14),
          _GuideNote(
            icon: Icons.lightbulb_rounded,
            label: 'Dica',
            text: guide.tip,
            color: identidade.destaque,
            identidade: identidade,
          ),
        ],
      ),
    );
    return paginas;
  }

  Widget _paginaCapa() {
    final guide = widget.guide;
    final identidade = guide.identidade;
    final accent = widget.accent;
    final ehRemate = guide.slug == 'ultima-palavra';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Transform.rotate(
          angle: -0.012,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: identidade.destaque,
                  offset: const Offset(6, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: identidade.tinta, width: 3),
                ),
                child: Stack(
                  children: [
                    if (ehRemate)
                      SizedBox(
                        height: 240,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _MuralRematePainter(identidade),
                        ),
                      )
                    else
                      Image.asset(
                        guide.capa,
                        height: 240,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, erro, pilha) => SizedBox(
                          height: 240,
                          width: double.infinity,
                          child: ColoredBox(color: identidade.fundo),
                        ),
                      ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              identidade.fundo.withValues(alpha: 0.88),
                            ],
                            stops: const [0.35, 1],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: identidade.tinta,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              'COMO JOGAR',
                              style: TextStyle(
                                color: _textoSobre(accent, identidade.tinta),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            guide.title.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: identidade.destaqueSecundario,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              height: 1.02,
                              letterSpacing: 0.4,
                              shadows: [
                                Shadow(
                                  color: identidade.tinta,
                                  offset: const Offset(3, 3),
                                ),
                              ],
                            ),
                          ),
                          if (guide.subtitle.isNotEmpty)
                            Text(
                              guide.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: identidade.papel.withValues(alpha: 0.92),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          guide.objective,
          style: TextStyle(
            color: identidade.papel,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        _GuideNote(
          icon: Icons.map_rounded,
          label: 'Neste guia',
          text:
              'Passo a passo da partida, os detalhes que importam e '
              'como vence — página por página, sem rolagem. '
              'Toque em Próximo para começar.',
          color: identidade.destaque,
          identidade: identidade,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final identidade = guide.identidade;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final background = widget.colors.length >= 2
        ? widget.colors
        : [identidade.fundoClaro, identidade.fundo];
    final paginas = _paginas();
    final ultima = _pagina >= paginas.length - 1;
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.80,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(background.first, Colors.black, 0.35)!,
            Color.lerp(background.last, Colors.black, 0.45)!,
          ],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: identidade.destaque.withValues(alpha: 0.9),
          width: 1.4,
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 46,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 12; i++)
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: identidade.acento(i),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: identidade.acento(i).withValues(alpha: 0.7),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (pagina) => setState(() => _pagina = pagina),
              children: [
                for (final pagina in paginas)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SingleChildScrollView(
                        // Rede de segurança para fonte gigante do
                        // sistema: no tamanho normal nada rola, a
                        // página já foi dimensionada para caber.
                        physics: const ClampingScrollPhysics(),
                        child: pagina,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < paginas.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: i == _pagina ? 22 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i == _pagina
                        ? identidade.destaque
                        : Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _BotaoGuia(
                icone: Icons.arrow_back_rounded,
                rotulo: 'Anterior',
                identidade: identidade,
                preenchido: false,
                onTap: _pagina > 0
                    ? () => _irPara(_pagina - 1, paginas.length)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BotaoGuia(
                  icone: ultima
                      ? (widget.onPlay != null
                            ? Icons.play_arrow_rounded
                            : Icons.check_rounded)
                      : Icons.arrow_forward_rounded,
                  rotulo: ultima
                      ? (widget.onPlay != null ? 'Jogar agora' : 'Entendi!')
                      : 'Próximo',
                  identidade: identidade,
                  preenchido: true,
                  onTap: ultima
                      ? (widget.onPlay ?? () => Navigator.of(context).pop())
                      : () => _irPara(_pagina + 1, paginas.length),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BotaoGuia extends StatelessWidget {
  const _BotaoGuia({
    required this.icone,
    required this.rotulo,
    required this.identidade,
    required this.preenchido,
    required this.onTap,
  });

  final IconData icone;
  final String rotulo;
  final GuiaIdentidade identidade;
  final bool preenchido;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final corFundo = preenchido
        ? identidade.destaque
        : identidade.papel.withValues(alpha: 0.12);
    final corTexto = preenchido
        ? _textoSobre(identidade.destaque, identidade.tinta)
        : identidade.papel;
    return Opacity(
      opacity: onTap == null ? 0.35 : 1,
      child: Material(
        color: corFundo,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: identidade.tinta, width: 2.5),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icone, size: 21, color: corTexto),
                  const SizedBox(width: 8),
                  Text(
                    rotulo,
                    maxLines: 1,
                    style: TextStyle(
                      color: corTexto,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mural de cartazes lambe-lambe do REMATE, desenhado em código na
/// paleta do jogo (cartazes coloridos tortinhos, balão de fala com
/// reticências) — a identidade do guia/home sem imagem antiga.
class _MuralRematePainter extends CustomPainter {
  const _MuralRematePainter(this.identidade);

  final GuiaIdentidade identidade;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = identidade.fundo);
    final cores = identidade.acentos;
    // Cartazes colados, cada um torto para um lado.
    final cartazes = <(double, double, double, double, double, int)>[
      (0.04, 0.08, 0.34, 0.52, -0.06, 0),
      (0.36, 0.02, 0.3, 0.46, 0.05, 1),
      (0.64, 0.1, 0.32, 0.5, -0.04, 2),
      (0.12, 0.52, 0.3, 0.44, 0.07, 3),
      (0.58, 0.54, 0.36, 0.42, 0.03, 4),
    ];
    for (final (x, y, w, h, giro, cor) in cartazes) {
      canvas.save();
      final centro = Offset(
        (x + w / 2) * size.width,
        (y + h / 2) * size.height,
      );
      canvas.translate(centro.dx, centro.dy);
      canvas.rotate(giro);
      final caixa = Rect.fromCenter(
        center: Offset.zero,
        width: w * size.width,
        height: h * size.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(caixa, const Radius.circular(6)),
        Paint()..color = cores[cor % cores.length],
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(caixa, const Radius.circular(6)),
        Paint()
          ..color = identidade.tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      // Linhas de texto do cartaz.
      final tinta = Paint()
        ..color = identidade.tinta.withValues(alpha: 0.55)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final ly = caixa.top + caixa.height * (0.3 + i * 0.22);
        canvas.drawLine(
          Offset(caixa.left + caixa.width * 0.16, ly),
          Offset(caixa.left + caixa.width * (0.84 - i * 0.14), ly),
          tinta,
        );
      }
      canvas.restore();
    }
    // Balão de fala com reticências, no meio do mural.
    final balao = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.42),
        width: size.width * 0.44,
        height: size.height * 0.4,
      ),
      const Radius.circular(26),
    );
    canvas.drawRRect(balao, Paint()..color = identidade.papel);
    canvas.drawRRect(
      balao,
      Paint()
        ..color = identidade.tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    final rabo = Path()
      ..moveTo(size.width * 0.44, size.height * 0.6)
      ..lineTo(size.width * 0.4, size.height * 0.76)
      ..lineTo(size.width * 0.54, size.height * 0.61)
      ..close();
    canvas.drawPath(rabo, Paint()..color = identidade.papel);
    canvas.drawPath(
      rabo,
      Paint()
        ..color = identidade.tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(size.width * (0.42 + i * 0.08), size.height * 0.42),
        size.height * 0.045,
        Paint()..color = cores[i % cores.length],
      );
    }
  }

  @override
  bool shouldRepaint(_MuralRematePainter oldDelegate) =>
      oldDelegate.identidade != identidade;
}

/// Passo numerado como cartaz no papel do jogo.
class _StepPoster extends StatelessWidget {
  const _StepPoster({
    required this.number,
    required this.text,
    required this.color,
    required this.rotation,
    required this.identidade,
  });

  final int number;
  final String text;
  final Color color;
  final double rotation;
  final GuiaIdentidade identidade;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: color, offset: const Offset(5, 5))],
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 16, 13),
          decoration: BoxDecoration(
            color: identidade.papel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: identidade.tinta, width: 3),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: identidade.tinta, width: 2.5),
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    color: _textoSobre(color, identidade.tinta),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    text,
                    style: TextStyle(
                      color: identidade.tinta,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nota final do guia (como vence / dica), também em cartaz.
class _GuideNote extends StatelessWidget {
  const _GuideNote({
    required this.icon,
    required this.label,
    required this.text,
    required this.color,
    required this.identidade,
  });

  final IconData icon;
  final String label;
  final String text;
  final Color color;
  final GuiaIdentidade identidade;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: color, offset: const Offset(5, 5))],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
        decoration: BoxDecoration(
          color: identidade.fundoClaro.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color, width: 2.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 11),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    color: identidade.papel,
                    fontSize: 13.5,
                    height: 1.42,
                  ),
                  children: [
                    TextSpan(
                      text: '$label: ',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    TextSpan(text: text),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
