/// Sessão do **modo solo** do Stop: um humano contra jogadores
/// simulados, sem rede nem Wi-Fi.
///
/// A sessão roda o mesmo motor da sala ([StopGame]) com o humano como
/// anfitrião e bots do elenco ([soloBotCast]) como os demais
/// jogadores. Quem chama avança o relógio com [StopSoloSession.step]:
/// os bots escrevem respostas coerentes com a letra e a categoria
/// (do banco, via `stopRespostasPara`), cada um no ritmo da
/// personalidade — às vezes não sabem uma categoria e deixam em
/// branco, às vezes repetem a resposta de outro bot naturalmente
/// pelo sorteio (respostas comuns têm mais chance). Bot que completa
/// tudo pode gritar STOP. Na validação, os bots votam com critério:
/// resposta do banco quase sempre vale; resposta fora do banco é
/// contestada mais pelas personalidades rigorosas (polêmico e
/// competitivo) e aceita mais pelas generosas (fofo e absurdo).
///
/// **Tempo só na hora de responder**: a validação e o placar não
/// têm relógio — os bots votam e depois confirmam nos ritmos deles
/// (tempos variados por personalidade, nunca todos juntos) e o
/// humano confirma pelo botão (ação `confirmar`); a etapa só passa
/// quando todos confirmarem, sem travar a partida.
///
/// As letras de partidas solo recentes entram por
/// [StopSoloSession.letrasRecentes] e ficam para o fim do baralho;
/// as letras desta partida ficam em [StopSoloSession.letrasUsadas]
/// para a tela guardar o histórico. Enquanto a cena explicativa
/// estiver aberta na tela do humano, relógio e bots esperam.
///
/// **Categorias da turma**: a configuração pode trazer categorias
/// criadas ([StopConfig.categoriasTurma], ex. as guardadas no
/// aparelho) misturadas às prontas; os bots respondem a elas com
/// respostas plausíveis pela letra (categoria parecida com uma do
/// banco usa o banco dela; senão, um banco genérico por letra —
/// nunca travam nem deixam de propósito em branco por ser da
/// turma). Os bots também **sugerem** categorias de vez em quando
/// ([StopSoloConfig.botsSugeremCategorias]): as sugestões chegam
/// pendentes na visão (`sugestoes`) e o humano, anfitrião, aprova
/// (`aprovar_categoria`) ou recusa (`recusar_categoria`); ele mesmo
/// sugere com `sugerir_categoria` (nome em `nome`/`texto`), que
/// entra direto. Aprovada vale da próxima rodada.
///
/// Ações do humano ([StopSoloSession.action]): `resposta`
/// (categoriaId + texto), `stop` (aliases `enviar`/
/// `enviar_respostas`: enviar é enviar — trava as respostas de vez,
/// sem confirmação geral da escrita), `voto_validacao` (alvoId +
/// categoriaId + vale), `confirmar` (validação/placar: vi/votei,
/// pode passar), `avancar` (emergência), `cena_aberta`,
/// `cena_fechada`, `alternar_validacao` (clique que marca/desmarca
/// a inversão da resposta), `sugerir_categoria`, `aprovar_categoria`,
/// `recusar_categoria` e `revanche`.
library;

import 'dart:math';

import '../data/stop_categories.dart';
import 'solo_bots.dart';
import 'stop_engine.dart';

/// Ordem dos personagens/cores do catálogo de personalização
/// (`lib/ui/player_avatar.dart`): o motor guarda índices, a tela
/// guarda ids.
const List<String> stopAvatarIds = [
  'raposa',
  'coruja',
  'gato',
  'panda',
  'sapo',
  'robo',
  'astronauta',
  'pirata',
  'mago',
  'chef',
  'fantasma',
  'estrela',
];

const List<String> stopCorIds = [
  'amarelo',
  'coral',
  'rosa',
  'roxo',
  'azul',
  'turquesa',
  'verde',
  'laranja',
  'vermelho',
];

int stopPersonagemIndice(String avatarId) {
  final indice = stopAvatarIds.indexOf(avatarId.trim().toLowerCase());
  return indice < 0 ? 0 : indice;
}

int stopCorIndice(String corId) {
  final indice = stopCorIds.indexOf(corId.trim().toLowerCase());
  return indice < 0 ? 0 : indice;
}

