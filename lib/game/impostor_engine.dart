/// Motor puro do **Impostor**: palavra secreta, um (ou dois)
/// impostores que não sabem qual é, pistas de uma palavra, discussão,
/// votação e o chute final de quem foi pego.
///
/// Regras da casa (Cainã, 2026-12-17): **tempo só na hora de
/// responder** — dar a pista e chutar a palavra têm relógio;
/// discussão, revelação e placar avançam quando todo mundo confirma,
/// sem relógio empurrando. Enviar pista/voto/chute trava. Quem
/// desconecta não trava a partida. A explicação da rodada pausa o
/// relógio (`cena_aberta`/`cena_fechada`) até a pessoa terminar de ler.
///
/// Pontos: votou num impostor +100; impostor que escapou +200;
/// impostor pego que acerta a palavra no chute +150; impostor pego
/// que erra rende +50 extra a quem votou nele. Última rodada em
/// dobro (configurável). Empate no topo da votação = escapou: só é
/// pego quem é o **único** mais votado e é impostor.
///
/// Segredo: a visão do impostor nunca contém a palavra (na revelação
/// antes do chute, também não — ele ainda vai chutar) e a visão de
/// ninguém diz quem é o impostor antes da revelação.
library;

import 'dart:math';

import '../data/impostor_content.dart';
import 'party_common.dart';

/// Palavra criada pela turma (anfitrião adiciona na configuração;
/// guardada no aparelho pela tela, entra no sorteio).
class ImpostorPalavraTurma {
  const ImpostorPalavraTurma({required this.palavra, required this.categoria});

  final String palavra;
  final String categoria;

  Map<String, Object?> toJson() => {'palavra': palavra, 'categoria': categoria};

  static ImpostorPalavraTurma? fromJson(Object? json) {
    if (json is! Map) return null;
    final palavra = json['palavra'];
    final categoria = json['categoria'];
    if (palavra is! String || palavra.trim().isEmpty) return null;
    return ImpostorPalavraTurma(
      palavra: palavra.trim(),
      categoria: categoria is String && categoria.trim().isNotEmpty
          ? categoria.trim()
          : 'Da turma',
    );
  }
}

/// Configuração da partida (montada pelo anfitrião por etapas).
class ImpostorConfig {
  const ImpostorConfig({
    this.rodadas = 5,
    this.categoriasIds = const [],
    this.dicaCategoria = true,
    this.tempoPista = 45,
    this.duasVoltas = false,
    this.doisImpostores = false,
    this.ultimaDobro = true,
    this.palavrasTurma = const [],
  });

  /// Rodadas da partida (tela oferece 3/5/7).
  final int rodadas;

  /// Categorias ligadas; vazio = todas.
  final List<String> categoriasIds;

  /// Impostor vê a categoria (sem a palavra)?
  final bool dicaCategoria;

  /// Segundos para dar cada pista (30/45/60).
  final int tempoPista;

  /// Duas voltas de pistas por rodada.
  final bool duasVoltas;

  /// Dois impostores (só vale com 7+ jogadores; o motor sanitiza).
  final bool doisImpostores;

  /// Última rodada com pontos em dobro.
  final bool ultimaDobro;

  /// Palavras criadas pela turma.
  final List<ImpostorPalavraTurma> palavrasTurma;

  ImpostorConfig sanitized() {
    final validas = [
      for (final id in categoriasIds)
        if (impostorCategoriaPorId(id) != null) id,
    ];
    final tempo = [30, 45, 60].contains(tempoPista)
        ? tempoPista
        : (tempoPista <= 37 ? 30 : (tempoPista <= 52 ? 45 : 60));
    return ImpostorConfig(
      rodadas: rodadas.clamp(1, 10),
      categoriasIds: validas,
      dicaCategoria: dicaCategoria,
      tempoPista: tempo,
      duasVoltas: duasVoltas,
      doisImpostores: doisImpostores,
      ultimaDobro: ultimaDobro,
      palavrasTurma: [
        for (final p in palavrasTurma)
          if (p.palavra.trim().isNotEmpty) p,
      ],
    );
  }

