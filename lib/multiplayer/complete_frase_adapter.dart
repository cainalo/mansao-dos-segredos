/// Adaptador do **Última palavra da frase** para a sala multiplayer.
///
/// Liga o motor puro ([CompleteFraseGame], um contra um estilo
/// Quiplash: cada jogador responde 2 prompts secretos e a votação é
/// confronto por confronto) ao contrato [GameAdapter]:
/// o anfitrião é a autoridade, um relógio interno avança as fases por
/// tempo e avisa a sala a cada segundo (contagem regressiva) ou virada
/// de fase, para todos os celulares verem o mesmo cronômetro.
///
/// A configuração ([FraseConfig]) traz o modo da partida
/// (`classico`/`polemica`/`familia`/`relampago`/`maratona`, preset de
/// clima, rodadas e tempos), rodadas e tempos base explícitos (que
/// vencem o preset), categorias, robô ligado/desligado, dobro da
/// rodada final e pontuação por voto/bônus — a regra de conflito
/// completa está documentada em [FraseConfig]. Cada rodada é um
/// quadro diferente e a visão expõe o desafio completo em
/// `view['desafio']` (nome, regra, prompt, tempos e limite), além de
/// `modo`, `roboAtivo`, `rodadaFinalDobro`, `pontosPorVoto`,
/// `bonusMaisVotada`, `modosDisponiveis` e `configuracao` no topo da
/// visão e em `view['regras']`, para a tela de configurações e o
/// guia. A escrita expõe `meusDesafios` (os 2 prompts do jogador, sem
/// revelar o oponente) e a votação expõe `confrontoAtual` +
/// `ultimoConfronto` (autores revelados só ao fechar o confronto).
/// Ações: `responder` (desafioId + texto), `votar` (answerId do
/// confronto atual), `cena_aberta`/`cena_fechada`, `avancar` (na
/// votação, fecha o confronto atual) e `jogar_de_novo`; as ações
/// antigas `resposta`/`voto`/`desvotar` continuam aceitas. Antes de
/// começar, [viewFor] já expõe esses campos a partir da configuração
/// do adaptador.
///
/// Presença: quem cuida da rede deve chamar [setConnected] quando um
/// jogador cair ou reconectar — desconectado não trava a fase (os
/// conectados fecham sem ele e, se o robô estiver ligado, o Robô da
/// Mansão cobre a resposta; desligado, ele fica sem resposta).
/// "Jogar de novo" mantém a série (vitórias e pontos somados) e não
/// repete as frases da partida anterior enquanto houver inéditas.
///
/// Cenas explicativas: a tela de cada jogador avisa `cena_aberta` /
/// `cena_fechada`; enquanto qualquer cena estiver aberta, o relógio
/// da fase fica pausado no anfitrião para ninguém perder tempo de
/// escrita ou votação lendo a explicação.
library;

import 'dart:async';
import 'dart:math';

import '../game/complete_frase_engine.dart';
import 'room.dart';

class CompleteFraseAdapter extends GameAdapter {
  CompleteFraseAdapter({
    this.config = const FraseConfig(),
    this._random,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final FraseConfig config;
  final Random? _random;

  /// Relógio injetável: em produção é o do sistema; nos testes, um
  /// relógio falso deixa o tempo da fase determinístico.
  final DateTime Function() _clock;

  CompleteFraseGame? _game;
  Timer? _timer;
  int _lastSeconds = -1;
  FrasePhase? _lastPhase;
  int _lastRound = -1;
  int _lastConfronto = -1;
  String _lastEtapa = '';

  @override
  String get gameId => 'complete-a-frase';

  @override
  String get title => 'Última palavra da frase';

  @override
  int get minPlayers => CompleteFraseGame.minPlayers;

  @override
  int get maxPlayers => CompleteFraseGame.maxPlayers;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  /// Partida atual da série (0 antes de começar, 1 na primeira…).
  int get matchNumber => _game?.matchNumber ?? 0;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    final now = _clock();
    _game = CompleteFraseGame(
      players: [for (final p in players) (id: p.id, name: p.name)],
      hostId: host.id,
      config: config,
      random: _random,
    );
    // Quem já entra desconectado não segura a primeira fase.
    for (final player in players) {
      if (!player.connected) _game!.setConnected(player.id, false, now);
    }
    _game!.start(now);
    _lastSeconds = -1;
    _lastPhase = null;
    _lastRound = -1;
    _lastConfronto = -1;
    _lastEtapa = '';
    _startClock();
  }

  void _startClock() {
    _timer?.cancel();
    // Relógio da partida: encerra fases por tempo e mantém a contagem
    // regressiva igual em todos os celulares.
    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _onTick(),
    );
  }