/// Nomes divertidos que os bots sugerem como categoria da turma.
const List<String> stopSugestoesDosBots = [
  'Desculpa para chegar atrasado',
  'Coisa que some na máquina de lavar',
  'Nome de banda de garagem',
  'Superpoder inútil',
  'Coisa que o gato derrubaria',
  'Sabor de sorvete que ninguém pediu',
  'Motivo para o Wi-Fi cair',
  'Apelido de professor',
  'Coisa proibida no elevador',
  'Invenção que falta no banheiro',
  'Nome de peixe de estimação',
  'Coisa que só aparece na segunda-feira',
  'Talento escondido da vó',
  'Coisa que dá vergonha no mercado',
  'Objeto que sempre some',
  'Filme que você fingiu que viu',
  'Coisa que cabe no bolso',
  'Motivo para cancelar o rolê',
  'Nome de planta da sala',
  'Coisa que quebra na pior hora',
  'Super-herói de bairro',
  'Coisa que a mãe sempre fala',
  'Nome de rua da sua infância',
  'Coisa que o vizinho faz barulho',
];

/// Palavra no nome de uma categoria da turma → categoria parecida
/// do banco, para o bot responder com coerência específica quando
/// dá (ex.: "Comida de festa junina" usa o banco de `comida`).
const Map<String, String> _categoriaParecida = {
  'comida': 'comida',
  'lanche': 'comida',
  'fruta': 'fruta',
  'animal': 'animal',
  'bicho': 'animal',
  'cidade': 'cidade',
  'pais': 'pais',
  'nome': 'nome_de_pessoa',
  'apelido': 'nome_de_pessoa',
  'cor': 'cor',
  'filme': 'filme',
  'musica': 'musica',
  'banda': 'banda_ou_cantor',
  'cantor': 'banda_ou_cantor',
  'profissao': 'profissao',
  'esporte': 'esporte',
  'jogo': 'jogo',
  'bebida': 'bebida',
  'doce': 'doce_ou_sobremesa',
  'sobremesa': 'doce_ou_sobremesa',
  'sorvete': 'doce_ou_sobremesa',
  'flor': 'flor_ou_planta',
  'planta': 'flor_ou_planta',
  'roupa': 'roupa_ou_acessorio',
  'desculpa': 'desculpa_para_faltar',
  'motivo': 'motivo_briga_grupo_familia',
  'heroi': 'super_heroi',
  'personagem': 'personagem_famoso',
  'desenho': 'desenho_animado',
  'objeto': 'objeto_da_casa',
  'cozinha': 'coisa_de_cozinha',
  'praia': 'coisa_de_praia',
  'escola': 'material_escolar',
  'transporte': 'meio_de_transporte',
  'instrumento': 'instrumento_musical',
  'marca': 'marca',
  'mania': 'mania_estranha',
  'vergonha': 'coisa_que_da_vergonha_alheia',
  'presente': 'pior_presente',
  'irrita': 'coisa_que_irrita',
  'some': 'coisa_que_some_em_casa',
  'mae': 'frase_de_pai_ou_mae',
};

/// Banco genérico por letra para categoria da turma sem parecida
/// no banco: palavras concretas e plausíveis em quase qualquer
/// categoria inventada. É o que garante que bot nunca trava numa
/// categoria customizada — a mesa valida como qualquer resposta.
const Map<String, List<String>> stopRespostasGenericasPorLetra = {
  'A': ['Abacaxi', 'Amizade', 'Avião', 'Arco-íris', 'Almofada', 'Aventura'],
  'B': ['Banana', 'Bicicleta', 'Bolo', 'Barco', 'Biblioteca', 'Brincadeira'],
  'C': ['Casa', 'Cachorro', 'Chocolate', 'Carro', 'Caderno', 'Chuva'],
  'D': ['Dado', 'Dinossauro', 'Doce', 'Desenho', 'Dança', 'Diamante'],
  'E': ['Elefante', 'Escola', 'Estrela', 'Espelho', 'Escada', 'Estrada'],
  'F': ['Flor', 'Futebol', 'Foguete', 'Festa', 'Formiga', 'Farol'],
  'G': ['Gato', 'Guitarra', 'Geladeira', 'Girafa', 'Guarda-chuva', 'Goiaba'],
  'H': ['Helicóptero', 'História', 'Hospital', 'Hambúrguer', 'Horta'],
  'I': ['Ilha', 'Igreja', 'Inseto', 'Inverno', 'Ímã', 'Instrumento'],
  'J': ['Janela', 'Jardim', 'Jogo', 'Jornal', 'Jabuticaba', 'Jacaré'],
  'K': ['Kiwi', 'Ketchup', 'Kart', 'Kimono'],
  'L': ['Livro', 'Lua', 'Lápis', 'Laranja', 'Lago', 'Lanterna'],
  'M': ['Mesa', 'Macaco', 'Música', 'Montanha', 'Morango', 'Mochila'],
  'N': ['Navio', 'Nuvem', 'Nariz', 'Natureza', 'Noite', 'Ninho'],
  'O': ['Ovo', 'Ônibus', 'Oceano', 'Orelha', 'Óculos', 'Onda'],
  'P': ['Praia', 'Pão', 'Piano', 'Pássaro', 'Pipoca', 'Ponte'],
  'Q': ['Queijo', 'Quadro', 'Quintal', 'Quimono', 'Quibe'],
  'R': ['Rio', 'Relógio', 'Rosa', 'Robô', 'Rede', 'Roda'],
  'S': ['Sol', 'Sapato', 'Sorvete', 'Sino', 'Sofá', 'Semente'],
  'T': ['Trem', 'Tartaruga', 'Telefone', 'Tomate', 'Tesoura', 'Torre'],
  'U': ['Uva', 'Urso', 'Universo', 'Unha', 'Uniforme'],
  'V': ['Vaca', 'Violão', 'Vela', 'Ventilador', 'Viagem', 'Vidro'],
  'W': ['Wi-Fi', 'Waffle', 'Webcam', 'Walkman'],
  'X': ['Xícara', 'Xadrez', 'Xampu', 'Xerife'],
  'Y': ['Yoga', 'Yakissoba', 'Yoyo'],
  'Z': ['Zebra', 'Zíper', 'Zoológico', 'Zumbi'],
};