  ImpostorConfig copyWith({
    int? rodadas,
    List<String>? categoriasIds,
    bool? dicaCategoria,
    int? tempoPista,
    bool? duasVoltas,
    bool? doisImpostores,
    bool? ultimaDobro,
    List<ImpostorPalavraTurma>? palavrasTurma,
  }) => ImpostorConfig(
    rodadas: rodadas ?? this.rodadas,
    categoriasIds: categoriasIds ?? this.categoriasIds,
    dicaCategoria: dicaCategoria ?? this.dicaCategoria,
    tempoPista: tempoPista ?? this.tempoPista,
    duasVoltas: duasVoltas ?? this.duasVoltas,
    doisImpostores: doisImpostores ?? this.doisImpostores,
    ultimaDobro: ultimaDobro ?? this.ultimaDobro,
    palavrasTurma: palavrasTurma ?? this.palavrasTurma,
  );

  Map<String, Object?> toJson() => {
    'rodadas': rodadas,
    'categoriasIds': categoriasIds,
    'dicaCategoria': dicaCategoria,
    'tempoPista': tempoPista,
    'duasVoltas': duasVoltas,
    'doisImpostores': doisImpostores,
    'ultimaDobro': ultimaDobro,
    'palavrasTurma': [for (final p in palavrasTurma) p.toJson()],
  };

  factory ImpostorConfig.fromJson(Map<String, Object?> json) {
    int inteiro(Object? v, int padrao) => v is num ? v.round() : padrao;
    bool booleano(Object? v, bool padrao) => v is bool ? v : padrao;
    return ImpostorConfig(
      rodadas: inteiro(json['rodadas'], 5),
      categoriasIds: [
        for (final id in (json['categoriasIds'] as List? ?? const []))
          if (id is String) id,
      ],
      dicaCategoria: booleano(json['dicaCategoria'], true),
      tempoPista: inteiro(json['tempoPista'], 45),
      duasVoltas: booleano(json['duasVoltas'], false),
      doisImpostores: booleano(json['doisImpostores'], false),
      ultimaDobro: booleano(json['ultimaDobro'], true),
      palavrasTurma: [
        for (final p in (json['palavrasTurma'] as List? ?? const []))
          ?ImpostorPalavraTurma.fromJson(p),
      ],
    ).sanitized();
  }
}

/// Uma pista dada na rodada.
class ImpostorPista {
  const ImpostorPista({
    required this.autorId,
    required this.texto,
    required this.volta,
  });

  final String autorId;

  /// A palavra da pista, ou '—' quando o tempo acabou / desconectou.
  final String texto;
  final int volta;
}

/// Fases da rodada/partida.
abstract final class ImpostorFase {
  static const pistas = 'pistas';
  static const discussao = 'discussao';
  static const votacao = 'votacao';
  static const revelacao = 'revelacao';
  static const chute = 'chute';
  static const placar = 'placar';
  static const fim = 'fim';
}

/// Entrada do baralho de palavras (banco ou da turma).
typedef _Carta = ({
  String categoriaId,
  String categoriaNome,
  ImpostorPalavra palavra,
});

/// Partida de Impostor em andamento (motor puro, sem rede/tela).
class ImpostorGame {
  ImpostorGame({
    ImpostorConfig config = const ImpostorConfig(),
    required this.jogadores,
    required this.hostId,
    int? seed,
    this.impostoresForcados,
  }) : config = config.sanitized(),
       _random = Random(seed) {
    _baralho = PartySorteio(_montarBaralho(), _random);
  }

  final ImpostorConfig config;
  final List<PartyJogador> jogadores;
  final String hostId;

  /// Teste/solo: ids que serão impostores em toda rodada (quando
  /// informado e válido). Produção não usa.
  final Set<String>? impostoresForcados;

  final Random _random;
  late PartySorteio<_Carta> _baralho;

