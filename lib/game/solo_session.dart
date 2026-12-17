/// Sessão do **modo solo** do Complete a frase: um humano contra
/// jogadores simulados, sem rede nem Wi-Fi.
///
/// A sessão roda o mesmo motor da sala ([CompleteFraseGame]) com o
/// jogador humano como anfitrião e os bots como os demais jogadores.
/// Quem chama avança o relógio com [step]: os bots respondem e votam
/// nos seus tempos simulados, cada um no ritmo da personalidade, e a
/// visão devolvida é a mesma da sala (enriquecida com avatar/cor),
/// então a tela do programa de TV é exatamente a mesma.
///
/// Variedade: os bots são sorteados do elenco, os quadros e prompts
/// vêm do sorteio do motor sem repetição na partida, as respostas
/// dos bots são procedurais com memória anti-repetição, e os prompts
/// recentes de partidas solo anteriores podem ser excluídos via
/// [recentPromptTexts] para a próxima partida não parecer reprise.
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
    // suficiente para a partida inteira com folga.
    final recent = recentPromptTexts.toSet();
    var prompts = [
      for (final prompt in frasePrompts)
        if (!recent.contains(prompt.texto)) prompt,
    ];
    if (prompts.length < 80) prompts = frasePrompts;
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

  /// Ações de bots agendadas: instante em que cada um age na fase.
  final Map<String, DateTime> _botDueAt = {};
  int _scheduledRound = -1;
  FrasePhase? _scheduledPhase;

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
    _scheduleBots(now);
  }

  void _scheduleBots(DateTime now) {
    _botsPausedAt = null;
    _botDueAt.clear();
    _scheduledRound = _game.round;
    _scheduledPhase = _game.phase;
    seenPromptTexts.add(_game.currentPrompt.texto);
    final phaseSeconds = switch (_game.phase) {
      FrasePhase.escrita => _game.writeDurationSeconds,
      FrasePhase.votacao => _game.voteDurationSeconds,
      _ => 0,
    };
    if (phaseSeconds <= 0) return;
    for (final bot in bots) {
      final delay = _brain.actionDelaySeconds(bot, phaseSeconds);
      _botDueAt[bot.id] = now.add(
        Duration(milliseconds: (delay * 1000).round()),
      );
    }
  }

  /// Avança a partida até [now]: relógio do motor, ações vencidas
  /// dos bots e reagendamento quando a fase ou a rodada vira.
  /// Devolve `true` se algo mudou (para a tela redesenhar).
  bool step(DateTime now) {
    // Cena explicativa aberta: relógio e bots congelados até o
    // humano tocar para avançar.
    if (_game.clockPaused) return false;
    var changed = _game.tick(now);
    if (_game.phase != _scheduledPhase || _game.round != _scheduledRound) {
      _scheduleBots(now);
      changed = true;
    }
    final due = [
      for (final entry in _botDueAt.entries)
        if (!entry.value.isAfter(now)) entry.key,
    ];
    for (final botId in due) {
      _botDueAt.remove(botId);
      if (_botAct(botId, now)) changed = true;
      if (_game.phase != _scheduledPhase || _game.round != _scheduledRound) {
        _scheduleBots(now);
        changed = true;
      }
    }
    return changed;
  }

  bool _botAct(String botId, DateTime now) {
    final bot = bots.firstWhere((b) => b.id == botId);
    switch (_game.phase) {
      case FrasePhase.escrita:
        final text = _brain.answer(
          bot,
          formato: _game.currentFormat.id,
          categoria: _game.currentPrompt.categoria,
          limite: _game.answerLimit,
          umaPalavra: _game.currentFormat.umaPalavra,
        );
        return _game.submitAnswer(botId, text, now) == null;
      case FrasePhase.votacao:
        final view = _game.viewFor(botId, now);
        final options = [
          for (final entry in (view['respostas'] as List? ?? const []))
            if (entry is Map && entry['minha'] != true)
              (
                id: entry['id'] as String,
                text: entry['texto'] as String? ?? '',
              ),
        ];
        if (options.isEmpty) return false;
        return _game.vote(botId, _brain.chooseVote(bot, options), now) ==
            null;
      case FrasePhase.resultados:
      case FrasePhase.fim:
        return false;
    }
  }

  /// Ação do jogador humano, no mesmo formato da sala.
  String? humanAction(Map<String, Object?> action, DateTime now) {
    final error = switch (action['kind']) {
      'resposta' => _game.submitAnswer(
        humanId,
        action['texto'] is String ? action['texto'] as String : '',
        now,
      ),
      'voto' => _game.vote(
        humanId,
        action['respostaId'] is String ? action['respostaId'] as String : '',
        now,
      ),
      'desvotar' => _game.removeVote(humanId, now),
      'cena_aberta' => _sceneAction(true, now),
      'cena_fechada' => _sceneAction(false, now),
      'avancar' => _game.forceAdvance(humanId, now),
      'jogar_de_novo' => _playAgainAction(now),
      _ => 'Ação desconhecida.',
    };
    if (error == null &&
        (_game.phase != _scheduledPhase || _game.round != _scheduledRound)) {
      _scheduleBots(now);
    }
    return error;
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
        for (final botId in _botDueAt.keys.toList()) {
          _botDueAt[botId] = _botDueAt[botId]!.add(shift);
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
    final resultados = view['resultados'];
    if (resultados is List) {
      view['resultados'] = [
        for (final entry in resultados)
          if (entry is Map)
            {
              for (final field in entry.entries)
                field.key.toString(): field.value,
              'autorAvatarId':
                  profiles[entry['autorId']]?['avatarId'] ??
                  (entry['robo'] == true ? 'robo' : humanAvatarId),
              'autorCorId':
                  profiles[entry['autorId']]?['corId'] ??
                  (entry['robo'] == true ? 'turquesa' : humanCorId),
            }
          else
            entry,
      ];
    }
    return view;
  }
}
