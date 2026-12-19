/// Sessão do **modo solo** do Desenho: um humano contra bots do
/// elenco da Turmora ([partyBots]), sem rede nem Wi-Fi, rodando o
/// mesmo motor da sala ([DesenhoGame]) com o humano de anfitrião.
///
/// Os bots jogam de verdade:
/// - **tema**: escolhem entre as três opções (quem tem habilidade
///   prefere tema que sabe desenhar) e, de vez em quando, escrevem
///   um tema próprio do banco quando a configuração permite;
/// - **desenho**: desenham com traços procedurais — modelos
///   simples e reconhecíveis por palavra-chave (casa, sol, gato,
///   peixe, árvore, carro, flor, estrela, coração, robô, barco,
///   bolo e mais uma dúzia) com tremida conforme a habilidade, e
///   rabisco criativo (formas, estrela, carinha) para o resto;
/// - **palpite**: se o desenho anterior foi de um modelo conhecido
///   desenhado por um bot, palpita o texto desenhado com chance
///   conforme a habilidade; senão, palpite engraçado específico do
///   banco ([desenhoPalpitesEngracados]), sem repetir;
/// - **votação**: vota com viés de personalidade (criativa gosta
///   de desenho caprichado, zoeira/caótica prefere palpite) e
///   confirma; revelação e placar confirmam no ritmo de cada um.
///
/// Tempo só na hora de responder; o resto espera todo mundo
/// confirmar (bots confirmam sozinhos, nunca travam a partida).
/// A tela chama [tick] a cada 250 ms; [avancarTempo] desloca o
/// relógio interno para testes.
library;

import 'dart:math';

import '../data/desenho_content.dart';
import 'desenho_engine.dart';
import 'party_common.dart';

/// Paleta dos bots (ARGB), a mesma da tela de desenho.
const List<int> desenhoPaletaBots = [
  0xFF21183E, // tinta
  0xFFE63B4E, // vermelho
  0xFFFF8A3D, // laranja
  0xFFFFC83D, // amarelo
  0xFF2EA471, // verde
  0xFF2ED3C6, // turquesa
  0xFF3196FF, // azul
  0xFF9B6BFF, // roxo
  0xFFFF7AC6, // rosa
  0xFF8A5A33, // marrom
];

/// O texto tem modelo de desenho conhecido dos bots?
bool desenhoModeloConhecido(String texto) => _modeloPara(texto) != null;

/// Sessão solo de Desenho em andamento.
class DesenhoSoloSession {
  DesenhoSoloSession({
    DesenhoConfig config = const DesenhoConfig(),
    String nomeHumano = 'Você',
    int personagemHumano = 0,
    int corHumano = 0,
    String estiloHumano = '',
    int quantidadeBots = 5,
    int? seed,
  }) : config = config.sanitized(),
       _random = Random(seed) {
    _jogadores = partyJogadoresSolo(
      nomeHumano: nomeHumano,
      personagemHumano: personagemHumano,
      corHumano: corHumano,
      estiloHumano: estiloHumano,
      quantidadeBots: quantidadeBots.clamp(2, 11),
      random: _random,
    );
    _bots = {
      for (final jogador in _jogadores)
        if (jogador.ehBot)
          jogador.id: partyBotPorNome(jogador.nome) ?? partyBots.first,
    };
    _game = DesenhoGame(
      config: this.config,
      jogadores: _jogadores,
      hostId: 'humano',
      seed: _random.nextInt(1 << 31),
    );
    _palpites = PartySorteio(desenhoPalpitesEngracados, _random);
    _game.start(_agora());
  }

  final DesenhoConfig config;
  final Random _random;
  late final List<PartyJogador> _jogadores;
  late final Map<String, PartyBot> _bots;
  late final DesenhoGame _game;
  late final PartySorteio<String> _palpites;

  Duration _deslocamento = Duration.zero;
  String _chaveAgendada = '';
  final Map<String, DateTime> _acaoBotEm = {};

  /// O que um bot desenhou em cada corrente neste passo (texto +
  /// se era modelo conhecido), para o próximo bot palpitar.
  final Map<int, ({String texto, bool modelo})> _desenhadoNaCorrente = {};

  String? _ultimoErro;

  DesenhoGame get game => _game;
  bool get isFinished => _game.isFinished;
  String? get ultimoErro => _ultimoErro;

  DateTime _agora() => DateTime.now().add(_deslocamento);

  /// Visão do humano (mesmo formato da sala, mais `solo`).
  Map<String, Object?> get view {
    final visao = Map<String, Object?>.of(_game.viewFor('humano'));
    visao['solo'] = true;
    return visao;
  }

  /// Ação do humano (`escolher_tema`, `enviar_desenho`,
  /// `enviar_palpite`, `votar`, `confirmar`, `cena_aberta`,
  /// `cena_fechada`, `revanche`…). Devolve `true` se aceita; o
  /// motivo da recusa fica em [ultimoErro].
  bool action(String tipo, [Map<String, Object?> dados = const {}]) {
    _ultimoErro = _game.handleAction('humano', {
      'kind': tipo,
      'tipo': tipo,
      ...dados,
    }, _agora());
    _processar();
    return _ultimoErro == null;
  }

  /// Relógio real: a tela chama a cada 250 ms.
  void tick() => _processar();

  /// Desloca o relógio interno e processa bots/prazos (testes).
  void avancarTempo(Duration duracao) {
    _deslocamento += duracao;
    _processar();
  }

  String get _chave =>
      '${_game.fase}-${_game.passoAtual}-${_game.correnteAtual}-'
      '${_game.passoRevelado}-${_game.partida}';

  void _processar() {
    var guarda = 0;
    while (guarda++ < 500) {
      final agora = _agora();
      var mudou = _game.tick(agora);
      if (_chave != _chaveAgendada) {
        _agendarBots(agora);
        mudou = true;
      }
      if (_game.relogioPausado) return;
      final vencidos = [
        for (final entrada in _acaoBotEm.entries)
          if (!entrada.value.isAfter(agora)) entrada.key,
      ];
      for (final botId in vencidos) {
        _acaoBotEm.remove(botId);
        if (_botAge(botId, agora)) mudou = true;
      }
      if (!mudou && vencidos.isEmpty) return;
    }
  }

  void _agendarBots(DateTime agora) {
    _chaveAgendada = _chave;
    _acaoBotEm.clear();
    if (_game.fase == 'desenho') _desenhadoNaCorrente.clear();
    for (final entrada in _bots.entries) {
      final bot = entrada.value;
      final velocidade = bot.velocidade;
      double atraso() => switch (_game.fase) {
        'tema' => (2 + _random.nextDouble() * 5) * (1.25 - velocidade),
        'desenho' =>
          config.tempoDesenho *
              (0.30 + 0.45 * (1 - velocidade) + _random.nextDouble() * 0.15),
        'palpite' => (3 + _random.nextDouble() * 8) * (1.25 - velocidade),
        'votacao' => (2 + _random.nextDouble() * 5) * (1.25 - velocidade),
        'revelacao' ||
        'placar' => (1.5 + _random.nextDouble() * 4) * (1.25 - velocidade),
        _ => -1,
      };
      final segundos = atraso();
      if (segundos < 0) continue;
      _acaoBotEm[entrada.key] = agora.add(
        Duration(milliseconds: (segundos * 1000).round()),
      );
    }
  }