  String fase = ImpostorFase.pistas;
  int rodada = 0;
  bool _iniciado = false;
  bool get isStarted => _iniciado;
  bool get isFinished => fase == ImpostorFase.fim;

  // Estado da rodada.
  _Carta? _carta;
  Set<String> _impostores = {};
  Set<String> _impostoresRodadaAnterior = {};
  List<String> _ordem = [];
  int _vezIndice = 0;
  int _volta = 1;
  final List<ImpostorPista> _pistas = [];
  final List<Map<String, Object?>> _falas = [];
  final Map<String, String> _votos = {}; // votante -> alvo
  final Set<String> _confirmados = {};
  DateTime? _prazo;
  int _tempoDaFase = 0;

  // Resultado da votação/chute.
  Set<String> _pegos = {};
  final Map<String, String> _chutes = {}; // impostor pego -> texto
  final Map<String, bool> _chuteAcertou = {};
  Map<String, int> _pontosRodada = {};
  bool _pontosAplicados = false;

  // Pausa da explicação (relógio espera a leitura).
  final Set<String> _cenasAbertas = {};
  DateTime? _pausadoDesde;
  bool get relogioPausado => _cenasAbertas.isNotEmpty;

  // Leitura interna para a sessão solo (bots); nunca vai na visão.
  ImpostorPalavra? get palavraAtual => _carta?.palavra;
  String? get categoriaAtualId => _carta?.categoriaId;
  String? get categoriaAtualNome => _carta?.categoriaNome;
  Set<String> get impostorIds => Set.unmodifiable(_impostores);
  List<ImpostorPista> get pistasDadas => List.unmodifiable(_pistas);
  String? get vezDe => fase == ImpostorFase.pistas && _vezIndice < _ordem.length
      ? _ordem[_vezIndice]
      : null;
  int get totalVoltas => config.duasVoltas ? 2 : 1;
  bool get ultimaRodada => rodada >= config.rodadas;
  int get multiplicador =>
      config.ultimaDobro && ultimaRodada && config.rodadas > 1 ? 2 : 1;
  List<String> get confirmados => _confirmados.toList();
  bool get todosConfirmaram => partyTodosConfirmaram(jogadores, _confirmados);

  PartyJogador? _jogador(String id) {
    for (final j in jogadores) {
      if (j.id == id) return j;
    }
    return null;
  }

  List<_Carta> _montarBaralho() {
    final ligadas = config.categoriasIds.isEmpty
        ? impostorCategorias
        : [for (final id in config.categoriasIds) ?impostorCategoriaPorId(id)];
    return [
      for (final categoria in ligadas)
        for (final palavra in categoria.palavras)
          (
            categoriaId: categoria.id,
            categoriaNome: categoria.nome,
            palavra: palavra,
          ),
      for (final turma in config.palavrasTurma)
        (
          categoriaId: 'turma',
          categoriaNome: turma.categoria,
          palavra: ImpostorPalavra(turma.palavra, const []),
        ),
    ];
  }

  int get _quantidadeImpostores =>
      config.doisImpostores && jogadores.length >= 7 ? 2 : 1;

  void start(DateTime now) {
    _iniciado = true;
    rodada = 0;
    for (final j in jogadores) {
      j.pontos = 0;
    }
    _impostoresRodadaAnterior = {};
    _novaRodada(now);
  }

  void _novaRodada(DateTime now) {
    rodada++;
    _carta = _baralho.proximo();
    _pistas.clear();
    _falas.clear();
    _votos.clear();
    _confirmados.clear();
    _pegos = {};
    _chutes.clear();
    _chuteAcertou.clear();
    _pontosRodada = {};
    _pontosAplicados = false;
    _volta = 1;

    // Impostor(es): sorteio evitando repetir o da rodada anterior
    // quando há gente suficiente.
    final forcados = impostoresForcados
        ?.where((id) => _jogador(id) != null)
        .toSet();
    if (forcados != null && forcados.isNotEmpty) {
      _impostores = forcados.take(_quantidadeImpostores).toSet();
    } else {
      final candidatos = [for (final j in jogadores) j.id]..shuffle(_random);
      final novos = candidatos
          .where((id) => !_impostoresRodadaAnterior.contains(id))
          .toList();
      final pool = novos.length >= _quantidadeImpostores ? novos : candidatos;
      _impostores = pool.take(_quantidadeImpostores).toSet();
    }
    _impostoresRodadaAnterior = {..._impostores};

    _ordem = [for (final j in jogadores) j.id]..shuffle(_random);
    _vezIndice = 0;
    fase = ImpostorFase.pistas;
    _prepararVez(now);
  }

