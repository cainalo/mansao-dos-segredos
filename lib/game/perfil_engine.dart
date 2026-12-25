/// Motor puro do **PERFIL** — adivinhar pessoa, lugar, coisa ou
/// ano a partir de dicas reveladas uma a uma, no espírito do
/// clássico de tabuleiro, com banco próprio
/// (`perfil_content.dart`), sem rede e sem Flutter.
///
/// Como uma rodada acontece:
/// 1. **Explicação** — uma tela por rodada, sem relógio; só anda
///    quando todo mundo confirmar que leu.
/// 2. **Dicas** — o leitor da vez vê a carta inteira no celular
///    dele e lê as dicas em voz alta, uma a uma. A cada dica,
///    cada outro jogador pode **palpitar** (escrevendo a
///    resposta) ou **passar** para esperar a próxima dica.
///    Tempo só aqui, respondendo: vencido o prazo, quem não
///    agiu passa automaticamente.
/// 3. **Revelação** — acertou, errou feio ou as dicas acabaram:
///    a carta aparece inteira, com quem acertou e os pontos.
///    Só passa quando todo mundo confirmar.
///
/// Pontuação: acertar na dica N vale `11 - N` pontos (dica 1
/// vale 10, dica 8 vale 3) — quanto menos dicas, mais vale.
/// Palpite errado custa **−2 e tira a pessoa da carta** (não
/// palpita mais nesta rodada): é o risco de chutar cedo. O
/// leitor ganha **+2** quando alguém acerta a carta dele.
/// Vence quem tiver mais pontos ao fim das rodadas; o leitor
/// gira a cada rodada para todo mundo ler.
///
/// Ações (`kind`/`tipo`): `confirmar`, `palpitar` (`palpite`),
/// `passar`, `avancar` (anfitrião, emergência) e `revanche`
/// (anfitrião).
library;

import 'dart:math';

import '../data/perfil_content.dart';
import 'party_common.dart';

/// Configuração da partida (montada pelo anfitrião por etapas).
class PerfilConfig {
  const PerfilConfig({
    this.rodadas = 9,
    this.dicasPorCarta = 20,
    this.segundosResposta = 45,
    this.categorias = const ['pessoa', 'lugar', 'coisa', 'ano'],
    this.dificuldadeMaxima = 3,
  });

  /// Cartas da partida (6, 9 ou 12) — uma por rodada, leitor
  /// girando.
  final int rodadas;

  /// Dicas reveladas por carta (5, 8 ou 10 — o banco traz 8;
  /// acima disso usa todas).
  final int dicasPorCarta;

  /// Tempo de cada dica para palpitar ou passar.
  final int segundosResposta;

  /// Categorias ligadas (ids de [PerfilCategoria]).
  final List<String> categorias;

  /// Teto de dificuldade: 1 só fáceis, 2 até médias, 3 todas.
  final int dificuldadeMaxima;

  PerfilConfig copyWith({
    int? rodadas,
    int? dicasPorCarta,
    int? segundosResposta,
    List<String>? categorias,
    int? dificuldadeMaxima,
  }) => PerfilConfig(
    rodadas: rodadas ?? this.rodadas,
    dicasPorCarta: dicasPorCarta ?? this.dicasPorCarta,
    segundosResposta: segundosResposta ?? this.segundosResposta,
    categorias: categorias ?? this.categorias,
    dificuldadeMaxima: dificuldadeMaxima ?? this.dificuldadeMaxima,
  );

  PerfilConfig sanitized() {
    final validas = [for (final c in PerfilCategoria.values) c.name];
    final limpas = <String>[];
    for (final id in categorias) {
      if (validas.contains(id) && !limpas.contains(id)) limpas.add(id);
    }
    return PerfilConfig(
      rodadas: const [6, 9, 12].contains(rodadas) ? rodadas : 9,
      dicasPorCarta: const [10, 20].contains(dicasPorCarta)
          ? dicasPorCarta
          : 20,
      segundosResposta: segundosResposta.clamp(20, 120),
      categorias: limpas.isEmpty ? validas : limpas,
      dificuldadeMaxima: dificuldadeMaxima.clamp(1, 3),
    );
  }

  Map<String, Object?> toJson() {
    final s = sanitized();
    return {
      'rodadas': s.rodadas,
      'dicasPorCarta': s.dicasPorCarta,
      'segundosResposta': s.segundosResposta,
      'categorias': s.categorias,
      'dificuldadeMaxima': s.dificuldadeMaxima,
    };
  }

