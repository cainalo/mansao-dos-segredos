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
/// fechos variados. Na tripla, o bot gera os 3 itens (um por linha);
/// em prompt com nome, ele pode reagir ao participante citado. Com os
/// bancos abaixo, o mesmo bot raramente repete a mesma resposta, e a
/// sessão ainda evita respostas já usadas na partida. Nada aqui
/// conhece rede nem tela: é só o cérebro dos bots, testável com
/// [Random] semeado.
library;

import 'dart:math';

import '../data/frase_respostas.dart';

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
    this.estilo = '',
  });

  final String id;
  final String name;
  final String avatarId;
  final String corId;
  final BotPersonality personality;

  /// Estilo personalizado do avatar, no mesmo formato codificado
  /// que viaja na sala (`v2|ac=...|ex=...`, ver
  /// `sanitizeEstilo` em `lib/multiplayer/protocol.dart`): cada bot
  /// tem acessório/fundo/moldura/animação próprios, combinando com
  /// a personalidade, para a mesa solo não parecer clone.
  final String estilo;

  /// Ritmo próprio: 0.6 responde rapidinho, 1.4 demora pensando.
  final double speedFactor;

  /// Mapa de perfil do bot, no mesmo contrato da visão da sala
  /// (nome/avatarId/corId/estilo), para as telas desenharem o bot
  /// personalizado sem conhecer a classe.
  Map<String, Object?> toMap() => {
    'id': id,
    'nome': name,
    'avatarId': avatarId,
    'corId': corId,
    'estilo': estilo,
    'personalidade': personality.nome,
    'ehBot': true,
  };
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
    estilo: 'v2|ac=oculos-sol|ex=piscando|po=inclinado-dir|fu=confete|mo=circulo|an=comemoracao|pe=2|ca=ruivo|ro=laranja',
  ),
  SoloBot(
    id: 'bot-teo',
    name: 'Téo',
    avatarId: 'coruja',
    corId: 'azul',
    personality: BotPersonality.competitivo,
    speedFactor: 0.7,
    estilo: 'v2|ac=bone|ex=confiante|po=reto|fu=raios|mo=escudo|an=pulo|pe=3|ca=preto|ro=azul',
  ),
  SoloBot(
    id: 'bot-mia',
    name: 'Mia',
    avatarId: 'gato',
    corId: 'rosa',
    personality: BotPersonality.fofo,
    speedFactor: 1.1,
    estilo: 'v2|ac=laco|ex=feliz|po=inclinado-esq|fu=bolinhas|mo=anel-prata|an=aceno|pe=1|ca=castanho|ro=rosa',
  ),
  SoloBot(
    id: 'bot-bento',
    name: 'Bento',
    avatarId: 'panda',
    corId: 'verde',
    personality: BotPersonality.absurdo,
    speedFactor: 1.3,
    estilo: 'v2|ac=chapeu|ex=surpreso|po=virado|fu=estrelas|mo=hexagono|an=giro|pe=4|ca=verde|ro=turquesa',
  ),
  SoloBot(
    id: 'bot-nina',
    name: 'Nina',
    avatarId: 'sapo',
    corId: 'turquesa',
    personality: BotPersonality.polemico,
    speedFactor: 0.9,
    estilo: 'v2|ac=oculos|ex=confiante|po=reto|fu=listras|mo=quadrado|an=parado|pe=2|ca=preto|ro=roxo',
  ),
  SoloBot(
    id: 'bot-zeca',
    name: 'Zeca',
    avatarId: 'robo',
    corId: 'roxo',
    personality: BotPersonality.engracado,
    speedFactor: 1.0,
    estilo: 'v2|ac=fone|ex=piscando|po=pulando|fu=palco|mo=circulo|an=comemoracao|pe=5|ca=loiro|ro=roxo',
  ),
  SoloBot(
    id: 'bot-ivy',
    name: 'Ivy',
    avatarId: 'astronauta',
    corId: 'amarelo',
    personality: BotPersonality.absurdo,
    speedFactor: 0.85,
    estilo: 'v2|ac=aureola|ex=surpreso|po=inclinado-esq|fu=estrelas|mo=anel-prata|an=piscar|pe=1|ca=azul|ro=amarelo',
  ),
  SoloBot(
    id: 'bot-raul',
    name: 'Raul',
    avatarId: 'pirata',
    corId: 'vermelho',
    personality: BotPersonality.dramatico,
    speedFactor: 1.2,
    estilo: 'v2|ac=chapeu|ex=confiante|po=inclinado-dir|fu=raios|mo=anel-ouro|an=parado|pe=3|ca=castanho|ro=vermelho',
  ),
  SoloBot(
    id: 'bot-cleo',
    name: 'Cléo',
    avatarId: 'mago',
    corId: 'roxo',
    personality: BotPersonality.polemico,
    speedFactor: 1.05,
    estilo: 'v2|ac=chifres|ex=piscando|po=virado|fu=xadrez|mo=estrela|an=giro|pe=4|ca=rosa|ro=roxo',
  ),
  SoloBot(
    id: 'bot-dudu',
    name: 'Dudu',
    avatarId: 'chef',
    corId: 'coral',
    personality: BotPersonality.fofo,
    speedFactor: 0.75,
    estilo: 'v2|ac=gravata-borboleta|ex=feliz|po=pulando|fu=bolinhas|mo=circulo|an=pulo|pe=2|ca=castanho|ro=coral',
  ),
  SoloBot(
    id: 'bot-vivi',
    name: 'Vivi',
    avatarId: 'fantasma',
    corId: 'azul',
    personality: BotPersonality.dramatico,
    speedFactor: 0.95,
    estilo: 'v2|ac=flor|ex=dormindo|po=inclinado-esq|fu=listras|mo=anel-prata|an=piscar|pe=1|ca=preto|ro=azul',
  ),
  SoloBot(
    id: 'bot-luca',
    name: 'Luca',
    avatarId: 'estrela',
    corId: 'amarelo',
    personality: BotPersonality.competitivo,
    speedFactor: 0.65,
    estilo: 'v2|ac=coroa|ex=confiante|po=pulando|fu=confete|mo=anel-ouro|an=comemoracao|pe=3|ca=preto|ro=amarelo',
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

  /// Tom de resposta que combina com cada personalidade.
  static const Map<BotPersonality, String> _tomDaPersonalidade = {
    BotPersonality.engracado: 'engracada',
    BotPersonality.polemico: 'polemica',
    BotPersonality.fofo: 'fofa',
    BotPersonality.absurdo: 'absurda',
    BotPersonality.competitivo: 'esperta',
    BotPersonality.dramatico: 'dramatica',
  };

  /// Resposta **específica da frase**: escrita para aquele prompt no
  /// banco de respostas, escolhida pelo tom da personalidade do bot
  /// e sem repetir na partida. É o caminho normal do solo — a
  /// geração procedural de [answer] só entra se a frase não tiver
  /// banco (não acontece com o banco oficial). `null` sem banco.
  String? answerSpecific(
    SoloBot bot, {
    required String textoOriginal,
    int itens = 1,
    String? nomeCitado,
  }) {
    final banco = respostasPorFrase[textoOriginal] ?? const [];
    if (banco.isEmpty) return null;
    String formatar(String texto) {
      var formatado = texto;
      if (nomeCitado != null) {
        formatado = formatado.replaceAll('{nome}', nomeCitado);
      }
      if (itens > 1) {
        final partes = [
          for (final item in formatado.split('|'))
            if (item.trim().isNotEmpty) item.trim(),
        ];
        if (partes.length >= itens) return partes.take(itens).join('\n');
      }
      return formatado.replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    final tom = _tomDaPersonalidade[bot.personality];
    final formatadas = [
      for (final resposta in banco)
        (texto: formatar(resposta.texto), tom: resposta.tom),
    ];
    // Preferência: tom da personalidade e inédita na partida;
    // depois qualquer inédita; por fim, qualquer uma do banco.
    final pools = [
      [
        for (final r in formatadas)
          if (r.tom == tom && !_usedAnswers.contains(r.texto.toLowerCase()))
            r.texto,
      ],
      [
        for (final r in formatadas)
          if (!_usedAnswers.contains(r.texto.toLowerCase())) r.texto,
      ],
      [for (final r in formatadas) r.texto],
    ];
    for (final pool in pools) {
      if (pool.isEmpty) continue;
      final escolhida = _pick(pool);
      _usedAnswers.add(escolhida.toLowerCase());
      return escolhida;
    }
    return null;
  }

  /// Gera a resposta de [bot] para o quadro [formato] e a [categoria]
  /// do prompt, respeitando o [limite] de caracteres (por item) do
  /// quadro. Com [itens] maior que 1 (tripla), gera os itens
  /// separados por quebra de linha. Com [nomeCitado], o bot pode
  /// reagir ao participante citado no prompt.
  String answer(
    SoloBot bot, {
    required String formato,
    required String categoria,
    required int limite,
    required bool umaPalavra,
    int itens = 1,
    String? nomeCitado,
  }) {
    for (var attempt = 0; attempt < 24; attempt++) {
      final text = _compose(
        bot,
        formato,
        categoria,
        umaPalavra,
        itens: itens,
        nomeCitado: nomeCitado,
      );
      final clean = _fitItens(text, limite, umaPalavra, itens);
      if (clean.isEmpty) continue;
      if (_usedAnswers.add(clean.toLowerCase())) return clean;
    }
    // Banco esgotado para este bot/quadro: varia com um fecho novo.
    final fallback = _fitItens(
      '${_compose(bot, formato, categoria, umaPalavra, itens: itens, nomeCitado: nomeCitado)} ${_pick(_fechos)}',
      limite,
      umaPalavra,
      itens,
    );
    _usedAnswers.add(fallback.toLowerCase());
    return fallback;
  }

  /// Ajusta cada item da resposta ao limite, mantendo as quebras de
  /// linha entre itens.
  String _fitItens(String text, int limite, bool umaPalavra, int itens) {
    if (itens <= 1) return _fit(text, limite, umaPalavra);
    final lines = [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) _fit(line, limite, false),
    ];
    var guard = 0;
    while (lines.length < itens && guard++ < itens * 2) {
      final extra = _fit(_pick(_itensCurtos), limite, false);
      if (!lines.contains(extra)) lines.add(extra);
    }
    return lines.take(itens).join('\n');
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
    bool umaPalavra, {
    int itens = 1,
    String? nomeCitado,
  }) {
    if (umaPalavra) {
      return _pick(_palavras[bot.personality]!);
    }
    if (itens > 1) {
      // Tripla: itens curtos e variados, um por linha; o primeiro
      // pode reagir ao nome citado.
      final lines = <String>{};
      var guard = 0;
      while (lines.length < itens && guard++ < itens * 8) {
        final elemento = _pick(_elementos[categoria] ?? _elementosGerais);
        var item = _pick(_itensTripla).replaceAll('{e}', elemento);
        if (nomeCitado != null && lines.isEmpty && random.nextDouble() < 0.6) {
          item = _pick(_reacoesAoNome)
              .replaceAll('{nome}', nomeCitado)
              .replaceAll('{e}', elemento);
        }
        lines.add(item);
      }
      return lines.join('\n');
    }
    final elemento = _pick(_elementos[categoria] ?? _elementosGerais);
    final tempero = _pick(_temperos[bot.personality]!);
    final moldes = _moldes[formato] ?? _moldes['completar']!;
    var text = _pick(moldes)
        .replaceAll('{e}', elemento)
        .replaceAll('{t}', tempero);
    // Nem sempre com tempero: variar a estrutura evita o cheiro de robô.
    if (random.nextDouble() < 0.35) {
      text = text.replaceAll(', $tempero', '').replaceAll(' $tempero', '');
    }
    // Prompt com nome: boa parte das respostas reage ao citado.
    if (nomeCitado != null && random.nextDouble() < 0.65) {
      final reacao = _pick(_reacoesAoNome)
          .replaceAll('{nome}', nomeCitado)
          .replaceAll('{e}', elemento);
      text = random.nextDouble() < 0.5
          ? reacao
          : '$text (culpa do $nomeCitado)';
    }
    return text;
  }

  /// Escolhe o voto do bot entre [options] (id + texto, sem a própria
  /// resposta — quem chama já filtra). Cada personalidade pesa a
  /// escolha de um jeito, com aleatoriedade: o mesmo conjunto de
  /// respostas nem sempre recebe o mesmo voto.
  String chooseVote(SoloBot bot, List<({String id, String text})> options) {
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

  /// O bot inventa uma frase para a fase de criação, escolhendo um
  /// dos [quadros] planejados da partida. Os textos são escritos
  /// para o formato do quadro (desculpa pede desculpa, tripla pede
  /// três coisas…), com um tempero da personalidade de vez em
  /// quando. Quem chama decide se o bot cria ou pula.
  ({String texto, String quadroId}) createPrompt(
    SoloBot bot,
    List<String> quadros,
  ) {
    final quadroId = quadros.isEmpty ? 'completar' : _pick(quadros);
    final opcoes =
        _frasesCriadasPorQuadro[quadroId] ??
        _frasesCriadasPorQuadro['completar']!;
    var texto = _pick(opcoes);
    // Personalidade aparece na frase criada também, sem estourar o
    // limite de 140 caracteres do motor.
    final tempero = switch (bot.personality) {
      BotPersonality.polemico => ' E eu defendo isso!',
      BotPersonality.dramatico => ' (com emoção, por favor)',
      BotPersonality.fofo => ' Com carinho!',
      BotPersonality.absurdo => ' Vale viajar!',
      BotPersonality.competitivo => ' Capricha que vale ponto!',
      BotPersonality.engracado => ' Quero rir!',
    };
    if (random.nextDouble() < 0.4 && texto.length + tempero.length <= 140) {
      texto = '$texto$tempero';
    }
    return (texto: texto, quadroId: quadroId);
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

/// Itens curtos para a tripla (um por linha), com elemento da categoria.
const List<String> _itensTripla = [
  '{e}',
  'um plano envolvendo {e}',
  'culpa de {e}',
  'ninguém sabe, mas {e} sabe',
  'a versão oficial: {e}',
  '{e} de novo',
  'medo de {e}',
  'o retorno de {e}',
  'segredo guardado por {e}',
  '{e} sem explicação',
];

/// Itens de reserva quando a tripla precisa completar a lista.
const List<String> _itensCurtos = [
  'um mistério',
  'vergonha alheia',
  'plot twist',
  'ninguém filmou',
  'culpa do destino',
];

/// Reações ao participante citado num prompt com nome.
const List<String> _reacoesAoNome = [
  'culpa do {nome}, como sempre',
  'o {nome} fingindo que não é com ele',
  '{nome} com {e} na mão e zero vergonha',
  'pergunta pro {nome}, ele sabe de tudo',
  'o {nome} jurando que foi {e}',
  '{nome} entrando em cena com {e}',
];

/// Frases que os bots inventam na criação, escritas para o formato
/// de cada quadro — naturais, como um jogador da turma escreveria.
const Map<String, List<String>> _frasesCriadasPorQuadro = {
  'completar': [
    'O pior lugar para descobrir que esqueceu a chave de casa é...',
    'Se a geladeira falasse, a primeira coisa que ela diria é...',
    'A desculpa mais usada no grupo da família é...',
    'Ninguém admite, mas todo mundo já fez isso no banho:...',
    'O verdadeiro motivo de a meia sumir na máquina de lavar é...',
  ],
  'uma-palavra': [
    'Uma palavra para a segunda-feira de manhã:',
    'Resuma a fila do banco em uma palavra:',
    'Uma palavra para o Wi-Fi caindo no meio do jogo:',
    'Descreva o almoço de domingo da família em uma palavra:',
  ],
  'ultima-palavra': [
    'Complete com a última palavra: "cheguei em casa e tinha um..."',
    'Falta a última palavra: "não acredito que você comeu o meu..."',
    'Última palavra: "o cachorro escondeu debaixo do sofá um..."',
    'Complete: "segunda-feira eu começo a..."',
  ],
  'pior-desculpa': [
    'Você chegou duas horas atrasado no almoço de família. A desculpa:',
    'O cachorro não comeu o trabalho. Então o que aconteceu com ele?',
    'Você esqueceu o aniversário da sua mãe. Desculpa oficial:',
    'Chegou na reunião de pijama. Explique-se:',
  ],
  'titulo-filme': [
    'Título do filme sobre a nossa turma presa num elevador:',
    'Nome do filme da vida do vizinho fofoqueiro:',
    'Título do filme de terror da louça acumulada:',
    'O filme sobre o último pedaço de pizza se chama:',
  ],
  'legenda-cena': [
    'Legenda para a foto de todo mundo dormindo no sofá depois do almoço:',
    'Legenda da foto do gato olhando para a câmera julgando:',
    'Legenda para a selfie tirada bem na hora do espirro:',
    'Legenda da foto oficial de quem perdeu no jogo:',
  ],
  'slogan-absurdo': [
    'Slogan para vender guarda-chuva furado:',
    'Propaganda da meia que sempre some na lavanderia:',
    'Slogan do despertador que toca sozinho às 3h da manhã:',
    'Venda uma pedra de estimação com um slogan:',
  ],
  'bilhete-geladeira': [
    'Bilhete para quem comeu o pudim que era de todo mundo:',
    'Recado na geladeira para o próximo que abrir a porta:',
    'Bilhete avisando que o bolo acabou (foi você):',
    'Recado para quem deixa a garrafa vazia na geladeira:',
  ],
  'letra-inventada': [
    'Complete o verso: "acordei cedinho e o café..."',
    'Rime com saudade: "voltei pra casa e..."',
    'Verso da música sobre a segunda-feira:',
    'Complete o refrão: "se o Wi-Fi cair, eu..."',
  ],
  'personagem': [
    'Fale como um mordomo anunciando que o jantar queimou:',
    'Responda como um pirata que perdeu o mapa do tesouro:',
    'Fale como um robô aprendendo a contar piada:',
    'Responda como uma avó chamando todo mundo para comer:',
  ],
  'polemica': [
    'Defenda: feijão vai POR CIMA do arroz, sempre.',
    'Opinião forte: dormir de meia é o único jeito certo.',
    'Defenda que pipoca doce ganha da salgada, sem discussão.',
    'Sustente: banho à noite é infinitamente melhor que de manhã.',
  ],
  'mensagem-nunca': [
    'A mensagem que você nunca mandaria para o grupo da família:',
    'Escreva a mensagem que você apagou antes de enviar:',
    'A mensagem proibida para o chefe numa segunda-feira:',
    'O que você nunca teria coragem de mandar para o crush:',
  ],
  'tripla': [
    'Três coisas que você encontra na bolsa da vó:',
    'Três desculpas para não lavar a louça:',
    'Três itens proibidos no almoço de domingo:',
    'Três coisas que somem dentro de casa:',
    'Três sinais de que a reunião podia ser um e-mail:',
  ],
};