  /// Posiciona na próxima vez válida (pula desconectado com '—') e
  /// arma o relógio da pista. Sem vez restante, vai à discussão.
  void _prepararVez(DateTime now) {
    while (true) {
      if (_vezIndice >= _ordem.length) {
        if (_volta < totalVoltas) {
          _volta++;
          _ordem = [for (final j in jogadores) j.id]..shuffle(_random);
          _vezIndice = 0;
          continue;
        }
        _irPara(ImpostorFase.discussao, now);
        return;
      }
      final atual = _jogador(_ordem[_vezIndice]);
      if (atual != null && !atual.conectado) {
        _pistas.add(
          ImpostorPista(autorId: atual.id, texto: '—', volta: _volta),
        );
        _vezIndice++;
        continue;
      }
      break;
    }
    _tempoDaFase = config.tempoPista;
    _prazo = now.add(Duration(seconds: config.tempoPista));
    if (relogioPausado) _pausadoDesde = now;
  }

  void _irPara(String novaFase, DateTime now) {
    fase = novaFase;
    _confirmados.clear();
    _prazo = null;
    _tempoDaFase = 0;
    if (novaFase == ImpostorFase.chute) {
      _tempoDaFase = 30;
      _prazo = now.add(const Duration(seconds: 30));
      if (relogioPausado) _pausadoDesde = now;
    }
  }

  int secondsLeft(DateTime now) {
    final prazo = _prazo;
    if (prazo == null) return 0;
    final referencia = relogioPausado && _pausadoDesde != null
        ? _pausadoDesde!
        : now;
    final resto = prazo.difference(referencia).inSeconds;
    return resto < 0 ? 0 : resto;
  }

  /// Avança relógios: timeout da pista e do chute. Devolve se mudou.
  bool tick(DateTime now) {
    if (!_iniciado || relogioPausado) return false;
    final prazo = _prazo;
    if (prazo == null || now.isBefore(prazo)) return false;
    if (fase == ImpostorFase.pistas) {
      final atual = vezDe;
      if (atual != null) {
        _pistas.add(ImpostorPista(autorId: atual, texto: '—', volta: _volta));
      }
      _vezIndice++;
      _prepararVez(now);
      return true;
    }
    if (fase == ImpostorFase.chute) {
      for (final pego in _pegos) {
        _chutes.putIfAbsent(pego, () => '');
        _chuteAcertou.putIfAbsent(pego, () => false);
      }
      _entrarPlacar(now);
      return true;
    }
    return false;
  }

  /// Presença: desconectado não trava pista, confirmação, voto nem chute.
  bool setConnected(String id, bool conectado, DateTime now) {
    final jogador = _jogador(id);
    if (jogador == null || jogador.conectado == conectado) return false;
    jogador.conectado = conectado;
    if (!conectado) {
      _cenasAbertas.remove(id);
      if (_cenasAbertas.isEmpty) _retomarRelogio(now);
      if (fase == ImpostorFase.pistas && vezDe == id) {
        _pistas.add(ImpostorPista(autorId: id, texto: '—', volta: _volta));
        _vezIndice++;
        _prepararVez(now);
      } else if (fase == ImpostorFase.votacao) {
        _talvezRevelar(now);
      } else if (fase == ImpostorFase.chute && _pegos.contains(id)) {
        _chutes.putIfAbsent(id, () => '');
        _chuteAcertou.putIfAbsent(id, () => false);
        _talvezPlacar(now);
      } else {
        _talvezAvancarPorConfirmacao(now);
      }
    }
    return true;
  }