/// Respostas plausíveis de bot para uma categoria da turma com
/// [nome] e [letra]: banco da categoria parecida, se houver;
/// senão o genérico da letra. Nunca vazio para letra conhecida.
List<String> stopRespostasParaCategoriaTurma(String nome, String letra) {
  final inicial = stopInicial(letra);
  final normalizado = normalizarRespostaStop(nome);
  for (final palavra in normalizado.split(' ')) {
    final parecida = _categoriaParecida[palavra];
    if (parecida == null) continue;
    final respostas = stopRespostasPara(parecida, inicial);
    if (respostas.isNotEmpty) return respostas;
  }
  return stopRespostasGenericasPorLetra[inicial] ?? const [];
}

/// Configuração da partida solo.
class StopSoloConfig {
  const StopSoloConfig({
    this.stopConfig = const StopConfig(),
    this.botCount = 5,
    this.fastPace = true,
    this.botsSugeremCategorias = true,
  });

  /// Rodadas, tema, tempos e pontuação, como na sala.
  final StopConfig stopConfig;

  /// Quantos bots entram na mesa (1 a 11; padrão 5).
  final int botCount;

  /// Ritmo rápido para testar/jogar sozinho: escrita mais curta,
  /// sem mexer no resto da configuração. (Validação e placar não
  /// têm tempo: avançam pela confirmação de todos.)
  final bool fastPace;

  /// Bots sugerem categorias da turma de vez em quando (pendentes
  /// para o humano aprovar). Desligar deixa só as do humano/config.
  final bool botsSugeremCategorias;

  StopConfig get effectiveStopConfig {
    final base = stopConfig.sanitized();
    if (!fastPace) return base;
    return base.copyWith(segundosEscrita: min(base.segundosEscrita, 60));
  }
}

/// Uma ação agendada de bot: escrever numa categoria, gritar STOP,
/// votar na categoria em validação ou confirmar a etapa (validação
/// depois de votar; placar depois de ler).
typedef _BotAction = ({
  DateTime at,
  String botId,
  String? categoriaId,
  bool stop,
  bool voto,
  bool confirmar,
});

/// Partida solo de Stop em andamento.
class StopSoloSession {
  StopSoloSession({
    String? humanName,
    String? humanAvatarId,
    String? humanCorId,
    String? humanEstilo,
    // `config` aceita [StopSoloConfig] ou direto um [StopConfig]
    // (como a tela de configurações monta); `nome`/`personagem`/`cor`
    // e `quantidadeBots`/`ritmoRapido` são aliases da tela.
    Object? config,
    String? nome,
    String? personagem,
    String? cor,
    String? estilo,
    int? quantidadeBots,
    bool? ritmoRapido,
    Random? random,
    int? seed,
    List<String> letrasRecentes = const [],
    List<StopCategoria>? categorias,
    List<String>? letras,
    List<String> Function(String categoriaId, String letra)? respostasPara,
  }) : humanName = humanName ?? nome ?? 'Você',
       humanAvatarId = humanAvatarId ?? personagem ?? 'raposa',
       humanCorId = humanCorId ?? cor ?? 'amarelo',
       humanEstilo = humanEstilo ?? estilo ?? '',
       config = _resolverConfig(config, quantidadeBots, ritmoRapido),
       _random = random ?? Random(seed),
       _categoriasInjetadas = categorias,
       _respostasParaOverride = respostasPara {
    bots = pickSoloBots(
      this.config.botCount.clamp(1, 11),
      _random,
      excludeAvatarId: this.humanAvatarId,
    );
    _game = StopGame(
      config: this.config.effectiveStopConfig,
      jogadores: [
        StopJogador(
          id: humanId,
          nome: this.humanName,
          personagem: stopPersonagemIndice(this.humanAvatarId),
          cor: stopCorIndice(this.humanCorId),
          estilo: this.humanEstilo,
        ),
        for (final bot in bots)
          StopJogador(
            id: bot.id,
            nome: bot.name,
            personagem: stopPersonagemIndice(bot.avatarId),
            cor: stopCorIndice(bot.corId),
            isBot: true,
            estilo: bot.estilo,
          ),
      ],
      hostId: humanId,
      seed: _random.nextInt(1 << 31),
      categorias: categorias,
      letras: letras,
      letrasRecentes: letrasRecentes,
    );
    _botsSugerem();
  }

