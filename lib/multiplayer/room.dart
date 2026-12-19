/// Sala multiplayer e contrato de adaptador de jogo.
///
/// A sala é lógica pura (sem rede): valida entrada, prontidão, início e
/// reconexão, e roteia ações para o [GameAdapter] do jogo escolhido.
/// Quem fala com a rede é o servidor do anfitrião (`host_server.dart`).
library;

import 'protocol.dart';

/// Um jogador da sala.
class RoomPlayer {
  RoomPlayer({
    required this.id,
    required this.name,
    required this.token,
    this.isHost = false,
    this.ready = false,
    this.connected = true,
    String? avatarId,
    String? corId,
    String? estilo,
  }) : avatarId = normalizeProfileId(avatarId, fallback: defaultAvatarId),
       corId = normalizeProfileId(corId, fallback: defaultCorId),
       estilo = sanitizeEstilo(estilo);

  final String id;
  String name;
  final String token;
  final bool isHost;
  bool ready;
  bool connected;

  /// Personagem escolhido pelo jogador (catálogo em
  /// `lib/ui/player_avatar.dart`); padrão para cliente sem perfil.
  String avatarId;

  /// Cor escolhida pelo jogador; padrão para cliente sem perfil.
  String corId;

  /// Estilo personalizado codificado (ver `sanitizeEstilo` em
  /// `protocol.dart`); [defaultEstilo] para cliente antigo ou
  /// jogador sem personalização extra.
  String estilo;

  /// Visão pública do jogador no lobby (sem o token, que é secreto).
  Map<String, Object?> toLobbyJson() => {
    'id': id,
    'name': name,
    'avatarId': avatarId,
    'corId': corId,
    'estilo': estilo,
    'isHost': isHost,
    'ready': ready,
    'connected': connected,
  };
}

enum RoomPhase { lobby, playing, finished }

/// Resultado de uma operação da sala: sucesso ou erro com código estável.
class RoomResult {
  const RoomResult.ok([this.player]) : errorCode = null, errorMessage = null;
  const RoomResult.error(this.errorCode, this.errorMessage) : player = null;

  final RoomPlayer? player;
  final String? errorCode;
  final String? errorMessage;

  bool get ok => errorCode == null;
}

/// Contrato para plugar um motor de jogo na sala.
///
/// O anfitrião chama [start] com os jogadores, entrega ações já validadas
/// quanto a identidade/fase via [handleAction] e pede a visão serializável
/// de cada jogador em [viewFor] — é essa visão (e só ela) que viaja para o
/// celular de cada um, preservando informações secretas.
///
/// Jogos com fases cronometradas chamam [onStateChanged] quando o estado
/// muda sem ação de jogador (virada de fase, contagem regressiva), para a
/// sala retransmitir as visões a todos.
abstract class GameAdapter {
  String get gameId;
  String get title;
  int get minPlayers;
  int get maxPlayers;
  bool get isFinished;

  /// Aviso de mudança de estado por tempo (ligado pelo servidor).
  void Function()? onStateChanged;

  void start(List<RoomPlayer> players);

  /// Presença vinda da rede: a sala avisa quando um jogador cai ou
  /// reconecta, para o jogo não travar esperando quem saiu. Contrato
  /// opcional — a implementação padrão ignora; jogos com fases
  /// cronometradas sobrescrevem (o Complete a frase já faz isso).
  void setConnected(String playerId, bool connected) {}

  /// A sala avisa quem é o anfitrião ao ser criada, para o jogo poder
  /// decidir coisas ainda no lobby (ex.: aprovar categorias sugeridas
  /// no Stop). Padrão: ignora.
  void definirAnfitriao(String hostId) {}

  /// Tipos de ação aceitos ainda no lobby (antes de a partida
  /// começar), roteados ao adaptador. Padrão: nenhum.
  Set<String> get lobbyActionKinds => const {};

  /// Dados do jogo para a tela do lobby deste jogador (ex.: no
  /// Stop, categorias escolhidas e sugestões da turma). Padrão:
  /// nada — o lobby genérico basta.
  Map<String, Object?> lobbyViewFor(String playerId) => const {};

