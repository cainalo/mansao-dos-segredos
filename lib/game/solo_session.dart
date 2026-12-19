/// Sessão do **modo solo** do Complete a frase: um humano contra
/// jogadores simulados, sem rede nem Wi-Fi.
///
/// A sessão roda o mesmo motor da sala ([CompleteFraseGame], um
/// contra um) com o jogador humano como anfitrião e os bots como os
/// demais jogadores. Quem chama avança o relógio com [step]: os bots
/// respondem aos 2 desafios secretos de cada um, votam nos
/// confrontos alheios (nunca no próprio) e **confirmam para passar
/// da revelação e dos resultados** (que não têm relógio: esperam
/// todo mundo, humano incluso), nos seus tempos simulados, cada um
/// no ritmo da personalidade. Nomes dos bots e do humano
/// entram nos prompts com nome. A visão devolvida é a mesma da sala
/// (enriquecida com avatar/cor), então a tela do programa de TV é
/// exatamente a mesma. Ações do humano: `responder` (desafioId +
/// texto; enviou, travou), `votar` (answerId), `confirmar`
/// (passar da revelação/resultados), `cena_aberta`/`cena_fechada`,
/// `avancar` (emergência do anfitrião) e `jogar_de_novo` (as
/// antigas `resposta`/`voto` também funcionam).
///
/// Variedade: os bots são sorteados do elenco, os quadros e prompts
/// vêm do sorteio do motor sem repetição na partida (N prompts por
/// rodada), as respostas dos bots são procedurais com memória
/// anti-repetição, e os prompts recentes de partidas solo anteriores
/// podem ser excluídos via [recentPromptTexts] para a próxima partida
/// não parecer reprise.
///
/// **Frases criadas:** no solo a fase de criação também vem ligada
/// por padrão (o humano cria ou pula pelas ações `criar_frase` /
/// `pular_criacao`; alguns bots criam frases naturais para os
/// quadros da partida, os demais pulam, em tempos simulados). As
/// frases guardadas de partidas anteriores entram por
/// [SoloConfig.frasesGuardadas] (ou pelo parâmetro da sessão) e
/// voltam ao sorteio; as criadas na partida ficam em
/// [SoloSession.frasesCriadasNaPartida] para a tela guardar a do
/// humano no aparelho.
///
/// Enquanto a cena explicativa estiver aberta na tela do humano
/// (ações `cena_aberta`/`cena_fechada`), o relógio da fase fica
/// pausado no motor e os bots também esperam: eles só agem depois
/// do toque para avançar, com os horários deslocados pela leitura.
library;

import 'dart:math';

import '../data/complete_frase_phrases.dart';
import 'complete_frase_engine.dart';
import 'solo_bots.dart';

/// Configuração da partida solo.
class SoloConfig {
  const SoloConfig({
    this.fraseConfig = const FraseConfig(),
    this.botCount = 5,
    this.fastPace = true,
    this.frasesGuardadas = const [],
  });

  /// Modo, rodadas, categorias e regras, como na sala.
  final FraseConfig fraseConfig;

  /// Quantos bots entram na mesa (2 a 11; padrão 5).
  final int botCount;

  /// Ritmo rápido para testar: tempos de escrita/votação menores,
  /// sem mexer no modo escolhido.
  final bool fastPace;

  /// Frases guardadas de partidas anteriores (categoria "Criada
  /// pela turma"), somadas ao banco no sorteio.
  final List<FrasePrompt> frasesGuardadas;

  FraseConfig get effectiveFraseConfig {
    // No solo a criação vem ligada por padrão, a menos que a
    // configuração informe o contrário explicitamente.
    final criacao = fraseConfig.criacaoFrasesInformada
        ? fraseConfig.criacaoFrases
        : true;
    final base = fraseConfig.sanitized().copyWith(criacaoFrases: criacao);
    if (!fastPace) return base;
    return base.copyWith(
      writeSeconds: min(base.writeSeconds, 35),
      voteSeconds: min(base.voteSeconds, 20),
      resultsSeconds: min(base.resultsSeconds, 10),
      creationSeconds: min(base.creationSeconds, 45),
    );
  }
}

