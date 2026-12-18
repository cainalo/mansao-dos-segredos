/// Motor puro da **Mímica** (sem rede, sem Flutter): turnos de
/// atuação, palpites no feed, pontos por acerto e velocidade.
///
/// Regras da casa (Cainã, 2026-12-17): tempo **só** na hora de
/// atuar/palpitar; o preparo espera o ator tocar "começar" e a
/// revelação só passa quando todo mundo confirmar. Palpite enviado
/// entra no feed e não edita. Se o ator cair, a vez pula sem
/// travar a partida. A palavra é segredo: a visão de quem não atua
/// nunca a contém antes da revelação.
///
/// Ações (`kind`/`tipo`): `comecar` (ator, no preparo), `palpite`
/// (`texto`, quem não atua), `passar` (ator, troca a palavra até o
/// limite), `desistir` (ator encerra a vez), `confirmar`
/// (revelação), `avancar` (anfitrião, emergência) e `revanche`
/// (anfitrião, no fim).
library;

import 'dart:math';

import '../data/mimica_content.dart';
import 'party_common.dart';

/// Palavra criada pela turma na configuração (guardada no aparelho
/// pela tela; viaja na configuração da sala).
class MimicaPalavraTurma {
  const MimicaPalavraTurma({required this.palavra, required this.categoria});

  final String palavra;
  final String categoria;

  Map<String, Object?> toJson() => {'palavra': palavra, 'categoria': categoria};

  factory MimicaPalavraTurma.fromJson(Map<String, Object?> json) =>
      MimicaPalavraTurma(
        palavra: json['palavra'] is String ? json['palavra'] as String : '',
        categoria: json['categoria'] is String
            ? json['categoria'] as String
            : 'acoes',
      );
}

/// Configuração da partida de Mímica (montada pelo anfitrião por
/// etapas na tela).
class MimicaConfig {
  const MimicaConfig({
    this.voltas = 2,
    this.segundosPorVez = 90,
    this.categorias = const [
      'animais',
      'profissoes',
      'acoes',
      'objetos',
      'esportes',
      'comidas',
      'lugares',
      'personagens',
    ],
    this.dificuldade = 'misto',
    this.dicaCategoria = true,
    this.dicaMetade = true,
    this.passesPorVez = 2,
    this.ultimaVoltaDobro = true,
    this.palavrasTurma = const [],
  });

  /// Quantas vezes cada jogador atua (1, 2 ou 3).
  final int voltas;

  /// Tempo de cada vez de atuação (60, 90 ou 120 segundos).
  final int segundosPorVez;

  /// Categorias ligadas (ids de [mimicaCategorias]).
  final List<String> categorias;

  /// `facil` (só dificuldade 1), `misto` (todas) ou `dificil`
  /// (dificuldades 2 e 3).
  final String dificuldade;

  /// Quem palpita vê a categoria da palavra.
  final bool dicaCategoria;

  /// Na metade do tempo aparece dica extra (primeira letra e
  /// quantidade de letras).
  final bool dicaMetade;

  /// Quantas vezes o ator pode passar/trocar a palavra por vez.
  final int passesPorVez;

  /// Pontos em dobro na última volta (quando há mais de uma).
  final bool ultimaVoltaDobro;

  /// Palavras criadas pela turma, misturadas ao banco.
  final List<MimicaPalavraTurma> palavrasTurma;

  MimicaConfig copyWith({
    int? voltas,
    int? segundosPorVez,
    List<String>? categorias,
    String? dificuldade,
    bool? dicaCategoria,
    bool? dicaMetade,
    int? passesPorVez,
    bool? ultimaVoltaDobro,
    List<MimicaPalavraTurma>? palavrasTurma,
  }) => MimicaConfig(
    voltas: voltas ?? this.voltas,
    segundosPorVez: segundosPorVez ?? this.segundosPorVez,
    categorias: categorias ?? this.categorias,
    dificuldade: dificuldade ?? this.dificuldade,
    dicaCategoria: dicaCategoria ?? this.dicaCategoria,
    dicaMetade: dicaMetade ?? this.dicaMetade,
    passesPorVez: passesPorVez ?? this.passesPorVez,
    ultimaVoltaDobro: ultimaVoltaDobro ?? this.ultimaVoltaDobro,
    palavrasTurma: palavrasTurma ?? this.palavrasTurma,
  );