  // --- Ambiente da noite (sala que dura a noite inteira) ---------

  /// Esta sala é o ambiente da noite (vários jogos na mesma sala)?
  bool get isAmbienteNoite => false;

  /// Estado do ambiente para distribuir (`ambiente_estado`).
  Map<String, Object?>? get ambienteJson => null;

  /// A sala avisa a lista atual (entrada, saída, presença, perfil)
  /// para o ambiente espelhar os jogadores.
  void sincronizarJogadores(List<RoomPlayer> players) {}

  /// Aplica uma ação do ambiente (`ambiente_acao`). Devolve erro
  /// legível ou `null` se ok.
  String? aplicarAmbienteAcao(String playerId, Map<String, Object?> action) =>
      'Esta sala não é um ambiente da noite.';

  /// Código da sala, para o ambiente mostrar no lobby.
  void definirCodigoSala(String codigo) {}

  /// O jogo da fila terminou e espera voltar ao ambiente?
  bool get jogoAmbienteTerminado => false;

  /// Registra o resultado do jogo terminado e volta ao ambiente.
  String? concluirJogoAmbiente() => 'Nenhum jogo para concluir.';

  /// Motivo legível para a partida ainda não poder começar mesmo
  /// com todo mundo pronto (ex.: Stop sem categorias suficientes
  /// escolhidas pelo anfitrião). `null` = pode começar.
  String? get motivoNaoComecar => null;

  /// Visão do jogo para um jogador específico (JSON serializável).
  ///
  /// A sala enriquece a visão com o perfil de cada jogador antes de
  /// ela viajar (ver [Room.adapter]): entradas de `jogadores`,
  /// `placar` e `serie` com `id` ganham `avatarId`/`corId`/`estilo`,
  /// entradas de `resultados` (e respostas já reveladas de confrontos)
  /// com `autorId` ganham `autorAvatarId`/`autorCorId`/`autorEstilo`,
  /// sugestões do lobby ganham o mesmo trio do autor e a visão ganha
  /// o mapa `perfis` (id → nome/avatarId/corId/estilo). Resposta ainda
  /// anônima (sem `autorId`) nunca ganha estilo do autor: estilo é
  /// único por jogador e entregaria quem escreveu antes da revelação.
  Map<String, Object?> viewFor(String playerId);

  /// Aplica uma ação de um jogador. Retorna erro legível ou `null` se ok.
  String? handleAction(String playerId, Map<String, Object?> action);

  /// Libera relógios/recursos quando a sala fecha.
  void dispose() {}
}

/// A sala do anfitrião: jogadores, fase e o jogo em andamento.
///
/// O adaptador é obrigatório: hoje o único jogo é o Complete a frase;
/// quando o próximo jogo for aprovado, ele entra pelo mesmo contrato
/// [GameAdapter], sem mudar a sala.
class Room {
  Room({
    required this.code,
    required String hostName,
    required GameAdapter adapter,
    this.maxPlayers = 12,
    String? hostAvatarId,
    String? hostCorId,
    String? hostEstilo,
  }) {
    // Quem acessa [adapter] (servidor, tela do anfitrião) recebe o
    // adaptador com a visão já enriquecida com os perfis; todo o
    // resto é repassado ao adaptador do jogo sem mudança.
    _adapter = _ProfileEnrichingAdapter(adapter, () => _players);
    final host = RoomPlayer(
      id: 'p1',
      name: hostName.trim(),
      token: generateToken(),
      isHost: true,
      ready: true,
      avatarId: hostAvatarId,
      corId: hostCorId,
      estilo: hostEstilo,
    );
    _players.add(host);
    _hostId = host.id;
    adapter.definirAnfitriao(host.id);
  }

  final String code;
  final int maxPlayers;
  late final GameAdapter _adapter;

  /// Adaptador do jogo com a visão enriquecida com
  /// `avatarId`/`corId`/`estilo` por jogador (ver [GameAdapter.viewFor]).
  GameAdapter get adapter => _adapter;

