/// Sessão do **modo solo** do Complete a frase: um humano contra
/// jogadores simulados, sem rede nem Wi-Fi.
///
/// A sessão roda o mesmo motor da sala ([CompleteFraseGame], um
/// contra um) com o jogador humano como anfitrião e os bots como os
/// demais jogadores. Quem chama avança o relógio com [step]: os bots
/// respondem aos 2 desafios secretos de cada um e votam nos
/// confrontos alheios (nunca no próprio), nos seus tempos simulados,
/// cada um no ritmo da personalidade. Nomes dos bots e do humano
/// entram nos prompts com nome. A visão devolvida é a mesma da sala
/// (enriquecida com avatar/cor), então a tela do programa de TV é
/// exatamente a mesma. Ações do humano: `responder` (desafioId +
/// texto), `votar` (answerId), `cena_aberta`/`cena_fechada`,
/// `avancar` e `jogar_de_novo` (as antigas `resposta`/`voto` também
/// funcionam).
///
/// Variedade: os bots são sorteados do elenco, os quadros e prompts
/// vêm do sorteio do motor sem repetição na partida (N prompts por
/// rodada), as respostas dos bots são procedurais com memória
/// anti-repetição, e os prompts recentes de partidas solo anteriores
/// podem ser excluídos via [recentPromptTexts] para a próxima partida
/// não parecer reprise.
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
  });

  /// Modo, rodadas, categorias e regras, como na sala.
  final FraseConfig fraseConfig;

  /// Quantos bots entram na mesa (2 a 11; padrão 5).
  final int botCount;

  /// Ritmo rápido para testar: tempos de escrita/votação menores,
  /// sem mexer no modo escolhido.
  final bool fastPace;

  FraseConfig get effectiveFraseConfig {
    if (!fastPace) return fraseConfig;
    final base = fraseConfig.sanitized();
    return base.copyWith(
      writeSeconds: min(base.writeSeconds, 35),
      voteSeconds: min(base.voteSeconds, 20),
      resultsSeconds: min(base.resultsSeconds, 10),
    );
  }
}

/// Partida solo em andamento.
class SoloSession {
  SoloSession({
    required this.humanName,
    required this.humanAvatarId,
    required this.humanCorId,
    SoloConfig config = const SoloConfig(),
    Random? random,
    List<String> recentPromptTexts = const [],
  }) : config = config,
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
    );
  }

  static const String humanId = 'voce';

  final String humanName;
  final String humanAvatarId;
  final String humanCorId;
  final SoloConfig config;
  final Random _random;
  late final SoloBotBrain _brain;

  late final List<SoloBot> bots;
  late final CompleteFraseGame _game;

  /// Ações de bots agendadas: (instante, bot, desafio a responder).
  /// Na votação, desafioId é nulo e a ação é votar no confronto atual.
  final List<({DateTime at, String botId, String? desafioId})> _botQueue = [];
  int _scheduledRound = -1;
  FrasePhase? _scheduledPhase;
  int _scheduledConfronto = -1;
  ConfrontoEtapa? _scheduledEtapa;

  /// Instante em que a cena explicativa pausou a partida, para
  /// deslocar os horários dos bots na retomada.
  DateTime? _botsPausedAt;

  CompleteFraseGame get game => _game;
  bool get isFinished => _game.isFinished;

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
    final phaseSeconds = switch (_game.phase) {
      FrasePhase.escrita => _game.writeDurationSeconds,
      FrasePhase.votacao => _game.voteDurationSeconds,
      _ => 0,
    };
    if (phaseSeconds <= 0) return;
    for (final bot in bots) {
      final view = _game.viewFor(bot.id, now);
      switch (_game.phase) {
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
            ));
          }
        case FrasePhase.resultados:
        case FrasePhase.fim:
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
      if (_botAct(due.botId, due.desafioId, now)) changed = true;
      if (_needsReschedule) {
        _scheduleBots(now);
        changed = true;
      }
    }
    return changed;
  }

  bool _botAct(String botId, String? desafioId, DateTime now) {
    final bot = bots.firstWhere((b) => b.id == botId);
    switch (_game.phase) {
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
    final desafioId = action['desafioId'];
    final answerId = action['answerId'] ?? action['respostaId'];
    final error = switch (action['kind']) {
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

  /// Visão do jogador humano, enriquecida com avatar/cor de todos
  /// (mesmo contrato da sala multiplayer).
  Map<String, Object?> view(DateTime now) {
    final view = Map<String, Object?>.of(_game.viewFor(humanId, now));
    final profiles = <String, Map<String, Object?>>{
      humanId: {
        'nome': humanName,
        'avatarId': humanAvatarId,
        'corId': humanCorId,
      },
      for (final bot in bots)
        bot.id: {
          'nome': bot.name,
          'avatarId': bot.avatarId,
          'corId': bot.corId,
          'personalidade': bot.personality.nome,
        },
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
            }
          else
            entry,
      ];
    }
    Map<String, Object?> enrichAnswer(Map entry) => {
      for (final field in entry.entries) field.key.toString(): field.value,
      'autorAvatarId':
          profiles[entry['autorId']]?['avatarId'] ??
          (entry['robo'] == true ? 'robo' : humanAvatarId),
      'autorCorId':
          profiles[entry['autorId']]?['corId'] ??
          (entry['robo'] == true ? 'turquesa' : humanCorId),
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
    return view;
  }
}
