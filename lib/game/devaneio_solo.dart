/// Sessão do **modo solo** do DEVANEIO: um humano contra a turma
/// simulada, sem rede, rodando o mesmo motor da sala.
///
/// Os bots jogam de verdade pelas etiquetas das cartas:
/// - **Narrador robô** escolhe uma carta da mão e dá uma dica do
///   banco poético — bots hábeis escolhem dica de clima (mais
///   difícil), os outros dica de elemento (mais direta). Às vezes
///   a dica é vaga de propósito: se todo mundo acerta, o narrador
///   não pontua, então bot bom calibra.
/// - **Escolha robô** lê a dica (inclusive a escrita pela pessoa,
///   pelas palavras-chave), pontua a própria mão por semelhança e
///   escolhe com ruído conforme a habilidade.
/// - **Voto robô** faz o mesmo com as cartas da mesa, sem votar na
///   própria.
/// - Explicação e revelação esperam confirmação: bots confirmam
///   escalonados, humano pelo botão. Tempo só respondendo.
library;

import 'dart:math';

import '../data/devaneio_content.dart';
import 'devaneio_engine.dart';
import 'party_common.dart';

typedef _AcaoBot = ({DateTime at, String botId, String tipo});

class DevaneioSoloSession {
  DevaneioSoloSession({
    DevaneioConfig config = const DevaneioConfig(),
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
    _game = DevaneioGame(
      config: this.config,
      jogadores: jogadores,
      hostId: humanId,
      seed: _random.nextInt(1 << 31),
    );
    _game.start(_agora);
    _agendar();
  }

  static const String humanId = 'humano';

  final DevaneioConfig config;
  final Random _random;
  late final List<PartyJogador> jogadores;
  late final Map<String, PartyBot> _personalidades;
  late final DevaneioGame _game;

  DateTime _agora = DateTime(2026, 12, 22, 3);
  final List<_AcaoBot> _fila = [];
  String _chaveAgendada = '';
  String? ultimoErro;

  DevaneioGame get game => _game;
  bool get isFinished => _game.isFinished;
  DateTime get agora => _agora;

  String get _chave =>
      '${_game.fase}-${_game.rodada}-${_game.narradorId}-${_game.dicaAtual}';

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
      ));
    }

    switch (_game.fase) {
      case 'explicacao':
      case 'revelacao':
        for (final jogador in jogadores) {
          if (jogador.ehBot) agenda(jogador.id, 'confirmar', 1.6, 3.2);
        }
      case 'dica':
        final narrador = _game.narradorId;
        if (narrador != null && narrador != humanId) {
          agenda(narrador, 'dar_dica', 2.5, 4);
        }
      case 'escolha':
        for (final jogador in jogadores) {
          if (jogador.ehBot && jogador.id != _game.narradorId) {
            agenda(jogador.id, 'escolher_carta', 3, 6);
          }
        }
      case 'votacao':
        for (final jogador in jogadores) {
          if (jogador.ehBot && jogador.id != _game.narradorId) {
            agenda(jogador.id, 'votar', 3, 6);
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
      case 'dar_dica':
        _botDaDica(acao.botId);
      case 'escolher_carta':
        _botEscolhe(acao.botId);
      case 'votar':
        _botVota(acao.botId);
    }
  }

  /// Narrador robô: escolhe carta e dica. Habilidade alta puxa
  /// dica de clima (poética, nem todo mundo acha); habilidade
  /// baixa puxa dica de elemento visível (direta).
  void _botDaDica(String botId) {
    if (_game.fase != 'dica' || _game.narradorId != botId) return;
    final mao = _game.maoDe(botId);
    if (mao.isEmpty) return;
    final bot = _personalidades[botId]!;
    final carta = mao[_random.nextInt(mao.length)];
    final etiquetasPoeticas = [carta.clima, carta.mundo];
    final etiquetasDiretas = [
      carta.criatura,
      carta.estrutura,
      carta.objeto,
      carta.astro,
    ];
    final pool = _random.nextDouble() < bot.habilidade
        ? etiquetasPoeticas
        : etiquetasDiretas;
    final etiqueta = pool[_random.nextInt(pool.length)];
    final dicas = devaneioDicasEtiqueta[etiqueta] ?? const ['Um sonho'];
    var dica = dicas[_random.nextInt(dicas.length)];
    if (config.modoDica == 'uma_palavra') {
      dica = etiqueta.replaceAll('-', ' ').split(' ').first;
      dica = dica[0].toUpperCase() + dica.substring(1);
    }
    _game.handleAction(botId, {
      'kind': 'dar_dica',
      'cartaId': carta.id,
      'dica': dica,
    }, _agora);
  }

  /// Escolha robô: a carta da mão mais parecida com a dica, com
  /// ruído — bot fraco às vezes pega uma qualquer.
  void _botEscolhe(String botId) {
    if (_game.fase != 'escolha') return;
    final mao = _game.maoDe(botId);
    if (mao.isEmpty) return;
    final bot = _personalidades[botId]!;
    final etiquetas = devaneioEtiquetasDaDica(partyNormalizar(_game.dicaAtual));
    final carta = _melhorCarta(mao, etiquetas, bot.habilidade);
    _game.handleAction(botId, {
      'kind': 'escolher_carta',
      'cartaId': carta.id,
    }, _agora);
  }

  /// Voto robô: a carta da mesa mais parecida com a dica (sem a
  /// própria), com ruído conforme a habilidade.
  void _botVota(String botId) {
    if (_game.fase != 'votacao') return;
    final minha = _game.escolhaDe(botId);
    final opcoes = [
      for (final carta in _game.mesaCartas)
        if (carta.id != minha) carta,
    ];
    if (opcoes.isEmpty) return;
    final bot = _personalidades[botId]!;
    final etiquetas = devaneioEtiquetasDaDica(partyNormalizar(_game.dicaAtual));
    final carta = _melhorCarta(opcoes, etiquetas, bot.habilidade);
    _game.handleAction(botId, {'kind': 'votar', 'cartaId': carta.id}, _agora);
  }

  DevaneioCarta _melhorCarta(
    List<DevaneioCarta> cartas,
    Set<String> etiquetas,
    double habilidade,
  ) {
    // Ruído: com chance (1 - habilidade) * 0,55, escolhe no escuro.
    if (etiquetas.isEmpty || _random.nextDouble() < (1 - habilidade) * 0.55) {
      return cartas[_random.nextInt(cartas.length)];
    }
    var melhor = cartas.first;
    var melhorNota = -1.0;
    for (final carta in cartas) {
      final nota =
          devaneioSemelhanca(carta, etiquetas) * 2.0 +
          _random.nextDouble() * (1.6 - habilidade);
      if (nota > melhorNota) {
        melhorNota = nota;
        melhor = carta;
      }
    }
    return melhor;
  }
}