  /// Versão segura da configuração: valores fora do cardápio são
  /// ajustados, categorias inválidas caem fora (sem nenhuma, todas
  /// voltam) e palavras da turma são limpas e deduplicadas.
  MimicaConfig sanitized() {
    final cats = <String>[];
    for (final id in categorias) {
      if (mimicaCategoriaValida(id) && !cats.contains(id)) cats.add(id);
    }
    final turma = <MimicaPalavraTurma>[];
    final vistas = <String>{};
    for (final item in palavrasTurma) {
      final palavra = item.palavra.trim();
      if (palavra.length < 2 || palavra.length > 40) continue;
      if (!vistas.add(partyNormalizar(palavra))) continue;
      turma.add(
        MimicaPalavraTurma(
          palavra: palavra,
          categoria: mimicaCategoriaValida(item.categoria)
              ? item.categoria
              : 'acoes',
        ),
      );
      if (turma.length >= 60) break;
    }
    return MimicaConfig(
      voltas: voltas.clamp(1, 3),
      segundosPorVez: const [60, 90, 120].contains(segundosPorVez)
          ? segundosPorVez
          : 90,
      categorias: cats.isEmpty
          ? [for (final c in mimicaCategorias) c.id]
          : cats,
      dificuldade: const ['facil', 'misto', 'dificil'].contains(dificuldade)
          ? dificuldade
          : 'misto',
      dicaCategoria: dicaCategoria,
      dicaMetade: dicaMetade,
      passesPorVez: passesPorVez.clamp(0, 3),
      ultimaVoltaDobro: ultimaVoltaDobro,
      palavrasTurma: turma,
    );
  }

  Map<String, Object?> toJson() {
    final s = sanitized();
    return {
      'voltas': s.voltas,
      'segundosPorVez': s.segundosPorVez,
      'categorias': s.categorias,
      'dificuldade': s.dificuldade,
      'dicaCategoria': s.dicaCategoria,
      'dicaMetade': s.dicaMetade,
      'passesPorVez': s.passesPorVez,
      'ultimaVoltaDobro': s.ultimaVoltaDobro,
      'palavrasTurma': [for (final p in s.palavrasTurma) p.toJson()],
    };
  }

  factory MimicaConfig.fromJson(Map<String, Object?> json) {
    int inteiro(String chave, int padrao) =>
        json[chave] is num ? (json[chave] as num).round() : padrao;
    bool booleano(String chave, bool padrao) =>
        json[chave] is bool ? json[chave] as bool : padrao;
    return MimicaConfig(
      voltas: inteiro('voltas', 2),
      segundosPorVez: inteiro('segundosPorVez', 90),
      categorias: json['categorias'] is List
          ? [
              for (final c in json['categorias'] as List)
                if (c is String) c,
            ]
          : const MimicaConfig().categorias,
      dificuldade: json['dificuldade'] is String
          ? json['dificuldade'] as String
          : 'misto',
      dicaCategoria: booleano('dicaCategoria', true),
      dicaMetade: booleano('dicaMetade', true),
      passesPorVez: inteiro('passesPorVez', 2),
      ultimaVoltaDobro: booleano('ultimaVoltaDobro', true),
      palavrasTurma: json['palavrasTurma'] is List
          ? [
              for (final p in json['palavrasTurma'] as List)
                if (p is Map)
                  MimicaPalavraTurma.fromJson(
                    p.map((k, v) => MapEntry(k.toString(), v)),
                  ),
            ]
          : const [],
    ).sanitized();
  }
}

/// Um palpite no feed da vez (enviado, não edita).
class MimicaPalpite {
  const MimicaPalpite({
    required this.autorId,
    required this.autorNome,
    required this.texto,
    required this.segundosDecorridos,
  });

  final String autorId;
  final String autorNome;
  final String texto;
  final int segundosDecorridos;

  Map<String, Object?> toJson() => {
    'autorId': autorId,
    'autorNome': autorNome,
    'texto': texto,
    'segundosDecorridos': segundosDecorridos,
  };
}