  factory PerfilConfig.fromJson(Map<String, Object?> json) {
    int inteiro(String chave, int padrao) =>
        json[chave] is num ? (json[chave] as num).round() : padrao;
    return PerfilConfig(
      rodadas: inteiro('rodadas', 9),
      dicasPorCarta: inteiro('dicasPorCarta', 20),
      segundosResposta: inteiro('segundosResposta', 45),
      categorias: json['categorias'] is List
          ? [
              for (final c in json['categorias'] as List)
                if (c is String) c,
            ]
          : const PerfilConfig().categorias,
      dificuldadeMaxima: inteiro('dificuldadeMaxima', 3),
    ).sanitized();
  }
}

/// A partida de PERFIL em andamento.
class PerfilGame {
  PerfilGame({
    PerfilConfig config = const PerfilConfig(),
    required this.jogadores,
    required this.hostId,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed);

  final PerfilConfig config;
  final List<PartyJogador> jogadores;
  final String hostId;
  final Random _random;

  /// `aguardando`, `explicacao`, `dicas`, `revelacao` ou `fim`.
  String fase = 'aguardando';
  int rodada = 1;

  /// Dica atual (1-based) dentro da carta.
  int dicaAtual = 0;

  List<String> _ordem = [];
  int _indiceLeitor = 0;
  List<PerfilCarta> _baralho = [];
  PerfilCarta? _carta;

  /// Quem já agiu na dica atual (palpitou ou passou).
  final Set<String> _agiram = {};

  /// Quem errou palpite nesta carta e está fora dela.
  final Set<String> _foraDaCarta = {};

  /// Palpites errados da carta: jogadorId -> texto (revelados só
  /// na revelação, para não entregar a resposta a ninguém).
  final Map<String, String> _palpitesErrados = {};

  String? _acertadorId;
  int _dicaDoAcerto = 0;
  final Set<String> _confirmados = {};
  Map<String, int> _pontosRodada = {};
  DateTime? _prazo;

  bool get isFinished => fase == 'fim';
  bool get isStarted => fase != 'aguardando';

  String? get leitorId =>
      _ordem.isEmpty ? null : _ordem[_indiceLeitor % _ordem.length];
  PerfilCarta? get cartaAtual => _carta;
  String? get acertadorId => _acertadorId;
  int get dicaDoAcerto => _dicaDoAcerto;
  List<String> get confirmados => _confirmados.toList();
  Map<String, int> get pontosRodada => Map.unmodifiable(_pontosRodada);
  Set<String> get foraDaCarta => Set.unmodifiable(_foraDaCarta);

  /// Quantas dicas esta carta revela nesta partida.
  int get totalDicas {
    final carta = _carta;
    if (carta == null) return config.dicasPorCarta;
    return min(config.dicasPorCarta, carta.dicas.length);
  }

  /// Pontos de acertar na dica [dica] (1-based).
  static int pontosDaDica(int dica) => 11 - dica;

  PartyJogador? _jogador(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  PartyJogador? get leitor {
    final id = leitorId;
    return id == null ? null : _jogador(id);
  }

  void start(DateTime agora) {
    for (final jogador in jogadores) {
      jogador.pontos = 0;
    }
    _ordem = [for (final j in jogadores) j.id]..shuffle(_random);
    _indiceLeitor = 0;
    rodada = 1;
    _novoBaralho();
    _comecarRodada();
  }

  void _novoBaralho() {
    _baralho = [
      for (final carta in perfilCartas)
        if (config.categorias.contains(carta.categoria.name) &&
            carta.dificuldade.nivel <= config.dificuldadeMaxima)
          carta,
    ]..shuffle(_random);
    if (_baralho.isEmpty) _baralho = [...perfilCartas]..shuffle(_random);
  }

  PerfilCarta _comprar() {
    if (_baralho.isEmpty) _novoBaralho();
    return _baralho.removeLast();
  }

  void _comecarRodada() {
    fase = 'explicacao';
    _carta = _comprar();
    dicaAtual = 0;
    _agiram.clear();
    _foraDaCarta.clear();
    _palpitesErrados.clear();
    _acertadorId = null;
    _dicaDoAcerto = 0;
    _confirmados.clear();
    _pontosRodada = {};
    _prazo = null;
  }

  void _abrirDica(DateTime agora) {
    fase = 'dicas';
    dicaAtual++;
    _agiram.clear();
    _prazo = agora.add(Duration(seconds: config.segundosResposta));
    // Se todo mundo já está fora da carta, revela direto.
    if (_adivinhadoresAtivos().isEmpty) _revelar();
  }

  /// Quem ainda pode palpitar nesta carta (conectado, não é o
  /// leitor, não errou antes).
  List<PartyJogador> _adivinhadoresAtivos() => [
    for (final j in jogadores)
      if (j.conectado && j.id != leitorId && !_foraDaCarta.contains(j.id)) j,
  ];

  int secondsLeft(DateTime agora) {
    final prazo = _prazo;
    if (prazo == null) return 0;
    final resto = prazo.difference(agora).inSeconds;
    return resto < 0 ? 0 : resto;
  }

  /// Prazo da dica vencido: quem não agiu passa sozinho e a
  /// próxima dica abre (ou a carta se revela). Devolve se mudou.
  bool tick(DateTime agora) {
    final prazo = _prazo;
    if (prazo == null || fase != 'dicas' || agora.isBefore(prazo)) {
      return false;
    }
    _fecharDica(agora);
    return true;
  }

  void _fecharDica(DateTime agora) {
    if (_acertadorId != null || dicaAtual >= totalDicas) {
      _revelar();
    } else {
      _abrirDica(agora);
    }
  }

  bool setConnected(String playerId, bool connected, DateTime agora) {
    final jogador = _jogador(playerId);
    if (jogador == null || jogador.conectado == connected) return false;
    jogador.conectado = connected;
    if (!connected) {
      // Leitor caiu no meio da carta: a rodada pula sem travar.
      if ((fase == 'dicas' || fase == 'explicacao') && playerId == leitorId) {
        _proximaRodadaOuFim();
        return true;
      }
      _talvezAvancar(agora);
    }
    return true;
  }

  void _talvezAvancar(DateTime agora) {
    switch (fase) {
      case 'explicacao':
        if (partyTodosConfirmaram(jogadores, _confirmados)) {
          _abrirDica(agora);
        }
      case 'dicas':
        final ativos = _adivinhadoresAtivos();
        if (ativos.every((j) => _agiram.contains(j.id))) {
          _fecharDica(agora);
        }
      case 'revelacao':
        if (partyTodosConfirmaram(jogadores, _confirmados)) {
          _proximaRodadaOuFim();
        }
      default:
        break;
    }
  }

  void _revelar() {
    fase = 'revelacao';
    _prazo = null;
    _confirmados.clear();
    _pontosRodada = {for (final j in jogadores) j.id: 0};
    // Errar custa −2 (já registrado no ato, aplicado aqui para o
    // placar da rodada fechar com a revelação).
    for (final id in _palpitesErrados.keys) {
      _pontosRodada[id] = (_pontosRodada[id] ?? 0) - 2;
    }
    final acertador = _acertadorId;
    if (acertador != null) {
      _pontosRodada[acertador] =
          (_pontosRodada[acertador] ?? 0) + pontosDaDica(_dicaDoAcerto);
      final leitor = leitorId;
      if (leitor != null) {
        _pontosRodada[leitor] = (_pontosRodada[leitor] ?? 0) + 2;
      }
    }
    for (final jogador in jogadores) {
      jogador.pontos += _pontosRodada[jogador.id] ?? 0;
    }
  }

  void _proximaRodadaOuFim() {
    if (rodada >= config.rodadas) {
      fase = 'fim';
      _prazo = null;
      return;
    }
    rodada++;
    _indiceLeitor = (_indiceLeitor + 1) % _ordem.length;
    var guard = 0;
    while (guard++ < _ordem.length &&
        _jogador(leitorId ?? '')?.conectado == false &&
        jogadores.any((j) => j.conectado)) {
      _indiceLeitor = (_indiceLeitor + 1) % _ordem.length;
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
      case 'palpitar':
        if (fase != 'dicas') return 'Não é hora de palpitar.';
        if (playerId == leitorId) return 'O leitor não palpita.';
        if (_foraDaCarta.contains(playerId)) {
          return 'Você errou e está fora desta carta.';
        }
        if (_agiram.contains(playerId)) {
          return 'Você já agiu nesta dica — enviou, travou.';
        }
        final palpite =
            (action['palpite'] is String ? action['palpite'] as String : '')
                .trim();
        if (palpite.isEmpty) return 'Escreva o palpite.';
        if (palpite.length > 60) {
          return 'Palpite muito longo (máximo 60 letras).';
        }
        _agiram.add(playerId);
        final carta = _carta;
        if (carta != null && perfilPalpiteCorreto(carta, palpite)) {
          _acertadorId = playerId;
          _dicaDoAcerto = dicaAtual;
          _revelar();
        } else {
          _foraDaCarta.add(playerId);
          _palpitesErrados[playerId] = palpite;
          _talvezAvancar(agora);
        }
        return null;
      case 'passar':
        if (fase != 'dicas') return 'Não é hora de passar.';
        if (playerId == leitorId) return 'O leitor não passa.';
        if (_foraDaCarta.contains(playerId)) {
          return 'Você está fora desta carta.';
        }
        if (_agiram.contains(playerId)) {
          return 'Você já agiu nesta dica — enviou, travou.';
        }
        _agiram.add(playerId);
        _talvezAvancar(agora);
        return null;
      case 'avancar':
        if (playerId != hostId) return 'Só o anfitrião pode avançar.';
        switch (fase) {
          case 'explicacao':
            _abrirDica(agora);
          case 'dicas':
            _fecharDica(agora);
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

  /// Visão secreta de um jogador: o leitor vê a carta inteira;
  /// os outros veem categoria e as dicas já reveladas — a
  /// resposta só aparece na revelação.
  Map<String, Object?> viewFor(String playerId, DateTime agora) {
    final souLeitor = playerId == leitorId;
    final revelando = fase == 'revelacao' || fase == 'fim';
    final carta = _carta;
    final dicasVisiveis = fase == 'explicacao'
        ? 0
        : (revelando ? totalDicas : dicaAtual);
    return {
      'gameId': 'perfil',
      'fase': fase,
      'meuId': playerId,
      'isHost': playerId == hostId,
      'rodada': rodada,
      'totalRodadas': config.rodadas,
      'leitorId': leitorId,
      'leitorNome': leitor?.nome ?? '',
      'souLeitor': souLeitor,
      'categoria': carta?.categoria.name ?? '',
      'categoriaRotulo': carta?.categoria.rotulo ?? '',
      'dificuldade': carta?.dificuldade.name ?? '',
      'dificuldadeRotulo': carta?.dificuldade.rotulo ?? '',
      'imagem': carta == null
          ? ''
          : 'assets/images/perfil/${carta.categoria.name}.webp',
      'dicaAtual': dicaAtual,
      'totalDicas': totalDicas,
      'dicas': [
        if (carta != null)
          for (var i = 0; i < dicasVisiveis && i < carta.dicas.length; i++)
            carta.dicas[i],
      ],
      'pontosSeAcertarAgora': pontosDaDica(max(1, dicaAtual)),
      'jaAgi': _agiram.contains(playerId),
      'estouFora': _foraDaCarta.contains(playerId),
      'quemAgiu': _agiram.toList(),
      'foraDaCarta': _foraDaCarta.toList(),
      // Segredo: resposta e carta completa só para o leitor ou
      // depois da revelação.
      if (souLeitor || revelando) 'resposta': carta?.resposta ?? '',
      if (souLeitor) 'todasDicas': carta?.dicas ?? const <String>[],
      if (revelando) 'acertadorId': _acertadorId,
      if (revelando) 'acertadorNome': _jogador(_acertadorId ?? '')?.nome ?? '',
      if (revelando) 'dicaDoAcerto': _dicaDoAcerto,
      if (revelando)
        'palpitesErrados': [
          for (final entrada in _palpitesErrados.entries)
            {
              'jogadorId': entrada.key,
              'nome': _jogador(entrada.key)?.nome ?? '',
              'palpite': entrada.value,
            },
        ],
      'jogadores': [for (final j in jogadores) j.toJson()],
      'placar': partyPlacar(jogadores, pontosRodada: _pontosRodada),
      'confirmados': confirmados,
      'euConfirmei': _confirmados.contains(playerId),
      'segundosRestantes': secondsLeft(agora),
      'tempoDaFase': _prazo == null ? 0 : config.segundosResposta,
      'configuracao': config.toJson(),
    };
  }
}