  bool _botAge(String botId, DateTime agora) {
    final bot = _bots[botId]!;
    final visao = _game.viewFor(botId);
    String? erro;
    switch (_game.fase) {
      case 'tema':
        if (visao['jaEnviei'] == true) return false;
        final opcoes = (visao['opcoesTema'] as List? ?? const [])
            .whereType<String>()
            .toList();
        if (opcoes.isEmpty) return false;
        // De vez em quando, tema próprio do banco (se permitido).
        if (config.temaProprio &&
            (bot.estilo == 'criativa' || bot.estilo == 'caótica') &&
            _random.nextDouble() < 0.18) {
          final pool = desenhoTemasDasCategorias(config.categorias);
          erro = _game.handleAction(botId, {
            'kind': 'escolher_tema',
            'texto': pool[_random.nextInt(pool.length)].texto,
          }, agora);
          return erro == null;
        }
        final conhecidas = opcoes.where(desenhoModeloConhecido).toList();
        final escolha =
            conhecidas.isNotEmpty &&
                _random.nextDouble() < 0.35 + bot.habilidade * 0.6
            ? conhecidas[_random.nextInt(conhecidas.length)]
            : opcoes[_random.nextInt(opcoes.length)];
        erro = _game.handleAction(botId, {
          'kind': 'escolher_tema',
          'texto': escolha,
        }, agora);
      case 'desenho':
        if (visao['jaEnviei'] == true) return false;
        final texto = visao['temaParaDesenhar'] as String? ?? '';
        final corrente = visao['correnteId'] as int? ?? -1;
        final desenho = desenhoProcedural(
          texto,
          habilidade: bot.habilidade,
          random: _random,
        );
        _desenhadoNaCorrente[corrente] = (
          texto: texto,
          modelo: desenhoModeloConhecido(texto),
        );
        erro = _game.handleAction(botId, {
          'kind': 'enviar_desenho',
          'desenho': desenho,
        }, agora);
      case 'palpite':
        if (visao['jaEnviei'] == true) return false;
        final corrente = visao['correnteId'] as int? ?? -1;
        final registro = _desenhadoNaCorrente[corrente];
        final desenho = visao['desenhoParaPalpitar'];
        final vazio =
            desenho is! Map ||
            ((desenho['tracos'] as List?) ?? const []).isEmpty;
        final String palpite;
        if (vazio) {
          palpite = _random.nextDouble() < 0.5
              ? 'uma folha em branco misteriosa'
              : _palpites.proximo();
        } else if (registro != null &&
            registro.modelo &&
            _random.nextDouble() < 0.25 + bot.habilidade * 0.7) {
          palpite = registro.texto;
        } else {
          palpite = _palpites.proximo();
        }
        erro = _game.handleAction(botId, {
          'kind': 'enviar_palpite',
          'texto': palpite,
        }, agora);
      case 'votacao':
        final candidatos = (visao['candidatos'] as List? ?? const [])
            .whereType<Map>()
            .where((c) => c['meu'] != true)
            .toList();
        if (candidatos.isNotEmpty && visao['meuVoto'] == null) {
          double nota(Map candidato) {
            var valor = _random.nextDouble() * 2;
            final ehDesenho = candidato['tipo'] == 'desenho';
            final tracos =
                ((candidato['desenho'] as Map?)?['tracos'] as List?)?.length ??
                0;
            final texto = candidato['texto'] as String? ?? '';
            switch (bot.estilo) {
              case 'criativa' || 'poeta':
                if (ehDesenho) valor += tracos * 0.15;
              case 'zoeiro' || 'caótica' || 'engraçada':
                if (!ehDesenho) valor += texto.length * 0.05;
              case 'competitivo' || 'detetive' || 'lógico':
                if (ehDesenho) valor += 0.8;
              default:
                break;
            }
            return valor;
          }

          candidatos.sort((a, b) => nota(b).compareTo(nota(a)));
          _game.handleAction(botId, {
            'kind': 'votar',
            'passoId': candidatos.first['passoId'],
          }, agora);
        }
        erro = _game.handleAction(botId, {'kind': 'confirmar'}, agora);
      case 'revelacao':
      case 'placar':
        erro = _game.handleAction(botId, {'kind': 'confirmar'}, agora);
      default:
        return false;
    }
    return erro == null;
  }
}

// ---------------------------------------------------------------------------
// Desenho procedural dos bots
// ---------------------------------------------------------------------------

/// Desenha [texto] com traços de verdade: modelo reconhecível por
/// palavra-chave quando existe, rabisco criativo para o resto.
/// [habilidade] 0..1 controla tremida e quantidade de detalhes.
Map<String, Object?> desenhoProcedural(
  String texto, {
  double habilidade = 0.6,
  Random? random,
}) {
  final rng = random ?? Random();
  final t = _Tracador(rng, tremida: (1 - habilidade) * 26 + 4);
  final principal =
      desenhoPaletaBots[1 + rng.nextInt(desenhoPaletaBots.length - 1)];
  final secundaria =
      desenhoPaletaBots[1 + rng.nextInt(desenhoPaletaBots.length - 1)];
  final modelo = _modeloPara(texto);
  if (modelo != null) {
    modelo(t, principal, secundaria, habilidade);
  } else {
    _rabiscoCriativo(t, principal, secundaria, habilidade);
  }
  return {'tracos': t.tracos};
}

typedef _Modelo = void Function(
  _Tracador t,
  int principal,
  int secundaria,
  double habilidade,
);