/// Partida solo em andamento.
class SoloSession {
  SoloSession({
    required this.humanName,
    required this.humanAvatarId,
    required this.humanCorId,
    this.humanEstilo = '',
    SoloConfig config = const SoloConfig(),
    Random? random,
    List<String> recentPromptTexts = const [],
    List<FrasePrompt> frasesGuardadas = const [],
  }) : config = config,
       _frasesGuardadas = frasesGuardadas.isNotEmpty
           ? frasesGuardadas
           : config.frasesGuardadas,
       _random = random ?? Random() {
    final rng = _random;
    _brain = SoloBotBrain(rng);
    bots = pickSoloBots(
      config.botCount.clamp(2, 11),
      rng,
      excludeAvatarId: humanAvatarId,
    );
    // Prompts recentes ficam fora do baralho enquanto sobrar banco
    // suficiente para a partida inteira: agora são N prompts por
    // rodada (um por jogador), então a folga precisa cobrir
    // rodadas × jogadores prompts inéditos. Se o histórico comer
    // demais o banco, os recentes mais antigos voltam primeiro.
    final recent = recentPromptTexts.toSet();
    var prompts = [
      for (final prompt in frasePrompts)
        if (!recent.contains(prompt.texto)) prompt,
    ];
    final needed = config.effectiveFraseConfig.rounds * (bots.length + 1) + 20;
    if (prompts.length < needed) {
      final byText = {for (final prompt in frasePrompts) prompt.texto: prompt};
      for (final texto in recentPromptTexts.reversed) {
        if (prompts.length >= needed) break;
        final prompt = byText[texto];
        if (prompt != null && !prompts.contains(prompt)) prompts.add(prompt);
      }
    }
    if (prompts.length < bots.length + 1) prompts = frasePrompts;
    _game = CompleteFraseGame(
      players: [
        (id: humanId, name: humanName),
        for (final bot in bots) (id: bot.id, name: bot.name),
      ],
      hostId: humanId,
      config: config.effectiveFraseConfig,
      random: rng,
      prompts: prompts,
      frasesGuardadas: _frasesGuardadas,
    );
  }

  static const String humanId = 'voce';

  final String humanName;
  final String humanAvatarId;
  final String humanCorId;

  /// Estilo personalizado do humano, codificado como na sala.
  final String humanEstilo;
  final SoloConfig config;
  final List<FrasePrompt> _frasesGuardadas;
  final Random _random;
  late final SoloBotBrain _brain;

  late final List<SoloBot> bots;
  late final CompleteFraseGame _game;

  /// Ações de bots agendadas. Na escrita, [desafioId] é o desafio a
  /// responder; na votação é nulo e a ação é votar; na criação,
  /// [criacaoTexto]/[criacaoQuadroId] trazem a frase do bot (nulos =
  /// ele pula); [confirmar] é o bot confirmando para passar da
  /// revelação/resultados, no ritmo dele.
  final List<
    ({
      DateTime at,
      String botId,
      String? desafioId,
      String? criacaoTexto,
      String? criacaoQuadroId,
      bool confirmar,
    })
  >
  _botQueue = [];
  int _scheduledRound = -1;
  FrasePhase? _scheduledPhase;
  int _scheduledConfronto = -1;
  ConfrontoEtapa? _scheduledEtapa;

  /// Instante em que a cena explicativa pausou a partida, para
  /// deslocar os horários dos bots na retomada.
  DateTime? _botsPausedAt;

  CompleteFraseGame get game => _game;
  bool get isFinished => _game.isFinished;

  /// Frases criadas nesta partida (humano e bots), para a tela
  /// guardar a do humano (`autorId == SoloSession.humanId`) no
  /// aparelho.
  List<FraseCriadaPartida> get frasesCriadasNaPartida => _game.frasesCriadas;

  /// Prompts que apareceram nesta partida (para o histórico local
  /// anti-reprise das próximas partidas solo).
  final Set<String> seenPromptTexts = {};

  void start(DateTime now) {
    _botsPausedAt = null;
    _game.start(now);
    _scheduleBots(now);
  }

  /// Jogar de novo: mesma mesa, série acumulada e prompts inéditos
  /// primeiro (o motor já garante), bots com memória de respostas.
  void playAgain(DateTime now) {
    _botsPausedAt = null;
    _game.restart(now);
    _scheduledRound = -1;
    _scheduledPhase = null;
    _scheduledConfronto = -1;
    _scheduledEtapa = null;
    _scheduleBots(now);
  }

