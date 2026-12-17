/// Motor puro do jogo **Complete a frase** (Última palavra da frase).
///
/// A partida é um programa de TV com quadros: a abertura é o clássico
/// completar a frase, as rodadas do meio sorteiam quadros diferentes
/// (uma palavra só, a pior desculpa, título de filme, legenda, slogan
/// absurdo, bilhete de geladeira, letra inventada, personagem,
/// polêmica leve…), sem repetir o mesmo quadro em sequência quando dá,
/// e a rodada final é um quadro especial valendo o dobro (se o
/// anfitrião mantiver o dobro ligado). O **modo** da partida
/// (`classico`, `polemica`, `familia`, `relampago` ou `maratona`) é
/// um preset de clima, rodadas e tempos — ver [FraseConfig] para a
/// regra de conflito com os campos explícitos. O clima da partida
/// (`familia`, `misto` ou `polemica`) filtra as polêmicas leves. Em
/// todo quadro, todos escrevem no próprio celular dentro do
/// tempo do quadro, as respostas aparecem
/// embaralhadas e anônimas (em ordem girada por jogador, para ninguém
/// ancorar na primeira da lista), e cada um vota na mais engraçada —
/// sem votar na própria, podendo trocar de resposta e de voto até a
/// fase fechar. A fase fecha quando todos os **conectados** agiram ou
/// quando o tempo zera; quem desconectou ou não respondeu nunca trava
/// a turma, e o anfitrião pode forçar o avanço a qualquer momento.
///
/// Pontuação (configurável pelo anfitrião): por padrão 100 por voto
/// recebido e bônus de 50 para a(s) resposta(s) mais votada(s) — mas
/// só quando há destaque de verdade: se todas as respostas empatam,
/// ninguém leva o bônus. Na **rodada final** (partidas com mais de
/// uma rodada), se o dobro estiver ligado, o total da rodada (votos
/// + bônus) vale o dobro, para a virada ser possível até o fim. Quem
/// não responde a tempo é substituído pelo **Robô da Mansão** (se o
/// anfitrião mantiver o robô ligado; desligado, quem não responde
/// fica sem resposta na votação), com teto justo para ele não
/// dominar: só a resposta dele mais votada da rodada pontua, e mesmo
/// assim só **metade** dos pontos.
///
/// Jogar de novo na mesma sala mantém a **série**: vitórias e pontos
/// somados entre partidas ficam no placar da série, e as frases da
/// partida anterior só voltam ao baralho depois das inéditas.
///
/// O motor não conhece rede nem relógio do sistema: quem chama passa o
/// instante atual (`now`) nas ações e em [tick], o que deixa os testes
/// determinísticos. A visão de cada jogador ([viewFor]) nunca vaza os
/// autores durante a votação.
///
/// As cenas explicativas (abertura, explicação do quadro, chamada de
/// votação, resultados) **pausam o relógio da fase** enquanto estiverem
/// abertas em qualquer celular ([setSceneOpen]): ler a explicação sem
/// pressa nunca come o tempo de escrever ou votar. O prazo só volta a
/// correr quando o último jogador toca para avançar.
library;

import 'dart:math';

import '../data/complete_frase_phrases.dart';

enum FrasePhase { escrita, votacao, resultados, fim }

/// Um modo de partida: preset coerente de clima, rodadas e tempos,
/// com nome e descrição curta para a tela de configurações e o guia.
class FraseModoInfo {
  const FraseModoInfo({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.clima,
    required this.rounds,
    required this.writeSeconds,
    required this.voteSeconds,
    required this.resultsSeconds,
  });

  /// Id estável do modo (`classico`, `polemica`, `familia`,
  /// `relampago` ou `maratona`): é o valor de [FraseConfig.modo].
  final String id;
  final String nome;
  final String descricao;

  /// Clima que o modo impõe à partida.
  final String clima;

  /// Rodadas e tempos base do preset (campos explícitos da
  /// configuração vencem estes valores; ver [FraseConfig]).
  final int rounds;
  final int writeSeconds;
  final int voteSeconds;
  final int resultsSeconds;

  /// Configuração pronta deste modo, sem nenhum ajuste do anfitrião.
  FraseConfig get preset => FraseConfig(modo: id);

  Map<String, Object?> toJson() => {
    'id': id,
    'nome': nome,
    'descricao': descricao,
    'clima': clima,
    'rodadas': rounds,
    'tempoEscrita': writeSeconds,
    'tempoVotacao': voteSeconds,
    'tempoResultados': resultsSeconds,
  };

  @override
  bool operator ==(Object other) => other is FraseModoInfo && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Configuração da partida, escolhida pelo anfitrião.
///
/// O **modo** ([modo]) é um preset de clima, rodadas e tempos
/// ([modos]): `classico` (5 rodadas, clima misto), `polemica` (clima
/// polêmico), `familia` (clima família, sem polêmicas), `relampago`
/// (3 rodadas e tempos curtos) e `maratona` (12 rodadas, passando
/// por todos os quadros).
///
/// **Regra de conflito** entre modo e campos explícitos: rodadas e
/// tempos informados explicitamente vencem o preset (o anfitrião
/// pode pegar o relâmpago e alongar a escrita, por exemplo), mas o
/// **clima é sempre o do modo** quando um modo válido é informado —
/// para mudar o clima, muda-se o modo. Campo não informado herda o
/// preset do modo. Sem modo informado (configuração ou JSON de
/// versões antigas, que só tinham clima), o modo é deduzido do
/// clima: `familia` → modo família, `polemica` → modo polêmica e
/// qualquer outro caso → clássico, sem mexer em rodadas/tempos
/// explícitos. Para trocar de modo aplicando o preset inteiro
/// (mantendo categorias, robô, dobro e pontos), use [comModo]; para
/// o preset puro, [presetDoModo] ou os presets nomeados
/// ([classico], [polemica], [familia], [relampago], [maratona]).
///
/// Além do modo, o anfitrião controla: [roboAtivo] (o Robô da Mansão
/// cobre quem não responde; desligado, quem não responde fica sem
/// resposta na votação), [rodadaFinalDobro] (a rodada final vale o
/// dobro), [pontosPorVoto] e [bonusMaisVotada] (pontuação; o dobro
/// da final multiplica o total da rodada, bônus incluído) e
/// [categorias] (filtro temático que convive com modo/clima: no
/// clima família nenhuma polêmica entra, mesmo escolhendo a
/// categoria das polêmicas; no polêmico, a preferência por polêmica
/// vale dentro das categorias escolhidas).
class FraseConfig {
  // Campos privados de propósito: `null` marca "não informado" e os
  // getters públicos resolvem preset do modo / padrão. Quem chama usa
  // os nomes públicos (rounds:, modo:, roboAtivo:…).
  const FraseConfig({
    this._rounds,
    this._writeSeconds,
    this._voteSeconds,
    this._resultsSeconds,
    this.categorias = const [],
    this._clima,
    this._modo,
    this._roboAtivo,
    this._rodadaFinalDobro,
    this._pontosPorVoto,
    this._bonusMaisVotada,
  });

  // Valores como o anfitrião informou: `null` = não informou, e aí
  // vale o preset do modo (ou o padrão). É assim que campo explícito
  // vence o preset sem precisar de bandeiras extras.
  final int? _rounds;
  final int? _writeSeconds;
  final int? _voteSeconds;
  final int? _resultsSeconds;
  final String? _clima;
  final String? _modo;
  final bool? _roboAtivo;
  final bool? _rodadaFinalDobro;
  final int? _pontosPorVoto;
  final int? _bonusMaisVotada;

  static const String climaFamilia = 'familia';
  static const String climaMisto = 'misto';
  static const String climaPolemica = 'polemica';
  static const List<String> climas = [climaFamilia, climaMisto, climaPolemica];

  static const String modoClassico = 'classico';
  static const String modoPolemica = 'polemica';
  static const String modoFamilia = 'familia';
  static const String modoRelampago = 'relampago';
  static const String modoMaratona = 'maratona';

  /// Ids dos modos, na ordem de exibição.
  static const List<String> modoIds = [
    modoClassico,
    modoPolemica,
    modoFamilia,
    modoRelampago,
    modoMaratona,
  ];

