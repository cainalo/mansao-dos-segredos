/// Motor puro do jogo **Stop** (adedonha) da Turmora.
///
/// Cada rodada sorteia uma **letra** e um conjunto de **categorias**
/// do tema escolhido (clássico, família, polêmica ou criativa), sem
/// repetir letra nem categoria na partida enquanto houver inéditas.
/// Todo mundo escreve ao mesmo tempo, cada um só vendo as próprias
/// respostas. Quem preencher **todas** as categorias pode gritar
/// **STOP**: os outros ganham uma contagem de graça curta para
/// terminar o que estavam escrevendo e a escrita fecha. O tempo
/// limite também fecha a escrita.
///
/// **Enviar é enviar** (regra geral da Turmora, 2026-12-17): dar
/// STOP/enviar encerra a participação da pessoa na escrita de vez —
/// respostas travadas, sem edição posterior e sem confirmação geral
/// da escrita (a confirmação de todos vale só para
/// validação/placar). Quem não deu STOP fica com as respostas como
/// estavam ao fim do tempo/graça, também travadas.
///
/// Depois vem a **validação**, categoria por categoria, com as
/// respostas reveladas **sem dizer quem escreveu** (regra do
/// Cainã, 2026-12-17): respostas iguais (comparação sem
/// acento/caixa/espaço) aparecem **uma única vez**, agrupadas —
/// se o grupo vale, vale para todos os autores; se não vale, não
/// vale para nenhum. A visão da validação não traz nome, avatar,
/// cor nem id de autor, e a ordem dos cards é embaralhada de
/// forma estável (não segue a ordem da mesa). **Sem botões
/// vale/não vale**: todo grupo respondido já nasce válido —
/// exceção: resposta só com a letra inicial (ex.: só "T") nasce
/// inválida — e quem não respondeu nem aparece na validação.
/// Clicar num card marca (e clicar de novo desmarca) a
/// **inversão** do grupo inteiro: derrubar o válido ou recuperar
/// o inválido. Quem escreveu aquela resposta não vota nela; a
/// maioria dos demais votantes decide o estado final a partir do
/// padrão; empate mantém o padrão.
///
/// **Tempo só na hora de responder** (regra geral da Turmora,
/// 2026-12-17): a escrita tem tempo limite, STOP e graça; a
/// validação (categoria por categoria) e o placar da rodada **não**
/// avançam por tempo nem só pelo anfitrião — cada jogador confirma
/// que viu/votou ([StopGame.confirm]) e a etapa só passa quando
/// todos os conectados confirmarem. Desconectado não conta e não
/// trava. O avanço do anfitrião ([StopGame.advance]) fica só como
/// saída de emergência.
///
/// **Pontuação** (configurável): resposta válida e única vale
/// [StopConfig.pontosUnica], válida mas repetida (comparação sem
/// acento/caixa) vale [StopConfig.pontosRepetida], inválida ou vazia
/// vale 0. Quem deu STOP ganha [StopConfig.bonusStop] se **todas**
/// as respostas dele forem válidas. A última rodada vale em dobro.
/// No fim, pódio e revanche mantendo os jogadores.
///
/// As cenas explicativas **pausam o relógio** enquanto estiverem
/// abertas em qualquer celular ([StopGame.setSceneOpen]), como no
/// Complete a frase: o prazo só volta a correr quando o último
/// jogador toca para avançar, e quem desconectou não trava a turma.
///
/// **Personalização ampla** (2026-12-17): o anfitrião monta a lista
/// da partida em [StopConfig] — categorias prontas escolhidas a dedo
/// ([StopConfig.categoriasEscolhidasIds]), categorias criadas pela
/// turma ([StopConfig.categoriasTurma]) e/ou o sorteio do tema
/// ([StopConfig.incluirCategoriasDoBanco]), além de rodadas, tempo,
/// categorias por rodada, tema/modo e letras difíceis. Categoria da
/// turma entra no sorteio como as prontas, com vaga reservada entre
/// as inéditas (até metade da rodada) para aparecer logo. Durante a
/// partida (ou antes dela), qualquer jogador pode **sugerir** uma
/// categoria ([StopGame.sugerirCategoria]); a do anfitrião entra
/// direto, a dos outros espera aprovação dele
/// ([StopGame.aprovarSugestao]) e vale a partir da próxima rodada.
///
/// O motor não conhece rede nem relógio do sistema: quem chama passa
/// o instante atual (`now`) nas ações e em [StopGame.tick], o que
/// deixa os testes determinísticos. O banco de categorias vem de
/// `lib/data/stop_categories.dart`, mas pode ser injetado
/// ([StopGame.categorias]) para testes e partidas especiais.
library;

import 'dart:math';

import '../data/stop_categories.dart';

/// Fases da partida. `aguardando` é só antes do [StopGame.start].
enum StopFase { aguardando, escrita, validacao, placar, fim }

/// Um jogador da partida. [personagem] e [cor] são índices nos
/// catálogos de personalização (12 personagens e 9 cores, na ordem
/// de `lib/ui/player_avatar.dart`); quem monta a partida (solo ou
/// sala) converte os ids de perfil para esses índices.
class StopJogador {
  const StopJogador({
    required this.id,
    required this.nome,
    this.personagem = 0,
    this.cor = 0,
    this.isBot = false,
    this.estilo = '',
  });

  final String id;
  final String nome;
  final int personagem;
  final int cor;
  final bool isBot;

  /// Estilo personalizado do avatar, no formato codificado da sala;
  /// vazio = sem personalização extra.
  final String estilo;
}

/// Uma categoria **criada pela turma** (não está no banco pronto):
/// só tem nome — quem responde inventa, e a validação da mesa decide
/// o que vale, como nas prontas. O [id] é estável e começa com
/// `turma_` (gerado do nome por [idCategoriaTurma] quando vazio ou
/// inválido na sanitização), para nunca colidir com id do banco.
/// [autorId] é quem sugeriu/criou, quando conhecido.
class StopCategoriaTurma {
  const StopCategoriaTurma({this.id = '', required this.nome, this.autorId});

  final String id;
  final String nome;
  final String? autorId;

  /// Versão segura (nome aparado e válido, id gerado se preciso) ou
  /// `null` se o nome não serve como categoria.
  StopCategoriaTurma? sanitizada() {
    final limpo = sanitizarNomeCategoriaTurma(nome);
    if (limpo == null) return null;
    final idLimpo = id.trim().toLowerCase();
    return StopCategoriaTurma(
      id: RegExp(r'^turma_[a-z0-9_]+$').hasMatch(idLimpo)
          ? idLimpo
          : idCategoriaTurma(limpo),
      nome: limpo,
      autorId: (autorId == null || autorId!.trim().isEmpty)
          ? null
          : autorId!.trim(),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'nome': nome,
    if (autorId != null) 'autorId': autorId,
  };

  /// Lê de JSON tolerante (rede/config antiga): `null` se inválida.
  static StopCategoriaTurma? fromJson(Object? json) {
    if (json is String) {
      return StopCategoriaTurma(nome: json).sanitizada();
    }
    if (json is! Map) return null;
    final nome = json['nome'] ?? json['texto'];
    if (nome is! String) return null;
    final id = json['id'];
    final autorId = json['autorId'];
    return StopCategoriaTurma(
      id: id is String ? id : '',
      nome: nome,
      autorId: autorId is String ? autorId : null,
    ).sanitizada();
  }

  @override
  bool operator ==(Object other) =>
      other is StopCategoriaTurma &&
      other.id == id &&
      other.nome == nome &&
      other.autorId == autorId;

  @override
  int get hashCode => Object.hash(id, nome, autorId);
}

/// Tamanho máximo do nome de uma categoria da turma.
const int maxNomeCategoriaTurma = 40;

/// Nome de categoria da turma aparado e válido, ou `null`: precisa
/// de 2 a [maxNomeCategoriaTurma] caracteres e pelo menos uma letra.
String? sanitizarNomeCategoriaTurma(String nome) {
  final limpo = nome.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (limpo.length < 2 || limpo.length > maxNomeCategoriaTurma) return null;
  if (!RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ]').hasMatch(limpo)) return null;
  return limpo;
}

/// Id estável de uma categoria da turma a partir do nome, sem acento
/// nem caixa: "Desculpa esfarrapada" → `turma_desculpa_esfarrapada`.
String idCategoriaTurma(String nome) {
  final slug = normalizarRespostaStop(nome).replaceAll(' ', '_');
  return 'turma_${slug.isEmpty ? 'categoria' : slug}';
}

/// Uma sugestão de categoria feita por um jogador, esperando (ou já
/// tendo recebido) a decisão do anfitrião. [status] é `pendente`,
/// `aprovada` ou `recusada`.
class StopSugestaoCategoria {
  const StopSugestaoCategoria({
    required this.id,
    required this.nome,
    required this.autorId,
    required this.status,
  });

  final String id;
  final String nome;
  final String autorId;
  final String status;