_Modelo? _modeloPara(String texto) {
  final normalizado = partyNormalizar(texto);
  bool tem(String palavra) => normalizado.contains(palavra);
  // Ordem importa: o mais específico primeiro.
  if (tem('casa na arvore') || tem('casa')) return _modeloCasa;
  if (tem('castelo')) return _modeloCastelo;
  if (tem('gato')) return _modeloGato;
  if (tem('cachorro') || tem('cao')) return _modeloCachorro;
  if (tem('peixe') || tem('tubarao') || tem('baleia')) return _modeloPeixe;
  if (tem('passarinho') ||
      tem('pato') ||
      tem('galinha') ||
      tem('coruja') ||
      tem('pinguim')) {
    return _modeloPassaro;
  }
  if (tem('borboleta') || tem('abelha')) return _modeloBorboleta;
  if (tem('arvore') || tem('floresta')) return _modeloArvore;
  if (tem('flor') || tem('jardim')) return _modeloFlor;
  if (tem('carro') || tem('trator') || tem('onibus')) return _modeloCarro;
  if (tem('bicicleta') || tem('patinete')) return _modeloBicicleta;
  if (tem('barco') || tem('navio') || tem('marinheiro')) return _modeloBarco;
  if (tem('aviao')) return _modeloAviao;
  if (tem('foguete') || tem('astronauta')) return _modeloFoguete;
  if (tem('robo')) return _modeloRobo;
  if (tem('fantasma')) return _modeloFantasma;
  if (tem('dragao') || tem('dinossauro')) return _modeloDragao;
  if (tem('bolo') || tem('brigadeiro')) return _modeloBolo;
  if (tem('pizza')) return _modeloPizza;
  if (tem('sorvete')) return _modeloSorvete;
  if (tem('banana') ||
      tem('maca') ||
      tem('laranja') ||
      tem('manga') ||
      tem('melao') ||
      tem('melancia') ||
      tem('abacaxi') ||
      tem('morango')) {
    return _modeloFruta;
  }
  if (tem('sol')) return _modeloSol;
  if (tem('lua')) return _modeloLua;
  if (tem('estrela')) return _modeloEstrela;
  if (tem('coracao')) return _modeloCoracao;
  if (tem('nuvem') || tem('chuva')) return _modeloNuvem;
  if (tem('montanha') || tem('vulcao')) return _modeloMontanha;
  if (tem('ponte')) return _modeloPonte;
  if (tem('violao') || tem('guitarra')) return _modeloViolao;
  if (tem('livro')) return _modeloLivro;
  if (tem('guarda chuva') || tem('guarda sol')) return _modeloGuardaChuva;
  if (tem('relogio') || tem('despertador')) return _modeloRelogio;
  if (tem('chave')) return _modeloChave;
  if (tem('oculos')) return _modeloOculos;
  if (tem('cobra')) return _modeloCobra;
  if (tem('aranha') || tem('polvo')) return _modeloAranha;
  if (tem('tartaruga') || tem('caracol')) return _modeloTartaruga;
  if (tem('elefante')) return _modeloElefante;
  if (tem('girafa')) return _modeloGirafa;
  if (tem('sapo')) return _modeloSapo;
  if (tem('coelho')) return _modeloCoelho;
  if (tem('urso') || tem('panda')) return _modeloUrso;
  if (tem('cavalo')) return _modeloCavalo;
  if (tem('pao') || tem('pastel') || tem('coxinha') || tem('hamburguer')) {
    return _modeloBolo;
  }
  if (tem('praia') || tem('ilha') || tem('mar')) return _modeloPraia;
  return null;
}

/// Monta traços com tremida de mão.
class _Tracador {
  _Tracador(this.random, {required this.tremida});

  final Random random;
  final double tremida;
  final List<Map<String, Object?>> tracos = [];

  (double, double) _tremer(double x, double y) => (
    x + (random.nextDouble() - 0.5) * 2 * tremida,
    y + (random.nextDouble() - 0.5) * 2 * tremida,
  );

  void _adicionar(List<(double, double)> pontos, int cor, double espessura) {
    if (pontos.isEmpty) return;
    tracos.add({
      'cor': cor,
      'espessura': espessura,
      'pontos': [
        for (final (x, y) in pontos)
          [x.round().clamp(0, 1000), y.round().clamp(0, 1000)],
      ],
    });
  }

  void linha(
    double x1,
    double y1,
    double x2,
    double y2,
    int cor, [
    double espessura = 12,
  ]) {
    final distancia = sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));
    final passos = max(2, (distancia / 45).ceil());
    _adicionar(
      [
        for (var i = 0; i <= passos; i++)
          _tremer(x1 + (x2 - x1) * i / passos, y1 + (y2 - y1) * i / passos),
      ],
      cor,
      espessura,
    );
  }

  void polilinha(
    List<(double, double)> vertices,
    int cor, {
    double espessura = 12,
    bool fechar = false,
  }) {
    final pontos = <(double, double)>[];
    final total = fechar ? vertices.length : vertices.length - 1;
    for (var i = 0; i < total; i++) {
      final (x1, y1) = vertices[i];
      final (x2, y2) = vertices[(i + 1) % vertices.length];
      final distancia = sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));
      final passos = max(2, (distancia / 45).ceil());
      for (var j = 0; j < passos; j++) {
        pontos.add(
          _tremer(x1 + (x2 - x1) * j / passos, y1 + (y2 - y1) * j / passos),
        );
      }
    }
    pontos.add(_tremer(vertices.last.$1, vertices.last.$2));
    _adicionar(pontos, cor, espessura);
  }

  void circulo(
    double cx,
    double cy,
    double r,
    int cor, {
    double ry = -1,
    double espessura = 12,
    double inicio = 0,
    double fim = 2 * pi,
  }) {
    final raioY = ry < 0 ? r : ry;
    final passos = 28;
    _adicionar(
      [
        for (var i = 0; i <= passos; i++)
          _tremer(
            cx + r * cos(inicio + (fim - inicio) * i / passos),
            cy + raioY * sin(inicio + (fim - inicio) * i / passos),
          ),
      ],
      cor,
      espessura,
    );
  }

  void retangulo(
    double x,
    double y,
    double largura,
    double altura,
    int cor, [
    double espessura = 12,
  ]) => polilinha(
    [(x, y), (x + largura, y), (x + largura, y + altura), (x, y + altura)],
    cor,
    espessura: espessura,
    fechar: true,
  );

  void ponto(double x, double y, int cor, [double espessura = 22]) {
    final (px, py) = _tremer(x, y);
    _adicionar([(px, py)], cor, espessura);
  }

  /// Olhos + sorriso (o toque que salva qualquer desenho).
  void carinha(double cx, double cy, double r, int cor) {
    ponto(cx - r * 0.35, cy - r * 0.15, cor, 20);
    ponto(cx + r * 0.35, cy - r * 0.15, cor, 20);
    circulo(
      cx,
      cy + r * 0.1,
      r * 0.45,
      cor,
      ry: r * 0.35,
      inicio: 0.25 * pi,
      fim: 0.75 * pi,
    );
  }
}

const int _tinta = 0xFF21183E;
const int _amarelo = 0xFFFFC83D;
const int _verde = 0xFF2EA471;
const int _azul = 0xFF3196FF;
const int _vermelho = 0xFFE63B4E;
const int _marrom = 0xFF8A5A33;
const int _rosa = 0xFFFF7AC6;

