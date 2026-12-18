/// Motor puro do **Quem sou eu?** (identidade secreta na testa:
/// todo mundo vê a sua, menos você).
///
/// Rodada: cada jogador recebe uma identidade secreta. Na tela de
/// cada um aparecem as identidades de todos os outros e a própria
/// como "???". Em turnos, quem está na vez faz UMA pergunta de
/// sim/não — pronta (o app responde na hora pelos atributos da
/// identidade) ou livre (a turma vota Sim/Não/Não sei e a maioria
/// decide) —, palpita a própria identidade ou passa. Acertou: sai
/// da rotação (mas continua respondendo perguntas livres) e pontua
/// conforme as perguntas usadas; errou: perde a vez e o palpite
/// fica no histórico público. Quem atinge o teto de perguntas tem
/// uma última vez só para palpitar ou passar. A rodada acaba
/// quando todos acertaram ou encerraram; a revelação (deitada)
/// mostra tudo e só avança quando todos confirmarem.
///
/// Regras da casa: tempo **só** na vez de perguntar/palpitar
/// (configurável, pode desligar; estourou, passa a vez); resposta
/// da turma e revelação avançam por voto/confirmação de todos os
/// conectados; pergunta e palpite enviados travam; desconectado
/// não trava nada (pula a vez, não segura voto nem confirmação) e
/// volta para a partida ao reconectar. A cena de explicação pausa
/// o relógio da vez (`cena_aberta`/`cena_fechada`).
///
/// Segredo: [viewFor] nunca contém a identidade do próprio jogador
/// antes de ele acertar ou da revelação — nem o nome, nem a
/// categoria. É essa visão (e só ela) que viaja para cada celular.
library;

import 'dart:math';

import '../data/quem_sou_eu_content.dart';
import 'party_common.dart';

/// Fases da partida.
enum QuemSouEuFase { aguardando, vez, resposta, revelacao, fim }

/// Identidade criada pela turma na configuração (nome + categoria).
///
/// Não tem atributos: perguntas prontas respondem "não sei" para
/// ela — quem responde de verdade é a turma, nas perguntas livres.
class QuemSouEuIdentidadeTurma {
  const QuemSouEuIdentidadeTurma({
    required this.nome,
    this.categoria = quemSouEuCategoriaTurma,
  });

  final String nome;

  /// Categoria de exibição: uma do banco ou `turma` ("Da turma").
  final String categoria;

  Map<String, Object?> toJson() => {'nome': nome, 'categoria': categoria};

  static QuemSouEuIdentidadeTurma? fromJson(Object? json) {
    if (json is! Map) return null;
    final nome = json['nome'];
    if (nome is! String || nome.trim().isEmpty) return null;
    final categoria = json['categoria'];
    return QuemSouEuIdentidadeTurma(
      nome: nome.trim(),
      categoria: categoria is String && categoria.isNotEmpty
          ? categoria
          : quemSouEuCategoriaTurma,
    );
  }
}

/// Configuração da partida, montada pelo anfitrião por etapas.
class QuemSouEuConfig {
  const QuemSouEuConfig({
    this.rodadas = 2,
    this.categorias = const [
      'animais',
      'profissoes',
      'contos',
      'historicas',
      'objetos',
      'natureza',
    ],
    this.tetoPerguntas = 15,
    this.segundosVez = 90,
    this.perguntaLivre = true,
    this.identidadesTurma = const [],
  });

  /// Rodadas da partida (1 a 3 na tela).
  final int rodadas;

  /// Categorias do banco ligadas. Vazia = só identidades da turma
  /// (se também não houver da turma, o saneamento religa todas).
  final List<String> categorias;

  /// Teto de perguntas por jogador em cada rodada (10/15/20).
  final int tetoPerguntas;

  /// Tempo da vez de perguntar/palpitar, em segundos. `0` = sem
  /// tempo (a vez só passa na ação do jogador).
  final int segundosVez;

  /// Pergunta livre ligada? Desligada, só perguntas prontas.
  final bool perguntaLivre;

  /// Identidades criadas pela turma: entram sempre no sorteio,
  /// além das categorias ligadas.
  final List<QuemSouEuIdentidadeTurma> identidadesTurma;