  RoomPhase phase = RoomPhase.lobby;

  final List<RoomPlayer> _players = [];
  late final String _hostId;
  int _nextId = 2;

  List<RoomPlayer> get players => List.unmodifiable(_players);
  RoomPlayer get host => _players.firstWhere((p) => p.id == _hostId);
  int get minPlayers => adapter.minPlayers;

  RoomPlayer? playerById(String id) {
    for (final player in _players) {
      if (player.id == id) return player;
    }
    return null;
  }

  /// Todos os conectados prontos e gente suficiente para começar.
  bool get canStart =>
      phase == RoomPhase.lobby &&
      adapter.motivoNaoComecar == null &&
      _players.where((p) => p.connected).length >= minPlayers &&
      _players.where((p) => p.connected).every((p) => p.ready);

  /// Entrada de um convidado. Com [token] válido, é reconexão do mesmo
  /// jogador (mesmo durante a partida); sem token, é jogador novo e só
  /// entra no lobby. [avatarId]/[corId]/[estilo] são o perfil
  /// personalizado; ausentes (cliente antigo), entram os padrões. Na
  /// reconexão, avatar/cor guardados são preservados e só mudam se
  /// vier um novo válido; o [estilo] muda sempre que o campo vem
  /// presente (inclusive `''`, que é o jogador tirando a
  /// personalização) e é preservado quando o campo não vem (cliente
  /// antigo reconectando).
  RoomResult join({
    required String name,
    required String code,
    String? token,
    String? avatarId,
    String? corId,
    String? estilo,
  }) {
    if (code.trim().toUpperCase() != this.code.toUpperCase()) {
      return const RoomResult.error(
        'codigo_invalido',
        'Código da sala incorreto. Confira com o anfitrião.',
      );
    }
    if (token != null && token.isNotEmpty) {
      for (final player in _players) {
        if (player.token == token) {
          player.connected = true;
          if (avatarId != null && avatarId.trim().isNotEmpty) {
            player.avatarId = normalizeProfileId(
              avatarId,
              fallback: player.avatarId,
            );
          }
          if (corId != null && corId.trim().isNotEmpty) {
            player.corId = normalizeProfileId(corId, fallback: player.corId);
          }
          if (estilo != null) {
            player.estilo = sanitizeEstilo(estilo);
          }
          adapter.setConnected(player.id, true);
          adapter.sincronizarJogadores(_players);
          syncPhase();
          return RoomResult.ok(player);
        }
      }
      // Token desconhecido: cai para entrada normal se ainda der.
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 24) {
      return const RoomResult.error(
        'nome_invalido',
        'Digite um nome de 1 a 24 caracteres.',
      );
    }
    // No ambiente da noite, quem chega entre jogos (catálogo,
    // configuração, entre-jogos, pódio) entra direto para a
    // próxima votação; só durante um jogo é que espera.
    if (phase == RoomPhase.playing ||
        (phase != RoomPhase.lobby && !adapter.isAmbienteNoite)) {
      return const RoomResult.error(
        'partida_iniciada',
        'A partida já começou. Peça ao anfitrião para abrir uma nova sala.',
      );
    }
    final duplicate = _players.any(
      (p) => p.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      return const RoomResult.error(
        'nome_duplicado',
        'Já há um jogador com esse nome na sala.',
      );
    }
    if (_players.length >= maxPlayers ||
        _players.length >= adapter.maxPlayers) {
      return RoomResult.error(
        'sala_cheia',
        'A sala está cheia (máximo de ${adapter.maxPlayers} jogadores).',
      );
    }
    final player = RoomPlayer(
      id: 'p${_nextId++}',
      name: trimmed,
      token: generateToken(),
      avatarId: avatarId,
      corId: corId,
      estilo: estilo,
    );
    _players.add(player);
    adapter.sincronizarJogadores(_players);
    return RoomResult.ok(player);
  }

