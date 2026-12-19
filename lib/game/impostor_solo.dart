/// Sessão do **modo solo** do Impostor: um humano contra bots com
/// personalidade, sem rede nem Wi-Fi, rodando o mesmo motor da sala.
///
/// Bots que sabem a palavra dão pista das associações dela
/// (habilidade alta arrisca pista específica do fim da lista, baixa
/// vai na óbvia), sem repetir. O impostor bot disfarça com pista
/// vaga da categoria (ou ecoa o clima das pistas anteriores). Na
/// discussão, bots acusam e se defendem com falas curtas por estilo.
/// Na votação, quem sabe julga pela pista: fora das associações da
/// palavra (ou pista vazia/vaga) levanta suspeita — inclusive a
/// pista do humano. O impostor bot vota em quem deu a pista mais
/// óbvia, para desviar. Pego, ele chuta a palavra da categoria cujas
/// associações mais combinam com as pistas da mesa.
///
/// O humano pode ser o impostor: aí os bots dão as pistas e ele
/// precisa deduzir, disfarçar e, se for pego, chutar digitando.
///
/// Tempo só na hora de responder (pista/chute); discussão, revelação
/// e placar avançam pela confirmação de todos — bots confirmam com
/// atrasos variados e nunca travam. Enquanto a explicação estiver
/// aberta na tela do humano, relógio e bots esperam.
library;

import 'dart:math';

import '../data/impostor_content.dart';
import 'impostor_engine.dart';
import 'party_common.dart';

/// Falas de acusação/defesa por estilo de bot (discussão).
const Map<String, List<String>> _falasAcusacao = {
  'engraçada': [
    'A pista de {nome} foi tão vaga que até eu fiquei confusa!',
    'Gente, {nome} tá suando. É ele(a)!',
  ],
  'competitivo': [
    'Analisei: a pista de {nome} não encaixa. Voto nele(a).',
    '{nome} desviou demais. Tá na cara.',
  ],
  'caótica': [
    'Eu sinto no coração: é {nome}!!',
    'Não sei explicar, mas {nome} tem cara de impostor.',
  ],
  'observador': [
    'Reparem: {nome} hesitou e a pista não combina com o resto.',
    'A pista de {nome} foi genérica demais para quem sabe.',
  ],
  'criativa': [
    'A pista de {nome} parecia de outro filme…',
    '{nome} improvisou bonito, mas improvisou.',
  ],
  'apressado': [
    'Rápido: é {nome}, vota logo!',
    'Sem enrolar, {nome} entregou tudo na pista.',
  ],
  'detetive': [
    'Elementar: a pista de {nome} não pertence a esta palavra.',
    'Juntei as peças: {nome} é o impostor.',
  ],
  'zoeiro': [
    '{nome} deu a pista mais aleatória que já vi kkkk',
    'Confia: {nome} tá fingindo que sabe.',
  ],
  'poeta': [
    'A pista de {nome} soou vazia, como verso sem rima…',
    'Há algo fora do tom em {nome}.',
  ],
  'confiante': [
    'Tenho certeza: é {nome}. Podem votar.',
    '{nome}. Sem dúvida nenhuma.',
  ],
  'misteriosa': [
    'Os sinais apontam para {nome}…',
    'Eu vi o que {nome} tentou esconder.',
  ],
  'lógico': [
    'Probabilidade maior: {nome}. A pista dele(a) é a menos compatível.',
    'Por eliminação, sobra {nome}.',
  ],
};

const Map<String, List<String>> _falasDefesa = {
  'engraçada': [
    'Eu?? Gente, eu só sou ruim de pista mesmo!',
    'Calma, minha pista foi arte conceitual.',
  ],
  'competitivo': [
    'Podem votar em mim, mas vão perder ponto.',
    'Minha pista foi estratégica, vocês que não pegaram.',
  ],
  'caótica': [
    'NÃO SOU EU, eu juro pelo meu gato!',
    'Eu nem sei fingir, gente!',
  ],
  'observador': [
    'Pensem bem: minha pista combina sim, é só ligar os pontos.',
    'Quem acusa sem prova geralmente esconde algo…',
  ],
  'criativa': [
    'Minha pista era uma metáfora, tá?',
    'Vocês não entenderam minha genialidade.',
  ],
  'apressado': [
    'Não sou eu, vota logo em outro!',
    'Rápido, rápido, o impostor tá escapando!',
  ],
  'detetive': [
    'Se eu fosse o impostor, minha pista seria perfeita.',
    'Revisem as pistas com calma antes de votar.',
  ],
  'zoeiro': [
    'Eu impostor? Eu mal sei a palavra sabendo kkkk',
    'Acusar o zoeiro é o caminho fácil, hein.',
  ],
  'poeta': [
    'Minha pista tinha alma, não culpa.',
    'Não confundam sensibilidade com disfarce.',
  ],
  'confiante': [
    'Votem em mim e vejam o erro de vocês.',
    'Eu sei a palavra. Ponto.',
  ],
  'misteriosa': [
    'O mistério não sou eu… ou sou?',
    'Vocês olham para o lugar errado.',
  ],
  'lógico': [
    'Estatisticamente, acusar-me é um erro.',
    'Minha pista é compatível; confiram.',
  ],
};

