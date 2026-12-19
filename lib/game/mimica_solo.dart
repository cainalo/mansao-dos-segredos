/// Sessão do **modo solo** da Mímica: um humano contra a turma
/// simulada, sem rede. Roda o mesmo motor da sala ([MimicaGame])
/// com o humano de anfitrião e bots com personalidade
/// ([partyBots]: velocidade e habilidade próprias).
///
/// Como o solo funciona sem ninguém atuando de verdade:
/// - **Bot atuando**: as pistas visuais da palavra aparecem em
///   sequência na tela do humano (ícone grande + gesto), conforme
///   o tempo passa; o humano digita palpites e os outros bots
///   também palpitam no feed — podem acertar antes, conforme
///   habilidade, dificuldade e tempo decorrido. O humano pode
///   desistir da vez (revela a palavra).
/// - **Humano atuando**: ele vê a palavra e atua de verdade; os
///   bots palpitam no feed com atrasos e erros plausíveis (outras
///   palavras da mesma categoria) e acertam conforme habilidade e
///   tempo decorrido — quem decide é o motor, pelos palpites.
///
/// Tempo só atuando: preparo do bot espera o ritmo dele começar,
/// revelação espera todo mundo confirmar (bots confirmam
/// escalonados, humano pelo botão). Bots nunca travam a partida.
///
/// A sessão tem relógio próprio: [tick] avança 250 ms (a tela chama
/// num `Timer.periodic`) e [avancarTempo] avança um trecho de uma
/// vez (testes).
library;

import 'dart:math';

import '../data/mimica_content.dart';
import 'mimica_engine.dart';
import 'party_common.dart';

typedef _AcaoBot = ({DateTime at, String botId, String tipo});

