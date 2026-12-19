/// Motor puro do jogo **Complete a frase**, no formato um contra um
/// (estilo Quiplash).
///
/// A partida é um programa de TV com quadros: a abertura é o clássico
/// completar a frase, a rodada 3 e a rodada final são a **tripla**
/// (três itens por resposta) e as demais rodadas sorteiam quadros
/// diferentes (uma palavra só, a pior desculpa, título de filme,
/// legenda, slogan absurdo, bilhete de geladeira, letra inventada,
/// personagem, polêmica leve…), sem repetir o mesmo quadro em
/// sequência quando dá. O **modo** da partida (`classico`, `polemica`,
/// `familia`, `relampago` ou `maratona`) é um preset de clima,
/// rodadas e tempos — ver [FraseConfig] para a regra de conflito com
/// os campos explícitos. O clima (`familia`, `misto` ou `polemica`)
/// filtra as polêmicas leves.
///
/// **Mecânica de cada rodada:** um quadro para todos e N prompts
/// sorteados dele (N = número de jogadores, 3–12; cerca de um terço
/// são prompts com nome, que citam um participante real da partida).
/// Cada jogador recebe exatamente 2 prompts para responder e cada
/// prompt vai para exatamente 2 jogadores, num ciclo embaralhado que
/// evita repetir os pares de oponentes da rodada anterior quando a
/// turma permite. Os confrontos são **secretos** durante a escrita:
/// ninguém sabe quem é o oponente nem quem mais tem a frase. A
/// votação é **um contra um, confronto por confronto** em ordem
/// embaralhada: votam todos menos os dois autores, as respostas são
/// anônimas e os autores só são revelados depois que o confronto
/// fecha. **Enviar trava:** resposta enviada (inclusive a pronta)
/// não se edita nem se troca — dá para alternar entre as duas
/// frases antes de enviar cada uma, e enviadas as duas a escrita
/// daquele jogador encerra na hora, sem confirmação extra. O voto,
/// esse sim, pode trocar enquanto a votação estiver aberta.
///
/// **Tempo só na hora de responder** (decisão do Cainã,
/// 2026-12-17): criação e escrita têm prazo; a apresentação do
/// confronto (frase → respostas) mantém um ritmo temporizado
/// curto, mas **votação, revelação (quem votou em quem + pontos) e
/// resultados/placar da rodada não avançam por tempo, nunca** — a
/// votação fecha quando todos os elegíveis conectados votarem, e
/// a revelação e os resultados só passam quando **todo mundo
/// conectado confirmar** para passar
/// ([CompleteFraseGame.confirmAdvance], ação `confirmar` na sala e
/// no solo; bots confirmam nos ritmos deles). Quem desconectou
/// nunca trava a turma, e o anfitrião mantém o avanço de
/// emergência ([CompleteFraseGame.forceAdvance], ação `avancar`),
/// que não é o fluxo normal.
///
/// Pontuação por confronto (configurável pelo anfitrião): por padrão
/// 100 por voto recebido e bônus de 50 para quem tiver mais votos no
/// confronto; empate com votos divide o bônus (metade arredondada
/// para cada um) e empate sem voto não rende bônus. Quem perde mas
/// recebeu votos pontua pelos votos. Na **rodada final** (partidas
/// com mais de uma rodada), se o dobro estiver ligado, tudo vale o
/// dobro. Quem não responde um prompt a tempo é substituído naquele
/// slot pelo **Robô da Mansão** (se ligado; desligado, o confronto
/// fica com uma resposta só, que vence por W.O. nos votos que
/// receber e só leva o bônus se receber pelo menos um voto), com
/// teto justo para ele não dominar: só a resposta dele mais votada
/// da rodada pontua, e mesmo assim só **metade** dos pontos.
///
/// Jogar de novo na mesma sala mantém a **série**: vitórias e pontos
/// somados entre partidas ficam no placar da série, e as frases das
/// partidas anteriores só voltam ao baralho depois das inéditas.
///
/// O motor não conhece rede nem relógio do sistema: quem chama passa o
/// instante atual (`now`) nas ações e em [CompleteFraseGame.tick], o
/// que deixa os testes determinísticos. A visão de cada jogador
/// ([CompleteFraseGame.viewFor]) nunca vaza oponentes na escrita nem
/// autores durante a votação.
///
/// Com [FraseConfig.criacaoFrases] ligada, antes da rodada 1 há a
/// fase de **criação**: cada jogador pode inventar uma frase/desafio
/// para um dos quadros planejados da partida (ou pular). A frase
/// criada entra de verdade na partida, numa rodada do quadro
/// escolhido, substituindo uma do banco — e o autor **não** responde
/// a própria frase (outras duas pessoas respondem, um contra um
/// mantido). Frases guardadas de partidas anteriores
/// (`frasesGuardadas` do construtor, categoria "Criada pela turma")
/// também entram no sorteio. Frase da turma não tem resposta pronta
/// específica: bots e Robô respondem pelos moldes do quadro.
///
/// As cenas explicativas (abertura, explicação do quadro) **pausam
/// o relógio** enquanto estiverem abertas em qualquer celular
/// ([CompleteFraseGame.setSceneOpen]): ler a explicação sem pressa
/// nunca come o tempo de escrever. O prazo só volta a correr
/// quando o último jogador toca para avançar. Votação, revelação e
/// resultados nem relógio têm: esperam voto/confirmação de todos.
library;

import 'dart:math';

import '../data/complete_frase_phrases.dart';
import '../data/frase_respostas.dart';

enum FrasePhase { criacao, escrita, votacao, resultados, fim }

/// Etapa cinematográfica de um confronto na votação (decisão do
/// Cainã, 2026-12-17): primeiro a **apresentação** com suspense
/// (a frase, depois a resposta de cada jogador com o nome dele, em
/// ritmo temporizado), depois a **votação** propriamente dita (sem
/// relógio: fecha quando todos os elegíveis votarem) e por fim a
/// **revelação**: quem votou em quem e os pontos, tudo exposto de
/// uma vez na visão para a tela animar a entrada dos avatares —
/// e a etapa **só passa quando todo mundo conectado confirmar**.
/// Nada fica escondido para ver depois: cada rodada mostra tudo,
/// na hora, e ninguém é atropelado pelo relógio vendo o resultado.
enum ConfrontoEtapa { apresentacao, votacao, revelacao }

/// Um modo de partida: preset coerente de clima, rodadas e tempos,
/// com nome e descrição curta para a tela de configurações e o guia.
class FraseModoInfo {
  const FraseModoInfo({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.clima,
    required this.rounds,
    required this.writeSeconds,
    required this.voteSeconds,
    required this.resultsSeconds,
  });

  /// Id estável do modo (`classico`, `polemica`, `familia`,
  /// `relampago` ou `maratona`): é o valor de [FraseConfig.modo].
  final String id;
  final String nome;
  final String descricao;

  /// Clima que o modo impõe à partida.
  final String clima;

  /// Rodadas e tempos base do preset (campos explícitos da
  /// configuração vencem estes valores; ver [FraseConfig]).
  final int rounds;
  final int writeSeconds;
  final int voteSeconds;
  final int resultsSeconds;

  /// Configuração pronta deste modo, sem nenhum ajuste do anfitrião.
  FraseConfig get preset => FraseConfig(modo: id);

  Map<String, Object?> toJson() => {
    'id': id,
    'nome': nome,
    'descricao': descricao,
    'clima': clima,
    'rodadas': rounds,
    'tempoEscrita': writeSeconds,
    'tempoVotacao': voteSeconds,
    'tempoResultados': resultsSeconds,
  };

  @override
  bool operator ==(Object other) => other is FraseModoInfo && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Configuração da partida, escolhida pelo anfitrião.
///
/// O **modo** ([modo]) é um preset de clima, rodadas e tempos
/// ([modos]): `classico` (5 rodadas, clima misto), `polemica` (clima
/// polêmico), `familia` (clima família, sem polêmicas), `relampago`
/// (3 rodadas e tempos curtos) e `maratona` (12 rodadas, passando
/// por todos os quadros).
///
/// **Regra de conflito** entre modo e campos explícitos: rodadas e
/// tempos informados explicitamente vencem o preset (o anfitrião
/// pode pegar o relâmpago e alongar a escrita, por exemplo), mas o
/// **clima é sempre o do modo** quando um modo válido é informado —
/// para mudar o clima, muda-se o modo. Campo não informado herda o
/// preset do modo. Sem modo informado (configuração ou JSON de
/// versões antigas, que só tinham clima), o modo é deduzido do
/// clima: `familia` → modo família, `polemica` → modo polêmica e
/// qualquer outro caso → clássico, sem mexer em rodadas/tempos
/// explícitos. Para trocar de modo aplicando o preset inteiro
/// (mantendo categorias, robô, dobro e pontos), use [comModo]; para
/// o preset puro, [presetDoModo] ou os presets nomeados
/// ([classico], [polemica], [familia], [relampago], [maratona]).
///
/// Além do modo, o anfitrião controla: [roboAtivo] (o Robô da Mansão
/// cobre quem não responde; desligado, quem não responde fica sem
/// resposta na votação), [rodadaFinalDobro] (a rodada final vale o
/// dobro), [pontosPorVoto] e [bonusMaisVotada] (pontuação; o dobro
/// da final multiplica o total da rodada, bônus incluído) e
/// [categorias] (filtro temático que convive com modo/clima: no
/// clima família nenhuma polêmica entra, mesmo escolhendo a
/// categoria das polêmicas; no polêmico, a preferência por polêmica
/// vale dentro das categorias escolhidas).
class FraseConfig {
  // Campos privados de propósito: `null` marca "não informado" e os
  // getters públicos resolvem preset do modo / padrão. Quem chama usa
  // os nomes públicos (rounds:, modo:, roboAtivo:…).
  const FraseConfig({
    this._rounds,
    this._writeSeconds,
    this._voteSeconds,
    this._resultsSeconds,
    this.categorias = const [],
    this._clima,
    this._modo,
    this._roboAtivo,
    this._rodadaFinalDobro,
    this._pontosPorVoto,
    this._bonusMaisVotada,
    this._criacaoFrases,
    this._creationSeconds,
  });

  // Valores como o anfitrião informou: `null` = não informou, e aí
  // vale o preset do modo (ou o padrão). É assim que campo explícito
  // vence o preset sem precisar de bandeiras extras.
  final int? _rounds;
  final int? _writeSeconds;
  final int? _voteSeconds;
  final int? _resultsSeconds;
  final String? _clima;
  final String? _modo;
  final bool? _roboAtivo;
  final bool? _rodadaFinalDobro;
  final int? _pontosPorVoto;
  final int? _bonusMaisVotada;
  final bool? _criacaoFrases;
  final int? _creationSeconds;

  static const String climaFamilia = 'familia';
  static const String climaMisto = 'misto';
  static const String climaPolemica = 'polemica';
  static const List<String> climas = [climaFamilia, climaMisto, climaPolemica];

  static const String modoClassico = 'classico';
  static const String modoPolemica = 'polemica';
  static const String modoFamilia = 'familia';
  static const String modoRelampago = 'relampago';
  static const String modoMaratona = 'maratona';

  /// Ids dos modos, na ordem de exibição.
  static const List<String> modoIds = [
    modoClassico,
    modoPolemica,
    modoFamilia,
    modoRelampago,
    modoMaratona,
  ];