  /// De vez em quando um bot sugere uma categoria da turma (cada
  /// um com ~35% de chance, no máximo 3 na mesa): fica pendente na
  /// visão para o humano aprovar e entrar na próxima rodada.
  void _botsSugerem() {
    if (!config.botsSugeremCategorias) return;
    final nomes = [...stopSugestoesDosBots]..shuffle(_random);
    var sugeridas = 0;
    for (final bot in bots) {
      if (sugeridas >= 3 || nomes.isEmpty) break;
      if (_random.nextDouble() > 0.35) continue;
      if (_game.sugerirCategoria(bot.id, nomes.removeLast())) {
        sugeridas++;
      }
    }
  }

  static const String humanId = 'voce';

  static StopSoloConfig _resolverConfig(
    Object? config,
    int? quantidadeBots,
    bool? ritmoRapido,
  ) {
    final base = switch (config) {
      StopSoloConfig solo => solo,
      StopConfig stop => StopSoloConfig(stopConfig: stop),
      _ => const StopSoloConfig(),
    };
    if (quantidadeBots == null && ritmoRapido == null) return base;
    return StopSoloConfig(
      stopConfig: base.stopConfig,
      botCount: quantidadeBots ?? base.botCount,
      fastPace: ritmoRapido ?? base.fastPace,
      botsSugeremCategorias: base.botsSugeremCategorias,
    );
  }

  final String humanName;
  final String humanAvatarId;
  final String humanCorId;

  /// Estilo personalizado do humano, codificado como na sala.
  final String humanEstilo;
  final StopSoloConfig config;
  final Random _random;
  final List<StopCategoria>? _categoriasInjetadas;
  final List<String> Function(String categoriaId, String letra)?
  _respostasParaOverride;

  late final List<SoloBot> bots;
  late final StopGame _game;

  final List<_BotAction> _botQueue = [];

  /// Chave do que já foi agendado (fase/rodada/categoria), para não
  /// reagendar os bots a cada passo.
  String _scheduledKey = '';

  /// Instante em que a cena pausou a partida, para deslocar os
  /// horários dos bots na retomada.
  DateTime? _botsPausedAt;

  StopGame get game => _game;
  bool get isFinished => _game.isFinished;

  /// Letras sorteadas nesta partida (histórico anti-reprise).
  List<String> get letrasUsadas => _game.letrasUsadas;

  /// Último erro legível de uma ação do humano recusada.
  String? get ultimoErro => _game.ultimoErro;

  void start(DateTime now) {
    _botsPausedAt = null;
    _scheduledKey = '';
    _game.start(now);
    _scheduleBots(now);
  }

  /// A tela pode esquecer o [start]: o primeiro passo/visão/ação
  /// começa a partida sozinho (chamar [start] explicitamente depois
  /// de criar a sessão continua valendo e reinicia a rodada 1).
  void _garantirInicio(DateTime now) {
    if (!_game.isStarted) start(now);
  }

  /// Revanche na mesma mesa (bots mantêm nome e personalidade).
  void playAgain(DateTime now) {
    _botsPausedAt = null;
    _scheduledKey = '';
    _game.restart(now);
    _scheduleBots(now);
  }

  String get _currentKey =>
      '${_game.fase.name}-${_game.rodada}-${_game.validacaoIndice}';

  bool get _needsReschedule => _currentKey != _scheduledKey;