  /// Atualiza nome/personagem/cor/estilo de um jogador já na sala
  /// (montar o personagem dentro do ambiente, sem reconectar).
  RoomResult updateProfile(
    String playerId, {
    String? name,
    String? avatarId,
    String? corId,
    String? estilo,
  }) {
    final player = playerById(playerId);
    if (player == null) {
      return const RoomResult.error(
        'jogador_desconhecido',
        'Jogador não está na sala.',
      );
    }
    final trimmed = name?.trim();
    if (trimmed != null && trimmed.isNotEmpty && trimmed.length <= 24) {
      player.name = trimmed;
    }
    if (avatarId != null && avatarId.trim().isNotEmpty) {
      player.avatarId = normalizeProfileId(avatarId, fallback: player.avatarId);
    }
    if (corId != null && corId.trim().isNotEmpty) {
      player.corId = normalizeProfileId(corId, fallback: player.corId);
    }
    if (estilo != null) player.estilo = sanitizeEstilo(estilo);
    adapter.sincronizarJogadores(_players);
    return RoomResult.ok(player);
  }

  RoomResult setReady(String playerId, bool ready) {
    final player = playerById(playerId);
    if (player == null) {
      return const RoomResult.error(
        'jogador_desconhecido',
        'Jogador não está na sala.',
      );
    }
    if (phase == RoomPhase.playing ||
        (phase != RoomPhase.lobby && !adapter.isAmbienteNoite)) {
      return const RoomResult.error(
        'partida_iniciada',
        'A partida já começou.',
      );
    }
    player.ready = player.isHost ? true : ready;
    adapter.sincronizarJogadores(_players);
    return RoomResult.ok(player);
  }

  /// Só o anfitrião inicia, com gente suficiente e todos prontos.
  RoomResult start(String requesterId) {
    if (requesterId != _hostId) {
      return const RoomResult.error(
        'so_anfitriao',
        'Só o anfitrião pode começar a partida.',
      );
    }
    if (phase != RoomPhase.lobby) {
      return const RoomResult.error(
        'partida_iniciada',
        'A partida já começou.',
      );
    }
    if (_players.where((p) => p.connected).length < minPlayers) {
      return RoomResult.error(
        'jogadores_insuficientes',
        'É preciso pelo menos $minPlayers jogadores conectados.',
      );
    }
    if (!_players.where((p) => p.connected).every((p) => p.ready)) {
      return const RoomResult.error(
        'nem_todos_prontos',
        'Espere todos marcarem que estão prontos.',
      );
    }
    final motivo = adapter.motivoNaoComecar;
    if (motivo != null) {
      return RoomResult.error('nao_pode_comecar', motivo);
    }
    phase = RoomPhase.playing;
    adapter.start(_players.where((p) => p.connected).toList());
    return RoomResult.ok(host);
  }

  /// Começa o jogo da fila no ambiente da noite: o adaptador do
  /// ambiente já preparou o jogo configurado pela votação; aqui a
  /// sala valida gente suficiente e inicia com os conectados.
  /// Prontidão do lobby não trava: quem votou na configuração já
  /// está na noite.
  RoomResult startAmbienteGame(String requesterId) {
    if (!adapter.isAmbienteNoite) {
      return const RoomResult.error(
        'sem_ambiente',
        'Esta sala não é um ambiente da noite.',
      );
    }
    if (requesterId != _hostId) {
      return const RoomResult.error(
        'so_anfitriao',
        'Só o anfitrião começa o jogo da fila.',
      );
    }
    if (phase == RoomPhase.playing) {
      return const RoomResult.error(
        'partida_iniciada',
        'Já há um jogo acontecendo.',
      );
    }
    final conectados = _players.where((p) => p.connected).toList();
    if (conectados.length < adapter.minPlayers) {
      return RoomResult.error(
        'jogadores_insuficientes',
        'Este jogo precisa de pelo menos ${adapter.minPlayers} '
            'jogadores conectados (agora são ${conectados.length}).',
      );
    }
    final motivo = adapter.motivoNaoComecar;
    if (motivo != null) {
      return RoomResult.error('nao_pode_comecar', motivo);
    }
    phase = RoomPhase.playing;
    adapter.start(conectados);
    adapter.sincronizarJogadores(_players);
    return RoomResult.ok(host);
  }