  /// Catálogo de modos para a tela de configurações e o guia: id,
  /// nome, descrição curta e o preset (clima, rodadas e tempos).
  static const List<FraseModoInfo> modos = [
    FraseModoInfo(
      id: modoClassico,
      nome: 'Clássico',
      descricao:
          'O programa completo: 5 rodadas de quadros variados, clima '
          'misto e rodada final em dobro.',
      clima: climaMisto,
      rounds: 5,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
    FraseModoInfo(
      id: modoPolemica,
      nome: 'Polêmica',
      descricao:
          'Opiniões bobas e debatíveis em destaque, da abertura à '
          'rodada final.',
      clima: climaPolemica,
      rounds: 5,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
    FraseModoInfo(
      id: modoFamilia,
      nome: 'Família',
      descricao: 'Sem polêmicas: para jogar com todo mundo, de qualquer idade.',
      clima: climaFamilia,
      rounds: 5,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
    FraseModoInfo(
      id: modoRelampago,
      nome: 'Relâmpago',
      descricao:
          '3 rodadas rápidas, com metade do tempo para escrever e votar.',
      clima: climaMisto,
      rounds: 3,
      writeSeconds: 30,
      voteSeconds: 15,
      resultsSeconds: 8,
    ),
    FraseModoInfo(
      id: modoMaratona,
      nome: 'Maratona',
      descricao:
          '12 rodadas passando por todos os quadros do programa, sem '
          'pressa de acabar.',
      clima: climaMisto,
      rounds: 12,
      writeSeconds: 60,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
  ];

  /// Tetos jogáveis da pontuação configurável (o piso é 0: dá para
  /// jogar só pelo bônus, ou só pelos votos).
  static const int maxPontosPorVoto = 1000;
  static const int maxBonusMaisVotada = 1000;

  /// Preset puro de um modo (id inválido cai no clássico), já
  /// sanitizado, pronto para a tela aplicar e depois ajustar.
  static FraseConfig presetDoModo(String modo) =>
      FraseConfig(modo: modo).sanitized();

  /// Descrição de um modo pelo id, ou `null` se o id não existe.
  static FraseModoInfo? infoDoModo(String modo) {
    final id = modo.trim().toLowerCase();
    for (final info in modos) {
      if (info.id == id) return info;
    }
    return null;
  }

  /// Partida curta e ágil (3 rodadas, modo clássico).
  static const FraseConfig rapida = FraseConfig(
    modo: modoClassico,
    rounds: 3,
    writeSeconds: 45,
    voteSeconds: 20,
    resultsSeconds: 12,
  );

  /// Modo clássico: 5 rodadas, clima misto, final em dobro.
  static const FraseConfig classico = FraseConfig(modo: modoClassico);

  /// Partida padrão (a mesma do modo clássico).
  static const FraseConfig classica = classico;

  /// Partida longa para a turma que não quer parar (8 rodadas com
  /// tempos folgados, modo clássico).
  static const FraseConfig longa = FraseConfig(
    modo: modoClassico,
    rounds: 8,
    writeSeconds: 75,
    voteSeconds: 40,
    resultsSeconds: 20,
  );

  /// Modo família: nenhuma polêmica, para jogar com todo mundo.
  static const FraseConfig familia = FraseConfig(modo: modoFamilia);

  /// Modo polêmica: opiniões bobas e debatíveis em destaque.
  static const FraseConfig polemica = FraseConfig(modo: modoPolemica);

  /// Modo relâmpago: 3 rodadas e tempos curtos.
  static const FraseConfig relampago = FraseConfig(modo: modoRelampago);

  /// Modo maratona: 12 rodadas, todos os quadros do programa.
  static const FraseConfig maratona = FraseConfig(modo: modoMaratona);

  /// Categorias sorteáveis; vazio = todas as do banco. Categorias que
  /// não existem no banco são ignoradas (e se nenhuma sobrar, vale tudo).
  final List<String> categorias;

  /// Modo informado e válido, ou `null` se não veio modo (ou veio um
  /// id desconhecido, que é tratado como não informado).
  String? get _modoExplicito {
    final id = _modo?.trim().toLowerCase();
    return modoIds.contains(id) ? id : null;
  }

  /// Clima informado e válido, ou `null`.
  String? get _climaExplicito {
    final id = _clima?.trim().toLowerCase();
    return climas.contains(id) ? id : null;
  }

  /// Modo da partida. Sem modo informado, é deduzido do clima
  /// (compatibilidade com configurações antigas); sem nenhum dos
  /// dois, é o clássico.
  String get modo =>
      _modoExplicito ??
      switch (_climaExplicito) {
        climaFamilia => modoFamilia,
        climaPolemica => modoPolemica,
        _ => modoClassico,
      };

  /// Nome, descrição e preset do modo desta configuração.
  FraseModoInfo get infoModo => modos.firstWhere((info) => info.id == modo);

  /// Clima da partida: com modo informado, é sempre o clima do modo;
  /// sem modo, vale o clima informado (ou o do modo deduzido).
  String get clima => _modoExplicito != null
      ? infoModo.clima
      : (_climaExplicito ?? infoModo.clima);

  /// Rodadas da partida (explícito vence o preset do modo).
  int get rounds => _rounds ?? infoModo.rounds;

  /// Tempo base de escrita, em segundos (cada quadro aplica o seu
  /// fator sobre ele).
  int get writeSeconds => _writeSeconds ?? infoModo.writeSeconds;

  /// Tempo base de votação, em segundos. **Não é mais prazo de
  /// votação** (votação não tem relógio desde 2026-12-17): o campo
  /// fica por compatibilidade de configuração/JSON e como
  /// referência de ritmo (apresentação instantânea quando zerado;
  /// ritmo dos bots no solo). Ver [CompleteFraseGame.voteDurationSeconds].
  int get voteSeconds => _voteSeconds ?? infoModo.voteSeconds;

  /// Tempo base de resultados, em segundos. **Não avança mais
  /// nada**: resultados/placar só passam com a confirmação de
  /// todos os conectados. Campo mantido por compatibilidade.
  int get resultsSeconds => _resultsSeconds ?? infoModo.resultsSeconds;

  /// O Robô da Mansão cobre quem não responde a tempo. Desligado,
  /// quem não responde fica sem resposta na votação e no placar.
  bool get roboAtivo => _roboAtivo ?? true;

  /// A rodada final vale o dobro (em partidas com mais de uma
  /// rodada). Desligado, a final pontua como qualquer rodada.
  bool get rodadaFinalDobro => _rodadaFinalDobro ?? true;

  /// Pontos por voto recebido.
  int get pontosPorVoto => _pontosPorVoto ?? 100;

  /// Bônus da(s) resposta(s) mais votada(s) da rodada.
  int get bonusMaisVotada => _bonusMaisVotada ?? 50;

  /// Fase de criação antes da rodada 1: cada jogador pode inventar
  /// uma frase para um quadro da partida (ou pular). No motor o
  /// padrão é **desligada** (compatibilidade); o adaptador da sala e
  /// a sessão solo ligam por padrão quando o anfitrião não informou
  /// nada — ver [criacaoFrasesInformada].
  bool get criacaoFrases => _criacaoFrases ?? false;

  /// O anfitrião informou explicitamente se quer a criação (ligada
  /// ou desligada). Quem monta a partida por cima do motor usa isto
  /// para aplicar o próprio padrão sem atropelar a escolha dele.
  bool get criacaoFrasesInformada => _criacaoFrases != null;

  /// Tempo da fase de criação, em segundos (padrão 90; o relógio
  /// pausa com cena explicativa aberta, como nas outras fases).
  int get creationSeconds => _creationSeconds ?? 90;

  /// Cópia com ajustes. Campo não passado mantém o que foi
  /// informado (inclusive "não informado", que segue herdando do
  /// modo). Atenção: com modo informado, passar [clima] não muda o
  /// clima — quem manda é o modo; use [comModo] para trocar de modo
  /// e de clima juntos.
  FraseConfig copyWith({
    String? modo,
    int? rounds,
    int? writeSeconds,
    int? voteSeconds,
    int? resultsSeconds,
    List<String>? categorias,
    String? clima,
    bool? roboAtivo,
    bool? rodadaFinalDobro,
    int? pontosPorVoto,
    int? bonusMaisVotada,
    bool? criacaoFrases,
    int? creationSeconds,
  }) => FraseConfig(
    modo: modo ?? _modo,
    rounds: rounds ?? _rounds,
    writeSeconds: writeSeconds ?? _writeSeconds,
    voteSeconds: voteSeconds ?? _voteSeconds,
    resultsSeconds: resultsSeconds ?? _resultsSeconds,
    categorias: categorias ?? this.categorias,
    clima: clima ?? _clima,
    roboAtivo: roboAtivo ?? _roboAtivo,
    rodadaFinalDobro: rodadaFinalDobro ?? _rodadaFinalDobro,
    pontosPorVoto: pontosPorVoto ?? _pontosPorVoto,
    bonusMaisVotada: bonusMaisVotada ?? _bonusMaisVotada,
    criacaoFrases: criacaoFrases ?? _criacaoFrases,
    creationSeconds: creationSeconds ?? _creationSeconds,
  );

  /// Troca de modo aplicando o preset inteiro do novo modo (clima,
  /// rodadas e tempos), mantendo os ajustes do anfitrião que não são
  /// do preset: categorias, robô, dobro da final e pontuação.
  FraseConfig comModo(String novoModo) => FraseConfig(
    modo: novoModo,
    categorias: categorias,
    roboAtivo: roboAtivo,
    rodadaFinalDobro: rodadaFinalDobro,
    pontosPorVoto: pontosPorVoto,
    bonusMaisVotada: bonusMaisVotada,
    criacaoFrases: _criacaoFrases,
    creationSeconds: _creationSeconds,
  );

  /// Versão segura da configuração: valores fora do razoável (vindos de
  /// JSON antigo ou de uma tela nova) são presos a limites jogáveis em
  /// vez de quebrarem a partida. Tempos zerados continuam permitidos
  /// (fase encerra na hora), mas nunca negativos. O resultado vem com
  /// todos os campos explícitos e resolvidos (modo e clima inclusos).
  FraseConfig sanitized() => FraseConfig(
    modo: modo,
    rounds: rounds.clamp(1, 20),
    writeSeconds: writeSeconds.clamp(0, 300),
    voteSeconds: voteSeconds.clamp(0, 300),
    resultsSeconds: resultsSeconds.clamp(0, 180),
    categorias: [
      for (final categoria in categorias.map((c) => c.trim()).toSet())
        if (categoria.isNotEmpty) categoria,
    ],
    clima: clima,
    roboAtivo: roboAtivo,
    rodadaFinalDobro: rodadaFinalDobro,
    pontosPorVoto: pontosPorVoto.clamp(0, maxPontosPorVoto),
    bonusMaisVotada: bonusMaisVotada.clamp(0, maxBonusMaisVotada),
    criacaoFrases: criacaoFrases,
    creationSeconds: creationSeconds.clamp(0, 300),
  );

  Map<String, Object?> toJson() => {
    'modo': modo,
    'rounds': rounds,
    'writeSeconds': writeSeconds,
    'voteSeconds': voteSeconds,
    'resultsSeconds': resultsSeconds,
    'categorias': categorias,
    'clima': clima,
    'roboAtivo': roboAtivo,
    'rodadaFinalDobro': rodadaFinalDobro,
    'pontosPorVoto': pontosPorVoto,
    'bonusMaisVotada': bonusMaisVotada,
    'criacaoFrases': criacaoFrases,
    'creationSeconds': creationSeconds,
  };

  /// Lê a configuração de JSON. Campos ausentes (JSON de versões
  /// antigas, sem modo/robô/pontuação) valem como "não informado":
  /// herdam o preset do modo deduzido do clima, ou os padrões.
  factory FraseConfig.fromJson(Map<String, Object?> json) => FraseConfig(
    modo: json['modo'] is String ? json['modo'] as String : null,
    rounds: _asInt(json['rounds']),
    writeSeconds: _asInt(json['writeSeconds']),
    voteSeconds: _asInt(json['voteSeconds']),
    resultsSeconds: _asInt(json['resultsSeconds']),
    categorias: [
      for (final categoria in (json['categorias'] as List? ?? const []))
        if (categoria is String) categoria,
    ],
    clima: json['clima'] is String ? json['clima'] as String : null,
    roboAtivo: json['roboAtivo'] is bool ? json['roboAtivo'] as bool : null,
    rodadaFinalDobro: json['rodadaFinalDobro'] is bool
        ? json['rodadaFinalDobro'] as bool
        : null,
    pontosPorVoto: _asInt(json['pontosPorVoto']),
    bonusMaisVotada: _asInt(json['bonusMaisVotada']),
    criacaoFrases: json['criacaoFrases'] is bool
        ? json['criacaoFrases'] as bool
        : null,
    creationSeconds: _asInt(json['creationSeconds']),
  );

  @override
  bool operator ==(Object other) =>
      other is FraseConfig &&
      other.modo == modo &&
      other.rounds == rounds &&
      other.writeSeconds == writeSeconds &&
      other.voteSeconds == voteSeconds &&
      other.resultsSeconds == resultsSeconds &&
      other.clima == clima &&
      other.roboAtivo == roboAtivo &&
      other.rodadaFinalDobro == rodadaFinalDobro &&
      other.pontosPorVoto == pontosPorVoto &&
      other.bonusMaisVotada == bonusMaisVotada &&
      other.criacaoFrases == criacaoFrases &&
      other.creationSeconds == creationSeconds &&
      other.categorias.length == categorias.length &&
      other.categorias.every(categorias.contains);

  @override
  int get hashCode => Object.hash(
    modo,
    rounds,
    writeSeconds,
    voteSeconds,
    resultsSeconds,
    clima,
    roboAtivo,
    rodadaFinalDobro,
    pontosPorVoto,
    bonusMaisVotada,
    criacaoFrases,
    creationSeconds,
    Object.hashAllUnordered(categorias),
  );
}

/// JSON de rede pode trazer `5.0` onde esperamos `5`: aceita os dois.
int? _asInt(Object? value) => value is num ? value.toInt() : null;

class FrasePlayer {
  FrasePlayer({required this.id, required this.name, this.score = 0});

  final String id;
  final String name;

  /// Pontos na partida atual.
  int score;

  /// Desconectado não trava a fase: os conectados fecham sem ele e,
  /// se o robô estiver ligado, o Robô da Mansão cobre a resposta que
  /// faltar.
  bool connected = true;

  /// Série (jogar de novo na mesma sala): vitórias e pontos somados
  /// das partidas já encerradas.
  int seriesWins = 0;
  int seriesScore = 0;
}

/// Uma resposta de um confronto da rodada atual.
class FraseAnswer {
  FraseAnswer({
    required this.id,
    required this.authorId,
    required this.ownerId,
    required this.desafioId,
    required this.text,
    this.pronta = false,
  });

  final String id;

  /// Id do jogador que escreveu, ou [CompleteFraseGame.robotId] quando
  /// o Robô da Mansão cobriu o slot de quem não respondeu.
  final String authorId;

  /// Dono do slot no confronto (o jogador sorteado para aquela frase),
  /// mesmo quando quem escreveu foi o robô. É o dono que não vota no
  /// próprio confronto.
  final String ownerId;

  /// Desafio (confronto) a que esta resposta pertence.
  final String desafioId;
  final String text;

  /// Veio do botão de resposta pronta (escrita para esta frase):
  /// vale metade dos pontos, para destravar sem virar atalho.
  final bool pronta;

  /// Ids de quem votou nesta resposta.
  final Set<String> votes = {};

  /// Pontos brutos do confronto (votos + bônus, já com o dobro da
  /// final), calculados quando o confronto fecha. Para o robô, é o
  /// valor antes do teto (só a melhor resposta dele soma, pela metade).
  int grossPoints = 0;

  /// Pontos que de fato somam no placar. Para jogadores, é o bruto;
  /// para o robô, só é definido nos resultados, quando o teto da
  /// rodada é aplicado (antes disso, mostra o bruto provisório).
  int pointsEarned = 0;

  /// Ganhou (parte do) bônus de vencedora do confronto.
  bool wonBonus = false;

  /// Só para respostas do robô: `true` se foi a resposta dele que somou
  /// pontos na rodada (a mais votada entre as do robô, valendo metade).
  bool scoredForRobot = false;

  bool get isRobot => authorId == CompleteFraseGame.robotId;
}

/// Um desafio da rodada: um prompt sorteado para exatamente dois
/// jogadores, que se enfrentam um contra um na votação. Durante a
/// escrita, nenhum dos dois sabe quem é o oponente.
class _Desafio {
  _Desafio({
    required this.id,
    required this.promptIndex,
    required this.textoOriginal,
    required this.frase,
    required this.categoria,
    required this.formato,
    required this.polemica,
    required this.comNome,
    required this.nomeCitado,
    required this.autorIds,
    this.criadaPorId,
    this.daTurma = false,
  });

  final String id;

  /// Índice no banco de prompts (para o anti-repetição); -1 se veio de
  /// JSON antigo sem banco correspondente.
  final int promptIndex;

  /// Texto do banco, com o marcador `{nome}` se houver.
  final String textoOriginal;

  /// Frase exibida aos dois autores, já com `{nome}` substituído pelo
  /// nome sorteado (a mesma para os dois).
  final String frase;
  final String categoria;
  final String formato;
  final bool polemica;
  final bool comNome;

  /// Nome de participante citado na frase, se o prompt é com nome.
  final String? nomeCitado;

  /// Os dois jogadores sorteados para este prompt (ordem do ciclo).
  final List<String> autorIds;

  /// Quem inventou esta frase na fase de criação, se ela é criada
  /// desta partida. O autor nunca está em [autorIds] (não responde a
  /// própria frase) e a identidade dele só aparece na revelação.
  final String? criadaPorId;

  /// Frase da turma: criada nesta partida ou guardada de uma
  /// anterior. Não tem banco de respostas específicas, então não há
  /// resposta pronta para ela.
  final bool daTurma;

  /// Respostas enviadas na escrita, por dono do slot.
  final Map<String, String> submitted = {};

  /// Donos de slot que usaram o botão de resposta pronta neste
  /// desafio (a resposta deles vale metade dos pontos).
  final Set<String> submittedPronta = {};

  /// Respostas do confronto (0, 1 ou 2), montadas ao abrir a votação.
  List<FraseAnswer> answers = [];

  /// Ordem de exibição das respostas na votação (embaralhada uma vez
  /// por confronto, igual para todos os votantes).
  List<String> displayOrder = [];

  /// Confronto já votado e revelado.
  bool fechado = false;

  bool get empate =>
      answers.length == 2 && answers[0].votes.length == answers[1].votes.length;

  List<FraseAnswer> get displayAnswers => [
    for (final id in displayOrder)
      for (final answer in answers)
        if (answer.id == id) answer,
  ];
}

/// Uma frase inventada por um jogador na fase de criação desta
/// partida, já validada e agendada para uma rodada do quadro
/// escolhido. É o que a sessão solo expõe e o que a sala usa para o
/// anfitrião guardar a frase no aparelho dele.
class FraseCriadaPartida {
  const FraseCriadaPartida({
    required this.autorId,
    required this.texto,
    required this.quadroId,
  });

  /// Id do jogador que inventou a frase (ele não a responde).
  final String autorId;
  final String texto;

  /// Quadro ([FraseFormato.id]) escolhido pelo autor.
  final String quadroId;

  Map<String, Object?> toJson() => {
    'autorId': autorId,
    'texto': texto,
    'quadroId': quadroId,
  };

  @override
  bool operator ==(Object other) =>
      other is FraseCriadaPartida &&
      other.autorId == autorId &&
      other.texto == texto &&
      other.quadroId == quadroId;

  @override
  int get hashCode => Object.hash(autorId, texto, quadroId);
}

/// Um prompt já escolhido para a rodada, venha ele do banco, da
/// criação desta partida ou das frases guardadas.
class _PromptSpec {
  const _PromptSpec({
    required this.textoOriginal,
    required this.categoria,
    required this.formato,
    required this.polemica,
    required this.comNome,
    required this.promptIndex,
    this.criadaPorId,
    this.daTurma = false,
  });

  final String textoOriginal;
  final String categoria;
  final String formato;
  final bool polemica;
  final bool comNome;
  final int promptIndex;
  final String? criadaPorId;
  final bool daTurma;
}

class CompleteFraseGame {
  CompleteFraseGame({
    required List<({String id, String name})> players,
    required this.hostId,
    FraseConfig config = const FraseConfig(),
    Random? random,
    List<FrasePrompt>? prompts,
    List<String>? robotAnswers,
    List<FrasePrompt> frasesGuardadas = const [],
  }) : config = config.sanitized(),
       _random = random ?? Random(),
       _prompts = prompts ?? frasePrompts,
       _customPrompts = prompts != null,
       _robotAnswers = robotAnswers ?? roboRespostas,
       _customRobotAnswers = robotAnswers != null,
       players = [
         for (final p in players)
           FrasePlayer(id: p.id.trim(), name: p.name.trim()),
       ] {
    registrarFrasesGuardadas(frasesGuardadas);
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError(
        'REMATE precisa de $minPlayers a $maxPlayers jogadores.',
      );
    }
    final ids = <String>{};
    for (final player in this.players) {
      if (player.id.isEmpty || !ids.add(player.id)) {
        throw ArgumentError('Jogadores precisam de ids únicos e não vazios.');
      }
      if (player.name.isEmpty || player.name.length > 24) {
        throw ArgumentError('Nome de jogador precisa de 1 a 24 caracteres.');
      }
    }
    if (!ids.contains(hostId)) {
      throw ArgumentError('O anfitrião precisa estar entre os jogadores.');
    }
    if (_prompts.isEmpty || _robotAnswers.isEmpty) {
      throw ArgumentError('Banco de frases e respostas do robô são exigidos.');
    }
  }

  static const int minPlayers = 3;
  static const int maxPlayers = 12;
  static const String robotId = 'robo';
  static const String robotName = 'Robô da Mansão';

  /// Pontuação padrão (a da partida é [FraseConfig.pontosPorVoto] e
  /// [FraseConfig.bonusMaisVotada], configuráveis pelo anfitrião).
  static const int pointsPerVote = 100;
  static const int winnerBonus = 50;
  static const int maxAnswerLength = 90;

  /// Limite de caracteres de uma frase criada por jogador (ou
  /// guardada de partida anterior).
  static const int maxCreatedPromptLength = 140;

  /// Categoria exibida nas frases criadas pela turma.
  static const String categoriaCriada = 'Criada pela turma';

  /// Desafios que cada jogador responde por rodada (e autores por
  /// prompt): o coração do um contra um.
  static const int desafiosPorJogador = 2;

  final String hostId;
  final FraseConfig config;
  final List<FrasePlayer> players;
  final Random _random;
  final List<FrasePrompt> _prompts;

  /// Banco customizado injetado (testes): sem o filtro de respostas
  /// específicas, que só vale para o banco oficial.
  final bool _customPrompts;
  final List<String> _robotAnswers;
  final bool _customRobotAnswers;

  FrasePhase phase = FrasePhase.escrita;

  /// Rodada atual, começando em 1.
  int round = 1;

  /// Número da partida na série (1 na primeira, 2 na revanche…).
  int matchNumber = 1;

  int robotScore = 0;
  int robotSeriesWins = 0;
  int robotSeriesScore = 0;

  /// Estatística da partida para as missões do dia (integração
  /// 4.4.0): quantas respostas próprias cada jogador enviou e quem
  /// usou o botão de resposta pronta. É dado do próprio jogador —
  /// a visão só expõe o dele (`minhaEstatistica`), nunca o dos
  /// outros, então o anonimato dos confrontos não muda.
  final Map<String, int> _respostasProprias = {};
  final Set<String> _usaramPronta = {};

  String? _roundFormatId;

  /// Os N desafios (confrontos) da rodada, um por prompt sorteado.
  List<_Desafio> _desafios = [];

  /// Ordem embaralhada em que os confrontos com resposta são votados
  /// (índices em [_desafios]); confronto sem nenhuma resposta (robô
  /// desligado e os dois autores ausentes) não entra na sequência.
  List<int> _confrontoOrder = [];

  /// Posição atual na sequência de confrontos da votação.
  int _confrontoCursor = 0;

  /// Etapa cinematográfica do confronto atual e o passo dentro dela
  /// (apresentação: 0 = a frase, 1 = primeira resposta, 2 = segunda
  /// resposta; revelação: votos já mostrados).
  ConfrontoEtapa _etapa = ConfrontoEtapa.apresentacao;
  int _etapaPasso = 0;

  /// Ordem (embaralhada) em que os votos entram na revelação, para
  /// a tela animar a entrada um a um. No motor a revelação nasce
  /// completa (todos os votos e os pontos expostos) e espera a
  /// confirmação de todos — nada avança por tempo aqui.
  List<String> _revelacaoOrdem = [];
  int _votosRevelados = 0;
  bool _pontosRevelados = false;

  /// Quem já confirmou para passar da etapa atual de confirmação
  /// (revelação do confronto ou resultados da rodada). Zera ao
  /// entrar em cada etapa; desconectado não entra na conta, então
  /// nunca trava a mesa. Ver [confirmAdvance].
  final Set<String> _confirmacoes = {};

  /// Respostas específicas já usadas na partida (pronta, robô),
  /// por texto do prompt, para não repetir a mesma graça.
  final Map<String, Set<String>> _usedSpecificAnswers = {};

  /// Último confronto fechado e revelado na rodada, se houver.
  int? _ultimoConfrontoIndex;

  DateTime? _deadline;

  /// Jogadores com uma cena explicativa aberta agora. Enquanto houver
  /// alguém lendo, o relógio da fase fica pausado em [_pausedAt] e o
  /// prazo é deslocado na retomada, sem punir a leitura. Vale em todas
  /// as fases, inclusive entre confrontos da votação.
  final Set<String> _sceneReaders = {};
  DateTime? _pausedAt;

  /// Baralho de quadros das rodadas sorteadas, embaralhado e sem
  /// repetir o mesmo quadro em sequência enquanto houver alternativa.
  List<String> _formatDeck = [];
  String? _lastFormatId;

  /// Pares de oponentes da rodada anterior (chave "idA|idB" ordenada),
  /// para o pareamento da próxima rodada evitar repetir os mesmos
  /// confrontos quando o tamanho da turma permite.
  Set<String> _lastOpponentPairs = {};

  /// Prompts já usados na série: só voltam depois dos inéditos, para a
  /// revanche não repetir o jogo.
  final Set<int> _usedPromptIndexes = {};

  /// Respostas de robô embaralhadas por quadro, sem repetição enquanto der.
  final Map<String, List<int>> _robotDecks = {};
  final Map<String, int> _robotDeckIndexes = {};

  /// Pontos da rodada por jogador (preenchido nos resultados).
  final Map<String, int> _roundPoints = {};
  int _robotRoundPoints = 0;
  bool _scoresApplied = false;

  bool _started = false;
  bool _seriesRecorded = false;

  /// Frases guardadas de partidas anteriores (categoria "Criada pela
  /// turma"), somadas ao banco no sorteio. Sem repetição na partida
  /// e sem resposta pronta específica.
  final List<FrasePrompt> _frasesGuardadas = [];

  /// Chaves (texto normalizado + quadro) das guardadas já usadas
  /// nesta partida.
  final Set<String> _guardadasUsadas = {};

  /// Quadros de cada rodada, planejados no começo da partida quando
  /// a criação está ligada (é deles que o jogador escolhe o quadro
  /// da frase dele). `null` sem criação: o quadro segue sorteado
  /// rodada a rodada, como sempre.
  List<String>? _plannedFormats;

  /// Decisões da fase de criação por jogador: chave presente =
  /// decidiu; valor `null` = pulou, valor = a frase criada dele.
  final Map<String, FraseCriadaPartida?> _criacaoDecisoes = {};

  /// Frases criadas agendadas por rodada (1-based), montado quando a
  /// criação fecha: cada uma entra na primeira rodada do quadro
  /// escolhido, substituindo uma frase do banco.
  final Map<int, List<FraseCriadaPartida>> _criadasAgendadas = {};

  /// Primeiro prompt da rodada (compatibilidade: a rodada agora tem N
  /// prompts; para os do jogador, ver `meusDesafios` na visão).
  FrasePrompt get currentPrompt {
    if (_desafios.isEmpty) return _prompts.first;
    final desafio = _desafios.first;
    return FrasePrompt(
      desafio.textoOriginal,
      desafio.categoria,
      formato: desafio.formato,
      polemica: desafio.polemica,
      comNome: desafio.comNome,
    );
  }

  /// Textos originais dos prompts da rodada (para o histórico
  /// anti-reprise do modo solo).
  List<String> get roundPromptTexts => [
    for (final desafio in _desafios) desafio.textoOriginal,
  ];

  bool get isStarted => _started;
  bool get isFinished => phase == FrasePhase.fim;

  /// Tempo da fase de criação, em segundos.
  int get creationDurationSeconds => config.creationSeconds;

  /// Quadros planejados da partida, rodada a rodada (só com a
  /// criação ligada; sem ela, lista vazia).
  List<String> get formatosPlanejados =>
      List.unmodifiable(_plannedFormats ?? const []);

  /// Quadros entre os quais o jogador escolhe na criação: os
  /// planejados da partida, sem duplicar, na ordem em que aparecem.
  List<FraseFormato> get quadrosPlanejados {
    final vistos = <String>{};
    return [
      for (final id in _plannedFormats ?? const <String>[])
        if (vistos.add(id)) formatoPorId(id),
    ];
  }

  /// Frases criadas nesta partida (as decisões vigentes na criação;
  /// depois que ela fecha, as que foram agendadas).
  List<FraseCriadaPartida> get frasesCriadas =>
      List.unmodifiable(_criacaoDecisoes.values.nonNulls);

  /// Frases guardadas que estão no banco desta partida.
  List<FrasePrompt> get frasesGuardadas => List.unmodifiable(_frasesGuardadas);

  static String _chaveGuardada(String texto, String formato) =>
      '${_normalizeForCompare(texto)}|$formato';

  /// Soma frases guardadas ao banco (dedupe por texto normalizado +
  /// quadro; texto vazio/longo demais ou quadro desconhecido ficam
  /// de fora). Vale para as próximas rodadas e partidas: uma frase
  /// criada agora e registrada aqui não se repete na partida atual
  /// (ela já entra como criada) e volta ao sorteio no jogar de novo.
  void registrarFrasesGuardadas(List<FrasePrompt> frases) {
    final quadrosValidos = {for (final f in fraseFormatos) f.id};
    final chaves = {
      for (final f in _frasesGuardadas) _chaveGuardada(f.texto, f.formato),
    };
    for (final frase in frases) {
      final texto = frase.texto.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (texto.isEmpty || texto.length > maxCreatedPromptLength) continue;
      if (!quadrosValidos.contains(frase.formato)) continue;
      if (!chaves.add(_chaveGuardada(texto, frase.formato))) continue;
      _frasesGuardadas.add(
        FrasePrompt(texto, categoriaCriada, formato: frase.formato),
      );
    }
  }

  /// Quadro da rodada atual (regra, tempo e limite próprios).
  FraseFormato get currentFormat => formatoPorId(_roundFormatId ?? 'completar');

  /// Limite de caracteres de cada item da resposta neste quadro.
  int get answerLimit => currentFormat.limiteCaracteres;

  /// Quantos itens a resposta tem neste quadro (3 na tripla, 1 nos
  /// demais), separados por quebra de linha.
  int get answerItems => currentFormat.itens;

  /// Categorias de fato sorteáveis nesta partida, já cruzando a
  /// escolha do anfitrião com o clima do modo: no clima família, uma
  /// categoria só de polêmicas não entra (o clima manda mais que a
  /// categoria), e se nenhuma escolhida sobrar, valem todas as
  /// sorteáveis no clima.
  List<String> get categoriasAtivas {
    final sorteaveis = {
      for (final prompt in _prompts)
        if (config.clima != FraseConfig.climaFamilia || !prompt.polemica)
          prompt.categoria,
    };
    final escolhidas = config.categorias.where(sorteaveis.contains).toList();
    return escolhidas.isEmpty ? sorteaveis.toList() : escolhidas;
  }

  /// Última rodada da partida (com ou sem dobro).
  bool get isLastRound => round >= config.rounds;

  /// Rodada final de uma partida com mais de uma rodada (a tripla de
  /// encerramento; o dobro depende de [FraseConfig.rodadaFinalDobro]).
  bool get isFinalRound => config.rounds > 1 && isLastRound;

  /// Multiplicador de pontos da rodada atual: 2 na final com o dobro
  /// ligado, 1 nas demais (e na final com o dobro desligado).
  int get pointsMultiplier => isFinalRound && config.rodadaFinalDobro ? 2 : 1;

  /// Tempo real de escrita: tempo base × fator do quadro × 1,5 (são
  /// duas respostas por jogador), arredondado.
  int get writeDurationSeconds =>
      (config.writeSeconds * currentFormat.fatorEscrita * 1.5).round();

  /// Referência histórica de ritmo da votação: tempo base × fator
  /// do quadro, com mínimo de 10s. **Não é prazo**: a votação não
  /// tem relógio e fecha quando todos os elegíveis conectados
  /// votarem (ou na emergência do anfitrião). O valor segue exposto
  /// por compatibilidade (configuração, guia e ritmo dos bots).
  int get voteDurationSeconds {
    if (config.voteSeconds <= 0) return 0;
    return max(10, (config.voteSeconds * currentFormat.fatorVotacao).round());
  }

  /// Referência histórica dos resultados. **Não é prazo**: o
  /// placar da rodada só passa com a confirmação de todos os
  /// conectados (ou na emergência do anfitrião).
  int get resultsDurationSeconds =>
      config.resultsSeconds +
      (players.length > 4 ? min(16, (players.length - 4) * 2) : 0);

  /// Confrontos votáveis da rodada (com pelo menos uma resposta).
  int get confrontosTotal => _confrontoOrder.length;

  /// Índice 1-based do confronto em votação; 0 na escrita e o total
  /// nos resultados/fim.
  int get confrontoIndice => switch (phase) {
    FrasePhase.criacao => 0,
    FrasePhase.escrita => 0,
    FrasePhase.votacao => min(_confrontoCursor + 1, confrontosTotal),
    FrasePhase.resultados || FrasePhase.fim => confrontosTotal,
  };

  /// Etapa cinematográfica do confronto atual (apresentação,
  /// votação ou revelação); fora da votação, apresentação.
  ConfrontoEtapa get confrontoEtapa => _etapa;

  /// Passo dentro da etapa: na apresentação, 0 = frase, 1 = primeira
  /// resposta, 2 = segunda resposta; na revelação, votos mostrados.
  int get confrontoPasso => _etapaPasso;

  /// Duração de cada passo da apresentação do confronto — o único
  /// ritmo temporizado da votação. Com o tempo de votação zerado
  /// (testes/ritmo instantâneo), a apresentação é instantânea e o
  /// tick atravessa os passos até abrir a votação (que aí espera
  /// os votos, sem relógio).
  Duration get _apresentacaoPassoDuration =>
      config.voteSeconds <= 0 ? Duration.zero : const Duration(seconds: 3);

  /// A etapa atual espera a confirmação de todos os conectados
  /// para passar: revelação do confronto (votos + pontos em cena)
  /// ou resultados/placar da rodada. Fora dessas etapas, `false`.
  bool get aguardandoConfirmacao =>
      phase == FrasePhase.resultados ||
      (phase == FrasePhase.votacao && _etapa == ConfrontoEtapa.revelacao);

  /// Contexto da confirmação pendente (`revelacao` ou
  /// `resultados`), ou `null` fora de etapa de confirmação.
  String? get contextoConfirmacao => !aguardandoConfirmacao
      ? null
      : phase == FrasePhase.resultados
      ? 'resultados'
      : 'revelacao';

  /// Ids de quem já confirmou para passar (ordem da sala).
  List<String> get confirmados => [
    for (final player in players)
      if (_confirmacoes.contains(player.id)) player.id,
  ];

  /// Este jogador já confirmou para passar da etapa atual?
  bool confirmou(String playerId) => _confirmacoes.contains(playerId);

  /// Todos os **conectados** já confirmaram. Desconectado não
  /// trava; se ninguém está conectado, ninguém avança a mesa (só a
  /// emergência do anfitrião ou uma reconexão).
  bool get _todosConfirmaram {
    final connected = _connectedPlayers;
    return connected.isNotEmpty &&
        connected.every((p) => _confirmacoes.contains(p.id));
  }

  _Desafio? get _currentConfronto {
    if (phase != FrasePhase.votacao) return null;
    if (_confrontoCursor < 0 || _confrontoCursor >= _confrontoOrder.length) {
      return null;
    }
    return _desafios[_confrontoOrder[_confrontoCursor]];
  }

  FrasePlayer? playerById(String id) {
    for (final player in players) {
      if (player.id == id) return player;
    }
    return null;
  }

  String authorName(String authorId) =>
      authorId == robotId ? robotName : (playerById(authorId)?.name ?? '?');

  /// Começa uma série nova (partida 1, placar da série zerado).
  void start(DateTime now) {
    matchNumber = 1;
    robotSeriesWins = 0;
    robotSeriesScore = 0;
    for (final player in players) {
      player.seriesWins = 0;
      player.seriesScore = 0;
    }
    _usedPromptIndexes.clear();
    _lastOpponentPairs = {};
    _beginMatch(now);
  }

  /// Jogar de novo na mesma sala: se a partida anterior terminou, ela
  /// entra para a série (vitórias e pontos somados) antes de zerar o
  /// placar; as frases dela ficam para o fim do baralho. Chamar no
  /// meio de uma partida abandona a partida sem registrar na série.
  void restart(DateTime now) {
    if (_started && isFinished && !_seriesRecorded) {
      final winners = winnerIds.toSet();
      for (final player in players) {
        player.seriesScore += player.score;
        if (winners.contains(player.id)) player.seriesWins++;
      }
      robotSeriesScore += robotScore;
      if (winners.contains(robotId)) robotSeriesWins++;
      _seriesRecorded = true;
    }
    if (_started) matchNumber++;
    _beginMatch(now);
  }

  void _beginMatch(DateTime now) {
    _started = true;
    _seriesRecorded = false;
    _sceneReaders.clear();
    _pausedAt = null;
    round = 1;
    robotScore = 0;
    for (final player in players) {
      player.score = 0;
    }
    _formatDeck = [];
    _lastFormatId = null;
    _robotDecks.clear();
    _robotDeckIndexes.clear();
    _criacaoDecisoes.clear();
    _criadasAgendadas.clear();
    _guardadasUsadas.clear();
    _confirmacoes.clear();
    _respostasProprias.clear();
    _usaramPronta.clear();
    _desafios = [];
    _confrontoOrder = [];
    _confrontoCursor = 0;
    _ultimoConfrontoIndex = null;
    // Com criação, os quadros da partida são planejados agora: é
    // entre eles que cada jogador escolhe onde a frase dele entra.
    _plannedFormats = config.criacaoFrases ? _planFormats() : null;
    if (config.criacaoFrases) {
      _beginCreation(now);
    } else {
      _beginWriting(now);
    }
  }

  /// Planeja o quadro de cada rodada com as mesmas regras do sorteio
  /// rodada a rodada (abertura no completar, tripla na 3 e na final,
  /// demais sem repetir em sequência), sem tocar no baralho real.
  List<String> _planFormats() {
    final deck = <String>[];
    String? last;
    final plan = <String>[];
    for (var r = 1; r <= config.rounds; r++) {
      final formato = _pickFormat(r, deck, last);
      plan.add(formato);
      last = formato;
    }
    return plan;
  }

  void _beginCreation(DateTime now) {
    _confirmacoes.clear();
    phase = FrasePhase.criacao;
    round = 1;
    _roundPoints.clear();
    _robotRoundPoints = 0;
    _scoresApplied = false;
    _roundFormatId = (_plannedFormats?.isEmpty ?? true)
        ? null
        : _plannedFormats!.first;
    _deadline = now.add(Duration(seconds: creationDurationSeconds));
  }

  /// Todos os conectados já decidiram na criação (criaram ou
  /// pularam). Desconectado não trava; se ninguém está conectado, só
  /// o tempo ou o anfitrião avançam.
  bool get _allDecidedCreation {
    final connected = _connectedPlayers;
    return connected.isNotEmpty &&
        connected.every((p) => _criacaoDecisoes.containsKey(p.id));
  }

  /// Fecha a criação e começa a rodada 1: cada frase criada é
  /// agendada para a primeira rodada do quadro escolhido (o quadro
  /// foi escolhido entre os planejados, então a rodada existe).
  void _finishCreation(DateTime now) {
    _criadasAgendadas.clear();
    final plan = _plannedFormats ?? const <String>[];
    for (final criada in frasesCriadas) {
      var rodada = plan.indexOf(criada.quadroId) + 1;
      if (rodada <= 0) rodada = 1;
      _criadasAgendadas.putIfAbsent(rodada, () => []).add(criada);
    }
    round = 1;
    _beginWriting(now);
  }

  /// Palavras pesadas demais para a turma (só o óbvio: palavrão
  /// pesado e xingamento preconceituoso). Brincadeira leve passa.
  static const Set<String> _palavrasPesadas = {
    'caralho',
    'porra',
    'puta',
    'putas',
    'puto',
    'foda',
    'fodase',
    'foder',
    'cuzao',
    'buceta',
    'piroca',
    'viado',
    'bicha',
    'traveco',
    'retardado',
    'retardada',
    'mongoloide',
  };

  /// Texto normalizado em palavras (minúsculas, sem acento), para a
  /// moderação básica da frase criada.
  static List<String> _palavrasNormalizadas(String texto) {
    const accents = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
      'ñ': 'n',
    };
    final buffer = StringBuffer();
    for (final char in texto.toLowerCase().split('')) {
      final plain = accents[char] ?? char;
      buffer.write(RegExp(r'[a-z0-9]').hasMatch(plain) ? plain : ' ');
    }
    return buffer.toString().split(' ').where((w) => w.isNotEmpty).toList();
  }

  /// O jogador cria (ou substitui) a frase dele para um quadro da
  /// partida. Ninguém é obrigado: pular é [skipCreation]. Reenviar
  /// antes de todos decidirem substitui a própria frase; quem pulou
  /// pode voltar atrás e criar. Retorna erro legível ou `null`.
  String? submitCreatedPrompt(
    String playerId,
    String texto,
    String quadroId,
    DateTime now,
  ) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.criacao || _isExpiredAt(now)) {
      tick(now);
      return 'A criação de frases já acabou.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    final limpo = texto
        .replaceAll('{nome}', 'alguém')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (limpo.isEmpty) {
      return 'Escreva a frase ou toque em pular — ninguém é obrigado.';
    }
    if (limpo.length > maxCreatedPromptLength) {
      return 'Frase muito longa (máximo de $maxCreatedPromptLength '
          'caracteres).';
    }
    final quadro = quadroId.trim();
    if (!quadrosPlanejados.any((f) => f.id == quadro)) {
      return 'Escolha um dos quadros desta partida para a sua frase.';
    }
    if (_palavrasNormalizadas(limpo).any(_palavrasPesadas.contains)) {
      return 'Essa frase tem uma palavra pesada demais para a turma. '
          'Tente escrever de outro jeito.';
    }
    _criacaoDecisoes[playerId] = FraseCriadaPartida(
      autorId: playerId,
      texto: limpo,
      quadroId: quadro,
    );
    tick(now);
    return null;
  }

  /// O jogador pula a criação (ninguém é obrigado a inventar frase).
  /// Se ele tinha criado uma, pular retira a frase dele.
  String? skipCreation(String playerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.criacao || _isExpiredAt(now)) {
      tick(now);
      return 'A criação de frases já acabou.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    _criacaoDecisoes[playerId] = null;
    tick(now);
    return null;
  }

  /// Prompts sorteáveis de um quadro, respeitando categorias ativas e
  /// clima. O clima manda mais que a categoria: no família, polêmica
  /// nunca entra, mesmo se a categoria escolhida for a das polêmicas.
  /// No clima polêmico, quadro que tem prompt polêmico sorteia só dele.
  List<int> _promptPool(String formato) {
    final ativas = categoriasAtivas.toSet();
    List<int> filter({required bool useCategories, required bool useFormat}) =>
        [
          for (var i = 0; i < _prompts.length; i++)
            if ((!useFormat || _prompts[i].formato == formato) &&
                (!useCategories || ativas.contains(_prompts[i].categoria)) &&
                (config.clima != FraseConfig.climaFamilia ||
                    !_prompts[i].polemica) &&
                // Banco oficial: só entra frase com respostas específicas
                // escritas para ela (bots e resposta pronta coerentes).
                (_customPrompts ||
                    (respostasPorFrase[_prompts[i].texto]?.length ?? 0) >= 3))
              i,
        ];
    var pool = filter(useCategories: true, useFormat: true);
    if (pool.isEmpty) pool = filter(useCategories: false, useFormat: true);
    if (pool.isEmpty && formato == 'completar') {
      // Banco customizado sem o quadro clássico: qualquer prompt serve.
      pool = filter(useCategories: false, useFormat: false);
    }
    if (config.clima == FraseConfig.climaPolemica) {
      final polemicas = pool.where((i) => _prompts[i].polemica).toList();
      if (polemicas.isNotEmpty) return polemicas;
    }
    return pool;
  }

  /// Quadros que têm prompt sorteável neste clima/categorias.
  List<FraseFormato> get formatosDisponiveis => [
    for (final formato in fraseFormatos)
      if ((!formato.soComPolemica ||
              config.clima != FraseConfig.climaFamilia) &&
          _promptPool(formato.id).isNotEmpty)
        formato,
  ];

  /// Quadro da rodada: abertura no completar, tripla na rodada 3 e na
  /// rodada final (partidas com mais de uma rodada — no relâmpago de
  /// 3 rodadas, a tripla é a final), e as demais sorteadas dos outros
  /// quadros sem repetir em sequência. Se o banco (customizado) não
  /// tiver o quadro pedido, cai para o disponível sem quebrar.
  String _formatForRound() {
    final formato = _pickFormat(round, _formatDeck, _lastFormatId);
    return formato;
  }

  /// Regra do quadro de uma rodada, com o baralho [deck] e o quadro
  /// anterior [lastFormatId] explícitos: o sorteio rodada a rodada
  /// usa os campos do motor e o planejamento da criação usa cópias.
  /// [deck] é consumido/embaralhado no lugar.
  String _pickFormat(int rodada, List<String> deck, String? lastFormatId) {
    final available = formatosDisponiveis.map((f) => f.id).toSet();
    String pick(String preferred) {
      if (available.contains(preferred)) return preferred;
      if (available.contains('completar')) return 'completar';
      return available.isEmpty ? 'completar' : available.first;
    }

    final ultima = rodada >= config.rounds;
    if (rodada == 1) return pick('completar');
    if (ultima && config.rounds > 1) return pick('tripla');
    if (rodada == 3) return pick('tripla');
    // Rodadas sorteadas: fora o completar (abertura) e a tripla
    // (especial), para a estreia deles ser o clímax.
    final sorteaveis = available
        .where((id) => id != 'completar' && id != 'tripla')
        .toSet();
    if (sorteaveis.isEmpty) return pick('completar');
    deck.removeWhere((id) => !sorteaveis.contains(id));
    if (deck.isEmpty) {
      deck.addAll(sorteaveis.toList()..shuffle(_random));
      // Não repetir o quadro anterior ao reembaralhar, se der.
      if (deck.length > 1 && deck.first == lastFormatId) {
        final tmp = deck[0];
        deck[0] = deck[1];
        deck[1] = tmp;
      }
    }
    // Dentro do baralho, também evita repetir o quadro anterior.
    if (deck.length > 1 && deck.first == lastFormatId) {
      final tmp = deck[0];
      deck[0] = deck[1];
      deck[1] = tmp;
    }
    return deck.removeAt(0);
  }

  /// Sorteia [count] prompts do quadro: inéditos na série primeiro
  /// (sem repetir na partida nem entre revanches enquanto houver
  /// inédito), mirando cerca de um terço de prompts com nome quando o
  /// banco do quadro permite, sem forçar se faltar. Se o banco do
  /// quadro tiver menos prompts que o necessário (banco customizado
  /// pequeno), completa repetindo o que há.
  List<int> _drawPromptIndexes(String formato, int count) {
    var pool = _promptPool(formato);
    if (pool.isEmpty) {
      // Último recurso (banco customizado sem o quadro): qualquer
      // prompt, mas no banco oficial só os com respostas específicas.
      pool = [
        for (var i = 0; i < _prompts.length; i++)
          if (_customPrompts ||
              (respostasPorFrase[_prompts[i].texto]?.length ?? 0) >= 3)
            i,
      ];
      if (pool.isEmpty) pool = [for (var i = 0; i < _prompts.length; i++) i];
    }
    final unused = pool.where((i) => !_usedPromptIndexes.contains(i)).toList()
      ..shuffle(_random);
    final used = pool.where(_usedPromptIndexes.contains).toList()
      ..shuffle(_random);
    // Candidatos em ordem de preferência: inéditos, depois repetidos.
    final candidates = [...unused, ...used];
    bool comNome(int i) =>
        _prompts[i].comNome || _prompts[i].texto.contains('{nome}');
    final targetComNome = (count / 3).round();
    final selected = <int>[];
    final comNomePool = candidates.where(comNome).toList();
    final semNomePool = candidates.where((i) => !comNome(i)).toList();
    selected.addAll(comNomePool.take(min(targetComNome, count)));
    selected.addAll(semNomePool.take(count - selected.length));
    if (selected.length < count) {
      selected.addAll(
        comNomePool
            .where((i) => !selected.contains(i))
            .take(count - selected.length),
      );
    }
    if (selected.length < count) {
      // Banco menor que a turma: repete prompts do quadro (com nomes
      // citados diferentes, quando houver) em vez de quebrar.
      var i = 0;
      while (selected.length < count) {
        selected.add(candidates[i % candidates.length]);
        i++;
      }
    }
    selected.shuffle(_random);
    _usedPromptIndexes.addAll(selected);
    return selected;
  }

  static String _pairKey(String a, String b) =>
      a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  /// Ordem do ciclo de pareamento: embaralhada a cada rodada, tentando
  /// (até 500 embaralhamentos; com 6 jogadores só ~5% dos ciclos evitam todos os pares, então 60 tentativas ainda falhavam de vez em quando) não repetir nenhum par de oponentes da
  /// rodada anterior; se a turma é pequena demais para isso (com 3
  /// jogadores, todo mundo enfrenta todo mundo), fica com o
  /// embaralhamento que menos repete.
  List<String> _pairingOrder() {
    final ids = [for (final player in players) player.id];
    int repeats(List<String> order) {
      var count = 0;
      for (var i = 0; i < order.length; i++) {
        if (_lastOpponentPairs.contains(
          _pairKey(order[i], order[(i + 1) % order.length]),
        )) {
          count++;
        }
      }
      return count;
    }

    var best = [...ids]..shuffle(_random);
    var bestRepeats = repeats(best);
    for (var attempt = 0; attempt < 500 && bestRepeats > 0; attempt++) {
      final order = [...ids]..shuffle(_random);
      final count = repeats(order);
      if (count < bestRepeats) {
        best = order;
        bestRepeats = count;
      }
    }
    return best;
  }

  /// Frases guardadas sorteadas para esta rodada: cada guardada do
  /// quadro ainda inédita na partida tem chance de entrar (teto de
  /// um terço dos slots, para a turma ver as frases dela sem o banco
  /// sumir). Não repete na partida nem duplica uma frase criada
  /// agora com o mesmo texto.
  List<FrasePrompt> _drawGuardadas(String formato, int cap) {
    if (cap <= 0 || _frasesGuardadas.isEmpty) return const [];
    final textosCriados = {
      for (final criadas in _criadasAgendadas.values)
        for (final criada in criadas) _normalizeForCompare(criada.texto),
    };
    final candidatas = [
      for (final frase in _frasesGuardadas)
        if (frase.formato == formato &&
            !_guardadasUsadas.contains(
              _chaveGuardada(frase.texto, frase.formato),
            ) &&
            !textosCriados.contains(_normalizeForCompare(frase.texto)))
          frase,
    ]..shuffle(_random);
    final teto = min(cap, max(1, (players.length / 3).ceil()));
    final escolhidas = <FrasePrompt>[];
    for (final candidata in candidatas) {
      if (escolhidas.length >= teto) break;
      if (_random.nextDouble() < 0.65) escolhidas.add(candidata);
    }
    for (final escolhida in escolhidas) {
      _guardadasUsadas.add(_chaveGuardada(escolhida.texto, escolhida.formato));
    }
    return escolhidas;
  }

  /// Atribui os 2 autores de cada desafio da rodada garantindo:
  /// cada jogador responde exatamente 2 frases, cada frase tem
  /// exatamente 2 autores e ninguém responde a frase que criou.
  /// Sem frase criada na rodada, é o ciclo embaralhado de sempre.
  /// Com criada, é um fluxo máximo bipartido (jogador → desafio,
  /// capacidade 2 dos dois lados, aresta proibida autor→própria
  /// frase), tentado algumas vezes com ordens embaralhadas para
  /// evitar repetir pares de oponentes da rodada anterior e pares
  /// duplicados na mesma rodada. Vale de 3 a 12 jogadores, inclusive
  /// com todo mundo criando para o mesmo quadro.
  List<List<String>> _assignAuthors(List<_PromptSpec> specs) {
    final count = players.length;
    if (!specs.any((spec) => spec.criadaPorId != null)) {
      final order = _pairingOrder();
      return [
        for (var i = 0; i < count; i++) [order[i], order[(i + 1) % count]],
      ];
    }
    final ids = [for (final player in players) player.id];
    List<List<String>>? best;
    var bestScore = 1 << 30;
    for (var attempt = 0; attempt < 40; attempt++) {
      final assignment = _flowAssignment(specs, ids);
      if (assignment == null) continue;
      var score = 0;
      final pairs = <String>{};
      for (final autorIds in assignment) {
        final key = _pairKey(autorIds[0], autorIds[1]);
        if (_lastOpponentPairs.contains(key)) score += 10;
        if (!pairs.add(key)) score += 5;
      }
      if (score < bestScore) {
        best = assignment;
        bestScore = score;
        if (score == 0) break;
      }
    }
    // O fluxo sempre acha atribuição válida (cada jogador é proibido
    // em no máximo uma frase e cada frase proíbe no máximo um
    // jogador); o ciclo é só uma rede de segurança inalcançável.
    return best ??
        [
          for (var i = 0; i < count; i++) [ids[i], ids[(i + 1) % count]],
        ];
  }

  /// Uma atribuição válida pelo fluxo máximo, ou `null` se não
  /// houver. As arestas entram embaralhadas, então tentativas
  /// diferentes dão pareamentos diferentes.
  List<List<String>>? _flowAssignment(
    List<_PromptSpec> specs,
    List<String> ids,
  ) {
    final n = ids.length;
    // Nós: 0 = fonte, 1..n jogadores, n+1..2n desafios, 2n+1 = ralo.
    final source = 0;
    final sink = 2 * n + 1;
    final graph = List.generate(sink + 1, (_) => <_FlowEdge>[]);
    void addEdge(int from, int to, int cap) {
      graph[from].add(_FlowEdge(to, cap, graph[to].length));
      graph[to].add(_FlowEdge(from, 0, graph[from].length - 1));
    }

    for (var i = 0; i < n; i++) {
      addEdge(source, 1 + i, desafiosPorJogador);
      addEdge(1 + n + i, sink, desafiosPorJogador);
    }
    // Arestas jogador→desafio embaralhadas (menos a do autor para a
    // própria frase), guardando onde cada uma ficou para ler o fluxo.
    final arestas = <({int jogador, int desafio, int node, int edge})>[];
    final pares = [
      for (var j = 0; j < n; j++)
        for (var d = 0; d < specs.length; d++)
          if (specs[d].criadaPorId != ids[j]) (jogador: j, desafio: d),
    ]..shuffle(_random);
    for (final par in pares) {
      final node = 1 + par.jogador;
      arestas.add((
        jogador: par.jogador,
        desafio: par.desafio,
        node: node,
        edge: graph[node].length,
      ));
      addEdge(node, 1 + n + par.desafio, 1);
    }
    // Dinic simples: o grafo é minúsculo (no máximo 26 nós).
    int bfsLevel(List<int> level) {
      level.fillRange(0, level.length, -1);
      final queue = [source];
      level[source] = 0;
      for (var head = 0; head < queue.length; head++) {
        final node = queue[head];
        for (final edge in graph[node]) {
          if (edge.cap > 0 && level[edge.to] < 0) {
            level[edge.to] = level[node] + 1;
            queue.add(edge.to);
          }
        }
      }
      return level[sink];
    }

    int dfs(int node, int flow, List<int> level, List<int> nextEdge) {
      if (node == sink) return flow;
      for (; nextEdge[node] < graph[node].length; nextEdge[node]++) {
        final edge = graph[node][nextEdge[node]];
        if (edge.cap <= 0 || level[edge.to] != level[node] + 1) continue;
        final pushed = dfs(edge.to, min(flow, edge.cap), level, nextEdge);
        if (pushed > 0) {
          edge.cap -= pushed;
          graph[edge.to][edge.rev].cap += pushed;
          return pushed;
        }
      }
      return 0;
    }

    var total = 0;
    final level = List.filled(sink + 1, -1);
    while (bfsLevel(level) >= 0) {
      final nextEdge = List.filled(sink + 1, 0);
      var pushed = dfs(source, 1 << 30, level, nextEdge);
      while (pushed > 0) {
        total += pushed;
        pushed = dfs(source, 1 << 30, level, nextEdge);
      }
    }
    if (total < desafiosPorJogador * n) return null;
    final assignment = List.generate(n, (_) => <String>[]);
    for (final aresta in arestas) {
      // Capacidade residual 0 numa aresta de capacidade 1 = fluxo 1.
      if (graph[aresta.node][aresta.edge].cap == 0) {
        assignment[aresta.desafio].add(ids[aresta.jogador]);
      }
    }
    if (assignment.any((autorIds) => autorIds.length != desafiosPorJogador)) {
      return null;
    }
    return assignment;
  }

  void _beginWriting(DateTime now) {
    _confirmacoes.clear();
    phase = FrasePhase.escrita;
    _roundPoints.clear();
    _robotRoundPoints = 0;
    _scoresApplied = false;
    _confrontoOrder = [];
    _confrontoCursor = 0;
    _ultimoConfrontoIndex = null;
    final formato =
        (_plannedFormats != null && round <= _plannedFormats!.length)
        ? _plannedFormats![round - 1]
        : _formatForRound();
    _roundFormatId = formato;
    _lastFormatId = formato;
    final count = players.length;
    // Frases criadas agendadas para esta rodada entram sempre,
    // substituindo frases do banco; guardadas entram pelo sorteio;
    // o resto é banco oficial.
    final criadas = _criadasAgendadas[round] ?? const <FraseCriadaPartida>[];
    final guardadas = _drawGuardadas(formato, count - criadas.length);
    final bankCount = count - criadas.length - guardadas.length;
    final promptIndexes = bankCount > 0
        ? _drawPromptIndexes(formato, bankCount)
        : const <int>[];
    final specs = <_PromptSpec>[
      for (final criada in criadas)
        _PromptSpec(
          textoOriginal: criada.texto,
          categoria: categoriaCriada,
          formato: criada.quadroId,
          polemica: false,
          comNome: false,
          promptIndex: -1,
          criadaPorId: criada.autorId,
          daTurma: true,
        ),
      for (final guardada in guardadas)
        _PromptSpec(
          textoOriginal: guardada.texto,
          categoria: categoriaCriada,
          formato: guardada.formato,
          polemica: false,
          comNome: false,
          promptIndex: -1,
          daTurma: true,
        ),
      for (final index in promptIndexes)
        _PromptSpec(
          textoOriginal: _prompts[index].texto,
          categoria: _prompts[index].categoria,
          formato: _prompts[index].formato,
          polemica: _prompts[index].polemica,
          comNome:
              _prompts[index].comNome ||
              _prompts[index].texto.contains('{nome}'),
          promptIndex: index,
        ),
    ]..shuffle(_random);
    final autorIdsPorDesafio = _assignAuthors(specs);
    // Nomes citados nos prompts com nome: participantes reais da
    // partida (no solo, bots inclusive), embaralhados e sem repetir
    // enquanto houver nome novo para citar.
    final nomes = [for (final player in players) player.name]..shuffle(_random);
    var nomeCursor = 0;
    _desafios = [
      for (var i = 0; i < count; i++)
        () {
          final spec = specs[i];
          final nomeCitado = spec.comNome
              ? nomes[nomeCursor++ % nomes.length]
              : null;
          return _Desafio(
            id: 'p${matchNumber}r${round}d$i',
            promptIndex: spec.promptIndex,
            textoOriginal: spec.textoOriginal,
            frase: spec.daTurma
                ? spec.textoOriginal.replaceAll('{nome}', 'alguém')
                : nomeCitado == null
                ? spec.textoOriginal
                : spec.textoOriginal.replaceAll('{nome}', nomeCitado),
            categoria: spec.categoria,
            formato: spec.formato,
            polemica: spec.polemica,
            comNome: spec.comNome,
            nomeCitado: nomeCitado,
            autorIds: autorIdsPorDesafio[i],
            criadaPorId: spec.criadaPorId,
            daTurma: spec.daTurma,
          );
        }(),
    ];
    _lastOpponentPairs = {
      for (final desafio in _desafios)
        _pairKey(desafio.autorIds[0], desafio.autorIds[1]),
    };
    _deadline = now.add(Duration(seconds: writeDurationSeconds));
  }

  /// Repertório do robô para o quadro atual (lista customizada injetada
  /// vale para todos os quadros).
  List<String> get _robotAnswersForFormat {
    if (_customRobotAnswers) return _robotAnswers;
    return roboRespostasPorFormato[currentFormat.id] ?? _robotAnswers;
  }

  /// Próxima resposta do robô: prefere inédita na rodada; se o banco
  /// acabar, repete outra resposta do robô — mas nunca copia a de um
  /// jogador do confronto (senão o voto se divide), salvo se não
  /// houver alternativa.
  String _nextRobotAnswer(
    Set<String> playerNormalized,
    Set<String> robotUsedNormalized,
  ) {
    final answers = _robotAnswersForFormat;
    final key = _customRobotAnswers ? '*' : currentFormat.id;
    var deck = _robotDecks[key];
    if (deck == null || deck.length != answers.length) {
      deck = List.generate(answers.length, (i) => i)..shuffle(_random);
      _robotDecks[key] = deck;
      _robotDeckIndexes[key] = 0;
    }
    var index = _robotDeckIndexes[key] ?? 0;
    String? fallback;
    for (var tries = 0; tries < deck.length * 2; tries++) {
      if (index >= deck.length) {
        deck.shuffle(_random);
        index = 0;
      }
      final candidate = answers[deck[index++]];
      final normalized = _normalizeForCompare(candidate);
      if (playerNormalized.contains(normalized)) continue;
      fallback ??= candidate;
      if (!robotUsedNormalized.contains(normalized)) {
        _robotDeckIndexes[key] = index;
        return candidate;
      }
    }
    _robotDeckIndexes[key] = index;
    return fallback ?? answers[deck.last];
  }

  /// Texto do robô para um slot, já no formato do quadro: na tripla,
  /// garante os 3 itens separados por quebra de linha (completando com
  /// outras respostas do repertório se a sorteada vier com menos).
  String _robotText(
    Set<String> playerNormalized,
    Set<String> robotUsedNormalized,
  ) {
    final itens = answerItems;
    var text = _nextRobotAnswer(playerNormalized, robotUsedNormalized);
    if (itens <= 1) return text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final lines = [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    var guard = 0;
    while (lines.length < itens && guard++ < itens * 3) {
      final extra = _nextRobotAnswer(playerNormalized, robotUsedNormalized);
      for (final line in extra.split('\n')) {
        if (lines.length >= itens) break;
        final clean = line.trim();
        if (clean.isNotEmpty && !lines.contains(clean)) lines.add(clean);
      }
    }
    while (lines.length < itens) {
      lines.add('e mais uma surpresa');
    }
    return lines.take(itens).join('\n');
  }

  /// Respostas específicas escritas para o prompt deste desafio,
  /// já com `{nome}` substituído e, na tripla, os 3 itens separados
  /// por quebra de linha. Vazio quando o banco não cobre a frase
  /// (banco customizado de teste).
  List<String> _specificAnswers(_Desafio desafio) {
    // Frase da turma não tem banco específico (mesmo se o texto
    // coincidir com um do banco oficial): sem resposta pronta, e o
    // robô responde pelos moldes do quadro.
    if (desafio.daTurma) return const [];
    final banco = respostasPorFrase[desafio.textoOriginal] ?? const [];
    return [
      for (final resposta in banco)
        _formatSpecificAnswer(resposta.texto, desafio),
    ];
  }

  String _formatSpecificAnswer(String texto, _Desafio desafio) {
    var formatado = texto;
    final nome = desafio.nomeCitado;
    if (nome != null) formatado = formatado.replaceAll('{nome}', nome);
    if (answerItems > 1) {
      final itens = [
        for (final item in formatado.split('|'))
          if (item.trim().isNotEmpty) item.trim(),
      ];
      if (itens.length >= answerItems) {
        return itens.take(answerItems).join('\n');
      }
    }
    return formatado.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Sorteia uma resposta específica da frase, evitando as já usadas
  /// na partida e as que colidem com [evitar] (resposta do oponente).
  /// Marca a escolhida como usada. `null` se a frase não tem banco.
  String? _pickSpecificAnswer(_Desafio desafio, Set<String> evitar) {
    final opcoes = _specificAnswers(desafio);
    if (opcoes.isEmpty) return null;
    final usadas = _usedSpecificAnswers.putIfAbsent(
      desafio.textoOriginal,
      () => {},
    );
    final livres = [
      for (final opcao in opcoes)
        if (!usadas.contains(_normalizeForCompare(opcao)) &&
            !evitar.contains(_normalizeForCompare(opcao)))
          opcao,
    ];
    final pool = livres.isNotEmpty
        ? livres
        : [
            for (final opcao in opcoes)
              if (!evitar.contains(_normalizeForCompare(opcao))) opcao,
          ];
    final escolhida = (pool.isEmpty
        ? opcoes
        : pool)[_random.nextInt((pool.isEmpty ? opcoes : pool).length)];
    usadas.add(_normalizeForCompare(escolhida));
    return escolhida;
  }

  void _beginVoting(DateTime now) {
    // Quem não respondeu um prompt é substituído pelo Robô da Mansão
    // naquele slot — se o robô estiver ligado. Desligado, o confronto
    // fica com uma resposta só (vence por W.O. nos votos que receber)
    // ou sem nenhuma (não entra na sequência de votação).
    final robotUsed = <String>{};
    for (final desafio in _desafios) {
      final playerTexts = {
        for (final text in desafio.submitted.values) _normalizeForCompare(text),
      };
      final answers = <FraseAnswer>[];
      for (var slot = 0; slot < desafio.autorIds.length; slot++) {
        final ownerId = desafio.autorIds[slot];
        final text = desafio.submitted[ownerId];
        if (text != null) {
          answers.add(
            FraseAnswer(
              id: '${desafio.id}a$slot',
              authorId: ownerId,
              ownerId: ownerId,
              desafioId: desafio.id,
              text: text,
              pronta: desafio.submittedPronta.contains(ownerId),
            ),
          );
        } else if (config.roboAtivo) {
          // O robô também responde com resposta escrita para esta
          // frase; só cai no repertório genérico sem banco específico.
          final robotText =
              _pickSpecificAnswer(desafio, {...playerTexts, ...robotUsed}) ??
              _robotText(playerTexts, robotUsed);
          robotUsed.add(_normalizeForCompare(robotText));
          answers.add(
            FraseAnswer(
              id: '${desafio.id}a$slot',
              authorId: robotId,
              ownerId: ownerId,
              desafioId: desafio.id,
              text: robotText,
            ),
          );
        }
      }
      desafio.answers = answers;
      // Ordem das duas respostas embaralhada por confronto, para
      // ninguém ancorar na primeira da lista.
      desafio.displayOrder = [for (final a in answers) a.id]..shuffle(_random);
      desafio.fechado = false;
    }
    _confrontoOrder = [
      for (var i = 0; i < _desafios.length; i++)
        if (_desafios[i].answers.isNotEmpty) i,
    ]..shuffle(_random);
    _confrontoCursor = 0;
    _ultimoConfrontoIndex = null;
    if (_confrontoOrder.isEmpty) {
      // Ninguém respondeu nada e o robô está desligado: não há o que
      // votar, a rodada vai direto aos resultados (zerada).
      _beginResults(now);
      return;
    }
    phase = FrasePhase.votacao;
    _beginConfronto(now);
  }

  /// Abre o confronto atual pela apresentação cinematográfica:
  /// a frase em foco, depois cada resposta anônima (sem autor),
  /// e só então a votação. A autoria só aparece na revelação.
  void _beginConfronto(DateTime now) {
    _confirmacoes.clear();
    _etapa = ConfrontoEtapa.apresentacao;
    _etapaPasso = 0;
    _revelacaoOrdem = [];
    _votosRevelados = 0;
    _pontosRevelados = false;
    _deadline = now.add(_apresentacaoPassoDuration);
  }

  /// Avança um passo da cena do confronto (apresentação → votação →
  /// revelação → próximo confronto/resultados). O relógio só chama
  /// isto na apresentação; na revelação, quem chama é a confirmação
  /// de todos ([confirmAdvance]) ou a emergência do anfitrião.
  void _advanceConfrontoStep(DateTime now) {
    final desafio = _currentConfronto;
    if (desafio == null) {
      _beginResults(now);
      return;
    }
    switch (_etapa) {
      case ConfrontoEtapa.apresentacao:
        // Passos: frase (0), primeira resposta (1), segunda (2).
        // Confronto com uma resposta só pula o passo que falta.
        if (_etapaPasso < desafio.displayAnswers.length) {
          _etapaPasso++;
          _deadline = now.add(_apresentacaoPassoDuration);
        } else {
          // Votação sem relógio: espera todos os elegíveis votarem.
          _etapa = ConfrontoEtapa.votacao;
          _etapaPasso = 0;
          _deadline = null;
        }
      case ConfrontoEtapa.votacao:
        _closeVoting(now);
      case ConfrontoEtapa.revelacao:
        // Só chega aqui com a confirmação de todos os conectados
        // (ou emergência do anfitrião): próximo confronto/placar.
        _ultimoConfrontoIndex = _confrontoOrder[_confrontoCursor];
        _confrontoCursor++;
        if (_confrontoCursor >= _confrontoOrder.length) {
          _beginResults(now);
        } else {
          _beginConfronto(now);
        }
    }
  }

  /// Fecha o confronto atual: calcula os pontos brutos de cada
  /// resposta e revela os autores (visão expõe o último fechado).
  ///
  /// Pontuação por confronto: votos × pontosPorVoto, mais o bônus de
  /// vencedora para quem tiver mais votos. Empate com votos divide o
  /// bônus: metade para cada, arredondada (`.round()`, então bônus
  /// ímpar rende metade arredondada para cima aos dois). Empate sem
  /// nenhum voto não rende bônus a ninguém. Resposta única (W.O., robô
  /// desligado e oponente ausente) leva o bônus inteiro se receber
  /// pelo menos um voto; sem voto, fica só com os pontos de voto (0).
  /// O dobro da rodada final multiplica tudo.
  /// Fecha a votação do confronto atual: calcula os pontos e abre a
  /// revelação completa (quem votou em quem + pontos, sem relógio).
  /// O cursor só anda quando todos confirmarem para passar.
  void _closeVoting(DateTime now) {
    final desafio = _currentConfronto;
    if (desafio == null) return;
    final multiplier = pointsMultiplier;
    final answers = desafio.answers;
    final maxVotes = answers.fold<int>(
      0,
      (best, a) => a.votes.length > best ? a.votes.length : best,
    );
    final tied = answers.length == 2 && desafio.empate;
    for (final answer in answers) {
      var bonus = 0;
      if (maxVotes > 0 && answer.votes.length == maxVotes) {
        bonus = tied
            ? (config.bonusMaisVotada / 2).round()
            : config.bonusMaisVotada;
      }
      answer.wonBonus = bonus > 0;
      answer.grossPoints =
          (answer.votes.length * config.pontosPorVoto + bonus) * multiplier;
      // Resposta pronta destrava, mas vale metade dos pontos.
      if (answer.pronta) answer.grossPoints ~/= 2;
      answer.pointsEarned = answer.grossPoints;
    }
    desafio.fechado = true;
    _etapa = ConfrontoEtapa.revelacao;
    // Revelação completa de uma vez (quem votou em quem + pontos):
    // a tela anima a entrada na ordem de [_revelacaoOrdem], e a
    // etapa fica em cena até todo mundo conectado confirmar.
    _revelacaoOrdem = [for (final answer in answers) ...answer.votes]
      ..shuffle(_random);
    _votosRevelados = _revelacaoOrdem.length;
    _etapaPasso = _votosRevelados;
    _pontosRevelados = true;
    _confirmacoes.clear();
    _deadline = null;
  }

  void _beginResults(DateTime now) {
    if (!_scoresApplied) {
      _scoresApplied = true;
      // Teto do robô: ele pode cobrir vários slots na rodada, mas só
      // a resposta dele mais votada soma no placar dele — e só metade
      // dos pontos brutos, para nunca dominar a turma. Empate entre
      // respostas do robô: vale a primeira na ordem dos confrontos.
      FraseAnswer? bestRobot;
      for (final desafio in _desafios) {
        for (final answer in desafio.answers) {
          if (!answer.isRobot) continue;
          if (bestRobot == null ||
              answer.votes.length > bestRobot.votes.length) {
            bestRobot = answer;
          }
        }
      }
      _roundPoints.clear();
      _robotRoundPoints = 0;
      for (final desafio in _desafios) {
        for (final answer in desafio.answers) {
          if (answer.isRobot) {
            if (identical(answer, bestRobot) && answer.votes.isNotEmpty) {
              answer.pointsEarned = answer.grossPoints ~/ 2;
              answer.scoredForRobot = true;
            } else {
              answer.pointsEarned = 0;
              answer.scoredForRobot = false;
            }
            robotScore += answer.pointsEarned;
            _robotRoundPoints += answer.pointsEarned;
          } else {
            answer.pointsEarned = answer.grossPoints;
            playerById(answer.authorId)?.score += answer.pointsEarned;
            _roundPoints[answer.authorId] =
                (_roundPoints[answer.authorId] ?? 0) + answer.pointsEarned;
          }
        }
      }
    }
    phase = FrasePhase.resultados;
    // Placar da rodada sem relógio: só passa com a confirmação de
    // todos os conectados (ou emergência do anfitrião).
    _confirmacoes.clear();
    _deadline = null;
  }

  void _advanceFromResults(DateTime now) {
    _confirmacoes.clear();
    if (round >= config.rounds) {
      phase = FrasePhase.fim;
      _deadline = null;
    } else {
      round++;
      _beginWriting(now);
    }
  }

  /// O relógio da fase está pausado porque alguém está lendo uma
  /// cena explicativa.
  bool get clockPaused => _pausedAt != null;

  /// Segundos restantes da fase/confronto atual (0 se não há
  /// cronômetro). Com o relógio pausado, o valor fica congelado no
  /// instante em que a primeira cena abriu, por mais que o tempo real
  /// passe.
  int secondsLeft(DateTime now) {
    final deadline = _deadline;
    if (deadline == null || phase == FrasePhase.fim) return 0;
    final millis = deadline.difference(_pausedAt ?? now).inMilliseconds;
    if (millis <= 0) return 0;
    return (millis / 1000).ceil();
  }

  bool get _expired => _deadline != null && phase != FrasePhase.fim;

  bool _isExpiredAt(DateTime now) =>
      !clockPaused && _expired && !now.isBefore(_deadline!);

  /// Abre/fecha a cena explicativa de um jogador (abertura, quadro,
  /// votação, revelação entre confrontos, resultados, pódio). Enquanto
  /// qualquer jogador estiver com a cena aberta, o relógio não corre;
  /// quando o último toca para avançar, o prazo é deslocado pelo tempo
  /// de leitura e a fase/confronto continua com o tempo que tinha.
  /// Avisar de novo a mesma cena aberta é inofensivo. Retorna erro
  /// legível ou `null` se ok.
  String? setSceneOpen(String playerId, bool open, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    if (open) {
      if (_sceneReaders.add(playerId) && _sceneReaders.length == 1) {
        _pausedAt = now;
      }
    } else if (_sceneReaders.remove(playerId) && _sceneReaders.isEmpty) {
      _resumeClock(now);
      // Algo pode ter ficado pronto durante a leitura (todos
      // votaram/confirmaram): o tick destrava na retomada.
      tick(now);
    }
    return null;
  }

  /// Retoma o relógio deslocando o prazo pelo tempo pausado.
  void _resumeClock(DateTime now) {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    final deadline = _deadline;
    if (pausedAt != null && deadline != null && now.isAfter(pausedAt)) {
      _deadline = deadline.add(now.difference(pausedAt));
    }
  }

  List<FrasePlayer> get _connectedPlayers =>
      players.where((p) => p.connected).toList();

  /// Slots respondidos por um jogador na escrita (0, 1 ou 2).
  int _submittedCount(String playerId) =>
      _desafios.where((d) => d.submitted.containsKey(playerId)).length;

  bool _respondeuTudo(String playerId) =>
      _submittedCount(playerId) >= desafiosPorJogador;

  /// Todos os conectados responderam os dois desafios (desconectado
  /// não trava; se ninguém está conectado, só o tempo ou o anfitrião
  /// avançam).
  bool get _allSubmitted {
    final connected = _connectedPlayers;
    return connected.isNotEmpty && connected.every((p) => _respondeuTudo(p.id));
  }

  /// Elegíveis a votar no confronto atual: todos menos os dois donos
  /// dos slots (mesmo se o robô cobriu o slot de um deles).
  List<FrasePlayer> _eligibleVoters(_Desafio desafio) => [
    for (final player in players)
      if (!desafio.autorIds.contains(player.id)) player,
  ];

  bool _votouNoConfronto(_Desafio desafio, String playerId) =>
      desafio.answers.any((a) => a.votes.contains(playerId));

  /// Todos os elegíveis conectados já votaram neste confronto.
  /// Desconectado não trava; se nenhum elegível está conectado (mas há
  /// alguém na sala), o confronto também fecha, para a turma não ficar
  /// esperando quem caiu.
  bool get _allVotedCurrent {
    final desafio = _currentConfronto;
    if (desafio == null) return false;
    if (_connectedPlayers.isEmpty) return false;
    return _eligibleVoters(desafio)
        .where((p) => p.connected)
        .every((p) => _votouNoConfronto(desafio, p.id));
  }

  /// Avança o estado: criação/escrita/apresentação por tempo ou
  /// por todo mundo ter agido; votação por todos terem votado;
  /// revelação/resultados só por todos terem confirmado (nunca por
  /// tempo). Retorna `true` se algo mudou.
  bool tick(DateTime now) {
    if (!_started || phase == FrasePhase.fim) return false;
    // Alguém lendo a cena explicativa: tudo fica congelado, sem
    // encerrar por tempo nem por todo mundo ter agido — inclusive
    // entre confrontos da votação.
    if (clockPaused) return false;
    final expired = _isExpiredAt(now);
    switch (phase) {
      case FrasePhase.criacao:
        if (_allDecidedCreation || expired) {
          _finishCreation(now);
          return true;
        }
      case FrasePhase.escrita:
        if (_allSubmitted || expired) {
          _beginVoting(now);
          return true;
        }
      case FrasePhase.votacao:
        if (_currentConfronto == null) {
          _beginResults(now);
          return true;
        }
        // Tempo só na apresentação. Votação fecha quando todos os
        // elegíveis conectados votaram; revelação só passa com a
        // confirmação de todos os conectados. Nenhuma das duas
        // avança por tempo, por mais que o relógio ande.
        var mudou = false;
        var guard = 0;
        while (phase == FrasePhase.votacao && guard++ < 500) {
          if (_etapa == ConfrontoEtapa.votacao && _allVotedCurrent) {
            _closeVoting(now);
            mudou = true;
            continue;
          }
          if (_etapa == ConfrontoEtapa.revelacao && _todosConfirmaram) {
            _advanceConfrontoStep(now);
            mudou = true;
            continue;
          }
          if (_etapa != ConfrontoEtapa.apresentacao || !_isExpiredAt(now)) {
            break;
          }
          _advanceConfrontoStep(now);
          mudou = true;
        }
        return mudou;
      case FrasePhase.resultados:
        // Placar sem relógio: só a confirmação de todos avança.
        if (_todosConfirmaram) {
          _advanceFromResults(now);
          return true;
        }
      case FrasePhase.fim:
        break;
    }
    return false;
  }

  /// Marca presença de um jogador. Desconectar pode fechar a
  /// fase/confronto na hora (se os demais já agiram); reconectar só
  /// devolve o jogador ao jogo, sem punição. Retorna `false` para
  /// jogador desconhecido.
  bool setConnected(String playerId, bool connected, DateTime now) {
    final player = playerById(playerId);
    if (player == null) return false;
    player.connected = connected;
    if (!connected) {
      // Quem caiu com a cena aberta não segura o relógio da turma.
      if (_sceneReaders.remove(playerId) && _sceneReaders.isEmpty) {
        _resumeClock(now);
      }
      tick(now);
    }
    return true;
  }

  /// Envia a resposta do jogador para um dos dois desafios dele,
  /// identificado por [desafioId] (o `id` de `meusDesafios` na
  /// visão). **Enviou, travou** (decisão do Cainã, 2026-12-17):
  /// reenviar/editar um slot já enviado é recusado, sem confirmação
  /// geral extra; trocar entre as duas frases antes de enviar cada
  /// uma continua livre, e enviadas as duas a escrita do jogador
  /// encerra automaticamente. Retorna erro legível ou `null` se
  /// ok. A visão de escrita nunca revela o oponente: responder a
  /// um desafio que não é seu é recusado sem dizer de quem ele é.
  String? submitAnswer(
    String playerId,
    String desafioId,
    String text,
    DateTime now, {
    bool pronta = false,
  }) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.escrita || _isExpiredAt(now)) {
      tick(now);
      return 'A fase de escrita já acabou.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    _Desafio? desafio;
    for (final d in _desafios) {
      if (d.id == desafioId) desafio = d;
    }
    if (desafio == null || !desafio.autorIds.contains(playerId)) {
      return 'Esse desafio não é seu.';
    }
    if (desafio.submitted.containsKey(playerId)) {
      return 'Resposta já enviada — ela está travada e não dá para '
          'editar. Capricha na outra frase!';
    }
    final itens = answerItems;
    // Normaliza para o cartaz ficar limpo: espaços repetidos viram um
    // só e reticências digitadas no começo somem (a frase já termina
    // com elas). Na tripla, cada item é uma linha.
    final parts = text.split('\n');
    final cleaned = <String>[
      for (final part in parts)
        part
            .replaceAll(RegExp(r'[ \t]+'), ' ')
            .trim()
            .replaceFirst(RegExp(r'^[.…]+\s*'), '')
            .trim(),
    ];
    final items = itens > 1
        ? cleaned.where((item) => item.isNotEmpty).toList()
        : [cleaned.where((item) => item.isNotEmpty).join(' ')]
              .where((item) => item.isNotEmpty)
              .toList();
    if (items.isEmpty) return 'Escreva uma resposta antes de enviar.';
    if (itens > 1 && items.length != itens) {
      return 'Neste quadro são $itens itens, um por linha — '
          'você mandou ${items.length}.';
    }
    for (final item in items) {
      if (currentFormat.umaPalavra && item.contains(' ')) {
        return 'Neste quadro vale UMA palavra só!';
      }
      if (item.length > answerLimit) {
        return 'Resposta muito longa (máximo de $answerLimit caracteres '
            '${itens > 1 ? 'por item ' : ''}neste quadro).';
      }
    }
    desafio.submitted[playerId] = items.join('\n');
    if (pronta) {
      desafio.submittedPronta.add(playerId);
      _usaramPronta.add(playerId);
    } else {
      desafio.submittedPronta.remove(playerId);
      _respostasProprias[playerId] =
          (_respostasProprias[playerId] ?? 0) + 1;
    }
    tick(now);
    return null;
  }

  /// Botão de resposta pronta: usa uma resposta escrita para esta
  /// frase específica (nunca genérica), valendo metade dos pontos.
  /// Também trava ao enviar: não dá para trocar depois pela própria
  /// resposta nem pedir outra pronta. Retorna erro legível ou
  /// `null` se ok.
  String? useReadyAnswer(String playerId, String desafioId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.escrita || _isExpiredAt(now)) {
      tick(now);
      return 'A fase de escrita já acabou.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    _Desafio? desafio;
    for (final d in _desafios) {
      if (d.id == desafioId) desafio = d;
    }
    if (desafio == null || !desafio.autorIds.contains(playerId)) {
      return 'Esse desafio não é seu.';
    }
    if (desafio.submitted.containsKey(playerId)) {
      return 'Resposta já enviada — ela está travada e não dá para '
          'editar. Capricha na outra frase!';
    }
    if (desafio.daTurma) {
      return 'Frase criada pela turma não tem resposta pronta — '
          'capricha na sua!';
    }
    final evitar = {
      for (final entry in desafio.submitted.entries)
        if (entry.key != playerId) _normalizeForCompare(entry.value),
    };
    final texto = _pickSpecificAnswer(desafio, evitar);
    if (texto == null) {
      return 'Esta frase não tem resposta pronta no banco.';
    }
    return submitAnswer(playerId, desafioId, texto, now, pronta: true);
  }

  /// Vota numa resposta do confronto atual (pode trocar o voto
  /// enquanto a votação estiver aberta; ela não tem relógio e só
  /// fecha quando todos os elegíveis conectados votarem). Só vota
  /// quem não é autor neste confronto. Retorna erro legível ou
  /// `null` se ok.
  String? vote(String playerId, String answerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.votacao || _etapa != ConfrontoEtapa.votacao) {
      tick(now);
      return 'A votação não está aberta.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    final desafio = _currentConfronto;
    if (desafio == null) return 'A votação não está aberta.';
    FraseAnswer? target;
    for (final answer in desafio.answers) {
      if (answer.id == answerId) target = answer;
    }
    if (target == null) return 'Resposta não encontrada neste confronto.';
    if (desafio.autorIds.contains(playerId)) {
      return 'Você é autor neste confronto: '
          'agora é só torcer (e fazer cara de paisagem).';
    }
    for (final answer in desafio.answers) {
      answer.votes.remove(playerId);
    }
    target.votes.add(playerId);
    tick(now);
    return null;
  }

  /// Retira o voto do confronto atual (arrependeu-se antes de fechar).
  String? removeVote(String playerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (phase != FrasePhase.votacao || _etapa != ConfrontoEtapa.votacao) {
      tick(now);
      return 'A votação não está aberta.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    final desafio = _currentConfronto;
    if (desafio == null) return 'A votação não está aberta.';
    for (final answer in desafio.answers) {
      answer.votes.remove(playerId);
    }
    return null;
  }

  /// Confirma para passar da etapa atual de confirmação — a
  /// revelação do confronto (quem votou em quem + pontos em cena)
  /// ou os resultados/placar da rodada. É o fluxo normal de avanço
  /// dessas etapas (ação `confirmar` na sala e no solo): a etapa só
  /// passa quando **todos os conectados** confirmarem; desconectado
  /// não trava, e confirmar de novo é inofensivo. Fora de etapa de
  /// confirmação, retorna erro legível.
  String? confirmAdvance(String playerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    if (!aguardandoConfirmacao) {
      return 'Nada para confirmar agora.';
    }
    _confirmacoes.add(playerId);
    // Com cena explicativa aberta o avanço espera a leitura acabar
    // (o tick da retomada destrava); sem cena, todos confirmando
    // passa na hora.
    if (!clockPaused) tick(now);
    return null;
  }

  /// **Emergência do anfitrião** (ação `avancar`/`avancar_cena`):
  /// força o avanço sem esperar voto/confirmação de todos — na
  /// escrita abre a votação, na votação avança a cena/fecha o
  /// confronto, na revelação/resultados passa direto. Não é o fluxo
  /// normal: revelação e resultados avançam pela confirmação de
  /// todos ([confirmAdvance]).
  String? forceAdvance(String playerId, DateTime now) {
    if (!_started) return 'A partida ainda não começou.';
    if (playerId != hostId) return 'Só o anfitrião pode avançar a fase.';
    // Saída de emergência do anfitrião: mesmo com alguém parado numa
    // cena, avança e o novo prazo começa com o relógio correndo (a
    // cena seguinte, ao abrir, pausa de novo pelo aviso da tela).
    _sceneReaders.clear();
    _pausedAt = null;
    switch (phase) {
      case FrasePhase.criacao:
        _finishCreation(now);
      case FrasePhase.escrita:
        _beginVoting(now);
      case FrasePhase.votacao:
        if (_currentConfronto == null) {
          _beginResults(now);
        } else {
          // Avança a cena: apresentação passo a passo, fecha a
          // votação, revela votos/pontos, próximo confronto.
          _advanceConfrontoStep(now);
        }
      case FrasePhase.resultados:
        _advanceFromResults(now);
      case FrasePhase.fim:
        return 'A partida já terminou.';
    }
    return null;
  }

  /// Ids dos vencedores (pode empatar; o Robô pode vencer, para
  /// vergonha geral). Se ninguém pontuou, a lista volta vazia.
  List<String> get winnerIds {
    var best = robotScore;
    for (final player in players) {
      if (player.score > best) best = player.score;
    }
    if (best <= 0) return const [];
    return [
      for (final player in players)
        if (player.score == best) player.id,
      if (robotScore == best && robotScore > 0) robotId,
    ];
  }

  /// Nomes dos vencedores, na ordem da sala (robô por último).
  List<String> get winnerNames => [for (final id in winnerIds) authorName(id)];

  List<Map<String, Object?>> _scoreboard(String playerId) {
    final entries = <Map<String, Object?>>[
      for (final player in players)
        {
          'id': player.id,
          'nome': player.name,
          'pontos': player.score,
          'pontosRodada': _roundPoints[player.id] ?? 0,
          'vitorias': player.seriesWins,
          'pontosSerie': player.seriesScore,
          'souEu': player.id == playerId,
          'robo': false,
        },
      if (robotScore > 0 || robotSeriesScore > 0)
        {
          'id': robotId,
          'nome': robotName,
          'pontos': robotScore,
          'pontosRodada': _robotRoundPoints,
          'vitorias': robotSeriesWins,
          'pontosSerie': robotSeriesScore,
          'souEu': false,
          'robo': true,
        },
    ];
    // Empates em ordem alfabética: placar igual em todos os celulares,
    // sem depender da ordem de entrada na sala.
    entries.sort((a, b) {
      final byPoints = (b['pontos'] as int).compareTo(a['pontos'] as int);
      if (byPoints != 0) return byPoints;
      return (a['nome'] as String).compareTo(b['nome'] as String);
    });
    // Posição de verdade: empatados dividem o degrau (1, 1, 3).
    for (final entry in entries) {
      entry['posicao'] =
          1 +
          entries
              .where((e) => (e['pontos'] as int) > (entry['pontos'] as int))
              .length;
    }
    return entries;
  }

  /// Placar da série: vitórias primeiro, pontos somados depois.
  List<Map<String, Object?>> _seriesBoard(String playerId) {
    final entries = <Map<String, Object?>>[
      for (final player in players)
        {
          'id': player.id,
          'nome': player.name,
          'vitorias': player.seriesWins,
          'pontosSerie': player.seriesScore,
          'souEu': player.id == playerId,
          'robo': false,
        },
      if (robotSeriesScore > 0 || robotSeriesWins > 0)
        {
          'id': robotId,
          'nome': robotName,
          'vitorias': robotSeriesWins,
          'pontosSerie': robotSeriesScore,
          'souEu': false,
          'robo': true,
        },
    ];
    entries.sort((a, b) {
      final byWins = (b['vitorias'] as int).compareTo(a['vitorias'] as int);
      if (byWins != 0) return byWins;
      final byPoints = (b['pontosSerie'] as int).compareTo(
        a['pontosSerie'] as int,
      );
      if (byPoints != 0) return byPoints;
      return (a['nome'] as String).compareTo(b['nome'] as String);
    });
    for (final entry in entries) {
      entry['posicao'] =
          1 +
          entries.where((e) {
            final wins = (e['vitorias'] as int).compareTo(
              entry['vitorias'] as int,
            );
            if (wins != 0) return wins > 0;
            return (e['pontosSerie'] as int) > (entry['pontosSerie'] as int);
          }).length;
    }
    return entries;
  }

  /// Desafio da rodada para a tela: quadro, regra, clima, tempos e
  /// limite. Os prompts em si são secretos por jogador e vão em
  /// `meusDesafios` na visão (por isso `prompt` aqui é nulo).
  Map<String, Object?> get desafioJson => {
    'formato': currentFormat.id,
    'nome': currentFormat.nome,
    'regra': currentFormat.regra,
    'prompt': null,
    'categoria': null,
    'polemica': false,
    'modo': config.modo,
    'clima': config.clima,
    'rodada': round,
    'totalRodadas': config.rounds,
    'ultimaRodada': isLastRound,
    'rodadaFinal': isFinalRound,
    'rodadaFinalDobro': config.rodadaFinalDobro,
    'multiplicadorPontos': pointsMultiplier,
    'roboAtivo': config.roboAtivo,
    'pontosPorVoto': config.pontosPorVoto,
    'bonusMaisVotada': config.bonusMaisVotada,
    'tempoEscrita': writeDurationSeconds,
    // Legado/ritmo: votação e resultados não têm relógio.
    'tempoVotacao': voteDurationSeconds,
    'votacaoSemRelogio': true,
    'resultadoPorConfirmacao': true,
    'respostaEnviadaTrava': true,
    'limiteCaracteres': answerLimit,
    'umaPalavra': currentFormat.umaPalavra,
    'itens': answerItems,
    'desafiosPorJogador': desafiosPorJogador,
    'confrontos': players.length,
    'criacaoFrases': config.criacaoFrases,
    'tempoCriacao': creationDurationSeconds,
  };

  /// Regras resumidas para a tela/guia não divergirem do motor:
  /// modo e catálogo de modos, mecânica um contra um, robô, dobro da
  /// final, pontuação configurada, tempos base, clima, categorias e
  /// quadros.
  Map<String, Object?> get rulesJson => {
    'minJogadores': minPlayers,
    'maxJogadores': maxPlayers,
    'modo': config.modo,
    'modoNome': config.infoModo.nome,
    'modoDescricao': config.infoModo.descricao,
    'modosDisponiveis': [for (final modo in FraseConfig.modos) modo.toJson()],
    'rodadas': config.rounds,
    'tempoEscritaBase': config.writeSeconds,
    'tempoVotacaoBase': config.voteSeconds,
    'tempoResultadosBase': config.resultsSeconds,
    'pontosPorVoto': config.pontosPorVoto,
    'bonusMaisVotada': config.bonusMaisVotada,
    'rodadaFinalDobro': config.rodadaFinalDobro,
    'multiplicadorRodadaFinal': config.rounds > 1 && config.rodadaFinalDobro
        ? 2
        : 1,
    'roboAtivo': config.roboAtivo,
    'criacaoFrases': config.criacaoFrases,
    'tempoCriacao': creationDurationSeconds,
    'maxCaracteresFraseCriada': maxCreatedPromptLength,
    // Regra do robô quando ele está ligado; com o robô desligado,
    // quem não responde fica sem resposta no confronto.
    'roboPontuaMetade': true,
    // Tempo só na hora de responder; o resto espera todo mundo.
    'tempoSoNaEscrita': true,
    'votacaoSemRelogio': true,
    'resultadoPorConfirmacao': true,
    'respostaEnviadaTrava': true,
    'maxCaracteresResposta': maxAnswerLength,
    'clima': config.clima,
    'climas': FraseConfig.climas,
    'categorias': categoriasAtivas,
    'configuracao': config.toJson(),
    // Mecânica um contra um: cada jogador responde 2 prompts, cada
    // prompt tem exatamente 2 autores, e a votação é confronto por
    // confronto, só com quem não é autor nele.
    'desafiosPorJogador': desafiosPorJogador,
    'autoresPorPrompt': desafiosPorJogador,
    'confrontosPorRodada': players.length,
    'bonusEmpateDividido': true,
    'quadros': [
      for (final formato in formatosDisponiveis)
        {
          'formato': formato.id,
          'nome': formato.nome,
          'regra': formato.regra,
          'limiteCaracteres': formato.limiteCaracteres,
          'tempoEscrita': (config.writeSeconds * formato.fatorEscrita * 1.5)
              .round(),
          'tempoVotacao': config.voteSeconds <= 0
              ? 0
              : max(10, (config.voteSeconds * formato.fatorVotacao).round()),
          'umaPalavra': formato.umaPalavra,
          'itens': formato.itens,
        },
    ],
  };

  /// Um desafio do jogador na visão de escrita: frase já com o nome
  /// substituído e a própria resposta, sem revelar o oponente nem
  /// quem mais tem a frase.
  Map<String, Object?> _meuDesafioJson(_Desafio desafio, String playerId) => {
    'id': desafio.id,
    'frase': desafio.frase,
    'categoria': desafio.categoria,
    'formato': desafio.formato,
    'itens': answerItems,
    'limiteCaracteres': answerLimit,
    'umaPalavra': currentFormat.umaPalavra,
    'comNome': desafio.comNome,
    'nomeCitado': desafio.nomeCitado,
    'minhaResposta': desafio.submitted[playerId],
    'respondido': desafio.submitted.containsKey(playerId),
    // Enviou, travou: a tela não oferece edição deste slot.
    'travado': desafio.submitted.containsKey(playerId),
    'editavel': !desafio.submitted.containsKey(playerId),
    // Texto do banco (com {nome}) para bots/resposta pronta acharem
    // as respostas escritas para esta frase.
    'textoOriginal': desafio.textoOriginal,
    'minhaPronta': desafio.submittedPronta.contains(playerId),
    'temRespostaPronta': _specificAnswers(desafio).isNotEmpty,
    // Frase da turma (criada agora ou guardada) não tem resposta
    // pronta; frase do banco oficial tem.
    'prontaDisponivel':
        !desafio.daTurma && _specificAnswers(desafio).isNotEmpty,
    'daTurma': desafio.daTurma,
  };

  /// Resposta revelada de um confronto fechado (autores, votos e
  /// pontos à mostra).
  Map<String, Object?> _respostaReveladaJson(
    _Desafio desafio,
    FraseAnswer answer,
    String playerId,
  ) {
    final maxVotes = desafio.answers.fold<int>(
      0,
      (best, a) => a.votes.length > best ? a.votes.length : best,
    );
    return {
      'id': answer.id,
      'texto': answer.text,
      'autor': authorName(answer.authorId),
      'autorId': answer.authorId,
      'donoId': answer.ownerId,
      'robo': answer.isRobot,
      'roboPontuou': answer.scoredForRobot,
      'minha': answer.ownerId == playerId,
      'votos': answer.votes.length,
      'votantes': [
        for (final voterId in answer.votes)
          {'id': voterId, 'nome': authorName(voterId)},
      ],
      'pronta': answer.pronta,
      'pontos': answer.pointsEarned,
      'pontosBrutos': answer.grossPoints,
      'ganhouBonus': answer.wonBonus,
      'vencedora':
          maxVotes > 0 && answer.votes.length == maxVotes && !desafio.empate,
      'voteiNela': answer.votes.contains(playerId),
    };
  }

  /// Confronto fechado e revelado, no formato de `ultimoConfronto` e
  /// da lista `confrontos` dos resultados.
  Map<String, Object?> _confrontoReveladoJson(
    _Desafio desafio,
    String playerId,
  ) => {
    'id': desafio.id,
    'frase': desafio.frase,
    'categoria': desafio.categoria,
    'formato': desafio.formato,
    'itens': answerItems,
    'comNome': desafio.comNome,
    'nomeCitado': desafio.nomeCitado,
    'daTurma': desafio.daTurma,
    // Quem inventou a frase, revelado junto com o confronto fechado.
    'criadaPor': desafio.criadaPorId == null
        ? null
        : authorName(desafio.criadaPorId!),
    'criadaPorId': desafio.criadaPorId,
    'empate': desafio.empate,
    'respostas': [
      for (final answer in desafio.displayAnswers)
        _respostaReveladaJson(desafio, answer, playerId),
    ],
  };

  /// Visão serializável do jogo para um jogador, sem vazar segredos:
  /// na escrita, cada um só vê os próprios 2 desafios (sem oponente);
  /// na votação, um confronto por vez, respostas anônimas na
  /// apresentação e na votação; autores só na revelação, depois
  /// que os votos fecham.
  Map<String, Object?> viewFor(String playerId, DateTime now) {
    final meusDesafios = [
      for (final desafio in _desafios)
        if (desafio.autorIds.contains(playerId)) desafio,
    ];
    final respostasEnviadas = _desafios.fold<int>(
      0,
      (sum, d) => sum + d.submitted.length,
    );
    final quantosResponderam = players
        .where((p) => _respondeuTudo(p.id))
        .length;
    final connected = _connectedPlayers;
    final confronto = _currentConfronto;
    String? meuVoto;
    var quantosVotaram = 0;
    var faltamVotar = 0;
    Map<String, Object?>? confrontoAtual;
    if (confronto != null) {
      for (final answer in confronto.answers) {
        if (answer.votes.contains(playerId)) meuVoto = answer.id;
      }
      final elegiveis = _eligibleVoters(confronto);
      quantosVotaram = elegiveis
          .where((p) => _votouNoConfronto(confronto, p.id))
          .length;
      faltamVotar = elegiveis
          .where((p) => p.connected && !_votouNoConfronto(confronto, p.id))
          .length;
      // Votos já revelados na cena (quem votou em quem, um a um).
      final votosRevelados = <Map<String, Object?>>[];
      if (_etapa == ConfrontoEtapa.revelacao) {
        for (final voterId in _revelacaoOrdem.take(_votosRevelados)) {
          for (final answer in confronto.answers) {
            if (answer.votes.contains(voterId)) {
              votosRevelados.add({
                'votanteId': voterId,
                'votante': authorName(voterId),
                'respostaId': answer.id,
                'autor': authorName(answer.authorId),
              });
            }
          }
        }
      }
      confrontoAtual = {
        'id': confronto.id,
        'indice': confrontoIndice,
        'total': confrontosTotal,
        'frase': confronto.frase,
        'categoria': confronto.categoria,
        'formato': confronto.formato,
        'itens': answerItems,
        'comNome': confronto.comNome,
        'nomeCitado': confronto.nomeCitado,
        'daTurma': confronto.daTurma,
        // Cena cinematográfica: apresentação (frase → respostas
        // anônimas) → votação anônima → revelação (autores, quem
        // votou em quem e pontos, tudo junto).
        'etapa': _etapa.name,
        'passo': _etapaPasso,
        'pontosRevelados':
            _etapa == ConfrontoEtapa.revelacao && _pontosRevelados,
        'votosRevelados': votosRevelados,
        'totalVotos': _revelacaoOrdem.length,
        'empate': confronto.empate,
        'possoVotar':
            _etapa == ConfrontoEtapa.votacao &&
            !confronto.autorIds.contains(playerId),
        'souAutor': confronto.autorIds.contains(playerId),
        'meuVoto': meuVoto,
        'respostas': [
          for (var i = 0; i < confronto.displayAnswers.length; i++)
            () {
              final answer = confronto.displayAnswers[i];
              // Autoria só depois dos votos (decisão do Cainã,
              // 2026-12-17): apresentação e votação são anônimas —
              // sem nome, id nem selo de robô que identifique quem
              // escreveu. O autor aparece só na revelação, junto
              // com quem votou em quem e os pontos.
              final autorRevelado = _etapa == ConfrontoEtapa.revelacao;
              final votosReveladosTotal =
                  _etapa == ConfrontoEtapa.revelacao && _pontosRevelados;
              return {
                'id': answer.id,
                'texto': answer.text,
                'minha': answer.ownerId == playerId,
                'autor': autorRevelado ? authorName(answer.authorId) : null,
                'autorId': autorRevelado ? answer.authorId : null,
                'robo': autorRevelado && answer.isRobot,
                'pronta': answer.pronta,
                'votos': votosReveladosTotal ? answer.votes.length : 0,
                'votosRevelados': votosRevelados
                    .where((v) => v['respostaId'] == answer.id)
                    .length,
                'pontos': votosReveladosTotal ? answer.pointsEarned : 0,
                'ganhouBonus': votosReveladosTotal && answer.wonBonus,
                'vencedora':
                    votosReveladosTotal &&
                    confronto.fechado &&
                    answer.wonBonus &&
                    !confronto.empate &&
                    answer.votes.isNotEmpty,
              };
            }(),
        ],
      };
    }
    // Confirmação para passar (revelação/resultados): quem já
    // confirmou, quem falta (só conectados travam) e a ação que a
    // tela manda. Avatar/cor a tela resolve por `jogadores`/`perfis`
    // (a sala e o solo enriquecem); aqui vão id + nome.
    final confirmacao = aguardandoConfirmacao
        ? <String, Object?>{
            'aguardando': true,
            'contexto': contextoConfirmacao,
            'acao': 'confirmar',
            'euConfirmei': _confirmacoes.contains(playerId),
            'confirmados': [
              for (final player in players)
                if (_confirmacoes.contains(player.id))
                  {
                    'id': player.id,
                    'nome': player.name,
                    'conectado': player.connected,
                    'souEu': player.id == playerId,
                  },
            ],
            'faltam': [
              for (final player in players)
                if (player.connected && !_confirmacoes.contains(player.id))
                  {
                    'id': player.id,
                    'nome': player.name,
                    'conectado': true,
                    'souEu': player.id == playerId,
                  },
            ],
            'totalConfirmados': connected
                .where((p) => _confirmacoes.contains(p.id))
                .length,
            'totalConectados': connected.length,
          }
        : null;
    final minhaCriacao = _criacaoDecisoes[playerId];
    final ultimo = _ultimoConfrontoIndex == null
        ? null
        : _confrontoReveladoJson(_desafios[_ultimoConfrontoIndex!], playerId);
    final emResultados =
        phase == FrasePhase.resultados || phase == FrasePhase.fim;
    return {
      'gameId': 'complete-a-frase',
      'fase': phase.name,
      'partida': matchNumber,
      'rodada': round,
      'totalRodadas': config.rounds,
      'ultimaRodada': isLastRound,
      'rodadaFinal': isFinalRound,
      'rodadaFinalDobro': config.rodadaFinalDobro,
      'multiplicadorPontos': pointsMultiplier,
      'modo': config.modo,
      'modoNome': config.infoModo.nome,
      'modoDescricao': config.infoModo.descricao,
      'modosDisponiveis': [for (final modo in FraseConfig.modos) modo.toJson()],
      'roboAtivo': config.roboAtivo,
      'criacaoFrases': config.criacaoFrases,
      // Fase de criação: quadros planejados para escolher, a própria
      // decisão e quantos já decidiram. Fora da criação, `null`.
      'criacao': phase == FrasePhase.criacao
          ? {
              'quadros': [
                for (final quadro in quadrosPlanejados)
                  {'id': quadro.id, 'nome': quadro.nome, 'regra': quadro.regra},
              ],
              'jaDecidi': _criacaoDecisoes.containsKey(playerId),
              'minhaFrase': minhaCriacao == null
                  ? null
                  : {
                      'texto': minhaCriacao.texto,
                      'quadroId': minhaCriacao.quadroId,
                    },
              'prontos': _criacaoDecisoes.length,
              'total': players.length,
              'tempoCriacao': creationDurationSeconds,
              'maxCaracteres': maxCreatedPromptLength,
            }
          : null,
      'pontosPorVoto': config.pontosPorVoto,
      'bonusMaisVotada': config.bonusMaisVotada,
      'configuracao': config.toJson(),
      'minJogadores': minPlayers,
      'maxJogadores': maxPlayers,
      // Compatibilidade: na escrita, a primeira frase do jogador; na
      // votação, a do confronto atual. O contrato novo é meusDesafios
      // + confrontoAtual.
      'frase':
          confronto?.frase ??
          (meusDesafios.isEmpty ? null : meusDesafios.first.frase),
      'categoria':
          confronto?.categoria ??
          (meusDesafios.isEmpty ? null : meusDesafios.first.categoria),
      'categoriasAtivas': categoriasAtivas,
      'clima': config.clima,
      'formato': currentFormat.id,
      'nomeDesafio': currentFormat.nome,
      'regraDesafio': currentFormat.regra,
      'limiteCaracteres': answerLimit,
      'umaPalavra': currentFormat.umaPalavra,
      'itens': answerItems,
      'desafio': desafioJson,
      'segundosRestantes': secondsLeft(now),
      // Relógio congelado enquanto alguém lê a cena explicativa.
      'relogioPausado': clockPaused,
      'lendoCena': _sceneReaders.length,
      // Tempo só na hora de responder (criação/escrita) e no ritmo
      // curto da apresentação; votação, revelação e resultados
      // são 0 = sem relógio, esperam voto/confirmação de todos.
      'tempoDaFase': switch (phase) {
        FrasePhase.criacao => creationDurationSeconds,
        FrasePhase.escrita => writeDurationSeconds,
        FrasePhase.votacao => switch (_etapa) {
          ConfrontoEtapa.apresentacao => _apresentacaoPassoDuration.inSeconds,
          ConfrontoEtapa.votacao => 0,
          ConfrontoEtapa.revelacao => 0,
        },
        FrasePhase.resultados => 0,
        FrasePhase.fim => 0,
      },
      'semRelogio':
          phase == FrasePhase.resultados ||
          phase == FrasePhase.fim ||
          (phase == FrasePhase.votacao &&
              _etapa != ConfrontoEtapa.apresentacao),
      // Confirmação para passar (ver `confirmacao`): atalhos planos
      // no mesmo padrão do Stop, para a tela não cavar o mapa.
      'aguardandoConfirmacao': aguardandoConfirmacao,
      'confirmacao': confirmacao,
      'confirmados': confirmados,
      'euConfirmei': _confirmacoes.contains(playerId),
      'faltamConfirmar': [
        for (final player in connected)
          if (!_confirmacoes.contains(player.id)) player.id,
      ],
      'etapaConfronto': phase == FrasePhase.votacao ? _etapa.name : null,
      'passoConfronto': phase == FrasePhase.votacao ? _etapaPasso : 0,
      'souAnfitriao': playerId == hostId,
      'jogadores': [
        for (final player in players)
          {
            'id': player.id,
            'nome': player.name,
            'pontos': player.score,
            'pontosRodada': _roundPoints[player.id] ?? 0,
            'vitorias': player.seriesWins,
            'pontosSerie': player.seriesScore,
            'souEu': player.id == playerId,
            'anfitriao': player.id == hostId,
            'conectado': player.connected,
            // Respondeu os 2 desafios / votou no confronto atual.
            'jaRespondeu': _respondeuTudo(player.id),
            'respostasEnviadas': _submittedCount(player.id),
            'jaVotou':
                confronto != null && _votouNoConfronto(confronto, player.id),
            'jaDecidiuCriacao': _criacaoDecisoes.containsKey(player.id),
            // Confirmou para passar da revelação/resultados.
            'confirmou': _confirmacoes.contains(player.id),
            'jaConfirmou': _confirmacoes.contains(player.id),
          },
      ],
      'meusDesafios': [
        for (final desafio in meusDesafios) _meuDesafioJson(desafio, playerId),
      ],
      'minhaResposta': meusDesafios.isEmpty
          ? null
          : meusDesafios.first.submitted[playerId],
      'respostasEnviadas': respostasEnviadas,
      // Escrita deste jogador: enviadas as duas, encerrou para ele
      // (sem confirmação extra), mesmo com a fase ainda aberta.
      'minhasRespostasEnviadas': _submittedCount(playerId),
      'termineiEscrita': _respondeuTudo(playerId),
      'totalRespostas': desafiosPorJogador * players.length,
      'quantosResponderam': quantosResponderam,
      'faltamResponder': connected.where((p) => !_respondeuTudo(p.id)).length,
      'confrontoAtual': confrontoAtual,
      'confrontoIndice': confrontoIndice,
      'confrontosTotal': confrontosTotal,
      'ultimoConfronto': ultimo,
      'quantosVotaram': quantosVotaram,
      'faltamVotar': faltamVotar,
      'totalJogadores': players.length,
      if (confrontoAtual != null) 'respostas': confrontoAtual['respostas'],
      'meuVoto': meuVoto,
      'confrontos': emResultados
          ? [
              for (final desafio in _desafios)
                _confrontoReveladoJson(desafio, playerId),
            ]
          : <Map<String, Object?>>[],
      if (emResultados)
        'resultados': [
          for (final desafio in _desafios)
            for (final answer in desafio.displayAnswers)
              {
                ..._respostaReveladaJson(desafio, answer, playerId),
                'desafioId': desafio.id,
                'frase': desafio.frase,
                'categoria': desafio.categoria,
              },
        ],
      'placar': _scoreboard(playerId),
      // Só a minha estatística (missões "sem pronta"); a dos outros
      // nunca viaja, para não entregar quem usou resposta pronta.
      'minhaEstatistica': {
        'usouPronta': _usaramPronta.contains(playerId),
        'respostasProprias': _respostasProprias[playerId] ?? 0,
      },
      'serie': _seriesBoard(playerId),
      'regras': rulesJson,
      if (phase == FrasePhase.fim) 'vencedores': winnerNames,
      if (phase == FrasePhase.fim) 'vencedoresIds': winnerIds,
    };
  }

  /// Estado completo serializável (para salvar/retomar a partida):
  /// prompts da rodada com nomes substituídos, atribuições, respostas
  /// por slot, confronto atual, votos e pontos.
  Map<String, Object?> toJson(DateTime now) => {
    'config': config.toJson(),
    'hostId': hostId,
    'started': _started,
    'phase': phase.name,
    'round': round,
    'matchNumber': matchNumber,
    'robotScore': robotScore,
    'robotSeriesWins': robotSeriesWins,
    'robotSeriesScore': robotSeriesScore,
    'seriesRecorded': _seriesRecorded,
    'secondsLeft': secondsLeft(now),
    'sceneReaders': _sceneReaders.toList(),
    'players': [
      for (final p in players)
        {
          'id': p.id,
          'name': p.name,
          'score': p.score,
          'connected': p.connected,
          'seriesWins': p.seriesWins,
          'seriesScore': p.seriesScore,
        },
    ],
    'formatDeck': _formatDeck,
    'lastFormatId': _lastFormatId,
    'roundFormatId': _roundFormatId,
    'plannedFormats': _plannedFormats,
    // Criação: decisões vigentes (null = pulou) e frases agendadas
    // por rodada, para retomar no meio da criação ou com frase
    // criada ainda por entrar.
    'criacaoDecisoes': {
      for (final entry in _criacaoDecisoes.entries)
        entry.key: entry.value?.toJson(),
    },
    'criadasAgendadas': {
      for (final entry in _criadasAgendadas.entries)
        '${entry.key}': [for (final criada in entry.value) criada.toJson()],
    },
    'frasesGuardadas': [
      for (final frase in _frasesGuardadas)
        {'texto': frase.texto, 'formato': frase.formato},
    ],
    'guardadasUsadas': _guardadasUsadas.toList(),
    'lastOpponentPairs': _lastOpponentPairs.toList(),
    'usedPromptIndexes': _usedPromptIndexes.toList(),
    'robotDecks': _robotDecks,
    'robotDeckIndexes': _robotDeckIndexes,
    'desafios': [
      for (final d in _desafios)
        {
          'id': d.id,
          'promptIndex': d.promptIndex,
          'textoOriginal': d.textoOriginal,
          'frase': d.frase,
          'categoria': d.categoria,
          'formato': d.formato,
          'polemica': d.polemica,
          'comNome': d.comNome,
          'nomeCitado': d.nomeCitado,
          'autorIds': d.autorIds,
          'criadaPorId': d.criadaPorId,
          'daTurma': d.daTurma,
          'submitted': d.submitted,
          'submittedPronta': d.submittedPronta.toList(),
          'displayOrder': d.displayOrder,
          'fechado': d.fechado,
          'answers': [
            for (final a in d.answers)
              {
                'id': a.id,
                'authorId': a.authorId,
                'ownerId': a.ownerId,
                'desafioId': a.desafioId,
                'text': a.text,
                'pronta': a.pronta,
                'votes': a.votes.toList(),
                'grossPoints': a.grossPoints,
                'pointsEarned': a.pointsEarned,
                'wonBonus': a.wonBonus,
                'scoredForRobot': a.scoredForRobot,
              },
          ],
        },
    ],
    'confrontoOrder': _confrontoOrder,
    'confrontoCursor': _confrontoCursor,
    'etapa': _etapa.name,
    'etapaPasso': _etapaPasso,
    'revelacaoOrdem': _revelacaoOrdem,
    'votosRevelados': _votosRevelados,
    'pontosRevelados': _pontosRevelados,
    'usedSpecificAnswers': {
      for (final e in _usedSpecificAnswers.entries) e.key: e.value.toList(),
    },
    'ultimoConfrontoIndex': _ultimoConfrontoIndex,
    'confirmacoes': _confirmacoes.toList(),
    'scoresApplied': _scoresApplied,
    'roundPoints': _roundPoints,
    'robotRoundPoints': _robotRoundPoints,
    // Compatibilidade com leitores antigos: primeiro prompt e
    // respostas achatadas.
    'currentPrompt': _desafios.isEmpty
        ? null
        : {
            'texto': _desafios.first.textoOriginal,
            'categoria': _desafios.first.categoria,
            'formato': _desafios.first.formato,
            'polemica': _desafios.first.polemica,
            'comNome': _desafios.first.comNome,
          },
    'submitted': {
      for (final player in players)
        if (_desafios.any((d) => d.submitted.containsKey(player.id)))
          player.id: _desafios
              .firstWhere((d) => d.submitted.containsKey(player.id))
              .submitted[player.id],
    },
    'answers': [
      for (final d in _desafios)
        for (final a in d.answers)
          {
            'id': a.id,
            'authorId': a.authorId,
            'text': a.text,
            'votes': a.votes.toList(),
            'pointsEarned': a.pointsEarned,
            'wonBonus': a.wonBonus,
            'scoredForRobot': a.scoredForRobot,
          },
    ],
  };

  /// Restaura um estado salvo; JSON de versões antigas (um prompt só,
  /// sem confrontos) continua legível com valores padrão: os desafios
  /// são reconstruídos em ciclo a partir do prompt salvo e as
  /// respostas/votos antigos são encaixados no primeiro slot do autor.
  factory CompleteFraseGame.fromJson(
    Map<String, Object?> json, {
    required DateTime now,
    Random? random,
    List<FrasePrompt>? frasesGuardadas,
  }) {
    final playersJson = (json['players'] as List? ?? const []).cast<Map>();
    final game = CompleteFraseGame(
      players: [
        for (final p in playersJson)
          (id: p['id'] as String, name: p['name'] as String),
      ],
      hostId: json['hostId'] as String,
      config: FraseConfig.fromJson(
        ((json['config'] as Map?) ?? const {}).cast<String, Object?>(),
      ),
      random: random,
      frasesGuardadas:
          frasesGuardadas ??
          [
            for (final frase
                in (json['frasesGuardadas'] as List? ?? const [])
                    .whereType<Map>())
              if (frase['texto'] is String && frase['formato'] is String)
                FrasePrompt(
                  frase['texto'] as String,
                  categoriaCriada,
                  formato: frase['formato'] as String,
                ),
          ],
    );
    game._started = json['started'] as bool? ?? true;
    game.phase =
        FrasePhase.values.asNameMap()[json['phase']] ?? FrasePhase.escrita;
    game.round = (_asInt(json['round']) ?? 1).clamp(1, game.config.rounds);
    game.matchNumber = _asInt(json['matchNumber']) ?? 1;
    game.robotScore = _asInt(json['robotScore']) ?? 0;
    game.robotSeriesWins = _asInt(json['robotSeriesWins']) ?? 0;
    game.robotSeriesScore = _asInt(json['robotSeriesScore']) ?? 0;
    game._seriesRecorded = json['seriesRecorded'] as bool? ?? false;
    for (var i = 0; i < playersJson.length; i++) {
      game.players[i].score = _asInt(playersJson[i]['score']) ?? 0;
      game.players[i].connected = playersJson[i]['connected'] as bool? ?? true;
      game.players[i].seriesWins = _asInt(playersJson[i]['seriesWins']) ?? 0;
      game.players[i].seriesScore = _asInt(playersJson[i]['seriesScore']) ?? 0;
    }
    game._formatDeck = [
      for (final id in (json['formatDeck'] as List? ?? const []))
        if (id is String) id,
    ];
    game._lastFormatId = json['lastFormatId'] as String?;
    game._roundFormatId = json['roundFormatId'] as String?;
    game._lastOpponentPairs = {
      for (final pair in (json['lastOpponentPairs'] as List? ?? const []))
        if (pair is String) pair,
    };
    game._usedPromptIndexes.addAll([
      for (final i in (json['usedPromptIndexes'] as List? ?? const []))
        if (_asInt(i) != null) _asInt(i)!,
    ]);
    // JSON antigo guardava só o último prompt usado.
    final lastPromptIndex = _asInt(json['lastPromptIndex']);
    if (lastPromptIndex != null && lastPromptIndex >= 0) {
      game._usedPromptIndexes.add(lastPromptIndex);
    }
    for (final entry in ((json['robotDecks'] as Map?) ?? const {}).entries) {
      game._robotDecks[entry.key as String] = [
        for (final i in (entry.value as List? ?? const []))
          if (_asInt(i) != null) _asInt(i)!,
      ];
    }
    for (final entry
        in ((json['robotDeckIndexes'] as Map?) ?? const {}).entries) {
      game._robotDeckIndexes[entry.key as String] = _asInt(entry.value) ?? 0;
    }
    game._roundPoints.addAll({
      for (final entry in ((json['roundPoints'] as Map?) ?? const {}).entries)
        entry.key as String: _asInt(entry.value) ?? 0,
    });
    game._robotRoundPoints = _asInt(json['robotRoundPoints']) ?? 0;
    game._scoresApplied =
        json['scoresApplied'] as bool? ??
        (game.phase == FrasePhase.resultados || game.phase == FrasePhase.fim);
    final planned = json['plannedFormats'];
    game._plannedFormats = planned is List
        ? [
            for (final id in planned)
              if (id is String) id,
          ]
        : null;
    FraseCriadaPartida? parseCriada(Object? value) {
      if (value is! Map) return null;
      final autorId = value['autorId'];
      final texto = value['texto'];
      final quadroId = value['quadroId'];
      if (autorId is! String || texto is! String || quadroId is! String) {
        return null;
      }
      return FraseCriadaPartida(
        autorId: autorId,
        texto: texto,
        quadroId: quadroId,
      );
    }

    for (final entry
        in ((json['criacaoDecisoes'] as Map?) ?? const {}).entries) {
      if (entry.key is String && game.playerById(entry.key as String) != null) {
        game._criacaoDecisoes[entry.key as String] = parseCriada(entry.value);
      }
    }
    for (final entry
        in ((json['criadasAgendadas'] as Map?) ?? const {}).entries) {
      final rodada = int.tryParse('${entry.key}');
      if (rodada == null || entry.value is! List) continue;
      game._criadasAgendadas[rodada] = [
        for (final criada in entry.value as List)
          if (parseCriada(criada) != null) parseCriada(criada)!,
      ];
    }
    game._guardadasUsadas.addAll([
      for (final chave in (json['guardadasUsadas'] as List? ?? const []))
        if (chave is String) chave,
    ]);

    FraseAnswer parseAnswer(Map a, String desafioId, String ownerId) =>
        FraseAnswer(
            id: a['id'] as String? ?? '',
            authorId: a['authorId'] as String? ?? ownerId,
            ownerId: a['ownerId'] as String? ?? ownerId,
            desafioId: a['desafioId'] as String? ?? desafioId,
            text: a['text'] as String? ?? '',
            pronta: a['pronta'] as bool? ?? false,
          )
          ..votes.addAll((a['votes'] as List? ?? const []).whereType<String>())
          ..grossPoints =
              _asInt(a['grossPoints']) ?? _asInt(a['pointsEarned']) ?? 0
          ..pointsEarned = _asInt(a['pointsEarned']) ?? 0
          ..wonBonus = a['wonBonus'] as bool? ?? false
          ..scoredForRobot = a['scoredForRobot'] as bool? ?? false;

    final desafiosJson = (json['desafios'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    if (game.phase == FrasePhase.criacao && desafiosJson.isEmpty) {
      // Salvo no meio da criação: ainda não há desafios, só decisões.
      game._desafios = [];
      game._confrontoOrder = [];
      game._confrontoCursor = 0;
    } else if (desafiosJson.isNotEmpty) {
      game._desafios = [
        for (final d in desafiosJson)
          () {
            final autorIds = [
              for (final id in (d['autorIds'] as List? ?? const []))
                if (id is String) id,
            ];
            final desafio = _Desafio(
              id: d['id'] as String? ?? '',
              promptIndex: _asInt(d['promptIndex']) ?? -1,
              textoOriginal: d['textoOriginal'] as String? ?? '',
              frase:
                  d['frase'] as String? ?? d['textoOriginal'] as String? ?? '',
              categoria: d['categoria'] as String? ?? '',
              formato: d['formato'] as String? ?? 'completar',
              polemica: d['polemica'] as bool? ?? false,
              comNome: d['comNome'] as bool? ?? false,
              nomeCitado: d['nomeCitado'] as String?,
              autorIds: autorIds,
              criadaPorId: d['criadaPorId'] as String?,
              daTurma: d['daTurma'] as bool? ?? false,
            );
            desafio.submitted.addEntries(
              ((d['submitted'] as Map?) ?? const {}).entries
                  .where((e) => e.key is String && e.value is String)
                  .map((e) => MapEntry(e.key as String, e.value as String)),
            );
            desafio.submittedPronta.addAll(
              (d['submittedPronta'] as List? ?? const []).whereType<String>(),
            );
            desafio.answers = [
              for (final a
                  in (d['answers'] as List? ?? const []).whereType<Map>())
                parseAnswer(
                  a,
                  desafio.id,
                  a['ownerId'] as String? ??
                      (autorIds.isEmpty ? '' : autorIds.first),
                ),
            ];
            desafio.displayOrder = [
              for (final id in (d['displayOrder'] as List? ?? const []))
                if (id is String) id,
            ];
            if (desafio.displayOrder.isEmpty) {
              desafio.displayOrder = [for (final a in desafio.answers) a.id];
            }
            desafio.fechado = d['fechado'] as bool? ?? false;
            return desafio;
          }(),
      ];
      game._confrontoOrder = [
        for (final i in (json['confrontoOrder'] as List? ?? const []))
          if (_asInt(i) != null &&
              _asInt(i)! >= 0 &&
              _asInt(i)! < game._desafios.length)
            _asInt(i)!,
      ];
      if (game._confrontoOrder.isEmpty && game.phase != FrasePhase.escrita) {
        game._confrontoOrder = [
          for (var i = 0; i < game._desafios.length; i++)
            if (game._desafios[i].answers.isNotEmpty) i,
        ];
      }
      game._confrontoCursor = (_asInt(json['confrontoCursor']) ?? 0).clamp(
        0,
        game._confrontoOrder.length,
      );
      game._etapa =
          ConfrontoEtapa.values.asNameMap()[json['etapa']] ??
          ConfrontoEtapa.apresentacao;
      game._etapaPasso = _asInt(json['etapaPasso']) ?? 0;
      game._revelacaoOrdem = [
        for (final id in (json['revelacaoOrdem'] as List? ?? const []))
          if (id is String) id,
      ];
      game._votosRevelados = _asInt(json['votosRevelados']) ?? 0;
      game._pontosRevelados = json['pontosRevelados'] as bool? ?? false;
      final ultimo = _asInt(json['ultimoConfrontoIndex']);
      game._ultimoConfrontoIndex =
          ultimo != null && ultimo >= 0 && ultimo < game._desafios.length
          ? ultimo
          : null;
    } else {
      // JSON antigo: um prompt para a rodada inteira. Reconstrói os
      // desafios em ciclo com esse prompt e encaixa respostas/votos.
      final prompt = json['currentPrompt'] as Map?;
      final texto = prompt?['texto'] as String? ?? game._prompts.first.texto;
      final categoria =
          prompt?['categoria'] as String? ?? game._prompts.first.categoria;
      final formato = prompt?['formato'] as String? ?? 'completar';
      game._roundFormatId ??= formato;
      final ids = [for (final p in game.players) p.id];
      game._desafios = [
        for (var i = 0; i < ids.length; i++)
          _Desafio(
            id: 'p${game.matchNumber}r${game.round}d$i',
            promptIndex: lastPromptIndex ?? -1,
            textoOriginal: texto,
            frase: texto,
            categoria: categoria,
            formato: formato,
            polemica: prompt?['polemica'] as bool? ?? false,
            comNome: prompt?['comNome'] as bool? ?? false,
            nomeCitado: null,
            autorIds: [ids[i], ids[(i + 1) % ids.length]],
          ),
      ];
      final submitted = ((json['submitted'] as Map?) ?? const {}).entries.where(
        (e) => e.key is String && e.value is String,
      );
      for (final entry in submitted) {
        for (final desafio in game._desafios) {
          if (desafio.autorIds.contains(entry.key) &&
              !desafio.submitted.containsKey(entry.key)) {
            desafio.submitted[entry.key as String] = entry.value as String;
            break;
          }
        }
      }
      for (final a in (json['answers'] as List? ?? const []).whereType<Map>()) {
        final authorId = a['authorId'] as String? ?? '';
        _Desafio? alvo;
        for (final desafio in game._desafios) {
          final slotLivre = desafio.autorIds.any(
            (owner) =>
                !desafio.answers.any((answer) => answer.ownerId == owner),
          );
          if (!slotLivre) continue;
          if (desafio.autorIds.contains(authorId)) {
            alvo = desafio;
            break;
          }
          alvo ??= desafio;
        }
        if (alvo == null) continue;
        final owner = alvo.autorIds.contains(authorId)
            ? authorId
            : alvo.autorIds.firstWhere(
                (id) => !alvo!.answers.any((answer) => answer.ownerId == id),
                orElse: () => alvo!.autorIds.first,
              );
        alvo.answers.add(parseAnswer(a, alvo.id, owner));
        alvo.displayOrder = [for (final answer in alvo.answers) answer.id];
      }
      game._confrontoOrder = [
        for (var i = 0; i < game._desafios.length; i++)
          if (game._desafios[i].answers.isNotEmpty) i,
      ];
      game._confrontoCursor = 0;
      if (game.phase == FrasePhase.resultados || game.phase == FrasePhase.fim) {
        for (final desafio in game._desafios) {
          desafio.fechado = desafio.answers.isNotEmpty;
        }
        game._confrontoCursor = game._confrontoOrder.length;
        game._ultimoConfrontoIndex = game._confrontoOrder.isEmpty
            ? null
            : game._confrontoOrder.last;
      }
    }
    game._roundFormatId ??= game._desafios.isEmpty
        ? 'completar'
        : game._desafios.first.formato;
    game._lastFormatId ??= game._roundFormatId;
    if (game._lastOpponentPairs.isEmpty) {
      game._lastOpponentPairs = {
        for (final desafio in game._desafios)
          if (desafio.autorIds.length == 2)
            _pairKey(desafio.autorIds[0], desafio.autorIds[1]),
      };
    }
    game._confirmacoes.addAll([
      for (final id in (json['confirmacoes'] as List? ?? const []))
        if (id is String && game.playerById(id) != null) id,
    ]);
    final left = _asInt(json['secondsLeft']) ?? 0;
    // Votação (fora a apresentação), revelação e resultados não têm
    // relógio: save antigo com prazo nessas etapas volta sem prazo,
    // esperando voto/confirmação como manda o fluxo atual.
    final semRelogio =
        game.phase == FrasePhase.fim ||
        game.phase == FrasePhase.resultados ||
        (game.phase == FrasePhase.votacao &&
            game._etapa != ConfrontoEtapa.apresentacao);
    game._deadline = semRelogio ? null : now.add(Duration(seconds: left));
    // Salvo no meio da leitura da cena: restaura já pausado, com o
    // tempo congelado até o último leitor avançar.
    game._sceneReaders.addAll([
      for (final id in (json['sceneReaders'] as List? ?? const []))
        if (id is String && game.playerById(id) != null) id,
    ]);
    if (game._sceneReaders.isNotEmpty) game._pausedAt = now;
    for (final entry
        in ((json['usedSpecificAnswers'] as Map?) ?? const {}).entries) {
      if (entry.key is String) {
        game._usedSpecificAnswers[entry.key as String] = {
          for (final v in (entry.value as List? ?? const []))
            if (v is String) v,
        };
      }
    }
    return game;
  }
}

/// Aresta do fluxo máximo do pareamento com exclusão do autor.
class _FlowEdge {
  _FlowEdge(this.to, this.cap, this.rev);

  final int to;
  int cap;
  final int rev;
}

/// Forma comparável de uma continuação: minúsculas, sem acentos e só
/// letras/números, para "Culpa do Wi-Fi!" e "culpa do wifi" colidirem.
String _normalizeForCompare(String text) {
  const accents = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    final plain = accents[char] ?? char;
    if (RegExp(r'[a-z0-9]').hasMatch(plain)) buffer.write(plain);
  }
  return buffer.toString();
}
