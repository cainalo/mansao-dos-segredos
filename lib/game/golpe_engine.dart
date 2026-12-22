/// Motor puro do **GOLPE** — Coup com os nomes em português da
/// edição brasileira e as expansões configuráveis, sem rede e
/// sem Flutter. Conteúdo (papéis, ações, textos) em
/// `golpe_content.dart`.
///
/// Regras conferidas implementadas:
/// - 2 influências e 2 moedas iniciais; baralho da **Corte** com
///   3 cópias de cada papel até 6 jogadores, 4 cópias com 7–8 e
///   5 cópias com 9–10. Último com influência vence.
/// - Gerais: **Renda** +1 (incontestável), **Ajuda Externa** +2
///   (bloqueável pelo Duque/substituto) e **Golpe de Estado** por
///   7 (incontestável, obrigatório com 10+ moedas).
/// - Papéis: **Duque** Taxar +3/bloqueia Ajuda Externa;
///   **Assassino** Assassinar paga 3, **Condessa** bloqueia;
///   **Capitão** Extorquir 2 (1 se o alvo só tiver 1), bloqueia
///   Extorsão; **Embaixador** Trocar compra 2 devolve 2, bloqueia
///   Extorsão; **Condessa** só bloqueia Assassinato.
/// - **Contestar** qualquer alegação ou bloqueio (qualquer outro
///   jogador vivo): verdade revela a carta, ela embaralha de
///   volta na Corte e o alegante compra substituta, e o
///   contestador perde uma influência; blefe faz o alegante
///   perder uma influência. Custos pagos (Assassinar, Golpe de
///   Estado) não voltam. Assassinato contestado pelo alvo e
///   verdadeiro: o alvo perde as duas influências (contestação +
///   assassinato); idem bloqueio de Condessa falso contestado.
///   Sem twist de reputação e sem papel inventado.
/// - Expansões configuráveis: slot do Duque pode ser Duque,
///   **Especulador** (Apostar pega moedas iguais às suas até 5,
///   bloqueia Ajuda Externa; contestado com sucesso, as moedas
///   ganhas voltam e o primeiro contestador pega todas as moedas
///   que ele tinha) ou **Burocrata** (Cooperar pega 3 e dá 1 a
///   outro, bloqueia Ajuda Externa). Slot do Embaixador pode ser
///   Embaixador, **Inquisidor** (Trocar 1/1 ou Examinar carta
///   escolhida pelo alvo podendo forçar troca com a Corte,
///   bloqueia Extorsão), **Bobo da Corte** (Desordem pega 1 da
///   Corte + 1 do alvo, pode trocar uma sua, devolve 1 à Corte
///   e 1 ao alvo; bloqueia Desordem e Extorsão) ou **Socialista**
///   (Compartilhar: todos os outros escolhem dar 1 moeda ou 1
///   carta; fica com as moedas, vê as cartas, junta 1 da mão,
///   escolhe 1 para ficar, junta 1 aleatória da Corte, embaralha
///   e devolve 1 a cada um que deu carta e o restante à Corte;
///   bloqueia Extorsão).
/// - **A Reforma** liga/desliga: Católico/Protestante alternando
///   a partir do jogador inicial (religião inicial configurável)
///   e o **Asilo**. Mesma religião não pode dar Golpe de Estado,
///   Assassinar, Extorquir, Examinar nem bloquear a Ajuda
///   Externa do outro, salvo se todos os vivos forem da mesma
///   religião; contestar pode. **Conversão** paga 1 ao Asilo
///   para converter a si e 2 para converter outro. **Corrupção**
///   alega não ter Duque/substituto e pega tudo do Asilo;
///   contestada, se tem deve admitir, devolve e perde uma
///   influência; se não tem mostra as influências, o contestador
///   perde uma e as cartas mostradas embaralham na Corte e são
///   substituídas.
///
/// Fluxo SEM TEMPO: explicação (todos confirmam) → turno (o
/// jogador realiza a ação, sem relógio) → fase de contestação
/// (todos contestam ou passam) → fase de bloqueio (só quem pode
/// bloquear decide bloquear ou passar) → contestação do
/// bloqueio, se houver → pendências (perder influência, trocar,
/// examinar, desordem, compartilhar), cada uma esperando o dono
/// → próximo turno. Nenhuma fase avança por tempo; enviou,
/// travou. Desconectado não trava a mesa (conta como passou,
/// ator que cai faz Renda/Golpe de Estado automático e
/// pendência de quem caiu se resolve sozinha).
///
/// Ações (`kind`/`tipo`): `confirmar`, `agir` (`acao`, `alvoId?`),
/// `passar`, `contestar`, `bloquear` (`papel`),
/// `perder_influencia` (`indice`), `trocar` (`manter`),
/// `examinar_escolher` (`indice`), `examinar_decidir` (`forcar`),
/// `desordem_alvo` (`indice`), `desordem` (`manter`,
/// `devolverAlvo`), `compartilhar_escolher` (`moeda` ou
/// `indice`), `compartilhar_juntar` (`indice`),
/// `compartilhar_ficar` (`indice`), `avancar` (anfitrião) e
/// `revanche` (anfitrião, no fim).
library;

import 'dart:math';

import '../data/golpe_content.dart';
import 'party_common.dart';

/// Configuração da partida (montada antes de começar: solo, sala
/// por QR ou votação/configuração da noite).
class GolpeConfig {
  const GolpeConfig({
    this.slotDuque = 'duque',
    this.slotEmbaixador = 'embaixador',
    this.reforma = false,
    this.religiaoInicial = 'catolico',
  });

  /// Sem tempo: nenhuma fase do GOLPE tem relógio. Cada fase
  /// espera o jogador agir, contestar/passar ou bloquear/passar.
  /// `duque`, `especulador` ou `burocrata`.
  final String slotDuque;

  /// `embaixador`, `inquisidor`, `bobo` ou `socialista`.
  final String slotEmbaixador;

  /// A Reforma (religiões + Asilo) ligada?
  final bool reforma;

  /// Religião do jogador inicial na Reforma: `catolico` ou
  /// `protestante`; os demais alternam a partir dele.
  final String religiaoInicial;

  GolpeConfig copyWith({
    String? slotDuque,
    String? slotEmbaixador,
    bool? reforma,
    String? religiaoInicial,
  }) => GolpeConfig(
    slotDuque: slotDuque ?? this.slotDuque,
    slotEmbaixador: slotEmbaixador ?? this.slotEmbaixador,
    reforma: reforma ?? this.reforma,
    religiaoInicial: religiaoInicial ?? this.religiaoInicial,
  );

  GolpeConfig sanitized() => GolpeConfig(
    slotDuque: golpeOpcoesSlotDuque.contains(slotDuque) ? slotDuque : 'duque',
    slotEmbaixador: golpeOpcoesSlotEmbaixador.contains(slotEmbaixador)
        ? slotEmbaixador
        : 'embaixador',
    reforma: reforma,
    religiaoInicial: const ['catolico', 'protestante'].contains(religiaoInicial)
        ? religiaoInicial
        : 'catolico',
  );

  Map<String, Object?> toJson() {
    final s = sanitized();
    return {
      'slotDuque': s.slotDuque,
      'slotEmbaixador': s.slotEmbaixador,
      'reforma': s.reforma,
      'religiaoInicial': s.religiaoInicial,
    };
  }

  factory GolpeConfig.fromJson(Map<String, Object?> json) {
    String texto(String chave, String padrao) =>
        json[chave] is String ? json[chave] as String : padrao;
    // 'segundosResposta' de versões antigas é ignorado: sem tempo.
    return GolpeConfig(
      slotDuque: texto('slotDuque', 'duque'),
      slotEmbaixador: texto('slotEmbaixador', 'embaixador'),
      reforma: json['reforma'] == true,
      religiaoInicial: texto('religiaoInicial', 'catolico'),
    ).sanitized();
  }

  /// Resumo legível da configuração (resumo/guia/noite).
  String get resumo {
    final partes = <String>[
      golpeNomePapel(slotDuque),
      golpeNomePapel(slotEmbaixador),
      if (reforma) 'A Reforma',
      'sem tempo',
    ];
    return partes.join(' · ');
  }
}

/// Estado de um jogador dentro da partida. Uso interno do motor,
/// do solo e dos testes — a visão ([GolpeGame.viewFor]) nunca
/// entrega as cartas secretas de outra pessoa.
class GolpeEstadoJogador {
  int moedas = 0;

  /// Papéis vivos (secretos), na ordem da mão do dono.
  final List<String> cartas = [];

  /// Papéis já perdidos (públicos).
  final List<String> cartasReveladas = [];

  bool eliminado = false;

  /// `catolico`/`protestante` na Reforma; `''` sem Reforma.
  String religiao = '';

  int get influencias => cartas.length;
}