typedef _AcaoBot = ({DateTime em, String botId, String tipo});

/// Partida solo de Impostor em andamento.
class ImpostorSoloSession {
  ImpostorSoloSession({
    ImpostorConfig config = const ImpostorConfig(),
    String nomeHumano = 'Você',
    int personagemHumano = 0,
    int corHumano = 0,
    String estiloHumano = '',
    int quantidadeBots = 5,
    int? seed,
    bool humanoSempreImpostor = false,
  }) : _random = Random(seed) {
    final jogadores = partyJogadoresSolo(
      nomeHumano: nomeHumano,
      personagemHumano: personagemHumano,
      corHumano: corHumano,
      estiloHumano: estiloHumano,
      quantidadeBots: quantidadeBots.clamp(3, 11),
      random: _random,
    );
    _bots = {
      for (final j in jogadores)
        if (j.ehBot) j.id: partyBotPorNome(j.nome)!,
    };
    _game = ImpostorGame(
      config: config,
      jogadores: jogadores,
      hostId: 'humano',
      seed: _random.nextInt(1 << 31),
      impostoresForcados: humanoSempreImpostor ? {'humano'} : null,
    );
    _game.start(_agora());
    _agendar();
  }

  final Random _random;
  late final ImpostorGame _game;
  late final Map<String, PartyBot> _bots;

  /// Deslocamento do relógio virtual (testes avançam o tempo).
  Duration _deslocamento = Duration.zero;
  DateTime _agora() => DateTime.now().add(_deslocamento);

  final List<_AcaoBot> _fila = [];
  String _chaveAgendada = '';

  ImpostorGame get game => _game;
  bool get isFinished => _game.isFinished;

  /// Visão do humano (a mesma da sala, com marca do solo).
  Map<String, Object?> get view => {
    ..._game.viewFor('humano', _agora()),
    'solo': true,
  };

  String get _chave =>
      '${_game.fase}-${_game.rodada}-${_game.vezDe ?? ''}-'
      '${_game.pistasDadas.length}';

  double _atraso(PartyBot bot, double base, double variacao) =>
      (base + _random.nextDouble() * variacao) * (1.25 - bot.velocidade * 0.7);

  void _agendar() {
    _chaveAgendada = _chave;
    _fila.clear();
    final agora = _agora();
    void agenda(String botId, String tipo, double segundos) {
      _fila.add((
        em: agora.add(Duration(milliseconds: (segundos * 1000).round())),
        botId: botId,
        tipo: tipo,
      ));
    }

    switch (_game.fase) {
      case ImpostorFase.pistas:
        final vez = _game.vezDe;
        final bot = vez == null ? null : _bots[vez];
        if (bot != null) agenda(vez!, 'pista', _atraso(bot, 2.2, 4.5));
      case ImpostorFase.discussao:
        for (final entrada in _bots.entries) {
          final bot = entrada.value;
          var t = _atraso(bot, 1.5, 4);
          if (_random.nextDouble() < 0.75) {
            agenda(entrada.key, 'fala', t);
            t += _atraso(bot, 2.5, 4);
          }
          agenda(entrada.key, 'confirmar', t);
        }
      case ImpostorFase.votacao:
        for (final entrada in _bots.entries) {
          agenda(entrada.key, 'votar', _atraso(entrada.value, 2.5, 5));
        }
      case ImpostorFase.revelacao:
      case ImpostorFase.placar:
        for (final entrada in _bots.entries) {
          agenda(entrada.key, 'confirmar', _atraso(entrada.value, 2, 4.5));
        }
      case ImpostorFase.chute:
        for (final id in _game.impostorIds) {
          final bot = _bots[id];
          if (bot != null) agenda(id, 'chute', _atraso(bot, 3.5, 5));
        }
    }
    _fila.sort((a, b) => a.em.compareTo(b.em));
  }

  /// Relógio real: a tela chama a cada 250ms. Devolve se mudou.
  bool tick() => _passo(_agora());

  /// Avança o relógio virtual (testes): bots agem nos prazos deles.
  void avancarTempo(Duration duracao) {
    var restante = duracao;
    while (restante > Duration.zero) {
      final passo = restante > const Duration(milliseconds: 200)
          ? const Duration(milliseconds: 200)
          : restante;
      _deslocamento += passo;
      restante -= passo;
      _passo(_agora());
    }
  }

