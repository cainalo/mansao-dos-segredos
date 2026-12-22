/// Motor puro do **DEVANEIO** (dica, carta e sonho) — jogo de
/// cartas ilustradas inspirado no clássico de dica e adivinhação,
/// com baralho procedural próprio (ver `devaneio_content.dart`),
/// sem rede e sem Flutter.
///
/// Como uma rodada acontece:
/// 1. **Explicação** — uma tela por rodada, sem relógio; a rodada
///    só anda quando todo mundo confirmar que leu.
/// 2. **Dica** — o narrador da vez escolhe uma carta da mão e dá
///    uma dica (palavra ou frase). Tempo só aqui, respondendo.
/// 3. **Escolha** — cada outro jogador escolhe da própria mão a
///    carta que melhor combina com a dica. Enviou, travou.
/// 4. **Votação** — as cartas vão para a mesa embaralhadas, sem
///    dono; cada um (menos o narrador) vota na que acha ser a do
///    narrador. Não pode votar na própria. Celular deitado.
/// 5. **Revelação** — donos, votos e pontos aparecem; só passa
///    quando todo mundo confirmar.
///
/// Pontuação clássica adaptada: se **todo mundo** ou **ninguém**
/// achar a carta do narrador, ele não pontua e os outros ganham
/// 2; senão, narrador e quem acertou ganham 3. Cada voto recebido
/// na sua carta isca vale +1. Vence quem chegar à meta (ou tiver
/// mais pontos ao fim das rodadas).
///
/// Ações (`kind`/`tipo`): `confirmar`, `dar_dica` (`cartaId`,
/// `dica`), `escolher_carta` (`cartaId`), `votar` (`cartaId`),
/// `avancar` (anfitrião, emergência) e `revanche` (anfitrião).
library;

import 'dart:math';

import '../data/devaneio_content.dart';
import 'party_common.dart';

/// Configuração da partida (montada pelo anfitrião por etapas).
class DevaneioConfig {
  const DevaneioConfig({
    this.metaPontos = 30,
    this.rodadasMaximas = 12,
    this.segundosResposta = 60,
    this.tamanhoMao = 6,
    this.mundos = const ['ceu', 'mar', 'floresta', 'deserto', 'cidade', 'gelo'],
    this.modoDica = 'livre',
  });

  /// Pontos para vencer (20, 30 ou 40).
  final int metaPontos;

  /// Teto de rodadas (8, 12 ou 16) — se ninguém bater a meta,
  /// vence quem tiver mais pontos.
  final int rodadasMaximas;

  /// Tempo de cada etapa de responder (dica, escolha, votação).
  final int segundosResposta;

  /// Cartas na mão de cada jogador (5, 6 ou 7).
  final int tamanhoMao;

  /// Mundos ligados do baralho (ids de [devaneioMundos]).
  final List<String> mundos;

  /// `livre`, `uma_palavra` ou `frase` (pelo menos 3 palavras).
  final String modoDica;

  DevaneioConfig copyWith({
    int? metaPontos,
    int? rodadasMaximas,
    int? segundosResposta,
    int? tamanhoMao,
    List<String>? mundos,
    String? modoDica,
  }) => DevaneioConfig(
    metaPontos: metaPontos ?? this.metaPontos,
    rodadasMaximas: rodadasMaximas ?? this.rodadasMaximas,
    segundosResposta: segundosResposta ?? this.segundosResposta,
    tamanhoMao: tamanhoMao ?? this.tamanhoMao,
    mundos: mundos ?? this.mundos,
    modoDica: modoDica ?? this.modoDica,
  );