  bool get pendente => status == 'pendente';
  bool get aprovada => status == 'aprovada';
}

/// Configuração da partida, escolhida pelo anfitrião.
class StopConfig {
  const StopConfig({
    this.rodadas = 5,
    int? segundosEscrita,
    this.categoriasPorRodada = 6,
    String tema = temaClassico,
    this.letrasDificeis = false,
    this.segundosValidacao = 45,
    this.gracaSegundos = 5,
    this.pontosUnica = 10,
    this.pontosRepetida = 5,
    this.bonusStop = 5,
    this.categoriasEscolhidasIds = const [],
    this.categoriasTurma = const [],
    this.incluirCategoriasDoBanco = true,
    // Aliases da tela de configurações: `modo` é o tema (modos de
    // ritmo como relâmpago/maratona caem no tema clássico, pois
    // rodadas/tempo já vêm ajustados) e `tempoEscrita` é o tempo de
    // escrita. Campo explícito do contrato vence o alias.
    String? modo,
    int? tempoEscrita,
  }) : segundosEscrita = segundosEscrita ?? tempoEscrita ?? 90,
       tema = modo ?? tema;

  static const String temaClassico = 'classico';
  static const String temaFamilia = 'familia';
  static const String temaPolemica = 'polemica';
  static const String temaCriativa = 'criativa';

  /// Temas sorteáveis, na ordem de exibição.
  static const List<String> temas = [
    temaClassico,
    temaFamilia,
    temaPolemica,
    temaCriativa,
  ];

  final int rodadas;
  final int segundosEscrita;
  final int categoriasPorRodada;

  /// Tema das categorias: um de [temas] (inválido cai no clássico).
  final String tema;

  /// Letras difíceis (K, W, X, Y, Z…) entram no sorteio.
  final bool letrasDificeis;

  /// Mantido por compatibilidade (configurações e JSON antigos):
  /// **sem efeito de avanço** — a validação não tem relógio, só
  /// avança quando todos confirmarem (ver [StopGame.confirm]).
  final int segundosValidacao;

  /// Contagem de graça depois do STOP, para os outros terminarem.
  final int gracaSegundos;

  final int pontosUnica;
  final int pontosRepetida;
  final int bonusStop;

  /// Categorias prontas escolhidas a dedo pelo anfitrião (ids do
  /// banco). Vazio = sem escolha explícita: vale o sorteio do tema
  /// (se [incluirCategoriasDoBanco]). Com ids, a lista da partida é
  /// exatamente essas prontas + [categoriasTurma] — o tema não
  /// completa com outras. Id desconhecido é ignorado no sorteio.
  final List<String> categoriasEscolhidasIds;

  /// Categorias criadas pela turma que já entram na partida
  /// (guardadas no aparelho e/ou aprovadas pelo anfitrião antes de
  /// começar). Misturam com as prontas no mesmo sorteio.
  final List<StopCategoriaTurma> categoriasTurma;

  /// `true` (padrão): sem [categoriasEscolhidasIds], o pool inclui
  /// as prontas do tema misturadas às da turma. `false`: só as da
  /// turma (e as escolhidas a dedo, se houver) — partida só com
  /// categorias inventadas. Se isso deixar o pool vazio, o motor
  /// volta ao tema para a partida não travar.
  final bool incluirCategoriasDoBanco;

  /// Alias de [tema] para a tela de configurações.
  String get modo => tema;

  /// Alias de [segundosEscrita] para a tela de configurações.
  int get tempoEscrita => segundosEscrita;

  StopConfig copyWith({
    int? rodadas,
    int? segundosEscrita,
    int? categoriasPorRodada,
    String? tema,
    bool? letrasDificeis,
    int? segundosValidacao,
    int? gracaSegundos,
    int? pontosUnica,
    int? pontosRepetida,
    int? bonusStop,
    List<String>? categoriasEscolhidasIds,
    List<StopCategoriaTurma>? categoriasTurma,
    bool? incluirCategoriasDoBanco,
  }) => StopConfig(
    rodadas: rodadas ?? this.rodadas,
    segundosEscrita: segundosEscrita ?? this.segundosEscrita,
    categoriasPorRodada: categoriasPorRodada ?? this.categoriasPorRodada,
    tema: tema ?? this.tema,
    letrasDificeis: letrasDificeis ?? this.letrasDificeis,
    segundosValidacao: segundosValidacao ?? this.segundosValidacao,
    gracaSegundos: gracaSegundos ?? this.gracaSegundos,
    pontosUnica: pontosUnica ?? this.pontosUnica,
    pontosRepetida: pontosRepetida ?? this.pontosRepetida,
    bonusStop: bonusStop ?? this.bonusStop,
    categoriasEscolhidasIds:
        categoriasEscolhidasIds ?? this.categoriasEscolhidasIds,
    categoriasTurma: categoriasTurma ?? this.categoriasTurma,
    incluirCategoriasDoBanco:
        incluirCategoriasDoBanco ?? this.incluirCategoriasDoBanco,
  );

  /// Versão segura da configuração: valores fora do razoável são
  /// presos a limites jogáveis em vez de quebrarem a partida. Tempos
  /// zerados continuam permitidos (a fase encerra na hora).
  StopConfig sanitized() => StopConfig(
    rodadas: rodadas.clamp(1, 20),
    segundosEscrita: segundosEscrita.clamp(0, 600),
    categoriasPorRodada: categoriasPorRodada.clamp(1, 12),
    tema: switch (tema.trim().toLowerCase()) {
      temaFamilia => temaFamilia,
      temaPolemica || 'polemico' => temaPolemica,
      temaCriativa => temaCriativa,
      _ => temaClassico,
    },
    letrasDificeis: letrasDificeis,
    segundosValidacao: segundosValidacao.clamp(0, 300),
    gracaSegundos: gracaSegundos.clamp(0, 30),
    pontosUnica: pontosUnica.clamp(0, 1000),
    pontosRepetida: pontosRepetida.clamp(0, 1000),
    bonusStop: bonusStop.clamp(0, 1000),
    categoriasEscolhidasIds: _sanitizarIds(categoriasEscolhidasIds),
    categoriasTurma: _sanitizarTurma(categoriasTurma),
    incluirCategoriasDoBanco: incluirCategoriasDoBanco,
  );

  static List<String> _sanitizarIds(List<String> ids) {
    final vistos = <String>{};
    return List.unmodifiable(
      [
        for (final id in ids)
          if (id.trim().isNotEmpty && vistos.add(id.trim())) id.trim(),
      ].take(40),
    );
  }

  static List<StopCategoriaTurma> _sanitizarTurma(
    List<StopCategoriaTurma> categorias,
  ) {
    final nomes = <String>{};
    final ids = <String>{};
    final limpas = <StopCategoriaTurma>[];
    for (final categoria in categorias) {
      final limpa = categoria.sanitizada();
      if (limpa == null) continue;
      // Dedupe por nome normalizado e por id: "Animal" e "animal "
      // são a mesma categoria da turma.
      if (!nomes.add(normalizarRespostaStop(limpa.nome))) continue;
      if (!ids.add(limpa.id)) continue;
      limpas.add(limpa);
      if (limpas.length >= maxCategoriasTurma) break;
    }
    return List.unmodifiable(limpas);
  }

  /// Teto de categorias da turma numa partida.
  static const int maxCategoriasTurma = 24;

  Map<String, Object?> toJson() => {
    'rodadas': rodadas,
    'segundosEscrita': segundosEscrita,
    'categoriasPorRodada': categoriasPorRodada,
    'tema': tema,
    'letrasDificeis': letrasDificeis,
    'segundosValidacao': segundosValidacao,
    'gracaSegundos': gracaSegundos,
    'pontosUnica': pontosUnica,
    'pontosRepetida': pontosRepetida,
    'bonusStop': bonusStop,
    'categoriasEscolhidasIds': categoriasEscolhidasIds,
    'categoriasTurma': [for (final c in categoriasTurma) c.toJson()],
    'incluirCategoriasDoBanco': incluirCategoriasDoBanco,
  };

  factory StopConfig.fromJson(Map<String, Object?> json) => StopConfig(
    rodadas: _asInt(json['rodadas']) ?? 5,
    segundosEscrita: _asInt(json['segundosEscrita']) ?? 90,
    categoriasPorRodada: _asInt(json['categoriasPorRodada']) ?? 6,
    tema: json['tema'] is String ? json['tema'] as String : temaClassico,
    letrasDificeis: json['letrasDificeis'] == true,
    segundosValidacao: _asInt(json['segundosValidacao']) ?? 45,
    gracaSegundos: _asInt(json['gracaSegundos']) ?? 5,
    pontosUnica: _asInt(json['pontosUnica']) ?? 10,
    pontosRepetida: _asInt(json['pontosRepetida']) ?? 5,
    bonusStop: _asInt(json['bonusStop']) ?? 5,
    categoriasEscolhidasIds: [
      if (json['categoriasEscolhidasIds'] is List)
        for (final id in json['categoriasEscolhidasIds'] as List)
          if (id is String) id,
    ],
    categoriasTurma: [
      if (json['categoriasTurma'] is List)
        for (final item in json['categoriasTurma'] as List)
          ?StopCategoriaTurma.fromJson(item),
    ],
    incluirCategoriasDoBanco: json['incluirCategoriasDoBanco'] != false,
  ).sanitized();