  void _scheduleBots(DateTime now) {
    _botsPausedAt = null;
    _botQueue.clear();
    _scheduledRound = _game.round;
    _scheduledPhase = _game.phase;
    _scheduledConfronto = _game.confrontoIndice;
    _scheduledEtapa = _game.confrontoEtapa;
    if (_game.phase == FrasePhase.escrita) {
      // Histórico anti-reprise: todos os prompts da rodada contam.
      seenPromptTexts.addAll(_game.roundPromptTexts);
    }
    // Tempo só na hora de responder: criação/escrita têm prazo e
    // os bots se espalham dentro dele. Votação não tem relógio
    // (ritmo de voto é só simulação) e revelação/resultados
    // esperam a confirmação de todos — bots confirmam com atrasos
    // variados, sem travar a mesa esperando o humano.
    if (_game.aguardandoConfirmacao) {
      for (final bot in bots) {
        if (_game.confirmou(bot.id)) continue;
        final delay = ((1.2 + _random.nextDouble() * 4.5) * bot.speedFactor)
            .clamp(0.8, 8.0);
        _botQueue.add((
          at: now.add(Duration(milliseconds: (delay * 1000).round())),
          botId: bot.id,
          desafioId: null,
          criacaoTexto: null,
          criacaoQuadroId: null,
          confirmar: true,
        ));
      }
      _botQueue.sort((a, b) => a.at.compareTo(b.at));
      return;
    }
    final phaseSeconds = switch (_game.phase) {
      FrasePhase.criacao => _game.creationDurationSeconds,
      FrasePhase.escrita => _game.writeDurationSeconds,
      // Ritmo simulado do voto (não é prazo): referência da
      // configuração, presa a uma faixa jogável.
      FrasePhase.votacao => _game.voteDurationSeconds.clamp(12, 24),
      _ => 0,
    };
    if (phaseSeconds <= 0) return;
    // Apresentação do confronto é ritmo da cena: bots só votam
    // quando a votação abrir (a virada de etapa reagenda).
    if (_game.phase == FrasePhase.votacao &&
        _game.confrontoEtapa != ConfrontoEtapa.votacao) {
      return;
    }
    for (final bot in bots) {
      final view = _game.viewFor(bot.id, now);
      switch (_game.phase) {
        case FrasePhase.criacao:
          // Alguns bots criam (sorteio, nem sempre), os demais
          // pulam — em tempos simulados curtos, para a criação não
          // travar a mesa esperando o relógio cheio.
          final quadros = [
            for (final quadro in _game.quadrosPlanejados) quadro.id,
          ];
          final cria = _random.nextDouble() < 0.45;
          final frase = cria ? _brain.createPrompt(bot, quadros) : null;
          var delay = (2 + _random.nextDouble() * 10) * bot.speedFactor;
          if (delay > phaseSeconds * 0.8) delay = phaseSeconds * 0.8;
          _botQueue.add((
            at: now.add(Duration(milliseconds: (delay * 1000).round())),
            botId: bot.id,
            desafioId: null,
            criacaoTexto: frase?.texto,
            criacaoQuadroId: frase?.quadroId,
            confirmar: false,
          ));
        case FrasePhase.escrita:
          // Os 2 desafios secretos do bot, em tempos próprios: o
          // segundo vem um pouco depois do primeiro.
          final desafios = (view['meusDesafios'] as List? ?? const [])
              .whereType<Map>()
              .where((d) => d['respondido'] != true)
              .toList();
          var delay = _brain.actionDelaySeconds(bot, phaseSeconds);
          for (final desafio in desafios) {
            _botQueue.add((
              at: now.add(Duration(milliseconds: (delay * 1000).round())),
              botId: bot.id,
              desafioId: desafio['id'] as String?,
              criacaoTexto: null,
              criacaoQuadroId: null,
              confirmar: false,
            ));
            delay += phaseSeconds * 0.16 * bot.speedFactor;
            if (delay > phaseSeconds * 0.9) delay = phaseSeconds * 0.9;
          }
        case FrasePhase.votacao:
          // Só vota quem não é autor neste confronto.
          final confronto = view['confrontoAtual'];
          if (confronto is Map && confronto['possoVotar'] == true) {
            final delay = _brain.actionDelaySeconds(bot, phaseSeconds);
            _botQueue.add((
              at: now.add(Duration(milliseconds: (delay * 1000).round())),
              botId: bot.id,
              desafioId: null,
              criacaoTexto: null,
              criacaoQuadroId: null,
              confirmar: false,
            ));
          }
        case FrasePhase.resultados:
        case FrasePhase.fim:
          // Resultados: confirmações já agendadas acima.
          break;
      }
    }
    _botQueue.sort((a, b) => a.at.compareTo(b.at));
  }