void _modeloCasa(_Tracador t, int p, int s, double h) {
  t.retangulo(300, 480, 400, 340, _tinta);
  t.polilinha([(260, 480), (500, 260), (740, 480)], p, espessura: 16);
  t.retangulo(450, 640, 110, 180, s);
  t.ponto(535, 735, _tinta, 16);
  t.retangulo(345, 540, 90, 90, _azul);
  t.retangulo(575, 540, 90, 90, _azul);
  t.retangulo(610, 300, 55, 110, _marrom);
  t.linha(150, 820, 850, 820, _verde, 14);
  _modeloSolPequeno(t, 180, 200);
}

void _modeloSolPequeno(_Tracador t, double cx, double cy) {
  t.circulo(cx, cy, 70, _amarelo, espessura: 14);
  for (var i = 0; i < 8; i++) {
    final angulo = i * pi / 4;
    t.linha(
      cx + 90 * cos(angulo),
      cy + 90 * sin(angulo),
      cx + 135 * cos(angulo),
      cy + 135 * sin(angulo),
      _amarelo,
      12,
    );
  }
}

void _modeloSol(_Tracador t, int p, int s, double h) {
  t.circulo(500, 500, 210, _amarelo, espessura: 18);
  for (var i = 0; i < 12; i++) {
    final angulo = i * pi / 6;
    t.linha(
      500 + 250 * cos(angulo),
      500 + 250 * sin(angulo),
      500 + 340 * cos(angulo),
      500 + 340 * sin(angulo),
      0xFFFF8A3D,
      16,
    );
  }
  t.carinha(500, 500, 170, _tinta);
}

void _modeloLua(_Tracador t, int p, int s, double h) {
  t.circulo(480, 500, 240, _amarelo, espessura: 16, inicio: -1.25, fim: 1.25);
  t.circulo(600, 500, 205, _amarelo, espessura: 16, inicio: 1.9, fim: 4.4);
  _estrela(t, 780, 260, 55, s);
  _estrela(t, 250, 760, 45, p);
  t.ponto(430, 450, _tinta, 18);
}

void _estrela(_Tracador t, double cx, double cy, double r, int cor) {
  final vertices = <(double, double)>[
    for (var i = 0; i < 10; i++)
      (
        cx + (i.isEven ? r : r * 0.45) * cos(-pi / 2 + i * pi / 5),
        cy + (i.isEven ? r : r * 0.45) * sin(-pi / 2 + i * pi / 5),
      ),
  ];
  t.polilinha(vertices, cor, espessura: 12, fechar: true);
}

void _modeloEstrela(_Tracador t, int p, int s, double h) {
  _estrela(t, 500, 500, 300, _amarelo);
  t.carinha(500, 500, 150, _tinta);
  _estrela(t, 200, 220, 60, s);
  _estrela(t, 810, 300, 45, p);
}

void _modeloCoracao(_Tracador t, int p, int s, double h) {
  final pontos = <(double, double)>[
    for (var i = 0; i <= 40; i++)
      () {
        final a = i / 40 * 2 * pi;
        final x = (16 * pow(sin(a), 3)).toDouble();
        final y = 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a);
        return (500 + x * 17, 480 - y * 17);
      }(),
  ];
  t.polilinha(pontos, _vermelho, espessura: 18);
  t.carinha(500, 470, 120, _tinta);
}

void _modeloGato(_Tracador t, int p, int s, double h) {
  t.circulo(500, 560, 230, p, ry: 200, espessura: 15);
  t.polilinha([(330, 430), (310, 240), (460, 360)], p, espessura: 15);
  t.polilinha([(670, 430), (690, 240), (540, 360)], p, espessura: 15);
  t.ponto(420, 520, _tinta, 26);
  t.ponto(580, 520, _tinta, 26);
  t.polilinha(
    [(475, 600), (525, 600), (500, 635)],
    _rosa,
    espessura: 12,
    fechar: true,
  );
  for (final lado in [-1, 1]) {
    for (var i = 0; i < 3; i++) {
      t.linha(
        500 + lado * 90,
        600 + i * 28,
        500 + lado * 300,
        570 + i * 45,
        _tinta,
        7,
      );
    }
  }
  if (h > 0.55) {
    t.circulo(420, 520, 62, _tinta, espessura: 10);
    t.circulo(580, 520, 62, _tinta, espessura: 10);
    t.linha(482, 520, 518, 520, _tinta, 10);
  }
}

void _modeloCachorro(_Tracador t, int p, int s, double h) {
  t.circulo(480, 600, 250, p, ry: 180, espessura: 15);
  t.circulo(720, 420, 150, p, espessura: 15);
  t.circulo(640, 380, 70, s, ry: 130, espessura: 13);
  t.ponto(760, 400, _tinta, 24);
  t.circulo(845, 470, 38, _tinta, ry: 30, espessura: 12);
  t.linha(250, 520, 140, 380, p, 16);
  for (final x in [340.0, 600.0]) {
    t.linha(x, 760, x, 880, p, 16);
  }
  t.circulo(700, 540, 60, _vermelho, ry: 26, espessura: 12);
}

void _modeloPeixe(_Tracador t, int p, int s, double h) {
  t.circulo(460, 500, 280, p, ry: 170, espessura: 15);
  t.polilinha(
    [(700, 500), (880, 340), (880, 660)],
    s,
    espessura: 15,
    fechar: true,
  );
  t.ponto(320, 460, _tinta, 26);
  t.circulo(
    240,
    540,
    45,
    _tinta,
    ry: 32,
    espessura: 10,
    inicio: -1.2,
    fim: 1.2,
  );
  t.polilinha([(460, 360), (560, 250), (600, 380)], s, espessura: 12);
  for (final (x, y, r) in [
    (220.0, 300.0, 34.0),
    (300.0, 210.0, 26.0),
    (160.0, 190.0, 20.0),
  ]) {
    t.circulo(x, y, r, _azul, espessura: 9);
  }
  t.linha(120, 850, 880, 850, _azul, 12);
}

void _modeloPassaro(_Tracador t, int p, int s, double h) {
  t.circulo(480, 580, 220, p, ry: 190, espessura: 15);
  t.circulo(680, 380, 130, p, espessura: 15);
  t.polilinha(
    [(790, 380), (910, 420), (790, 460)],
    0xFFFF8A3D,
    espessura: 13,
    fechar: true,
  );
  t.ponto(700, 360, _tinta, 24);
  t.circulo(440, 600, 120, s, ry: 80, espessura: 12, inicio: 0.2, fim: 2.6);
  t.linha(440, 770, 440, 870, 0xFFFF8A3D, 12);
  t.linha(540, 770, 540, 870, 0xFFFF8A3D, 12);
  t.linha(200, 880, 800, 880, _verde, 12);
}