  void _onTick() {
    final game = _game;
    if (game == null) return;
    final now = _clock();
    final changed = game.tick(now);
    final seconds = game.secondsLeft(now);
    if (changed ||
        seconds != _lastSeconds ||
        game.phase != _lastPhase ||
        game.round != _lastRound ||
        game.confrontoIndice != _lastConfronto ||
        '${game.confrontoEtapa.name}-${game.confrontoPasso}' != _lastEtapa) {
      _lastSeconds = seconds;
      _lastPhase = game.phase;
      _lastRound = game.round;
      _lastConfronto = game.confrontoIndice;
      _lastEtapa = '${game.confrontoEtapa.name}-${game.confrontoPasso}';
      onStateChanged?.call();
    }
    if (game.isFinished) {
      // Pódio não precisa de relógio; "jogar de novo" religa.
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Presença vinda da rede: desconectar pode fechar a fase na hora
  /// (se os demais já agiram), então a sala é avisada para retransmitir.
  @override
  void setConnected(String playerId, bool connected) {
    final game = _game;
    if (game == null) return;
    final now = _clock();
    final phaseBefore = game.phase;
    if (!game.setConnected(playerId, connected, now)) return;
    _lastSeconds = game.secondsLeft(now);
    _lastPhase = game.phase;
    _lastRound = game.round;
    _lastConfronto = game.confrontoIndice;
    onStateChanged?.call();
    if (game.isFinished && phaseBefore != FrasePhase.fim) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final game = _game;
    if (game == null) {
      // Antes de começar a tela já pode mostrar modo, ajustes do
      // anfitrião e o catálogo de modos, a partir da configuração
      // (resolvida/sanitizada do mesmo jeito que o motor fará).
      final efetiva = config.sanitized();
      return {
        'gameId': gameId,
        'fase': 'aguardando',
        'minJogadores': minPlayers,
        'maxJogadores': maxPlayers,
        'totalJogadores': 0,
        'modo': efetiva.modo,
        'modoNome': efetiva.infoModo.nome,
        'modoDescricao': efetiva.infoModo.descricao,
        'modosDisponiveis': [
          for (final modo in FraseConfig.modos) modo.toJson(),
        ],
        'clima': efetiva.clima,
        'totalRodadas': efetiva.rounds,
        'roboAtivo': efetiva.roboAtivo,
        'rodadaFinalDobro': efetiva.rodadaFinalDobro,
        'pontosPorVoto': efetiva.pontosPorVoto,
        'bonusMaisVotada': efetiva.bonusMaisVotada,
        'configuracao': efetiva.toJson(),
        'itens': 1,
        'meusDesafios': const [],
        'confrontoAtual': null,
        'ultimoConfronto': null,
        'confrontoIndice': 0,
        'confrontosTotal': 0,
        'confrontos': const [],
      };
    }
    return game.viewFor(playerId, _clock());
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final game = _game;
    if (game == null) return 'A partida ainda não começou.';
    final now = _clock();
    // Ações vêm da rede: tipo inesperado vira texto vazio (erro legível
    // do motor), nunca uma exceção que derruba o anfitrião.
    final texto = action['texto'];
    final desafioId = action['desafioId'];
    final answerId = action['answerId'] ?? action['respostaId'];
    final error = switch (action['kind']) {
      'responder' => game.submitAnswer(
        playerId,
        desafioId is String ? desafioId : '',
        texto is String ? texto : '',
        now,
      ),
      // Ação antiga sem desafioId: responde o primeiro desafio ainda
      // sem resposta do jogador (ou o primeiro, para editar).
      'resposta' => game.submitAnswer(
        playerId,
        desafioId is String
            ? desafioId
            : _primeiroDesafioPendente(playerId, now),
        texto is String ? texto : '',
        now,
      ),
      'votar' ||
      'voto' => game.vote(playerId, answerId is String ? answerId : '', now),
      'desvotar' => game.removeVote(playerId, now),
      'resposta_pronta' => game.useReadyAnswer(
        playerId,
        desafioId is String ? desafioId : '',
        now,
      ),
      'avancar_cena' => game.forceAdvance(playerId, now),
      'cena_aberta' => game.setSceneOpen(playerId, true, now),
      'cena_fechada' => game.setSceneOpen(playerId, false, now),
      'avancar' => game.forceAdvance(playerId, now),
      'jogar_de_novo' => _playAgain(playerId, now),
      _ => 'Ação desconhecida.',
    };
    if (error == null) {
      // A ação pode ter encerrado a fase/confronto (todo mundo agiu):
      // sincroniza os marcadores do relógio para não notificar em dobro.
      _lastSeconds = game.secondsLeft(now);
      _lastPhase = game.phase;
      _lastRound = game.round;
      _lastConfronto = game.confrontoIndice;
    }
    return error;
  }

  /// Primeiro desafio do jogador ainda sem resposta (compatibilidade
  /// com a ação antiga `resposta`, que não trazia desafioId).
  String _primeiroDesafioPendente(String playerId, DateTime now) {
    final desafios = _game!.viewFor(playerId, now)['meusDesafios'];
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

  String? _playAgain(String playerId, DateTime now) {
    final game = _game!;
    if (!game.isFinished) return 'A partida ainda não terminou.';
    if (playerId != game.hostId) {
      return 'Só o anfitrião pode começar outra partida.';
    }
    // Revanche na mesma sala: série acumulada e frases inéditas primeiro.
    game.restart(now);
    _startClock();
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}