  bool get _needsReschedule =>
      _game.phase != _scheduledPhase ||
      _game.round != _scheduledRound ||
      _game.confrontoIndice != _scheduledConfronto ||
      _game.confrontoEtapa != _scheduledEtapa;

  /// Avança a partida até [now]: relógio do motor, ações vencidas
  /// dos bots e reagendamento quando a fase, a rodada ou o confronto
  /// vira. Devolve `true` se algo mudou (para a tela redesenhar).
  bool step(DateTime now) {
    // Cena explicativa aberta: relógio e bots congelados até o
    // humano tocar para avançar.
    if (_game.clockPaused) return false;
    var changed = _game.tick(now);
    if (_needsReschedule) {
      _scheduleBots(now);
      changed = true;
    }
    var guard = 0;
    while (guard++ < 200) {
      final dueIndex = _botQueue.indexWhere((e) => !e.at.isAfter(now));
      if (dueIndex < 0) break;
      final due = _botQueue.removeAt(dueIndex);
      if (_botAct(due, now)) changed = true;
      if (_needsReschedule) {
        _scheduleBots(now);
        changed = true;
      }
    }
    return changed;
  }

  bool _botAct(
    ({
      DateTime at,
      String botId,
      String? desafioId,
      String? criacaoTexto,
      String? criacaoQuadroId,
      bool confirmar,
    })
    due,
    DateTime now,
  ) {
    final botId = due.botId;
    if (due.confirmar) {
      // Revelação/resultados: bot confirma no ritmo dele. Se a
      // etapa já passou (emergência do humano), o motor recusa e
      // nada acontece.
      return _game.confirmAdvance(botId, now) == null;
    }
    final desafioId = due.desafioId;
    final bot = bots.firstWhere((b) => b.id == botId);
    switch (_game.phase) {
      case FrasePhase.criacao:
        final texto = due.criacaoTexto;
        final quadroId = due.criacaoQuadroId;
        if (texto == null || quadroId == null) {
          return _game.skipCreation(botId, now) == null;
        }
        final erro = _game.submitCreatedPrompt(botId, texto, quadroId, now);
        if (erro != null) {
          // Frase recusada (não deveria acontecer): o bot pula.
          return _game.skipCreation(botId, now) == null;
        }
        _game.registrarFrasesGuardadas([
          FrasePrompt(
            texto,
            CompleteFraseGame.categoriaCriada,
            formato: quadroId,
          ),
        ]);
        return true;
      case FrasePhase.escrita:
        if (desafioId == null) return false;
        final view = _game.viewFor(botId, now);
        Map? desafio;
        for (final entry in (view['meusDesafios'] as List? ?? const [])) {
          if (entry is Map && entry['id'] == desafioId) desafio = entry;
        }
        if (desafio == null || desafio['respondido'] == true) return false;
        // Resposta escrita para esta frase; procedural só sem banco.
        final text =
            _brain.answerSpecific(
              bot,
              textoOriginal: desafio['textoOriginal'] as String? ?? '',
              itens: desafio['itens'] as int? ?? _game.answerItems,
              nomeCitado: desafio['nomeCitado'] as String?,
            ) ??
            _brain.answer(
              bot,
              formato: desafio['formato'] as String? ?? _game.currentFormat.id,
              categoria: desafio['categoria'] as String? ?? '',
              limite: desafio['limiteCaracteres'] as int? ?? _game.answerLimit,
              umaPalavra: desafio['umaPalavra'] as bool? ?? false,
              itens: desafio['itens'] as int? ?? _game.answerItems,
              nomeCitado: desafio['nomeCitado'] as String?,
            );
        return _game.submitAnswer(botId, desafioId, text, now) == null;
      case FrasePhase.votacao:
        final view = _game.viewFor(botId, now);
        final confronto = view['confrontoAtual'];
        if (confronto is! Map || confronto['possoVotar'] != true) {
          return false;
        }
        final options = [
          for (final entry in (confronto['respostas'] as List? ?? const []))
            if (entry is Map && entry['minha'] != true)
              (
                id: entry['id'] as String,
                text: entry['texto'] as String? ?? '',
              ),
        ];
        if (options.isEmpty) return false;
        return _game.vote(botId, _brain.chooseVote(bot, options), now) == null;
      case FrasePhase.resultados:
      case FrasePhase.fim:
        return false;
    }
  }