void _modeloBorboleta(_Tracador t, int p, int s, double h) {
  t.circulo(330, 420, 170, p, ry: 130, espessura: 14);
  t.circulo(670, 420, 170, p, ry: 130, espessura: 14);
  t.circulo(350, 640, 130, s, ry: 100, espessura: 14);
  t.circulo(650, 640, 130, s, ry: 100, espessura: 14);
  t.circulo(500, 540, 55, _tinta, ry: 190, espessura: 14);
  t.linha(480, 360, 400, 240, _tinta, 9);
  t.linha(520, 360, 600, 240, _tinta, 9);
  t.ponto(400, 240, p, 20);
  t.ponto(600, 240, p, 20);
  t.ponto(330, 420, _amarelo, 30);
  t.ponto(670, 420, _amarelo, 30);
}

void _modeloArvore(_Tracador t, int p, int s, double h) {
  t.retangulo(460, 580, 80, 260, _marrom, 14);
  t.circulo(500, 400, 220, _verde, espessura: 16);
  t.circulo(340, 500, 130, _verde, espessura: 14);
  t.circulo(660, 500, 130, _verde, espessura: 14);
  for (final (x, y) in [
    (420.0, 360.0),
    (580.0, 300.0),
    (640.0, 480.0),
    (360.0, 520.0),
    (520.0, 470.0),
  ]) {
    t.ponto(x, y, _vermelho, 30);
  }
  t.linha(150, 850, 850, 850, _verde, 14);
  _modeloSolPequeno(t, 830, 180);
}

void _modeloFlor(_Tracador t, int p, int s, double h) {
  for (var i = 0; i < 6; i++) {
    final angulo = i * pi / 3;
    t.circulo(
      500 + 150 * cos(angulo),
      380 + 150 * sin(angulo),
      105,
      p,
      espessura: 14,
    );
  }
  t.circulo(500, 380, 95, _amarelo, espessura: 14);
  t.carinha(500, 380, 70, _tinta);
  t.linha(500, 480, 500, 860, _verde, 16);
  t.circulo(420, 680, 80, _verde, ry: 38, espessura: 12);
  t.circulo(585, 760, 80, _verde, ry: 38, espessura: 12);
  t.linha(250, 870, 750, 870, _verde, 12);
}

void _modeloCarro(_Tracador t, int p, int s, double h) {
  t.polilinha(
    [
      (140, 680),
      (160, 560),
      (300, 540),
      (380, 400),
      (640, 400),
      (740, 540),
      (860, 570),
      (870, 680),
    ],
    p,
    espessura: 16,
    fechar: true,
  );
  t.retangulo(410, 425, 90, 105, _azul, 11);
  t.retangulo(525, 425, 95, 105, _azul, 11);
  t.circulo(300, 700, 85, _tinta, espessura: 16);
  t.circulo(300, 700, 34, s, espessura: 11);
  t.circulo(700, 700, 85, _tinta, espessura: 16);
  t.circulo(700, 700, 34, s, espessura: 11);
  t.ponto(845, 610, _amarelo, 26);
  t.linha(100, 800, 900, 800, _tinta, 10);
}

void _modeloBicicleta(_Tracador t, int p, int s, double h) {
  t.circulo(300, 680, 150, _tinta, espessura: 13);
  t.circulo(720, 680, 150, _tinta, espessura: 13);
  t.polilinha(
    [(300, 680), (480, 460), (700, 460), (720, 680), (500, 680), (300, 680)],
    p,
    espessura: 13,
  );
  t.linha(480, 460, 450, 400, _tinta, 12);
  t.linha(390, 395, 510, 395, _marrom, 14);
  t.linha(700, 460, 740, 380, _tinta, 12);
  t.circulo(
    740,
    380,
    45,
    _tinta,
    ry: 20,
    espessura: 11,
    inicio: pi,
    fim: 2 * pi,
  );
  t.circulo(500, 680, 42, s, espessura: 11);
}

void _modeloBarco(_Tracador t, int p, int s, double h) {
  t.polilinha(
    [(200, 640), (800, 640), (700, 800), (300, 800)],
    _marrom,
    espessura: 16,
    fechar: true,
  );
  t.linha(500, 640, 500, 220, _marrom, 14);
  t.polilinha(
    [(500, 240), (500, 600), (720, 600)],
    p,
    espessura: 14,
    fechar: true,
  );
  t.polilinha(
    [(480, 300), (480, 600), (320, 600)],
    s,
    espessura: 14,
    fechar: true,
  );
  t.polilinha(
    [(500, 220), (600, 260), (500, 300)],
    _vermelho,
    espessura: 11,
    fechar: true,
  );
  for (var i = 0; i < 3; i++) {
    t.circulo(
      280 + i * 220,
      870,
      90,
      _azul,
      ry: 34,
      espessura: 11,
      inicio: pi,
      fim: 2 * pi,
    );
  }
}

void _modeloAviao(_Tracador t, int p, int s, double h) {
  t.circulo(500, 520, 340, p, ry: 95, espessura: 15);
  t.polilinha(
    [(460, 520), (620, 300), (740, 300), (640, 520)],
    s,
    espessura: 14,
    fechar: true,
  );
  t.polilinha(
    [(180, 500), (120, 360), (230, 360), (280, 490)],
    s,
    espessura: 13,
    fechar: true,
  );
  for (var i = 0; i < 4; i++) {
    t.circulo(520 + i * 80, 500, 26, _azul, espessura: 9);
  }
  t.circulo(820, 515, 40, _azul, ry: 34, espessura: 10);
  _modeloNuvemPequena(t, 250, 780);
  _modeloNuvemPequena(t, 720, 820);
}

void _modeloNuvemPequena(_Tracador t, double cx, double cy) {
  t.circulo(cx, cy, 90, _azul, ry: 52, espessura: 11);
  t.circulo(cx - 80, cy + 18, 58, _azul, ry: 40, espessura: 11);
  t.circulo(cx + 80, cy + 18, 58, _azul, ry: 40, espessura: 11);
}

void _modeloNuvem(_Tracador t, int p, int s, double h) {
  _modeloNuvemPequena(t, 500, 420);
  t.carinha(500, 420, 90, _tinta);
  for (var i = 0; i < 5; i++) {
    t.linha(320 + i * 90, 560, 290 + i * 90, 680, _azul, 12);
  }
  _modeloSolPequeno(t, 830, 200);
}

void _modeloFoguete(_Tracador t, int p, int s, double h) {
  t.polilinha(
    [(500, 130), (620, 330), (620, 640), (380, 640), (380, 330)],
    p,
    espessura: 16,
    fechar: true,
  );
  t.circulo(500, 420, 75, _azul, espessura: 13);
  t.polilinha(
    [(380, 560), (260, 760), (380, 740)],
    _vermelho,
    espessura: 14,
    fechar: true,
  );
  t.polilinha(
    [(620, 560), (740, 760), (620, 740)],
    _vermelho,
    espessura: 14,
    fechar: true,
  );
  t.polilinha(
    [(450, 660), (500, 860), (550, 660)],
    0xFFFF8A3D,
    espessura: 14,
    fechar: true,
  );
  _estrela(t, 200, 250, 48, _amarelo);
  _estrela(t, 810, 380, 38, s);
}

