/// Sessão do **modo solo** do PERFIL: um humano contra a turma
/// simulada, sem rede, rodando o mesmo motor da sala.
///
/// Os bots jogam de verdade pelas dicas:
/// - **Leitor robô** só lê: o motor revela as dicas e o bot
///   confirma as etapas como todo mundo.
/// - **Palpite robô**: a cada dica, o bot estima se já sabe —
///   a chance de acertar cresce com o número da dica, com a
///   habilidade do bot e cai com a dificuldade da carta. Bot
///   confiante palpita (e pode errar e sair da carta); bot
///   cauteloso passa para esperar mais dicas. Quando decide
///   palpitar e "sabe", manda a resposta; quando chuta sem
///   saber, manda outra carta da mesma categoria.
/// - Explicação e revelação esperam confirmação: bots confirmam
///   escalonados, humano pelo botão. Tempo só respondendo.
library;

import 'dart:math';

import '../data/perfil_content.dart';
import 'party_common.dart';
import 'perfil_engine.dart';

typedef _AcaoBot = ({DateTime at, String botId, String tipo, int dica});

class PerfilSoloSession {
  PerfilSoloSession({
    PerfilConfig config = const PerfilConfig(),
    String nomeHumano = 'Você',
    int personagemHumano = 0,
    int corHumano = 0,
    String estiloHumano = '',
    int quantidadeBots = 5,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed) {
    final bots = quantidadeBots.clamp(2, 11);
    jogadores = partyJogadoresSolo(
      nomeHumano: nomeHumano,
      personagemHumano: personagemHumano,
      corHumano: corHumano,
      estiloHumano: estiloHumano,
      quantidadeBots: bots,
      random: _random,
    );
    _personalidades = {
      for (final jogador in jogadores)
        if (jogador.ehBot)
          jogador.id: partyBotPorNome(jogador.nome) ?? partyBots.first,
    };
    _game = PerfilGame(
      config: this.config,
      jogadores: jogadores,
      hostId: humanId,
      seed: _random.nextInt(1 << 31),
    );
    _game.start(_agora);
    _agendar();
  }

  static const String humanId = 'humano';

  final PerfilConfig config;
  final Random _random;
  late final List<PartyJogador> jogadores;
  late final Map<String, PartyBot> _personalidades;
  late final PerfilGame _game;

  DateTime _agora = DateTime(2026, 12, 25, 13);
  final List<_AcaoBot> _fila = [];
  String _chaveAgendada = '';
  String? ultimoErro;

  PerfilGame get game => _game;
  bool get isFinished => _game.isFinished;
  DateTime get agora => _agora;

  String get _chave =>
      '${_game.fase}-${_game.rodada}-${_game.leitorId}-${_game.dicaAtual}';

  Map<String, Object?> get view {
    final view = Map<String, Object?>.of(_game.viewFor(humanId, _agora));
    view['solo'] = true;
    return view;
  }

  bool action(String tipo, [Map<String, Object?> dados = const {}]) {
    final erro = _game.handleAction(humanId, {'kind': tipo, ...dados}, _agora);
    ultimoErro = erro;
    if (erro == null && _chave != _chaveAgendada) _agendar();
    return erro == null;
  }

  void tick() => avancarTempo(const Duration(milliseconds: 250));

  void avancarTempo(Duration duracao) {
    var restante = duracao;
    const passo = Duration(milliseconds: 250);
    var guard = 0;
    while (restante > Duration.zero && guard++ < 20000) {
      final atual = restante < passo ? restante : passo;
      restante -= atual;
      _agora = _agora.add(atual);
      _game.tick(_agora);
      if (_chave != _chaveAgendada) _agendar();
      var inner = 0;
      while (inner++ < 100) {
        final indice = _fila.indexWhere((e) => !e.at.isAfter(_agora));
        if (indice < 0) break;
        final acao = _fila.removeAt(indice);
        _botAge(acao);
        if (_chave != _chaveAgendada) _agendar();
      }
    }
  }

  double _atraso(PartyBot bot, double base, double variacao) =>
      (base + _random.nextDouble() * variacao) * (1.35 - bot.velocidade);

  void _agendar() {
    _chaveAgendada = _chave;
    _fila.clear();
    void agenda(String botId, String tipo, double base, double variacao) {
      final bot = _personalidades[botId];
      if (bot == null) return;
      _fila.add((
        at: _agora.add(
          Duration(milliseconds: (_atraso(bot, base, variacao) * 1000).round()),
        ),
        botId: botId,
        tipo: tipo,
        dica: _game.dicaAtual,
      ));
    }

    switch (_game.fase) {
      case 'explicacao':
      case 'revelacao':
        for (final jogador in jogadores) {
          if (jogador.ehBot) agenda(jogador.id, 'confirmar', 1.6, 3.2);
        }
      case 'dicas':
        for (final jogador in jogadores) {
          if (jogador.ehBot &&
              jogador.id != _game.leitorId &&
              !_game.foraDaCarta.contains(jogador.id)) {
            agenda(jogador.id, 'decidir', 2.5, 7);
          }
        }
      default:
        break;
    }
    _fila.sort((a, b) => a.at.compareTo(b.at));
  }

  void _botAge(_AcaoBot acao) {
    switch (acao.tipo) {
      case 'confirmar':
        _game.handleAction(acao.botId, {'kind': 'confirmar'}, _agora);
      case 'decidir':
        _botDecide(acao.botId, acao.dica);
    }
  }

  /// O bot decide palpitar ou passar nesta dica. A chance de
  /// saber cresce com as dicas e a habilidade; a coragem de
  /// chutar sem saber varia com a personalidade.
  void _botDecide(String botId, int dicaAgendada) {
    if (_game.fase != 'dicas' || _game.dicaAtual != dicaAgendada) return;
    if (botId == _game.leitorId || _game.foraDaCarta.contains(botId)) {
      return;
    }
    final carta = _game.cartaAtual;
    if (carta == null) return;
    final bot = _personalidades[botId]!;
    final dica = _game.dicaAtual;
    final total = _game.totalDicas;
    // Probabilidade de o bot já saber a resposta nesta dica.
    final progresso = dica / total;
    final sabe = (progresso * progresso * 0.85 + bot.habilidade * 0.3) /
        (0.75 + carta.dificuldade.nivel * 0.25);
    final ultimaDica = dica >= total;
    if (_random.nextDouble() < sabe) {
      // Sabe: palpita a resposta certa.
      _game.handleAction(botId, {
        'kind': 'palpitar',
        'palpite': carta.resposta,
      }, _agora);
      return;
    }
    // Não sabe: chuta só se for ousado ou se for a última dica
    // (passar na última não rende nada).
    final ousadia = bot.habilidade * 0.35 + (ultimaDica ? 0.45 : 0.0);
    if (_random.nextDouble() < ousadia) {
      final erradas = [
        for (final outra in perfilCartas)
          if (outra.categoria == carta.categoria && outra.id != carta.id)
            outra,
      ];
      final chute = erradas.isEmpty
          ? 'Não sei'
          : erradas[_random.nextInt(erradas.length)].resposta;
      _game.handleAction(botId, {
        'kind': 'palpitar',
        'palpite': chute,
      }, _agora);
    } else {
      _game.handleAction(botId, {'kind': 'passar'}, _agora);
    }
  }
}