class _AcaoAtual {
  const _AcaoAtual({required this.tipo, required this.atorId, this.alvoId});

  final String tipo;
  final String atorId;
  final String? alvoId;

  String? get papelAlegado => golpePapelDaAcao(tipo);
}

class _Bloqueio {
  const _Bloqueio({required this.jogadorId, required this.papel});

  final String jogadorId;
  final String papel;
}

class _Pendencia {
  const _Pendencia(this.tipo, this.jogadorId);

  final String tipo;
  final String jogadorId;
}

/// O que fazer quando a fila de pendências esvaziar.
enum _AposPendencia { executarAcao, cancelarAcao, janelaBloqueio, proximoTurno }

/// A partida de GOLPE em andamento.
class GolpeGame {
  GolpeGame({
    GolpeConfig config = const GolpeConfig(),
    required this.jogadores,
    required this.hostId,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed);

  final GolpeConfig config;
  final List<PartyJogador> jogadores;
  final String hostId;
  final Random _random;

  /// `aguardando`, `explicacao`, `turno`, `janela`,
  /// `janela_bloqueio`, `pendencia`, `resultado` ou `fim`.
  String fase = 'aguardando';

  /// Número do turno atual (começa em 1).
  int rodada = 1;

  final Map<String, GolpeEstadoJogador> _estados = {};
  List<String> _ordem = [];
  int _indiceAtor = 0;
  List<String> _corte = [];
  int _copiasPorPapel = 3;
  int _asilo = 0;

  _AcaoAtual? _acao;
  _Bloqueio? _bloqueio;
  final List<_Pendencia> _filaPendencias = [];
  _AposPendencia _aposPendencia = _AposPendencia.proximoTurno;

  /// Janela reaberta depois de contestação vencida pelo ator:
  /// só bloqueio, sem contestar de novo.
  bool _etapaBloqueio = false;

  final Set<String> _passaram = {};
  final Set<String> _confirmados = {};

  /// Opções da troca/desordem em andamento (só o dono vê).
  List<String> _opcoesTroca = [];

  /// Examinar: carta que o alvo mostrou (só o ator vê).
  ({String alvoId, int indice, String papel})? _examinado;

  /// Desordem: carta tirada da Corte e carta entregue pelo alvo.
  String? _desordemCorte;
  String? _desordemAlvo;

  /// Compartilhar: contribuições recebidas.
  final List<({String doadorId, String papel})> _compartilhadas = [];
  int _compartilharMoedas = 0;
  String? _compartilharJuntada;
  List<String> _boloCompartilhar = [];

  /// Influências mostradas numa Corrupção contestada e honesta
  /// (públicas até o próximo turno).
  List<String> _corrupcaoMostradas = [];

  final List<String> _historico = [];
  String _ultimoResultado = '';
  String? _vencedorId;
  final List<String> _ordemEliminacao = [];
  Map<String, int> _pontosRodada = {};

  bool get isFinished => fase == 'fim';
  bool get isStarted => fase != 'aguardando';

  String? get atorId =>
      _ordem.isEmpty ? null : _ordem[_indiceAtor % _ordem.length];
  String? get vencedorId => _vencedorId;
  List<String> get confirmados => _confirmados.toList();
  List<String> get passaram => _passaram.toList();
  List<String> get historico => List.unmodifiable(_historico);
  String get ultimoResultado => _ultimoResultado;
  int get asilo => _asilo;

  /// Cópias de cada papel na Corte desta partida (3 até 6
  /// jogadores, 4 com 7–8, 5 com 9–10).
  int get copiasPorPapel => _copiasPorPapel;

  int get cartasNaCorte => _corte.length;

  /// Compatibilidade de leitura: cartas restantes na Corte.
  int get cartasNoMonte => _corte.length;

  String get chaveEstado =>
      '$fase-${_etapaBloqueio ? 'bloqueio' : 'contestacao'}-$rodada-$atorId-'
      '${_acao?.tipo}-${_acao?.alvoId}-${_bloqueio?.jogadorId}-'
      '${_pendencia?.tipo}-${_pendencia?.jogadorId}-'
      '${_filaPendencias.length}-${_historico.length}-$_asilo-'
      '${_passaram.join(',')}';

  _Pendencia? get _pendencia =>
      _filaPendencias.isEmpty ? null : _filaPendencias.first;

  PartyJogador? _jogador(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  String _nome(String? id) => id == null ? '?' : (_jogador(id)?.nome ?? id);

  GolpeEstadoJogador? estadoDe(String jogadorId) => _estados[jogadorId];

  int moedasDe(String jogadorId) => _estados[jogadorId]?.moedas ?? 0;
  int influenciasDe(String jogadorId) => _estados[jogadorId]?.influencias ?? 0;
  bool eliminado(String jogadorId) => _estados[jogadorId]?.eliminado ?? true;
  String religiaoDe(String jogadorId) => _estados[jogadorId]?.religiao ?? '';

  bool _vivo(String id) {
    final estado = _estados[id];
    return estado != null && !estado.eliminado && estado.cartas.isNotEmpty;
  }

  List<String> get _vivos => [
    for (final j in jogadores)
      if (_vivo(j.id)) j.id,
  ];

  /// Papéis em jogo nesta partida (com as substituições).
  List<GolpePapel> get papeisEmJogo => golpePapeisDaPartida(
    slotDuque: config.slotDuque,
    slotEmbaixador: config.slotEmbaixador,
  );

  void start(DateTime agora) {
    for (final jogador in jogadores) {
      jogador.pontos = 0;
    }
    _ordem = [for (final j in jogadores) j.id]..shuffle(_random);
    _indiceAtor = 0;
    rodada = 1;
    _copiasPorPapel = jogadores.length <= 6
        ? 3
        : (jogadores.length <= 8 ? 4 : 5);
    _corte = [
      for (final papel in papeisEmJogo)
        for (var i = 0; i < _copiasPorPapel; i++) papel.id,
    ]..shuffle(_random);
    _estados.clear();
    for (var i = 0; i < _ordem.length; i++) {
      final estado = GolpeEstadoJogador()..moedas = 2;
      for (var c = 0; c < 2 && _corte.isNotEmpty; c++) {
        estado.cartas.add(_corte.removeLast());
      }
      if (config.reforma) {
        // Alternando a partir do jogador inicial.
        final inicial = config.religiaoInicial;
        final outra = inicial == 'catolico' ? 'protestante' : 'catolico';
        estado.religiao = i.isEven ? inicial : outra;
      }
      _estados[_ordem[i]] = estado;
    }
    _asilo = 0;
    _acao = null;
    _bloqueio = null;
    _filaPendencias.clear();
    _etapaBloqueio = false;
    _passaram.clear();
    _confirmados.clear();
    _opcoesTroca = [];
    _examinado = null;
    _desordemCorte = null;
    _desordemAlvo = null;
    _compartilhadas.clear();
    _compartilharMoedas = 0;
    _compartilharJuntada = null;
    _boloCompartilhar = [];
    _corrupcaoMostradas = [];
    _historico.clear();
    _ultimoResultado = '';
    _vencedorId = null;
    _ordemEliminacao.clear();
    _pontosRodada = {};
    fase = 'explicacao';
  }

  /// Sem tempo: sempre 0 (compatibilidade com adaptadores).
  int secondsLeft(DateTime agora) => 0;

  void _registrar(String texto, {bool resultado = false}) {
    _historico.add(texto);
    if (_historico.length > 40) _historico.removeAt(0);
    if (resultado) _ultimoResultado = texto;
  }

  void _abrirEtapa(String novaFase) {
    fase = novaFase;
  }

  /// Sem tempo: o tick nunca avança fase por relógio. Só resolve
  /// o que já está decidido (todos passaram/confirmaram ou quem
  /// devia responder desconectou).
  bool tick(DateTime agora) => _resolverAutomaticos(agora);

  bool setConnected(String playerId, bool connected, DateTime agora) {
    final jogador = _jogador(playerId);
    if (jogador == null || jogador.conectado == connected) return false;
    jogador.conectado = connected;
    if (!connected) _resolverAutomaticos(agora);
    return true;
  }

  bool _resolverAutomaticos(DateTime agora) {
    var mudou = false;
    var guard = 0;
    while (guard++ < 300) {
      if (!_passoAutomatico(agora)) break;
      mudou = true;
    }
    return mudou;
  }

  bool _passoAutomatico(DateTime agora) {
    switch (fase) {
      case 'explicacao':
        if (_todosConfirmaram()) {
          _confirmados.clear();
          _abrirEtapa('turno');
          return true;
        }
      case 'resultado':
        if (_todosConfirmaram()) {
          fase = 'fim';
          return true;
        }
      case 'turno':
        final ator = atorId;
        if (ator != null && _jogador(ator)?.conectado == false) {
          _acaoAutomaticaDoTurno(agora);
          return true;
        }
      case 'janela':
        final elegiveis = _elegiveisJanela()
            .where((id) => _jogador(id)?.conectado ?? false)
            .toList();
        if (elegiveis.isEmpty ||
            elegiveis.every((id) => _passaram.contains(id))) {
          _fecharJanela(agora);
          return true;
        }
      case 'janela_bloqueio':
        final elegiveis = _elegiveisBloqueio()
            .where((id) => _jogador(id)?.conectado ?? false)
            .toList();
        if (elegiveis.isEmpty ||
            elegiveis.every((id) => _passaram.contains(id))) {
          _cancelarAcao(agora, 'O bloqueio valeu: a ação caiu.');
          return true;
        }
      case 'pendencia':
        final dono = _pendencia?.jogadorId;
        // Sem tempo, mas pendência de quem caiu/desconectou não
        // trava a mesa (ex.: segunda perda de quem já foi eliminado).
        if (dono != null &&
            (_jogador(dono)?.conectado == false || !_vivo(dono))) {
          _escolhaAutomatica(agora);
          return true;
        }
      default:
        break;
    }
    return false;
  }

  bool _todosConfirmaram() {
    final vivosConectados = jogadores
        .where((j) => j.conectado && _vivo(j.id))
        .toList();
    final grupo = vivosConectados.isNotEmpty
        ? vivosConectados
        : jogadores.where((j) => j.conectado).toList();
    if (grupo.isEmpty) return false;
    return grupo.every((j) => _confirmados.contains(j.id));
  }

  // --- Reforma ----------------------------------------------------

  bool get _todosMesmaReligiao {
    if (!config.reforma) return true;
    final religioes = {for (final id in _vivos) religiaoDe(id)};
    return religioes.length <= 1;
  }

  /// Mesma religião barra Golpe de Estado, Assassinar, Extorquir
  /// e Examinar contra o outro (salvo todos vivos da mesma).
  bool _reformaBarraAlvo(String atorId, String alvoId) =>
      config.reforma &&
      !_todosMesmaReligiao &&
      religiaoDe(atorId).isNotEmpty &&
      religiaoDe(atorId) == religiaoDe(alvoId);

  // --- Elegibilidade ----------------------------------------------

  /// Quem responde na janela agora: na contestação, todos os
  /// vivos menos o ator (contestam ou passam); no bloqueio, só
  /// quem pode bloquear (bloqueia ou passa).
  List<String> _elegiveisJanela() {
    final acao = _acao;
    if (acao == null) return const [];
    return [
      for (final j in jogadores)
        if (j.id != acao.atorId &&
            _vivo(j.id) &&
            (!_etapaBloqueio || _papeisBloqueioPossiveis(j.id).isNotEmpty))
          j.id,
    ];
  }

  /// Quem pode contestar/passar o bloqueio: todos os vivos menos
  /// quem bloqueou.
  List<String> _elegiveisBloqueio() {
    final bloqueio = _bloqueio;
    if (bloqueio == null) return const [];
    return [
      for (final j in jogadores)
        if (j.id != bloqueio.jogadorId && _vivo(j.id)) j.id,
    ];
  }

  bool _podeContestar(String jogadorId) {
    if (!_vivo(jogadorId) || _passaram.contains(jogadorId)) return false;
    final acao = _acao;
    if (acao == null) return false;
    switch (fase) {
      case 'janela':
        return !_etapaBloqueio &&
            jogadorId != acao.atorId &&
            (acao.papelAlegado != null || acao.tipo == 'corrupcao');
      case 'janela_bloqueio':
        return jogadorId != _bloqueio?.jogadorId;
      default:
        return false;
    }
  }

  bool _podePassar(String jogadorId) {
    if (_passaram.contains(jogadorId)) return false;
    return switch (fase) {
      'janela' => _elegiveisJanela().contains(jogadorId),
      'janela_bloqueio' => _elegiveisBloqueio().contains(jogadorId),
      _ => false,
    };
  }

  /// Papéis com que este jogador pode bloquear agora — só na
  /// fase de bloqueio, depois de a contestação fechar.
  List<String> _papeisBloqueio(String jogadorId) {
    if (fase != 'janela' || !_etapaBloqueio) return const [];
    if (_passaram.contains(jogadorId)) return const [];
    return _papeisBloqueioPossiveis(jogadorId);
  }

  /// Papéis de bloqueio possíveis para a ação atual, sem olhar a
  /// etapa (para montar a lista de quem responde no bloqueio).
  List<String> _papeisBloqueioPossiveis(String jogadorId) {
    if (!_vivo(jogadorId)) return const [];
    final acao = _acao;
    if (acao == null || jogadorId == acao.atorId) return const [];
    switch (acao.tipo) {
      case 'ajuda':
        // Qualquer outro alega o Duque/substituto — mas mesma
        // religião não bloqueia a Ajuda Externa do outro.
        if (_reformaBarraAlvo(jogadorId, acao.atorId)) return const [];
        return [config.slotDuque];
      case 'assassinar':
        return jogadorId == acao.alvoId ? const ['condessa'] : const [];
      case 'extorquir':
        return jogadorId == acao.alvoId
            ? ['capitao', config.slotEmbaixador]
            : const [];
      case 'desordem':
        return jogadorId == acao.alvoId ? const ['bobo'] : const [];
      default:
        return const [];
    }
  }

  bool _acaoBloqueavel(String tipo) =>
      const ['ajuda', 'assassinar', 'extorquir', 'desordem'].contains(tipo);

  /// Alvos válidos de uma ação para este ator (Reforma inclusa).
  List<String> _alvosPara(String jogadorId, String acaoId) {
    final outros = [
      for (final id in _vivos)
        if (id != jogadorId) id,
    ];
    return switch (acaoId) {
      'golpe' || 'assassinar' || 'extorquir' || 'examinar' => [
        for (final id in outros)
          if (!_reformaBarraAlvo(jogadorId, id)) id,
      ],
      'conversao' => [jogadorId, ...outros],
      _ => outros,
    };
  }

  List<String> _acoesPossiveis(String jogadorId) {
    if (fase != 'turno' || jogadorId != atorId || !_vivo(jogadorId)) {
      return const [];
    }
    final moedas = moedasDe(jogadorId);
    if (moedas >= 10) return const ['golpe'];
    final temAlvo = _vivos.any((id) => id != jogadorId);
    bool temAlvoPara(String acao) =>
        _alvosPara(jogadorId, acao).any((id) => id != jogadorId);
    return [
      'renda',
      'ajuda',
      // Slot do Duque/substituto.
      if (config.slotDuque == 'especulador') 'apostar',
      if (config.slotDuque == 'burocrata' && temAlvo) 'cooperar',
      if (config.slotDuque == 'duque') 'taxar',
      if (temAlvoPara('assassinar') && moedas >= 3) 'assassinar',
      if (temAlvoPara('extorquir')) 'extorquir',
      // Slot do Embaixador/substituto.
      if (config.slotEmbaixador == 'inquisidor') 'trocar_inquisidor',
      if (config.slotEmbaixador == 'bobo' && temAlvo) 'desordem',
      if (config.slotEmbaixador == 'socialista' && temAlvo) 'compartilhar',
      if (config.slotEmbaixador == 'embaixador') 'trocar',
      if (config.slotEmbaixador == 'inquisidor' && temAlvoPara('examinar'))
        'examinar',
      if (config.reforma && moedas >= 1) 'conversao',
      if (config.reforma && _asilo > 0) 'corrupcao',
      if (temAlvoPara('golpe') && moedas >= 7) 'golpe',
    ];
  }

  // --- Transições -------------------------------------------------

  void _comecarTurno(DateTime agora) {
    _acao = null;
    _bloqueio = null;
    _filaPendencias.clear();
    _etapaBloqueio = false;
    _passaram.clear();
    _opcoesTroca = [];
    _examinado = null;
    _desordemCorte = null;
    _desordemAlvo = null;
    _compartilhadas.clear();
    _compartilharMoedas = 0;
    _compartilharJuntada = null;
    _boloCompartilhar = [];
    _corrupcaoMostradas = [];
    _abrirEtapa('turno');
  }

  void _proximoTurno(DateTime agora) {
    if (_vivos.length <= 1) {
      _encerrarPartida();
      return;
    }
    var guard = 0;
    do {
      _indiceAtor = (_indiceAtor + 1) % _ordem.length;
    } while (!_vivo(atorId ?? '') && guard++ < _ordem.length);
    rodada++;
    _comecarTurno(agora);
  }

  void _cancelarAcao(DateTime agora, String motivo) {
    _registrar(motivo, resultado: true);
    _proximoTurno(agora);
  }

  void _encerrarPartida() {
    final vivos = _vivos;
    _vencedorId = vivos.isEmpty ? null : vivos.first;
    final colocacao = <String>[
      ?_vencedorId,
      for (final id in _ordemEliminacao.reversed)
        if (id != _vencedorId) id,
      for (final j in jogadores)
        if (j.id != _vencedorId && !_ordemEliminacao.contains(j.id)) j.id,
    ];
    final total = jogadores.length;
    _pontosRodada = {};
    for (var i = 0; i < colocacao.length; i++) {
      final pontos = (total - i) * 10;
      _pontosRodada[colocacao[i]] = pontos;
      _jogador(colocacao[i])?.pontos = pontos;
    }
    _acao = null;
    _bloqueio = null;
    _filaPendencias.clear();
    _passaram.clear();
    _confirmados.clear();
    _opcoesTroca = [];
    _examinado = null;
    fase = 'resultado';
    if (_vencedorId != null) {
      _registrar('${_nome(_vencedorId)} venceu o GOLPE!', resultado: true);
    }
  }

  void _acaoAutomaticaDoTurno(DateTime agora) {
    final ator = atorId;
    if (ator == null || !_vivo(ator)) {
      _proximoTurno(agora);
      return;
    }
    if (moedasDe(ator) >= 10) {
      final alvos = _alvosPara(ator, 'golpe')
        ..sort((a, b) {
          final porMoedas = moedasDe(b).compareTo(moedasDe(a));
          if (porMoedas != 0) return porMoedas;
          return influenciasDe(a).compareTo(influenciasDe(b));
        });
      if (alvos.isNotEmpty) {
        _estados[ator]!.moedas -= 7;
        _acao = _AcaoAtual(tipo: 'golpe', atorId: ator, alvoId: alvos.first);
        _registrar('${_nome(ator)} caiu e o Golpe de Estado saiu sozinho.');
        _executarAcao(agora);
        return;
      }
    }
    _estados[ator]!.moedas += 1;
    _registrar(
      '${_nome(ator)} ficou com a Renda automática (+1).',
      resultado: true,
    );
    _proximoTurno(agora);
  }

  /// Abre a janela na fase certa: contestação primeiro (todos
  /// contestam ou passam); ação incontestável mas bloqueável
  /// (Ajuda Externa) vai direto ao bloqueio. [soBloqueio] é a
  /// volta depois de uma contestação verdadeira.
  void _abrirJanela(DateTime agora, {bool soBloqueio = false}) {
    final acao = _acao;
    final contestavel =
        acao != null && (acao.papelAlegado != null || acao.tipo == 'corrupcao');
    _etapaBloqueio = soBloqueio || !contestavel;
    _passaram.clear();
    _abrirEtapa('janela');
  }

  /// Todos responderam na janela: se era contestação e ainda
  /// cabe bloqueio, abre a fase de bloqueio; senão a ação
  /// acontece.
  void _fecharJanela(DateTime agora) {
    final acao = _acao;
    if (!_etapaBloqueio &&
        acao != null &&
        _acaoBloqueavel(acao.tipo) &&
        _vivos.any(
          (id) => id != acao.atorId && _papeisBloqueioPossiveis(id).isNotEmpty,
        )) {
      _abrirJanela(agora, soBloqueio: true);
      return;
    }
    _executarAcao(agora);
  }

  /// Enfileira pendências e abre a fase; quando a fila esvaziar,
  /// segue para [apos].
  void _abrirPendencias(
    List<_Pendencia> pendencias,
    _AposPendencia apos,
    DateTime agora,
  ) {
    _filaPendencias
      ..clear()
      ..addAll(pendencias);
    _aposPendencia = apos;
    _passaram.clear();
    _abrirEtapa('pendencia');
  }

  /// A ação declarada acontece (janela resolvida a favor dela).
  void _executarAcao(DateTime agora) {
    final acao = _acao;
    if (acao == null) {
      _proximoTurno(agora);
      return;
    }
    final ator = _estados[acao.atorId];
    final alvoId = acao.alvoId;
    bool alvoCaiu() => alvoId == null || !_vivo(alvoId);
    switch (acao.tipo) {
      case 'renda':
        ator?.moedas += 1;
        _registrar(
          '${_nome(acao.atorId)} pegou a Renda (+1).',
          resultado: true,
        );
        _proximoTurno(agora);
      case 'ajuda':
        ator?.moedas += 2;
        _registrar(
          '${_nome(acao.atorId)} recebeu Ajuda Externa (+2).',
          resultado: true,
        );
        _proximoTurno(agora);
      case 'taxar':
        ator?.moedas += 3;
        _registrar('${_nome(acao.atorId)} taxou e levou +3.', resultado: true);
        _proximoTurno(agora);
      case 'apostar':
        final ganho = min(5, moedasDe(acao.atorId));
        ator?.moedas += ganho;
        _registrar(
          '${_nome(acao.atorId)} apostou e levou +$ganho.',
          resultado: true,
        );
        _proximoTurno(agora);
      case 'cooperar':
        if (alvoCaiu()) {
          _cancelarAcao(agora, 'O alvo já caiu: a Cooperação não aconteceu.');
          return;
        }
        ator?.moedas += 2;
        _estados[alvoId]!.moedas += 1;
        _registrar(
          '${_nome(acao.atorId)} cooperou: pegou 3 e deu 1 a '
          '${_nome(alvoId)}.',
          resultado: true,
        );
        _proximoTurno(agora);
      case 'extorquir':
        if (alvoCaiu()) {
          _cancelarAcao(agora, 'O alvo já caiu: a Extorsão não aconteceu.');
          return;
        }
        final levado = min(2, moedasDe(alvoId!));
        _estados[alvoId]!.moedas -= levado;
        ator?.moedas += levado;
        _registrar(
          '${_nome(acao.atorId)} extorquiu $levado moeda(s) de '
          '${_nome(alvoId)}.',
          resultado: true,
        );
        _proximoTurno(agora);
      case 'assassinar':
      case 'golpe':
        if (alvoCaiu()) {
          _cancelarAcao(
            agora,
            'O alvo já caiu: ${golpeNomeAcao(acao.tipo)} não aconteceu.',
          );
          return;
        }
        _registrar(
          acao.tipo == 'golpe'
              ? '${_nome(acao.atorId)} deu o Golpe de Estado em '
                    '${_nome(alvoId)}!'
              : '${_nome(acao.atorId)} assassinou uma influência de '
                    '${_nome(alvoId)}!',
          resultado: true,
        );
        _abrirPendencias(
          [_Pendencia('perder_influencia', alvoId!)],
          _AposPendencia.proximoTurno,
          agora,
        );
      case 'trocar':
      case 'trocar_inquisidor':
        final quantas = acao.tipo == 'trocar' ? 2 : 1;
        final compradas = <String>[];
        for (var i = 0; i < quantas && _corte.isNotEmpty; i++) {
          compradas.add(_corte.removeLast());
        }
        _opcoesTroca = [...?ator?.cartas, ...compradas];
        _registrar('${_nome(acao.atorId)} foi Trocar com a Corte.');
        _abrirPendencias(
          [_Pendencia('trocar_cartas', acao.atorId)],
          _AposPendencia.proximoTurno,
          agora,
        );
      case 'examinar':
        if (alvoCaiu()) {
          _cancelarAcao(agora, 'O alvo já caiu: nada para Examinar.');
          return;
        }
        _registrar(
          '${_nome(acao.atorId)} vai Examinar uma carta de '
          '${_nome(alvoId)}.',
        );
        _abrirPendencias(
          [_Pendencia('examinar_escolher', alvoId!)],
          _AposPendencia.proximoTurno,
          agora,
        );
      case 'desordem':
        if (alvoCaiu()) {
          _cancelarAcao(agora, 'O alvo já caiu: a Desordem não aconteceu.');
          return;
        }
        _registrar('${_nome(acao.atorId)} fez Desordem com ${_nome(alvoId)}.');
        _abrirPendencias(
          [_Pendencia('desordem_alvo', alvoId!)],
          _AposPendencia.proximoTurno,
          agora,
        );
      case 'compartilhar':
        _compartilhadas.clear();
        _compartilharMoedas = 0;
        _registrar(
          '${_nome(acao.atorId)} chamou todo mundo para Compartilhar.',
        );
        _abrirPendencias(
          [
            for (final id in _vivos)
              if (id != acao.atorId) _Pendencia('compartilhar_escolher', id),
          ],
          _AposPendencia.proximoTurno,
          agora,
        );
      case 'conversao':
        final alvo = alvoId ?? acao.atorId;
        final custo = alvo == acao.atorId ? 1 : 2;
        // Custo já pago ao declarar (ver _agir).
        _asilo += custo;
        final estadoAlvo = _estados[alvo]!;
        estadoAlvo.religiao = estadoAlvo.religiao == 'catolico'
            ? 'protestante'
            : 'catolico';
        _registrar(
          alvo == acao.atorId
              ? '${_nome(acao.atorId)} se converteu: agora é '
                    '${golpeNomeReligiao(estadoAlvo.religiao)} '
                    '(1 moeda ao Asilo).'
              : '${_nome(acao.atorId)} converteu ${_nome(alvo)}: '
                    'agora é ${golpeNomeReligiao(estadoAlvo.religiao)} '
                    '(2 moedas ao Asilo).',
          resultado: true,
        );
        _proximoTurno(agora);
      case 'corrupcao':
        final levado = _asilo;
        _asilo = 0;
        ator?.moedas += levado;
        _registrar(
          '${_nome(acao.atorId)} levou $levado moeda(s) do Asilo '
          'na Corrupção.',
          resultado: true,
        );
        _proximoTurno(agora);
      default:
        _proximoTurno(agora);
    }
  }

  // --- Contestação ------------------------------------------------

  /// Quem provou a alegação devolve a carta revelada à Corte
  /// (embaralhada) e compra outra no lugar.
  void _trocarCartaRevelada(String jogadorId, String papel) {
    final estado = _estados[jogadorId]!;
    final indice = estado.cartas.indexOf(papel);
    if (indice < 0) return;
    _corte.add(papel);
    _corte.shuffle(_random);
    estado.cartas[indice] = _corte.removeLast();
  }

  void _contestar(String contestadorId, DateTime agora) {
    final acao = _acao!;
    if (acao.tipo == 'corrupcao' && fase == 'janela') {
      _contestarCorrupcao(contestadorId, agora);
      return;
    }
    final daJanelaBloqueio = fase == 'janela_bloqueio';
    final aleganteId = daJanelaBloqueio ? _bloqueio!.jogadorId : acao.atorId;
    final papel = daJanelaBloqueio ? _bloqueio!.papel : acao.papelAlegado!;
    final alegante = _estados[aleganteId]!;
    final tinha = alegante.cartas.contains(papel);
    if (tinha) {
      _trocarCartaRevelada(aleganteId, papel);
      _registrar(
        '${_nome(contestadorId)} contestou, mas ${_nome(aleganteId)} '
        'tinha ${golpeNomePapel(papel)}! A carta revelada volta '
        'embaralhada à Corte e ele compra outra.',
        resultado: true,
      );
      if (!daJanelaBloqueio &&
          acao.tipo == 'assassinar' &&
          contestadorId == acao.alvoId) {
        // Alvo contestou o Assassinato e era verdade: perde as
        // duas (contestação + assassinato), sem janela de bloqueio.
        _registrar(
          '${_nome(contestadorId)} perde uma influência pela '
          'contestação e outra pelo Assassinato.',
        );
        _abrirPendencias(
          [
            _Pendencia('perder_influencia', contestadorId),
            _Pendencia('perder_influencia', contestadorId),
          ],
          _AposPendencia.proximoTurno,
          agora,
        );
        return;
      }
      _abrirPendencias(
        [_Pendencia('perder_influencia', contestadorId)],
        daJanelaBloqueio
            ? _AposPendencia.cancelarAcao
            : _AposPendencia.janelaBloqueio,
        agora,
      );
      return;
    }
    // Blefe.
    _registrar(
      '${_nome(contestadorId)} contestou e era blefe: '
      '${_nome(aleganteId)} não tinha ${golpeNomePapel(papel)}.',
      resultado: true,
    );
    if (!daJanelaBloqueio && acao.tipo == 'apostar') {
      // Especulador contestado com sucesso: as moedas ganhas
      // voltam (ainda não foram pegas nesta janela) e o primeiro
      // contestador pega todas as moedas que ele tinha.
      final todas = alegante.moedas;
      alegante.moedas = 0;
      _estados[contestadorId]!.moedas += todas;
      _registrar(
        '${_nome(contestadorId)} pegou todas as $todas moeda(s) '
        'do Especulador.',
      );
    }
    if (daJanelaBloqueio &&
        acao.tipo == 'assassinar' &&
        aleganteId == acao.alvoId) {
      // Bloqueio de Condessa falso contestado: o alvo perde as
      // duas (blefe + assassinato).
      _registrar(
        '${_nome(aleganteId)} perde uma influência pelo blefe e '
        'outra pelo Assassinato.',
      );
      _abrirPendencias(
        [
          _Pendencia('perder_influencia', aleganteId),
          _Pendencia('perder_influencia', aleganteId),
        ],
        _AposPendencia.proximoTurno,
        agora,
      );
      return;
    }
    _abrirPendencias(
      [_Pendencia('perder_influencia', aleganteId)],
      daJanelaBloqueio
          ? _AposPendencia.executarAcao
          : _AposPendencia.cancelarAcao,
      agora,
    );
  }

  void _contestarCorrupcao(String contestadorId, DateTime agora) {
    final acao = _acao!;
    final ator = _estados[acao.atorId]!;
    final substituto = config.slotDuque;
    if (ator.cartas.contains(substituto)) {
      // Tem o Duque/substituto: admite, devolve (ainda não pegou
      // nesta janela) e perde uma influência.
      _registrar(
        '${_nome(contestadorId)} contestou a Corrupção e '
        '${_nome(acao.atorId)} tinha ${golpeNomePapel(substituto)}: '
        'admitiu, devolveu e perde uma influência.',
        resultado: true,
      );
      _abrirPendencias(
        [_Pendencia('perder_influencia', acao.atorId)],
        _AposPendencia.cancelarAcao,
        agora,
      );
      return;
    }
    // Não tem: mostra as influências, o contestador perde uma e
    // as cartas mostradas embaralham na Corte e são substituídas.
    // A Corrupção acontece depois da pendência.
    _corrupcaoMostradas = [...ator.cartas];
    _registrar(
      '${_nome(contestadorId)} contestou a Corrupção, mas '
      '${_nome(acao.atorId)} mostrou as influências '
      '(${_corrupcaoMostradas.map(golpeNomePapel).join(', ')}) e '
      'não tinha ${golpeNomePapel(substituto)}.',
      resultado: true,
    );
    final mostradas = [...ator.cartas];
    ator.cartas.clear();
    _corte.addAll(mostradas);
    _corte.shuffle(_random);
    for (var i = 0; i < mostradas.length && _corte.isNotEmpty; i++) {
      ator.cartas.add(_corte.removeLast());
    }
    _abrirPendencias(
      [_Pendencia('perder_influencia', contestadorId)],
      _AposPendencia.executarAcao,
      agora,
    );
  }

  // --- Pendências -------------------------------------------------

  /// Pendência atual resolvida: tira da fila e, se esvaziou,
  /// segue o rumo guardado; senão abre a próxima com relógio novo.
  void _resolverPendenciaAtual(DateTime agora) {
    if (_filaPendencias.isNotEmpty) _filaPendencias.removeAt(0);
    if (_vivos.length <= 1) {
      _encerrarPartida();
      return;
    }
    if (_filaPendencias.isNotEmpty) {
      _abrirEtapa('pendencia');
      return;
    }
    switch (_aposPendencia) {
      case _AposPendencia.executarAcao:
        _executarAcao(agora);
      case _AposPendencia.cancelarAcao:
        _cancelarAcao(agora, 'A ação caiu.');
      case _AposPendencia.janelaBloqueio:
        // A alegação era verdade, mas ainda cabe bloqueio. Sem
        // bloqueador vivo possível, a ação acontece direto.
        final acao = _acao;
        final bloqueavel = acao != null && _acaoBloqueavel(acao.tipo);
        final temBloqueador =
            bloqueavel &&
            _vivos.any(
              (id) =>
                  id != acao.atorId && _papeisBloqueioPossiveis(id).isNotEmpty,
            );
        if (temBloqueador) {
          _abrirJanela(agora, soBloqueio: true);
        } else {
          _executarAcao(agora);
        }
      case _AposPendencia.proximoTurno:
        _proximoTurno(agora);
    }
  }

  void _perderInfluencia(String jogadorId, int indice, DateTime agora) {
    final estado = _estados[jogadorId]!;
    if (estado.cartas.isEmpty) {
      _resolverPendenciaAtual(agora);
      return;
    }
    final papel = estado.cartas.removeAt(
      indice.clamp(0, estado.cartas.length - 1),
    );
    estado.cartasReveladas.add(papel);
    _registrar(
      '${_nome(jogadorId)} perdeu uma influência: ${golpeNomePapel(papel)}.',
      resultado: true,
    );
    if (estado.cartas.isEmpty && !estado.eliminado) {
      estado.eliminado = true;
      _ordemEliminacao.add(jogadorId);
      _registrar('${_nome(jogadorId)} foi eliminado da Corte.');
    }
    _resolverPendenciaAtual(agora);
  }

  int _piorIndice(List<String> cartas) {
    var pior = 0;
    for (var i = 1; i < cartas.length; i++) {
      if (golpeValorPapel(cartas[i]) < golpeValorPapel(cartas[pior])) {
        pior = i;
      }
    }
    return pior;
  }

  /// Escolha automática da pendência (dono caiu
  /// ou emergência do anfitrião) — nunca trava a mesa.
  void _escolhaAutomatica(DateTime agora) {
    final pendencia = _pendencia;
    if (pendencia == null) return;
    final dono = pendencia.jogadorId;
    switch (pendencia.tipo) {
      case 'perder_influencia':
        final cartas = _estados[dono]?.cartas ?? const <String>[];
        _perderInfluencia(
          dono,
          cartas.isEmpty ? 0 : _piorIndice(cartas),
          agora,
        );
      case 'trocar_cartas':
        final manter = influenciasDe(dono);
        _aplicarTroca(dono, [
          for (var i = 0; i < manter && i < _opcoesTroca.length; i++) i,
        ], agora);
      case 'examinar_escolher':
        final cartas = _estados[dono]?.cartas ?? const <String>[];
        _aplicarExaminarEscolher(
          dono,
          cartas.isEmpty ? 0 : _piorIndice(cartas),
          agora,
        );
      case 'examinar_decidir':
        _aplicarExaminarDecidir(dono, false, agora);
      case 'desordem_alvo':
        final cartas = _estados[dono]?.cartas ?? const <String>[];
        _aplicarDesordemAlvo(
          dono,
          cartas.isEmpty ? 0 : _piorIndice(cartas),
          agora,
        );
      case 'desordem_trocar':
        // Mantém as próprias; a do alvo volta para o alvo e a da
        // Corte volta para a Corte.
        final manter = influenciasDe(dono);
        _aplicarDesordem(
          dono,
          [for (var i = 0; i < manter && i < _opcoesTroca.length; i++) i],
          _opcoesTroca.length - 1,
          agora,
        );
      case 'compartilhar_escolher':
        if (moedasDe(dono) >= 1) {
          _aplicarCompartilharEscolher(dono, moeda: true, agora: agora);
        } else {
          final cartas = _estados[dono]?.cartas ?? const <String>[];
          _aplicarCompartilharEscolher(
            dono,
            indice: cartas.isEmpty ? 0 : _piorIndice(cartas),
            agora: agora,
          );
        }
      case 'compartilhar_juntar':
        final cartas = _estados[dono]?.cartas ?? const <String>[];
        _aplicarCompartilharJuntar(
          dono,
          cartas.isEmpty ? 0 : _piorIndice(cartas),
          agora,
        );
      case 'compartilhar_ficar':
        var melhor = 0;
        for (var i = 1; i < _boloCompartilhar.length; i++) {
          if (golpeValorPapel(_boloCompartilhar[i]) >
              golpeValorPapel(_boloCompartilhar[melhor])) {
            melhor = i;
          }
        }
        _aplicarCompartilharFicar(dono, melhor, agora);
      default:
        _resolverPendenciaAtual(agora);
    }
  }

  void _aplicarTroca(String jogadorId, List<int> manter, DateTime agora) {
    final estado = _estados[jogadorId]!;
    final novas = [for (final i in manter) _opcoesTroca[i]];
    final devolvidas = [
      for (var i = 0; i < _opcoesTroca.length; i++)
        if (!manter.contains(i)) _opcoesTroca[i],
    ];
    estado.cartas
      ..clear()
      ..addAll(novas);
    _corte.addAll(devolvidas);
    _corte.shuffle(_random);
    _opcoesTroca = [];
    _registrar(
      '${_nome(jogadorId)} trocou com a Corte e devolveu cartas.',
      resultado: true,
    );
    _resolverPendenciaAtual(agora);
  }

  void _aplicarExaminarEscolher(String alvoId, int indice, DateTime agora) {
    final acao = _acao!;
    final cartas = _estados[alvoId]!.cartas;
    final i = indice.clamp(0, cartas.length - 1);
    _examinado = (alvoId: alvoId, indice: i, papel: cartas[i]);
    // Troca a pendência atual pela decisão do ator.
    _filaPendencias
      ..removeAt(0)
      ..insert(0, _Pendencia('examinar_decidir', acao.atorId));
    _abrirEtapa('pendencia');
  }

  void _aplicarExaminarDecidir(String atorId, bool forcar, DateTime agora) {
    final examinado = _examinado;
    if (examinado != null && forcar && _vivo(examinado.alvoId)) {
      final estadoAlvo = _estados[examinado.alvoId]!;
      if (examinado.indice < estadoAlvo.cartas.length &&
          estadoAlvo.cartas[examinado.indice] == examinado.papel) {
        _corte.add(examinado.papel);
        _corte.shuffle(_random);
        estadoAlvo.cartas[examinado.indice] = _corte.removeLast();
        _registrar(
          '${_nome(atorId)} examinou e forçou ${_nome(examinado.alvoId)} '
          'a trocar a carta com a Corte.',
          resultado: true,
        );
      }
    } else if (examinado != null) {
      _registrar(
        '${_nome(atorId)} examinou uma carta de '
        '${_nome(examinado.alvoId)} e deixou como estava.',
        resultado: true,
      );
    }
    _examinado = null;
    _resolverPendenciaAtual(agora);
  }

  void _aplicarDesordemAlvo(String alvoId, int indice, DateTime agora) {
    final acao = _acao!;
    final estadoAlvo = _estados[alvoId]!;
    final i = indice.clamp(0, estadoAlvo.cartas.length - 1);
    _desordemAlvo = estadoAlvo.cartas.removeAt(i);
    _desordemCorte = _corte.isEmpty ? null : _corte.removeLast();
    final ator = _estados[acao.atorId]!;
    _opcoesTroca = [...ator.cartas, ?_desordemCorte, _desordemAlvo!];
    _filaPendencias
      ..removeAt(0)
      ..insert(0, _Pendencia('desordem_trocar', acao.atorId));
    _abrirEtapa('pendencia');
  }

  /// [manter] índices nas opções; [devolverAlvo] índice (fora dos
  /// mantidos) que volta para o alvo; o restante volta à Corte.
  void _aplicarDesordem(
    String atorId,
    List<int> manter,
    int devolverAlvo,
    DateTime agora,
  ) {
    final acao = _acao!;
    final ator = _estados[atorId]!;
    final novas = [for (final i in manter) _opcoesTroca[i]];
    final restantes = [
      for (var i = 0; i < _opcoesTroca.length; i++)
        if (!manter.contains(i)) i,
    ];
    final paraAlvo = restantes.contains(devolverAlvo)
        ? _opcoesTroca[devolverAlvo]
        : (restantes.isEmpty ? null : _opcoesTroca[restantes.last]);
    final paraCorte = [
      for (final i in restantes)
        if (_opcoesTroca[i] != paraAlvo || i != devolverAlvo) _opcoesTroca[i],
    ];
    // Se as duas restantes são iguais, uma vai ao alvo e outra à
    // Corte: corrige a contagem.
    while (paraCorte.length > restantes.length - 1) {
      paraCorte.removeLast();
    }
    ator.cartas
      ..clear()
      ..addAll(novas);
    final alvoId = acao.alvoId;
    if (alvoId != null && paraAlvo != null) {
      _estados[alvoId]?.cartas.add(paraAlvo);
    }
    _corte.addAll(paraCorte);
    _corte.shuffle(_random);
    _opcoesTroca = [];
    _desordemCorte = null;
    _desordemAlvo = null;
    _registrar(
      '${_nome(atorId)} terminou a Desordem com ${_nome(alvoId)}.',
      resultado: true,
    );
    _resolverPendenciaAtual(agora);
  }

  void _aplicarCompartilharEscolher(
    String doadorId, {
    bool moeda = false,
    int? indice,
    required DateTime agora,
  }) {
    final acao = _acao!;
    if (moeda) {
      _estados[doadorId]!.moedas -= 1;
      _estados[acao.atorId]!.moedas += 1;
      _compartilharMoedas++;
      _registrar('${_nome(doadorId)} deu 1 moeda no Compartilhar.');
    } else {
      final estado = _estados[doadorId]!;
      final i = (indice ?? 0).clamp(0, estado.cartas.length - 1);
      final papel = estado.cartas.removeAt(i);
      _compartilhadas.add((doadorId: doadorId, papel: papel));
      _registrar('${_nome(doadorId)} deu 1 carta no Compartilhar.');
    }
    // Última escolha: se vieram cartas, o ator junta uma da mão.
    final restantes = _filaPendencias
        .where((p) => p.tipo == 'compartilhar_escolher')
        .length;
    if (restantes <= 1 && _compartilhadas.isNotEmpty) {
      _filaPendencias.add(_Pendencia('compartilhar_juntar', acao.atorId));
    }
    _resolverPendenciaAtual(agora);
  }

  void _aplicarCompartilharJuntar(String atorId, int indice, DateTime agora) {
    final ator = _estados[atorId]!;
    final i = indice.clamp(0, ator.cartas.length - 1);
    _compartilharJuntada = ator.cartas.removeAt(i);
    _boloCompartilhar = [
      for (final c in _compartilhadas) c.papel,
      _compartilharJuntada!,
    ];
    _filaPendencias
      ..removeAt(0)
      ..insert(0, _Pendencia('compartilhar_ficar', atorId));
    _abrirEtapa('pendencia');
  }

  void _aplicarCompartilharFicar(String atorId, int indice, DateTime agora) {
    final ator = _estados[atorId]!;
    final i = indice.clamp(0, _boloCompartilhar.length - 1);
    final ficar = _boloCompartilhar.removeAt(i);
    ator.cartas.add(ficar);
    // Junta 1 aleatória da Corte, embaralha e devolve 1 a cada
    // um que deu carta; o restante volta à Corte.
    final bolo = [..._boloCompartilhar];
    if (_corte.isNotEmpty) {
      bolo.add(_corte.removeAt(_random.nextInt(_corte.length)));
    }
    bolo.shuffle(_random);
    for (final contribuicao in _compartilhadas) {
      if (bolo.isEmpty) break;
      _estados[contribuicao.doadorId]?.cartas.add(bolo.removeLast());
    }
    _corte.addAll(bolo);
    _corte.shuffle(_random);
    _registrar(
      '${_nome(atorId)} compartilhou: ficou com '
      '$_compartilharMoedas moeda(s) e uma carta do bolo; quem '
      'deu carta recebeu outra embaralhada.',
      resultado: true,
    );
    _compartilhadas.clear();
    _compartilharMoedas = 0;
    _compartilharJuntada = null;
    _boloCompartilhar = [];
    _resolverPendenciaAtual(agora);
  }

  // --- Ações ------------------------------------------------------

  /// Trata uma ação de rede/solo. Devolve o motivo em pt-BR se
  /// recusar; `null` se aceitou. Enviou, travou.
  String? handleAction(
    String playerId,
    Map<String, Object?> action,
    DateTime agora,
  ) {
    final tipo = action['kind'] is String
        ? action['kind'] as String
        : (action['tipo'] is String ? action['tipo'] as String : '');
    if (_jogador(playerId) == null) return 'Jogador desconhecido.';
    final erro = _tratar(playerId, tipo, action, agora);
    if (erro == null) _resolverAutomaticos(agora);
    return erro;
  }

  int? _indiceDe(Map<String, Object?> action) =>
      action['indice'] is num ? (action['indice'] as num).round() : null;

  String? _pendenciaDe(String playerId, String tipo, String donoMsg) {
    if (fase != 'pendencia' || _pendencia?.tipo != tipo) {
      return 'Não é hora disso agora.';
    }
    if (_pendencia!.jogadorId != playerId) return donoMsg;
    return null;
  }

  String? _tratar(
    String playerId,
    String tipo,
    Map<String, Object?> action,
    DateTime agora,
  ) {
    switch (tipo) {
      case 'confirmar':
        if (fase == 'explicacao' || fase == 'resultado') {
          _confirmados.add(playerId);
          return null;
        }
        return 'Não é hora de confirmar.';
      case 'agir':
        return _agir(playerId, action, agora);
      case 'passar':
        if (!_podePassar(playerId)) {
          return _passaram.contains(playerId)
              ? 'Você já passou — enviou, travou.'
              : 'Você não responde nesta janela.';
        }
        _passaram.add(playerId);
        return null;
      case 'contestar':
        if (!_podeContestar(playerId)) {
          return _passaram.contains(playerId)
              ? 'Você já passou — enviou, travou.'
              : 'Você não pode contestar agora.';
        }
        _contestar(playerId, agora);
        return null;
      case 'bloquear':
        final papel = action['papel'] is String
            ? action['papel'] as String
            : '';
        if (!_papeisBloqueio(playerId).contains(papel)) {
          return 'Você não pode bloquear assim agora.';
        }
        _bloqueio = _Bloqueio(jogadorId: playerId, papel: papel);
        _passaram.clear();
        _registrar(
          '${_nome(playerId)} bloqueou alegando ${golpeNomePapel(papel)}!',
        );
        _abrirEtapa('janela_bloqueio');
        return null;
      case 'perder_influencia':
        final erro = _pendenciaDe(
          playerId,
          'perder_influencia',
          'Só o dono escolhe a influência que perde.',
        );
        if (erro != null) return erro;
        final indice = _indiceDe(action);
        if (indice == null || indice < 0 || indice >= influenciasDe(playerId)) {
          return 'Escolha uma das suas influências.';
        }
        _perderInfluencia(playerId, indice, agora);
        return null;
      case 'trocar':
        final erro = _pendenciaDe(
          playerId,
          'trocar_cartas',
          'Só quem alegou Trocar troca as cartas.',
        );
        if (erro != null) return erro;
        final manter = _listaIndices(action['manter']);
        if (manter == null ||
            manter.length != influenciasDe(playerId) ||
            manter.toSet().length != manter.length ||
            manter.any((i) => i < 0 || i >= _opcoesTroca.length)) {
          return 'Mantenha exatamente ${influenciasDe(playerId)} '
              'carta(s) das opções.';
        }
        _aplicarTroca(playerId, manter, agora);
        return null;
      case 'examinar_escolher':
        final erro = _pendenciaDe(
          playerId,
          'examinar_escolher',
          'Só o alvo escolhe a carta para Examinar.',
        );
        if (erro != null) return erro;
        final indice = _indiceDe(action);
        if (indice == null || indice < 0 || indice >= influenciasDe(playerId)) {
          return 'Escolha uma das suas cartas.';
        }
        _aplicarExaminarEscolher(playerId, indice, agora);
        return null;
      case 'examinar_decidir':
        final erro = _pendenciaDe(
          playerId,
          'examinar_decidir',
          'Só quem examinou decide.',
        );
        if (erro != null) return erro;
        _aplicarExaminarDecidir(playerId, action['forcar'] == true, agora);
        return null;
      case 'desordem_alvo':
        final erro = _pendenciaDe(
          playerId,
          'desordem_alvo',
          'Só o alvo entrega uma carta na Desordem.',
        );
        if (erro != null) return erro;
        final indice = _indiceDe(action);
        if (indice == null || indice < 0 || indice >= influenciasDe(playerId)) {
          return 'Escolha uma das suas cartas.';
        }
        _aplicarDesordemAlvo(playerId, indice, agora);
        return null;
      case 'desordem':
        final erro = _pendenciaDe(
          playerId,
          'desordem_trocar',
          'Só o Bobo da Corte arruma a Desordem.',
        );
        if (erro != null) return erro;
        final manter = _listaIndices(action['manter']);
        final devolverAlvo = action['devolverAlvo'] is num
            ? (action['devolverAlvo'] as num).round()
            : -1;
        if (manter == null ||
            manter.length != influenciasDe(playerId) ||
            manter.toSet().length != manter.length ||
            manter.any((i) => i < 0 || i >= _opcoesTroca.length) ||
            devolverAlvo < 0 ||
            devolverAlvo >= _opcoesTroca.length ||
            manter.contains(devolverAlvo)) {
          return 'Escolha as suas cartas e a que volta para o alvo.';
        }
        _aplicarDesordem(playerId, manter, devolverAlvo, agora);
        return null;
      case 'compartilhar_escolher':
        final erro = _pendenciaDe(
          playerId,
          'compartilhar_escolher',
          'Não é a sua vez de Compartilhar.',
        );
        if (erro != null) return erro;
        if (action['moeda'] == true) {
          if (moedasDe(playerId) < 1) {
            return 'Você não tem moeda: dê uma carta.';
          }
          _aplicarCompartilharEscolher(playerId, moeda: true, agora: agora);
          return null;
        }
        final indice = _indiceDe(action);
        if (indice == null || indice < 0 || indice >= influenciasDe(playerId)) {
          return 'Dê 1 moeda ou escolha 1 carta.';
        }
        _aplicarCompartilharEscolher(playerId, indice: indice, agora: agora);
        return null;
      case 'compartilhar_juntar':
        final erro = _pendenciaDe(
          playerId,
          'compartilhar_juntar',
          'Só o Socialista junta uma carta da mão.',
        );
        if (erro != null) return erro;
        final indice = _indiceDe(action);
        if (indice == null || indice < 0 || indice >= influenciasDe(playerId)) {
          return 'Escolha uma carta da sua mão para juntar.';
        }
        _aplicarCompartilharJuntar(playerId, indice, agora);
        return null;
      case 'compartilhar_ficar':
        final erro = _pendenciaDe(
          playerId,
          'compartilhar_ficar',
          'Só o Socialista escolhe a carta para ficar.',
        );
        if (erro != null) return erro;
        final indice = _indiceDe(action);
        if (indice == null ||
            indice < 0 ||
            indice >= _boloCompartilhar.length) {
          return 'Escolha uma carta do bolo para ficar.';
        }
        _aplicarCompartilharFicar(playerId, indice, agora);
        return null;
      case 'avancar':
        if (playerId != hostId) return 'Só o anfitrião pode avançar.';
        switch (fase) {
          case 'explicacao':
            _confirmados.clear();
            _abrirEtapa('turno');
          case 'turno':
            _acaoAutomaticaDoTurno(agora);
          case 'janela':
            _fecharJanela(agora);
          case 'janela_bloqueio':
            _cancelarAcao(agora, 'O bloqueio valeu: a ação caiu.');
          case 'pendencia':
            _escolhaAutomatica(agora);
          case 'resultado':
            fase = 'fim';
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

  List<int>? _listaIndices(Object? bruto) {
    if (bruto is! List) return null;
    final indices = <int>[];
    for (final item in bruto) {
      if (item is! num) return null;
      indices.add(item.round());
    }
    return indices;
  }

  String? _agir(String playerId, Map<String, Object?> action, DateTime agora) {
    if (fase != 'turno') return 'Não é hora de agir.';
    if (playerId != atorId) return 'Não é a sua vez.';
    if (!_vivo(playerId)) return 'Você já foi eliminado.';
    final acaoId = action['acao'] is String ? action['acao'] as String : '';
    final acao = golpeAcaoPorId(acaoId);
    if (acao == null) return 'Ação desconhecida.';
    if (!_acoesPossiveis(playerId).contains(acaoId)) {
      if (moedasDe(playerId) >= 10) {
        return 'Com 10 ou mais moedas, o Golpe de Estado é obrigatório.';
      }
      if (moedasDe(playerId) < acao.custo) {
        return 'Moedas insuficientes para ${acao.nome}.';
      }
      return 'Essa ação não dá agora.';
    }
    String? alvoId;
    if (acaoId == 'conversao') {
      alvoId = action['alvoId'] is String ? action['alvoId'] as String : null;
      alvoId ??= playerId;
      if (!_vivo(alvoId)) return 'Escolha um jogador vivo para converter.';
      final custo = alvoId == playerId ? 1 : 2;
      if (moedasDe(playerId) < custo) {
        return custo == 1
            ? 'Converter a si custa 1 moeda ao Asilo.'
            : 'Converter outro jogador custa 2 moedas ao Asilo.';
      }
      _estados[playerId]!.moedas -= custo;
    } else if (acao.precisaAlvo) {
      alvoId = action['alvoId'] is String ? action['alvoId'] as String : null;
      if (alvoId == null || alvoId == playerId || !_vivo(alvoId)) {
        return 'Escolha um alvo vivo.';
      }
      if (!_alvosPara(playerId, acaoId).contains(alvoId)) {
        return 'Mesma religião não pode fazer isso com o outro '
            '(A Reforma).';
      }
    }
    // Custo pago ao declarar, sem reembolso (Assassinar e Golpe
    // de Estado; Conversão já foi paga acima).
    if (acaoId != 'conversao') _estados[playerId]!.moedas -= acao.custo;
    _acao = _AcaoAtual(tipo: acaoId, atorId: playerId, alvoId: alvoId);
    _bloqueio = null;
    switch (acaoId) {
      case 'renda':
      case 'golpe':
      case 'conversao':
        // Incontestáveis: acontecem na hora.
        _executarAcao(agora);
      case 'ajuda':
        _registrar('${_nome(playerId)} pediu Ajuda Externa (+2).');
        _abrirJanela(agora);
      case 'corrupcao':
        _registrar(
          '${_nome(playerId)} alegou não ter '
          '${golpeNomePapel(config.slotDuque)} e quer levar o Asilo '
          '($_asilo moeda(s)) na Corrupção.',
        );
        _abrirJanela(agora);
      default:
        final papel = golpeNomePapel(acao.papelAlegado);
        _registrar(
          alvoId == null
              ? '${_nome(playerId)} alegou $papel: ${acao.nome}.'
              : '${_nome(playerId)} alegou $papel: ${acao.nome} '
                    'contra ${_nome(alvoId)}.',
        );
        _abrirJanela(agora);
    }
    return null;
  }

  // --- Visão ------------------------------------------------------

  /// Visão secreta de um jogador: só as próprias cartas vivas, o
  /// que examinou, as opções da própria troca/desordem e o bolo
  /// do próprio Compartilhar. Carta secreta alheia nunca entra.
  Map<String, Object?> viewFor(String playerId, DateTime agora) {
    final estado = _estados[playerId];
    final acao = _acao;
    final pendencia = _pendencia;
    final souDonoPendencia = pendencia?.jogadorId == playerId;
    final acoes = _acoesPossiveis(playerId);
    return {
      'gameId': 'golpe',
      'fase': fase,
      'rodada': rodada,
      'meuId': playerId,
      'isHost': playerId == hostId,
      'jogadores': [
        for (final j in jogadores)
          {
            'id': j.id,
            'nome': j.nome,
            'personagem': j.personagem,
            'cor': j.cor,
            'estilo': j.estilo,
            'conectado': j.conectado,
            'ehBot': j.ehBot,
            'moedas': moedasDe(j.id),
            'influencias': influenciasDe(j.id),
            'cartasReveladas': [...?_estados[j.id]?.cartasReveladas],
            'eliminado': eliminado(j.id),
            'religiao': religiaoDe(j.id),
            'ehVez':
                j.id == atorId &&
                const [
                  'turno',
                  'janela',
                  'janela_bloqueio',
                  'pendencia',
                ].contains(fase),
            'pontos': j.pontos,
            'pontosRodada': _pontosRodada[j.id] ?? 0,
          },
      ],
      'minhasCartas': [...?estado?.cartas],
      'minhaReligiao': religiaoDe(playerId),
      'atorId': atorId,
      'acaoAtual': acao == null
          ? null
          : {
              'tipo': acao.tipo,
              'atorId': acao.atorId,
              'alvoId': acao.alvoId,
              'papelAlegado': acao.papelAlegado,
            },
      'bloqueio': _bloqueio == null
          ? null
          : {'jogadorId': _bloqueio!.jogadorId, 'papel': _bloqueio!.papel},
      'confirmados': confirmados,
      'euConfirmei': _confirmados.contains(playerId),
      'segundosRestantes': 0,
      'tempoDaFase': 0,
      'etapaJanela': switch (fase) {
        'janela' => _etapaBloqueio ? 'bloqueio' : 'contestacao',
        'janela_bloqueio' => 'contestacao_bloqueio',
        _ => '',
      },
      'passaram': passaram,
      'possoAgir': fase == 'turno' && playerId == atorId && _vivo(playerId),
      'acoesPossiveis': acoes,
      'alvosPossiveis': fase == 'turno' && playerId == atorId
          ? [
              for (final id in _vivos)
                if (id != playerId) id,
            ]
          : const <String>[],
      'alvosPorAcao': {
        for (final acaoId in acoes) acaoId: _alvosPara(playerId, acaoId),
      },
      'possoContestar': _podeContestar(playerId),
      'possoBloquearCom': _papeisBloqueio(playerId),
      'possoPassar': _podePassar(playerId),
      'jaPassei': _passaram.contains(playerId),
      'pendencia': pendencia == null
          ? null
          : {'tipo': pendencia.tipo, 'jogadorId': pendencia.jogadorId},
      'pendenciasRestantes': _filaPendencias.length,
      'opcoesTroca':
          souDonoPendencia &&
              const [
                'trocar_cartas',
                'desordem_trocar',
              ].contains(pendencia?.tipo)
          ? [..._opcoesTroca]
          : const <String>[],
      'cartaExaminada':
          souDonoPendencia &&
              pendencia?.tipo == 'examinar_decidir' &&
              _examinado != null
          ? {'alvoId': _examinado!.alvoId, 'papel': _examinado!.papel}
          : null,
      'boloCompartilhar':
          souDonoPendencia && pendencia?.tipo == 'compartilhar_ficar'
          ? [..._boloCompartilhar]
          : const <String>[],
      'corrupcaoMostradas': [..._corrupcaoMostradas],
      'historico': [
        for (final linha in _historico.skip(max(0, _historico.length - 12)))
          linha,
      ],
      'ultimoResultado': _ultimoResultado,
      'placar': partyPlacar(jogadores, pontosRodada: _pontosRodada),
      'vencedorId': _vencedorId,
      'configuracao': config.toJson(),
      'papeisEmJogo': [for (final p in papeisEmJogo) p.id],
      'reforma': config.reforma,
      'asilo': _asilo,
      'totalRodadas': rodada,
      'metaPontos': 0,
      'copiasPorPapel': _copiasPorPapel,
      'cartasNaCorte': _corte.length,
      'cartasNoMonte': _corte.length,
    };
  }
}