void _modeloRobo(_Tracador t, int p, int s, double h) {
  t.retangulo(320, 300, 360, 300, p, 16);
  t.linha(500, 300, 500, 190, _tinta, 12);
  t.ponto(500, 170, _vermelho, 34);
  t.circulo(425, 420, 42, _amarelo, espessura: 12);
  t.circulo(575, 420, 42, _amarelo, espessura: 12);
  t.retangulo(430, 510, 140, 45, _tinta, 11);
  t.retangulo(380, 620, 240, 200, s, 15);
  t.ponto(500, 700, _vermelho, 34);
  t.linha(320, 660, 200, 780, p, 16);
  t.linha(680, 660, 800, 780, p, 16);
  t.linha(440, 820, 440, 900, _tinta, 14);
  t.linha(560, 820, 560, 900, _tinta, 14);
}

void _modeloFantasma(_Tracador t, int p, int s, double h) {
  t.circulo(500, 470, 230, p, ry: 250, espessura: 16, inicio: pi, fim: 2 * pi);
  t.polilinha(
    [
      (270, 470),
      (270, 800),
      (350, 720),
      (430, 800),
      (500, 720),
      (580, 800),
      (660, 720),
      (730, 800),
      (730, 470),
    ],
    p,
    espessura: 16,
  );
  t.ponto(420, 450, _tinta, 30);
  t.ponto(580, 450, _tinta, 30);
  t.circulo(500, 560, 42, _tinta, ry: 55, espessura: 12);
  t.ponto(350, 540, _rosa, 34);
  t.ponto(650, 540, _rosa, 34);
}

void _modeloDragao(_Tracador t, int p, int s, double h) {
  t.circulo(460, 620, 260, _verde, ry: 170, espessura: 16);
  t.circulo(760, 420, 130, _verde, ry: 105, espessura: 15);
  t.polilinha(
    [(700, 330), (660, 220), (760, 300)],
    _amarelo,
    espessura: 13,
    fechar: true,
  );
  t.ponto(790, 400, _tinta, 24);
  t.polilinha(
    [(420, 500), (300, 260), (560, 330), (600, 480)],
    s,
    espessura: 14,
    fechar: true,
  );
  t.linha(230, 660, 110, 560, _verde, 18);
  for (final x in [360.0, 580.0]) {
    t.linha(x, 770, x, 880, _verde, 18);
  }
  t.polilinha(
    [(880, 460), (960, 420), (920, 520)],
    0xFFFF8A3D,
    espessura: 13,
    fechar: true,
  );
}

void _modeloBolo(_Tracador t, int p, int s, double h) {
  t.retangulo(260, 560, 480, 240, p, 16);
  t.retangulo(330, 400, 340, 160, s, 15);
  t.linha(220, 820, 780, 820, _tinta, 13);
  for (final x in [420.0, 500.0, 580.0]) {
    t.retangulo(x - 13, 290, 26, 110, _azul, 10);
    t.circulo(x, 255, 24, 0xFFFF8A3D, ry: 36, espessura: 11);
  }
  for (final (x, y) in [
    (340.0, 640.0),
    (500.0, 700.0),
    (650.0, 630.0),
    (430.0, 470.0),
    (580.0, 470.0),
  ]) {
    t.ponto(x, y, _vermelho, 28);
  }
}

void _modeloPizza(_Tracador t, int p, int s, double h) {
  t.circulo(500, 500, 320, 0xFFFF8A3D, espessura: 18);
  t.circulo(500, 500, 265, _amarelo, espessura: 13);
  for (final (x, y) in [
    (400.0, 380.0),
    (610.0, 430.0),
    (470.0, 600.0),
    (640.0, 640.0),
    (350.0, 560.0),
  ]) {
    t.circulo(x, y, 52, _vermelho, espessura: 12);
  }
  t.carinha(500, 500, 110, _tinta);
}

void _modeloSorvete(_Tracador t, int p, int s, double h) {
  t.polilinha(
    [(370, 520), (630, 520), (500, 880)],
    0xFFD9A05B,
    espessura: 15,
    fechar: true,
  );
  t.linha(420, 620, 570, 620, _marrom, 9);
  t.linha(455, 720, 545, 720, _marrom, 9);
  t.circulo(500, 400, 175, p, espessura: 16);
  t.circulo(390, 500, 70, p, espessura: 13);
  t.circulo(610, 500, 70, p, espessura: 13);
  t.ponto(500, 215, _vermelho, 42);
  t.carinha(500, 400, 105, _tinta);
}

void _modeloFruta(_Tracador t, int p, int s, double h) {
  t.circulo(500, 570, 240, p, ry: 225, espessura: 16);
  t.linha(500, 350, 540, 240, _marrom, 14);
  t.circulo(640, 260, 95, _verde, ry: 45, espessura: 12);
  t.carinha(500, 570, 140, _tinta);
  t.ponto(370, 620, _rosa, 36);
  t.ponto(630, 620, _rosa, 36);
}

void _modeloCastelo(_Tracador t, int p, int s, double h) {
  t.retangulo(330, 420, 340, 400, p, 15);
  t.retangulo(180, 520, 130, 300, s, 14);
  t.retangulo(690, 520, 130, 300, s, 14);
  t.polilinha(
    [(160, 520), (245, 390), (330, 520)],
    _vermelho,
    espessura: 14,
    fechar: true,
  );
  t.polilinha(
    [(670, 520), (755, 390), (840, 520)],
    _vermelho,
    espessura: 14,
    fechar: true,
  );
  for (var i = 0; i < 4; i++) {
    t.retangulo(340 + i * 85, 350, 55, 70, p, 12);
  }
  t.circulo(
    500,
    820,
    80,
    _marrom,
    ry: 130,
    espessura: 13,
    inicio: pi,
    fim: 2 * pi,
  );
  t.linha(500, 820, 500, 700, _marrom, 12);
  t.linha(500, 350, 500, 230, _tinta, 10);
  t.polilinha(
    [(500, 230), (600, 265), (500, 300)],
    _vermelho,
    espessura: 11,
    fechar: true,
  );
}

void _modeloMontanha(_Tracador t, int p, int s, double h) {
  t.polilinha([(120, 820), (420, 300), (700, 820)], p, espessura: 16);
  t.polilinha([(480, 820), (720, 440), (920, 820)], s, espessura: 15);
  t.polilinha(
    [(360, 410), (420, 300), (485, 415), (445, 380), (420, 425), (395, 385)],
    _azul,
    espessura: 12,
  );
  _modeloSolPequeno(t, 180, 200);
  t.linha(100, 840, 920, 840, _verde, 12);
}

