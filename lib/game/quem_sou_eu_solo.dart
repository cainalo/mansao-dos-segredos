/// Sessão do **modo solo** do Quem sou eu?: um humano contra bots
/// com personalidade, sem rede nem Wi-Fi.
///
/// Os bots jogam de verdade: cada um mantém a lista de candidatos
/// do banco compatíveis com as respostas que já recebeu e escolhe
/// a pergunta pronta que melhor divide os candidatos restantes
/// (eliminação real). Quando os candidatos ficam poucos, palpitam
/// — a habilidade define o risco (craque espera sobrar 2, caótico
/// arrisca com 5). Bots só usam pergunta pronta (o app responde),
/// então o humano foca em deduzir a própria identidade; nas
/// perguntas livres do humano, os bots votam pela verdade quando a
/// pergunta menciona um atributo conhecido (palavras-chave) e
/// "não sei" no resto. O histórico dos bots é público, como numa
/// mesa de verdade.
///
/// Tempo só na vez de perguntar/palpitar; revelação avança quando
/// todos confirmarem (bots confirmam nos ritmos deles). Enquanto
/// a explicação estiver aberta na tela do humano, relógio e bots
/// esperam. A tela chama [tick] a cada 250 ms; testes usam
/// [avancarTempo] para rodar a partida sem esperar de verdade.
library;

import 'dart:math';

import '../data/quem_sou_eu_content.dart';
import 'party_common.dart';
import 'quem_sou_eu_engine.dart';

/// Candidato do banco na cabeça de um bot.
class _Candidato {
  const _Candidato({
    required this.nome,
    required this.atributos,
    required this.daTurma,
  });

  final String nome;

  /// `null` = identidade da turma (pergunta pronta: "não sei").
  final Set<String>? atributos;
  final bool daTurma;
}

/// Ação agendada de bot (agir na vez, votar ou confirmar).
typedef _AcaoBot = ({DateTime em, String botId, String tipo});