  DevaneioConfig sanitized() {
    final mundosLimpos = <String>[];
    for (final id in mundos) {
      if (devaneioMundoValido(id) && !mundosLimpos.contains(id)) {
        mundosLimpos.add(id);
      }
    }
    return DevaneioConfig(
      metaPontos: const [20, 30, 40].contains(metaPontos) ? metaPontos : 30,
      rodadasMaximas: rodadasMaximas.clamp(4, 24),
      segundosResposta: segundosResposta.clamp(20, 180),
      tamanhoMao: tamanhoMao.clamp(4, 7),
      mundos: mundosLimpos.isEmpty
          ? [for (final m in devaneioMundos) m.id]
          : mundosLimpos,
      modoDica: const ['livre', 'uma_palavra', 'frase'].contains(modoDica)
          ? modoDica
          : 'livre',
    );
  }

  Map<String, Object?> toJson() {
    final s = sanitized();
    return {
      'metaPontos': s.metaPontos,
      'rodadasMaximas': s.rodadasMaximas,
      'segundosResposta': s.segundosResposta,
      'tamanhoMao': s.tamanhoMao,
      'mundos': s.mundos,
      'modoDica': s.modoDica,
    };
  }

  factory DevaneioConfig.fromJson(Map<String, Object?> json) {
    int inteiro(String chave, int padrao) =>
        json[chave] is num ? (json[chave] as num).round() : padrao;
    return DevaneioConfig(
      metaPontos: inteiro('metaPontos', 30),
      rodadasMaximas: inteiro('rodadasMaximas', 12),
      segundosResposta: inteiro('segundosResposta', 60),
      tamanhoMao: inteiro('tamanhoMao', 6),
      mundos: json['mundos'] is List
          ? [
              for (final m in json['mundos'] as List)
                if (m is String) m,
            ]
          : const DevaneioConfig().mundos,
      modoDica: json['modoDica'] is String
          ? json['modoDica'] as String
          : 'livre',
    ).sanitized();
  }
}