  /// Volta do pódio de um jogo para o ambiente: registra o
  /// resultado no placar da noite e reabre a sala para a votação
  /// do próximo passo (e para quem chegar pelo QR).
  RoomResult voltarAoAmbiente(String requesterId) {
    if (!adapter.isAmbienteNoite) {
      return const RoomResult.error(
        'sem_ambiente',
        'Esta sala não é um ambiente da noite.',
      );
    }
    if (requesterId != _hostId) {
      return const RoomResult.error(
        'so_anfitriao',
        'Só o anfitrião volta ao ambiente.',
      );
    }
    if (!adapter.jogoAmbienteTerminado) {
      return const RoomResult.error(
        'jogo_nao_terminou',
        'O jogo ainda não terminou.',
      );
    }
    final erro = adapter.concluirJogoAmbiente();
    if (erro != null) return RoomResult.error('acao_invalida', erro);
    phase = RoomPhase.lobby;
    adapter.sincronizarJogadores(_players);
    return RoomResult.ok(host);
  }

  /// Ação de um jogador durante a partida, roteada ao adaptador.
  ///
  /// Com a partida encerrada, ações ainda são aceitas para o adaptador
  /// poder tratar "jogar de novo" na mesma sala; qualquer outra ação é
  /// rejeitada pelo próprio jogo.
  RoomResult act(String playerId, Map<String, Object?> action) {
    final player = playerById(playerId);
    if (player == null || !player.connected) {
      return const RoomResult.error(
        'jogador_desconhecido',
        'Jogador não está conectado.',
      );
    }
    if (phase == RoomPhase.lobby &&
        !adapter.lobbyActionKinds.contains(action['kind'])) {
      return const RoomResult.error(
        'fora_da_partida',
        'A partida ainda não começou.',
      );
    }
    final error = adapter.handleAction(playerId, action);
    if (error != null) return RoomResult.error('acao_invalida', error);
    adapter.sincronizarJogadores(_players);
    syncPhase();
    return RoomResult.ok(player);
  }

  /// Alinha a fase da sala com o jogo (fim por tempo, jogar de novo).
  void syncPhase() {
    if (phase == RoomPhase.playing && adapter.isFinished) {
      phase = RoomPhase.finished;
    } else if (phase == RoomPhase.finished && !adapter.isFinished) {
      phase = RoomPhase.playing;
    }
  }

  /// Queda de conexão: o jogador fica na sala para poder reconectar com o
  /// token. No lobby, quem saiu de vez pode ser removido pelo anfitrião.
  /// O jogo é avisado ([GameAdapter.setConnected]) para a fase não
  /// travar esperando quem caiu.
  void disconnect(String playerId) {
    final player = playerById(playerId);
    if (player != null && !player.isHost) {
      player.connected = false;
      if (phase == RoomPhase.lobby) player.ready = false;
      adapter.setConnected(player.id, false);
      adapter.sincronizarJogadores(_players);
      syncPhase();
    }
  }

  /// Saída voluntária no lobby remove o jogador; durante a partida, só
  /// marca desconectado (avisando o jogo) para não quebrar a partida
  /// dos outros.
  void leave(String playerId) {
    final player = playerById(playerId);
    if (player == null || player.isHost) return;
    if (phase == RoomPhase.lobby ||
        (phase == RoomPhase.finished && adapter.isAmbienteNoite)) {
      _players.remove(player);
      adapter.sincronizarJogadores(_players);
    } else {
      player.connected = false;
      adapter.setConnected(player.id, false);
      adapter.sincronizarJogadores(_players);
      syncPhase();
    }
  }