  void _retomarRelogio(DateTime now) {
    final desde = _pausadoDesde;
    _pausadoDesde = null;
    if (desde != null && _prazo != null && now.isAfter(desde)) {
      _prazo = _prazo!.add(now.difference(desde));
    }
  }

  // ---------------------------------------------------------------------
  // Ações
  // ---------------------------------------------------------------------

  /// Aplica uma ação; devolve erro legível ou `null` se aceita.
  /// `kind` e `tipo` são sinônimos (a tela manda os dois iguais).
  String? handleAction(
    String playerId,
    Map<String, Object?> action,
    DateTime now,
  ) {
    if (!_iniciado) return 'A partida ainda não começou.';
    if (_jogador(playerId) == null) return 'Você não está nesta partida.';
    final tipo = action['kind'] ?? action['tipo'];
    if (tipo is! String) return 'Ação desconhecida.';
    switch (tipo) {
      case 'pista':
        final texto = action['texto'];
        return _darPista(playerId, texto is String ? texto : '', now);
      case 'confirmar':
        return _confirmar(playerId, now);
      case 'votar':
        final alvo = action['alvoId'] ?? action['jogadorId'];
        return _votar(playerId, alvo is String ? alvo : '', now);
      case 'chute':
        final texto = action['texto'];
        return _chutar(playerId, texto is String ? texto : '', now);
      case 'fala':
        final texto = action['texto'];
        return _falar(playerId, texto is String ? texto : '');
      case 'cena_aberta':
        if (_cenasAbertas.add(playerId) && _cenasAbertas.length == 1) {
          _pausadoDesde = now;
        }
        return null;
      case 'cena_fechada':
        if (_cenasAbertas.remove(playerId) && _cenasAbertas.isEmpty) {
          _retomarRelogio(now);
        }
        return null;
      case 'revanche':
      case 'jogar_de_novo':
        if (fase != ImpostorFase.fim) return 'A partida ainda não acabou.';
        if (playerId != hostId) return 'Só o anfitrião pede a revanche.';
        start(now);
        return null;
      default:
        return 'Ação não permitida agora.';
    }
  }

  String? _darPista(String playerId, String textoBruto, DateTime now) {
    if (fase != ImpostorFase.pistas) return 'Não é hora de dar pista.';
    if (vezDe != playerId) return 'Ainda não é a sua vez.';
    final texto = textoBruto.trim();
    final normalizada = partyNormalizar(texto);
    if (normalizada.isEmpty || normalizada.length < 2) {
      return 'Escreva uma palavra de pista.';
    }
    if (normalizada.contains(' ')) {
      return 'A pista é uma palavra só.';
    }
    if (normalizada.length > 24) return 'Pista muito longa.';
    final secreta = _carta?.palavra.palavra ?? '';
    if (partyNormalizar(secreta) == normalizada ||
        partyPalpiteAcerta(texto, secreta)) {
      return 'Essa é a palavra secreta! Dê outra pista.';
    }
    final repetida = _pistas.any(
      (p) => p.texto != '—' && partyNormalizar(p.texto) == normalizada,
    );
    if (repetida) return 'Essa pista já foi dada. Pense em outra.';
    _pistas.add(ImpostorPista(autorId: playerId, texto: texto, volta: _volta));
    _vezIndice++;
    _prepararVez(now);
    return null;
  }

  String? _confirmar(String playerId, DateTime now) {
    const fasesConfirmaveis = {
      ImpostorFase.discussao,
      ImpostorFase.revelacao,
      ImpostorFase.placar,
    };
    if (!fasesConfirmaveis.contains(fase)) {
      return 'Não há o que confirmar agora.';
    }
    _confirmados.add(playerId);
    _talvezAvancarPorConfirmacao(now);
    return null;
  }

