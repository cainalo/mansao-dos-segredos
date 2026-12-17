/// Jogadores simulados do **modo solo** do Complete a frase.
///
/// Cada bot tem nome, personagem, cor e uma **personalidade** que
/// aparece no jeito de responder e de votar: o engraçado tenta a
/// piada, o polêmico defende opinião boba, o fofo adoça tudo, o
/// absurdo viaja, o competitivo joga para ganhar e o dramático
/// transforma qualquer frase em novela.
///
/// As respostas são geradas por combinação procedural: moldes por
/// quadro, temperos por personalidade, elementos por categoria e
/// fechos variados. Com os bancos abaixo, o mesmo bot raramente
/// repete a mesma resposta, e a sessão ainda evita respostas já
/// usadas na partida. Nada aqui conhece rede nem tela: é só o
/// cérebro dos bots, testável com [Random] semeado.
library;

import 'dart:math';

/// Personalidades dos bots simulados.
enum BotPersonality {
  engracado('Engraçado', 'sempre atrás da piada'),
  polemico('Polêmico', 'defende opinião boba até o fim'),
  fofo('Fofo', 'adoça qualquer frase'),
  absurdo('Absurdo', 'viaja sem pedir licença'),
  competitivo('Competitivo', 'joga para ganhar'),
  dramatico('Dramático', 'tudo vira novela');

  const BotPersonality(this.nome, this.descricao);

  final String nome;
  final String descricao;
}

/// Um jogador simulado da partida solo.
class SoloBot {
  const SoloBot({
    required this.id,
    required this.name,
    required this.avatarId,
    required this.corId,
    required this.personality,
    required this.speedFactor,
  });

  final String id;
  final String name;
  final String avatarId;
  final String corId;
  final BotPersonality personality;

  /// Ritmo próprio: 0.6 responde rapidinho, 1.4 demora pensando.
  final double speedFactor;
}

/// Elenco de bots: 12 personagens, um por avatar do catálogo, para a
/// mesa solo mudar a cada partida conforme o sorteio.
const List<SoloBot> soloBotCast = [
  SoloBot(
    id: 'bot-luna',
    name: 'Luna',
    avatarId: 'raposa',
    corId: 'laranja',
    personality: BotPersonality.engracado,
    speedFactor: 0.8,
  ),
  SoloBot(
    id: 'bot-teo',
    name: 'Téo',
    avatarId: 'coruja',
    corId: 'azul',
    personality: BotPersonality.competitivo,
    speedFactor: 0.7,
  ),
  SoloBot(
    id: 'bot-mia',
    name: 'Mia',
    avatarId: 'gato',
    corId: 'rosa',
    personality: BotPersonality.fofo,
    speedFactor: 1.1,
  ),
  SoloBot(
    id: 'bot-bento',
    name: 'Bento',
    avatarId: 'panda',
    corId: 'verde',
    personality: BotPersonality.absurdo,
    speedFactor: 1.3,
  ),
  SoloBot(
    id: 'bot-nina',
    name: 'Nina',
    avatarId: 'sapo',
    corId: 'turquesa',
    personality: BotPersonality.polemico,
    speedFactor: 0.9,
  ),
  SoloBot(
    id: 'bot-zeca',
    name: 'Zeca',
    avatarId: 'robo',
    corId: 'roxo',
    personality: BotPersonality.engracado,
    speedFactor: 1.0,
  ),
  SoloBot(
    id: 'bot-ivy',
    name: 'Ivy',
    avatarId: 'astronauta',
    corId: 'amarelo',
    personality: BotPersonality.absurdo,
    speedFactor: 0.85,
  ),
  SoloBot(
    id: 'bot-raul',
    name: 'Raul',
    avatarId: 'pirata',
    corId: 'vermelho',
    personality: BotPersonality.dramatico,
    speedFactor: 1.2,
  ),
  SoloBot(
    id: 'bot-cleo',
    name: 'Cléo',
    avatarId: 'mago',
    corId: 'roxo',
    personality: BotPersonality.polemico,
    speedFactor: 1.05,
  ),
  SoloBot(
    id: 'bot-dudu',
    name: 'Dudu',
    avatarId: 'chef',
    corId: 'coral',
    personality: BotPersonality.fofo,
    speedFactor: 0.75,
  ),
  SoloBot(
    id: 'bot-vivi',
    name: 'Vivi',
    avatarId: 'fantasma',
    corId: 'azul',
    personality: BotPersonality.dramatico,
    speedFactor: 0.95,
  ),
  SoloBot(
    id: 'bot-luca',
    name: 'Luca',
    avatarId: 'estrela',
    corId: 'amarelo',
    personality: BotPersonality.competitivo,
    speedFactor: 0.65,
  ),
];