  bool _passo(DateTime agora) {
    if (_game.relogioPausado) return false;
    var mudou = _game.tick(agora);
    if (_chave != _chaveAgendada) {
      _agendar();
      mudou = true;
    }
    var guarda = 0;
    while (guarda++ < 200) {
      final indice = _fila.indexWhere((a) => !a.em.isAfter(agora));
      if (indice < 0) break;
      final acao = _fila.removeAt(indice);
      if (_botAge(acao, agora)) mudou = true;
      if (_chave != _chaveAgendada) _agendar();
    }
    return mudou;
  }

  /// Ação do humano; devolve erro legível ou `null`.
  String? action(String tipo, [Map<String, Object?> dados = const {}]) {
    final erro = _game.handleAction('humano', {
      'kind': tipo,
      'tipo': tipo,
      ...dados,
    }, _agora());
    if (erro == null && _chave != _chaveAgendada) _agendar();
    return erro;
  }

  // ---------------------------------------------------------------------
  // Cérebro dos bots
  // ---------------------------------------------------------------------

  bool _botAge(_AcaoBot acao, DateTime agora) {
    final bot = _bots[acao.botId];
    if (bot == null) return false;
    final Map<String, Object?> dados = switch (acao.tipo) {
      'pista' => {'texto': _pistaDoBot(acao.botId, bot)},
      'votar' => {'alvoId': _votoDoBot(acao.botId, bot)},
      'chute' => {'texto': _chuteDoBot(bot)},
      'fala' => {'texto': _falaDoBot(acao.botId, bot)},
      _ => const {},
    };
    if (acao.tipo == 'fala' && (dados['texto'] as String).isEmpty) {
      return false;
    }
    return _game.handleAction(acao.botId, {
          'kind': acao.tipo,
          'tipo': acao.tipo,
          ...dados,
        }, agora) ==
        null;
  }

  Set<String> get _pistasUsadas => {
    for (final p in _game.pistasDadas)
      if (p.texto != '—') partyNormalizar(p.texto),
  };

  String _pistaDoBot(String botId, PartyBot bot) {
    final usadas = _pistasUsadas;
    final palavra = _game.palavraAtual;
    final categoria = impostorCategoriaPorId(_game.categoriaAtualId ?? '');
    final souImpostor = _game.impostorIds.contains(botId);

    if (!souImpostor && palavra != null && palavra.pistas.isNotEmpty) {
      // Quem sabe: pista das associações. Habilidade alta arrisca o
      // fim da lista (específica); baixa vai na óbvia do começo.
      final livres = [
        for (var i = 0; i < palavra.pistas.length; i++)
          if (!usadas.contains(partyNormalizar(palavra.pistas[i])))
            (i, palavra.pistas[i]),
      ];
      if (livres.isNotEmpty) {
        final alvo = bot.habilidade * (palavra.pistas.length - 1);
        livres.sort(
          (a, b) => (a.$1 - alvo).abs().compareTo((b.$1 - alvo).abs()),
        );
        // Um pouco de sorteio entre as 2 mais próximas do alvo.
        final candidatas = livres.take(2).toList();
        return candidatas[_random.nextInt(candidatas.length)].$2;
      }
    }
    // Impostor (ou palavra da turma sem associações): pista vaga da
    // categoria; sem dica de categoria, às vezes chuta vaga de outra
    // categoria e fica suspeito. Eco: reaproveita o clima de uma
    // pista anterior quando ela combina com a categoria.
    var vagas = categoria?.pistasVagas ?? const <String>[];
    if (souImpostor &&
        !_game.config.dicaCategoria &&
        _random.nextDouble() < 0.45) {
      final outra =
          impostorCategorias[_random.nextInt(impostorCategorias.length)];
      vagas = outra.pistasVagas;
    }
    final livres = [
      for (final vaga in vagas)
        if (!usadas.contains(partyNormalizar(vaga)) &&
            !partyPalpiteAcerta(vaga, palavra?.palavra ?? ''))
          vaga,
    ];
    if (livres.isNotEmpty) return livres[_random.nextInt(livres.length)];
    // Último recurso: palavra genérica que ainda não foi usada.
    for (final generica in const [
      'coisa',
      'legal',
      'comum',
      'conhecido',
      'normal',
      'famoso',
    ]) {
      if (!usadas.contains(generica)) return generica;
    }
    return 'talvez';
  }