class MimicaSoloSession {
  MimicaSoloSession({
    MimicaConfig config = const MimicaConfig(),
    String nomeHumano = 'Você',
    int personagemHumano = 0,
    int corHumano = 0,
    String estiloHumano = '',
    int quantidadeBots = 5,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed) {
    final bots = quantidadeBots.clamp(2, 11);
    jogadores = partyJogadoresSolo(
      nomeHumano: nomeHumano,
      personagemHumano: personagemHumano,
      corHumano: corHumano,
      estiloHumano: estiloHumano,
      quantidadeBots: bots,
      random: _random,
    );
    _personalidades = {
      for (final jogador in jogadores)
        if (jogador.ehBot)
          jogador.id: partyBotPorNome(jogador.nome) ?? partyBots.first,
    };
    _game = MimicaGame(
      config: this.config,
      jogadores: jogadores,
      hostId: humanId,
      seed: _random.nextInt(1 << 31),
    );
    _game.start(_agora);
    _agendar();
  }

  static const String humanId = 'humano';

  final MimicaConfig config;
  final Random _random;
  late final List<PartyJogador> jogadores;
  late final Map<String, PartyBot> _personalidades;
  late final MimicaGame _game;

  DateTime _agora = DateTime(2026, 12, 17, 20);
  final List<_AcaoBot> _fila = [];
  String _chaveAgendada = '';
  String? ultimoErro;

  /// Motor da partida (testes/diagnóstico).
  MimicaGame get game => _game;
  bool get isFinished => _game.isFinished;
  DateTime get agora => _agora;

  String get _chave =>
      '${_game.fase}-${_game.volta}-${_game.atorId}-'
      '${_game.palavraAtual?.palavra}-${_game.passesRestantes}';

  /// Visão do humano, enriquecida com as pistas visuais quando um
  /// bot está atuando (a palavra continua secreta até a revelação).
  Map<String, Object?> get view {
    final view = Map<String, Object?>.of(_game.viewFor(humanId, _agora));
    view['solo'] = true;
    final palavra = _game.palavraAtual;
    final botAtuando =
        _game.atorId != null &&
        _game.atorId != humanId &&
        (_game.fase == 'atuando' || _game.fase == 'preparo');
    if (botAtuando && palavra != null) {
      view['iconePalavra'] = palavra.icone;
      view['totalPistas'] = palavra.pistas.length;
      view['pistasVisuais'] = _pistasReveladas(palavra);
    } else {
      view['pistasVisuais'] = const <String>[];
      view['totalPistas'] = 0;
    }
    return view;
  }

  /// Pistas já "feitas" pelo bot: a primeira logo no começo, as
  /// outras espalhadas pelo tempo da vez.
  List<String> _pistasReveladas(MimicaPalavra palavra) {
    if (_game.fase != 'atuando') return const [];
    final total = config.segundosPorVez;
    final decorridos = total - _game.secondsLeft(_agora);
    final fracao = total <= 0 ? 1.0 : decorridos / total;
    var quantas = 1 + (fracao * palavra.pistas.length).floor();
    if (quantas > palavra.pistas.length) quantas = palavra.pistas.length;
    return palavra.pistas.take(quantas).toList();
  }

  /// Ação do humano. `desistir_palpite` (só no solo, bot atuando)
  /// encerra a vez e revela a palavra.
  bool action(String tipo, [Map<String, Object?> dados = const {}]) {
    String? erro;
    if (tipo == 'desistir_palpite') {
      erro = _game.handleAction(humanId, {'kind': 'avancar'}, _agora);
    } else {
      erro = _game.handleAction(humanId, {'kind': tipo, ...dados}, _agora);
    }
    ultimoErro = erro;
    if (erro == null && _chave != _chaveAgendada) _agendar();
    return erro == null;
  }

  /// Avança 250 ms (ritmo da tela).
  void tick() => avancarTempo(const Duration(milliseconds: 250));

  /// Avança o relógio em passos curtos, executando as ações dos
  /// bots nos horários deles. Nunca trava: cada passo é limitado.
  void avancarTempo(Duration duracao) {
    var restante = duracao;
    const passo = Duration(milliseconds: 250);
    var guard = 0;
    while (restante > Duration.zero && guard++ < 20000) {
      final atual = restante < passo ? restante : passo;
      restante -= atual;
      _agora = _agora.add(atual);
      _game.tick(_agora);
      if (_chave != _chaveAgendada) _agendar();
      var inner = 0;
      while (inner++ < 100) {
        final indice = _fila.indexWhere((e) => !e.at.isAfter(_agora));
        if (indice < 0) break;
        final acao = _fila.removeAt(indice);
        _botAge(acao);
        if (_chave != _chaveAgendada) _agendar();
      }
    }
  }

  double _atraso(PartyBot bot, double base, double variacao) =>
      (base + _random.nextDouble() * variacao) * (1.35 - bot.velocidade);

  void _agendar() {
    _chaveAgendada = _chave;
    _fila.clear();
    switch (_game.fase) {
      case 'preparo':
        final atorId = _game.atorId;
        if (atorId != null && atorId != humanId) {
          final bot = _personalidades[atorId]!;
          _fila.add((
            at: _agora.add(
              Duration(milliseconds: (_atraso(bot, 1.6, 2.4) * 1000).round()),
            ),
            botId: atorId,
            tipo: 'comecar',
          ));
        }
      case 'atuando':
        // Quem não atua palpita em rodadas: primeiro palpite cedo,
        // depois um a cada poucos segundos, no ritmo de cada um.
        for (final jogador in jogadores) {
          if (!jogador.ehBot || jogador.id == _game.atorId) continue;
          final bot = _personalidades[jogador.id]!;
          var delay = _atraso(bot, 3.5, 5);
          while (delay < config.segundosPorVez - 1) {
            _fila.add((
              at: _agora.add(Duration(milliseconds: (delay * 1000).round())),
              botId: jogador.id,
              tipo: 'palpite',
            ));
            delay += _atraso(bot, 5, 7);
          }
        }
      case 'revelacao':
        for (final jogador in jogadores) {
          if (!jogador.ehBot) continue;
          final bot = _personalidades[jogador.id]!;
          _fila.add((
            at: _agora.add(
              Duration(milliseconds: (_atraso(bot, 1.8, 3.6) * 1000).round()),
            ),
            botId: jogador.id,
            tipo: 'confirmar',
          ));
        }
      default:
        break;
    }
    _fila.sort((a, b) => a.at.compareTo(b.at));
  }

  void _botAge(_AcaoBot acao) {
    switch (acao.tipo) {
      case 'comecar':
        _game.handleAction(acao.botId, {'kind': 'comecar'}, _agora);
      case 'confirmar':
        _game.handleAction(acao.botId, {'kind': 'confirmar'}, _agora);
      case 'palpite':
        _botPalpita(acao.botId);
    }
  }

  /// Palpite de bot: erro plausível (outra palavra da categoria)
  /// ou acerto, com chance que cresce com o tempo decorrido, a
  /// habilidade do bot e cai com a dificuldade da palavra. Nos
  /// primeiros segundos ninguém acerta de cara.
  void _botPalpita(String botId) {
    if (_game.fase != 'atuando') return;
    final palavra = _game.palavraAtual;
    if (palavra == null) return;
    final bot = _personalidades[botId]!;
    final total = config.segundosPorVez;
    final decorridos = total - _game.secondsLeft(_agora);
    final fracao = total <= 0 ? 1.0 : decorridos / total;
    final fatorDificuldade = switch (palavra.dificuldade) {
      1 => 1.0,
      2 => 0.7,
      _ => 0.45,
    };
    var chanceAcerto =
        bot.habilidade * fatorDificuldade * (0.04 + 0.75 * fracao * fracao);
    if (decorridos < 5) chanceAcerto = 0;
    final String texto;
    if (_random.nextDouble() < chanceAcerto) {
      texto = palavra.palavra;
    } else {
      texto = _palpiteErrado(palavra);
    }
    _game.handleAction(botId, {'kind': 'palpite', 'texto': texto}, _agora);
  }

  String _palpiteErrado(MimicaPalavra palavra) {
    final mesmaCategoria = [
      for (final outra in mimicaPalavrasDaCategoria(palavra.categoria))
        if (outra.palavra != palavra.palavra) outra.palavra,
    ];
    // Palavra da turma pode não estar no banco: cai para qualquer
    // palavra da categoria, que continua plausível no feed.
    final pool = mesmaCategoria.isEmpty
        ? [for (final outra in mimicaPalavras) outra.palavra]
        : mesmaCategoria;
    // Evita repetir palpite que já está no feed nesta vez.
    final jaForam = {for (final p in _game.palpites) partyNormalizar(p.texto)};
    final livres = [
      for (final candidata in pool)
        if (!jaForam.contains(partyNormalizar(candidata))) candidata,
    ];
    final escolha = livres.isEmpty ? pool : livres;
    return escolha[_random.nextInt(escolha.length)];
  }
}