  /// Estado do lobby para transmitir (sem tokens), com os dados
  /// do jogo para este jogador em `extraJogo` (cada celular vê a
  /// sua parte: ex. a própria sugestão de categoria no Stop).
  Map<String, Object?> lobbyJson({String? playerId}) => {
    'roomCode': code,
    'phase': phase.name,
    'gameId': adapter.gameId,
    'gameTitle': adapter.title,
    'minPlayers': minPlayers,
    'maxPlayers': adapter.maxPlayers,
    'canStart': canStart,
    'motivoNaoComecar': adapter.motivoNaoComecar,
    'players': [for (final p in _players) p.toLobbyJson()],
    'extraJogo': adapter.lobbyViewFor(playerId ?? _hostId),
    'isAmbiente': adapter.isAmbienteNoite,
    if (adapter.ambienteJson != null) 'ambiente': adapter.ambienteJson,
  };
}

/// Adaptador que repassa tudo ao jogo e só enriquece a visão com o
/// perfil (avatar/cor/estilo) de cada jogador da sala. É o que permite lobby,
/// respostas reveladas e pódio mostrarem o personagem de cada um sem
/// o motor do jogo precisar conhecer personalização.
class _ProfileEnrichingAdapter extends GameAdapter {
  _ProfileEnrichingAdapter(this._inner, this._players);

  final GameAdapter _inner;
  final List<RoomPlayer> Function() _players;

  @override
  String get gameId => _inner.gameId;

  @override
  String get title => _inner.title;

  @override
  int get minPlayers => _inner.minPlayers;

  @override
  int get maxPlayers => _inner.maxPlayers;

  @override
  bool get isFinished => _inner.isFinished;

  @override
  void Function()? get onStateChanged => _inner.onStateChanged;

  @override
  set onStateChanged(void Function()? callback) =>
      _inner.onStateChanged = callback;

  @override
  void start(List<RoomPlayer> players) => _inner.start(players);

  @override
  void setConnected(String playerId, bool connected) =>
      _inner.setConnected(playerId, connected);

  @override
  void definirAnfitriao(String hostId) => _inner.definirAnfitriao(hostId);

  @override
  Set<String> get lobbyActionKinds => _inner.lobbyActionKinds;

  @override
  String? get motivoNaoComecar => _inner.motivoNaoComecar;

  @override
  Map<String, Object?> lobbyViewFor(String playerId) {
    final view = Map<String, Object?>.of(_inner.lobbyViewFor(playerId));
    // Sugestões (Stop) ganham nome/avatar/cor do autor.
    final sugestoes = view['sugestoes'];
    if (sugestoes is List) {
      final byId = {for (final player in _players()) player.id: player};
      view['sugestoes'] = [
        for (final entry in sugestoes)
          if (entry is Map)
            {
              for (final field in entry.entries)
                field.key.toString(): field.value,
              'autorNome': byId[entry['autorId']]?.name,
              'autorAvatarId': byId[entry['autorId']]?.avatarId,
              'autorCorId': byId[entry['autorId']]?.corId,
              'autorEstilo': byId[entry['autorId']]?.estilo,
            }
          else
            entry,
      ];
    }
    return view;
  }

  @override
  bool get isAmbienteNoite => _inner.isAmbienteNoite;

  @override
  Map<String, Object?>? get ambienteJson => _inner.ambienteJson;

  @override
  void sincronizarJogadores(List<RoomPlayer> players) =>
      _inner.sincronizarJogadores(players);

  @override
  String? aplicarAmbienteAcao(String playerId, Map<String, Object?> action) =>
      _inner.aplicarAmbienteAcao(playerId, action);

  @override
  void definirCodigoSala(String codigo) => _inner.definirCodigoSala(codigo);

  @override
  bool get jogoAmbienteTerminado => _inner.jogoAmbienteTerminado;

  @override
  String? concluirJogoAmbiente() => _inner.concluirJogoAmbiente();

  @override
  String? handleAction(String playerId, Map<String, Object?> action) =>
      _inner.handleAction(playerId, action);

  @override
  void dispose() => _inner.dispose();