  /// Suspeita de cada jogador aos olhos de quem sabe a palavra:
  /// pista fora das associações (ou vazia/vaga) pesa contra.
  Map<String, double> _suspeitas(String observadorId) {
    final palavra = _game.palavraAtual;
    final associacoes = {
      for (final pista in palavra?.pistas ?? const <String>[])
        partyNormalizar(pista),
    };
    final vagas = {
      for (final vaga
          in impostorCategoriaPorId(_game.categoriaAtualId ?? '')
                  ?.pistasVagas ??
              const <String>[])
        partyNormalizar(vaga),
    };
    final suspeita = <String, double>{};
    for (final pista in _game.pistasDadas) {
      if (pista.autorId == observadorId) continue;
      var peso = 0.0;
      if (pista.texto == '—') {
        peso = 2.5;
      } else if (associacoes.isNotEmpty &&
          !associacoes.contains(partyNormalizar(pista.texto))) {
        peso = vagas.contains(partyNormalizar(pista.texto)) ? 3.0 : 2.0;
      }
      suspeita[pista.autorId] = (suspeita[pista.autorId] ?? 0) + peso;
    }
    return suspeita;
  }

  String _votoDoBot(String botId, PartyBot bot) {
    final outros = [
      for (final j in _game.jogadores)
        if (j.id != botId) j.id,
    ];
    if (_game.impostorIds.contains(botId)) {
      // Impostor desvia: vota em quem deu a pista mais óbvia
      // (começo da lista de associações) ou sorteia.
      final palavra = _game.palavraAtual;
      String? alvo;
      var menorIndice = 999;
      for (final pista in _game.pistasDadas) {
        if (pista.autorId == botId ||
            _game.impostorIds.contains(pista.autorId)) {
          continue;
        }
        final indice = palavra?.pistas.indexWhere(
          (p) => partyNormalizar(p) == partyNormalizar(pista.texto),
        );
        if (indice != null && indice >= 0 && indice < menorIndice) {
          menorIndice = indice;
          alvo = pista.autorId;
        }
      }
      if (alvo != null && _random.nextDouble() < 0.8) return alvo;
      final inocentes = outros
          .where((id) => !_game.impostorIds.contains(id))
          .toList();
      return inocentes[_random.nextInt(inocentes.length)];
    }
    final suspeita = _suspeitas(botId);
    // Ruído inverso à habilidade: bot perdido vota quase no escuro.
    final pontuados = [
      for (final id in outros)
        (
          id,
          (suspeita[id] ?? 0) * (0.4 + bot.habilidade) +
              _random.nextDouble() * (2.2 - bot.habilidade * 1.8),
        ),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return pontuados.first.$1;
  }

  String _chuteDoBot(PartyBot bot) {
    // Palavra da categoria (ou de todas, sem dica) cujas associações
    // mais combinam com as pistas da mesa.
    final pistasMesa = _pistasUsadas;
    final categorias = _game.config.dicaCategoria
        ? [impostorCategoriaPorId(_game.categoriaAtualId ?? '')]
        : impostorCategorias;
    final candidatas = <(String, int)>[];
    for (final categoria in categorias) {
      if (categoria == null) continue;
      for (final palavra in categoria.palavras) {
        final combinam = palavra.pistas
            .where((p) => pistasMesa.contains(partyNormalizar(p)))
            .length;
        candidatas.add((palavra.palavra, combinam));
      }
    }
    if (candidatas.isEmpty) return 'coisa';
    candidatas.sort((a, b) => b.$2.compareTo(a.$2));
    // Habilidade: craque pega a melhor; perdido chuta uma plausível.
    if (_random.nextDouble() < bot.habilidade) {
      return candidatas.first.$1;
    }
    final plausiveis = candidatas.where((c) => c.$2 > 0).toList();
    final pool = plausiveis.isEmpty ? candidatas : plausiveis;
    return pool[_random.nextInt(min(pool.length, 6))].$1;
  }

  String _falaDoBot(String botId, PartyBot bot) {
    final souImpostor = _game.impostorIds.contains(botId);
    // Impostor acusa um inocente; quem sabe acusa o mais suspeito;
    // às vezes qualquer um se defende.
    if (_random.nextDouble() < 0.3) {
      final defesas = _falasDefesa[bot.estilo] ?? const ['Não sou eu!'];
      return defesas[_random.nextInt(defesas.length)];
    }
    String? alvoId;
    if (souImpostor) {
      final inocentes = [
        for (final j in _game.jogadores)
          if (j.id != botId && !_game.impostorIds.contains(j.id)) j.id,
      ];
      alvoId = inocentes[_random.nextInt(inocentes.length)];
    } else {
      final suspeita = _suspeitas(botId);
      final ordenados = suspeita.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      alvoId = ordenados.isEmpty ? null : ordenados.first.key;
    }
    if (alvoId == null) return '';
    final nome = _game.jogadores.firstWhere((j) => j.id == alvoId).nome;
    final acusacoes = _falasAcusacao[bot.estilo] ?? const ['É {nome}!'];
    return acusacoes[_random.nextInt(acusacoes.length)].replaceAll(
      '{nome}',
      nome,
    );
  }
}