  /// Respostas do banco para categoria+letra. Com banco injetado
  /// (testes), deriva das respostas das categorias injetadas.
  List<String> _respostasPara(String categoriaId, String letra) {
    final override = _respostasParaOverride;
    if (override != null) return override(categoriaId, letra);
    final injetadas = _categoriasInjetadas;
    if (injetadas != null) {
      for (final categoria in injetadas) {
        if (categoria.id != categoriaId) continue;
        return [
          for (final resposta in categoria.respostas)
            if (stopInicial(resposta) == stopInicial(letra)) resposta,
        ];
      }
      return const [];
    }
    final prontas = stopRespostasPara(categoriaId, letra);
    if (prontas.isNotEmpty) return prontas;
    // Categoria da turma (sem banco próprio): parecida do banco ou
    // genérico por letra — bot responde plausível, nunca trava.
    for (final categoria in _game.categoriasDaPartida) {
      if (categoria.id == categoriaId && _game.categoriaDaTurma(categoriaId)) {
        return stopRespostasParaCategoriaTurma(categoria.nome, letra);
      }
    }
    return prontas;
  }

  /// Chance de o bot saber uma resposta da categoria.
  double _chanceSaber(SoloBot bot) => switch (bot.personality) {
    BotPersonality.competitivo => 0.92,
    BotPersonality.engracado => 0.86,
    BotPersonality.polemico => 0.85,
    BotPersonality.fofo => 0.8,
    BotPersonality.dramatico => 0.8,
    BotPersonality.absurdo => 0.76,
  };

  /// Fração do tempo de escrita que o bot leva para preencher tudo
  /// (antes do fator de velocidade pessoal).
  double _fracaoEscrita(SoloBot bot) => switch (bot.personality) {
    BotPersonality.competitivo => 0.45 + _random.nextDouble() * 0.25,
    BotPersonality.engracado => 0.55 + _random.nextDouble() * 0.3,
    BotPersonality.polemico => 0.55 + _random.nextDouble() * 0.3,
    BotPersonality.absurdo => 0.6 + _random.nextDouble() * 0.35,
    BotPersonality.fofo => 0.7 + _random.nextDouble() * 0.3,
    BotPersonality.dramatico => 0.75 + _random.nextDouble() * 0.35,
  };

  /// Chance de gritar STOP ao completar tudo.
  double _chanceStop(SoloBot bot) => switch (bot.personality) {
    BotPersonality.competitivo => 0.95,
    BotPersonality.polemico => 0.85,
    BotPersonality.engracado => 0.8,
    BotPersonality.absurdo => 0.7,
    BotPersonality.dramatico => 0.65,
    BotPersonality.fofo => 0.6,
  };

  /// Segundos (base) que o bot leva para votar na validação, antes
  /// do fator de velocidade pessoal e do sorteio.
  double _delayVoto(SoloBot bot) => switch (bot.personality) {
    BotPersonality.competitivo => 1.0 + _random.nextDouble() * 2.0,
    BotPersonality.polemico => 1.5 + _random.nextDouble() * 2.5,
    BotPersonality.engracado => 1.5 + _random.nextDouble() * 3.0,
    BotPersonality.absurdo => 2.0 + _random.nextDouble() * 3.5,
    BotPersonality.fofo => 2.5 + _random.nextDouble() * 3.5,
    BotPersonality.dramatico => 3.0 + _random.nextDouble() * 4.0,
  };

  /// Segundos (base) entre votar e confirmar na validação: reler as
  /// respostas, rir, contestar — cada um no seu ritmo.
  double _delayConfirmarValidacao(SoloBot bot) => switch (bot.personality) {
    BotPersonality.competitivo => 1.0 + _random.nextDouble() * 2.0,
    BotPersonality.polemico => 1.5 + _random.nextDouble() * 3.0,
    BotPersonality.engracado => 2.0 + _random.nextDouble() * 3.0,
    BotPersonality.absurdo => 2.0 + _random.nextDouble() * 4.0,
    BotPersonality.fofo => 2.5 + _random.nextDouble() * 3.5,
    BotPersonality.dramatico => 3.5 + _random.nextDouble() * 4.5,
  };

  /// Segundos (base) lendo o placar da rodada antes de confirmar.
  double _delayConfirmarPlacar(SoloBot bot) => switch (bot.personality) {
    BotPersonality.competitivo => 2.0 + _random.nextDouble() * 2.5,
    BotPersonality.engracado => 2.5 + _random.nextDouble() * 3.5,
    BotPersonality.polemico => 3.0 + _random.nextDouble() * 3.5,
    BotPersonality.absurdo => 3.0 + _random.nextDouble() * 4.0,
    BotPersonality.fofo => 3.5 + _random.nextDouble() * 4.0,
    BotPersonality.dramatico => 4.5 + _random.nextDouble() * 5.0,
  };