  @override
  Map<String, Object?> viewFor(String playerId) {
    final view = Map<String, Object?>.of(_inner.viewFor(playerId));
    final byId = {for (final player in _players()) player.id: player};

    // Mapa completo de perfis, para a tela resolver qualquer id.
    view['perfis'] = {
      for (final player in _players())
        player.id: {
          'nome': player.name,
          'avatarId': player.avatarId,
          'corId': player.corId,
          'estilo': player.estilo,
        },
    };

    // Listas de jogadores/placar: perfil ao lado de nome e pontos.
    for (final key in const ['jogadores', 'placar', 'serie']) {
      final list = view[key];
      if (list is! List) continue;
      view[key] = [
        for (final entry in list)
          if (entry is Map)
            _withProfile(entry, byId[entry['id']], robot: entry['robo'] == true)
          else
            entry,
      ];
    }

    // Respostas reveladas: perfil do autor ao lado do nome.
    final resultados = view['resultados'];
    if (resultados is List) {
      view['resultados'] = [
        for (final entry in resultados)
          if (entry is Map)
            _withAuthorProfile(
              entry,
              byId[entry['autorId']],
              robot: entry['robo'] == true,
            )
          else
            entry,
      ];
    }

    // Confrontos (Complete a frase): o estilo do autor só entra
    // depois da revelação, quando a resposta já traz `autorId`.
    // Antes disso a resposta é anônima e estilo único entregaria o
    // autor — então `autorEstilo` fica nulo, igual ao solo.
    Map<String, Object?> withRevealedAuthorStyle(Map entry) => {
      for (final field in entry.entries) field.key.toString(): field.value,
      'autorEstilo': entry['autorId'] == null
          ? null
          : byId[entry['autorId']]?.estilo ?? defaultEstilo,
    };
    Map<String, Object?> enrichConfronto(Map confronto) => {
      for (final field in confronto.entries)
        field.key.toString(): field.key == 'respostas' && field.value is List
            ? [
                for (final entry in field.value as List)
                  if (entry is Map) withRevealedAuthorStyle(entry) else entry,
              ]
            : field.value,
    };
    final confrontos = view['confrontos'];
    if (confrontos is List) {
      view['confrontos'] = [
        for (final entry in confrontos)
          if (entry is Map) enrichConfronto(entry) else entry,
      ];
    }
    for (final key in const ['confrontoAtual', 'ultimoConfronto']) {
      final confronto = view[key];
      if (confronto is Map) view[key] = enrichConfronto(confronto);
    }

    // Confirmação para passar: estilo ao lado de quem já confirmou
    // e de quem falta, para a tela mostrar a mesa personalizada.
    final confirmacao = view['confirmacao'];
    if (confirmacao is Map) {
      Map<String, Object?> enrichPessoa(Object? entry) => entry is Map
          ? {
              for (final field in entry.entries)
                field.key.toString(): field.value,
              'estilo': byId[entry['id']]?.estilo ?? defaultEstilo,
            }
          : <String, Object?>{};
      view['confirmacao'] = {
        for (final field in confirmacao.entries)
          field.key.toString(): switch (field.key) {
            'confirmados' || 'faltam' when field.value is List => [
              for (final entry in field.value as List) enrichPessoa(entry),
            ],
            _ => field.value,
          },
      };
    }
    return view;
  }

  Map<String, Object?> _withProfile(
    Map<dynamic, dynamic> entry,
    RoomPlayer? player, {
    required bool robot,
  }) {
    return {
      for (final field in entry.entries) field.key.toString(): field.value,
      'avatarId': player?.avatarId ?? (robot ? 'robo' : defaultAvatarId),
      'corId': player?.corId ?? (robot ? 'turquesa' : defaultCorId),
      'estilo': player?.estilo ?? sanitizeEstilo(entry['estilo']),
    };
  }

  Map<String, Object?> _withAuthorProfile(
    Map<dynamic, dynamic> entry,
    RoomPlayer? player, {
    required bool robot,
  }) {
    return {
      for (final field in entry.entries) field.key.toString(): field.value,
      'autorAvatarId': player?.avatarId ?? (robot ? 'robo' : defaultAvatarId),
      'autorCorId': player?.corId ?? (robot ? 'turquesa' : defaultCorId),
      'autorEstilo': player?.estilo ?? sanitizeEstilo(entry['autorEstilo']),
    };
  }
}
