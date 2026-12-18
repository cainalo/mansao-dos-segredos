/// Motor puro do **Desenho** (telefone desenhado, estilo Gartic
/// Phone): cada jogador começa uma corrente com um tema, as
/// correntes giram alternando desenho e palpite, e no fim a turma
/// revela corrente por corrente e vota no passo mais engraçado.
///
/// Regras da casa (Cainã, 2026-12-17):
/// - **tempo só na hora de responder** (tema, desenho e palpite têm
///   prazo; revelação, votação e placar avançam quando **todos**
///   os conectados confirmarem — ação `confirmar`);
/// - **enviar trava**: tema/desenho/palpite/voto enviados não têm
///   edição nem confirmação geral extra;
/// - **desconectado não trava nada**: quem caiu é preenchido com o
///   padrão (primeira opção de tema, desenho vazio, palpite vazio)
///   e a etapa anda sem ele;
/// - explicação da rodada pausa o relógio (`cena_aberta`/
///   `cena_fechada`), como no Stop.
///
/// A corrente de cada jogador tem passos ímpares terminando em
/// palpite (tema → desenho → palpite → desenho → palpite…), sem
/// ninguém repetir na mesma corrente: o autor do passo `s` da
/// corrente `c` é `jogadores[(c + s) % n]`, então o comprimento é
/// limitado ao número de jogadores (arredondado para ímpar).
///
/// Pontos: cada voto recebido vale +100 para o autor do passo;
/// palpite que acerta o tema original da corrente
/// (`partyPalpiteAcerta`) vale +50 para quem palpitou e +50 para
/// quem desenhou o passo anterior. A votação é entre **um
/// finalista sorteado de cada corrente** (desenho ou palpite),
/// para a grade deitada caber inteira sem rolagem mesmo com 12
/// jogadores — ninguém vota no próprio passo.
///
/// Desenho no JSON: `{'tracos': [{'cor': int ARGB, 'espessura':
/// double, 'pontos': [[x, y], …]}]}` com pontos normalizados em
/// 0..1000. O motor limita traços/pontos na entrada para a rede
/// não explodir.
library;

import 'dart:math';

import '../data/desenho_content.dart';
import 'party_common.dart';

/// Configuração da partida, montada pelo anfitrião por etapas.
class DesenhoConfig {
  const DesenhoConfig({
    this.comprimento = 'media',
    this.tempoDesenho = 90,
    this.tempoPalpite = 45,
    this.tempoTema = 45,
    this.categorias = desenhoCategoriasIds,
    this.temaProprio = true,
    this.votacao = true,
    this.temasTurma = const [],
  });

  /// 'curta' (até 5 passos), 'media' (até 7) ou 'completa'
  /// (um passo por jogador). Sempre ímpar, terminando em palpite.
  final String comprimento;

  /// Segundos para desenhar (60/90/120 na tela).
  final int tempoDesenho;

  /// Segundos para palpitar (30/45/60 na tela).
  final int tempoPalpite;

  /// Segundos para escolher/escrever o tema inicial.
  final int tempoTema;

  /// Categorias de temas ligadas (ids de [desenhoCategorias]).
  final List<String> categorias;

  /// Jogador pode escrever o próprio tema em vez de escolher um
  /// dos três sorteados?
  final bool temaProprio;

  /// Votação no passo mais engraçado depois da revelação?
  final bool votacao;

  /// Temas criados pela turma (guardados no aparelho), que entram
  /// no sorteio junto com o banco.
  final List<String> temasTurma;

  DesenhoConfig sanitized() {
    final cats = [
      for (final id in categorias)
        if (desenhoCategoriasIds.contains(id)) id,
    ];
    final vistos = <String>{};
    final turma = <String>[];
    for (final tema in temasTurma) {
      final limpo = tema.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (limpo.length < 2 || limpo.length > 60) continue;
      if (!vistos.add(partyNormalizar(limpo))) continue;
      turma.add(limpo);
      if (turma.length >= 60) break;
    }
    return DesenhoConfig(
      comprimento: const ['curta', 'media', 'completa'].contains(comprimento)
          ? comprimento
          : 'media',
      tempoDesenho: tempoDesenho.clamp(30, 180),
      tempoPalpite: tempoPalpite.clamp(15, 120),
      tempoTema: tempoTema.clamp(15, 120),
      categorias: cats.isEmpty ? desenhoCategoriasIds : cats,
      temaProprio: temaProprio,
      votacao: votacao,
      temasTurma: turma,
    );
  }