  QuemSouEuConfig copyWith({
    int? rodadas,
    List<String>? categorias,
    int? tetoPerguntas,
    int? segundosVez,
    bool? perguntaLivre,
    List<QuemSouEuIdentidadeTurma>? identidadesTurma,
  }) => QuemSouEuConfig(
    rodadas: rodadas ?? this.rodadas,
    categorias: categorias ?? this.categorias,
    tetoPerguntas: tetoPerguntas ?? this.tetoPerguntas,
    segundosVez: segundosVez ?? this.segundosVez,
    perguntaLivre: perguntaLivre ?? this.perguntaLivre,
    identidadesTurma: identidadesTurma ?? this.identidadesTurma,
  );

  /// Versão segura: valores fora do razoável são presos a limites
  /// jogáveis em vez de quebrarem a partida.
  QuemSouEuConfig sanitized() {
    final idsValidos = quemSouEuCategorias.map((c) => c.id).toSet();
    final categoriasLimpas = <String>[];
    for (final id in categorias) {
      if (idsValidos.contains(id) && !categoriasLimpas.contains(id)) {
        categoriasLimpas.add(id);
      }
    }
    final turmaLimpa = <QuemSouEuIdentidadeTurma>[];
    final nomesVistos = <String>{};
    for (final identidade in identidadesTurma) {
      final nome = identidade.nome.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (nome.length < 2 || nome.length > 40) continue;
      if (!nomesVistos.add(partyNormalizar(nome))) continue;
      final categoria =
          idsValidos.contains(identidade.categoria) ||
              identidade.categoria == quemSouEuCategoriaTurma
          ? identidade.categoria
          : quemSouEuCategoriaTurma;
      turmaLimpa.add(
        QuemSouEuIdentidadeTurma(nome: nome, categoria: categoria),
      );
      if (turmaLimpa.length >= 60) break;
    }
    return QuemSouEuConfig(
      rodadas: rodadas.clamp(1, 3),
      categorias: categoriasLimpas.isEmpty && turmaLimpa.isEmpty
          ? [for (final c in quemSouEuCategorias) c.id]
          : categoriasLimpas,
      tetoPerguntas: tetoPerguntas.clamp(5, 30),
      segundosVez: segundosVez <= 0 ? 0 : segundosVez.clamp(15, 300),
      perguntaLivre: perguntaLivre,
      identidadesTurma: turmaLimpa,
    );
  }

  Map<String, Object?> toJson() => {
    'rodadas': rodadas,
    'categorias': categorias,
    'tetoPerguntas': tetoPerguntas,
    'segundosVez': segundosVez,
    'perguntaLivre': perguntaLivre,
    'identidadesTurma': [for (final i in identidadesTurma) i.toJson()],
  };

  factory QuemSouEuConfig.fromJson(Map<String, Object?> json) {
    int inteiro(String chave, int padrao) {
      final valor = json[chave];
      return valor is num ? valor.round() : padrao;
    }

    final categoriasBrutas = json['categorias'];
    final turmaBruta = json['identidadesTurma'];
    return QuemSouEuConfig(
      rodadas: inteiro('rodadas', 2),
      categorias: categoriasBrutas is List
          ? [
              for (final c in categoriasBrutas)
                if (c is String) c,
            ]
          : const QuemSouEuConfig().categorias,
      tetoPerguntas: inteiro('tetoPerguntas', 15),
      segundosVez: inteiro('segundosVez', 90),
      perguntaLivre: json['perguntaLivre'] != false,
      identidadesTurma: turmaBruta is List
          ? [
              for (final item in turmaBruta)
                ?QuemSouEuIdentidadeTurma.fromJson(item),
            ]
          : const [],
    ).sanitized();
  }
}

/// Identidade em jogo numa rodada (do banco ou da turma).
class _IdentidadeRodada {
  const _IdentidadeRodada({
    required this.nome,
    required this.categoria,
    required this.atributos,
    required this.daTurma,
  });

  final String nome;
  final String categoria;

  /// Atributos verdadeiros; `null` = identidade da turma (pergunta
  /// pronta responde "não sei").
  final Set<String>? atributos;

  final bool daTurma;
}

/// Estado de um jogador dentro da rodada.
class _EstadoRodada {
  _EstadoRodada(this.identidade);

  final _IdentidadeRodada identidade;
  int perguntasFeitas = 0;
  bool acertou = false;

  /// Saiu da rotação sem acertar (teto + chance final usada).
  bool encerrado = false;
  int pontosRodada = 0;

  /// Perguntas prontas já feitas (não pode repetir).
  final Set<String> perguntasProntasFeitas = {};