  /// Catálogo de modos para a tela de configurações e o guia: id,
  /// nome, descrição curta e o preset (clima, rodadas e tempos).
  static const List<FraseModoInfo> modos = [
    FraseModoInfo(
      id: modoClassico,
      nome: 'Clássico',
      descricao:
          'O programa completo: 5 rodadas de quadros variados, clima '
          'misto e rodada final em dobro.',
      clima: climaMisto,
      rounds: 5,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
    FraseModoInfo(
      id: modoPolemica,
      nome: 'Polêmica',
      descricao:
          'Opiniões bobas e debatíveis em destaque, da abertura à '
          'rodada final.',
      clima: climaPolemica,
      rounds: 5,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
    FraseModoInfo(
      id: modoFamilia,
      nome: 'Família',
      descricao: 'Sem polêmicas: para jogar com todo mundo, de qualquer idade.',
      clima: climaFamilia,
      rounds: 5,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
    FraseModoInfo(
      id: modoRelampago,
      nome: 'Relâmpago',
      descricao:
          '3 rodadas rápidas, com metade do tempo para escrever e votar.',
      clima: climaMisto,
      rounds: 3,
      writeSeconds: 30,
      voteSeconds: 15,
      resultsSeconds: 8,
    ),
    FraseModoInfo(
      id: modoMaratona,
      nome: 'Maratona',
      descricao:
          '12 rodadas passando por todos os quadros do programa, sem '
          'pressa de acabar.',
      clima: climaMisto,
      rounds: 12,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
  ];

  /// Tetos jogáveis da pontuação configurável (o piso é 0: dá para
  /// jogar só pelo bônus, ou só pelos votos).
  static const int maxPontosPorVoto = 1000;
  static const int maxBonusMaisVotada = 1000;

  /// Preset puro de um modo (id inválido cai no clássico), já
  /// sanitizado, pronto para a tela aplicar e depois ajustar.
  static FraseConfig presetDoModo(String modo) =>
      FraseConfig(modo: modo).sanitized();

  /// Descrição de um modo pelo id, ou `null` se o id não existe.
  static FraseModoInfo? infoDoModo(String modo) {
    final id = modo.trim().toLowerCase();
    for (final info in modos) {
      if (info.id == id) return info;
    }
    return null;
  }

  /// Partida curta e ágil (3 rodadas, modo clássico).
  static const FraseConfig rapida = FraseConfig(
    modo: modoClassico,
    rounds: 3,
    writeSeconds: 45,
    voteSeconds: 20,
    resultsSeconds: 12,
  );

  /// Modo clássico: 5 rodadas, clima misto, final em dobro.
  static const FraseConfig classico = FraseConfig(modo: modoClassico);

  /// Partida padrão (a mesma do modo clássico).
  static const FraseConfig classica = classico;

  /// Partida longa para a turma que não quer parar (8 rodadas com
  /// tempos folgados, modo clássico).
  static const FraseConfig longa = FraseConfig(
    modo: modoClassico,
    rounds: 8,
    writeSeconds: 75,
    voteSeconds: 40,
    resultsSeconds: 20,
  );

  /// Modo família: nenhuma polêmica, para jogar com todo mundo.
  static const FraseConfig familia = FraseConfig(modo: modoFamilia);

  /// Modo polêmica: opiniões bobas e debatíveis em destaque.
  static const FraseConfig polemica = FraseConfig(modo: modoPolemica);

  /// Modo relâmpago: 3 rodadas e tempos curtos.
  static const FraseConfig relampago = FraseConfig(modo: modoRelampago);

  /// Modo maratona: 12 rodadas, todos os quadros do programa.
  static const FraseConfig maratona = FraseConfig(modo: modoMaratona);

  /// Categorias sorteáveis; vazio = todas as do banco. Categorias que
  /// não existem no banco são ignoradas (e se nenhuma sobrar, vale tudo).
  final List<String> categorias;

  /// Modo informado e válido, ou `null` se não veio modo (ou veio um
  /// id desconhecido, que é tratado como não informado).
  String? get _modoExplicito {
    final id = _modo?.trim().toLowerCase();
    return modoIds.contains(id) ? id : null;
  }

  /// Clima informado e válido, ou `null`.
  String? get _climaExplicito {
    final id = _clima?.trim().toLowerCase();
    return climas.contains(id) ? id : null;
  }

  /// Modo da partida. Sem modo informado, é deduzido do clima
  /// (compatibilidade com configurações antigas); sem nenhum dos
  /// dois, é o clássico.
  String get modo =>
      _modoExplicito ??
      switch (_climaExplicito) {
        climaFamilia => modoFamilia,
        climaPolemica => modoPolemica,
        _ => modoClassico,
      };

  /// Nome, descrição e preset do modo desta configuração.
  FraseModoInfo get infoModo => modos.firstWhere((info) => info.id == modo);

  /// Clima da partida: com modo informado, é sempre o clima do modo;
  /// sem modo, vale o clima informado (ou o do modo deduzido).
  String get clima => _modoExplicito != null
      ? infoModo.clima
      : (_climaExplicito ?? infoModo.clima);

  /// Rodadas da partida (explícito vence o preset do modo).
  int get rounds => _rounds ?? infoModo.rounds;

  /// Tempo base de escrita, em segundos (cada quadro aplica o seu
  /// fator sobre ele).
  int get writeSeconds => _writeSeconds ?? infoModo.writeSeconds;

  /// Tempo base de votação, em segundos.
  int get voteSeconds => _voteSeconds ?? infoModo.voteSeconds;

  /// Tempo da tela de resultados antes de avançar sozinha.
  int get resultsSeconds => _resultsSeconds ?? infoModo.resultsSeconds;

  /// O Robô da Mansão cobre quem não responde a tempo. Desligado,
  /// quem não responde fica sem resposta na votação e no placar.
  bool get roboAtivo => _roboAtivo ?? true;

  /// A rodada final vale o dobro (em partidas com mais de uma
  /// rodada). Desligado, a final pontua como qualquer rodada.
  bool get rodadaFinalDobro => _rodadaFinalDobro ?? true;

  /// Pontos por voto recebido.
  int get pontosPorVoto => _pontosPorVoto ?? 100;

  /// Bônus da(s) resposta(s) mais votada(s) da rodada.
  int get bonusMaisVotada => _bonusMaisVotada ?? 50;

  /// Cópia com ajustes. Campo não passado mantém o que foi
  /// informado (inclusive "não informado", que segue herdando do
  /// modo). Atenção: com modo informado, passar [clima] não muda o
  /// clima — quem manda é o modo; use [comModo] para trocar de modo
  /// e de clima juntos.
  FraseConfig copyWith({
    String? modo,
    int? rounds,
    int? writeSeconds,
    int? voteSeconds,
    int? resultsSeconds,
    List<String>? categorias,
    String? clima,
    bool? roboAtivo,
    bool? rodadaFinalDobro,
    int? pontosPorVoto,
    int? bonusMaisVotada,
  }) => FraseConfig(
    modo: modo ?? _modo,
    rounds: rounds ?? _rounds,
    writeSeconds: writeSeconds ?? _writeSeconds,
    voteSeconds: voteSeconds ?? _voteSeconds,
    resultsSeconds: resultsSeconds ?? _resultsSeconds,
    categorias: categorias ?? this.categorias,
    clima: clima ?? _clima,
    roboAtivo: roboAtivo ?? _roboAtivo,
    rodadaFinalDobro: rodadaFinalDobro ?? _rodadaFinalDobro,
    pontosPorVoto: pontosPorVoto ?? _pontosPorVoto,
    bonusMaisVotada: bonusMaisVotada ?? _bonusMaisVotada,
  );

  /// Troca de modo aplicando o preset inteiro do novo modo (clima,
  /// rodadas e tempos), mantendo os ajustes do anfitrião que não são
  /// do preset: categorias, robô, dobro da final e pontuação.
  FraseConfig comModo(String novoModo) => FraseConfig(
    modo: novoModo,
    categorias: categorias,
    roboAtivo: roboAtivo,
    rodadaFinalDobro: rodadaFinalDobro,
    pontosPorVoto: pontosPorVoto,
    bonusMaisVotada: bonusMaisVotada,
  );

  /// Versão segura da configuração: valores fora do razoável (vindos de
  /// JSON antigo ou de uma tela nova) são presos a limites jogáveis em
  /// vez de quebrarem a partida. Tempos zerados continuam permitidos
  /// (fase encerra na hora), mas nunca negativos. O resultado vem com
  /// todos os campos explícitos e resolvidos (modo e clima inclusos).
  FraseConfig sanitized() => FraseConfig(
    modo: modo,
    rounds: rounds.clamp(1, 20),
    writeSeconds: writeSeconds.clamp(0, 300),
    voteSeconds: voteSeconds.clamp(0, 300),
    resultsSeconds: resultsSeconds.clamp(0, 180),
    categorias: [
      for (final categoria in categorias.map((c) => c.trim()).toSet())
        if (categoria.isNotEmpty) categoria,
    ],
    clima: clima,
    roboAtivo: roboAtivo,
    rodadaFinalDobro: rodadaFinalDobro,
    pontosPorVoto: pontosPorVoto.clamp(0, maxPontosPorVoto),
    bonusMaisVotada: bonusMaisVotada.clamp(0, maxBonusMaisVotada),
  );

  Map<String, Object?> toJson() => {
    'modo': modo,
    'rounds': rounds,
    'writeSeconds': writeSeconds,
    'voteSeconds': voteSeconds,
    'resultsSeconds': resultsSeconds,
    'categorias': categorias,
    'clima': clima,
    'roboAtivo': roboAtivo,
    'rodadaFinalDobro': rodadaFinalDobro,
    'pontosPorVoto': pontosPorVoto,
    'bonusMaisVotada': bonusMaisVotada,
  };

  /// Lê a configuração de JSON. Campos ausentes (JSON de versões
  /// antigas, sem modo/robô/pontuação) valem como "não informado":
  /// herdam o preset do modo deduzido do clima, ou os padrões.
  factory FraseConfig.fromJson(Map<String, Object?> json) => FraseConfig(
    modo: json['modo'] is String ? json['modo'] as String : null,
    rounds: _asInt(json['rounds']),
    writeSeconds: _asInt(json['writeSeconds']),
    voteSeconds: _asInt(json['voteSeconds']),
    resultsSeconds: _asInt(json['resultsSeconds']),
    categorias: [
      for (final categoria in (json['categorias'] as List? ?? const []))
        if (categoria is String) categoria,
    ],
    clima: json['clima'] is String ? json['clima'] as String : null,
    roboAtivo: json['roboAtivo'] is bool ? json['roboAtivo'] as bool : null,
    rodadaFinalDobro: json['rodadaFinalDobro'] is bool
        ? json['rodadaFinalDobro'] as bool
        : null,
    pontosPorVoto: _asInt(json['pontosPorVoto']),
    bonusMaisVotada: _asInt(json['bonusMaisVotada']),
  );

  @override
  bool operator ==(Object other) =>
      other is FraseConfig &&
      other.modo == modo &&
      other.rounds == rounds &&
      other.writeSeconds == writeSeconds &&
      other.voteSeconds == voteSeconds &&
      other.resultsSeconds == resultsSeconds &&
      other.clima == clima &&
      other.roboAtivo == roboAtivo &&
      other.rodadaFinalDobro == rodadaFinalDobro &&
      other.pontosPorVoto == pontosPorVoto &&
      other.bonusMaisVotada == bonusMaisVotada &&
      other.categorias.length == categorias.length &&
      other.categorias.every(categorias.contains);

  @override
  int get hashCode => Object.hash(
    modo,
    rounds,
    writeSeconds,
    voteSeconds,
    resultsSeconds,
    clima,
    roboAtivo,
    rodadaFinalDobro,
    pontosPorVoto,
    bonusMaisVotada,
    Object.hashAllUnordered(categorias),
  );
}

/// JSON de rede pode trazer `5.0` onde esperamos `5`: aceita os dois.
int? _asInt(Object? value) => value is num ? value.toInt() : null;

class FrasePlayer {
  FrasePlayer({required this.id, required this.name, this.score = 0});

  final String id;
  final String name;

  /// Pontos na partida atual.
  int score;

  /// Desconectado não trava a fase: os conectados fecham sem ele e,
  /// se o robô estiver ligado, o Robô da Mansão cobre a resposta que
  /// faltar.
  bool connected = true;

  /// Série (jogar de novo na mesma sala): vitórias e pontos somados
  /// das partidas já encerradas.
  int seriesWins = 0;
  int seriesScore = 0;
}

/// Uma resposta da rodada atual.
class FraseAnswer {
  FraseAnswer({required this.id, required this.authorId, required this.text});

  final String id;

  /// Id do jogador, ou [CompleteFraseGame.robotId] para o Robô da Mansão.
  final String authorId;
  final String text;

  /// Ids de quem votou nesta resposta.
  final Set<String> votes = {};

  /// Pontos ganhos nesta rodada (preenchido ao entrar nos resultados).
  int pointsEarned = 0;

  /// Ganhou o bônus de mais votada nesta rodada.
  bool wonBonus = false;

  /// Só para respostas do robô: `true` se foi a resposta dele que somou
  /// pontos na rodada (a mais votada entre as do robô, valendo metade).
  /// As demais ficam com [pointsEarned] zerado mesmo recebendo votos.
  bool scoredForRobot = false;

  bool get isRobot => authorId == CompleteFraseGame.robotId;
}

class CompleteFraseGame {
  CompleteFraseGame({
    required List<({String id, String name})> players,
    required this.hostId,
    FraseConfig config = const FraseConfig(),
    Random? random,
    List<FrasePrompt>? prompts,
    List<String>? robotAnswers,
  }) : config = config.sanitized(),
       _random = random ?? Random(),
       _prompts = prompts ?? frasePrompts,
       _robotAnswers = robotAnswers ?? roboRespostas,
       _customRobotAnswers = robotAnswers != null,
       players = [
         for (final p in players)
           FrasePlayer(id: p.id.trim(), name: p.name.trim()),
       ] {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError(
        'Complete a frase precisa de $minPlayers a $maxPlayers jogadores.',
      );
    }
    final ids = <String>{};
    for (final player in this.players) {
      if (player.id.isEmpty || !ids.add(player.id)) {
        throw ArgumentError('Jogadores precisam de ids únicos e não vazios.');
      }
      if (player.name.isEmpty || player.name.length > 24) {
        throw ArgumentError('Nome de jogador precisa de 1 a 24 caracteres.');
      }
    }
    if (!ids.contains(hostId)) {
      throw ArgumentError('O anfitrião precisa estar entre os jogadores.');
    }
    if (_prompts.isEmpty || _robotAnswers.isEmpty) {
      throw ArgumentError('Banco de frases e respostas do robô são exigidos.');
    }
  }

  static const int minPlayers = 3;
  static const int maxPlayers = 12;
  static const String robotId = 'robo';
  static const String robotName = 'Robô da Mansão';

  /// Pontuação padrão (a da partida é [FraseConfig.pontosPorVoto] e
  /// [FraseConfig.bonusMaisVotada], configuráveis pelo anfitrião).
  static const int pointsPerVote = 100;
  static const int winnerBonus = 50;
  static const int maxAnswerLength = 90;

  final String hostId;
  final FraseConfig config;
  final List<FrasePlayer> players;
  final Random _random;
  final List<FrasePrompt> _prompts;
  final List<String> _robotAnswers;
  final bool _customRobotAnswers;

  FrasePhase phase = FrasePhase.escrita;

  /// Rodada atual, começando em 1.
  int round = 1;

  /// Número da partida na série (1 na primeira, 2 na revanche…).
  int matchNumber = 1;

  int robotScore = 0;
  int robotSeriesWins = 0;
  int robotSeriesScore = 0;

  FrasePrompt? _currentPrompt;
  DateTime? _deadline;

  /// Jogadores com uma cena explicativa aberta agora. Enquanto houver
  /// alguém lendo, o relógio da fase fica pausado em [_pausedAt] e o
  /// prazo é deslocado na retomada, sem punir a leitura.
  final Set<String> _sceneReaders = {};
  DateTime? _pausedAt;

  /// Baralho de quadros das rodadas do meio, embaralhado e sem repetir
  /// o mesmo quadro em sequência enquanto houver alternativa.
  List<String> _formatDeck = [];
  String? _lastFormatId;
  int _lastPromptIndex = -1;

  /// Prompts já usados na série: só voltam depois dos inéditos, para a
  /// revanche não repetir o jogo.
  final Set<int> _usedPromptIndexes = {};

  /// Respostas de robô embaralhadas por quadro, sem repetição enquanto der.
  final Map<String, List<int>> _robotDecks = {};
  final Map<String, int> _robotDeckIndexes = {};

  /// Respostas enviadas na fase de escrita, por jogador.
  final Map<String, String> _submitted = {};

  /// Respostas da rodada em ordem embaralhada (a partir da votação).
  List<FraseAnswer> _answers = [];

  /// Pontos da rodada por jogador (preenchido nos resultados).
  final Map<String, int> _roundPoints = {};
  int _robotRoundPoints = 0;

  bool _started = false;
  bool _seriesRecorded = false;

  FrasePrompt get currentPrompt => _currentPrompt!;
  bool get isStarted => _started;
  bool get isFinished => phase == FrasePhase.fim;

  /// Quadro da rodada atual (regra, tempo e limite próprios).
  FraseFormato get currentFormat =>
      formatoPorId(_currentPrompt?.formato ?? 'completar');

  /// Limite de caracteres da resposta neste quadro.
  int get answerLimit => currentFormat.limiteCaracteres;

  /// Categorias de fato sorteáveis nesta partida, já cruzando a
  /// escolha do anfitrião com o clima do modo: no clima família, uma
  /// categoria só de polêmicas não entra (o clima manda mais que a
  /// categoria), e se nenhuma escolhida sobrar, valem todas as
  /// sorteáveis no clima.
  List<String> get categoriasAtivas {
    final sorteaveis = {
      for (final prompt in _prompts)
        if (config.clima != FraseConfig.climaFamilia || !prompt.polemica)
          prompt.categoria,
    };
    final escolhidas = config.categorias.where(sorteaveis.contains).toList();
    return escolhidas.isEmpty ? sorteaveis.toList() : escolhidas;
  }

  /// Última rodada da partida (com ou sem dobro).
  bool get isLastRound => round >= config.rounds;

  /// Rodada final de uma partida com mais de uma rodada (quadro
  /// especial de encerramento; o dobro depende de
  /// [FraseConfig.rodadaFinalDobro]).
  bool get isFinalRound => config.rounds > 1 && isLastRound;

  /// Multiplicador de pontos da rodada atual: 2 na final com o dobro
  /// ligado, 1 nas demais (e na final com o dobro desligado).
  int get pointsMultiplier => isFinalRound && config.rodadaFinalDobro ? 2 : 1;

  /// Tempo real de escrita: o tempo base vezes o fator do quadro
  /// (uma palavra só é rápido; personagem e polêmica pedem o tempo
  /// cheio). Todos escrevem ao mesmo tempo, então não escala com a turma.
  int get writeDurationSeconds =>
      (config.writeSeconds * currentFormat.fatorEscrita).round();

  /// Tempo real de votação: tempo base vezes o fator do quadro, mais
  /// 2s extras por jogador acima de 6 (mais respostas para ler).
  int get voteDurationSeconds =>
      (config.voteSeconds * currentFormat.fatorVotacao).round() +
      (players.length > 6 ? (players.length - 6) * 2 : 0);

  /// Tempo real dos resultados: 2s extras por jogador acima de 4 (até
  /// +16s), para dar tempo de ler autores e votos antes de avançar.
  int get resultsDurationSeconds =>
      config.resultsSeconds +
      (players.length > 4 ? min(16, (players.length - 4) * 2) : 0);

  FrasePlayer? playerById(String id) {
    for (final player in players) {
      if (player.id == id) return player;
    }
    return null;
  }

  String authorName(String authorId) =>
      authorId == robotId ? robotName : (playerById(authorId)?.name ?? '?');

  /// Começa uma série nova (partida 1, placar da série zerado).
  void start(DateTime now) {
    matchNumber = 1;
    robotSeriesWins = 0;
    robotSeriesScore = 0;
    for (final player in players) {
      player.seriesWins = 0;
      player.seriesScore = 0;
    }
    _usedPromptIndexes.clear();
    _beginMatch(now);
  }

  /// Jogar de novo na mesma sala: se a partida anterior terminou, ela
  /// entra para a série (vitórias e pontos somados) antes de zerar o
  /// placar; as frases dela ficam para o fim do baralho. Chamar no
  /// meio de uma partida abandona a partida sem registrar na série.
  void restart(DateTime now) {
    if (_started && isFinished && !_seriesRecorded) {
      final winners = winnerIds.toSet();
      for (final player in players) {
        player.seriesScore += player.score;
        if (winners.contains(player.id)) player.seriesWins++;
      }
      robotSeriesScore += robotScore;
      if (winners.contains(robotId)) robotSeriesWins++;
      _seriesRecorded = true;
    }
    if (_started) matchNumber++;
    _beginMatch(now);
  }

  void _beginMatch(DateTime now) {
    _started = true;
    _seriesRecorded = false;
    _sceneReaders.clear();
    _pausedAt = null;
    round = 1;
    robotScore = 0;
    for (final player in players) {
      player.score = 0;
    }
    _formatDeck = [];
    _lastFormatId = null;
    _robotDecks.clear();
    _robotDeckIndexes.clear();
    _beginWriting(now);
  }

  /// Quadro especial da rodada final: polêmica no clima polêmico, a
  /// mensagem que você nunca mandaria nos demais.
  String get _finalFormatId =>
      config.clima == FraseConfig.climaPolemica ? 'polemica' : 'mensagem-nunca';

  /// Prompts sorteáveis de um quadro, respeitando categorias ativas e
  /// clima. O clima manda mais que a categoria: no família, polêmica
  /// nunca entra, mesmo se a categoria escolhida for a das polêmicas.
  /// No clima polêmico, quadro que tem prompt polêmico sorteia só dele.
  List<int> _promptPool(String formato) {
    final ativas = categoriasAtivas.toSet();
    List<int> filter({
      required bool useCategories,
      required bool useFormat,
    }) => [
      for (var i = 0; i < _prompts.length; i++)
        if ((!useFormat || _prompts[i].formato == formato) &&
            (!useCategories || ativas.contains(_prompts[i].categoria)) &&
            (config.clima != FraseConfig.climaFamilia || !_prompts[i].polemica))
          i,
    ];
    var pool = filter(useCategories: true, useFormat: true);
    if (pool.isEmpty) pool = filter(useCategories: false, useFormat: true);
    if (pool.isEmpty && formato == 'completar') {
      // Banco customizado sem o quadro clássico: qualquer prompt serve.
      pool = filter(useCategories: false, useFormat: false);
    }
    if (config.clima == FraseConfig.climaPolemica) {
      final polemicas = pool.where((i) => _prompts[i].polemica).toList();
      if (polemicas.isNotEmpty) return polemicas;
    }
    return pool;
  }

  /// Quadros que têm prompt sorteável neste clima/categorias.
  List<FraseFormato> get formatosDisponiveis => [
    for (final formato in fraseFormatos)
      if ((!formato.soComPolemica ||
              config.clima != FraseConfig.climaFamilia) &&
          _promptPool(formato.id).isNotEmpty)
        formato,
  ];

  /// Quadro da rodada: abertura clássica, meio sorteado sem repetir em
  /// sequência, final especial. O quadro da final fica fora do baralho
  /// do meio para a estreia dele ser o clímax.
  String _formatForRound() {
    final available = formatosDisponiveis.map((f) => f.id).toSet();
    if (available.isEmpty) return 'completar';
    if (round == 1) {
      return available.contains('completar') ? 'completar' : available.first;
    }
    if (isLastRound && config.rounds > 1) {
      if (available.contains(_finalFormatId)) return _finalFormatId;
      return available.contains('completar') ? 'completar' : available.first;
    }
    if (_formatDeck.isEmpty) {
      _formatDeck =
          available
              .where((id) => id != 'completar' && id != _finalFormatId)
              .toList()
            ..shuffle(_random);
      // Não repetir o quadro anterior ao reembaralhar, se der.
      if (_formatDeck.length > 1 && _formatDeck.first == _lastFormatId) {
        final tmp = _formatDeck[0];
        _formatDeck[0] = _formatDeck[1];
        _formatDeck[1] = tmp;
      }
    }
    if (_formatDeck.isEmpty) return 'completar';
    return _formatDeck.removeAt(0);
  }

  /// Sorteia o prompt do quadro: inédito na série primeiro, categoria
  /// diferente da rodada anterior quando dá, sem repetir na partida
  /// enquanto houver prompt novo do quadro.
  int _drawPromptIndex(String formato) {
    var pool = _promptPool(formato);
    if (pool.isEmpty) pool = [for (var i = 0; i < _prompts.length; i++) i];
    var candidates = pool
        .where((i) => !_usedPromptIndexes.contains(i))
        .toList();
    if (candidates.isEmpty) {
      candidates = pool.where((i) => i != _lastPromptIndex).toList();
      if (candidates.isEmpty) candidates = pool;
    }
    final lastCategory = _lastPromptIndex >= 0
        ? _prompts[_lastPromptIndex].categoria
        : null;
    final differentCategory = candidates
        .where((i) => _prompts[i].categoria != lastCategory)
        .toList();
    if (differentCategory.isNotEmpty) candidates = differentCategory;
    return candidates[_random.nextInt(candidates.length)];
  }

  void _beginWriting(DateTime now) {
    phase = FrasePhase.escrita;
    _submitted.clear();
    _answers = [];
    _roundPoints.clear();
    _robotRoundPoints = 0;
    final formato = _formatForRound();
    final promptIndex = _drawPromptIndex(formato);
    _usedPromptIndexes.add(promptIndex);
    _lastPromptIndex = promptIndex;
    _lastFormatId = _prompts[promptIndex].formato;
    _currentPrompt = _prompts[promptIndex];
    _deadline = now.add(Duration(seconds: writeDurationSeconds));
  }

  /// Repertório do robô para o quadro atual (lista customizada injetada
  /// vale para todos os quadros).
  List<String> get _robotAnswersForFormat {
    if (_customRobotAnswers) return _robotAnswers;
    return roboRespostasPorFormato[currentFormat.id] ?? _robotAnswers;
  }

  /// Próxima resposta do robô: prefere inédita na rodada; se o banco
  /// acabar, repete outra resposta do robô — mas nunca copia a de um
  /// jogador (senão o voto se divide), salvo se não houver alternativa.
  String _nextRobotAnswer(
    Set<String> playerNormalized,
    Set<String> robotUsedNormalized,
  ) {
    final answers = _robotAnswersForFormat;
    final key = _customRobotAnswers ? '*' : currentFormat.id;
    var deck = _robotDecks[key];
    if (deck == null || deck.length != answers.length) {
      deck = List.generate(answers.length, (i) => i)..shuffle(_random);
      _robotDecks[key] = deck;
      _robotDeckIndexes[key] = 0;
    }
    var index = _robotDeckIndexes[key] ?? 0;
    String? fallback;
    for (var tries = 0; tries < deck.length * 2; tries++) {
      if (index >= deck.length) {
        deck.shuffle(_random);
        index = 0;
      }
      final candidate = answers[deck[index++]];
      final normalized = _normalizeForCompare(candidate);
      if (playerNormalized.contains(normalized)) continue;
      fallback ??= candidate;
      if (!robotUsedNormalized.contains(normalized)) {
        _robotDeckIndexes[key] = index;
        return candidate;
      }
    }
    _robotDeckIndexes[key] = index;
    return fallback ?? answers[deck.last];
  }

  void _beginVoting(DateTime now) {
    // Quem não respondeu é substituído pelo Robô da Mansão — se o
    // robô estiver ligado. Desligado, quem não respondeu fica sem
    // resposta: não entra na votação nem pontua na rodada.
    final playerTexts = {
      for (final text in _submitted.values) _normalizeForCompare(text),
    };
    final robotUsed = <String>{};
    final answers = <FraseAnswer>[];
    for (final player in players) {
      final text = _submitted[player.id];
      if (text != null) {
        answers.add(FraseAnswer(id: '', authorId: player.id, text: text));
      } else if (config.roboAtivo) {
        final robotText = _nextRobotAnswer(playerTexts, robotUsed);
        robotUsed.add(_normalizeForCompare(robotText));
        answers.add(FraseAnswer(id: '', authorId: robotId, text: robotText));
      }
    }
    if (answers.isEmpty) {
      // Ninguém respondeu e o robô está desligado: não há o que
      // votar, a rodada vai direto aos resultados (zerada).
      _answers = [];
      _beginResults(now);
      return;
    }
    answers.shuffle(_random);
    // Ids só depois de embaralhar, para não denunciarem a ordem de
    // envio; o número da partida evita voto fantasma da revanche.
    _answers = [
      for (var i = 0; i < answers.length; i++)
        FraseAnswer(
          id: 'p${matchNumber}r${round}a$i',
          authorId: answers[i].authorId,
          text: answers[i].text,
        ),
    ];
    phase = FrasePhase.votacao;
    _deadline = now.add(Duration(seconds: voteDurationSeconds));
  }

  void _beginResults(DateTime now) {
    var maxVotes = 0;
    var bestRobotVotes = 0;
    for (final answer in _answers) {
      if (answer.votes.length > maxVotes) maxVotes = answer.votes.length;
      if (answer.isRobot && answer.votes.length > bestRobotVotes) {
        bestRobotVotes = answer.votes.length;
      }
    }
    // Bônus só com destaque de verdade: se todas empatam, ninguém é
    // "a mais votada" e o bônus não infla o placar à toa.
    final hasStandout =
        maxVotes > 0 && _answers.any((a) => a.votes.length < maxVotes);
    final multiplier = pointsMultiplier;
    var robotAlreadyScored = false;
    _roundPoints.clear();
    _robotRoundPoints = 0;
    for (final answer in _answers) {
      answer.wonBonus = hasStandout && answer.votes.length == maxVotes;
      // Pontuação do anfitrião; o dobro da final multiplica o total
      // da rodada (votos + bônus), não só uma das parcelas.
      var points = answer.votes.length * config.pontosPorVoto;
      if (answer.wonBonus) points += config.bonusMaisVotada;
      points *= multiplier;
      if (answer.isRobot) {
        // Teto do robô: ele pode ter várias respostas na rodada (uma
        // por jogador ausente), mas só a mais votada soma no placar
        // dele — e só metade dos pontos, para nunca dominar a turma.
        if (!robotAlreadyScored &&
            bestRobotVotes > 0 &&
            answer.votes.length == bestRobotVotes) {
          answer.pointsEarned = points ~/ 2;
          answer.scoredForRobot = true;
          robotScore += answer.pointsEarned;
          _robotRoundPoints = answer.pointsEarned;
          robotAlreadyScored = true;
        } else {
          answer.pointsEarned = 0;
          answer.scoredForRobot = false;
        }
      } else {
        answer.pointsEarned = points;
        playerById(answer.authorId)?.score += points;
        _roundPoints[answer.authorId] = points;
      }
    }
    phase = FrasePhase.resultados;
    _deadline = now.add(Duration(seconds: resultsDurationSeconds));
  }

  void _advanceFromResults(DateTime now) {
    if (round >= config.rounds) {
      phase = FrasePhase.fim;
      _deadline = null;
    } else {
      round++;
      _beginWriting(now);
    }
  }

  /// O relógio da fase está pausado porque alguém está lendo uma
  /// cena explicativa.
  bool get clockPaused => _pausedAt != null;

  /// Segundos restantes da fase atual (0 se não há cronômetro).
  /// Com o relógio pausado, o valor fica congelado no instante em
  /// que a primeira cena abriu, por mais que o tempo real passe.
  int secondsLeft(DateTime now) {
    final deadline = _deadline;
    if (deadline == null || phase == FrasePhase.fim) return 0;
    final millis = deadline.difference(_pausedAt ?? now).inMilliseconds;
    if (millis <= 0) return 0;
    return (millis / 1000).ceil();
  }

  bool get _expired => _deadline != null && phase != FrasePhase.fim;

  bool _isExpiredAt(DateTime now) =>
      !clockPaused && _expired && !now.isBefore(_deadline!);

  /// Abre/fecha a cena explicativa de um jogador (abertura, quadro,
  /// votação, resultados, pódio). Enquanto qualquer jogador estiver
  /// com a cena aberta, o relógio da fase não corre; quando o último
  /// toca para avançar, o prazo é deslocado pelo tempo de leitura e
  /// a fase continua com o tempo que tinha. Avisar de novo a mesma
  /// cena aberta é inofensivo. Retorna erro legível ou `null` se ok.
  String? setSceneOpen(String playerId, bool open, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    if (open) {
      if (_sceneReaders.add(playerId) && _sceneReaders.length == 1) {
        _pausedAt = now;
      }
    } else if (_sceneReaders.remove(playerId) && _sceneReaders.isEmpty) {
      _resumeClock(now);
    }
    return null;
  }

  /// Retoma o relógio deslocando o prazo pelo tempo pausado.
  void _resumeClock(DateTime now) {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    final deadline = _deadline;
    if (pausedAt != null && deadline != null && now.isAfter(pausedAt)) {
      _deadline = deadline.add(now.difference(pausedAt));
    }
  }

  List<FrasePlayer> get _connectedPlayers =>
      players.where((p) => p.connected).toList();

  /// Todos os conectados já responderam (desconectado não trava; se
  /// ninguém está conectado, só o tempo ou o anfitrião avançam).
  bool get _allSubmitted {
    final connected = _connectedPlayers;
    return connected.isNotEmpty &&
        connected.every((p) => _submitted.containsKey(p.id));
  }

  bool get _allVoted {
    final connected = _connectedPlayers;
    if (connected.isEmpty) return false;
    final voted = <String>{for (final answer in _answers) ...answer.votes};
    // Quem não tem em quem votar (ex.: robô desligado e só a própria
    // resposta na rodada) não trava a fase esperando um voto
    // impossível.
    return connected.every(
      (p) =>
          voted.contains(p.id) ||
          !_answers.any((answer) => answer.authorId != p.id),
    );
  }

  /// Avança o relógio: encerra fases por tempo ou por todo mundo ter
  /// agido. Retorna `true` se algo mudou (fase nova).
  bool tick(DateTime now) {
    if (!_started || phase == FrasePhase.fim) return false;
    // Alguém lendo a cena explicativa: a fase fica congelada, sem
    // encerrar por tempo nem por todo mundo ter agido.
    if (clockPaused) return false;
    final expired = _isExpiredAt(now);
    switch (phase) {
      case FrasePhase.escrita:
        if (_allSubmitted || expired) {
          _beginVoting(now);
          return true;
        }
      case FrasePhase.votacao:
        if (_allVoted || expired) {
          _beginResults(now);
          return true;
        }
      case FrasePhase.resultados:
        if (expired) {
          _advanceFromResults(now);
          return true;
        }
      case FrasePhase.fim:
        break;
    }
    return false;
  }

  /// Marca presença de um jogador. Desconectar pode fechar a fase na
  /// hora (se os demais já agiram); reconectar só devolve o jogador
  /// ao jogo, sem punição. Retorna `false` para jogador desconhecido.
  bool setConnected(String playerId, bool connected, DateTime now) {
    final player = playerById(playerId);
    if (player == null) return false;
    player.connected = connected;
    if (!connected) {
      // Quem caiu com a cena aberta não segura o relógio da turma.
      if (_sceneReaders.remove(playerId) && _sceneReaders.isEmpty) {
        _resumeClock(now);
      }
      tick(now);
    }
    return true;
  }

  /// Envia (ou troca) a resposta do jogador na fase de escrita.
  /// Retorna erro legível ou `null` se ok. Resposta igual à de outro
  /// jogador (ignorando caixa, acentos e pontuação) é recusada: duas
  /// continuações idênticas dividiriam os votos sem graça nenhuma.
  String? submitAnswer(String playerId, String text, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.escrita || _isExpiredAt(now)) {
      tick(now);
      return 'A fase de escrita já acabou.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    // Normaliza para o cartaz ficar limpo: espaços/quebras repetidos
    // viram um espaço só e reticências digitadas no começo somem (a
    // frase já termina com elas).
    final trimmed = text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceFirst(RegExp(r'^[.…]+\s*'), '')
        .trim();
    if (trimmed.isEmpty) return 'Escreva uma resposta antes de enviar.';
    if (currentFormat.umaPalavra && trimmed.contains(' ')) {
      return 'Neste quadro vale UMA palavra só!';
    }
    if (trimmed.length > answerLimit) {
      return 'Resposta muito longa (máximo de $answerLimit caracteres '
          'neste quadro).';
    }
    final normalized = _normalizeForCompare(trimmed);
    final duplicate = _submitted.entries.any(
      (entry) =>
          entry.key != playerId &&
          _normalizeForCompare(entry.value) == normalized,
    );
    if (duplicate) {
      return 'Alguém já escreveu isso! Tente outra resposta.';
    }
    _submitted[playerId] = trimmed;
    tick(now);
    return null;
  }

  /// Vota numa resposta (pode trocar o voto até a fase acabar).
  /// Retorna erro legível ou `null` se ok.
  String? vote(String playerId, String answerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.votacao || _isExpiredAt(now)) {
      tick(now);
      return 'A votação não está aberta.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    FraseAnswer? target;
    for (final answer in _answers) {
      if (answer.id == answerId) target = answer;
    }
    if (target == null) return 'Resposta não encontrada.';
    if (target.authorId == playerId) {
      return 'Não vale votar na própria resposta!';
    }
    for (final answer in _answers) {
      answer.votes.remove(playerId);
    }
    target.votes.add(playerId);
    tick(now);
    return null;
  }

  /// Retira o voto (arrependeu-se antes de a fase fechar).
  String? removeVote(String playerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.votacao || _isExpiredAt(now)) {
      tick(now);
      return 'A votação não está aberta.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    for (final answer in _answers) {
      answer.votes.remove(playerId);
    }
    return null;
  }

  /// O anfitrião força o avanço de fase (útil se alguém desconectou).
  /// Avança uma fase só, mesmo se o tempo já tiver zerado.
  String? forceAdvance(String playerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (playerId != hostId) return 'Só o anfitrião pode avançar a fase.';
    // Saída de emergência do anfitrião: mesmo com alguém parado numa
    // cena, a fase avança e a nova começa com o relógio correndo
    // (a cena seguinte, ao abrir, pausa de novo pelo aviso da tela).
    _sceneReaders.clear();
    _pausedAt = null;
    switch (phase) {
      case FrasePhase.escrita:
        _beginVoting(now);
      case FrasePhase.votacao:
        _beginResults(now);
      case FrasePhase.resultados:
        _advanceFromResults(now);
      case FrasePhase.fim:
        return 'A partida já terminou.';
    }
    return null;
  }

  /// Ids dos vencedores (pode empatar; o Robô pode vencer, para
  /// vergonha geral). Se ninguém pontuou, a lista volta vazia.
  List<String> get winnerIds {
    var best = robotScore;
    for (final player in players) {
      if (player.score > best) best = player.score;
    }
    if (best <= 0) return const [];
    return [
      for (final player in players)
        if (player.score == best) player.id,
      if (robotScore == best && robotScore > 0) robotId,
    ];
  }

  /// Nomes dos vencedores, na ordem da sala (robô por último).
  List<String> get winnerNames => [for (final id in winnerIds) authorName(id)];

  List<Map<String, Object?>> _scoreboard(String playerId) {
    final entries = <Map<String, Object?>>[
      for (final player in players)
        {
          'id': player.id,
          'nome': player.name,
          'pontos': player.score,
          'pontosRodada': _roundPoints[player.id] ?? 0,
          'vitorias': player.seriesWins,
          'pontosSerie': player.seriesScore,
          'souEu': player.id == playerId,
          'robo': false,
        },
      if (robotScore > 0 || robotSeriesScore > 0)
        {
          'id': robotId,
          'nome': robotName,
          'pontos': robotScore,
          'pontosRodada': _robotRoundPoints,
          'vitorias': robotSeriesWins,
          'pontosSerie': robotSeriesScore,
          'souEu': false,
          'robo': true,
        },
    ];
    // Empates em ordem alfabética: placar igual em todos os celulares,
    // sem depender da ordem de entrada na sala.
    entries.sort((a, b) {
      final byPoints = (b['pontos'] as int).compareTo(a['pontos'] as int);
      if (byPoints != 0) return byPoints;
      return (a['nome'] as String).compareTo(b['nome'] as String);
    });
    // Posição de verdade: empatados dividem o degrau (1, 1, 3).
    for (final entry in entries) {
      entry['posicao'] =
          1 +
          entries
              .where((e) => (e['pontos'] as int) > (entry['pontos'] as int))
              .length;
    }
    return entries;
  }

  /// Placar da série: vitórias primeiro, pontos somados depois.
  List<Map<String, Object?>> _seriesBoard(String playerId) {
    final entries = <Map<String, Object?>>[
      for (final player in players)
        {
          'id': player.id,
          'nome': player.name,
          'vitorias': player.seriesWins,
          'pontosSerie': player.seriesScore,
          'souEu': player.id == playerId,
          'robo': false,
        },
      if (robotSeriesScore > 0 || robotSeriesWins > 0)
        {
          'id': robotId,
          'nome': robotName,
          'vitorias': robotSeriesWins,
          'pontosSerie': robotSeriesScore,
          'souEu': false,
          'robo': true,
        },
    ];
    entries.sort((a, b) {
      final byWins = (b['vitorias'] as int).compareTo(a['vitorias'] as int);
      if (byWins != 0) return byWins;
      final byPoints = (b['pontosSerie'] as int).compareTo(
        a['pontosSerie'] as int,
      );
      if (byPoints != 0) return byPoints;
      return (a['nome'] as String).compareTo(b['nome'] as String);
    });
    for (final entry in entries) {
      entry['posicao'] =
          1 +
          entries.where((e) {
            final wins = (e['vitorias'] as int).compareTo(
              entry['vitorias'] as int,
            );
            if (wins != 0) return wins > 0;
            return (e['pontosSerie'] as int) > (entry['pontosSerie'] as int);
          }).length;
    }
    return entries;
  }

  /// Desafio da rodada para a tela: quadro, regra, prompt, clima,
  /// tempos e limite — tudo que o jogador precisa saber, num lugar só.
  Map<String, Object?> get desafioJson => {
    'formato': currentFormat.id,
    'nome': currentFormat.nome,
    'regra': currentFormat.regra,
    'prompt': _currentPrompt?.texto,
    'categoria': _currentPrompt?.categoria,
    'polemica': _currentPrompt?.polemica ?? false,
    'modo': config.modo,
    'clima': config.clima,
    'rodada': round,
    'totalRodadas': config.rounds,
    'ultimaRodada': isLastRound,
    'rodadaFinal': isFinalRound,
    'rodadaFinalDobro': config.rodadaFinalDobro,
    'multiplicadorPontos': pointsMultiplier,
    'roboAtivo': config.roboAtivo,
    'pontosPorVoto': config.pontosPorVoto,
    'bonusMaisVotada': config.bonusMaisVotada,
    'tempoEscrita': writeDurationSeconds,
    'tempoVotacao': voteDurationSeconds,
    'limiteCaracteres': answerLimit,
    'umaPalavra': currentFormat.umaPalavra,
  };

  /// Regras resumidas para a tela/guia não divergirem do motor:
  /// modo e catálogo de modos, robô, dobro da final, pontuação
  /// configurada, tempos base, clima, categorias e quadros.
  Map<String, Object?> get rulesJson => {
    'minJogadores': minPlayers,
    'maxJogadores': maxPlayers,
    'modo': config.modo,
    'modoNome': config.infoModo.nome,
    'modoDescricao': config.infoModo.descricao,
    'modosDisponiveis': [for (final modo in FraseConfig.modos) modo.toJson()],
    'rodadas': config.rounds,
    'tempoEscritaBase': config.writeSeconds,
    'tempoVotacaoBase': config.voteSeconds,
    'tempoResultadosBase': config.resultsSeconds,
    'pontosPorVoto': config.pontosPorVoto,
    'bonusMaisVotada': config.bonusMaisVotada,
    'rodadaFinalDobro': config.rodadaFinalDobro,
    'multiplicadorRodadaFinal': config.rounds > 1 && config.rodadaFinalDobro
        ? 2
        : 1,
    'roboAtivo': config.roboAtivo,
    // Regra do robô quando ele está ligado; com o robô desligado,
    // quem não responde simplesmente fica sem resposta.
    'roboPontuaMetade': true,
    'maxCaracteresResposta': maxAnswerLength,
    'clima': config.clima,
    'climas': FraseConfig.climas,
    'categorias': categoriasAtivas,
    'configuracao': config.toJson(),
    'quadros': [
      for (final formato in formatosDisponiveis)
        {
          'formato': formato.id,
          'nome': formato.nome,
          'regra': formato.regra,
          'limiteCaracteres': formato.limiteCaracteres,
          'tempoEscrita': (config.writeSeconds * formato.fatorEscrita).round(),
          'tempoVotacao': (config.voteSeconds * formato.fatorVotacao).round(),
          'umaPalavra': formato.umaPalavra,
        },
    ],
  };

  /// Visão serializável do jogo para um jogador, sem vazar segredos:
  /// na escrita ninguém vê a resposta dos outros; na votação as respostas
  /// são anônimas; autores só aparecem nos resultados.
  Map<String, Object?> viewFor(String playerId, DateTime now) {
    final votedIds = <String>{for (final answer in _answers) ...answer.votes};
    String? myVote;
    for (final answer in _answers) {
      if (answer.votes.contains(playerId)) myVote = answer.id;
    }
    final maxVotes = _answers.fold<int>(
      0,
      (best, a) => a.votes.length > best ? a.votes.length : best,
    );
    final hasStandout =
        maxVotes > 0 && _answers.any((a) => a.votes.length < maxVotes);
    final connected = _connectedPlayers;
    // Ordem das respostas girada por jogador: cada celular vê uma
    // sequência diferente, sem vantagem para quem caiu no topo.
    final viewerIndex = players.indexWhere((p) => p.id == playerId);
    final rotation = _answers.isEmpty || viewerIndex < 0
        ? 0
        : (viewerIndex + round) % _answers.length;
    final rotatedAnswers = [
      ..._answers.skip(rotation),
      ..._answers.take(rotation),
    ];
    return {
      'gameId': 'complete-a-frase',
      'fase': phase.name,
      'partida': matchNumber,
      'rodada': round,
      'totalRodadas': config.rounds,
      'ultimaRodada': isLastRound,
      'rodadaFinal': isFinalRound,
      'rodadaFinalDobro': config.rodadaFinalDobro,
      'multiplicadorPontos': pointsMultiplier,
      'modo': config.modo,
      'modoNome': config.infoModo.nome,
      'modoDescricao': config.infoModo.descricao,
      'modosDisponiveis': [for (final modo in FraseConfig.modos) modo.toJson()],
      'roboAtivo': config.roboAtivo,
      'pontosPorVoto': config.pontosPorVoto,
      'bonusMaisVotada': config.bonusMaisVotada,
      'configuracao': config.toJson(),
      'minJogadores': minPlayers,
      'maxJogadores': maxPlayers,
      'frase': _currentPrompt?.texto,
      'categoria': _currentPrompt?.categoria,
      'categoriasAtivas': categoriasAtivas,
      'clima': config.clima,
      'formato': currentFormat.id,
      'nomeDesafio': currentFormat.nome,
      'regraDesafio': currentFormat.regra,
      'limiteCaracteres': answerLimit,
      'umaPalavra': currentFormat.umaPalavra,
      'desafio': desafioJson,
      'segundosRestantes': secondsLeft(now),
      // Relógio congelado enquanto alguém lê a cena explicativa.
      'relogioPausado': clockPaused,
      'lendoCena': _sceneReaders.length,
      'tempoDaFase': switch (phase) {
        FrasePhase.escrita => writeDurationSeconds,
        FrasePhase.votacao => voteDurationSeconds,
        FrasePhase.resultados => resultsDurationSeconds,
        FrasePhase.fim => 0,
      },
      'souAnfitriao': playerId == hostId,
      'jogadores': [
        for (final player in players)
          {
            'id': player.id,
            'nome': player.name,
            'pontos': player.score,
            'pontosRodada': _roundPoints[player.id] ?? 0,
            'vitorias': player.seriesWins,
            'pontosSerie': player.seriesScore,
            'souEu': player.id == playerId,
            'anfitriao': player.id == hostId,
            'conectado': player.connected,
            'jaRespondeu': _submitted.containsKey(player.id),
            'jaVotou': votedIds.contains(player.id),
          },
      ],
      'minhaResposta': _submitted[playerId],
      'quantosResponderam': _submitted.length,
      'quantosVotaram': votedIds.length,
      'faltamResponder': connected
          .where((p) => !_submitted.containsKey(p.id))
          .length,
      // Só conta quem ainda pode votar (robô desligado e só a própria
      // resposta na rodada: não há voto possível para cobrar).
      'faltamVotar': connected
          .where(
            (p) =>
                !votedIds.contains(p.id) &&
                _answers.any((answer) => answer.authorId != p.id),
          )
          .length,
      'totalJogadores': players.length,
      if (phase == FrasePhase.votacao)
        'respostas': [
          for (final answer in rotatedAnswers)
            {
              'id': answer.id,
              'texto': answer.text,
              'minha': answer.authorId == playerId,
            },
        ],
      'meuVoto': myVote,
      if (phase == FrasePhase.resultados || phase == FrasePhase.fim)
        'resultados': [
          for (final answer in _answers)
            {
              'id': answer.id,
              'texto': answer.text,
              'autor': authorName(answer.authorId),
              'autorId': answer.authorId,
              'robo': answer.isRobot,
              'roboPontuou': answer.scoredForRobot,
              'minha': answer.authorId == playerId,
              'votos': answer.votes.length,
              'pontos': answer.pointsEarned,
              'ganhouBonus': answer.wonBonus,
              'vencedora': hasStandout && answer.votes.length == maxVotes,
              'posicao':
                  1 +
                  _answers
                      .where((a) => a.votes.length > answer.votes.length)
                      .length,
              'voteiNela': answer.votes.contains(playerId),
            },
        ],
      'placar': _scoreboard(playerId),
      'serie': _seriesBoard(playerId),
      'regras': rulesJson,
      if (phase == FrasePhase.fim) 'vencedores': winnerNames,
      if (phase == FrasePhase.fim) 'vencedoresIds': winnerIds,
    };
  }

  /// Estado completo serializável (para salvar/retomar a partida).
  Map<String, Object?> toJson(DateTime now) => {
    'config': config.toJson(),
    'hostId': hostId,
    'started': _started,
    'phase': phase.name,
    'round': round,
    'matchNumber': matchNumber,
    'robotScore': robotScore,
    'robotSeriesWins': robotSeriesWins,
    'robotSeriesScore': robotSeriesScore,
    'seriesRecorded': _seriesRecorded,
    'secondsLeft': secondsLeft(now),
    'sceneReaders': _sceneReaders.toList(),
    'players': [
      for (final p in players)
        {
          'id': p.id,
          'name': p.name,
          'score': p.score,
          'connected': p.connected,
          'seriesWins': p.seriesWins,
          'seriesScore': p.seriesScore,
        },
    ],
    'formatDeck': _formatDeck,
    'lastFormatId': _lastFormatId,
    'lastPromptIndex': _lastPromptIndex,
    'usedPromptIndexes': _usedPromptIndexes.toList(),
    'robotDecks': _robotDecks,
    'robotDeckIndexes': _robotDeckIndexes,
    'currentPrompt': _currentPrompt == null
        ? null
        : {
            'texto': _currentPrompt!.texto,
            'categoria': _currentPrompt!.categoria,
            'formato': _currentPrompt!.formato,
            'polemica': _currentPrompt!.polemica,
          },
    'submitted': _submitted,
    'roundPoints': _roundPoints,
    'robotRoundPoints': _robotRoundPoints,
    'answers': [
      for (final a in _answers)
        {
          'id': a.id,
          'authorId': a.authorId,
          'text': a.text,
          'votes': a.votes.toList(),
          'pointsEarned': a.pointsEarned,
          'wonBonus': a.wonBonus,
          'scoredForRobot': a.scoredForRobot,
        },
    ],
  };

  /// Restaura um estado salvo; JSON de versões antigas (sem série,
  /// presença ou partida) continua legível com valores padrão.
  factory CompleteFraseGame.fromJson(
    Map<String, Object?> json, {
    required DateTime now,
    Random? random,
  }) {
    final playersJson = (json['players'] as List? ?? const []).cast<Map>();
    final game = CompleteFraseGame(
      players: [
        for (final p in playersJson)
          (id: p['id'] as String, name: p['name'] as String),
      ],
      hostId: json['hostId'] as String,
      config: FraseConfig.fromJson(
        ((json['config'] as Map?) ?? const {}).cast<String, Object?>(),
      ),
      random: random,
    );
    game._started = json['started'] as bool? ?? true;
    game.phase =
        FrasePhase.values.asNameMap()[json['phase']] ?? FrasePhase.escrita;
    game.round = (_asInt(json['round']) ?? 1).clamp(1, game.config.rounds);
    game.matchNumber = _asInt(json['matchNumber']) ?? 1;
    game.robotScore = _asInt(json['robotScore']) ?? 0;
    game.robotSeriesWins = _asInt(json['robotSeriesWins']) ?? 0;
    game.robotSeriesScore = _asInt(json['robotSeriesScore']) ?? 0;
    game._seriesRecorded = json['seriesRecorded'] as bool? ?? false;
    for (var i = 0; i < playersJson.length; i++) {
      game.players[i].score = _asInt(playersJson[i]['score']) ?? 0;
      game.players[i].connected = playersJson[i]['connected'] as bool? ?? true;
      game.players[i].seriesWins = _asInt(playersJson[i]['seriesWins']) ?? 0;
      game.players[i].seriesScore = _asInt(playersJson[i]['seriesScore']) ?? 0;
    }
    game._formatDeck = [
      for (final id in (json['formatDeck'] as List? ?? const []))
        if (id is String) id,
    ];
    game._lastFormatId = json['lastFormatId'] as String?;
    game._lastPromptIndex = _asInt(json['lastPromptIndex']) ?? -1;
    game._usedPromptIndexes.addAll([
      for (final i in (json['usedPromptIndexes'] as List? ?? const []))
        if (_asInt(i) != null) _asInt(i)!,
    ]);
    for (final entry in ((json['robotDecks'] as Map?) ?? const {}).entries) {
      game._robotDecks[entry.key as String] = [
        for (final i in (entry.value as List? ?? const []))
          if (_asInt(i) != null) _asInt(i)!,
      ];
    }
    for (final entry
        in ((json['robotDeckIndexes'] as Map?) ?? const {}).entries) {
      game._robotDeckIndexes[entry.key as String] = _asInt(entry.value) ?? 0;
    }
    final prompt = json['currentPrompt'] as Map?;
    if (prompt != null) {
      game._currentPrompt = FrasePrompt(
        prompt['texto'] as String,
        prompt['categoria'] as String,
        formato: prompt['formato'] as String? ?? 'completar',
        polemica: prompt['polemica'] as bool? ?? false,
      );
      game._lastFormatId ??= game._currentPrompt!.formato;
    }
    game._submitted.addAll(
      ((json['submitted'] as Map?) ?? const {}).cast<String, String>(),
    );
    game._roundPoints.addAll({
      for (final entry in ((json['roundPoints'] as Map?) ?? const {}).entries)
        entry.key as String: _asInt(entry.value) ?? 0,
    });
    game._robotRoundPoints = _asInt(json['robotRoundPoints']) ?? 0;
    game._answers = [
      for (final a in (json['answers'] as List? ?? const []).cast<Map>())
        FraseAnswer(
            id: a['id'] as String,
            authorId: a['authorId'] as String,
            text: a['text'] as String,
          )
          ..votes.addAll((a['votes'] as List? ?? const []).cast<String>())
          ..pointsEarned = _asInt(a['pointsEarned']) ?? 0
          ..wonBonus = a['wonBonus'] as bool? ?? false
          ..scoredForRobot = a['scoredForRobot'] as bool? ?? false,
    ];
    final left = _asInt(json['secondsLeft']) ?? 0;
    game._deadline = game.phase == FrasePhase.fim
        ? null
        : now.add(Duration(seconds: left));
    // Salvo no meio da leitura da cena: restaura já pausado, com o
    // tempo congelado até o último leitor avançar.
    game._sceneReaders.addAll([
      for (final id in (json['sceneReaders'] as List? ?? const []))
        if (id is String && game.playerById(id) != null) id,
    ]);
    if (game._sceneReaders.isNotEmpty) game._pausedAt = now;
    return game;
  }
}

/// Forma comparável de uma continuação: minúsculas, sem acentos e só
/// letras/números, para "Culpa do Wi-Fi!" e "culpa do wifi" colidirem.
String _normalizeForCompare(String text) {
  const accents = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    final plain = accents[char] ?? char;
    if (RegExp(r'[a-z0-9]').hasMatch(plain)) buffer.write(plain);
  }
  return buffer.toString();
}