/// Sorteia [count] bots do elenco, sem repetir personagem e, se der,
/// sem usar o avatar do jogador humano. A ordem também é sorteada:
/// a mesa solo muda de partida para partida.
List<SoloBot> pickSoloBots(
  int count,
  Random random, {
  String? excludeAvatarId,
}) {
  final pool = [...soloBotCast]..shuffle(random);
  final preferred = [
    for (final bot in pool)
      if (bot.avatarId != excludeAvatarId) bot,
  ];
  final chosen = preferred.take(count).toList();
  if (chosen.length < count) {
    for (final bot in pool) {
      if (chosen.length >= count) break;
      if (!chosen.contains(bot)) chosen.add(bot);
    }
  }
  return chosen;
}

/// Cérebro de respostas e votos dos bots, com memória do que já foi
/// usado na partida para não repetir a mesma graça.
class SoloBotBrain {
  SoloBotBrain(this.random);

  final Random random;
  final Set<String> _usedAnswers = {};

  T _pick<T>(List<T> options) => options[random.nextInt(options.length)];

  /// Gera a resposta de [bot] para o quadro [formato] e a [categoria]
  /// do prompt, respeitando o [limite] de caracteres do quadro.
  String answer(
    SoloBot bot, {
    required String formato,
    required String categoria,
    required int limite,
    required bool umaPalavra,
  }) {
    for (var attempt = 0; attempt < 24; attempt++) {
      final text = _compose(bot, formato, categoria, umaPalavra);
      final clean = _fit(text, limite, umaPalavra);
      if (clean.isEmpty) continue;
      if (_usedAnswers.add(clean.toLowerCase())) return clean;
    }
    // Banco esgotado para este bot/quadro: varia com um fecho novo.
    final fallback = _fit(
      '${_compose(bot, formato, categoria, umaPalavra)} ${_pick(_fechos)}',
      limite,
      umaPalavra,
    );
    _usedAnswers.add(fallback.toLowerCase());
    return fallback;
  }

  String _fit(String text, int limite, bool umaPalavra) {
    var clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (umaPalavra) {
      clean = clean.split(' ').first.replaceAll(RegExp(r'[^\wÀ-ÿ-]'), '');
    }
    if (clean.length > limite) {
      clean = clean.substring(0, limite).trim();
      final lastSpace = clean.lastIndexOf(' ');
      if (lastSpace > limite ~/ 2) clean = clean.substring(0, lastSpace);
    }
    return clean;
  }

  String _compose(
    SoloBot bot,
    String formato,
    String categoria,
    bool umaPalavra,
  ) {
    final elemento = _pick(_elementos[categoria] ?? _elementosGerais);
    final tempero = _pick(_temperos[bot.personality]!);
    if (umaPalavra) {
      return _pick(_palavras[bot.personality]!);
    }
    final moldes = _moldes[formato] ?? _moldes['completar']!;
    var text = _pick(moldes)
        .replaceAll('{e}', elemento)
        .replaceAll('{t}', tempero);
    // Nem sempre com tempero: variar a estrutura evita o cheiro de robô.
    if (random.nextDouble() < 0.35) {
      text = text.replaceAll(', $tempero', '').replaceAll(' $tempero', '');
    }
    return text;
  }

  /// Escolhe o voto do bot entre [options] (id + texto, sem a própria
  /// resposta — quem chama já filtra). Cada personalidade pesa a
  /// escolha de um jeito, com aleatoriedade: o mesmo conjunto de
  /// respostas nem sempre recebe o mesmo voto.
  String chooseVote(
    SoloBot bot,
    List<({String id, String text})> options,
  ) {
    var best = options.first;
    var bestScore = -1.0;
    for (final option in options) {
      final text = option.text.toLowerCase();
      var score = random.nextDouble() * 2;
      switch (bot.personality) {
        case BotPersonality.engracado:
          if (text.contains('!')) score += 0.8;
          if (option.text.length >= 18 && option.text.length <= 55) {
            score += 0.6;
          }
        case BotPersonality.polemico:
          if (text.contains('nunca') ||
              text.contains('sempre') ||
              text.contains('jamais') ||
              text.contains('óbvio')) {
            score += 1.1;
          }
        case BotPersonality.fofo:
          if (text.contains('amor') ||
              text.contains('vó') ||
              text.contains('abraço') ||
              text.contains('bolo')) {
            score += 1.1;
          }
          if (text.contains('!')) score -= 0.3;
        case BotPersonality.absurdo:
          score += option.text.length / 60;
          if (text.contains('lua') ||
              text.contains('dinossauro') ||
              text.contains('alien')) {
            score += 1.0;
          }
        case BotPersonality.competitivo:
          // Vota na resposta que parece mais forte para a turma.
          if (option.text.length >= 22 && option.text.length <= 60) {
            score += 0.9;
          }
          if (text.contains('!')) score += 0.4;
        case BotPersonality.dramatico:
          if (text.contains('...') || text.contains('destino')) score += 1.0;
          score += option.text.length / 90;
      }
      if (score > bestScore) {
        bestScore = score;
        best = option;
      }
    }
    return best.id;
  }