  void _scheduleBots(DateTime now) {
    _botsPausedAt = null;
    _botQueue.clear();
    _scheduledKey = _currentKey;
    switch (_game.fase) {
      case StopFase.escrita:
        final totalSegundos = _game.config.segundosEscrita;
        if (totalSegundos <= 0) return;
        final categorias = _game.categoriasRodada;
        for (final bot in bots) {
          final tempoTotal =
              totalSegundos * _fracaoEscrita(bot) * bot.speedFactor;
          // Categorias em ordem embaralhada: cada bot ataca a folha
          // de um jeito, e o STOP pode vir de qualquer um.
          final ordem = [...categorias]..shuffle(_random);
          var delay = tempoTotal * 0.08;
          final passo = ordem.isEmpty
              ? 0.0
              : (tempoTotal * 0.92) / ordem.length;
          for (final categoria in ordem) {
            delay += passo * (0.6 + _random.nextDouble() * 0.8);
            _botQueue.add((
              at: now.add(Duration(milliseconds: (delay * 1000).round())),
              botId: bot.id,
              categoriaId: categoria.id,
              stop: false,
              voto: false,
              confirmar: false,
            ));
          }
          // Ao terminar a folha, o bot confere e pode gritar STOP
          // (duas chances: na hora e um pouco depois).
          for (final extra in [1.0, 9.0]) {
            _botQueue.add((
              at: now.add(
                Duration(milliseconds: ((delay + extra) * 1000).round()),
              ),
              botId: bot.id,
              categoriaId: null,
              stop: true,
              voto: false,
              confirmar: false,
            ));
          }
        }
      case StopFase.validacao:
        // Sem relógio empurrando: cada bot vota no ritmo dele e
        // confirma um pouco depois de votar. A categoria só passa
        // quando todos (bots + humano) confirmarem.
        for (final bot in bots) {
          final delayVoto = _delayVoto(bot) * bot.speedFactor;
          final delayConfirmar =
              delayVoto + _delayConfirmarValidacao(bot) * bot.speedFactor;
          _botQueue.add((
            at: now.add(Duration(milliseconds: (delayVoto * 1000).round())),
            botId: bot.id,
            categoriaId: null,
            stop: false,
            voto: true,
            confirmar: false,
          ));
          _botQueue.add((
            at: now.add(
              Duration(milliseconds: (delayConfirmar * 1000).round()),
            ),
            botId: bot.id,
            categoriaId: null,
            stop: false,
            voto: false,
            confirmar: true,
          ));
        }
      case StopFase.placar:
        // Lendo o placar, cada um no seu tempo, depois confirma.
        for (final bot in bots) {
          final delay = _delayConfirmarPlacar(bot) * bot.speedFactor;
          _botQueue.add((
            at: now.add(Duration(milliseconds: (delay * 1000).round())),
            botId: bot.id,
            categoriaId: null,
            stop: false,
            voto: false,
            confirmar: true,
          ));
        }
      case StopFase.aguardando:
      case StopFase.fim:
        break;
    }
    _botQueue.sort((a, b) => a.at.compareTo(b.at));
  }

  /// Avança a partida até [now]: relógio do motor, ações vencidas
  /// dos bots e reagendamento quando a fase/rodada/categoria vira.
  /// Devolve `true` se algo mudou (para a tela redesenhar).
  bool step(DateTime now) {
    _garantirInicio(now);
    if (_game.clockPaused) return false;
    var changed = _game.tick(now);
    if (_needsReschedule) {
      _scheduleBots(now);
      changed = true;
    }
    var guard = 0;
    while (guard++ < 300) {
      final dueIndex = _botQueue.indexWhere((e) => !e.at.isAfter(now));
      if (dueIndex < 0) break;
      final due = _botQueue.removeAt(dueIndex);
      if (_botAct(due, now)) changed = true;
      if (_needsReschedule) {
        _scheduleBots(now);
        changed = true;
      }
    }
    return changed;
  }

  SoloBot _botPorId(String id) => bots.firstWhere((b) => b.id == id);

  bool _botAct(_BotAction due, DateTime now) {
    final bot = _botPorId(due.botId);
    if (due.confirmar) {
      if (_game.fase != StopFase.validacao && _game.fase != StopFase.placar) {
        return false;
      }
      return _game.confirm(bot.id, now);
    }
    if (due.voto) return _botVota(bot, now);
    if (due.stop) {
      if (_game.fase != StopFase.escrita || _game.stopPor != null) {
        return false;
      }
      final view = _game.viewFor(bot.id, now);
      if (view['possoStop'] != true) return false;
      if (_random.nextDouble() > _chanceStop(bot)) return false;
      return _game.callStop(bot.id, now);
    }
    final categoriaId = due.categoriaId;
    if (categoriaId == null || _game.fase != StopFase.escrita) return false;
    // Enviar é enviar também para bot: deu STOP (ou a escrita dele
    // travou), não escreve nem edita mais nesta rodada.
    if (_game.respostasTravadas(bot.id)) return false;
    // Às vezes o bot simplesmente não sabe aquela categoria.
    if (_random.nextDouble() > _chanceSaber(bot)) return false;
    final pool = _respostasPara(categoriaId, _game.letra);
    if (pool.isEmpty) return false;
    return _game.submitAnswer(
      bot.id,
      categoriaId,
      _escolherResposta(bot, pool),
      now,
    );
  }

