/// Sessão do **modo solo** do GOLPE (Coup + expansões): um humano contra a turma
/// simulada, sem rede, rodando o mesmo motor da sala.
///
/// Os bots jogam de verdade, só com a própria visão (cartas
/// próprias, reveladas públicas e o que examinaram):
/// - **Blefe por ousadia** da personalidade: bot caótico/confiante
///   alega papel que não tem bem mais que bot observador/detetive.
/// - **Contestar por contagem**: cópias reveladas + as da própria
///   mão dizem se a alegação ainda é possível; impossível,
///   contesta sempre. Também usa o que examinou (se viu as cartas
///   do alvo e o papel alegado não estava lá, contesta).
/// - **Bloquear** com o papel de verdade quase sempre; sem ele,
///   às vezes blefa o bloqueio.
/// - **Alvo** rico e/ou fraco (1 influência), evitando quem sabe
///   que tem Condessa (Assassinato) ou Capitão (Extorsão).
/// - Perde a influência menos valiosa, troca mantendo as
///   melhores e guarda na memória a carta examinada por algumas
///   rodadas.
///
/// Sem tempo: cada fase espera todos responderem. Bots agem
/// escalonados no ritmo deles; o humano, quando quiser.
library;

import 'dart:math';

import '../data/golpe_content.dart';
import 'golpe_engine.dart';
import 'party_common.dart';

typedef _AcaoBot = ({DateTime at, String botId, String tipo});