/// Partida solo de Quem sou eu? em andamento.
class QuemSouEuSoloSession {
  QuemSouEuSoloSession({
    QuemSouEuConfig config = const QuemSouEuConfig(),
    String nomeHumano = 'Você',
    int personagemHumano = 0,
    int corHumano = 0,
    String estiloHumano = '',
    int quantidadeBots = 5,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed) {
    final jogadores = partyJogadoresSolo(
      nomeHumano: nomeHumano,
      personagemHumano: personagemHumano,
      corHumano: corHumano,
      estiloHumano: estiloHumano,
      quantidadeBots: quantidadeBots.clamp(2, 11),
      random: _random,
    );
    _bots = {
      for (final jogador in jogadores)
        if (jogador.ehBot)
          jogador.id: partyBotPorNome(jogador.nome) ?? partyBots.first,
    };
    _game = QuemSouEuGame(
      config: this.config,
      jogadores: jogadores,
      hostId: humanId,
      seed: _random.nextInt(1 << 31),
    );
    _candidatosBase = [
      for (final identidade in quemSouEuIdentidadesDasCategorias(
        this.config.categorias,
      ))
        _Candidato(
          nome: identidade.nome,
          atributos: identidade.atributos,
          daTurma: false,
        ),
      for (final identidade in this.config.identidadesTurma)
        _Candidato(nome: identidade.nome, atributos: null, daTurma: true),
    ];
    _agora = DateTime.now();
    _ultimoTickReal = _agora;
    _game.start(_agora);
    _agendarBots();
  }

  static const String humanId = 'humano';

  final QuemSouEuConfig config;
  final Random _random;
  late final QuemSouEuGame _game;
  late final Map<String, PartyBot> _bots;
  late final List<_Candidato> _candidatosBase;

  /// Relógio da sessão (virtual: anda com [tick]/[avancarTempo]).
  late DateTime _agora;
  late DateTime _ultimoTickReal;

  /// Explicação aberta na tela do humano: tempo e bots esperam.
  bool _cenaAberta = false;

  final List<_AcaoBot> _fila = [];

  /// Chave do que já foi agendado, para não reagendar a cada passo.
  String _chaveAgendada = '';

  QuemSouEuGame get game => _game;
  bool get isFinished => _game.isFinished;

  /// Visão do humano (mesmo contrato da sala multiplayer).
  Map<String, Object?> get view => _game.viewFor(humanId, _agora);

  /// Ação do humano (`pergunta_pronta`, `pergunta_livre`,
  /// `votar_resposta`, `palpite`, `passar`, `confirmar`,
  /// `cena_aberta`, `cena_fechada`, `revanche`). Devolve erro
  /// legível ou `null` se valeu.
  String? action(String tipo, [Map<String, Object?> dados = const {}]) {
    if (tipo == 'cena_aberta') _cenaAberta = true;
    if (tipo == 'cena_fechada') _cenaAberta = false;
    final erro = _game.handleAction(humanId, {'kind': tipo, ...dados}, _agora);
    if (erro == null) {
      if (tipo == 'revanche') _fila.clear();
      _agendarBots();
    }
    return erro;
  }

  /// Passo do relógio real (a tela chama a cada 250 ms).
  void tick() {
    final agoraReal = DateTime.now();
    var delta = agoraReal.difference(_ultimoTickReal);
    _ultimoTickReal = agoraReal;
    if (delta.isNegative) delta = Duration.zero;
    if (delta > const Duration(seconds: 2)) {
      delta = const Duration(seconds: 2);
    }
    avancarTempo(delta);
  }

  /// Avança o relógio da sessão, processando timeout da vez e as
  /// ações dos bots no caminho. Com a explicação aberta, o tempo
  /// fica congelado (bots e relógio esperam a leitura).
  void avancarTempo(Duration duracao) {
    if (_cenaAberta || duracao <= Duration.zero) return;
    var restante = duracao;
    const passo = Duration(milliseconds: 100);
    while (restante > Duration.zero) {
      final atual = restante < passo ? restante : passo;
      _agora = _agora.add(atual);
      restante -= atual;
      _game.tick(_agora);
      _processarBots();
      _agendarBots();
    }
  }

  // -----------------------------------------------------------------
  // Agendamento dos bots
  // -----------------------------------------------------------------

  String get _chaveAtual {
    final view = _game.viewFor(humanId, _agora);
    final pergunta = view['perguntaAtual'];
    final votaram = pergunta is Map ? '${pergunta['votaram']}' : '';
    // Total de histórico = contador de turnos: quando só resta um
    // bot na rotação, a vez volta para ele e a chave precisa mudar
    // para ele ser reagendado.
    var historicoTotal = 0;
    for (final jogador in view['jogadores'] as List) {
      if (jogador is Map) {
        historicoTotal += (jogador['historico'] as List).length;
      }
    }
    return '${_game.fase.name}-${_game.rodada}-${_game.vezDe}-'
        '${_game.confirmados.join(',')}-$votaram-$historicoTotal';
  }

  Duration _delay(PartyBot bot, double baseMin, double baseMax) {
    final base = baseMin + _random.nextDouble() * (baseMax - baseMin);
    // Velocidade 0 = devagar (quase o dobro), 1 = relâmpago.
    final fator = 1.6 - bot.velocidade;
    return Duration(milliseconds: (base * fator * 1000).round());
  }

  void _agendarBots() {
    final chave = _chaveAtual;
    if (chave == _chaveAgendada) return;
    _chaveAgendada = chave;
    switch (_game.fase) {
      case QuemSouEuFase.vez:
        final vezDe = _game.vezDe;
        if (vezDe != null && _bots.containsKey(vezDe)) {
          _fila.add((
            em: _agora.add(_delay(_bots[vezDe]!, 1.4, 3.2)),
            botId: vezDe,
            tipo: 'vez',
          ));
        }
      case QuemSouEuFase.resposta:
        // Pergunta livre do humano: cada bot vota no seu ritmo.
        final view = _game.viewFor(humanId, _agora);
        final pergunta = view['perguntaAtual'];
        final votaram = pergunta is Map && pergunta['votaram'] is List
            ? (pergunta['votaram'] as List).cast<Object?>()
            : const [];
        for (final botId in _bots.keys) {
          if (votaram.contains(botId)) continue;
          _fila.add((
            em: _agora.add(_delay(_bots[botId]!, 0.8, 2.6)),
            botId: botId,
            tipo: 'votar',
          ));
        }
      case QuemSouEuFase.revelacao:
        for (final botId in _bots.keys) {
          if (_game.confirmou(botId)) continue;
          _fila.add((
            em: _agora.add(_delay(_bots[botId]!, 1.2, 3.4)),
            botId: botId,
            tipo: 'confirmar',
          ));
        }
      case QuemSouEuFase.aguardando:
      case QuemSouEuFase.fim:
        break;
    }
  }

  void _processarBots() {
    var mudou = true;
    while (mudou) {
      mudou = false;
      _fila.sort((a, b) => a.em.compareTo(b.em));
      while (_fila.isNotEmpty && !_fila.first.em.isAfter(_agora)) {
        final acao = _fila.removeAt(0);
        _executarBot(acao);
        mudou = true;
      }
      if (mudou) _agendarBots();
    }
  }

  void _executarBot(_AcaoBot acao) {
    switch (acao.tipo) {
      case 'vez':
        if (_game.fase != QuemSouEuFase.vez || _game.vezDe != acao.botId) {
          return;
        }
        _botNaVez(acao.botId);
      case 'votar':
        if (_game.fase != QuemSouEuFase.resposta) return;
        _game.handleAction(acao.botId, {
          'kind': 'votar_resposta',
          'voto': _votoDoBot(),
        }, _agora);
      case 'confirmar':
        if (_game.fase != QuemSouEuFase.revelacao) return;
        _game.handleAction(acao.botId, {'kind': 'confirmar'}, _agora);
    }
  }

  // -----------------------------------------------------------------
  // Cérebro do bot na vez: eliminação de candidatos
  // -----------------------------------------------------------------

  /// Candidatos compatíveis com o histórico do bot nesta rodada.
  List<_Candidato> _candidatosDe(String botId) {
    final view = _game.viewFor(botId, _agora);
    final jogadores = view['jogadores'] as List;
    Map<String, Object?>? eu;
    for (final jogador in jogadores) {
      if (jogador is Map && jogador['id'] == botId) {
        eu = jogador.cast<String, Object?>();
      }
    }
    final historico = (eu?['historico'] as List?) ?? const [];
    var candidatos = [..._candidatosBase];
    for (final entrada in historico) {
      if (entrada is! Map) continue;
      switch (entrada['tipo']) {
        case 'pronta':
          final atributo = entrada['perguntaId'] as String;
          final resposta = entrada['resposta'] as String;
          candidatos = [
            for (final candidato in candidatos)
              if (_respostaDoCandidato(candidato, atributo) == resposta)
                candidato,
          ];
        case 'palpite':
          if (entrada['acertou'] != true) {
            final palpite = entrada['palpite'] as String;
            candidatos = [
              for (final candidato in candidatos)
                if (!partyPalpiteAcerta(palpite, candidato.nome)) candidato,
            ];
          }
      }
    }
    return candidatos;
  }

  String _respostaDoCandidato(_Candidato candidato, String atributo) {
    final atributos = candidato.atributos;
    if (atributos == null) return 'nao_sei';
    return atributos.contains(atributo) ? 'sim' : 'nao';
  }

  void _botNaVez(String botId) {
    final bot = _bots[botId]!;
    final view = _game.viewFor(botId, _agora);
    final podePerguntar = view['podePerguntar'] == true;
    final candidatos = _candidatosDe(botId);

    // Quantos candidatos bastam para arriscar o palpite: craque
    // espera quase certeza, caótico chuta cedo.
    final limitePalpite = bot.habilidade >= 0.85
        ? 2
        : bot.habilidade >= 0.65
        ? 3
        : bot.habilidade >= 0.5
        ? 4
        : 5;

    final devePalpitar =
        !podePerguntar ||
        candidatos.length <= limitePalpite ||
        candidatos.isEmpty;
    if (devePalpitar) {
      final palpite = candidatos.isEmpty
          ? _candidatosBase[_random.nextInt(_candidatosBase.length)].nome
          : candidatos[_random.nextInt(candidatos.length)].nome;
      _game.handleAction(botId, {'kind': 'palpite', 'texto': palpite}, _agora);
      return;
    }

    // Pergunta que melhor divide os candidatos (maior ganho de
    // informação: minimiza a soma dos quadrados dos grupos
    // sim/não/não sei). Bot fraco às vezes pergunta no escuro.
    final jaPerguntadas = <String>{
      for (final p in (view['perguntasProntas'] as List))
        if (p is Map && p['jaPerguntei'] == true) p['id'] as String,
    };
    final disponiveis = [
      for (final pergunta in quemSouEuPerguntas)
        if (!jaPerguntadas.contains(pergunta.id)) pergunta,
    ];
    if (disponiveis.isEmpty) {
      final palpite = candidatos[_random.nextInt(candidatos.length)].nome;
      _game.handleAction(botId, {'kind': 'palpite', 'texto': palpite}, _agora);
      return;
    }
    String perguntaId;
    if (_random.nextDouble() < (1 - bot.habilidade) * 0.35) {
      perguntaId = disponiveis[_random.nextInt(disponiveis.length)].id;
    } else {
      var melhorPontuacao = -1;
      final melhores = <String>[];
      for (final pergunta in disponiveis) {
        final grupos = <String, int>{};
        for (final candidato in candidatos) {
          final resposta = _respostaDoCandidato(candidato, pergunta.id);
          grupos[resposta] = (grupos[resposta] ?? 0) + 1;
        }
        var somaQuadrados = 0;
        for (final tamanho in grupos.values) {
          somaQuadrados += tamanho * tamanho;
        }
        final pontuacao = candidatos.length * candidatos.length - somaQuadrados;
        if (pontuacao > melhorPontuacao) {
          melhorPontuacao = pontuacao;
          melhores
            ..clear()
            ..add(pergunta.id);
        } else if (pontuacao == melhorPontuacao) {
          melhores.add(pergunta.id);
        }
      }
      perguntaId = melhores[_random.nextInt(melhores.length)];
    }
    _game.handleAction(botId, {
      'kind': 'pergunta_pronta',
      'perguntaId': perguntaId,
    }, _agora);
  }

  // -----------------------------------------------------------------
  // Voto do bot na pergunta livre do humano
  // -----------------------------------------------------------------

  /// O bot vê a testa do humano: se a pergunta menciona um atributo
  /// conhecido, vota pela verdade; senão, "não sei".
  String _votoDoBot() {
    final view = _game.viewFor(humanId, _agora);
    final pergunta = view['perguntaAtual'];
    if (pergunta is! Map) return 'nao_sei';
    final texto = partyNormalizar(pergunta['texto'] as String? ?? '');
    final identidade = _game.identidadeSecretaDe(humanId);
    if (identidade == null) return 'nao_sei';

    // Perguntou direto o nome? ("sou o batman?") — responde certo.
    if (texto.contains(partyNormalizar(identidade.nome))) return 'sim';

    // Atributo mencionado: vale a palavra-chave mais longa que
    // aparece na pergunta (evita "comida" vencer "ser comido").
    QuemSouEuPergunta? melhor;
    var melhorTamanho = 0;
    for (final pronta in quemSouEuPerguntas) {
      for (final palavra in pronta.palavrasChave) {
        if (palavra.length > melhorTamanho && _contemPalavra(texto, palavra)) {
          melhor = pronta;
          melhorTamanho = palavra.length;
        }
      }
    }
    if (melhor == null) return 'nao_sei';
    final atributos = identidade.atributos;
    if (atributos == null) return 'nao_sei';
    return atributos.contains(melhor.id) ? 'sim' : 'nao';
  }

  bool _contemPalavra(String texto, String palavra) {
    if (palavra.contains(' ')) return texto.contains(palavra);
    return texto.split(' ').contains(palavra);
  }
}