  /// Histórico público: perguntas e respostas, palpites e passadas.
  final List<Map<String, Object?>> historico = [];

  bool get foraDaRotacao => acertou || encerrado;
}

/// Pergunta livre esperando o voto da turma.
class _PerguntaLivre {
  _PerguntaLivre({required this.autorId, required this.texto});

  final String autorId;
  final String texto;

  /// Voto de cada jogador ('sim', 'nao' ou 'nao_sei'); travado.
  final Map<String, String> votos = {};
}

/// Partida de Quem sou eu? em andamento.
class QuemSouEuGame {
  QuemSouEuGame({
    required QuemSouEuConfig config,
    required List<PartyJogador> jogadores,
    required this.hostId,
    int? seed,
  }) : config = config.sanitized(),
       jogadores = List.unmodifiable(jogadores),
       _random = Random(seed) {
    if (jogadores.length < 3 || jogadores.length > 12) {
      throw ArgumentError('Quem sou eu? precisa de 3 a 12 jogadores.');
    }
    final ids = <String>{};
    for (final jogador in jogadores) {
      if (jogador.id.trim().isEmpty || !ids.add(jogador.id)) {
        throw ArgumentError('Jogadores precisam de ids únicos e não vazios.');
      }
      final nome = jogador.nome.trim();
      if (nome.isEmpty || nome.length > 24) {
        throw ArgumentError('Nome de jogador precisa de 1 a 24 caracteres.');
      }
    }
    if (!ids.contains(hostId)) {
      throw ArgumentError('O anfitrião precisa estar entre os jogadores.');
    }
    _pool = [
      for (final identidade in quemSouEuIdentidadesDasCategorias(
        this.config.categorias,
      ))
        _IdentidadeRodada(
          nome: identidade.nome,
          categoria: identidade.categoria,
          atributos: identidade.atributos,
          daTurma: false,
        ),
      for (final identidade in this.config.identidadesTurma)
        _IdentidadeRodada(
          nome: identidade.nome,
          categoria: identidade.categoria,
          atributos: null,
          daTurma: true,
        ),
    ];
    if (_pool.isEmpty) {
      throw ArgumentError('Nenhuma identidade disponível para sortear.');
    }
    _baralho = [..._pool]..shuffle(_random);
  }

  final QuemSouEuConfig config;
  final List<PartyJogador> jogadores;
  final String hostId;
  final Random _random;

  late final List<_IdentidadeRodada> _pool;

  /// Baralho de identidades: sorteia sem repetir enquanto houver
  /// inéditas; quando acaba, reembaralha.
  List<_IdentidadeRodada> _baralho = [];

  QuemSouEuFase _fase = QuemSouEuFase.aguardando;
  int _rodada = 0;
  final Map<String, _EstadoRodada> _estados = {};
  String? _vezDe;
  _PerguntaLivre? _perguntaAtual;
  final Set<String> _confirmados = {};
  int _acertosNaRodada = 0;

  /// Prazo da vez atual (só na fase `vez` com tempo ligado).
  DateTime? _prazoVez;

  /// Jogadores com a cena de explicação aberta: o relógio da vez
  /// pausa enquanto houver alguém lendo.
  final Set<String> _cenasAbertas = {};
  Duration? _restanteCongelado;

  QuemSouEuFase get fase => _fase;
  int get rodada => _rodada;
  int get totalRodadas => config.rodadas;
  bool get isFinished => _fase == QuemSouEuFase.fim;
  bool get isStarted => _fase != QuemSouEuFase.aguardando;
  String? get vezDe => _vezDe;
  List<String> get confirmados => _confirmados.toList();
  bool confirmou(String playerId) => _confirmados.contains(playerId);
  bool get todosConfirmaram => partyTodosConfirmaram(jogadores, _confirmados);
  bool get relogioPausado => _cenasAbertas.isNotEmpty;