  /// Atraso simulado até o bot agir, em segundos: ritmo próprio com
  /// variação, sempre dentro da janela da fase.
  double actionDelaySeconds(SoloBot bot, int phaseSeconds) {
    final base = phaseSeconds * (0.18 + random.nextDouble() * 0.45);
    return (base * bot.speedFactor).clamp(1.2, phaseSeconds * 0.85);
  }
}

// ---------------------------------------------------------------------------
// Bancos de conteúdo dos bots
// ---------------------------------------------------------------------------

const List<String> _fechos = [
  'e ninguém entendeu nada',
  'com plateia e tudo',
  'sem olhar para trás',
  'e virou lenda da família',
  'para desespero geral',
  'com direito a replay',
];

const List<String> _elementosGerais = [
  'um guarda-chuva furado',
  'a vizinha fofoqueira',
  'um sapato sem par',
  'o controle remoto sumido',
  'uma meia misteriosa',
  'o grupo da família',
  'um ventilador barulhento',
  'a fila do mercado',
];

const Map<String, List<String>> _elementos = {
  'Cotidiano': [
    'o despertador das seis',
    'a louça acumulada',
    'o ônibus lotado',
    'a chave que some',
    'o Wi-Fi caindo',
    'a fila do banco',
  ],
  'Escola e trabalho': [
    'a reunião que podia ser e-mail',
    'o trabalho para amanhã',
    'a impressora quebrada',
    'o chefe inspirado',
    'a prova surpresa',
    'o cafezinho da firma',
  ],
  'Família': [
    'a vó com a colher de pau',
    'o tio do churrasco',
    'a foto de família',
    'o primo que some',
    'a tia que pergunta do namoro',
    'o almoço de domingo',
  ],
  'Animais': [
    'o gato dono da casa',
    'o cachorro do vizinho',
    'um papagaio fofoqueiro',
    'a galinha fugitiva',
    'um peixe dramático',
    'o hamster atleta',
  ],
  'Comida': [
    'o último pedaço de pizza',
    'feijão por cima do arroz',
    'abacaxi na pizza',
    'o bolo da vó',
    'coxinha com catupiry',
    'a marmita esquecida',
  ],
  'Tecnologia': [
    'o celular com 1% de bateria',
    'a atualização infinita',
    'o grupo com 300 mensagens',
    'a senha esquecida',
    'o fone só de um lado',
    'a foto borrada',
  ],
  'Polêmicas leves': [
    'abacaxi na pizza',
    'feijão por cima ou por baixo',
    'dormir de meia',
    'tomar banho de manhã ou à noite',
    'pipoca doce ou salgada',
    'ar-condicionado no talo',
  ],
  'Esporte e brincadeiras': [
    'o gol aos 45 do segundo tempo',
    'a pelada de domingo',
    'o juiz roubando',
    'a corrida do saco',
    'o esconde-esconde profissional',
    'a queimada valendo tudo',
  ],
  'Viagem e natureza': [
    'a mala que não fecha',
    'o mapa de papel',
    'a praia lotada',
    'o mosquito estrategista',
    'a trilha errada',
    'o pôr do sol com plateia',
  ],
  'Romance': [
    'a mensagem visualizada e ignorada',
    'o buquê improvisado',
    'o jantar queimado',
    'a serenata desafinada',
    'o coração acelerado',
    'a foto antiga',
  ],
};

const Map<BotPersonality, List<String>> _temperos = {
  BotPersonality.engracado: [
    'e a plateia foi ao delírio',
    'com cara de quem não fez nada',
    'e ninguém filmou, infelizmente',
    'de um jeito que nem eu acreditei',
  ],
  BotPersonality.polemico: [
    'e quem discorda está errado',
    'e eu sustento isso em público',
    'óbvio, sempre foi assim',
    'e não aceito recurso',
  ],
  BotPersonality.fofo: [
    'com um abraço apertado no final',
    'e todo mundo saiu sorrindo',
    'com cheirinho de bolo de vó',
    'do jeitinho mais carinhoso possível',
  ],
  BotPersonality.absurdo: [
    'montado num dinossauro de pijama',
    'enquanto a lua pedia autógrafo',
    'com ajuda de um alien aposentado',
    'dentro de uma geladeira voadora',
  ],
  BotPersonality.competitivo: [
    'e eu já estava contando os pontos',
    'porque aqui a gente joga para ganhar',
    'com estratégia de campeão',
    'e o placar que se prepare',
  ],
  BotPersonality.dramatico: [
    '...e o destino selou tudo',
    'com lágrimas nos olhos da plateia',
    'num silêncio que dizia tudo',
    'como na última cena da novela',
  ],
};