class GolpeSoloSession {
  GolpeSoloSession({
    GolpeConfig config = const GolpeConfig(),
    String nomeHumano = 'Você',
    int personagemHumano = 0,
    int corHumano = 0,
    String estiloHumano = '',
    int quantidadeBots = 5,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed) {
    final bots = quantidadeBots.clamp(2, 9);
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
    _game = GolpeGame(
      config: this.config,
      jogadores: jogadores,
      hostId: humanId,
      seed: _random.nextInt(1 << 31),
    );
    _game.start(_agora);
    _agendar();
  }

  static const String humanId = 'humano';

  final GolpeConfig config;
  final Random _random;
  late final List<PartyJogador> jogadores;
  late final Map<String, PartyBot> _personalidades;
  late final GolpeGame _game;

  DateTime _agora = DateTime(2026, 12, 22, 3);
  final List<_AcaoBot> _fila = [];
  String _chaveAgendada = '';
  String? ultimoErro;

  /// Memória do que cada bot espiou: botId -> alvoId ->
  /// (papel visto, rodada em que viu). Expira com o tempo, porque
  /// carta troca, cai e o blefe muda.
  final Map<String, Map<String, ({String papel, int rodada})>> _espiados = {};

  GolpeGame get game => _game;
  bool get isFinished => _game.isFinished;
  DateTime get agora => _agora;

  String get _chave => _game.chaveEstado;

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

  /// Ousadia para blefar (0–1) pelo estilo da personalidade.
  double _ousadia(PartyBot bot) => switch (bot.estilo) {
    'caótica' || 'zoeiro' => 0.85,
    'confiante' || 'competitivo' || 'apressado' => 0.7,
    'engraçada' || 'criativa' || 'misteriosa' => 0.55,
    'poeta' => 0.4,
    _ => 0.3, // observador, detetive, lógico…
  };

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

    final viewHumano = _game.viewFor(humanId, _agora);
    final pendencia = viewHumano['pendencia'] as Map<String, Object?>?;
    switch (_game.fase) {
      case 'explicacao':
        for (final jogador in jogadores) {
          if (jogador.ehBot) agenda(jogador.id, 'confirmar', 1.6, 3.2);
        }
      case 'resultado':
        // Devagar, para a pessoa ler o resultado antes do fim.
        for (final jogador in jogadores) {
          if (jogador.ehBot) agenda(jogador.id, 'confirmar', 4, 4);
        }
      case 'turno':
        final ator = _game.atorId;
        if (ator != null && ator != humanId) {
          agenda(ator, 'agir', 1.8, 2.6);
        }
      case 'janela':
        for (final jogador in jogadores) {
          if (!jogador.ehBot || jogador.id == _game.atorId) continue;
          if (_game.eliminado(jogador.id)) continue;
          // Contestação e depois bloqueio: cada bot responde na
          // sua vez; a fase só fecha quando todos responderem.
          agenda(jogador.id, 'janela', 2.2, 3.6);
        }
      case 'janela_bloqueio':
        // Qualquer outro jogador pode contestar o bloqueio.
        final bloqueio = (viewHumano['bloqueio'] as Map?)
            ?.cast<String, Object?>();
        for (final jogador in jogadores) {
          if (!jogador.ehBot || jogador.id == bloqueio?['jogadorId']) {
            continue;
          }
          if (_game.eliminado(jogador.id)) continue;
          agenda(jogador.id, 'janela_bloqueio', 2.0, 3.2);
        }
      case 'pendencia':
        final dono = pendencia?['jogadorId'] as String?;
        if (dono != null && dono != humanId) {
          agenda(dono, 'pendencia', 1.4, 2.2);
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
      case 'agir':
        _botAgeNoTurno(acao.botId);
      case 'janela':
        _botRespondeJanela(acao.botId);
      case 'janela_bloqueio':
        _botRespondeBloqueio(acao.botId);
      case 'pendencia':
        _botResolvePendencia(acao.botId);
    }
  }

  Map<String, Object?> _viewBot(String botId) => _game.viewFor(botId, _agora);

  List<Map<String, Object?>> _jogadoresDaView(Map<String, Object?> view) => [
    for (final j in view['jogadores'] as List)
      (j as Map).cast<String, Object?>(),
  ];

  /// Carta espiada ainda válida na memória do bot (expira depois
  /// de algumas voltas da mesa).
  String? _papelEspiado(String botId, String alvoId) {
    final visto = _espiados[botId]?[alvoId];
    if (visto == null) return null;
    if (_game.rodada - visto.rodada > jogadores.length * 2) return null;
    return visto.papel;
  }

  /// Quantas cópias do papel o bot já sabe onde estão (reveladas
  /// públicas + a própria mão). Se bate o total de cópias, quem
  /// alega esse papel está blefando com certeza.
  int _copiasConhecidas(Map<String, Object?> view, String papel) {
    var total = 0;
    for (final jogador in _jogadoresDaView(view)) {
      total += (jogador['cartasReveladas'] as List)
          .where((c) => c == papel)
          .length;
    }
    total += (view['minhasCartas'] as List).where((c) => c == papel).length;
    return total;
  }

  /// Chance de o bot contestar uma alegação de [papel] feita por
  /// [aleganteId], pela contagem de cartas e pelo que espiou.
  double _chanceContestar(
    String botId,
    Map<String, Object?> view,
    String aleganteId,
    String papel, {
    required bool mePrejudica,
  }) {
    final bot = _personalidades[botId]!;
    final conhecidas = _copiasConhecidas(view, papel);
    final copias = _game.copiasPorPapel;
    if (conhecidas >= copias) return 1;
    // Espiou o alegante e a carta vista não é o papel alegado:
    // se ele só tem 1 influência, é blefe certo.
    final espiado = _papelEspiado(botId, aleganteId);
    if (espiado != null && espiado != papel) {
      final influencias =
          _jogadoresDaView(view)
                  .firstWhere((j) => j['id'] == aleganteId)['influencias']
              as int;
      if (influencias <= 1) return 1;
    }
    if (espiado == papel) return 0.02;
    // Quanto mais cópias conhecidas, menos provável a alegação.
    var chance = 0.06 + (conhecidas / copias) * 0.45 * bot.habilidade;
    chance += _ousadia(bot) * 0.08;
    if (mePrejudica) chance += 0.18;
    // Bot hábil contesta com critério; bot perdido, no impulso.
    chance *= 0.55 + bot.habilidade * 0.7;
    return chance.clamp(0, 0.92);
  }

  void _botAgeNoTurno(String botId) {
    if (_game.fase != 'turno' || _game.atorId != botId) return;
    final bot = _personalidades[botId]!;
    final view = _viewBot(botId);
    final minhas = [for (final c in view['minhasCartas'] as List) c as String];
    final moedas = _game.moedasDe(botId);
    final ousadia = _ousadia(bot);
    final possiveis = [
      for (final a in view['acoesPossiveis'] as List) a as String,
    ];
    final alvosPorAcao = (view['alvosPorAcao'] as Map).cast<String, Object?>();

    bool pode(String acao) => possiveis.contains(acao);
    bool alega(String papel) =>
        minhas.contains(papel) || _random.nextDouble() < ousadia * 0.55;
    String? alvoPara(String acao, {String evitar = '', bool fraco = false}) {
      final permitidos = [
        for (final id in (alvosPorAcao[acao] as List? ?? const []))
          if (id is String && id != botId) id,
      ];
      if (permitidos.isEmpty) return null;
      // Reaproveita a escolha rica/fraca filtrando pelos permitidos
      // (Reforma: mesma religião não é alvo de ataque).
      String? melhor;
      var melhorNota = -double.infinity;
      for (final j in _jogadoresDaView(view)) {
        final id = j['id'] as String;
        if (!permitidos.contains(id)) continue;
        var nota = (j['moedas'] as int) * 1.0;
        nota += (2 - (j['influencias'] as int)) * (fraco ? 4.0 : 1.6);
        if (evitar.isNotEmpty && _papelEspiado(botId, id) == evitar) {
          nota -= 8;
        }
        nota += _random.nextDouble() * 2.4;
        if (nota > melhorNota) {
          melhorNota = nota;
          melhor = id;
        }
      }
      return melhor;
    }

    void agir(String acao, [String? alvoId]) {
      _game.handleAction(botId, {
        'kind': 'agir',
        'acao': acao,
        'alvoId': ?alvoId,
      }, _agora);
    }

    // Golpe de Estado obrigatório (10+) ou bom negócio.
    if (moedas >= 10) {
      agir('golpe', alvoPara('golpe', fraco: true));
      return;
    }
    if (pode('golpe') && _random.nextDouble() < 0.45 + ousadia * 0.3) {
      agir('golpe', alvoPara('golpe', fraco: true));
      return;
    }
    // Corrupção: sem o Duque/substituto e Asilo cheio, tenta;
    // com ele, só blefa raramente (admitir custa influência).
    if (pode('corrupcao')) {
      final temSubstituto = minhas.contains(config.slotDuque);
      final asilo = view['asilo'] as int? ?? 0;
      if ((!temSubstituto && asilo >= 2 && _random.nextDouble() < 0.7) ||
          (temSubstituto && _random.nextDouble() < ousadia * 0.06)) {
        agir('corrupcao');
        return;
      }
    }
    // Assassinar de verdade (ou blefe raro, custa caro).
    if (pode('assassinar') &&
        minhas.contains('assassino') &&
        _random.nextDouble() < 0.55) {
      agir(
        'assassinar',
        alvoPara('assassinar', evitar: 'condessa', fraco: true),
      );
      return;
    }
    if (pode('assassinar') &&
        !minhas.contains('assassino') &&
        _random.nextDouble() < ousadia * 0.14) {
      agir('assassinar', alvoPara('assassinar', fraco: true));
      return;
    }
    // Extorquir quem tem moeda.
    final alvoExtorsao = alvoPara('extorquir', evitar: 'capitao');
    if (pode('extorquir') &&
        alvoExtorsao != null &&
        _game.moedasDe(alvoExtorsao) >= 2 &&
        alega('capitao') &&
        _random.nextDouble() < (minhas.contains('capitao') ? 0.6 : 0.4)) {
      agir('extorquir', alvoExtorsao);
      return;
    }
    // Slot do Duque/substituto.
    if (pode('taxar')) {
      final conhecidos = _copiasConhecidas(view, 'duque');
      if ((minhas.contains('duque') && _random.nextDouble() < 0.8) ||
          (!minhas.contains('duque') &&
              conhecidos < _game.copiasPorPapel &&
              _random.nextDouble() < ousadia * 0.4)) {
        agir('taxar');
        return;
      }
    }
    if (pode('apostar') && moedas >= 2) {
      if ((minhas.contains('especulador') && _random.nextDouble() < 0.75) ||
          (!minhas.contains('especulador') &&
              _random.nextDouble() < ousadia * 0.25)) {
        agir('apostar');
        return;
      }
    }
    if (pode('cooperar') && alega('burocrata') && _random.nextDouble() < 0.6) {
      // Dá a moeda a quem está mais pobre (ou aliado de religião).
      final candidatos = [
        for (final j in _jogadoresDaView(view))
          if (j['id'] != botId && j['eliminado'] != true) j,
      ]..sort((a, b) => (a['moedas'] as int).compareTo(b['moedas'] as int));
      agir('cooperar', candidatos.first['id'] as String);
      return;
    }
    // Slot do Embaixador/substituto.
    if (pode('examinar') &&
        alega('inquisidor') &&
        _random.nextDouble() < 0.45) {
      final desconhecidos = [
        for (final id in (alvosPorAcao['examinar'] as List? ?? const []))
          if (id is String && id != botId && _papelEspiado(botId, id) == null)
            id,
      ];
      if (desconhecidos.isNotEmpty) {
        agir('examinar', desconhecidos[_random.nextInt(desconhecidos.length)]);
        return;
      }
    }
    if (pode('desordem') && alega('bobo') && _random.nextDouble() < 0.4) {
      agir('desordem', alvoPara('desordem'));
      return;
    }
    if (pode('compartilhar') &&
        alega('socialista') &&
        _random.nextDouble() < 0.5) {
      agir('compartilhar');
      return;
    }
    final valorMao = minhas.fold(0, (soma, c) => soma + golpeValorPapel(c));
    final repetida = minhas.toSet().length < minhas.length;
    for (final troca in ['trocar', 'trocar_inquisidor']) {
      if (!pode(troca)) continue;
      final papel = troca == 'trocar' ? 'embaixador' : 'inquisidor';
      if (alega(papel) &&
          (repetida || valorMao <= 9) &&
          _random.nextDouble() < 0.55) {
        agir(troca);
        return;
      }
    }
    // Conversão: às vezes troca de religião para poder atacar
    // quem está rico na mesma religião, ou converte o rico.
    if (pode('conversao') && _random.nextDouble() < 0.18) {
      if (moedas >= 2 && _random.nextDouble() < 0.5) {
        agir('conversao', alvoPara('golpe'));
      } else {
        agir('conversao', botId);
      }
      return;
    }
    // Ajuda Externa se bloquear parece improvável; senão Renda.
    final bloqueadoresConhecidos = _copiasConhecidas(view, config.slotDuque);
    if (bloqueadoresConhecidos >= _game.copiasPorPapel - 1 ||
        _random.nextDouble() < 0.55) {
      agir('ajuda');
    } else {
      agir('renda');
    }
  }

  void _botRespondeJanela(String botId) {
    if (_game.fase != 'janela' || _game.eliminado(botId)) return;
    final view = _viewBot(botId);
    if (view['jaPassei'] == true) return;
    final bot = _personalidades[botId]!;
    final acao = (view['acaoAtual'] as Map?)?.cast<String, Object?>();
    if (acao == null) return;
    final papelAlegado = acao['papelAlegado'] as String?;
    final souAlvo = acao['alvoId'] == botId;
    final bloquearCom = [
      for (final p in view['possoBloquearCom'] as List) p as String,
    ];
    final minhas = [for (final c in view['minhasCartas'] as List) c as String];

    // Bloquear: com o papel, quase sempre; sem ele, blefe às vezes
    // (mais quando a ação me prejudica de verdade). Na Extorsão dá
    // para alegar Capitão ou o Embaixador/substituto: prefere o
    // que tem de verdade.
    if (bloquearCom.isNotEmpty) {
      final papel = bloquearCom.firstWhere(
        (p) => minhas.contains(p),
        orElse: () => bloquearCom.first,
      );
      final tenho = minhas.contains(papel);
      final chanceBloquear = tenho
          ? 0.92
          : _ousadia(bot) * (souAlvo ? 0.4 : 0.22);
      // Se contestar parece muito melhor, contesta em vez de bloquear.
      final chanceContestar = papelAlegado == null
          ? 0.0
          : _chanceContestar(
              botId,
              view,
              acao['atorId'] as String,
              papelAlegado,
              mePrejudica: souAlvo,
            );
      if (_random.nextDouble() < chanceBloquear && chanceContestar < 0.85) {
        _game.handleAction(botId, {'kind': 'bloquear', 'papel': papel}, _agora);
        return;
      }
    }

    if (view['possoContestar'] == true &&
        papelAlegado == null &&
        acao['tipo'] == 'corrupcao') {
      // Corrupção: contesta se a contagem sugere que ele tem o
      // Duque/substituto (cópias conhecidas poucas = provável).
      final conhecidos = _copiasConhecidas(view, config.slotDuque);
      final chance = conhecidos >= _game.copiasPorPapel
          ? 0.0
          : 0.12 + _ousadia(bot) * 0.25;
      if (_random.nextDouble() < chance) {
        _game.handleAction(botId, {'kind': 'contestar'}, _agora);
        return;
      }
    }
    if (view['possoContestar'] == true && papelAlegado != null) {
      final chance = _chanceContestar(
        botId,
        view,
        acao['atorId'] as String,
        papelAlegado,
        mePrejudica: souAlvo,
      );
      if (_random.nextDouble() < chance) {
        _game.handleAction(botId, {'kind': 'contestar'}, _agora);
        return;
      }
    }
    if (view['possoPassar'] == true) {
      _game.handleAction(botId, {'kind': 'passar'}, _agora);
    }
  }

  void _botRespondeBloqueio(String botId) {
    if (_game.fase != 'janela_bloqueio' || _game.eliminado(botId)) return;
    final view = _viewBot(botId);
    if (view['jaPassei'] == true) return;
    final bloqueio = (view['bloqueio'] as Map?)?.cast<String, Object?>();
    if (bloqueio == null || bloqueio['jogadorId'] == botId) return;
    final souAtor = _game.atorId == botId;
    var chance = _chanceContestar(
      botId,
      view,
      bloqueio['jogadorId'] as String,
      bloqueio['papel'] as String,
      mePrejudica: souAtor,
    );
    if (!souAtor) chance *= 0.45;
    if (_random.nextDouble() < chance) {
      _game.handleAction(botId, {'kind': 'contestar'}, _agora);
    } else {
      _game.handleAction(botId, {'kind': 'passar'}, _agora);
    }
  }

  void _botResolvePendencia(String botId) {
    if (_game.fase != 'pendencia') return;
    final view = _viewBot(botId);
    final pendencia = (view['pendencia'] as Map?)?.cast<String, Object?>();
    if (pendencia == null || pendencia['jogadorId'] != botId) return;
    final minhas = [for (final c in view['minhasCartas'] as List) c as String];
    int piorIndice(List<String> cartas) {
      var pior = 0;
      for (var i = 1; i < cartas.length; i++) {
        int nota(int j) =>
            golpeValorPapel(cartas[j]) -
            (cartas.where((c) => c == cartas[j]).length > 1 ? 2 : 0);
        if (nota(i) < nota(pior)) pior = i;
      }
      return pior;
    }

    switch (pendencia['tipo']) {
      case 'perder_influencia':
        _game.handleAction(botId, {
          'kind': 'perder_influencia',
          'indice': piorIndice(minhas),
        }, _agora);
      case 'trocar_cartas':
        final opcoes = [
          for (final c in view['opcoesTroca'] as List) c as String,
        ];
        final indices = [for (var i = 0; i < opcoes.length; i++) i]
          ..sort((a, b) {
            int nota(int i) =>
                golpeValorPapel(opcoes[i]) * 2 -
                (opcoes.where((c) => c == opcoes[i]).length > 1 ? 3 : 0);
            return nota(b).compareTo(nota(a));
          });
        final manter = indices.take(minhas.length).toList()..sort();
        _game.handleAction(botId, {'kind': 'trocar', 'manter': manter}, _agora);
      case 'examinar_escolher':
        _game.handleAction(botId, {
          'kind': 'examinar_escolher',
          'indice': piorIndice(minhas),
        }, _agora);
      case 'examinar_decidir':
        final examinada = (view['cartaExaminada'] as Map?)
            ?.cast<String, Object?>();
        var forcar = false;
        if (examinada != null) {
          final papel = examinada['papel'] as String;
          (_espiados[botId] ??= {})[examinada['alvoId'] as String] = (
            papel: papel,
            rodada: _game.rodada,
          );
          // Força a troca se a carta vista é forte.
          forcar = golpeValorPapel(papel) >= 8 && _random.nextDouble() < 0.75;
        }
        _game.handleAction(botId, {
          'kind': 'examinar_decidir',
          'forcar': forcar,
        }, _agora);
      case 'desordem_alvo':
        _game.handleAction(botId, {
          'kind': 'desordem_alvo',
          'indice': piorIndice(minhas),
        }, _agora);
      case 'desordem_trocar':
        final opcoes = [
          for (final c in view['opcoesTroca'] as List) c as String,
        ];
        final indices = [for (var i = 0; i < opcoes.length; i++) i]
          ..sort(
            (a, b) =>
                golpeValorPapel(opcoes[b])
                    .compareTo(golpeValorPapel(opcoes[a])),
          );
        final manter = indices.take(minhas.length).toList()..sort();
        final restantes = [
          for (var i = 0; i < opcoes.length; i++)
            if (!manter.contains(i)) i,
        ];
        // Devolve ao alvo a pior das restantes.
        restantes.sort(
          (a, b) =>
              golpeValorPapel(opcoes[a]).compareTo(golpeValorPapel(opcoes[b])),
        );
        _game.handleAction(botId, {
          'kind': 'desordem',
          'manter': manter,
          'devolverAlvo': restantes.first,
        }, _agora);
      case 'compartilhar_escolher':
        // Dá moeda se tem folga; senão entrega a pior carta.
        if (_game.moedasDe(botId) >= 3 || _random.nextDouble() < 0.5) {
          if (_game.moedasDe(botId) >= 1) {
            _game.handleAction(botId, {
              'kind': 'compartilhar_escolher',
              'moeda': true,
            }, _agora);
            return;
          }
        }
        _game.handleAction(botId, {
          'kind': 'compartilhar_escolher',
          'indice': piorIndice(minhas),
        }, _agora);
      case 'compartilhar_juntar':
        _game.handleAction(botId, {
          'kind': 'compartilhar_juntar',
          'indice': piorIndice(minhas),
        }, _agora);
      case 'compartilhar_ficar':
        final bolo = [
          for (final c in view['boloCompartilhar'] as List) c as String,
        ];
        var melhor = 0;
        for (var i = 1; i < bolo.length; i++) {
          if (golpeValorPapel(bolo[i]) > golpeValorPapel(bolo[melhor])) {
            melhor = i;
          }
        }
        _game.handleAction(botId, {
          'kind': 'compartilhar_ficar',
          'indice': melhor,
        }, _agora);
    }
  }
}