  DesenhoConfig copyWith({
    String? comprimento,
    int? tempoDesenho,
    int? tempoPalpite,
    int? tempoTema,
    List<String>? categorias,
    bool? temaProprio,
    bool? votacao,
    List<String>? temasTurma,
  }) => DesenhoConfig(
    comprimento: comprimento ?? this.comprimento,
    tempoDesenho: tempoDesenho ?? this.tempoDesenho,
    tempoPalpite: tempoPalpite ?? this.tempoPalpite,
    tempoTema: tempoTema ?? this.tempoTema,
    categorias: categorias ?? this.categorias,
    temaProprio: temaProprio ?? this.temaProprio,
    votacao: votacao ?? this.votacao,
    temasTurma: temasTurma ?? this.temasTurma,
  );

  Map<String, Object?> toJson() => {
    'comprimento': comprimento,
    'tempoDesenho': tempoDesenho,
    'tempoPalpite': tempoPalpite,
    'tempoTema': tempoTema,
    'categorias': categorias,
    'temaProprio': temaProprio,
    'votacao': votacao,
    'temasTurma': temasTurma,
  };

  factory DesenhoConfig.fromJson(Map<String, Object?> json) {
    List<String> textos(Object? valor) => valor is List
        ? [
            for (final item in valor)
              if (item is String) item,
          ]
        : const [];
    int inteiro(Object? valor, int padrao) =>
        valor is num ? valor.round() : padrao;
    return DesenhoConfig(
      comprimento: json['comprimento'] is String
          ? json['comprimento'] as String
          : 'media',
      tempoDesenho: inteiro(json['tempoDesenho'], 90),
      tempoPalpite: inteiro(json['tempoPalpite'], 45),
      tempoTema: inteiro(json['tempoTema'], 45),
      categorias: textos(json['categorias']),
      temaProprio: json['temaProprio'] != false,
      votacao: json['votacao'] != false,
      temasTurma: textos(json['temasTurma']),
    ).sanitized();
  }

  /// Passos da corrente para [jogadores] pessoas: ímpar, no
  /// mínimo 3 (tema, desenho, palpite) e sem repetir autor.
  int passosPara(int jogadores) {
    final pedido = switch (comprimento) {
      'curta' => 5,
      'completa' => jogadores,
      _ => 7,
    };
    var passos = min(pedido, jogadores);
    if (passos.isEven) passos--;
    return max(3, passos);
  }
}

/// Limites do desenho que viaja na rede.
const int desenhoMaxTracos = 80;
const int desenhoMaxPontosPorTraco = 300;
const int desenhoMaxPontosTotal = 6000;

/// Desenho vazio (quem não desenhou / caiu / estourou o tempo).
Map<String, Object?> desenhoVazio() => {'tracos': const []};

/// Limpa um desenho vindo da rede/tela: só traços com pontos
/// válidos, coordenadas presas em 0..1000 e tetos de quantidade.
Map<String, Object?> desenhoSanitizar(Object? bruto) {
  final tracosBrutos = bruto is Map ? bruto['tracos'] : null;
  if (tracosBrutos is! List) return desenhoVazio();
  final tracos = <Map<String, Object?>>[];
  var totalPontos = 0;
  for (final traco in tracosBrutos) {
    if (tracos.length >= desenhoMaxTracos) break;
    if (traco is! Map) continue;
    final pontosBrutos = traco['pontos'];
    if (pontosBrutos is! List) continue;
    final pontos = <List<int>>[];
    for (final ponto in pontosBrutos) {
      if (pontos.length >= desenhoMaxPontosPorTraco) break;
      if (totalPontos >= desenhoMaxPontosTotal) break;
      if (ponto is! List || ponto.length < 2) continue;
      final x = ponto[0], y = ponto[1];
      if (x is! num || y is! num) continue;
      pontos.add([x.round().clamp(0, 1000), y.round().clamp(0, 1000)]);
      totalPontos++;
    }
    if (pontos.isEmpty) continue;
    final cor = traco['cor'];
    final espessura = traco['espessura'];
    tracos.add({
      'cor': cor is num ? cor.round() : 0xFF21183E,
      'espessura': espessura is num ? espessura.toDouble().clamp(2, 60) : 10.0,
      'pontos': pontos,
    });
  }
  return {'tracos': tracos};
}