  /// Ação do jogador humano, no mesmo formato da sala.
  String? humanAction(Map<String, Object?> action, DateTime now) {
    final texto = action['texto'] is String ? action['texto'] as String : '';
    final quadroId = action['quadroId'];
    final desafioId = action['desafioId'];
    final answerId = action['answerId'] ?? action['respostaId'];
    final error = switch (action['kind']) {
      'criar_frase' => _criarFraseHumano(
        texto,
        quadroId is String ? quadroId : '',
        now,
      ),
      'pular_criacao' => _game.skipCreation(humanId, now),
      'responder' => _game.submitAnswer(
        humanId,
        desafioId is String ? desafioId : '',
        texto,
        now,
      ),
      // Ação antiga sem desafioId: primeiro desafio pendente do humano.
      'resposta' => _game.submitAnswer(
        humanId,
        desafioId is String ? desafioId : _primeiroDesafioPendente(now),
        texto,
        now,
      ),
      'votar' ||
      'voto' => _game.vote(humanId, answerId is String ? answerId : '', now),
      'desvotar' => _game.removeVote(humanId, now),
      'resposta_pronta' => _game.useReadyAnswer(
        humanId,
        desafioId is String ? desafioId : '',
        now,
      ),
      'confirmar' || 'confirmar_avanco' => _game.confirmAdvance(humanId, now),
      'avancar_cena' => _game.forceAdvance(humanId, now),
      'cena_aberta' => _sceneAction(true, now),
      'cena_fechada' => _sceneAction(false, now),
      'avancar' => _game.forceAdvance(humanId, now),
      'jogar_de_novo' => _playAgainAction(now),
      _ => 'Ação desconhecida.',
    };
    if (error == null && _needsReschedule) {
      _scheduleBots(now);
    }
    return error;
  }

  /// O humano cria a frase dele: valida no motor e já deixa a frase
  /// no banco do jogar de novo (sem repetir na partida atual). A
  /// tela guarda no aparelho a partir de [frasesCriadasNaPartida].
  String? _criarFraseHumano(String texto, String quadroId, DateTime now) {
    final error = _game.submitCreatedPrompt(humanId, texto, quadroId, now);
    if (error != null) return error;
    for (final criada in _game.frasesCriadas) {
      if (criada.autorId == humanId) {
        _game.registrarFrasesGuardadas([
          FrasePrompt(
            criada.texto,
            CompleteFraseGame.categoriaCriada,
            formato: criada.quadroId,
          ),
        ]);
      }
    }
    return null;
  }

  String _primeiroDesafioPendente(DateTime now) {
    final desafios = _game.viewFor(humanId, now)['meusDesafios'];
    if (desafios is List) {
      for (final desafio in desafios) {
        if (desafio is Map && desafio['respondido'] != true) {
          return desafio['id'] as String? ?? '';
        }
      }
      for (final desafio in desafios) {
        if (desafio is Map) return desafio['id'] as String? ?? '';
      }
    }
    return '';
  }

  /// Cena explicativa aberta/fechada na tela do humano: pausa o
  /// relógio no motor e, na retomada, desloca os horários dos bots
  /// pelo tempo de leitura, para eles só agirem depois do toque.
  String? _sceneAction(bool open, DateTime now) {
    final wasPaused = _game.clockPaused;
    final error = _game.setSceneOpen(humanId, open, now);
    if (error != null) return error;
    if (!wasPaused && _game.clockPaused) {
      _botsPausedAt = now;
    } else if (wasPaused && !_game.clockPaused) {
      final pausedAt = _botsPausedAt;
      _botsPausedAt = null;
      if (pausedAt != null && now.isAfter(pausedAt)) {
        final shift = now.difference(pausedAt);
        for (var i = 0; i < _botQueue.length; i++) {
          final entry = _botQueue[i];
          _botQueue[i] = (
            at: entry.at.add(shift),
            botId: entry.botId,
            desafioId: entry.desafioId,
            criacaoTexto: entry.criacaoTexto,
            criacaoQuadroId: entry.criacaoQuadroId,
            confirmar: entry.confirmar,
          );
        }
      }
    }
    return null;
  }

  String? _playAgainAction(DateTime now) {
    if (!_game.isFinished) return 'A partida ainda não terminou.';
    playAgain(now);
    return null;
  }

