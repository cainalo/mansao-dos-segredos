/// Adaptador do **Última palavra da frase** para a sala multiplayer.
///
/// Liga o motor puro ([CompleteFraseGame], um contra um estilo
/// Quiplash: cada jogador responde 2 prompts secretos e a votação é
/// confronto por confronto) ao contrato [GameAdapter]:
/// o anfitrião é a autoridade e um relógio interno avisa a sala a
/// cada segundo de contagem ou virada de fase/etapa/confirmação.
///
/// **Tempo só na hora de responder** (2026-12-17): criação, escrita
/// e o ritmo curto da apresentação têm relógio; votação fecha
/// quando todos os elegíveis votarem, e revelação (quem votou em
/// quem + pontos) e resultados/placar só passam quando **todo
/// mundo conectado confirmar** (ação `confirmar`). `avancar`/
/// `avancar_cena` continuam sendo a **emergência do anfitrião**,
/// não o fluxo normal. Resposta enviada trava (sem editar).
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
/// `ultimoConfronto` (autores revelados só na revelação, depois
/// dos votos; apresentação e votação são anônimas).
/// Ações: `responder` (desafioId + texto; enviou, travou), `votar`
/// (answerId do confronto atual), `confirmar` (passar da
/// revelação/resultados — a etapa só anda com todos os conectados
/// confirmados), `cena_aberta`/`cena_fechada`, `avancar`/
/// `avancar_cena` (emergência do anfitrião) e `jogar_de_novo`; as
/// ações antigas `resposta`/`voto`/`desvotar` continuam aceitas.
/// A visão expõe `aguardandoConfirmacao`, `confirmacao`
/// (contexto/confirmados/faltam com id+nome), `confirmados` (ids),
/// `euConfirmei`, `faltamConfirmar` (ids), `semRelogio` e
/// `confirmou` em cada jogador de `jogadores` (avatar/cor vêm do
/// enriquecimento da sala em `jogadores`/`perfis`). Antes de
/// começar, [viewFor] já expõe esses campos a partir da configuração
/// do adaptador.
///
/// **Frases criadas pelos jogadores:** na sala, a fase de criação
/// vem **ligada por padrão** (antes da rodada 1, cada um pode
/// inventar uma frase para um quadro da partida ou pular), salvo se
/// a [FraseConfig] informar `criacaoFrases: false` explicitamente.
/// Ações `criar_frase` (`texto` + `quadroId`) e `pular_criacao`; a
/// visão expõe `view['criacao']` na fase. As frases guardadas de
/// partidas anteriores entram pelo parâmetro `frasesGuardadas` e
/// voltam ao sorteio; cada frase criada na sala chama
/// [CompleteFraseAdapter.onFraseCriada] para o anfitrião guardar no
/// aparelho dele (e já fica no banco para o jogar de novo).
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
/// escrita lendo a explicação.
library;

import 'dart:async';
import 'dart:math';

import '../data/complete_frase_phrases.dart';
import '../game/complete_frase_engine.dart';
import 'room.dart';

class CompleteFraseAdapter extends GameAdapter {
  CompleteFraseAdapter({
    this.config = const FraseConfig(),
    this._random,
    DateTime Function()? clock,
    List<FrasePrompt> frasesGuardadas = const [],
    this.onFraseCriada,
  }) : _clock = clock ?? DateTime.now,
       _frasesGuardadas = [...frasesGuardadas];

  final FraseConfig config;
  final Random? _random;

  /// Chamado quando qualquer jogador cria uma frase na sala
  /// (inclusive ao substituir a própria; quem guarda dedupe pelo
  /// texto+quadro, como o `FrasesCriadasStore`). É assim que o
  /// anfitrião persiste a frase no aparelho dele.
  final void Function(String texto, String quadroId)? onFraseCriada;

  /// Frases guardadas que entram no sorteio, incluindo as criadas
  /// nesta sala (para o jogar de novo já contar com elas).
  final List<FrasePrompt> _frasesGuardadas;