/// A partida de Mímica em andamento.
class MimicaGame {
  MimicaGame({
    MimicaConfig config = const MimicaConfig(),
    required this.jogadores,
    required this.hostId,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed);

  final MimicaConfig config;
  final List<PartyJogador> jogadores;
  final String hostId;
  final Random _random;

  /// `aguardando`, `preparo`, `atuando`, `revelacao` ou `fim`.
  String fase = 'aguardando';

  /// Volta atual (1..config.voltas) — é a "rodada" da visão.
  int volta = 1;

  List<String> _ordem = [];
  int _indiceAtor = 0;
  MimicaPalavra? _palavra;
  PartySorteio<MimicaPalavra>? _sorteio;
  int _passesRestantes = 0;
  DateTime? _inicioVez;
  DateTime? _prazo;
  final List<MimicaPalpite> _palpites = [];
  String? _acertadorId;
  int? _tempoAcerto;
  String? _motivoFimVez;
  Map<String, int> _pontosVez = {};
  final Set<String> _confirmados = {};

  bool get isFinished => fase == 'fim';
  bool get isStarted => fase != 'aguardando';

  String? get atorId =>
      _ordem.isEmpty ? null : _ordem[_indiceAtor.clamp(0, _ordem.length - 1)];

  PartyJogador? get ator {
    final id = atorId;
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  /// Palavra da vez (uso interno/solo; a visão protege o segredo).
  MimicaPalavra? get palavraAtual => _palavra;

  int get passesRestantes => _passesRestantes;
  List<MimicaPalpite> get palpites => List.unmodifiable(_palpites);
  List<String> get confirmados => _confirmados.toList();
  String? get acertadorId => _acertadorId;
  String? get motivoFimVez => _motivoFimVez;

  PartyJogador? _jogador(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  /// Banco da partida: categorias ligadas + dificuldade + turma.
  List<MimicaPalavra> get _banco {
    bool dificuldadeOk(int d) => switch (config.dificuldade) {
      'facil' => d == 1,
      'dificil' => d >= 2,
      _ => true,
    };
    final banco = [
      for (final palavra in mimicaPalavras)
        if (config.categorias.contains(palavra.categoria) &&
            dificuldadeOk(palavra.dificuldade))
          palavra,
      for (final item in config.palavrasTurma)
        if (config.categorias.contains(item.categoria))
          MimicaPalavra(item.palavra, item.categoria, 2, 'emoji_people', [
            'Palavra criada pela turma: capricha na atuação!',
            'Pense no que essa palavra faz ou parece…',
          ]),
    ];
    return banco.isEmpty ? mimicaPalavras : banco;
  }

  void start(DateTime now) {
    for (final jogador in jogadores) {
      jogador.pontos = 0;
    }
    volta = 1;
    _sorteio = PartySorteio(_banco, _random);
    _novaVolta(now);
  }

  void _novaVolta(DateTime now) {
    _ordem = [for (final jogador in jogadores) jogador.id]..shuffle(_random);
    _indiceAtor = 0;
    _prepararVez(now);
  }

  /// Prepara a vez do ator atual; ator desconectado é pulado (a
  /// partida nunca trava esperando quem caiu). Se ninguém estiver
  /// conectado, fica no preparo esperando reconexão.
  void _prepararVez(DateTime now) {
    var guard = 0;
    while (guard++ <= _ordem.length) {
      final atual = ator;
      if (atual == null) break;
      if (atual.conectado) break;
      if (!_avancarAtor()) break;
    }
    fase = 'preparo';
    _palavra = _sorteio!.proximo();
    _passesRestantes = config.passesPorVez;
    _palpites.clear();
    _acertadorId = null;
    _tempoAcerto = null;
    _motivoFimVez = null;
    _pontosVez = {};
    _confirmados.clear();
    _inicioVez = null;
    _prazo = null;
  }

  /// Move para o próximo ator/volta. `false` quando a partida acabou.
  bool _avancarAtor() {
    if (_indiceAtor < _ordem.length - 1) {
      _indiceAtor++;
      return true;
    }
    if (volta < config.voltas) {
      volta++;
      _ordem = [for (final jogador in jogadores) jogador.id]..shuffle(_random);
      _indiceAtor = 0;
      return true;
    }
    return false;
  }

  void _proximaVezOuFim(DateTime now) {
    if (_avancarAtor()) {
      _prepararVez(now);
    } else {
      fase = 'fim';
      _confirmados.clear();
      _prazo = null;
    }
  }

  int secondsLeft(DateTime now) {
    if (fase != 'atuando' || _prazo == null) return 0;
    final restante = _prazo!.difference(now).inSeconds;
    return restante < 0 ? 0 : restante;
  }

  /// Relógio da atuação: esgotou, revela. Devolve se algo mudou.
  bool tick(DateTime now) {
    if (fase == 'atuando' && _prazo != null && !now.isBefore(_prazo!)) {
      _revelar('tempo');
      return true;
    }
    return false;
  }

  void _revelar(String motivo, {String? acertadorId, DateTime? now}) {
    // Bônus calculado antes de sair da atuação (secondsLeft só
    // conta com o relógio correndo).
    final restante = now == null ? 0 : secondsLeft(now);
    fase = 'revelacao';
    _motivoFimVez = motivo;
    _acertadorId = acertadorId;
    _confirmados.clear();
    _pontosVez = {};
    if (acertadorId != null && now != null && _inicioVez != null) {
      _tempoAcerto = now.difference(_inicioVez!).inSeconds;
      final multiplicador =
          (config.ultimaVoltaDobro &&
              config.voltas > 1 &&
              volta == config.voltas)
          ? 2
          : 1;
      final bonus = (50 * restante / config.segundosPorVez).round();
      final pontosAcertador = (100 + bonus) * multiplicador;
      final pontosAtor = 80 * multiplicador;
      _jogador(acertadorId)?.pontos += pontosAcertador;
      ator?.pontos += pontosAtor;
      _pontosVez = {acertadorId: pontosAcertador, atorId!: pontosAtor};
    }
    _prazo = null;
  }

  /// Presença: ator que cai no preparo é pulado; atuando, a vez
  /// encerra e revela. Na revelação, se os restantes já
  /// confirmaram, avança. Devolve se algo mudou.
  bool setConnected(String playerId, bool conectado, DateTime now) {
    final jogador = _jogador(playerId);
    if (jogador == null || jogador.conectado == conectado) return false;
    jogador.conectado = conectado;
    if (conectado) return true;
    if (playerId == atorId && fase == 'preparo') {
      _proximaVezOuFim(now);
      return true;
    }
    if (playerId == atorId && fase == 'atuando') {
      _revelar('ator_caiu');
      return true;
    }
    if (fase == 'revelacao' && partyTodosConfirmaram(jogadores, _confirmados)) {
      _proximaVezOuFim(now);
      return true;
    }
    return true;
  }

  /// Aplica uma ação; devolve erro legível ou `null` se ok.
  String? handleAction(
    String playerId,
    Map<String, Object?> action,
    DateTime now,
  ) {
    final tipo = action['kind'] ?? action['tipo'];
    if (_jogador(playerId) == null) return 'Você não está nesta partida.';
    switch (tipo) {
      case 'comecar':
        if (fase != 'preparo') return 'A vez já começou.';
        if (playerId != atorId) return 'Só quem vai atuar começa a vez.';
        fase = 'atuando';
        _inicioVez = now;
        _prazo = now.add(Duration(seconds: config.segundosPorVez));
        return null;
      case 'palpite':
        if (fase != 'atuando') return 'Agora não é hora de palpitar.';
        if (playerId == atorId) return 'Quem atua não palpita na própria vez.';
        final texto = action['texto'] is String
            ? (action['texto'] as String).trim()
            : '';
        if (texto.isEmpty) return 'Escreva um palpite.';
        if (texto.length > 60) return 'Palpite muito longo.';
        final decorridos = _inicioVez == null
            ? 0
            : now.difference(_inicioVez!).inSeconds;
        _palpites.add(
          MimicaPalpite(
            autorId: playerId,
            autorNome: _jogador(playerId)!.nome,
            texto: texto,
            segundosDecorridos: decorridos,
          ),
        );
        if (_palavra != null && partyPalpiteAcerta(texto, _palavra!.palavra)) {
          _revelar('acerto', acertadorId: playerId, now: now);
        }
        return null;
      case 'passar':
        if (fase != 'atuando') return 'Só dá para passar atuando.';
        if (playerId != atorId) return 'Só quem atua pode passar.';
        if (_passesRestantes <= 0) return 'Você já usou todos os passes.';
        _passesRestantes--;
        _palavra = _sorteio!.proximo();
        _palpites.clear();
        return null;
      case 'desistir':
        if (playerId != atorId) return 'Só quem atua desiste da vez.';
        if (fase != 'atuando' && fase != 'preparo') {
          return 'Não há vez para desistir agora.';
        }
        _revelar('desistiu');
        return null;
      case 'confirmar':
        if (fase != 'revelacao') return 'Nada para confirmar agora.';
        _confirmados.add(playerId);
        if (partyTodosConfirmaram(jogadores, _confirmados)) {
          _proximaVezOuFim(now);
        }
        return null;
      case 'avancar':
        if (playerId != hostId) return 'Só o anfitrião pode avançar.';
        if (fase == 'preparo') {
          _proximaVezOuFim(now);
          return null;
        }
        if (fase == 'atuando') {
          _revelar('tempo');
          return null;
        }
        if (fase == 'revelacao') {
          _proximaVezOuFim(now);
          return null;
        }
        return 'Nada para avançar agora.';
      case 'revanche':
      case 'jogar_de_novo':
        if (fase != 'fim') return 'A partida ainda não acabou.';
        if (playerId != hostId) return 'Só o anfitrião pede revanche.';
        start(now);
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }

  String? _dicaExtra(DateTime now) {
    if (!config.dicaMetade || fase != 'atuando' || _palavra == null) {
      return null;
    }
    if (_inicioVez == null) return null;
    final decorridos = now.difference(_inicioVez!).inSeconds;
    if (decorridos * 2 < config.segundosPorVez) return null;
    final palavra = _palavra!.palavra;
    final letras = palavra.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '').length;
    return 'Começa com "${palavra[0].toUpperCase()}" • $letras letras';
  }

  /// Visão serializável de um jogador. A palavra só aparece para o
  /// ator (preparo/atuação) e para todos na revelação/fim.
  Map<String, Object?> viewFor(String playerId, DateTime now) {
    final souAtor = playerId == atorId;
    final revelada = fase == 'revelacao' || fase == 'fim';
    final mostrarPalavra = _palavra != null && (souAtor || revelada);
    final mostrarCategoria =
        _palavra != null && (souAtor || revelada || config.dicaCategoria);
    final acertador = _acertadorId == null ? null : _jogador(_acertadorId!);
    return {
      'gameId': 'mimica',
      'fase': fase,
      'rodada': volta,
      'volta': volta,
      'totalRodadas': config.voltas,
      'totalVoltas': config.voltas,
      'meuId': playerId,
      'isHost': playerId == hostId,
      'jogadores': [for (final j in jogadores) j.toJson()],
      'placar': partyPlacar(jogadores, pontosRodada: _pontosVez),
      'confirmados': confirmados,
      'euConfirmei': _confirmados.contains(playerId),
      'todosConfirmaram': partyTodosConfirmaram(jogadores, _confirmados),
      'segundosRestantes': secondsLeft(now),
      'tempoDaFase': fase == 'atuando' ? config.segundosPorVez : 0,
      'atorId': atorId,
      'atorNome': ator?.nome,
      'souAtor': souAtor,
      'palavra': mostrarPalavra ? _palavra!.palavra : null,
      'categoria': mostrarCategoria ? _palavra!.categoria : null,
      'categoriaNome': mostrarCategoria
          ? mimicaCategoriaNome(_palavra!.categoria)
          : null,
      'dificuldade': mostrarPalavra ? _palavra!.dificuldade : null,
      'icone': mostrarPalavra ? _palavra!.icone : null,
      'dicaExtra': souAtor ? null : _dicaExtra(now),
      'passesRestantes': _passesRestantes,
      'possoPassar': souAtor && fase == 'atuando' && _passesRestantes > 0,
      'palpites': [for (final p in _palpites) p.toJson()],
      'acertadorId': _acertadorId,
      'acertadorNome': acertador?.nome,
      'tempoAcerto': _tempoAcerto,
      'motivoFimVez': _motivoFimVez,
      'pontosVez': _pontosVez,
      'ultimaVoltaDobroAtiva':
          config.ultimaVoltaDobro &&
          config.voltas > 1 &&
          volta == config.voltas,
      'configuracao': config.toJson(),
      'finalizada': isFinished,
    };
  }
}