  void _talvezAvancarPorConfirmacao(DateTime now) {
    if (!todosConfirmaram) return;
    switch (fase) {
      case ImpostorFase.discussao:
        _irPara(ImpostorFase.votacao, now);
      case ImpostorFase.revelacao:
        if (_pegos.isNotEmpty) {
          _irPara(ImpostorFase.chute, now);
        } else {
          _entrarPlacar(now);
        }
      case ImpostorFase.placar:
        if (ultimaRodada) {
          _irPara(ImpostorFase.fim, now);
        } else {
          _novaRodada(now);
        }
    }
  }

  String? _votar(String playerId, String alvoId, DateTime now) {
    if (fase != ImpostorFase.votacao) return 'Não é hora de votar.';
    if (_votos.containsKey(playerId)) return 'Seu voto já foi registrado.';
    if (alvoId == playerId) return 'Você não pode votar em si mesmo.';
    if (_jogador(alvoId) == null) return 'Escolha alguém da turma.';
    _votos[playerId] = alvoId;
    _talvezRevelar(now);
    return null;
  }

  void _talvezRevelar(DateTime now) {
    if (fase != ImpostorFase.votacao) return;
    final ativos = jogadores.where((j) => j.conectado);
    if (!ativos.every((j) => _votos.containsKey(j.id))) return;
    // Único mais votado e impostor = pego. Empate no topo = escapou.
    final contagem = <String, int>{};
    for (final alvo in _votos.values) {
      contagem[alvo] = (contagem[alvo] ?? 0) + 1;
    }
    final topo = contagem.values.fold(0, max);
    final lideres = [
      for (final e in contagem.entries)
        if (e.value == topo) e.key,
    ];
    _pegos = lideres.length == 1 && _impostores.contains(lideres.single)
        ? {lideres.single}
        : {};
    _irPara(ImpostorFase.revelacao, now);
  }

  String? _chutar(String playerId, String texto, DateTime now) {
    if (fase != ImpostorFase.chute) return 'Não é hora do chute.';
    if (!_pegos.contains(playerId)) return 'Só o impostor pego chuta.';
    if (_chutes.containsKey(playerId)) return 'Você já chutou.';
    final chute = texto.trim();
    _chutes[playerId] = chute;
    _chuteAcertou[playerId] =
        chute.isNotEmpty &&
        partyPalpiteAcerta(chute, _carta?.palavra.palavra ?? '');
    _talvezPlacar(now);
    return null;
  }

  void _talvezPlacar(DateTime now) {
    if (fase != ImpostorFase.chute) return;
    final pendentes = _pegos.where(
      (id) => !_chutes.containsKey(id) && (_jogador(id)?.conectado ?? false),
    );
    if (pendentes.isEmpty) _entrarPlacar(now);
  }

  String? _falar(String playerId, String textoBruto) {
    if (fase != ImpostorFase.discussao) return 'A discussão ainda não abriu.';
    final texto = textoBruto.trim();
    if (texto.isEmpty) return 'Fala vazia.';
    if (_falas.length >= 40) return 'A turma já falou demais.';
    _falas.add({
      'autorId': playerId,
      'texto': texto.length > 90 ? texto.substring(0, 90) : texto,
    });
    return null;
  }

  void _entrarPlacar(DateTime now) {
    if (!_pontosAplicados) {
      _pontosAplicados = true;
      final mult = multiplicador;
      final ganhos = <String, int>{};
      void somar(String id, int pontos) =>
          ganhos[id] = (ganhos[id] ?? 0) + pontos * mult;
      for (final voto in _votos.entries) {
        if (_impostores.contains(voto.value)) somar(voto.key, 100);
      }
      for (final impostor in _impostores) {
        if (_pegos.contains(impostor)) {
          if (_chuteAcertou[impostor] == true) {
            somar(impostor, 150);
          } else {
            for (final voto in _votos.entries) {
              if (voto.value == impostor) somar(voto.key, 50);
            }
          }
        } else {
          somar(impostor, 200);
        }
      }
      _pontosRodada = ganhos;
      for (final ganho in ganhos.entries) {
        _jogador(ganho.key)?.pontos += ganho.value;
      }
    }
    _irPara(ImpostorFase.placar, now);
  }