/// Um passo de uma corrente (tema, desenho ou palpite).
class _Passo {
  _Passo({required this.tipo, required this.autorId, this.texto, this.desenho});

  final String tipo; // 'tema' | 'desenho' | 'palpite'
  final String autorId;
  final String? texto;
  final Map<String, Object?>? desenho;
  int votos = 0;
  final List<String> votantes = [];

  Map<String, Object?> toJson(String autorNome) => {
    'tipo': tipo,
    'autorId': autorId,
    'autorNome': autorNome,
    'texto': texto,
    'desenho': desenho,
    'votos': votos,
    'votantes': votantes,
  };
}

/// Motor de uma partida de Desenho.
class DesenhoGame {
  DesenhoGame({
    DesenhoConfig config = const DesenhoConfig(),
    required this.jogadores,
    required this.hostId,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed) {
    final pool = <String>[
      for (final tema in desenhoTemasDasCategorias(this.config.categorias))
        tema.texto,
      ...this.config.temasTurma,
    ];
    _sorteio = PartySorteio(pool, _random);
  }

  final DesenhoConfig config;
  final List<PartyJogador> jogadores;
  final String hostId;
  final Random _random;
  late final PartySorteio<String> _sorteio;

  /// 'aguardando' | 'tema' | 'desenho' | 'palpite' | 'revelacao' |
  /// 'votacao' | 'placar' | 'fim'
  String fase = 'aguardando';

  /// Número da partida na mesma sala (revanche soma 1).
  int partida = 0;

  int _passoAtual = 0;
  int _correnteAtual = 0;
  int _passoRevelado = 0;
  DateTime? _prazo;
  int _tempoDaFase = 0;
  DateTime _ultimoNow = DateTime.fromMillisecondsSinceEpoch(0);
  bool _pontuado = false;

  List<List<_Passo?>> _correntes = [];
  final Map<String, List<String>> _opcoesTema = {};
  final Set<String> _enviados = {};
  final Set<String> _confirmados = {};
  final Set<String> _cenasAbertas = {};
  final Map<String, String> _votos = {}; // jogadorId -> passoId
  List<(int, int)> _finalistas = []; // (corrente, passo)
  Map<String, int> _pontosRodada = {};
  List<Map<String, Object?>> _acertos = [];

  bool get isFinished => fase == 'fim';
  bool get isStarted => fase != 'aguardando';
  int get totalPassos => config.passosPara(jogadores.length);
  int get passoAtual => _passoAtual;
  int get correnteAtual => _correnteAtual;
  int get passoRevelado => _passoRevelado;
  bool get relogioPausado => _cenasAbertas.isNotEmpty;
  List<String> get confirmados => _confirmados.toList();

  bool get _faseComTempo =>
      fase == 'tema' || fase == 'desenho' || fase == 'palpite';

  PartyJogador? _jogador(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  String _nome(String id) => _jogador(id)?.nome ?? '';

  /// Autor do passo [passo] da corrente [corrente] (gira sem repetir).
  String _autorDoPasso(int corrente, int passo) =>
      jogadores[(corrente + passo) % jogadores.length].id;

  /// Corrente em que [jogadorId] trabalha no passo atual.
  int _correnteDoJogador(String jogadorId) {
    final indice = jogadores.indexWhere((j) => j.id == jogadorId);
    final n = jogadores.length;
    return ((indice - _passoAtual) % n + n) % n;
  }

  void start(DateTime now) {
    partida++;
    for (final jogador in jogadores) {
      jogador.pontos = 0;
    }
    _correntes = [
      for (var c = 0; c < jogadores.length; c++)
        List<_Passo?>.filled(totalPassos, null),
    ];
    _opcoesTema.clear();
    for (final jogador in jogadores) {
      // Três opções por jogador, sem repetir enquanto houver inéditas.
      _opcoesTema[jogador.id] = [
        _sorteio.proximo(),
        _sorteio.proximo(),
        _sorteio.proximo(),
      ];
    }
    _votos.clear();
    _finalistas = [];
    _pontosRodada = {};
    _acertos = [];
    _pontuado = false;
    _correnteAtual = 0;
    _passoRevelado = 0;
    _irParaPasso(0, now);
  }

  void _irParaPasso(int passo, DateTime now) {
    _passoAtual = passo;
    _enviados.clear();
    _confirmados.clear();
    fase = passo == 0 ? 'tema' : (passo.isOdd ? 'desenho' : 'palpite');
    _tempoDaFase = switch (fase) {
      'tema' => config.tempoTema,
      'desenho' => config.tempoDesenho,
      _ => config.tempoPalpite,
    };
    _prazo = now.add(Duration(seconds: _tempoDaFase));
    _ultimoNow = now;
  }

  int secondsLeft(DateTime now) {
    final prazo = _prazo;
    if (!_faseComTempo || prazo == null) return 0;
    final restante = prazo.difference(now).inMilliseconds;
    if (restante <= 0) return 0;
    return (restante / 1000).ceil();
  }

  /// Avança o relógio: explicação aberta empurra o prazo; prazo
  /// estourado preenche quem falta com o padrão e vira o passo.
  bool tick(DateTime now) {
    if (!_faseComTempo) {
      _ultimoNow = now;
      return false;
    }
    if (relogioPausado) {
      final prazo = _prazo;
      if (prazo != null && now.isAfter(_ultimoNow)) {
        _prazo = prazo.add(now.difference(_ultimoNow));
      }
      _ultimoNow = now;
      return false;
    }
    _ultimoNow = now;
    final prazo = _prazo;
    if (prazo != null && !now.isBefore(prazo)) {
      _preencherFaltantes();
      _avancarPasso(now);
      return true;
    }
    return false;
  }

  /// Presença: desconectado não trava etapa nenhuma.
  bool setConnected(String playerId, bool conectado, DateTime now) {
    final jogador = _jogador(playerId);
    if (jogador == null) return false;
    final mudou = jogador.conectado != conectado;
    jogador.conectado = conectado;
    if (!conectado) _cenasAbertas.remove(playerId);
    _ultimoNow = now;
    return _talvezAvancar(now) || mudou;
  }

  /// Preenche com o padrão quem ainda não enviou neste passo.
  void _preencherFaltantes() {
    for (final jogador in jogadores) {
      if (_enviados.contains(jogador.id)) continue;
      final corrente = _correnteDoJogador(jogador.id);
      _correntes[corrente][_passoAtual] = switch (fase) {
        'tema' => _Passo(
          tipo: 'tema',
          autorId: jogador.id,
          texto: (_opcoesTema[jogador.id] ?? const ['um gato']).first,
        ),
        'desenho' => _Passo(
          tipo: 'desenho',
          autorId: jogador.id,
          desenho: desenhoVazio(),
        ),
        _ => _Passo(tipo: 'palpite', autorId: jogador.id, texto: ''),
      };
      _enviados.add(jogador.id);
    }
  }

  void _avancarPasso(DateTime now) {
    if (_passoAtual + 1 >= totalPassos) {
      fase = 'revelacao';
      _correnteAtual = 0;
      _passoRevelado = 0;
      _enviados.clear();
      _confirmados.clear();
      _prazo = null;
      _tempoDaFase = 0;
      _ultimoNow = now;
    } else {
      _irParaPasso(_passoAtual + 1, now);
    }
  }

  /// Etapa completa? (todos os conectados enviaram/confirmaram)
  bool _talvezAvancar(DateTime now) {
    if (_faseComTempo) {
      final ativos = jogadores.where((j) => j.conectado).toList();
      if (ativos.isNotEmpty && ativos.every((j) => _enviados.contains(j.id))) {
        _preencherFaltantes();
        _avancarPasso(now);
        return true;
      }
      return false;
    }
    switch (fase) {
      case 'revelacao':
        if (!partyTodosConfirmaram(jogadores, _confirmados)) return false;
        _confirmados.clear();
        if (_passoRevelado + 1 < totalPassos) {
          _passoRevelado++;
        } else if (_correnteAtual + 1 < jogadores.length) {
          _correnteAtual++;
          _passoRevelado = 0;
        } else if (config.votacao) {
          _abrirVotacao();
        } else {
          _abrirPlacar();
        }
        _ultimoNow = now;
        return true;
      case 'votacao':
        if (!partyTodosConfirmaram(jogadores, _confirmados)) return false;
        _confirmados.clear();
        _abrirPlacar();
        _ultimoNow = now;
        return true;
      case 'placar':
        if (!partyTodosConfirmaram(jogadores, _confirmados)) return false;
        _confirmados.clear();
        fase = 'fim';
        _ultimoNow = now;
        return true;
      default:
        return false;
    }
  }

  void _abrirVotacao() {
    fase = 'votacao';
    _votos.clear();
    _finalistas = [];
    for (var c = 0; c < _correntes.length; c++) {
      final candidatos = <int>[
        for (var s = 1; s < totalPassos; s++)
          if (_correntes[c][s] != null &&
              ((_correntes[c][s]!.texto ?? '').isNotEmpty ||
                  ((_correntes[c][s]!.desenho?['tracos'] as List?) ?? const [])
                      .isNotEmpty))
            s,
      ];
      if (candidatos.isEmpty) continue;
      _finalistas.add((c, candidatos[_random.nextInt(candidatos.length)]));
    }
    if (_finalistas.isEmpty) _abrirPlacar();
  }

  void _abrirPlacar() {
    fase = 'placar';
    if (_pontuado) return;
    _pontuado = true;
    _pontosRodada = {for (final j in jogadores) j.id: 0};
    void somar(String id, int pontos) {
      final jogador = _jogador(id);
      if (jogador == null) return;
      jogador.pontos += pontos;
      _pontosRodada[id] = (_pontosRodada[id] ?? 0) + pontos;
    }

    // Votos: +100 por voto para o autor do passo.
    for (final corrente in _correntes) {
      for (final passo in corrente) {
        if (passo == null || passo.votos == 0) continue;
        somar(passo.autorId, passo.votos * 100);
      }
    }
    // Acertos: palpite igual ao tema original da corrente.
    _acertos = [];
    for (var c = 0; c < _correntes.length; c++) {
      final tema = _correntes[c][0]?.texto ?? '';
      if (tema.isEmpty) continue;
      for (var s = 2; s < totalPassos; s += 2) {
        final palpite = _correntes[c][s];
        final desenhoAnterior = _correntes[c][s - 1];
        if (palpite == null || (palpite.texto ?? '').isEmpty) continue;
        if (!partyPalpiteAcerta(palpite.texto!, tema)) continue;
        somar(palpite.autorId, 50);
        if (desenhoAnterior != null) somar(desenhoAnterior.autorId, 50);
        _acertos.add({
          'corrente': c,
          'autorId': palpite.autorId,
          'autorNome': _nome(palpite.autorId),
          'texto': palpite.texto,
          'tema': tema,
        });
      }
    }
  }

  /// Aplica uma ação; devolve erro legível ou `null` se aceita.
  /// Ações: `escolher_tema` (texto ou indice), `enviar_desenho`
  /// (desenho), `enviar_palpite` (texto), `votar` (passoId),
  /// `confirmar`, `cena_aberta`, `cena_fechada`, `avancar`
  /// (emergência do anfitrião) e `revanche` (anfitrião, no fim).
  String? handleAction(
    String playerId,
    Map<String, Object?> action,
    DateTime now,
  ) {
    final tipo = action['kind'] ?? action['tipo'];
    if (tipo is! String) return 'Ação sem tipo.';
    final jogador = _jogador(playerId);
    if (jogador == null) return 'Jogador não está na partida.';
    if (tipo != 'revanche' && tipo != 'cena_aberta' && tipo != 'cena_fechada') {
      tick(now);
    }
    _ultimoNow = now;
    switch (tipo) {
      case 'cena_aberta':
        _cenasAbertas.add(playerId);
        return null;
      case 'cena_fechada':
        _cenasAbertas.remove(playerId);
        return null;
      case 'escolher_tema':
        if (fase != 'tema') return 'Não é hora de escolher tema.';
        if (_enviados.contains(playerId)) {
          return 'Tema já enviado: enviar trava, sem edição.';
        }
        final opcoes = _opcoesTema[playerId] ?? const <String>[];
        String? tema;
        final indice = action['indice'];
        final texto = action['texto'];
        if (indice is num &&
            indice.round() >= 0 &&
            indice.round() < opcoes.length) {
          tema = opcoes[indice.round()];
        } else if (texto is String && opcoes.contains(texto.trim())) {
          tema = texto.trim();
        } else if (texto is String && config.temaProprio) {
          final limpo = texto.trim().replaceAll(RegExp(r'\s+'), ' ');
          if (limpo.length < 2 || limpo.length > 60) {
            return 'Tema próprio precisa de 2 a 60 caracteres.';
          }
          tema = limpo;
        }
        if (tema == null) {
          return config.temaProprio
              ? 'Escolha um dos temas ou escreva o seu.'
              : 'Escolha um dos três temas sorteados.';
        }
        _correntes[_correnteDoJogador(playerId)][0] = _Passo(
          tipo: 'tema',
          autorId: playerId,
          texto: tema,
        );
        _enviados.add(playerId);
        _talvezAvancar(now);
        return null;
      case 'enviar_desenho':
        if (fase != 'desenho') return 'Não é hora de desenhar.';
        if (_enviados.contains(playerId)) {
          return 'Desenho já enviado: enviar trava, sem edição.';
        }
        _correntes[_correnteDoJogador(playerId)][_passoAtual] = _Passo(
          tipo: 'desenho',
          autorId: playerId,
          desenho: desenhoSanitizar(action['desenho']),
        );
        _enviados.add(playerId);
        _talvezAvancar(now);
        return null;
      case 'enviar_palpite':
        if (fase != 'palpite') return 'Não é hora de palpitar.';
        if (_enviados.contains(playerId)) {
          return 'Palpite já enviado: enviar trava, sem edição.';
        }
        final texto = action['texto'];
        final limpo = texto is String
            ? texto.trim().replaceAll(RegExp(r'\s+'), ' ')
            : '';
        if (limpo.isEmpty || limpo.length > 80) {
          return 'Escreva um palpite de 1 a 80 caracteres.';
        }
        _correntes[_correnteDoJogador(playerId)][_passoAtual] = _Passo(
          tipo: 'palpite',
          autorId: playerId,
          texto: limpo,
        );
        _enviados.add(playerId);
        _talvezAvancar(now);
        return null;
      case 'votar':
        if (fase != 'votacao') return 'Não é hora de votar.';
        if (_votos.containsKey(playerId)) {
          return 'Voto já registrado: enviar trava, sem edição.';
        }
        final passoId = action['passoId'];
        final alvo = _finalistas.where((f) => 'c${f.$1}p${f.$2}' == passoId);
        if (alvo.isEmpty) return 'Esse passo não está na votação.';
        final (c, s) = alvo.first;
        final passo = _correntes[c][s]!;
        if (passo.autorId == playerId) {
          return 'Não vale votar no próprio passo.';
        }
        _votos[playerId] = passoId as String;
        passo.votos++;
        passo.votantes.add(playerId);
        return null;
      case 'confirmar':
        if (fase != 'revelacao' && fase != 'votacao' && fase != 'placar') {
          return 'Nada para confirmar agora.';
        }
        if (fase == 'votacao' &&
            !_votos.containsKey(playerId) &&
            _finalistas.any(
              (f) => _correntes[f.$1][f.$2]!.autorId != playerId,
            )) {
          return 'Vote no passo mais engraçado antes de confirmar.';
        }
        _confirmados.add(playerId);
        _talvezAvancar(now);
        return null;
      case 'avancar':
        if (playerId != hostId) return 'Só o anfitrião pode avançar.';
        if (_faseComTempo) {
          _preencherFaltantes();
          _avancarPasso(now);
        } else if (fase == 'revelacao' ||
            fase == 'votacao' ||
            fase == 'placar') {
          _confirmados.addAll(jogadores.map((j) => j.id));
          _talvezAvancar(now);
        } else {
          return 'Nada para avançar agora.';
        }
        return null;
      case 'revanche':
        if (fase != 'fim') return 'A revanche é só no fim da partida.';
        if (playerId != hostId) return 'Só o anfitrião pede revanche.';
        start(now);
        return null;
      default:
        return 'Ação desconhecida: $tipo.';
    }
  }

  /// Visão serializável de um jogador (só a parte dele: quem
  /// palpita vê o desenho, nunca o tema; quem desenha vê o texto
  /// anterior, nunca a corrente inteira).
  Map<String, Object?> viewFor(String playerId) {
    final aguardando = [
      for (final j in jogadores)
        if (j.conectado && !_enviados.contains(j.id)) j.id,
    ];
    final view = <String, Object?>{
      'gameId': 'desenho',
      'fase': fase,
      'partida': partida,
      'rodada': switch (fase) {
        'tema' || 'desenho' || 'palpite' => _passoAtual + 1,
        'revelacao' => _correnteAtual + 1,
        _ => jogadores.length,
      },
      'totalRodadas': switch (fase) {
        'tema' || 'desenho' || 'palpite' => totalPassos,
        _ => jogadores.length,
      },
      'passoAtual': _passoAtual,
      'totalPassos': totalPassos,
      'correnteAtual': _correnteAtual,
      'totalCorrentes': jogadores.length,
      'passoRevelado': _passoRevelado,
      'meuId': playerId,
      'isHost': playerId == hostId,
      'anfitriaoId': hostId,
      'jogadores': [
        for (final j in jogadores)
          {
            ...j.toJson(),
            'enviou': _enviados.contains(j.id),
            'confirmou': _confirmados.contains(j.id),
          },
      ],
      'placar': partyPlacar(jogadores, pontosRodada: _pontosRodada),
      'confirmados': confirmados,
      'euConfirmei': _confirmados.contains(playerId),
      'todosConfirmaram': partyTodosConfirmaram(jogadores, _confirmados),
      'segundosRestantes': secondsLeft(_ultimoNow),
      'tempoDaFase': _tempoDaFase,
      'relogioPausado': relogioPausado,
      'configuracao': config.toJson(),
      'jaEnviei': _enviados.contains(playerId),
      'aguardando': aguardando,
      'enviados': _enviados.toList(),
    };

    switch (fase) {
      case 'tema':
        view['opcoesTema'] = _opcoesTema[playerId] ?? const <String>[];
        view['temaProprioPermitido'] = config.temaProprio;
        final meu = _correntes.isEmpty
            ? null
            : _correntes[_correnteDoJogador(playerId)][0];
        view['meuTema'] = meu?.texto;
      case 'desenho':
        final corrente = _correnteDoJogador(playerId);
        view['correnteId'] = corrente;
        view['temaParaDesenhar'] =
            _correntes[corrente][_passoAtual - 1]?.texto ?? '';
      case 'palpite':
        final corrente = _correnteDoJogador(playerId);
        view['correnteId'] = corrente;
        view['desenhoParaPalpitar'] =
            _correntes[corrente][_passoAtual - 1]?.desenho ?? desenhoVazio();
        view['meuPalpite'] = _correntes[corrente][_passoAtual]?.texto;
      case 'revelacao':
        final donoId = _autorDoPasso(_correnteAtual, 0);
        view['corrente'] = {
          'donoId': donoId,
          'donoNome': _nome(donoId),
          'passos': [
            for (var s = 0; s <= _passoRevelado; s++)
              if (_correntes[_correnteAtual][s] != null)
                {
                  ..._correntes[_correnteAtual][s]!.toJson(
                    _nome(_correntes[_correnteAtual][s]!.autorId),
                  ),
                  'passo': s,
                  'novo': s == _passoRevelado,
                },
          ],
        };
      case 'votacao':
        view['candidatos'] = [
          for (final (c, s) in _finalistas)
            {
              ..._correntes[c][s]!.toJson(_nome(_correntes[c][s]!.autorId)),
              'passoId': 'c${c}p$s',
              'corrente': c,
              'passo': s,
              'meu': _correntes[c][s]!.autorId == playerId,
            },
        ];
        view['meuVoto'] = _votos[playerId];
      case 'placar':
      case 'fim':
        final destaques = <Map<String, Object?>>[
          for (var c = 0; c < _correntes.length; c++)
            for (var s = 1; s < totalPassos; s++)
              if (_correntes[c][s] != null && _correntes[c][s]!.votos > 0)
                {
                  ..._correntes[c][s]!.toJson(_nome(_correntes[c][s]!.autorId)),
                  'passoId': 'c${c}p$s',
                  'corrente': c,
                  'passo': s,
                },
        ]..sort((a, b) => (b['votos'] as int).compareTo(a['votos'] as int));
        view['destaques'] = destaques.take(3).toList();
        view['acertos'] = _acertos;
    }
    return view;
  }
}