const Map<BotPersonality, List<String>> _palavras = {
  BotPersonality.engracado: [
    'socorro',
    'plot-twist',
    'vergonha',
    'bagunça',
    'kkkk',
    'desastre',
    'palhaçada',
    'confusão',
  ],
  BotPersonality.polemico: [
    'jamais',
    'óbvio',
    'nunca',
    'sempre',
    'absurdo',
    'inaceitável',
    'polêmica',
    'discordo',
  ],
  BotPersonality.fofo: [
    'abraço',
    'carinho',
    'bolo',
    'vovó',
    'amor',
    'fofura',
    'ternura',
    'aconchego',
  ],
  BotPersonality.absurdo: [
    'dinossauro',
    'geladeira',
    'lua',
    'alien',
    'pijama',
    'abacaxi',
    'tornado',
    'unicórnio',
  ],
  BotPersonality.competitivo: [
    'vitória',
    'campeão',
    'pódio',
    'recorde',
    'troféu',
    'final',
    'ouro',
    'glória',
  ],
  BotPersonality.dramatico: [
    'destino',
    'lágrimas',
    'silêncio',
    'adeus',
    'segredo',
    'traição',
    'eternidade',
    'coração',
  ],
};

const Map<String, List<String>> _moldes = {
  'completar': [
    'com {e} no meio da confusão, {t}',
    'fingindo que {e} era parte do plano, {t}',
    'e no fim quem salvou foi {e}, {t}',
    'com {e} aparecendo do nada, {t}',
    'dançando com {e} como se fosse normal, {t}',
    'e {e} virou o personagem principal, {t}',
  ],
  'pior-desculpa': [
    'Foi {e}, juro, {t}',
    'A culpa é de {e}, que conspirou contra mim, {t}',
    'Eu ia, mas {e} tinha outros planos, {t}',
    'Pergunta para {e}, eu sou inocente, {t}',
  ],
  'titulo-filme': [
    'O Mistério de {e}',
    '{e}: A Vingança',
    'Era Uma Vez {e}',
    'Operação {e}',
    'O Último {e}',
    'Corações e {e}',
  ],
  'legenda-cena': [
    'Quando {e} entra em cena, {t}',
    'Eu, {e} e zero vergonha, {t}',
    'Foto oficial de quem perdeu para {e}, {t}',
    'Ninguém esperava {e} nessa hora, {t}',
  ],
  'slogan-absurdo': [
    '{e}: porque normal é chato, {t}',
    'Compre {e} e vire lenda, {t}',
    '{e}, o futuro que ninguém pediu, {t}',
    'Se é {e}, é sucesso garantido, {t}',
  ],
  'bilhete-geladeira': [
    'Não mexer: é de {e}, {t}',
    'Volto logo, fui resolver {e}, {t}',
    'Quem comeu, paga com {e}, {t}',
    'Mãe, foi {e}, não fui eu, {t}',
  ],
  'letra-inventada': [
    'e o meu coração dançou com {e}, {t}',
    'na batida de {e} eu me perdi, {t}',
    'canta comigo, {e}, até o amanhecer, {t}',
    'seu nome rimou com {e} no refrão, {t}',
  ],
  'personagem': [
    'Ora, ora... {e} outra vez, {t}',
    'Eu já vi de tudo, mas {e} foi demais, {t}',
    'Anota aí: {e} muda tudo, {t}',
    'Como diria o sábio: cuidado com {e}, {t}',
  ],
  'polemica': [
    '{e} é o único jeito certo e ponto, {t}',
    'Quem é contra {e} nunca viveu de verdade, {t}',
    'Defendo {e} em qualquer mesa de bar, {t}',
    '{e} sempre, sem negociação, {t}',
  ],
  'mensagem-nunca': [
    'Oi, então... sobre {e}, eu preciso confessar, {t}',
    'Não conta para ninguém, mas {e} fui eu, {t}',
    'Sei que é tarde, mas {e} não sai da minha cabeça, {t}',
    'Apaga depois de ler: {e}, {t}',
  ],
};