  /// Escolha da resposta: respostas do começo do banco (as mais
  /// comuns) têm mais chance — é assim que dois bots repetem a mesma
  /// resposta naturalmente. O absurdo prefere o fim do banco (as
  /// esquisitas, que valem ponto cheio por serem únicas).
  String _escolherResposta(SoloBot bot, List<String> pool) {
    if (pool.length == 1) return pool.first;
    final sorteio = _random.nextDouble();
    switch (bot.personality) {
      case BotPersonality.absurdo:
        if (sorteio < 0.6) {
          final metade = pool.sublist(pool.length ~/ 2);
          return metade[_random.nextInt(metade.length)];
        }
      case BotPersonality.competitivo:
        if (sorteio < 0.55) {
          final comuns = pool.take(min(3, pool.length)).toList();
          return comuns[_random.nextInt(comuns.length)];
        }
      default:
        if (sorteio < 0.4) {
          final comuns = pool.take(min(3, pool.length)).toList();
          return comuns[_random.nextInt(comuns.length)];
        }
    }
    return pool[_random.nextInt(pool.length)];
  }

  /// Cliques do bot na categoria em validação, com critério por
  /// personalidade: ele declara o estado que quer para cada
  /// **grupo** de respostas iguais e o motor marca a inversão só
  /// quando difere do padrão (grupo respondido nasce válido; só a
  /// letra nasce inválida). Quem não respondeu nem aparece na
  /// visão, e bot autor do grupo não vota nele (`possoVotar`).
  bool _botVota(SoloBot bot, DateTime now) {
    if (_game.fase != StopFase.validacao) return false;
    final view = _game.viewFor(bot.id, now);
    final categoriaId = view['validacaoCategoriaId'] as String?;
    if (categoriaId == null) return false;
    final banco = {
      for (final resposta in _respostasPara(categoriaId, _game.letra))
        normalizarRespostaStop(resposta),
    };
    // Categoria inventada não tem resposta "certa": bot é mais
    // generoso com resposta fora do banco genérico.
    final daTurma = _game.categoriaDaTurma(categoriaId);
    var votou = false;
    for (final entry in (view['validacaoRespostas'] as List? ?? const [])) {
      if (entry is! Map) continue;
      if (entry['possoVotar'] != true) continue;
      final alvoId = entry['grupoId'] as String;
      final texto = entry['texto'] as String? ?? '';
      final noBanco = banco.contains(normalizarRespostaStop(texto));
      final chanceVale = noBanco
          ? switch (bot.personality) {
              BotPersonality.polemico => 0.9,
              BotPersonality.competitivo => 0.95,
              _ => 0.97,
            }
          : switch (bot.personality) {
              BotPersonality.absurdo => 0.8,
              BotPersonality.fofo => 0.72,
              BotPersonality.engracado => 0.68,
              BotPersonality.dramatico => 0.6,
              BotPersonality.competitivo => 0.35,
              BotPersonality.polemico => 0.2,
            };
      final chanceFinal = (!noBanco && daTurma)
          ? min(0.9, chanceVale + 0.2)
          : chanceVale;
      final vale = _random.nextDouble() < chanceFinal;
      if (_game.voteValidation(bot.id, alvoId, categoriaId, vale, now)) {
        votou = true;
      }
    }
    return votou;
  }