  // ---------------------------------------------------------------------
  // Visão
  // ---------------------------------------------------------------------

  Map<String, Object?> viewFor(String playerId, [DateTime? agora]) {
    final now = agora ?? DateTime.now();
    final souImpostor = _impostores.contains(playerId);
    final revelado = const {
      ImpostorFase.revelacao,
      ImpostorFase.chute,
      ImpostorFase.placar,
      ImpostorFase.fim,
    }.contains(fase);
    // A palavra só aparece para o impostor depois do chute resolvido
    // (placar/fim) ou se ele escapou (não há chute).
    final impostorPodeVerPalavra =
        fase == ImpostorFase.placar ||
        fase == ImpostorFase.fim ||
        (fase == ImpostorFase.revelacao && _pegos.isEmpty);
    final mostrarPalavra = !souImpostor || impostorPodeVerPalavra;
    final mostrarCategoria = !souImpostor || config.dicaCategoria || revelado;

    Map<String, Object?> jogadorJson(PartyJogador j) => j.toJson();

    return {
      'gameId': 'impostor',
      'fase': fase,
      'rodada': rodada,
      'totalRodadas': config.rodadas,
      'meuId': playerId,
      'isHost': playerId == hostId,
      'jogadores': [for (final j in jogadores) jogadorJson(j)],
      'placar': partyPlacar(jogadores, pontosRodada: _pontosRodada),
      'confirmados': confirmados,
      'euConfirmei': _confirmados.contains(playerId),
      'todosConfirmaram': todosConfirmaram,
      'segundosRestantes': secondsLeft(now),
      'tempoDaFase': _tempoDaFase,
      'relogioPausado': relogioPausado,
      'categoria': mostrarCategoria ? _carta?.categoriaNome : null,
      'categoriaId': mostrarCategoria ? _carta?.categoriaId : null,
      'palavraSecreta': mostrarPalavra ? _carta?.palavra.palavra : null,
      'souImpostor': souImpostor,
      'totalImpostores': _quantidadeImpostores,
      'ultimaRodadaDobro': multiplicador == 2,
      'volta': _volta,
      'totalVoltas': totalVoltas,
      'vezDe': vezDe,
      'minhaVez': vezDe == playerId,
      'ordem': _ordem,
      'pistas': [
        for (final pista in _pistas)
          {
            'autorId': pista.autorId,
            'nome': _jogador(pista.autorId)?.nome ?? '',
            'personagem': _jogador(pista.autorId)?.personagem ?? 0,
            'cor': _jogador(pista.autorId)?.cor ?? 0,
            'estilo': _jogador(pista.autorId)?.estilo ?? '',
            'texto': pista.texto,
            'volta': pista.volta,
          },
      ],
      'falas': [
        for (final fala in _falas)
          {
            ...fala,
            'nome': _jogador(fala['autorId'] as String)?.nome ?? '',
            'personagem': _jogador(fala['autorId'] as String)?.personagem ?? 0,
            'cor': _jogador(fala['autorId'] as String)?.cor ?? 0,
            'estilo': _jogador(fala['autorId'] as String)?.estilo ?? '',
          },
      ],
      'meuVoto': _votos[playerId],
      'jaVotei': _votos.containsKey(playerId),
      'votosRegistrados': _votos.length,
      if (revelado) ...{
        'impostores': [
          for (final id in _impostores)
            if (_jogador(id) != null) jogadorJson(_jogador(id)!),
        ],
        'votos': [
          for (final voto in _votos.entries)
            {'deId': voto.key, 'paraId': voto.value},
        ],
        'pegos': _pegos.toList(),
        'escapou': _pegos.isEmpty,
        'chutes': [
          for (final chute in _chutes.entries)
            {
              'autorId': chute.key,
              'texto': chute.value,
              'acertou': _chuteAcertou[chute.key] ?? false,
            },
        ],
      },
      'souPego': _pegos.contains(playerId),
      'jaChutei': _chutes.containsKey(playerId),
      'configuracao': config.toJson(),
    };
  }
}