/// A partida de DEVANEIO em andamento.
class DevaneioGame {
  DevaneioGame({
    DevaneioConfig config = const DevaneioConfig(),
    required this.jogadores,
    required this.hostId,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed);

  final DevaneioConfig config;
  final List<PartyJogador> jogadores;
  final String hostId;
  final Random _random;

  /// `aguardando`, `explicacao`, `dica`, `escolha`, `votacao`,
  /// `revelacao` ou `fim`.
  String fase = 'aguardando';
  int rodada = 1;

  List<String> _ordem = [];
  int _indiceNarrador = 0;
  final Map<String, List<int>> _maos = {};
  List<int> _baralho = [];
  final List<int> _descarte = [];

  int? _cartaNarradorId;
  String _dica = '';
  final Map<String, int> _escolhas = {}; // jogadorId -> cartaId
  List<int> _mesa = []; // cartaIds embaralhados
  final Map<String, int> _votos = {}; // jogadorId -> cartaId
  final Set<String> _confirmados = {};
  Map<String, int> _pontosRodada = {};
  String _resultadoTipo = ''; // todos | ninguem | alguns
  DateTime? _prazo;

  bool get isFinished => fase == 'fim';
  bool get isStarted => fase != 'aguardando';

  String? get narradorId =>
      _ordem.isEmpty ? null : _ordem[_indiceNarrador % _ordem.length];
  String get dicaAtual => _dica;
  int? get cartaNarradorId => _cartaNarradorId;
  List<String> get confirmados => _confirmados.toList();
  Map<String, int> get pontosRodada => Map.unmodifiable(_pontosRodada);
  String get resultadoTipo => _resultadoTipo;

  PartyJogador? _jogador(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  PartyJogador? get narrador {
    final id = narradorId;
    return id == null ? null : _jogador(id);
  }

  /// Mão de um jogador (uso interno/solo; a visão só entrega a
  /// mão do próprio dono).
  List<DevaneioCarta> maoDe(String jogadorId) => [
    for (final id in _maos[jogadorId] ?? const <int>[])
      if (devaneioCartaPorId(id) != null) devaneioCartaPorId(id)!,
  ];

  /// Cartas na mesa, na ordem embaralhada (uso interno/solo).
  List<DevaneioCarta> get mesaCartas => [
    for (final id in _mesa)
      if (devaneioCartaPorId(id) != null) devaneioCartaPorId(id)!,
  ];

  /// Dono de uma carta da mesa (uso interno; a visão só revela na
  /// revelação).
  String? donoDaCarta(int cartaId) {
    if (cartaId == _cartaNarradorId) return narradorId;
    for (final entrada in _escolhas.entries) {
      if (entrada.value == cartaId) return entrada.key;
    }
    return null;
  }

  int? escolhaDe(String jogadorId) =>
      jogadorId == narradorId ? _cartaNarradorId : _escolhas[jogadorId];

  int? votoDe(String jogadorId) => _votos[jogadorId];

  void start(DateTime agora) {
    for (final jogador in jogadores) {
      jogador.pontos = 0;
    }
    _ordem = [for (final j in jogadores) j.id]..shuffle(_random);
    _indiceNarrador = 0;
    rodada = 1;
    _novoBaralho();
    _maos.clear();
    for (final jogador in jogadores) {
      _maos[jogador.id] = [
        for (var i = 0; i < config.tamanhoMao; i++) _comprar(),
      ];
    }
    _comecarRodada();
  }

  void _novoBaralho() {
    _baralho = [
      for (final carta in devaneioBaralho)
        if (config.mundos.contains(carta.mundo)) carta.id,
    ]..shuffle(_random);
    _descarte.clear();
  }

  int _comprar() {
    if (_baralho.isEmpty) {
      // Reembaralha o descarte (as cartas em jogo ficam fora).
      _baralho = [..._descarte]..shuffle(_random);
      _descarte.clear();
      if (_baralho.isEmpty) _novoBaralho();
    }
    return _baralho.removeLast();
  }

  void _comecarRodada() {
    fase = 'explicacao';
    _cartaNarradorId = null;
    _dica = '';
    _escolhas.clear();
    _mesa = [];
    _votos.clear();
    _confirmados.clear();
    _pontosRodada = {};
    _resultadoTipo = '';
    _prazo = null;
  }

  void _abrirEtapa(String novaFase, DateTime agora) {
    fase = novaFase;
    _confirmados.clear();
    _prazo = agora.add(Duration(seconds: config.segundosResposta));
  }

  int secondsLeft(DateTime agora) {
    final prazo = _prazo;
    if (prazo == null) return 0;
    final resto = prazo.difference(agora).inSeconds;
    return resto < 0 ? 0 : resto;
  }

  /// Avança o relógio: etapa de responder vencida se resolve
  /// sozinha (dica automática, carta automática, voto automático)
  /// para ninguém travar a turma. Devolve se algo mudou.
  bool tick(DateTime agora) {
    final prazo = _prazo;
    if (prazo == null || agora.isBefore(prazo)) return false;
    switch (fase) {
      case 'dica':
        _dicaAutomatica(agora);
        return true;
      case 'escolha':
        for (final jogador in jogadores) {
          if (jogador.id == narradorId || _escolhas.containsKey(jogador.id)) {
            continue;
          }
          _escolherAutomatico(jogador.id);
        }
        _abrirVotacao(agora);
        return true;
      case 'votacao':
        for (final jogador in jogadores) {
          if (jogador.id == narradorId || _votos.containsKey(jogador.id)) {
            continue;
          }
          _votarAutomatico(jogador.id);
        }
        _revelar();
        return true;
      default:
        return false;
    }
  }

  void _dicaAutomatica(DateTime agora) {
    final narrador = narradorId;
    if (narrador == null) return;
    final mao = _maos[narrador] ?? const <int>[];
    if (mao.isEmpty) return;
    final cartaId = mao[_random.nextInt(mao.length)];
    final carta = devaneioCartaPorId(cartaId);
    final dicas = devaneioDicasEtiqueta[carta?.clima] ?? const ['Um sonho'];
    _registrarDica(cartaId, dicas[_random.nextInt(dicas.length)], agora);
  }

  void _escolherAutomatico(String jogadorId) {
    final mao = _maos[jogadorId] ?? const <int>[];
    if (mao.isEmpty) return;
    _escolhas[jogadorId] = mao[_random.nextInt(mao.length)];
  }

  void _votarAutomatico(String jogadorId) {
    final minha = _escolhas[jogadorId];
    final opcoes = [
      for (final id in _mesa)
        if (id != minha) id,
    ];
    if (opcoes.isEmpty) return;
    _votos[jogadorId] = opcoes[_random.nextInt(opcoes.length)];
  }

  bool setConnected(String playerId, bool connected, DateTime agora) {
    final jogador = _jogador(playerId);
    if (jogador == null || jogador.conectado == connected) return false;
    jogador.conectado = connected;
    if (!connected) {
      // Narrador caiu antes da dica: a rodada pula sem travar.
      if (fase == 'dica' && playerId == narradorId) {
        _proximaRodadaOuFim();
        return true;
      }
      _talvezAvancar(agora);
    }
    return true;
  }

  /// Depois de uma ação/desconexão, a etapa anda se todo mundo
  /// (conectado) já fez a parte dele.
  void _talvezAvancar(DateTime agora) {
    switch (fase) {
      case 'explicacao':
      case 'revelacao':
        if (partyTodosConfirmaram(jogadores, _confirmados)) {
          if (fase == 'explicacao') {
            _abrirEtapa('dica', agora);
          } else {
            _proximaRodadaOuFim();
          }
        }
      case 'escolha':
        final faltam = jogadores.where(
          (j) =>
              j.conectado && j.id != narradorId && !_escolhas.containsKey(j.id),
        );
        if (faltam.isEmpty) _abrirVotacao(agora);
      case 'votacao':
        final faltam = jogadores.where(
          (j) => j.conectado && j.id != narradorId && !_votos.containsKey(j.id),
        );
        if (faltam.isEmpty) _revelar();
      default:
        break;
    }
  }

  void _registrarDica(int cartaId, String dica, DateTime agora) {
    _cartaNarradorId = cartaId;
    _dica = dica.trim();
    _abrirEtapa('escolha', agora);
  }

  void _abrirVotacao(DateTime agora) {
    _mesa = [
      ?_cartaNarradorId,
      ..._escolhas.values,
    ]..shuffle(_random);
    _abrirEtapa('votacao', agora);
  }

  void _revelar() {
    fase = 'revelacao';
    _prazo = null;
    _confirmados.clear();
    _pontosRodada = {for (final j in jogadores) j.id: 0};
    final votantes = [
      for (final j in jogadores)
        if (j.id != narradorId && _votos.containsKey(j.id)) j.id,
    ];
    final acertaram = [
      for (final id in votantes)
        if (_votos[id] == _cartaNarradorId) id,
    ];
    if (acertaram.isEmpty || acertaram.length == votantes.length) {
      _resultadoTipo = acertaram.isEmpty ? 'ninguem' : 'todos';
      for (final id in votantes) {
        _pontosRodada[id] = (_pontosRodada[id] ?? 0) + 2;
      }
    } else {
      _resultadoTipo = 'alguns';
      final narrador = narradorId;
      if (narrador != null) {
        _pontosRodada[narrador] = (_pontosRodada[narrador] ?? 0) + 3;
      }
      for (final id in acertaram) {
        _pontosRodada[id] = (_pontosRodada[id] ?? 0) + 3;
      }
    }
    // Voto na carta isca: +1 para o dono (narrador não ganha isca).
    for (final voto in _votos.entries) {
      final dono = donoDaCarta(voto.value);
      if (dono != null && dono != narradorId && dono != voto.key) {
        _pontosRodada[dono] = (_pontosRodada[dono] ?? 0) + 1;
      }
    }
    for (final jogador in jogadores) {
      jogador.pontos += _pontosRodada[jogador.id] ?? 0;
    }
  }

  void _proximaRodadaOuFim() {
    // Cartas jogadas vão para o descarte e cada um repõe a mão.
    final jogadas = <int>{
      ?_cartaNarradorId,
      ..._escolhas.values,
    };
    for (final entrada in _maos.entries) {
      final mao = entrada.value;
      mao.removeWhere(jogadas.contains);
      while (mao.length < config.tamanhoMao) {
        mao.add(_comprar());
      }
    }
    _descarte.addAll(jogadas);
    final alguemNaMeta = jogadores.any((j) => j.pontos >= config.metaPontos);
    if (alguemNaMeta || rodada >= config.rodadasMaximas) {
      fase = 'fim';
      _prazo = null;
      return;
    }
    rodada++;
    _indiceNarrador = (_indiceNarrador + 1) % _ordem.length;
    // Narrador desconectado não segura a fila: pula para o próximo
    // conectado (se houver).
    var guard = 0;
    while (guard++ < _ordem.length &&
        _jogador(narradorId ?? '')?.conectado == false &&
        jogadores.any((j) => j.conectado)) {
      _indiceNarrador = (_indiceNarrador + 1) % _ordem.length;
    }
    _comecarRodada();
  }

  /// Trata uma ação de rede/solo. Devolve o motivo em pt-BR se
  /// recusar; `null` se aceitou.
  String? handleAction(
    String playerId,
    Map<String, Object?> action,
    DateTime agora,
  ) {
    final tipo = action['kind'] is String
        ? action['kind'] as String
        : (action['tipo'] is String ? action['tipo'] as String : '');
    final jogador = _jogador(playerId);
    if (jogador == null) return 'Jogador desconhecido.';
    switch (tipo) {
      case 'confirmar':
        if (fase != 'explicacao' && fase != 'revelacao') {
          return 'Não é hora de confirmar.';
        }
        _confirmados.add(playerId);
        _talvezAvancar(agora);
        return null;
      case 'dar_dica':
        if (fase != 'dica') return 'Não é hora da dica.';
        if (playerId != narradorId) return 'Só o narrador dá a dica.';
        final cartaId = action['cartaId'] is num
            ? (action['cartaId'] as num).round()
            : -1;
        if (!(_maos[playerId] ?? const <int>[]).contains(cartaId)) {
          return 'Essa carta não está na sua mão.';
        }
        final dica = (action['dica'] is String ? action['dica'] as String : '')
            .trim();
        if (dica.isEmpty) return 'Escreva a dica.';
        if (dica.length > 80) return 'Dica muito longa (máximo 80 letras).';
        final palavras = dica.split(RegExp(r'\s+')).length;
        if (config.modoDica == 'uma_palavra' && palavras > 1) {
          return 'Neste modo a dica é uma palavra só.';
        }
        if (config.modoDica == 'frase' && palavras < 3) {
          return 'Neste modo a dica é uma frase (3 palavras ou mais).';
        }
        _registrarDica(cartaId, dica, agora);
        return null;
      case 'escolher_carta':
        if (fase != 'escolha') return 'Não é hora de escolher carta.';
        if (playerId == narradorId) {
          return 'O narrador já colocou a carta dele.';
        }
        if (_escolhas.containsKey(playerId)) {
          return 'Você já enviou sua carta — enviou, travou.';
        }
        final cartaId = action['cartaId'] is num
            ? (action['cartaId'] as num).round()
            : -1;
        if (!(_maos[playerId] ?? const <int>[]).contains(cartaId)) {
          return 'Essa carta não está na sua mão.';
        }
        _escolhas[playerId] = cartaId;
        _talvezAvancar(agora);
        return null;
      case 'votar':
        if (fase != 'votacao') return 'Não é hora de votar.';
        if (playerId == narradorId) return 'O narrador não vota.';
        if (_votos.containsKey(playerId)) {
          return 'Você já votou — enviou, travou.';
        }
        final cartaId = action['cartaId'] is num
            ? (action['cartaId'] as num).round()
            : -1;
        if (!_mesa.contains(cartaId)) return 'Essa carta não está na mesa.';
        if (_escolhas[playerId] == cartaId) {
          return 'Não vale votar na própria carta.';
        }
        _votos[playerId] = cartaId;
        _talvezAvancar(agora);
        return null;
      case 'avancar':
        if (playerId != hostId) return 'Só o anfitrião pode avançar.';
        // Emergência do anfitrião: resolve a etapa atual.
        switch (fase) {
          case 'explicacao':
            _abrirEtapa('dica', agora);
          case 'dica':
            _dicaAutomatica(agora);
          case 'escolha':
            for (final j in jogadores) {
              if (j.id != narradorId && !_escolhas.containsKey(j.id)) {
                _escolherAutomatico(j.id);
              }
            }
            _abrirVotacao(agora);
          case 'votacao':
            for (final j in jogadores) {
              if (j.id != narradorId && !_votos.containsKey(j.id)) {
                _votarAutomatico(j.id);
              }
            }
            _revelar();
          case 'revelacao':
            _proximaRodadaOuFim();
          default:
            return 'Nada para avançar agora.';
        }
        return null;
      case 'revanche':
      case 'jogar_de_novo':
        if (playerId != hostId) return 'Só o anfitrião pede revanche.';
        if (fase != 'fim') return 'A partida ainda não acabou.';
        start(agora);
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }

  /// Visão secreta de um jogador: só a própria mão, a mesa sem
  /// donos até a revelação e nenhum voto alheio antes da hora.
  Map<String, Object?> viewFor(String playerId, DateTime agora) {
    final souNarrador = playerId == narradorId;
    final revelando = fase == 'revelacao' || fase == 'fim';
    return {
      'gameId': 'devaneio',
      'fase': fase,
      'meuId': playerId,
      'isHost': playerId == hostId,
      'rodada': rodada,
      'totalRodadas': config.rodadasMaximas,
      'metaPontos': config.metaPontos,
      'narradorId': narradorId,
      'narradorNome': narrador?.nome ?? '',
      'souNarrador': souNarrador,
      'dica': fase == 'dica' || fase == 'explicacao' ? '' : _dica,
      'minhaMao': [for (final carta in maoDe(playerId)) carta.toJson()],
      'minhaCartaId': escolhaDe(playerId),
      'jaEscolhi':
          _escolhas.containsKey(playerId) ||
          souNarrador && _cartaNarradorId != null,
      'quemEscolheu': _escolhas.keys.toList(),
      'mesa': [
        for (final carta in mesaCartas)
          {
            'carta': carta.toJson(),
            if (revelando) 'donoId': donoDaCarta(carta.id),
            if (revelando)
              'donoNome': _jogador(donoDaCarta(carta.id) ?? '')?.nome ?? '',
            if (revelando) 'ehDoNarrador': carta.id == _cartaNarradorId,
            if (revelando)
              'votos': [
                for (final voto in _votos.entries)
                  if (voto.value == carta.id) voto.key,
              ],
          },
      ],
      'meuVoto': _votos[playerId],
      'quemVotou': _votos.keys.toList(),
      'jogadores': [for (final j in jogadores) j.toJson()],
      'placar': partyPlacar(jogadores, pontosRodada: _pontosRodada),
      'confirmados': confirmados,
      'euConfirmei': _confirmados.contains(playerId),
      'segundosRestantes': secondsLeft(agora),
      'tempoDaFase': _prazo == null ? 0 : config.segundosResposta,
      'configuracao': config.toJson(),
      'resultadoTipo': revelando ? _resultadoTipo : '',
      'cartaNarradorId': revelando ? _cartaNarradorId : null,
    };
  }
}