  /// Ação do jogador humano. Devolve `true` se foi aceita; o motivo
  /// da recusa fica em [ultimoErro].
  bool action(String tipo, Map<String, Object?> dados, DateTime now) {
    _garantirInicio(now);
    final categoriaId = dados['categoriaId'];
    // A tela manda `grupoId` como alvo (card anônimo agrupado) e
    // pode omitir a categoria (vale a que está em validação);
    // `alvoId`/`jogadorId` antigos resolvem para o grupo no motor.
    final alvoId = dados['grupoId'] ?? dados['alvoId'] ?? dados['jogadorId'];
    final categoriaVoto = categoriaId is String
        ? categoriaId
        : (_game.fase == StopFase.validacao
              ? _game.categoriasRodada[_game.validacaoIndice].id
              : '');
    final texto = dados['texto'];
    final vale = dados['vale'];
    final ok = switch (tipo) {
      'resposta' => _game.submitAnswer(
        humanId,
        categoriaId is String ? categoriaId : '',
        texto is String ? texto : '',
        now,
      ),
      'stop' || 'enviar' || 'enviar_respostas' => _game.callStop(humanId, now),
      'alternar_validacao' => _game.alternarValidacao(
        humanId,
        alvoId is String ? alvoId : '',
        categoriaVoto,
        now,
      ),
      'voto_validacao' || 'votar' => _game.voteValidation(
        humanId,
        alvoId is String ? alvoId : '',
        categoriaVoto,
        vale == true,
        now,
      ),
      'confirmar' => _game.confirm(humanId, now),
      'sugerir_categoria' => _game.sugerirCategoria(
        humanId,
        dados['nome'] is String
            ? dados['nome'] as String
            : (texto is String ? texto : ''),
      ),
      'aprovar_categoria' => _game.aprovarSugestao(
        humanId,
        dados['sugestaoId'] is String ? dados['sugestaoId'] as String : '',
      ),
      'recusar_categoria' => _game.recusarSugestao(
        humanId,
        dados['sugestaoId'] is String ? dados['sugestaoId'] as String : '',
      ),
      'avancar' => _game.advance(humanId, now),
      'cena_aberta' => _sceneAction(true, now),
      'cena_fechada' => _sceneAction(false, now),
      'revanche' || 'jogar_de_novo' => _revanche(now),
      _ => false,
    };
    if (ok && _needsReschedule) _scheduleBots(now);
    return ok;
  }

  bool _revanche(DateTime now) {
    if (!_game.isFinished) return false;
    playAgain(now);
    return true;
  }

  /// Cena explicativa aberta/fechada na tela do humano: pausa o
  /// relógio no motor e desloca os horários dos bots pela leitura.
  bool _sceneAction(bool open, DateTime now) {
    final wasPaused = _game.clockPaused;
    if (!_game.setSceneOpen(humanId, open, now)) return false;
    if (!wasPaused && _game.clockPaused) {
      _botsPausedAt = now;
    } else if (wasPaused && !_game.clockPaused) {
      final pausedAt = _botsPausedAt;
      _botsPausedAt = null;
      if (pausedAt != null && now.isAfter(pausedAt)) {
        final shift = now.difference(pausedAt);
        for (var i = 0; i < _botQueue.length; i++) {
          final entry = _botQueue[i];
          _botQueue[i] = (
            at: entry.at.add(shift),
            botId: entry.botId,
            categoriaId: entry.categoriaId,
            stop: entry.stop,
            voto: entry.voto,
            confirmar: entry.confirmar,
          );
        }
      }
    }
    return true;
  }

  /// Visão do jogador humano, enriquecida com avatar/cor de todos
  /// (mesmo contrato da sala multiplayer) e metadados do solo.
  Map<String, Object?> view(DateTime now) {
    _garantirInicio(now);
    final view = Map<String, Object?>.of(_game.viewFor(humanId, now));
    final profiles = <String, Map<String, Object?>>{
      humanId: {
        'nome': humanName,
        'avatarId': humanAvatarId,
        'corId': humanCorId,
        'estilo': humanEstilo,
      },
      for (final bot in bots) bot.id: bot.toMap(),
    };
    final validacao = view['validacaoRespostas'];
    if (validacao is List) {
      view['validacaoRespostas'] = [
        for (final entry in validacao)
          if (entry is Map)
            {
              for (final field in entry.entries)
                if (!const {
                  'jogadorId',
                  'id',
                  'nome',
                  'personagem',
                  'cor',
                  'avatarId',
                  'corId',
                  'estilo',
                  'isBot',
                  'souEu',
                  'autores',
                  'autorId',
                }.contains(field.key.toString()))
                  field.key.toString(): field.value,
            }
          else
            entry,
      ];
    }
    view['perfis'] = profiles;
    view['solo'] = true;
    view['letrasUsadas'] = letrasUsadas;
    // Jogadores e placar ganham avatar/cor; a validação NÃO: card
    // anônimo agrupado, sem nome/avatar/cor/id de autor.
    for (final key in const ['jogadores', 'placar']) {
      final list = view[key];
      if (list is! List) continue;
      view[key] = [
        for (final entry in list)
          if (entry is Map)
            {
              for (final field in entry.entries)
                field.key.toString(): field.value,
              'avatarId':
                  profiles[entry['jogadorId']]?['avatarId'] ?? humanAvatarId,
              'corId': profiles[entry['jogadorId']]?['corId'] ?? humanCorId,
              'estilo': profiles[entry['jogadorId']]?['estilo'] ?? '',
            }
          else
            entry,
      ];
    }
    return view;
  }
}