  PartyJogador? _jogador(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  /// Identidade secreta de um jogador na rodada atual.
  ///
  /// Uso interno do modo solo: os bots veem a testa do humano como
  /// numa mesa de verdade, então precisam saber a identidade dele
  /// para responder às perguntas livres. **Nunca** entra na visão
  /// de rede ([viewFor] preserva o segredo).
  ({String nome, String categoria, Set<String>? atributos, bool daTurma})?
  identidadeSecretaDe(String playerId) {
    final estado = _estados[playerId];
    if (estado == null) return null;
    final identidade = estado.identidade;
    return (
      nome: identidade.nome,
      categoria: identidade.categoria,
      atributos: identidade.atributos,
      daTurma: identidade.daTurma,
    );
  }

  /// Começa a partida (rodada 1). Chamar de novo reinicia do zero.
  void start(DateTime now) {
    for (final jogador in jogadores) {
      jogador.pontos = 0;
    }
    _rodada = 0;
    _comecarRodada(now);
  }

  void _comecarRodada(DateTime now) {
    _rodada++;
    _estados.clear();
    _confirmados.clear();
    _perguntaAtual = null;
    _acertosNaRodada = 0;
    final sorteadas = _sortearIdentidades(jogadores.length);
    for (var i = 0; i < jogadores.length; i++) {
      _estados[jogadores[i].id] = _EstadoRodada(sorteadas[i]);
    }
    // Quem começa gira a cada rodada, para ninguém ter vantagem
    // fixa de ser o primeiro a perguntar.
    final inicio = (_rodada - 1) % jogadores.length;
    _vezDe = null;
    _fase = QuemSouEuFase.vez;
    _avancarVez(now, aPartirDe: inicio - 1);
  }

  /// Sorteia [quantidade] identidades distintas quando o pool
  /// permite; com pool menor que a mesa (só identidades da turma,
  /// por exemplo), repete o mínimo necessário.
  List<_IdentidadeRodada> _sortearIdentidades(int quantidade) {
    final sorteadas = <_IdentidadeRodada>[];
    while (sorteadas.length < quantidade) {
      if (_baralho.isEmpty) {
        _baralho = [..._pool]..shuffle(_random);
      }
      final candidata = _baralho.removeLast();
      if (sorteadas.contains(candidata) && _pool.length >= quantidade) {
        // Já saiu nesta rodada e há inéditas: guarda para depois.
        _baralho.insert(0, candidata);
        final outra = _baralho.firstWhere(
          (i) => !sorteadas.contains(i),
          orElse: () => candidata,
        );
        _baralho.remove(outra);
        sorteadas.add(outra);
      } else {
        sorteadas.add(candidata);
      }
    }
    return sorteadas;
  }

  /// Passa a vez para o próximo jogador conectado ainda na
  /// rotação, a partir do índice [aPartirDe] (exclusivo). Se todo
  /// mundo conectado já acertou/encerrou, a rodada vai para a
  /// revelação — desconectado não segura a rodada.
  void _avancarVez(DateTime now, {int? aPartirDe}) {
    _perguntaAtual = null;
    final conectadosNaRotacao = jogadores.where(
      (j) => j.conectado && !_estados[j.id]!.foraDaRotacao,
    );
    if (conectadosNaRotacao.isEmpty) {
      _vezDe = null;
      _prazoVez = null;
      _restanteCongelado = null;
      _confirmados.clear();
      _fase = QuemSouEuFase.revelacao;
      return;
    }
    final atual = aPartirDe ?? jogadores.indexWhere((j) => j.id == _vezDe);
    for (var passo = 1; passo <= jogadores.length; passo++) {
      final candidato = jogadores[(atual + passo) % jogadores.length];
      if (candidato.conectado && !_estados[candidato.id]!.foraDaRotacao) {
        _vezDe = candidato.id;
        break;
      }
    }
    _fase = QuemSouEuFase.vez;
    _armarRelogioDaVez(now);
  }

  void _armarRelogioDaVez(DateTime now) {
    if (config.segundosVez <= 0) {
      _prazoVez = null;
      _restanteCongelado = null;
    } else if (_cenasAbertas.isNotEmpty) {
      _prazoVez = null;
      _restanteCongelado = Duration(seconds: config.segundosVez);
    } else {
      _prazoVez = now.add(Duration(seconds: config.segundosVez));
      _restanteCongelado = null;
    }
  }

  /// Segundos restantes da vez (0 fora da fase `vez` ou sem tempo).
  int secondsLeft(DateTime now) {
    if (_fase != QuemSouEuFase.vez || config.segundosVez <= 0) return 0;
    final congelado = _restanteCongelado;
    if (congelado != null) {
      return (congelado.inMilliseconds / 1000).ceil();
    }
    final prazo = _prazoVez;
    if (prazo == null) return 0;
    final restante = prazo.difference(now).inMilliseconds;
    if (restante <= 0) return 0;
    return (restante / 1000).ceil();
  }

  /// Avança o relógio: estourou o tempo da vez, a vez passa.
  /// Devolve `true` se algo mudou.
  bool tick(DateTime now) {
    if (_fase != QuemSouEuFase.vez) return false;
    if (config.segundosVez <= 0 || _cenasAbertas.isNotEmpty) return false;
    final prazo = _prazoVez;
    if (prazo == null || now.isBefore(prazo)) return false;
    final estado = _estados[_vezDe]!;
    estado.historico.add({
      'tipo': 'passou',
      'motivo': 'tempo',
      'texto': 'O tempo acabou e a vez passou.',
    });
    if (estado.perguntasFeitas >= config.tetoPerguntas) {
      estado.encerrado = true;
    }
    _avancarVez(now);
    return true;
  }

  /// Presença vinda da rede. Desconectado não trava: pula a vez,
  /// não segura voto da pergunta livre nem confirmação da
  /// revelação. Devolve `true` se algo mudou.
  bool setConnected(String playerId, bool conectado, DateTime now) {
    final jogador = _jogador(playerId);
    if (jogador == null || jogador.conectado == conectado) return false;
    jogador.conectado = conectado;
    if (!conectado) {
      _cenasAbertas.remove(playerId);
      if (_cenasAbertas.isEmpty && _restanteCongelado != null) {
        _prazoVez = now.add(_restanteCongelado!);
        _restanteCongelado = null;
      }
      if (_fase == QuemSouEuFase.vez && _vezDe == playerId) {
        _avancarVez(now);
      } else if (_fase == QuemSouEuFase.resposta) {
        _talvezResolverPerguntaLivre(now);
      } else if (_fase == QuemSouEuFase.revelacao && todosConfirmaram) {
        _proximaEtapa(now);
      }
    }
    return true;
  }

  /// Aplica uma ação de um jogador. Devolve erro legível ou `null`
  /// se a ação valeu. Ações (`kind`):
  ///
  /// - `pergunta_pronta` (`perguntaId`): pergunta de sim/não do
  ///   conjunto fechado; o app responde pelos atributos.
  /// - `pergunta_livre` (`texto`): pergunta escrita; a turma vota.
  /// - `votar_resposta` (`voto`: `sim`/`nao`/`nao_sei`): voto
  ///   travado na pergunta livre do outro.
  /// - `palpite` (`texto`): chuta a própria identidade.
  /// - `passar`: passa a vez.
  /// - `confirmar`: confirma a revelação (todos confirmando, avança).
  /// - `cena_aberta`/`cena_fechada`: explicação na tela pausa o
  ///   relógio da vez.
  /// - `avancar`: só o anfitrião, saída de emergência (resolve a
  ///   pergunta livre com os votos atuais, passa a vez ou força a
  ///   próxima etapa da revelação).
  /// - `revanche` (alias `jogar_de_novo`): só o anfitrião, no fim.
  String? handleAction(
    String playerId,
    Map<String, Object?> action,
    DateTime now,
  ) {
    final jogador = _jogador(playerId);
    if (jogador == null) return 'Jogador não está na partida.';
    switch (action['kind']) {
      case 'pergunta_pronta':
        final perguntaId = action['perguntaId'];
        return _perguntaPronta(
          playerId,
          perguntaId is String ? perguntaId : '',
          now,
        );
      case 'pergunta_livre':
        final texto = action['texto'];
        return _perguntaLivre(playerId, texto is String ? texto : '', now);
      case 'votar_resposta':
        final voto = action['voto'];
        return _votarResposta(playerId, voto is String ? voto : '', now);
      case 'palpite':
        final texto = action['texto'];
        return _palpite(playerId, texto is String ? texto : '', now);
      case 'passar':
        return _passar(playerId, now);
      case 'confirmar':
        return _confirmar(playerId, now);
      case 'cena_aberta':
        return _cena(playerId, true, now);
      case 'cena_fechada':
        return _cena(playerId, false, now);
      case 'avancar':
        return _avancarEmergencia(playerId, now);
      case 'revanche':
      case 'jogar_de_novo':
        if (_fase != QuemSouEuFase.fim) {
          return 'A revanche só vale no fim da partida.';
        }
        if (playerId != hostId) {
          return 'Só o anfitrião pode pedir revanche.';
        }
        start(now);
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }

  String? _exigirVez(String playerId) {
    if (_fase != QuemSouEuFase.vez) return 'Não é hora de perguntar agora.';
    if (_vezDe != playerId) return 'Ainda não é a sua vez.';
    return null;
  }

  String? _perguntaPronta(String playerId, String perguntaId, DateTime now) {
    final erro = _exigirVez(playerId);
    if (erro != null) return erro;
    final estado = _estados[playerId]!;
    if (estado.perguntasFeitas >= config.tetoPerguntas) {
      return 'Você já usou todas as perguntas: agora é palpitar ou passar.';
    }
    final pergunta = quemSouEuPerguntaPorId(perguntaId);
    if (pergunta == null) return 'Pergunta desconhecida.';
    if (!estado.perguntasProntasFeitas.add(perguntaId)) {
      return 'Você já fez essa pergunta.';
    }
    final atributos = estado.identidade.atributos;
    final resposta = atributos == null
        ? 'nao_sei'
        : (atributos.contains(perguntaId) ? 'sim' : 'nao');
    estado.perguntasFeitas++;
    estado.historico.add({
      'tipo': 'pronta',
      'perguntaId': perguntaId,
      'pergunta': pergunta.texto,
      'resposta': resposta,
    });
    _avancarVez(now);
    return null;
  }

  String? _perguntaLivre(String playerId, String textoBruto, DateTime now) {
    final erro = _exigirVez(playerId);
    if (erro != null) return erro;
    if (!config.perguntaLivre) {
      return 'Pergunta livre está desligada nesta partida.';
    }
    final estado = _estados[playerId]!;
    if (estado.perguntasFeitas >= config.tetoPerguntas) {
      return 'Você já usou todas as perguntas: agora é palpitar ou passar.';
    }
    var texto = textoBruto.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (texto.length < 3) return 'Escreva uma pergunta de sim ou não.';
    if (texto.length > 120) return 'Pergunta muito longa (máx. 120 letras).';
    if (!texto.endsWith('?')) texto = '$texto?';
    estado.perguntasFeitas++;
    _perguntaAtual = _PerguntaLivre(autorId: playerId, texto: texto);
    _fase = QuemSouEuFase.resposta;
    _prazoVez = null;
    _restanteCongelado = null;
    // Sem ninguém conectado para votar, resolve na hora.
    _talvezResolverPerguntaLivre(now);
    return null;
  }

  String? _votarResposta(String playerId, String voto, DateTime now) {
    if (_fase != QuemSouEuFase.resposta || _perguntaAtual == null) {
      return 'Não há pergunta esperando resposta.';
    }
    if (voto != 'sim' && voto != 'nao' && voto != 'nao_sei') {
      return 'Voto inválido.';
    }
    final pergunta = _perguntaAtual!;
    if (pergunta.autorId == playerId) {
      return 'Quem perguntou não vota na própria pergunta.';
    }
    if (pergunta.votos.containsKey(playerId)) {
      return 'Seu voto já foi registrado.';
    }
    pergunta.votos[playerId] = voto;
    _talvezResolverPerguntaLivre(now);
    return null;
  }

  /// Resolve a pergunta livre quando todos os conectados (menos o
  /// autor) votaram: maioria de sim/não decide, empate é "não sei".
  void _talvezResolverPerguntaLivre(DateTime now) {
    final pergunta = _perguntaAtual;
    if (_fase != QuemSouEuFase.resposta || pergunta == null) return;
    final votantes = jogadores.where(
      (j) => j.conectado && j.id != pergunta.autorId,
    );
    if (!votantes.every((j) => pergunta.votos.containsKey(j.id))) return;
    var sim = 0, nao = 0, naoSei = 0;
    for (final voto in pergunta.votos.values) {
      if (voto == 'sim') sim++;
      if (voto == 'nao') nao++;
      if (voto == 'nao_sei') naoSei++;
    }
    final resposta = sim > nao ? 'sim' : (nao > sim ? 'nao' : 'nao_sei');
    _estados[pergunta.autorId]!.historico.add({
      'tipo': 'livre',
      'pergunta': pergunta.texto,
      'resposta': resposta,
      'votosSim': sim,
      'votosNao': nao,
      'votosNaoSei': naoSei,
      'votos': [
        for (final entrada in pergunta.votos.entries)
          {'jogadorId': entrada.key, 'voto': entrada.value},
      ],
    });
    _avancarVez(now);
  }

  String? _palpite(String playerId, String textoBruto, DateTime now) {
    final erro = _exigirVez(playerId);
    if (erro != null) return erro;
    final texto = textoBruto.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (texto.length < 2) return 'Escreva seu palpite.';
    if (texto.length > 60) return 'Palpite muito longo (máx. 60 letras).';
    final estado = _estados[playerId]!;
    final acertou = partyPalpiteAcerta(texto, estado.identidade.nome);
    if (acertou) {
      estado.acertou = true;
      _acertosNaRodada++;
      var pontos = 200 - 10 * estado.perguntasFeitas;
      if (pontos < 50) pontos = 50;
      if (_acertosNaRodada == 1) pontos += 50;
      estado.pontosRodada = pontos;
      _jogador(playerId)!.pontos += pontos;
    } else if (estado.perguntasFeitas >= config.tetoPerguntas) {
      estado.encerrado = true;
    }
    estado.historico.add({
      'tipo': 'palpite',
      'palpite': texto,
      'acertou': acertou,
      if (acertou) 'pontos': estado.pontosRodada,
    });
    _avancarVez(now);
    return null;
  }

  String? _passar(String playerId, DateTime now) {
    final erro = _exigirVez(playerId);
    if (erro != null) return erro;
    final estado = _estados[playerId]!;
    estado.historico.add({'tipo': 'passou', 'texto': 'Passou a vez.'});
    if (estado.perguntasFeitas >= config.tetoPerguntas) {
      estado.encerrado = true;
    }
    _avancarVez(now);
    return null;
  }

  String? _confirmar(String playerId, DateTime now) {
    if (_fase != QuemSouEuFase.revelacao) {
      return 'Nada para confirmar agora.';
    }
    _confirmados.add(playerId);
    if (todosConfirmaram) _proximaEtapa(now);
    return null;
  }

  void _proximaEtapa(DateTime now) {
    _confirmados.clear();
    if (_rodada >= config.rodadas) {
      _fase = QuemSouEuFase.fim;
      _vezDe = null;
      _prazoVez = null;
      _restanteCongelado = null;
    } else {
      _comecarRodada(now);
    }
  }

  String? _cena(String playerId, bool aberta, DateTime now) {
    if (aberta) {
      if (_cenasAbertas.isEmpty &&
          _fase == QuemSouEuFase.vez &&
          _prazoVez != null) {
        final restante = _prazoVez!.difference(now);
        _restanteCongelado = restante.isNegative ? Duration.zero : restante;
        _prazoVez = null;
      }
      _cenasAbertas.add(playerId);
    } else {
      _cenasAbertas.remove(playerId);
      if (_cenasAbertas.isEmpty && _restanteCongelado != null) {
        _prazoVez = now.add(_restanteCongelado!);
        _restanteCongelado = null;
      }
    }
    return null;
  }

  String? _avancarEmergencia(String playerId, DateTime now) {
    if (playerId != hostId) return 'Só o anfitrião pode forçar o avanço.';
    switch (_fase) {
      case QuemSouEuFase.vez:
        final estado = _estados[_vezDe]!;
        estado.historico.add({
          'tipo': 'passou',
          'texto': 'O anfitrião passou a vez.',
        });
        if (estado.perguntasFeitas >= config.tetoPerguntas) {
          estado.encerrado = true;
        }
        _avancarVez(now);
        return null;
      case QuemSouEuFase.resposta:
        // Resolve com os votos que já chegaram.
        final pergunta = _perguntaAtual!;
        for (final jogador in jogadores) {
          if (jogador.id != pergunta.autorId) {
            pergunta.votos.putIfAbsent(jogador.id, () => 'nao_sei');
          }
        }
        _talvezResolverPerguntaLivre(now);
        return null;
      case QuemSouEuFase.revelacao:
        _proximaEtapa(now);
        return null;
      case QuemSouEuFase.aguardando:
      case QuemSouEuFase.fim:
        return 'Nada para avançar agora.';
    }
  }

  /// Visão serializável da partida para um jogador — a única coisa
  /// que viaja para o celular dele. A própria identidade só aparece
  /// depois de acertar ou na revelação/fim.
  Map<String, Object?> viewFor(String playerId, DateTime now) {
    final eu = _jogador(playerId);
    final meuEstado = _estados[playerId];
    final revelarTudo =
        _fase == QuemSouEuFase.revelacao || _fase == QuemSouEuFase.fim;
    final pergunta = _perguntaAtual;
    return {
      'gameId': 'quem-sou-eu',
      'fase': _fase.name,
      'rodada': _rodada == 0 ? 1 : _rodada,
      'totalRodadas': config.rodadas,
      'meuId': playerId,
      'isHost': playerId == hostId,
      'hostId': hostId,
      'configuracao': config.toJson(),
      'tetoPerguntas': config.tetoPerguntas,
      'perguntaLivreLigada': config.perguntaLivre,
      'jogadores': [
        for (final jogador in jogadores) _jogadorView(jogador, playerId),
      ],
      'placar': partyPlacar(
        jogadores,
        pontosRodada: {
          for (final jogador in jogadores)
            jogador.id: _estados[jogador.id]?.pontosRodada ?? 0,
        },
      ),
      'confirmados': confirmados,
      'euConfirmei': confirmou(playerId),
      'todosConfirmaram': todosConfirmaram,
      'segundosRestantes': secondsLeft(now),
      'tempoDaFase': _fase == QuemSouEuFase.vez ? config.segundosVez : 0,
      'relogioPausado': relogioPausado,
      'vezDe': _vezDe,
      'minhaVez': _fase == QuemSouEuFase.vez && _vezDe == playerId,
      'podePerguntar':
          meuEstado != null &&
          !meuEstado.foraDaRotacao &&
          meuEstado.perguntasFeitas < config.tetoPerguntas,
      'chanceFinal':
          meuEstado != null &&
          !meuEstado.foraDaRotacao &&
          meuEstado.perguntasFeitas >= config.tetoPerguntas,
      'perguntasProntas': [
        for (final p in quemSouEuPerguntas)
          {
            'id': p.id,
            'texto': p.texto,
            'jaPerguntei':
                meuEstado?.perguntasProntasFeitas.contains(p.id) ?? false,
          },
      ],
      'perguntaAtual': pergunta == null
          ? null
          : {
              'autorId': pergunta.autorId,
              'texto': pergunta.texto,
              'votaram': pergunta.votos.keys.toList(),
              'meuVoto': pergunta.votos[playerId],
              'souAutor': pergunta.autorId == playerId,
            },
      'revelacao': revelarTudo
          ? [
              for (final jogador in jogadores)
                {
                  'jogadorId': jogador.id,
                  'nome': jogador.nome,
                  'identidade': _estados[jogador.id]?.identidade.nome,
                  'categoria': _estados[jogador.id]?.identidade.categoria,
                  'categoriaNome': quemSouEuNomeCategoria(
                    _estados[jogador.id]?.identidade.categoria ?? '',
                  ),
                  'perguntasFeitas': _estados[jogador.id]?.perguntasFeitas,
                  'acertou': _estados[jogador.id]?.acertou ?? false,
                  'pontosRodada': _estados[jogador.id]?.pontosRodada ?? 0,
                },
            ]
          : const [],
      'vencedorId': _fase == QuemSouEuFase.fim && eu != null
          ? partyPlacar(jogadores).first['id']
          : null,
    };
  }

  Map<String, Object?> _jogadorView(PartyJogador jogador, String meuId) {
    final estado = _estados[jogador.id];
    final revelarTudo =
        _fase == QuemSouEuFase.revelacao || _fase == QuemSouEuFase.fim;
    final possoVerIdentidade =
        estado != null &&
        (jogador.id != meuId || estado.acertou || revelarTudo);
    return {
      ...jogador.toJson(pontosRodada: estado?.pontosRodada ?? 0),
      'acertou': estado?.acertou ?? false,
      'encerrado': estado?.encerrado ?? false,
      'perguntasFeitas': estado?.perguntasFeitas ?? 0,
      'perguntasRestantes': estado == null
          ? config.tetoPerguntas
          : max(0, config.tetoPerguntas - estado.perguntasFeitas),
      // A própria identidade (e categoria) fica escondida até
      // acertar ou a revelação: é o segredo do jogo.
      'identidade': possoVerIdentidade ? estado.identidade.nome : null,
      'categoriaIdentidade': possoVerIdentidade
          ? estado.identidade.categoria
          : null,
      'categoriaNome': possoVerIdentidade
          ? quemSouEuNomeCategoria(estado.identidade.categoria)
          : null,
      'historico': estado?.historico ?? const [],
    };
  }
}