  @override
  bool operator ==(Object other) =>
      other is StopConfig &&
      other.rodadas == rodadas &&
      other.segundosEscrita == segundosEscrita &&
      other.categoriasPorRodada == categoriasPorRodada &&
      other.tema == tema &&
      other.letrasDificeis == letrasDificeis &&
      other.segundosValidacao == segundosValidacao &&
      other.gracaSegundos == gracaSegundos &&
      other.pontosUnica == pontosUnica &&
      other.pontosRepetida == pontosRepetida &&
      other.bonusStop == bonusStop &&
      _listasIguais(other.categoriasEscolhidasIds, categoriasEscolhidasIds) &&
      _listasIguais(other.categoriasTurma, categoriasTurma) &&
      other.incluirCategoriasDoBanco == incluirCategoriasDoBanco;

  @override
  int get hashCode => Object.hash(
    rodadas,
    segundosEscrita,
    categoriasPorRodada,
    tema,
    letrasDificeis,
    segundosValidacao,
    gracaSegundos,
    pontosUnica,
    pontosRepetida,
    bonusStop,
    Object.hashAll(categoriasEscolhidasIds),
    Object.hashAll(categoriasTurma),
    incluirCategoriasDoBanco,
  );
}

bool _listasIguais<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// JSON de rede pode trazer `5.0` onde esperamos `5`: aceita os dois.
int? _asInt(Object? value) => value is num ? value.toInt() : null;

const Map<String, String> _acentos = {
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

/// Texto normalizado para comparação: minúsculas, sem acento, só
/// letras/números/espaço simples. É assim que "Árvore", "arvore" e
/// " ÁRVORE " contam como a mesma resposta repetida.
String normalizarRespostaStop(String texto) {
  final buffer = StringBuffer();
  for (final char in texto.toLowerCase().split('')) {
    final plain = _acentos[char] ?? char;
    buffer.write(RegExp(r'[a-z0-9]').hasMatch(plain) ? plain : ' ');
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Inicial normalizada (maiúscula, sem acento) da primeira letra ou
/// número do texto; `''` se não houver nenhum.
String stopInicial(String texto) {
  final normalizado = normalizarRespostaStop(texto);
  if (normalizado.isEmpty) return '';
  return normalizado[0].toUpperCase();
}

/// Pool de categorias de uma configuração: prontas escolhidas a
/// dedo ou do tema (ver [StopConfig]) + categorias da turma
/// ([turmaExtras] são as aprovadas durante a partida). [injetadas]
/// substitui o banco pronto (testes/partidas especiais). Pool vazio
/// (ex.: só turma, mas nenhuma) volta ao tema para não travar.
List<StopCategoria> stopPoolCategorias(
  StopConfig config, {
  List<StopCategoria>? injetadas,
  List<StopCategoriaTurma> turmaExtras = const [],
}) {
  final efetiva = config.sanitized();
  final banco = injetadas ?? stopCategorias;
  final prontas = <StopCategoria>[];
  if (efetiva.categoriasEscolhidasIds.isNotEmpty) {
    final porId = {for (final c in banco) c.id: c};
    // Id escolhido pode ser do banco real mesmo com banco injetado.
    final porIdReal = {for (final c in stopCategorias) c.id: c};
    for (final id in efetiva.categoriasEscolhidasIds) {
      final categoria = porId[id] ?? (injetadas == null ? null : porIdReal[id]);
      if (categoria != null && !prontas.contains(categoria)) {
        prontas.add(categoria);
      }
    }
  } else if (efetiva.incluirCategoriasDoBanco) {
    final idsDoTema = injetadas == null
        ? {for (final c in stopCategoriasDoTema(efetiva.tema)) c.id}
        : null;
    final doTema = [
      for (final categoria in banco)
        if (idsDoTema != null
            ? idsDoTema.contains(categoria.id)
            : categoria.temas.contains(efetiva.tema))
          categoria,
    ];
    prontas.addAll(doTema.isNotEmpty ? doTema : banco);
  }
  final pool = <StopCategoria>[...prontas];
  final ids = {for (final c in pool) c.id};
  final nomes = {for (final c in pool) normalizarRespostaStop(c.nome)};
  for (final turma in [...efetiva.categoriasTurma, ...turmaExtras]) {
    final limpa = turma.sanitizada();
    if (limpa == null) continue;
    // Pronta com o mesmo nome/id vence: nada de categoria repetida
    // com dois ids na mesma partida.
    if (!ids.add(limpa.id)) continue;
    if (!nomes.add(normalizarRespostaStop(limpa.nome))) continue;
    pool.add(
      StopCategoria(
        id: limpa.id,
        nome: limpa.nome,
        temas: const {'turma'},
        respostas: const [],
      ),
    );
  }
  if (pool.isEmpty) {
    // Lista montada pelo anfitrião vazia continua vazia: nada de
    // completar com o tema imposto (a sala/solo seguram o início
    // até haver categorias suficientes). Só a configuração antiga
    // de sorteio do tema cai para o banco do tema.
    if (efetiva.categoriasEscolhidasIds.isNotEmpty ||
        !efetiva.incluirCategoriasDoBanco) {
      return const [];
    }
    final doTema = stopCategoriasDoTema(efetiva.tema);
    return doTema.isNotEmpty ? doTema : stopCategorias;
  }
  return pool;
}

class StopGame {
  StopGame({
    required StopConfig config,
    required List<StopJogador> jogadores,
    int? seed,
    String? hostId,
    List<StopCategoria>? categorias,
    List<String>? letras,
    List<String> letrasRecentes = const [],
  }) : config = config.sanitized(),
       jogadores = List.unmodifiable(jogadores),
       hostId = hostId ?? (jogadores.isEmpty ? '' : jogadores.first.id),
       _random = Random(seed),
       _categoriasInjetadas = categorias,
       _letrasInjetadas = letras,
       _letrasRecentes = {
         for (final letra in letrasRecentes) stopInicial(letra),
       } {
    if (jogadores.length < minJogadores || jogadores.length > maxJogadores) {
      throw ArgumentError(
        'Stop precisa de $minJogadores a $maxJogadores jogadores.',
      );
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
    if (!ids.contains(this.hostId)) {
      throw ArgumentError('O anfitrião precisa estar entre os jogadores.');
    }
    if (_bancoCategorias.isEmpty) {
      throw ArgumentError('Banco de categorias do Stop está vazio.');
    }
    if (_bancoLetras.isEmpty) {
      throw ArgumentError('Banco de letras do Stop está vazio.');
    }
    for (final jogador in jogadores) {
      _pontos[jogador.id] = 0;
      _conectado[jogador.id] = true;
    }
  }

  static const int minJogadores = 2;
  static const int maxJogadores = 12;

  /// Limite de caracteres de cada resposta.
  static const int maxResposta = 40;

  final StopConfig config;
  final List<StopJogador> jogadores;

  /// Anfitrião (padrão: primeiro jogador da lista). Validação e
  /// placar avançam pela confirmação de todos; o anfitrião só tem o
  /// avanço de emergência ([advance]).
  final String hostId;

  final Random _random;
  final List<StopCategoria>? _categoriasInjetadas;
  final List<String>? _letrasInjetadas;

  /// Letras de partidas recentes (solo): ficam para o fim do baralho.
  final Set<String> _letrasRecentes;

  StopFase fase = StopFase.aguardando;

  /// Rodada atual, começando em 1.
  int rodada = 0;

  /// Letra sorteada da rodada atual (`''` antes de começar).
  String letra = '';

  /// Categorias da rodada atual.
  List<StopCategoria> categoriasRodada = const [];

  /// Quem deu STOP nesta rodada, se alguém deu.
  String? stopPor;

  /// Índice (0-based) da categoria em validação.
  int validacaoIndice = 0;

  /// Último erro legível de uma ação recusada (para a sala/solo
  /// mostrarem o motivo sem o motor precisar devolver texto).
  String? ultimoErro;

  bool _started = false;
  DateTime? _deadline;

  /// Jogadores com cena explicativa aberta: enquanto houver alguém
  /// lendo, o relógio fica pausado em [_pausedAt].
  final Set<String> _sceneReaders = {};
  DateTime? _pausedAt;

  final Map<String, int> _pontos = {};
  final Map<String, bool> _conectado = {};

  /// Quem já confirmou na etapa atual (categoria da validação ou
  /// placar). Zera a cada etapa; desconectado sai do conjunto.
  final Set<String> _confirmados = {};

  /// Quem já encerrou a escrita nesta rodada e não edita mais:
  /// o autor do STOP na hora em que gritou; todo mundo quando a
  /// escrita fecha (tempo, graça ou emergência do anfitrião).
  final Set<String> _travados = {};

  /// Respostas da rodada: jogadorId → categoriaId → texto.
  final Map<String, Map<String, String>> _respostas = {};

  /// Marcas de inversão da validação: categoriaId → chave do grupo
  /// (resposta normalizada) → votantes que clicaram para inverter
  /// o padrão do grupo (derrubar o que nasceu válido / recuperar o
  /// que nasceu inválido). Clicar de novo tira a marca. Sem marca,
  /// o padrão vale: a maioria dos votantes (quem não escreveu
  /// aquela resposta) precisa marcar para inverter.
  final Map<String, Map<String, Set<String>>> _marcasInverter = {};

  /// Pontos da rodada por jogador (preenchido ao fechar a validação).
  final Map<String, int> _pontosRodada = {};

  /// Detalhe da pontuação da rodada, para a tela de placar.
  List<Map<String, Object?>> _detalhesRodada = const [];
  bool _bonusStopAplicado = false;

  /// Sugestões de categoria da turma nesta partida (pendentes,
  /// aprovadas e recusadas, em ordem de chegada).
  final List<StopSugestaoCategoria> _sugestoes = [];

  /// Categorias da turma aprovadas durante a partida, além das da
  /// configuração: entram no pool da próxima rodada.
  final List<StopCategoriaTurma> _turmaAprovadas = [];
  int _sugestaoSeq = 0;

  final Set<String> _letrasUsadas = {};
  final List<String> _letrasUsadasOrdem = [];
  final Set<String> _categoriasUsadas = {};
  String? _ultimaLetra;

  bool get isStarted => _started;
  bool get isFinished => fase == StopFase.fim;
  bool get clockPaused => _pausedAt != null;
  bool get ultimaRodada => rodada >= config.rodadas;

  /// Multiplicador da rodada: 2 na última, 1 nas demais.
  int get multiplicadorPontos => ultimaRodada && rodada > 0 ? 2 : 1;

  /// Letras já sorteadas nesta partida, em ordem (histórico para o
  /// solo variar entre partidas).
  List<String> get letrasUsadas => List.unmodifiable(_letrasUsadasOrdem);

  /// Ids das categorias já sorteadas nesta partida.
  Set<String> get categoriasUsadas => Set.unmodifiable(_categoriasUsadas);

  /// Sugestões de categoria da turma, em ordem de chegada.
  List<StopSugestaoCategoria> get sugestoes => List.unmodifiable(_sugestoes);

  /// Categorias da turma da partida: as da configuração mais as
  /// aprovadas durante o jogo.
  List<StopCategoriaTurma> get categoriasTurmaDaPartida =>
      List.unmodifiable([...config.categoriasTurma, ..._turmaAprovadas]);

  /// Lista completa da partida (pool do sorteio): prontas
  /// escolhidas/do tema + categorias da turma.
  List<StopCategoria> get categoriasDaPartida => _bancoCategorias;

  /// A categoria é criada pela turma (sem banco de respostas)?
  bool categoriaDaTurma(String categoriaId) =>
      categoriasTurmaDaPartida.any((c) => c.id == categoriaId);

  /// Quem criou a categoria da turma, se conhecido.
  String? autorDaCategoria(String categoriaId) {
    for (final categoria in categoriasTurmaDaPartida) {
      if (categoria.id == categoriaId) return categoria.autorId;
    }
    return null;
  }

  /// Ids de quem já confirmou na etapa atual, na ordem da mesa.
  List<String> get confirmados => [
    for (final jogador in jogadores)
      if (_confirmados.contains(jogador.id)) jogador.id,
  ];

  bool confirmou(String jogadorId) => _confirmados.contains(jogadorId);

  /// As respostas do jogador já estão travadas nesta rodada
  /// (deu STOP ou a escrita já fechou)? Enviar é enviar: travado
  /// não edita, nem apaga.
  bool respostasTravadas(String jogadorId) =>
      _travados.contains(jogadorId) || fase != StopFase.escrita;

  /// Todos os jogadores **conectados** já confirmaram nesta etapa
  /// (desconectado não conta; sem ninguém conectado, `false`).
  bool get todosConfirmaram {
    var algumConectado = false;
    for (final jogador in jogadores) {
      if (!(_conectado[jogador.id] ?? false)) continue;
      algumConectado = true;
      if (!_confirmados.contains(jogador.id)) return false;
    }
    return algumConectado;
  }

  int pontosDe(String jogadorId) => _pontos[jogadorId] ?? 0;
  int pontosRodadaDe(String jogadorId) => _pontosRodada[jogadorId] ?? 0;
  bool conectado(String jogadorId) => _conectado[jogadorId] ?? false;

  StopJogador? jogadorPorId(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  List<StopCategoria> get _bancoCategorias => stopPoolCategorias(
    config,
    injetadas: _categoriasInjetadas,
    turmaExtras: _turmaAprovadas,
  );

  List<String> get _bancoLetras {
    final injetadas = _letrasInjetadas;
    if (injetadas != null && injetadas.isNotEmpty) {
      return [for (final letra in injetadas) stopInicial(letra)];
    }
    return [
      ...stopLetrasNormais,
      if (config.letrasDificeis) ...stopLetrasDificeis,
    ];
  }

  /// Começa a partida (rodada 1, placar zerado).
  void start(DateTime now) {
    _started = true;
    for (final jogador in jogadores) {
      _pontos[jogador.id] = 0;
    }
    _letrasUsadas.clear();
    _letrasUsadasOrdem.clear();
    _categoriasUsadas.clear();
    _ultimaLetra = null;
    rodada = 1;
    _comecarRodada(now);
  }

  /// Revanche: mesma mesa, placar zerado. As letras e categorias da
  /// partida anterior vão para o fim do baralho (inéditas primeiro),
  /// para a revanche não parecer reprise.
  void restart(DateTime now) {
    _letrasRecentes.addAll(_letrasUsadas);
    _started = true;
    for (final jogador in jogadores) {
      _pontos[jogador.id] = 0;
    }
    _letrasUsadas.clear();
    _letrasUsadasOrdem.clear();
    _categoriasUsadas.clear();
    rodada = 1;
    _comecarRodada(now);
  }

  void _comecarRodada(DateTime now) {
    fase = StopFase.escrita;
    letra = _sortearLetra();
    categoriasRodada = _sortearCategorias();
    stopPor = null;
    validacaoIndice = 0;
    _respostas.clear();
    _marcasInverter.clear();
    _pontosRodada.clear();
    _detalhesRodada = const [];
    _bonusStopAplicado = false;
    _confirmados.clear();
    _travados.clear();
    _sceneReaders.clear();
    _pausedAt = null;
    _deadline = now.add(Duration(seconds: config.segundosEscrita));
  }

  String _sortearLetra() {
    final banco = _bancoLetras.toSet().toList();
    var pool = [
      for (final candidata in banco)
        if (!_letrasUsadas.contains(candidata) &&
            !_letrasRecentes.contains(candidata))
          candidata,
    ];
    if (pool.isEmpty) {
      pool = [
        for (final candidata in banco)
          if (!_letrasUsadas.contains(candidata)) candidata,
      ];
    }
    if (pool.isEmpty) {
      // Baralho esgotado: letras voltam, evitando repetir a última.
      _letrasUsadas.clear();
      pool = [
        for (final candidata in banco)
          if (candidata != _ultimaLetra) candidata,
      ];
      if (pool.isEmpty) pool = banco;
    }
    final escolhida = pool[_random.nextInt(pool.length)];
    _letrasUsadas.add(escolhida);
    _letrasUsadasOrdem.add(escolhida);
    _ultimaLetra = escolhida;
    return escolhida;
  }

  List<StopCategoria> _sortearCategorias() {
    final banco = _bancoCategorias;
    final quantidade = min(config.categoriasPorRodada, banco.length);
    final ineditas = [
      for (final categoria in banco)
        if (!_categoriasUsadas.contains(categoria.id)) categoria,
    ]..shuffle(_random);
    // Categoria da turma tem vaga reservada entre as inéditas (até
    // metade da rodada): quem inventou vê a categoria entrar logo,
    // sem expulsar as prontas da mistura.
    final turmaIneditas = [
      for (final categoria in ineditas)
        if (categoriaDaTurma(categoria.id)) categoria,
    ];
    final vagasTurma = min(turmaIneditas.length, max(1, quantidade ~/ 2));
    final escolhidas = <StopCategoria>[...turmaIneditas.take(vagasTurma)];
    for (final categoria in ineditas) {
      if (escolhidas.length >= quantidade) break;
      if (!escolhidas.contains(categoria)) escolhidas.add(categoria);
    }
    if (escolhidas.length < quantidade) {
      // Inéditas acabaram: completa com as já usadas (fora as desta
      // rodada), para a rodada nunca ficar curta.
      final usadas = [
        for (final categoria in banco)
          if (_categoriasUsadas.contains(categoria.id) &&
              !escolhidas.contains(categoria))
            categoria,
      ]..shuffle(_random);
      escolhidas.addAll(usadas.take(quantidade - escolhidas.length));
    }
    escolhidas.shuffle(_random);
    for (final categoria in escolhidas) {
      _categoriasUsadas.add(categoria.id);
    }
    return List.unmodifiable(escolhidas);
  }

  /// Segundos restantes da fase atual (0 sem cronômetro). Com o
  /// relógio pausado, o valor fica congelado no instante em que a
  /// primeira cena abriu.
  int secondsLeft(DateTime now) {
    final deadline = _deadline;
    // Só a escrita tem cronômetro; validação e placar esperam a
    // confirmação de todos, sem relógio.
    if (deadline == null || fase != StopFase.escrita) return 0;
    final millis = deadline.difference(_pausedAt ?? now).inMilliseconds;
    if (millis <= 0) return 0;
    return (millis / 1000).ceil();
  }

  bool get _temPrazo => _deadline != null && fase == StopFase.escrita;

  bool _expirou(DateTime now) =>
      !clockPaused && _temPrazo && !now.isBefore(_deadline!);

  /// Abre/fecha a cena explicativa de um jogador. Enquanto qualquer
  /// jogador estiver com a cena aberta, o relógio não corre; quando o
  /// último toca para avançar, o prazo é deslocado pelo tempo de
  /// leitura.
  bool setSceneOpen(String playerId, bool open, DateTime now) {
    if (!_started) return _recusar('A partida ainda não começou.');
    if (jogadorPorId(playerId) == null) {
      return _recusar('Você não está nesta partida.');
    }
    if (open) {
      if (_sceneReaders.add(playerId) && _sceneReaders.length == 1) {
        _pausedAt = now;
      }
    } else if (_sceneReaders.remove(playerId) && _sceneReaders.isEmpty) {
      _retomarRelogio(now);
    }
    ultimoErro = null;
    return true;
  }

  void _retomarRelogio(DateTime now) {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    final deadline = _deadline;
    if (pausedAt != null && deadline != null && now.isAfter(pausedAt)) {
      _deadline = deadline.add(now.difference(pausedAt));
    }
  }

  /// Marca presença. Quem cai com a cena aberta não segura o relógio
  /// da turma, e quem cai sem confirmar não trava a etapa: se com a
  /// queda todos os restantes já confirmaram, a etapa avança na
  /// hora. Reconectar devolve o jogador sem punição (ele confirma
  /// de novo na etapa atual).
  bool setConnected(String playerId, bool connected, DateTime now) {
    if (jogadorPorId(playerId) == null) {
      return _recusar('Você não está nesta partida.');
    }
    _conectado[playerId] = connected;
    if (!connected) {
      _confirmados.remove(playerId);
      if (_sceneReaders.remove(playerId) && _sceneReaders.isEmpty) {
        _retomarRelogio(now);
      }
      _avancarSeTodosConfirmaram(now);
    }
    ultimoErro = null;
    tick(now);
    return true;
  }

  bool _recusar(String erro) {
    ultimoErro = erro;
    return false;
  }

  int _preenchidas(String playerId) {
    final respostas = _respostas[playerId] ?? const {};
    return categoriasRodada
        .where((c) => (respostas[c.id] ?? '').trim().isNotEmpty)
        .length;
  }

  bool _preencheuTudo(String playerId) =>
      categoriasRodada.isNotEmpty &&
      _preenchidas(playerId) >= categoriasRodada.length;

  /// Teto de sugestões pendentes por jogador.
  static const int maxSugestoesPendentesPorJogador = 3;

  /// Sugere uma categoria criada pela turma para esta partida.
  /// Sugestão do anfitrião entra aprovada na hora (ele monta a
  /// lista); a dos outros fica pendente até ele aprovar/recusar.
  /// Aprovada vale a partir da **próxima** rodada (a rodada em
  /// andamento não muda no meio da escrita). Nome repetido (pronta
  /// da lista, turma ou sugestão viva) é recusado.
  bool sugerirCategoria(String playerId, String nome) {
    if (fase == StopFase.fim) {
      return _recusar('A partida já acabou.');
    }
    if (jogadorPorId(playerId) == null) {
      return _recusar('Você não está nesta partida.');
    }
    return _registrarSugestao(playerId, nome, aprovada: playerId == hostId);
  }

  /// Importa uma sugestão feita antes de a partida existir (lobby
  /// da sala, onde o adaptador guarda as sugestões e o anfitrião
  /// decide): [autorId] pode nem estar mais na mesa. Com
  /// [aprovada], entra direto na lista da partida.
  bool importarSugestaoCategoria({
    required String nome,
    required String autorId,
    bool aprovada = false,
  }) => _registrarSugestao(autorId, nome, aprovada: aprovada);

  bool _registrarSugestao(
    String autorId,
    String nome, {
    required bool aprovada,
  }) {
    final limpo = sanitizarNomeCategoriaTurma(nome);
    if (limpo == null) {
      return _recusar(
        'Nome de categoria precisa de 2 a $maxNomeCategoriaTurma '
        'caracteres, com pelo menos uma letra.',
      );
    }
    final chave = normalizarRespostaStop(limpo);
    final jaExiste =
        categoriasDaPartida.any(
          (c) => normalizarRespostaStop(c.nome) == chave,
        ) ||
        _sugestoes.any(
          (s) =>
              s.status != 'recusada' && normalizarRespostaStop(s.nome) == chave,
        );
    if (jaExiste) {
      return _recusar('Essa categoria já está na partida.');
    }
    if (categoriasTurmaDaPartida.length >= StopConfig.maxCategoriasTurma) {
      return _recusar('A lista da turma já está cheia.');
    }
    if (!aprovada &&
        _sugestoes.where((s) => s.autorId == autorId && s.pendente).length >=
            maxSugestoesPendentesPorJogador) {
      return _recusar(
        'Você já tem $maxSugestoesPendentesPorJogador sugestões '
        'esperando o anfitrião.',
      );
    }
    _sugestoes.add(
      StopSugestaoCategoria(
        id: 'sug${++_sugestaoSeq}',
        nome: limpo,
        autorId: autorId,
        status: aprovada ? 'aprovada' : 'pendente',
      ),
    );
    if (aprovada) {
      _turmaAprovadas.add(
        StopCategoriaTurma(
          id: idCategoriaTurma(limpo),
          nome: limpo,
          autorId: autorId,
        ),
      );
    }
    ultimoErro = null;
    return true;
  }

  /// Anfitrião aprova uma sugestão pendente: a categoria entra na
  /// lista da partida e aparece a partir da próxima rodada.
  bool aprovarSugestao(String playerId, String sugestaoId) =>
      _decidirSugestao(playerId, sugestaoId, aprovar: true);

  /// Anfitrião recusa uma sugestão pendente (o autor pode sugerir
  /// outra; o mesmo nome pode ser sugerido de novo depois).
  bool recusarSugestao(String playerId, String sugestaoId) =>
      _decidirSugestao(playerId, sugestaoId, aprovar: false);

  bool _decidirSugestao(
    String playerId,
    String sugestaoId, {
    required bool aprovar,
  }) {
    if (playerId != hostId) {
      return _recusar('Só o anfitrião decide as sugestões.');
    }
    final indice = _sugestoes.indexWhere((s) => s.id == sugestaoId);
    if (indice < 0 || !_sugestoes[indice].pendente) {
      return _recusar('Essa sugestão não está esperando decisão.');
    }
    final sugestao = _sugestoes[indice];
    _sugestoes[indice] = StopSugestaoCategoria(
      id: sugestao.id,
      nome: sugestao.nome,
      autorId: sugestao.autorId,
      status: aprovar ? 'aprovada' : 'recusada',
    );
    if (aprovar) {
      _turmaAprovadas.add(
        StopCategoriaTurma(
          id: idCategoriaTurma(sugestao.nome),
          nome: sugestao.nome,
          autorId: sugestao.autorId,
        ),
      );
    }
    ultimoErro = null;
    return true;
  }

  /// Escreve (ou troca) a resposta do jogador numa categoria da
  /// rodada, enquanto a escrita dele estiver aberta. Texto vazio
  /// limpa a resposta. **Enviar é enviar**: depois do STOP, quem
  /// gritou fica travado de vez (nem editar, nem apagar); os outros
  /// ainda escrevem durante a graça e travam ao fim dela/tempo.
  bool submitAnswer(
    String playerId,
    String categoriaId,
    String texto,
    DateTime now,
  ) {
    if (!_started) return _recusar('A partida ainda não começou.');
    if (fase != StopFase.escrita || _expirou(now)) {
      tick(now);
      return _recusar('A escrita já acabou.');
    }
    if (jogadorPorId(playerId) == null) {
      return _recusar('Você não está nesta partida.');
    }
    if (!categoriasRodada.any((c) => c.id == categoriaId)) {
      return _recusar('Essa categoria não está nesta rodada.');
    }
    if (_travados.contains(playerId)) {
      return _recusar(
        stopPor == playerId
            ? 'Você deu STOP: suas respostas estão travadas.'
            : 'Suas respostas já foram enviadas e estão travadas.',
      );
    }
    final limpo = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (limpo.length > maxResposta) {
      return _recusar(
        'Resposta muito longa (máximo de $maxResposta '
        'caracteres).',
      );
    }
    final respostas = _respostas.putIfAbsent(playerId, () => {});
    if (limpo.isEmpty) {
      respostas.remove(categoriaId);
    } else {
      respostas[categoriaId] = limpo;
    }
    ultimoErro = null;
    return true;
  }

  /// Grita STOP (o "enviar" da escrita): só quem preencheu todas as
  /// categorias. Trava as respostas do autor na hora, sem edição
  /// posterior nem confirmação extra, e encerra a escrita com a
  /// contagem de graça para os outros terminarem.
  bool callStop(String playerId, DateTime now) {
    if (!_started) return _recusar('A partida ainda não começou.');
    if (fase != StopFase.escrita || _expirou(now)) {
      tick(now);
      return _recusar('A escrita já acabou.');
    }
    if (jogadorPorId(playerId) == null) {
      return _recusar('Você não está nesta partida.');
    }
    if (stopPor != null) {
      return _recusar('Alguém já gritou STOP nesta rodada.');
    }
    if (!_preencheuTudo(playerId)) {
      return _recusar('Preencha todas as categorias antes de gritar STOP.');
    }
    stopPor = playerId;
    _travados.add(playerId);
    final gracaFim = now.add(Duration(seconds: config.gracaSegundos));
    if (_deadline == null || gracaFim.isBefore(_deadline!)) {
      _deadline = gracaFim;
    }
    ultimoErro = null;
    tick(now);
    return true;
  }

  /// Prefixo do id público de um grupo da validação. O id é a
  /// resposta normalizada com este prefixo: não carrega autor
  /// nenhum e não colide com id de jogador.
  static const String prefixoGrupoValidacao = 'grupo:';

  /// Id público do grupo de respostas iguais cuja chave (resposta
  /// normalizada) é [chave].
  static String grupoValidacaoId(String chave) =>
      '$prefixoGrupoValidacao$chave';

  /// Chave do grupo da resposta do jogador na categoria (resposta
  /// normalizada; `''` se ele não respondeu).
  String _chaveDoJogador(String jogadorId, String categoriaId) =>
      normalizarRespostaStop(_respostas[jogadorId]?[categoriaId] ?? '');

  /// Autores de um grupo: quem respondeu a mesma coisa (normalizada)
  /// na categoria. Uso interno — nunca vai para a visão.
  Set<String> _autoresDoGrupo(String categoriaId, String chave) => {
    for (final jogador in jogadores)
      if (_chaveDoJogador(jogador.id, categoriaId) == chave && chave.isNotEmpty)
        jogador.id,
  };

  /// Estado padrão de um grupo respondido, antes de qualquer
  /// clique da turma: válido, **exceto** resposta só com uma letra
  /// (ex.: só "T"), que nasce inválida.
  bool _padraoDoGrupo(String chave) => chave.replaceAll(' ', '').length > 1;

  /// Estado padrão da resposta do jogador (o padrão do grupo dele).
  /// Vazia não tem padrão: nem aparece na validação e nunca pontua.
  bool padraoValida(String jogadorId, String categoriaId) {
    final chave = _chaveDoJogador(jogadorId, categoriaId);
    if (chave.isEmpty) return false;
    return _padraoDoGrupo(chave);
  }

  /// Quem pode votar num grupo: todo mundo que **não** escreveu
  /// aquela resposta, contando só quem está conectado ou já marcou
  /// (quem caiu sem marcar não segura a maioria). Se todo mundo
  /// escreveu a mesma coisa, ninguém vota e o padrão fica.
  int _votantesDoGrupo(String categoriaId, String chave) {
    final autores = _autoresDoGrupo(categoriaId, chave);
    final marcas = _marcasInverter[categoriaId]?[chave] ?? const {};
    var total = 0;
    for (final jogador in jogadores) {
      if (autores.contains(jogador.id)) continue;
      if ((_conectado[jogador.id] ?? false) || marcas.contains(jogador.id)) {
        total++;
      }
    }
    return total;
  }

  int _marcasDoGrupo(String categoriaId, String chave) =>
      _marcasInverter[categoriaId]?[chave]?.length ?? 0;

  /// O grupo está válido com as marcas atuais: o padrão, a menos
  /// que a **maioria** dos votantes tenha marcado para inverter
  /// (empate mantém o padrão). Vale igual para todos os autores.
  bool _grupoValido(String categoriaId, String chave) {
    if (chave.isEmpty) return false;
    final votantes = _votantesDoGrupo(categoriaId, chave);
    final inverte = _marcasDoGrupo(categoriaId, chave) * 2 > votantes;
    return _padraoDoGrupo(chave) != inverte;
  }

  bool _valida(String jogadorId, String categoriaId) =>
      _grupoValido(categoriaId, _chaveDoJogador(jogadorId, categoriaId));

  /// Resolve o alvo de um clique/voto para a chave do grupo. O
  /// caminho atual é o id do grupo ([grupoValidacaoId]); por
  /// compatibilidade, um id de jogador também resolve para o grupo
  /// da resposta dele (clientes/testes antigos), sem a visão nunca
  /// expor autor. `null` se o grupo não existe na categoria.
  String? _resolverGrupo(String alvoId, String categoriaId) {
    if (alvoId.startsWith(prefixoGrupoValidacao)) {
      final chave = alvoId.substring(prefixoGrupoValidacao.length);
      return _autoresDoGrupo(categoriaId, chave).isEmpty ? null : chave;
    }
    if (jogadorPorId(alvoId) == null) return null;
    final chave = _chaveDoJogador(alvoId, categoriaId);
    return chave.isEmpty ? null : chave;
  }

  /// Valida um clique/voto na validação e devolve a chave do grupo
  /// alvo; em erro, devolve a mensagem legível.
  ({String? chave, String? erro}) _validarCliqueValidacao(
    String playerId,
    String alvoId,
    String categoriaId,
  ) {
    if (!_started) return (chave: null, erro: 'A partida ainda não começou.');
    if (fase != StopFase.validacao) {
      return (chave: null, erro: 'A validação não está aberta.');
    }
    if (jogadorPorId(playerId) == null) {
      return (chave: null, erro: 'Jogador não está nesta partida.');
    }
    if (categoriaId != categoriasRodada[validacaoIndice].id) {
      return (chave: null, erro: 'Essa categoria não está em validação agora.');
    }
    final chave = _resolverGrupo(alvoId, categoriaId);
    if (chave == null) {
      return (chave: null, erro: 'Quem não respondeu não entra na validação.');
    }
    if (_autoresDoGrupo(categoriaId, chave).contains(playerId)) {
      return (chave: null, erro: 'Você não vota na própria resposta.');
    }
    return (chave: chave, erro: null);
  }

  /// Clica num card da validação: marca a inversão do padrão do
  /// **grupo inteiro** (derrubar/recuperar) ou, clicando de novo,
  /// desfaz a marca. [alvoId] é o id do grupo da visão
  /// (`grupoId`); id de jogador também resolve, por compatibilidade.
  bool alternarValidacao(
    String playerId,
    String alvoId,
    String categoriaId,
    DateTime now,
  ) {
    final resultado = _validarCliqueValidacao(playerId, alvoId, categoriaId);
    if (resultado.erro != null) return _recusar(resultado.erro!);
    final marcas = _marcasInverter
        .putIfAbsent(categoriaId, () => {})
        .putIfAbsent(resultado.chave!, () => {});
    if (!marcas.remove(playerId)) marcas.add(playerId);
    ultimoErro = null;
    return true;
  }

  /// Declara o estado que o votante quer para o grupo ([vale]): se
  /// difere do padrão, marca a inversão; se é o padrão, tira a
  /// marca. É a forma que os bots do solo usam (critério próprio,
  /// uma vez por grupo); a tela usa o clique ([alternarValidacao]).
  bool voteValidation(
    String playerId,
    String alvoId,
    String categoriaId,
    bool vale,
    DateTime now,
  ) {
    final resultado = _validarCliqueValidacao(playerId, alvoId, categoriaId);
    if (resultado.erro != null) return _recusar(resultado.erro!);
    final marcas = _marcasInverter
        .putIfAbsent(categoriaId, () => {})
        .putIfAbsent(resultado.chave!, () => {});
    if (vale != _padraoDoGrupo(resultado.chave!)) {
      marcas.add(playerId);
    } else {
      marcas.remove(playerId);
    }
    ultimoErro = null;
    return true;
  }

  /// Confirma que o jogador viu/votou e quer passar para a próxima
  /// etapa (próxima categoria da validação, placar, próxima rodada
  /// ou pódio). Quando todos os jogadores **conectados**
  /// confirmarem, a etapa avança automaticamente e as confirmações
  /// zeram. Confirmar de novo é idempotente. Só vale na validação e
  /// no placar — a escrita avança pelo tempo/STOP, sem confirmação.
  bool confirm(String playerId, DateTime now) {
    if (!_started) return _recusar('A partida ainda não começou.');
    if (jogadorPorId(playerId) == null) {
      return _recusar('Você não está nesta partida.');
    }
    if (fase != StopFase.validacao && fase != StopFase.placar) {
      return _recusar('Não há o que confirmar agora.');
    }
    if (!(_conectado[playerId] ?? false)) {
      return _recusar('Você está desconectado.');
    }
    _confirmados.add(playerId);
    ultimoErro = null;
    _avancarSeTodosConfirmaram(now);
    return true;
  }

  /// Avança a etapa se todos os conectados já confirmaram. Chamado
  /// ao confirmar e ao desconectar (quem cai não trava a turma).
  void _avancarSeTodosConfirmaram(DateTime now) {
    if (fase != StopFase.validacao && fase != StopFase.placar) return;
    if (!todosConfirmaram) return;
    _passarEtapa(now);
  }

  /// Passa da etapa atual para a seguinte, zerando as confirmações:
  /// validação → próxima categoria ou placar; placar → próxima
  /// rodada ou pódio.
  void _passarEtapa(DateTime now) {
    switch (fase) {
      case StopFase.validacao:
        _avancarValidacao(now);
      case StopFase.placar:
        _confirmados.clear();
        if (ultimaRodada) {
          fase = StopFase.fim;
          _deadline = null;
        } else {
          rodada++;
          _comecarRodada(now);
        }
      case StopFase.aguardando:
      case StopFase.escrita:
      case StopFase.fim:
        break;
    }
  }

  /// Avanço de **emergência** do anfitrião: na escrita fecha e abre
  /// a validação; na validação passa à próxima categoria (ou ao
  /// placar); no placar abre a próxima rodada (ou o pódio). O
  /// caminho normal da validação/placar é a confirmação de todos
  /// ([confirm]) — isto aqui é só para destravar a mesa.
  bool advance(String playerId, DateTime now) {
    if (!_started) return _recusar('A partida ainda não começou.');
    if (playerId != hostId) {
      return _recusar('Só o anfitrião pode avançar.');
    }
    if (fase == StopFase.aguardando || fase == StopFase.fim) {
      return _recusar('Não há o que avançar agora.');
    }
    // Saída de emergência do anfitrião: mesmo com alguém parado numa
    // cena, avança e o novo prazo começa com o relógio correndo.
    _sceneReaders.clear();
    _pausedAt = null;
    switch (fase) {
      case StopFase.escrita:
        _comecarValidacao(now);
      case StopFase.validacao:
      case StopFase.placar:
        _passarEtapa(now);
      case StopFase.aguardando:
      case StopFase.fim:
        break;
    }
    ultimoErro = null;
    return true;
  }

  /// Avança o relógio: **só a escrita** fecha por tempo/graça.
  /// Validação e placar nunca avançam por tempo — esperam a
  /// confirmação de todos. Retorna `true` se algo mudou.
  bool tick(DateTime now) {
    if (!_started || clockPaused) return false;
    if (fase == StopFase.escrita && _expirou(now)) {
      _comecarValidacao(now);
      return true;
    }
    return false;
  }

  void _comecarValidacao(DateTime now) {
    fase = StopFase.validacao;
    validacaoIndice = 0;
    _confirmados.clear();
    // Escrita fechada (tempo, graça ou emergência): todo mundo
    // travado com as respostas como estavam.
    _travados.addAll(jogadores.map((j) => j.id));
    // Sem prazo: a validação espera a confirmação de todos.
    _deadline = null;
  }

  void _avancarValidacao(DateTime now) {
    _confirmados.clear();
    if (validacaoIndice + 1 >= categoriasRodada.length) {
      _fecharRodada();
      return;
    }
    validacaoIndice++;
    _deadline = null;
  }

  void _fecharRodada() {
    final multiplicador = multiplicadorPontos;
    final pontos = {for (final jogador in jogadores) jogador.id: 0};
    final detalhes = <Map<String, Object?>>[];
    final validasPorJogador = {for (final jogador in jogadores) jogador.id: 0};
    for (final categoria in categoriasRodada) {
      // Repetição conta só entre respostas válidas.
      final contagemNormalizada = <String, int>{};
      for (final jogador in jogadores) {
        if (!_valida(jogador.id, categoria.id)) continue;
        final chave = normalizarRespostaStop(
          _respostas[jogador.id]?[categoria.id] ?? '',
        );
        contagemNormalizada[chave] = (contagemNormalizada[chave] ?? 0) + 1;
      }
      final respostasDetalhe = <Map<String, Object?>>[];
      for (final jogador in jogadores) {
        final texto = _respostas[jogador.id]?[categoria.id] ?? '';
        final valida = _valida(jogador.id, categoria.id);
        var repetida = false;
        var pontosResposta = 0;
        if (valida) {
          validasPorJogador[jogador.id] = validasPorJogador[jogador.id]! + 1;
          repetida =
              (contagemNormalizada[normalizarRespostaStop(texto)] ?? 0) > 1;
          pontosResposta =
              (repetida ? config.pontosRepetida : config.pontosUnica) *
              multiplicador;
          pontos[jogador.id] = pontos[jogador.id]! + pontosResposta;
        }
        respostasDetalhe.add({
          'jogadorId': jogador.id,
          'id': jogador.id,
          'nome': jogador.nome,
          'personagem': jogador.personagem,
          'cor': jogador.cor,
          'estilo': jogador.estilo,
          'texto': texto,
          'valida': valida,
          'repetida': repetida,
          'pontos': pontosResposta,
        });
      }
      detalhes.add({
        'categoriaId': categoria.id,
        'nome': categoria.nome,
        'daTurma': categoriaDaTurma(categoria.id),
        'autorId': autorDaCategoria(categoria.id),
        'respostas': respostasDetalhe,
      });
    }
    // Bônus do STOP: só se todas as respostas de quem gritou valeram.
    _bonusStopAplicado = false;
    final gritou = stopPor;
    if (gritou != null &&
        validasPorJogador[gritou] == categoriasRodada.length) {
      pontos[gritou] = pontos[gritou]! + config.bonusStop * multiplicador;
      _bonusStopAplicado = true;
    }
    _pontosRodada
      ..clear()
      ..addAll(pontos);
    for (final jogador in jogadores) {
      _pontos[jogador.id] = _pontos[jogador.id]! + pontos[jogador.id]!;
    }
    _detalhesRodada = detalhes;
    fase = StopFase.placar;
    _confirmados.clear();
    _deadline = null;
  }

  /// Ids dos vencedores (pode empatar). Se ninguém pontuou, vazio.
  List<String> get winnerIds {
    var melhor = 0;
    for (final jogador in jogadores) {
      melhor = max(melhor, _pontos[jogador.id] ?? 0);
    }
    if (melhor <= 0) return const [];
    return [
      for (final jogador in jogadores)
        if (_pontos[jogador.id] == melhor) jogador.id,
    ];
  }

  List<Map<String, Object?>> _placar(String playerId) {
    final entradas = <Map<String, Object?>>[
      for (final jogador in jogadores)
        {
          'jogadorId': jogador.id,
          'id': jogador.id,
          'nome': jogador.nome,
          'personagem': jogador.personagem,
          'cor': jogador.cor,
          'estilo': jogador.estilo,
          'isBot': jogador.isBot,
          'pontos': _pontos[jogador.id] ?? 0,
          'pontosRodada': _pontosRodada[jogador.id] ?? 0,
          'souEu': jogador.id == playerId,
          'anfitriao': jogador.id == hostId,
          'conectado': _conectado[jogador.id] ?? true,
        },
    ];
    entradas.sort((a, b) {
      final porPontos = (b['pontos'] as int).compareTo(a['pontos'] as int);
      if (porPontos != 0) return porPontos;
      final porRodada = (b['pontosRodada'] as int).compareTo(
        a['pontosRodada'] as int,
      );
      if (porRodada != 0) return porRodada;
      return (a['nome'] as String).compareTo(b['nome'] as String);
    });
    for (final entrada in entradas) {
      entrada['posicao'] =
          1 +
          entradas
              .where((e) => (e['pontos'] as int) > (entrada['pontos'] as int))
              .length;
    }
    return entradas;
  }

  /// Ordem estável e "embaralhada" dos cards da validação: hash
  /// FNV-1a de rodada+categoria+resposta. Igual para todos os
  /// jogadores e entre reconexões, sem seguir a ordem da mesa.
  int _ordemAnonimaValidacao(String categoriaId, String chave) {
    var hash = 0x811c9dc5;
    for (final unidade in '$rodada|$categoriaId|$chave'.codeUnits) {
      hash ^= unidade;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  /// Grafia mostrada no card do grupo: a variante mais repetida;
  /// empate prefere a grafia "normal" (nem tudo maiúsculo nem
  /// tudo minúsculo) e depois a ordem alfabética — determinístico,
  /// sem depender de quem é o primeiro autor na mesa.
  String _textoRepresentativo(List<String> textos) {
    final contagem = <String, int>{};
    for (final texto in textos) {
      contagem[texto] = (contagem[texto] ?? 0) + 1;
    }
    bool gritaria(String texto) =>
        texto == texto.toUpperCase() || texto == texto.toLowerCase();
    final variantes = contagem.keys.toList()
      ..sort((a, b) {
        final porContagem = contagem[b]!.compareTo(contagem[a]!);
        if (porContagem != 0) return porContagem;
        final porGrafia = (gritaria(a) ? 1 : 0).compareTo(gritaria(b) ? 1 : 0);
        return porGrafia != 0 ? porGrafia : a.compareTo(b);
      });
    return variantes.first;
  }

  /// Visão serializável de um jogador. Na escrita, só as respostas
  /// dele aparecem — as alheias nunca vazam antes da validação.
  /// Na validação, `validacaoRespostas` traz um card por grupo de
  /// respostas iguais, sem autor (ver o topo do arquivo).
  Map<String, Object?> viewFor(String playerId, DateTime now) {
    final minhas = _respostas[playerId] ?? const {};
    final emValidacao = fase == StopFase.validacao;
    final categoriaValidacao = emValidacao
        ? categoriasRodada[validacaoIndice]
        : null;
    // Validação anônima e agrupada: respostas iguais (normalizadas)
    // viram um card só, sem nome/avatar/cor/id de autor. A ordem é
    // embaralhada de forma estável (hash da rodada+categoria+
    // resposta), igual para todo mundo e sem seguir a ordem da
    // mesa, para a posição não entregar quem escreveu.
    final validacaoRespostas = <Map<String, Object?>>[];
    if (categoriaValidacao != null) {
      final grupos = <String, List<String>>{};
      final minhaNoGrupo = <String, bool>{};
      for (final jogador in jogadores) {
        final chave = _chaveDoJogador(jogador.id, categoriaValidacao.id);
        if (chave.isEmpty) continue; // quem não respondeu nem aparece
        grupos
            .putIfAbsent(chave, () => [])
            .add(_respostas[jogador.id]?[categoriaValidacao.id] ?? '');
        if (jogador.id == playerId) minhaNoGrupo[chave] = true;
      }
      final chaves = grupos.keys.toList()
        ..sort((a, b) {
          final ordem = _ordemAnonimaValidacao(
            categoriaValidacao.id,
            a,
          ).compareTo(_ordemAnonimaValidacao(categoriaValidacao.id, b));
          return ordem != 0 ? ordem : a.compareTo(b);
        });
      for (final chave in chaves) {
        final textos = grupos[chave]!;
        final padrao = _padraoDoGrupo(chave);
        final marcas = _marcasDoGrupo(categoriaValidacao.id, chave);
        final votantes = _votantesDoGrupo(categoriaValidacao.id, chave);
        final minhaMarca =
            _marcasInverter[categoriaValidacao.id]?[chave]?.contains(
              playerId,
            ) ??
            false;
        final minha = minhaNoGrupo[chave] ?? false;
        validacaoRespostas.add({
          'grupoId': grupoValidacaoId(chave),
          // Grafia representativa: a mais repetida do grupo (empate
          // pela ordem alfabética), nunca "a do primeiro da mesa".
          'texto': _textoRepresentativo(textos),
          'quantidade': textos.length,
          'repetida': textos.length > 1,
          // Nasceu válida ou inválida (só a letra), estado atual com
          // as marcas e a minha marca de inversão.
          'padraoValida': padrao,
          'validaParcial': _grupoValido(categoriaValidacao.id, chave),
          'minhaMarca': minhaMarca,
          'marcasInverter': marcas,
          'votantes': votantes,
          // Marcas necessárias para a maioria inverter.
          'precisaParaInverter': votantes ~/ 2 + 1,
          // Estado que eu quero (padrão sem marca); autor do grupo
          // não vota, então `null` para ele.
          'meuVoto': minha ? null : (minhaMarca ? !padrao : padrao),
          'votosVale': padrao ? votantes - marcas : marcas,
          'votosNaoVale': padrao ? marcas : votantes - marcas,
          'possoVotar': !minha,
          // Só para a minha tela saber que não clico neste card;
          // não identifica autor nenhum para os outros.
          'minhaResposta': minha,
        });
      }
    }
    final emPlacar = fase == StopFase.placar || fase == StopFase.fim;
    return {
      'gameId': 'stop',
      'fase': fase.name,
      'rodada': rodada,
      'totalRodadas': config.rodadas,
      'ultimaRodada': ultimaRodada,
      'multiplicadorPontos': multiplicadorPontos,
      'tema': config.tema,
      'letra': letra,
      'categorias': [
        for (final categoria in categoriasRodada)
          {
            'id': categoria.id,
            'nome': categoria.nome,
            'daTurma': categoriaDaTurma(categoria.id),
            'autorId': autorDaCategoria(categoria.id),
          },
      ],
      'segundosRestantes': secondsLeft(now),
      'relogioPausado': clockPaused,
      'lendoCena': _sceneReaders.length,
      'minhasRespostas': {
        for (final categoria in categoriasRodada)
          categoria.id: minhas[categoria.id] ?? '',
      },
      'preenchidas': _preenchidas(playerId),
      'totalCategorias': categoriasRodada.length,
      'possoStop':
          fase == StopFase.escrita &&
          stopPor == null &&
          _preencheuTudo(playerId),
      'stopPor': stopPor,
      'deiStop': stopPor == playerId,
      'minhasRespostasTravadas': respostasTravadas(playerId),
      'gracaRestante': fase == StopFase.escrita && stopPor != null
          ? secondsLeft(now)
          : null,
      'validacaoCategoria': emValidacao ? validacaoIndice : -1,
      'validacaoTotal': categoriasRodada.length,
      'validacaoCategoriaId': categoriaValidacao?.id,
      'validacaoCategoriaNome': categoriaValidacao?.nome,
      'validacaoRespostas': validacaoRespostas,
      'pontosRodada': {
        for (final jogador in jogadores)
          jogador.id: _pontosRodada[jogador.id] ?? 0,
      },
      'detalhesRodada': emPlacar ? _detalhesRodada : const [],
      'bonusStopAplicado': emPlacar && _bonusStopAplicado,
      'placar': _placar(playerId),
      'jogadores': [
        for (final jogador in jogadores)
          {
            'jogadorId': jogador.id,
            'id': jogador.id,
            'nome': jogador.nome,
            'personagem': jogador.personagem,
            'cor': jogador.cor,
            'estilo': jogador.estilo,
            'isBot': jogador.isBot,
            'pontos': _pontos[jogador.id] ?? 0,
            'preenchidas': _preenchidas(jogador.id),
            'conectado': _conectado[jogador.id] ?? true,
            'confirmou': _confirmados.contains(jogador.id),
            'travado': respostasTravadas(jogador.id),
            'anfitriao': jogador.id == hostId,
            'souEu': jogador.id == playerId,
          },
      ],
      'confirmados': confirmados,
      'euConfirmei': confirmou(playerId),
      'todosConfirmaram': todosConfirmaram,
      'souAnfitriao': playerId == hostId,
      'anfitriaoId': hostId,
      'totalJogadores': jogadores.length,
      'configuracao': config.toJson(),
      // Personalização ampla para a tela: lista completa da
      // partida, categorias da turma e sugestões esperando (ou já
      // com) a decisão do anfitrião.
      'categoriasDaPartida': [
        for (final categoria in categoriasDaPartida)
          {
            'id': categoria.id,
            'nome': categoria.nome,
            'daTurma': categoriaDaTurma(categoria.id),
            'autorId': autorDaCategoria(categoria.id),
          },
      ],
      'categoriasTurma': [
        for (final categoria in categoriasTurmaDaPartida) categoria.toJson(),
      ],
      'categoriasEscolhidasIds': config.categoriasEscolhidasIds,
      'incluirCategoriasDoBanco': config.incluirCategoriasDoBanco,
      'sugestoes': [
        for (final sugestao in _sugestoes)
          {
            'id': sugestao.id,
            'nome': sugestao.nome,
            'autorId': sugestao.autorId,
            'autorNome': jogadorPorId(sugestao.autorId)?.nome,
            'status': sugestao.status,
            'minha': sugestao.autorId == playerId,
            'possoDecidir': playerId == hostId && sugestao.pendente,
          },
      ],
      if (fase == StopFase.fim) 'vencedoresIds': winnerIds,
    };
  }
}