void _modeloPonte(_Tracador t, int p, int s, double h) {
  t.circulo(500, 760, 360, p, ry: 300, espessura: 16, inicio: pi, fim: 2 * pi);
  t.linha(120, 760, 880, 760, p, 16);
  for (var i = 0; i < 6; i++) {
    final x = 220.0 + i * 112;
    t.linha(x, 760, x, 620 - (i - 2.5).abs() * -18, s, 11);
  }
  t.linha(150, 880, 850, 880, _azul, 13);
  _modeloSolPequeno(t, 840, 200);
}

void _modeloViolao(_Tracador t, int p, int s, double h) {
  t.circulo(420, 640, 200, 0xFFD9A05B, espessura: 15);
  t.circulo(520, 500, 140, 0xFFD9A05B, espessura: 15);
  t.circulo(460, 580, 62, _marrom, espessura: 12);
  t.polilinha(
    [(580, 430), (830, 200), (880, 250), (640, 490)],
    _marrom,
    espessura: 13,
    fechar: true,
  );
  t.linha(430, 610, 850, 225, _tinta, 6);
  t.linha(455, 635, 870, 250, _tinta, 6);
}

void _modeloLivro(_Tracador t, int p, int s, double h) {
  t.polilinha(
    [(500, 300), (300, 240), (180, 300), (180, 760), (300, 700), (500, 760)],
    p,
    espessura: 15,
    fechar: true,
  );
  t.polilinha(
    [(500, 300), (700, 240), (820, 300), (820, 760), (700, 700), (500, 760)],
    s,
    espessura: 15,
    fechar: true,
  );
  t.linha(500, 300, 500, 760, _tinta, 11);
  for (var i = 0; i < 3; i++) {
    t.linha(260, 400 + i * 90, 440, 440 + i * 90, _tinta, 8);
    t.linha(560, 440 + i * 90, 740, 400 + i * 90, _tinta, 8);
  }
  _estrela(t, 500, 180, 45, _amarelo);
}

void _modeloGuardaChuva(_Tracador t, int p, int s, double h) {
  t.circulo(500, 520, 330, p, ry: 260, espessura: 16, inicio: pi, fim: 2 * pi);
  for (final x in [260.0, 420.0, 580.0, 740.0]) {
    t.circulo(x, 520, 80, p, ry: 42, espessura: 12, inicio: 0, fim: pi);
  }
  t.linha(500, 260, 500, 760, _tinta, 13);
  t.circulo(545, 760, 48, _tinta, ry: 55, espessura: 12, inicio: 0, fim: pi);
  for (var i = 0; i < 4; i++) {
    t.linha(200 + i * 200, 180, 170 + i * 200, 280, _azul, 10);
  }
}

void _modeloRelogio(_Tracador t, int p, int s, double h) {
  t.circulo(500, 540, 280, p, espessura: 17);
  t.circulo(500, 540, 225, s, espessura: 10);
  t.linha(500, 540, 500, 380, _tinta, 15);
  t.linha(500, 540, 640, 610, _tinta, 15);
  t.ponto(500, 540, _vermelho, 30);
  for (var i = 0; i < 12; i++) {
    final angulo = i * pi / 6;
    t.ponto(500 + 190 * cos(angulo), 540 + 190 * sin(angulo), _tinta, 14);
  }
}

void _modeloChave(_Tracador t, int p, int s, double h) {
  t.circulo(340, 500, 170, _amarelo, espessura: 20);
  t.circulo(340, 500, 95, _amarelo, espessura: 14);
  t.linha(490, 500, 860, 500, _amarelo, 24);
  t.linha(720, 500, 720, 640, _amarelo, 22);
  t.linha(840, 500, 840, 680, _amarelo, 22);
  _estrela(t, 760, 280, 45, s);
}

void _modeloOculos(_Tracador t, int p, int s, double h) {
  t.circulo(330, 500, 155, p, ry: 135, espessura: 17);
  t.circulo(670, 500, 155, p, ry: 135, espessura: 17);
  t.linha(485, 470, 515, 470, p, 15);
  t.linha(175, 460, 90, 380, p, 13);
  t.linha(825, 460, 910, 380, p, 13);
  t.ponto(330, 500, _tinta, 30);
  t.ponto(670, 500, _tinta, 30);
  t.circulo(
    500,
    640,
    90,
    s,
    ry: 60,
    espessura: 12,
    inicio: 0.25 * pi,
    fim: 0.75 * pi,
  );
}

void _modeloCobra(_Tracador t, int p, int s, double h) {
  final pontos = <(double, double)>[
    for (var i = 0; i <= 36; i++)
      (170 + i * 17.0, 640 + 150 * sin(i / 36 * 3 * pi)),
  ];
  t.polilinha(pontos, _verde, espessura: 30);
  t.circulo(810, 560, 85, _verde, ry: 65, espessura: 14);
  t.ponto(835, 535, _tinta, 20);
  t.polilinha(
    [(890, 570), (960, 545), (930, 585), (965, 600)],
    _vermelho,
    espessura: 9,
  );
  for (var i = 0; i < 5; i++) {
    t.ponto(
      260 + i * 110,
      640 + 150 * sin((i * 6.5) / 36 * 3 * pi),
      _amarelo,
      26,
    );
  }
}

void _modeloAranha(_Tracador t, int p, int s, double h) {
  t.circulo(500, 560, 190, p, ry: 165, espessura: 16);
  t.circulo(500, 360, 105, p, espessura: 15);
  for (final lado in [-1, 1]) {
    for (var i = 0; i < 4; i++) {
      t.polilinha(
        [
          (500 + lado * 150, 480 + i * 55),
          (500 + lado * 330, 380 + i * 95),
          (500 + lado * 410, 560 + i * 85),
        ],
        _tinta,
        espessura: 12,
      );
    }
  }
  t.ponto(465, 345, _tinta, 24);
  t.ponto(535, 345, _tinta, 24);
  t.circulo(
    500,
    390,
    45,
    _tinta,
    ry: 32,
    espessura: 10,
    inicio: 0.25 * pi,
    fim: 0.75 * pi,
  );
}

void _modeloTartaruga(_Tracador t, int p, int s, double h) {
  t.circulo(
    470,
    620,
    280,
    _verde,
    ry: 190,
    espessura: 16,
    inicio: pi,
    fim: 2 * pi,
  );
  t.linha(190, 620, 750, 620, _verde, 15);
  t.circulo(470, 560, 120, s, ry: 85, espessura: 12);
  t.circulo(830, 560, 80, _verde, espessura: 14);
  t.ponto(855, 540, _tinta, 20);
  for (final x in [300.0, 620.0]) {
    t.circulo(x, 700, 62, _verde, ry: 45, espessura: 12);
  }
  t.linha(150, 800, 850, 800, _marrom, 11);
}