  /// Configuração efetiva: na sala a criação vem ligada por padrão,
  /// a menos que o anfitrião tenha informado o contrário.
  FraseConfig get configEfetiva => config.criacaoFrasesInformada
      ? config
      : config.copyWith(criacaoFrases: true);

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
  String _lastConfirmados = '';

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
      config: configEfetiva,
      random: _random,
      frasesGuardadas: _frasesGuardadas,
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
    _lastConfirmados = '';
    _startClock();
  }

  void _startClock() {
    _timer?.cancel();
    // Relógio da partida: encerra criação/escrita/apresentação por
    // tempo, mantém a contagem igual em todos os celulares e
    // detecta viradas de etapa/confirmação. Votação, revelação e
    // resultados não avançam por tempo (esperam voto/confirmação).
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
        '${game.confrontoEtapa.name}-${game.confrontoPasso}' != _lastEtapa ||
        game.confirmados.join(',') != _lastConfirmados) {
      _lastSeconds = seconds;
      _lastPhase = game.phase;
      _lastRound = game.round;
      _lastConfronto = game.confrontoIndice;
      _lastEtapa = '${game.confrontoEtapa.name}-${game.confrontoPasso}';
      _lastConfirmados = game.confirmados.join(',');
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
    _lastEtapa = '${game.confrontoEtapa.name}-${game.confrontoPasso}';
    _lastConfirmados = game.confirmados.join(',');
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
      final efetiva = configEfetiva.sanitized();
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
        'criacaoFrases': efetiva.criacaoFrases,
        'criacao': null,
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
        'aguardandoConfirmacao': false,
        'confirmacao': null,
        'confirmados': const <String>[],
        'euConfirmei': false,
        'faltamConfirmar': const <String>[],
        'semRelogio': false,
      };
    }
    return _anonimizarAntesDaRevelacao(game.viewFor(playerId, _clock()));
  }

  /// Cinto e suspensório do anonimato na sala: mesmo que o motor
  /// um dia exponha autor antes da hora, a visão que sai para o
  /// convidado (QR) não carrega nome/id/avatar/cor/estilo do autor na
  /// apresentação nem na votação — autoria só na revelação.
  Map<String, Object?> _anonimizarAntesDaRevelacao(Map<String, Object?> view) {
    final confronto = view['confrontoAtual'];
    if (confronto is! Map || confronto['etapa'] == 'revelacao') {
      return view;
    }
    Map<String, Object?> limpaResposta(Object? entry) => entry is Map
        ? {
            for (final field in entry.entries)
              field.key.toString(): switch (field.key.toString()) {
                'autor' ||
                'autorId' ||
                'autorAvatarId' ||
                'autorCorId' ||
                'autorEstilo' ||
                'estilo' => null,
                'robo' => false,
                _ => field.value,
              },
          }
        : <String, Object?>{};
    final respostas = confronto['respostas'];
    final confrontoLimpo = <String, Object?>{
      for (final field in confronto.entries)
        field.key.toString():
            field.key.toString() == 'respostas' && respostas is List
            ? [for (final entry in respostas) limpaResposta(entry)]
            : field.value,
    };
    return {
      ...view,
      'confrontoAtual': confrontoLimpo,
      if (view.containsKey('respostas'))
        'respostas': confrontoLimpo['respostas'],
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final game = _game;
    if (game == null) return 'A partida ainda não começou.';
    final now = _clock();
    // Ações vêm da rede: tipo inesperado vira texto vazio (erro legível
    // do motor), nunca uma exceção que derruba o anfitrião.
    final texto = action['texto'];
    final quadroId = action['quadroId'];
    final desafioId = action['desafioId'];
    final answerId = action['answerId'] ?? action['respostaId'];
    final error = switch (action['kind']) {
      'criar_frase' => _criarFrase(
        playerId,
        texto is String ? texto : '',
        quadroId is String ? quadroId : '',
        now,
      ),
      'pular_criacao' => game.skipCreation(playerId, now),
      'responder' => game.submitAnswer(
        playerId,
        desafioId is String ? desafioId : '',
        texto is String ? texto : '',
        now,
      ),
      // Ação antiga sem desafioId: responde o primeiro desafio ainda
      // sem resposta do jogador (se todos enviados, o primeiro —
      // e o motor recusa, porque enviou, travou).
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
      // Fluxo normal de revelação/resultados: cada um confirma, a
      // etapa passa com todos os conectados confirmados.
      'confirmar' || 'confirmar_avanco' => game.confirmAdvance(playerId, now),
      // Emergência do anfitrião (não é o fluxo normal).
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
      _lastEtapa = '${game.confrontoEtapa.name}-${game.confrontoPasso}';
      _lastConfirmados = game.confirmados.join(',');
    }
    return error;
  }

  /// Criação de frase na sala: valida no motor e, dando certo,
  /// avisa o anfitrião para guardar no aparelho e já deixa a frase
  /// no banco do jogar de novo (sem repetir na partida atual).
  String? _criarFrase(
    String playerId,
    String texto,
    String quadroId,
    DateTime now,
  ) {
    final game = _game!;
    final error = game.submitCreatedPrompt(playerId, texto, quadroId, now);
    if (error != null) return error;
    FraseCriadaPartida? criada;
    for (final frase in game.frasesCriadas) {
      if (frase.autorId == playerId) criada = frase;
    }
    if (criada != null) {
      final prompt = FrasePrompt(
        criada.texto,
        CompleteFraseGame.categoriaCriada,
        formato: criada.quadroId,
      );
      _frasesGuardadas.add(prompt);
      game.registrarFrasesGuardadas([prompt]);
      onFraseCriada?.call(criada.texto, criada.quadroId);
    }
    return null;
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