  /// Visão do jogador humano, enriquecida com avatar/cor/estilo de todos
  /// (mesmo contrato da sala multiplayer).
  Map<String, Object?> view(DateTime now) {
    final view = Map<String, Object?>.of(_game.viewFor(humanId, now));
    final profiles = <String, Map<String, Object?>>{
      humanId: {
        'nome': humanName,
        'avatarId': humanAvatarId,
        'corId': humanCorId,
        'estilo': humanEstilo,
      },
      for (final bot in bots) bot.id: bot.toMap(),
    };
    view['perfis'] = profiles;
    view['solo'] = true;
    for (final key in const ['jogadores', 'placar', 'serie']) {
      final list = view[key];
      if (list is! List) continue;
      view[key] = [
        for (final entry in list)
          if (entry is Map)
            {
              for (final field in entry.entries)
                field.key.toString(): field.value,
              'avatarId':
                  profiles[entry['id']]?['avatarId'] ??
                  (entry['robo'] == true ? 'robo' : humanAvatarId),
              'corId':
                  profiles[entry['id']]?['corId'] ??
                  (entry['robo'] == true ? 'turquesa' : humanCorId),
              'estilo': profiles[entry['id']]?['estilo'] ?? '',
            }
          else
            entry,
      ];
    }
    // Autoria só depois dos votos: sem autorId na visão (apresentação
    // e votação anônimas), avatar/cor do autor vão nulos — nada de
    // cair no perfil do humano e vazar (ou sugerir) quem escreveu.
    Map<String, Object?> enrichAnswer(Map entry) => {
      for (final field in entry.entries) field.key.toString(): field.value,
      'autorAvatarId': entry['autorId'] == null
          ? null
          : profiles[entry['autorId']]?['avatarId'] ??
                (entry['robo'] == true ? 'robo' : null),
      'autorCorId': entry['autorId'] == null
          ? null
          : profiles[entry['autorId']]?['corId'] ??
                (entry['robo'] == true ? 'turquesa' : null),
      // Estilo único entregaria o autor: só depois da revelação.
      'autorEstilo': entry['autorId'] == null
          ? null
          : profiles[entry['autorId']]?['estilo'] ?? '',
    };
    Map<String, Object?> enrichConfronto(Map confronto) => {
      for (final field in confronto.entries)
        field.key.toString(): field.key == 'respostas' && field.value is List
            ? [
                for (final entry in field.value as List)
                  if (entry is Map) enrichAnswer(entry) else entry,
              ]
            : field.value,
    };
    final resultados = view['resultados'];
    if (resultados is List) {
      view['resultados'] = [
        for (final entry in resultados)
          if (entry is Map) enrichAnswer(entry) else entry,
      ];
    }
    final confrontos = view['confrontos'];
    if (confrontos is List) {
      view['confrontos'] = [
        for (final entry in confrontos)
          if (entry is Map) enrichConfronto(entry) else entry,
      ];
    }
    final ultimo = view['ultimoConfronto'];
    if (ultimo is Map) view['ultimoConfronto'] = enrichConfronto(ultimo);
    // Confronto em cena: na revelação ganha avatar/cor do autor;
    // antes dela, enrichAnswer mantém os dois nulos (anônimo).
    final atual = view['confrontoAtual'];
    if (atual is Map) view['confrontoAtual'] = enrichConfronto(atual);
    // Confirmação para passar: avatar/cor ao lado de quem já
    // confirmou e de quem falta, para a tela mostrar a mesa.
    final confirmacao = view['confirmacao'];
    if (confirmacao is Map) {
      Map<String, Object?> enrichPessoa(Object? entry) => entry is Map
          ? {
              for (final field in entry.entries)
                field.key.toString(): field.value,
              'avatarId': profiles[entry['id']]?['avatarId'] ?? humanAvatarId,
              'corId': profiles[entry['id']]?['corId'] ?? humanCorId,
              'estilo': profiles[entry['id']]?['estilo'] ?? '',
            }
          : <String, Object?>{};
      view['confirmacao'] = {
        for (final field in confirmacao.entries)
          field.key.toString(): switch (field.key) {
            'confirmados' || 'faltam' when field.value is List => [
              for (final entry in field.value as List) enrichPessoa(entry),
            ],
            _ => field.value,
          },
      };
    }
    return view;
  }
}
