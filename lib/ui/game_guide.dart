/// Guia visual "Como jogar" dos jogos da Turmora (Complete a frase,
/// Stop!, Desenho, Impostor, Mímica e Quem sou eu?).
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

import 'motion.dart';

/// Identidade visual de um jogo para a folha do guia e o card da home.
///
/// Os valores espelham as paletas das telas de cada jogo (ateliê do
/// Desenho, noir do Impostor, teatro da Mímica, arquivo do Quem sou
/// eu?) sem importar as telas — assim home, guia e jogo falam a mesma
/// cor e nenhum dos três volta ao molde genérico.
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
  final String title;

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
  title: 'Complete a frase',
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
  title: 'Stop!',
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
  title: 'Desenho',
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
  title: 'Impostor',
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
  title: 'Mímica',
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
  title: 'Quem sou eu?',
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

/// Guias exibidos no app, na ordem do catálogo.
const List<GameGuide> turmoraGameGuides = [
  completeFraseGuide,
  stopGuide,
  desenhoGuide,
  impostorGuide,
  mimicaGuide,
  quemSouEuGuide,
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
/// com a capa, passos em cascata e, se houver, o botão de jogar agora.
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

class _GameGuideSheet extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final identidade = guide.identidade;
    final background = colors.length >= 2
        ? colors
        : [identidade.fundoClaro, identidade.fundo];
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: background,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(top: BorderSide(color: identidade.destaque, width: 3)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 14),
            // Filete de acentos na paleta do jogo (guache, carimbo,
            // marquise ou abas do fichário, conforme o guia).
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
            // Capa do jogo como cartaz colado, com o título por cima.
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
                        Image.asset(
                          guide.capa,
                          height: 148,
                          width: double.infinity,
                          fit: BoxFit.cover,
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
                                    color: _textoSobre(
                                      accent,
                                      identidade.tinta,
                                    ),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                guide.title.toUpperCase(),
                                style: TextStyle(
                                  color: identidade.destaqueSecundario,
                                  fontSize: 30,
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
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              guide.objective,
              style: TextStyle(
                color: identidade.papel,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < guide.steps.length; i++) ...[
              TurmoraEntrance(
                index: i,
                child: _StepPoster(
                  number: i + 1,
                  text: guide.steps[i],
                  color: identidade.acento(i),
                  rotation: i.isEven ? -0.01 : 0.01,
                  identidade: identidade,
                ),
              ),
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < guide.sections.length; i++) ...[
              TurmoraEntrance(
                index: guide.steps.length + i,
                child: _GuideNote(
                  icon: guide.sections[i].icon,
                  label: guide.sections[i].title,
                  text: guide.sections[i].body,
                  color: identidade.acento(i + 2),
                  identidade: identidade,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TurmoraEntrance(
              index: guide.steps.length + guide.sections.length,
              child: _GuideNote(
                icon: Icons.emoji_events_rounded,
                label: 'Como vence',
                text: guide.win,
                color: identidade.destaqueSecundario,
                identidade: identidade,
              ),
            ),
            const SizedBox(height: 12),
            TurmoraEntrance(
              index: guide.steps.length + guide.sections.length + 1,
              child: _GuideNote(
                icon: Icons.lightbulb_rounded,
                label: 'Dica',
                text: guide.tip,
                color: identidade.destaque,
                identidade: identidade,
              ),
            ),
            if (onPlay != null) ...[
              const SizedBox(height: 20),
              TurmoraPressable(
                scale: 0.965,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: identidade.tinta,
                        offset: const Offset(4, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: identidade.destaque,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onPlay,
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: identidade.tinta, width: 3),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.play_arrow_rounded,
                              size: 22,
                              color: _textoSobre(
                                identidade.destaque,
                                identidade.tinta,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Jogar agora',
                              style: TextStyle(
                                color: _textoSobre(
                                  identidade.destaque,
                                  identidade.tinta,
                                ),
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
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
              child: RichText(
                text: TextSpan(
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