void _modeloElefante(_Tracador t, int p, int s, double h) {
  t.circulo(460, 560, 270, p, ry: 205, espessura: 16);
  t.circulo(730, 450, 155, p, espessura: 15);
  t.circulo(665, 460, 95, s, ry: 125, espessura: 13);
  t.polilinha([(840, 520), (890, 680), (830, 790)], p, espessura: 26);
  t.ponto(770, 425, _tinta, 24);
  for (final x in [320.0, 580.0]) {
    t.retangulo(x - 42, 720, 84, 150, p, 14);
  }
  t.linha(200, 500, 130, 650, p, 13);
}

void _modeloGirafa(_Tracador t, int p, int s, double h) {
  t.circulo(430, 680, 230, _amarelo, ry: 150, espessura: 16);
  t.polilinha(
    [(600, 600), (760, 260), (850, 300), (700, 650)],
    _amarelo,
    espessura: 15,
    fechar: true,
  );
  t.circulo(830, 270, 95, _amarelo, ry: 75, espessura: 14);
  t.linha(790, 205, 770, 130, _marrom, 12);
  t.linha(850, 200, 850, 125, _marrom, 12);
  t.ponto(770, 125, _marrom, 26);
  t.ponto(850, 120, _marrom, 26);
  t.ponto(855, 260, _tinta, 20);
  for (final (x, y) in [
    (380.0, 640.0),
    (520.0, 720.0),
    (680.0, 470.0),
    (730.0, 360.0),
  ]) {
    t.ponto(x, y, _marrom, 44);
  }
  for (final x in [300.0, 540.0]) {
    t.linha(x, 800, x, 920, _amarelo, 17);
  }
}

void _modeloSapo(_Tracador t, int p, int s, double h) {
  t.circulo(500, 600, 260, _verde, ry: 195, espessura: 16);
  t.circulo(385, 410, 72, _verde, espessura: 14);
  t.circulo(615, 410, 72, _verde, espessura: 14);
  t.ponto(385, 405, _tinta, 30);
  t.ponto(615, 405, _tinta, 30);
  t.circulo(
    500,
    590,
    150,
    _tinta,
    ry: 95,
    espessura: 12,
    inicio: 0.2 * pi,
    fim: 0.8 * pi,
  );
  t.ponto(330, 620, _rosa, 38);
  t.ponto(670, 620, _rosa, 38);
  t.circulo(270, 790, 95, _verde, ry: 48, espessura: 13);
  t.circulo(730, 790, 95, _verde, ry: 48, espessura: 13);
}

void _modeloCoelho(_Tracador t, int p, int s, double h) {
  t.circulo(500, 620, 215, p, ry: 195, espessura: 16);
  t.circulo(415, 300, 62, p, ry: 175, espessura: 14);
  t.circulo(585, 300, 62, p, ry: 175, espessura: 14);
  t.circulo(415, 310, 30, _rosa, ry: 120, espessura: 10);
  t.circulo(585, 310, 30, _rosa, ry: 120, espessura: 10);
  t.ponto(425, 580, _tinta, 26);
  t.ponto(575, 580, _tinta, 26);
  t.polilinha(
    [(480, 650), (520, 650), (500, 680)],
    _rosa,
    espessura: 11,
    fechar: true,
  );
  t.retangulo(475, 695, 50, 55, _tinta, 10);
  for (final lado in [-1, 1]) {
    t.linha(500 + lado * 80, 660, 500 + lado * 270, 630, _tinta, 7);
    t.linha(500 + lado * 80, 700, 500 + lado * 270, 720, _tinta, 7);
  }
}

void _modeloUrso(_Tracador t, int p, int s, double h) {
  t.circulo(500, 570, 240, p, ry: 215, espessura: 16);
  t.circulo(315, 395, 82, p, espessura: 14);
  t.circulo(685, 395, 82, p, espessura: 14);
  t.circulo(315, 395, 40, s, espessura: 11);
  t.circulo(685, 395, 40, s, espessura: 11);
  t.circulo(500, 650, 105, s, ry: 78, espessura: 12);
  t.circulo(500, 615, 42, _tinta, ry: 30, espessura: 12);
  t.ponto(415, 520, _tinta, 26);
  t.ponto(585, 520, _tinta, 26);
}

void _modeloCavalo(_Tracador t, int p, int s, double h) {
  t.circulo(450, 600, 255, p, ry: 165, espessura: 16);
  t.polilinha(
    [(620, 520), (760, 300), (850, 340), (720, 580)],
    p,
    espessura: 15,
    fechar: true,
  );
  t.polilinha(
    [(640, 500), (730, 270), (790, 300), (700, 540)],
    _marrom,
    espessura: 16,
  );
  t.ponto(800, 360, _tinta, 22);
  for (final x in [300.0, 420.0, 560.0, 650.0]) {
    t.linha(x, 730, x, 900, p, 17);
  }
  t.polilinha([(210, 520), (130, 760), (200, 780)], _marrom, espessura: 18);
}

void _modeloPraia(_Tracador t, int p, int s, double h) {
  _modeloSolPequeno(t, 200, 210);
  t.polilinha(
    [(500, 300), (760, 520), (240, 520)],
    p,
    espessura: 15,
    fechar: true,
  );
  t.linha(500, 520, 500, 760, _marrom, 13);
  t.linha(120, 800, 880, 800, 0xFFD9A05B, 16);
  for (var i = 0; i < 3; i++) {
    t.circulo(
      280 + i * 220,
      880,
      85,
      _azul,
      ry: 30,
      espessura: 11,
      inicio: pi,
      fim: 2 * pi,
    );
  }
  t.circulo(720, 720, 55, _vermelho, espessura: 12);
}

/// Sem modelo: formas coloridas + carinha — rabisco com intenção.
void _rabiscoCriativo(_Tracador t, int p, int s, double h) {
  final rng = t.random;
  final formas = 3 + rng.nextInt(3);
  for (var i = 0; i < formas; i++) {
    final cx = 280 + rng.nextDouble() * 440;
    final cy = 300 + rng.nextDouble() * 400;
    final r = 90 + rng.nextDouble() * 150;
    final cor =
        desenhoPaletaBots[1 + rng.nextInt(desenhoPaletaBots.length - 1)];
    switch (rng.nextInt(4)) {
      case 0:
        t.circulo(
          cx,
          cy,
          r,
          cor,
          ry: r * (0.7 + rng.nextDouble() * 0.5),
          espessura: 14,
        );
      case 1:
        _estrela(t, cx, cy, r, cor);
      case 2:
        t.retangulo(cx - r, cy - r * 0.8, r * 2, r * 1.6, cor, 14);
      default:
        t.polilinha(
          [(cx - r, cy + r * 0.8), (cx, cy - r), (cx + r, cy + r * 0.8)],
          cor,
          espessura: 14,
          fechar: true,
        );
    }
  }
  t.carinha(500, 520, 130, _tinta);
  if (h > 0.5) _modeloSolPequeno(t, 830, 190);
}
