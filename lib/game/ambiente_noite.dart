/// Ambiente da Noite da Turmora (frente F, pedido do Cainã em
/// 2026-12-19): a arquitetura nova da noite de jogos.
///
/// Em vez de abrir um jogo de cada vez, a turma entra num
/// **ambiente** (pelo QR da sala, como hoje), monta o personagem,
/// navega pelo catálogo vendo capa, explicação e regras de cada
/// jogo, **vota nos jogos que quer jogar**, o app monta a **fila
/// da noite** com os mais votados e o anfitrião inicia um por um.
/// Antes de cada jogo, todos participam da configuração: o
/// anfitrião monta a parte geral (rodadas, tempo, modo) e a turma
/// **vota nos itens** (ex.: o anfitrião pede 8 categorias do STOP,
/// cada um escolhe 8 e entram as 8 mais votadas). Entre um jogo e
/// outro, todo mundo volta ao ambiente: placar da noite, moedas e
/// votação do próximo passo (próximo da fila, revanche, outro jogo
/// ou encerrar). No solo, bots votam de forma coerente com a
/// personalidade deles, para testar a noite inteira sozinho.
///
/// Este arquivo é o **modelo puro e testável**: sem Flutter, sem
/// rede, sem relógio. A tela vive em
/// `lib/ui/ambiente_noite_screen.dart` e só desenha este estado.
///
/// ## Desempate justo e determinístico
///
/// Toda seleção (jogos da fila, itens da configuração, próximo
/// passo) ordena por votos (mais votado primeiro) e desempata por
/// uma chave pseudoaleatória derivada da **semente da noite**
/// ([AmbienteNoite.semente], sorteada pelo anfitrião ao criar o
/// ambiente e enviada no JSON). Como a semente viaja com o estado,
/// todos os aparelhos calculam exatamente a mesma fila — sem o
/// anfitrião "escolher" quem ganha o empate e sem depender da
/// ordem de chegada dos votos. A contagem completa fica guardada
/// ([AmbienteNoite.contagemJogos], [AmbienteNoite.contagemItens])
/// para a tela mostrar o resultado transparente: quantos votos
/// cada opção teve e quais entraram.
///
/// ## Protocolo na sala existente (integração)
///
/// O ambiente roda sobre a sala QR que já existe (anfitrião é a
/// autoridade, como nos jogos). Mensagens novas, no mesmo envelope
/// `{type, ...}` do `lib/multiplayer/protocol.dart`:
///
/// * Convidado → anfitrião: `ambiente_acao` com
///   `{acao: 'votar_jogo'|'confirmar_jogos'|'votar_item'|
///   'confirmar_itens'|'votar_proximo'|'confirmar_proximo'|
///   'pronto'|'personagem', ...campos da ação}`. O anfitrião aplica
///   a ação neste modelo (os métodos devolvem [ResultadoAmbiente]
///   com o motivo quando recusam) e rebroadcast o estado.
/// * Anfitrião → todos: `ambiente_estado` com
///   `{ambiente: ambiente.toJson()}` a cada mudança (o JSON é
///   pequeno: jogadores, votos e placar). O convidado substitui o
///   estado local por `AmbienteNoite.fromJson(...)` e redesenha —
///   é assim que a contagem ao vivo aparece em todos os celulares.
/// * Anfitrião → todos: `ambiente_iniciar_jogo` com
///   `{jogoId, configuracao: configuracaoAtual.toJson(),
///   itens: itensSelecionados}` quando ele toca "Começar"; a
///   integração abre a sala daquele jogo já configurada. No fim da
///   partida, o anfitrião chama
///   [AmbienteNoite.registrarResultadoJogo] com os pontos finais e
///   rebroadcast `ambiente_estado`: todos voltam ao ambiente, na
///   fase entre-jogos, com o placar da noite atualizado.
/// * Entrada/saída e personagem seguem o fluxo atual da sala
///   (nome/avatar/cor/estilo do perfil); a integração espelha com
///   [AmbienteNoite.adicionarJogador],
///   [AmbienteNoite.atualizarPersonagem] e
///   [AmbienteNoite.removerJogador] (se o anfitrião sair, o próximo
///   humano vira anfitrião).
///
/// Moedas: cada jogo credita moedas da noite por colocação
/// ([moedasPorColocacao]); ao encerrar, a integração registra cada
/// partida também no ranking geral (`lib/game/ranking_loja.dart`),
/// que é quem guarda moedas permanentes e a loja. Aqui as moedas
/// são só o placar vivo da noite, exibido no lobby.
library;

import 'dart:math' as math;

/// Fases da noite, na ordem em que a turma vive cada uma.
enum FaseAmbiente {
  /// Chegando pelo QR, montando personagem, esperando a turma.
  lobby,

  /// Navegando pelo catálogo e votando nos jogos da noite.
  catalogo,

  /// Fila da noite montada: o anfitrião inicia um por um.
  fila,

  /// Configuração compartilhada do próximo jogo (geral do
  /// anfitrião + votação de itens da turma).
  configuracao,

  /// Um jogo da fila está acontecendo (a sala daquele jogo manda).
  jogando,

  /// De volta ao ambiente: placar da noite e voto do próximo passo.
  entreJogos,

  /// Noite encerrada: pódio da noite.
  fim,
}

/// Resultado de uma ação no ambiente: aceita ou recusada com o
/// motivo em pt-BR, pronto para mostrar na tela (nunca lança por
/// ação inválida de jogador — rede e toque repetido acontecem).
class ResultadoAmbiente {
  const ResultadoAmbiente.ok() : ok = true, motivo = '';
  const ResultadoAmbiente.recusado(this.motivo) : ok = false;

  final bool ok;
  final String motivo;
}

/// Um jogo do catálogo do ambiente. Os ids são os slugs do guia/
/// sala (`JogoTurmora.slug`), para a integração abrir o jogo certo
/// sem tabela de tradução.
class JogoCatalogoAmbiente {
  const JogoCatalogoAmbiente({
    required this.id,
    required this.nome,
    required this.subtitulo,
    required this.chamada,
    required this.jogadores,
    required this.minJogadores,
    required this.maxJogadores,
  });

  final String id;
  final String nome;
  final String subtitulo;
  final String chamada;
  final String jogadores;
  final int minJogadores;
  final int maxJogadores;
}

/// Catálogo da noite: os oito jogos atuais da Turmora, na ordem da
/// home. Nome/chamada/jogadores espelham `JogoTurmora` (capa_jogo).
const List<JogoCatalogoAmbiente> catalogoAmbiente = [
  JogoCatalogoAmbiente(
    id: 'ultima-palavra',
    nome: 'REMATE',
    subtitulo: 'complete a frase',
    chamada: 'O final mais engraçado vence o confronto.',
    jogadores: '3 a 12 jogadores',
    minJogadores: 3,
    maxJogadores: 12,
  ),
  JogoCatalogoAmbiente(
    id: 'stop',
    nome: 'STOP',
    subtitulo: 'categorias com a letra',
    chamada: 'Preencha tudo antes que alguém grite.',
    jogadores: '3 a 12 jogadores',
    minJogadores: 3,
    maxJogadores: 12,
  ),
  JogoCatalogoAmbiente(
    id: 'desenho',
    nome: 'RABISCO',
    subtitulo: 'desenho em cadeia',
    chamada: 'A corrente que transforma qualquer desenho.',
    jogadores: '3 a 12 jogadores',
    minJogadores: 3,
    maxJogadores: 12,
  ),
  JogoCatalogoAmbiente(
    id: 'impostor',
    nome: 'FARSANTE',
    subtitulo: 'quem está blefando?',
    chamada: 'Todo mundo sabe a palavra. Menos um.',
    jogadores: '4 a 12 jogadores',
    minJogadores: 4,
    maxJogadores: 12,
  ),
  JogoCatalogoAmbiente(
    id: 'mimica',
    nome: 'CORPO FALA',
    subtitulo: 'mímica e palpite',
    chamada: 'Sem falar uma palavra, faça a turma adivinhar.',
    jogadores: '3 a 12 jogadores',
    minJogadores: 3,
    maxJogadores: 12,
  ),
  JogoCatalogoAmbiente(
    id: 'quem-sou-eu',
    nome: 'CODINOME',
    subtitulo: 'descubra quem você é',
    chamada: 'Todo mundo sabe quem você é. Menos você.',
    jogadores: '3 a 12 jogadores',
    minJogadores: 3,
    maxJogadores: 12,
  ),
  JogoCatalogoAmbiente(
    id: 'devaneio',
    nome: 'DEVANEIO',
    subtitulo: 'dica, carta e sonho',
    chamada: 'Uma dica, um sonho, uma carta escondida.',
    jogadores: '3 a 12 jogadores',
    minJogadores: 3,
    maxJogadores: 12,
  ),
  JogoCatalogoAmbiente(
    id: 'golpe',
    nome: 'GOLPE',
    subtitulo: 'blefe, moedas e poder',
    chamada: 'Diga quem você é. Se tiver coragem.',
    jogadores: '3 a 10 jogadores',
    minJogadores: 3,
    maxJogadores: 10,
  ),
];

/// Jogo do catálogo pelo id; `null` se não for um dos oito.
JogoCatalogoAmbiente? jogoCatalogoPorId(String id) {
  for (final jogo in catalogoAmbiente) {
    if (jogo.id == id) return jogo;
  }
  return null;
}

/// Um item votável da configuração de um jogo (categoria do STOP,
/// quadro do REMATE, tema do RABISCO...).
class ItemConfigAmbiente {
  const ItemConfigAmbiente({
    required this.id,
    required this.rotulo,
    this.detalhe = '',
  });

  final String id;
  final String rotulo;
  final String detalhe;

  Map<String, Object?> toJson() => {
    'id': id,
    'rotulo': rotulo,
    if (detalhe.isNotEmpty) 'detalhe': detalhe,
  };

  static ItemConfigAmbiente? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final rotulo = json['rotulo'];
    if (id is! String || id.isEmpty || rotulo is! String) return null;
    final detalhe = json['detalhe'];
    return ItemConfigAmbiente(
      id: id,
      rotulo: rotulo,
      detalhe: detalhe is String ? detalhe : '',
    );
  }
}

/// Itens de configuração padrão de cada jogo, para a votação da
/// turma. Os ids são os **reais** de cada banco/configuração
/// (categorias do STOP, categorias temáticas do REMATE, categorias
/// de temas/palavras/identidades dos outros), para a integração
/// traduzir a votação direto para o setup daquele jogo sem tabela
/// de tradução. A integração pode trocar a lista (ex.: categorias
/// da turma salvas) ao iniciar a configuração.
List<ItemConfigAmbiente> itensConfigPadrao(String jogoId) => switch (jogoId) {
  'stop' => const [
    ItemConfigAmbiente(id: 'nome_de_pessoa', rotulo: 'Nome de pessoa'),
    ItemConfigAmbiente(id: 'cidade', rotulo: 'Cidade'),
    ItemConfigAmbiente(id: 'pais', rotulo: 'País'),
    ItemConfigAmbiente(id: 'animal', rotulo: 'Animal'),
    ItemConfigAmbiente(id: 'comida', rotulo: 'Comida'),
    ItemConfigAmbiente(id: 'fruta', rotulo: 'Fruta'),
    ItemConfigAmbiente(id: 'objeto_da_casa', rotulo: 'Objeto da casa'),
    ItemConfigAmbiente(id: 'profissao', rotulo: 'Profissão'),
    ItemConfigAmbiente(id: 'filme', rotulo: 'Filme ou série'),
    ItemConfigAmbiente(id: 'musica', rotulo: 'Música'),
    ItemConfigAmbiente(id: 'marca', rotulo: 'Marca famosa'),
    ItemConfigAmbiente(id: 'cor', rotulo: 'Cor'),
    ItemConfigAmbiente(id: 'esporte', rotulo: 'Esporte'),
    ItemConfigAmbiente(id: 'personagem_famoso', rotulo: 'Personagem famoso'),
  ],
  // REMATE: categorias temáticas reais do banco de frases
  // (`fraseCategorias`); o modo/clima é a parte geral do anfitrião.
  'ultima-palavra' => const [
    ItemConfigAmbiente(id: 'Cotidiano', rotulo: 'Cotidiano'),
    ItemConfigAmbiente(id: 'Escola e trabalho', rotulo: 'Escola e trabalho'),
    ItemConfigAmbiente(id: 'Família', rotulo: 'Família'),
    ItemConfigAmbiente(id: 'Animais', rotulo: 'Animais'),
    ItemConfigAmbiente(id: 'Comida', rotulo: 'Comida'),
    ItemConfigAmbiente(id: 'Tecnologia', rotulo: 'Tecnologia'),
    ItemConfigAmbiente(id: 'Viagem e natureza', rotulo: 'Viagem e natureza'),
    ItemConfigAmbiente(
      id: 'Esporte e brincadeiras',
      rotulo: 'Esporte e brincadeiras',
    ),
    ItemConfigAmbiente(id: 'Romance', rotulo: 'Romance'),
    ItemConfigAmbiente(id: 'Polêmicas leves', rotulo: 'Polêmicas leves'),
  ],
  'desenho' => const [
    ItemConfigAmbiente(id: 'animais', rotulo: 'Animais'),
    ItemConfigAmbiente(id: 'objetos', rotulo: 'Objetos'),
    ItemConfigAmbiente(id: 'cenas', rotulo: 'Cenas absurdas'),
    ItemConfigAmbiente(id: 'profissoes', rotulo: 'Profissões'),
    ItemConfigAmbiente(id: 'comidas', rotulo: 'Comidas'),
    ItemConfigAmbiente(id: 'lugares', rotulo: 'Lugares'),
    ItemConfigAmbiente(id: 'acoes', rotulo: 'Ações'),
  ],
  'impostor' => const [
    ItemConfigAmbiente(id: 'animais', rotulo: 'Animais'),
    ItemConfigAmbiente(id: 'comidas', rotulo: 'Comidas'),
    ItemConfigAmbiente(id: 'lugares', rotulo: 'Lugares'),
    ItemConfigAmbiente(id: 'profissoes', rotulo: 'Profissões'),
    ItemConfigAmbiente(id: 'casa', rotulo: 'Casa'),
    ItemConfigAmbiente(id: 'cinema', rotulo: 'Cinema'),
    ItemConfigAmbiente(id: 'corpo', rotulo: 'Corpo'),
    ItemConfigAmbiente(id: 'escola', rotulo: 'Escola'),
    ItemConfigAmbiente(id: 'esportes', rotulo: 'Esportes'),
    ItemConfigAmbiente(id: 'festa', rotulo: 'Festa'),
    ItemConfigAmbiente(id: 'natureza', rotulo: 'Natureza'),
    ItemConfigAmbiente(id: 'praia', rotulo: 'Praia'),
    ItemConfigAmbiente(id: 'tecnologia', rotulo: 'Tecnologia'),
    ItemConfigAmbiente(id: 'transporte', rotulo: 'Transporte'),
  ],
  'mimica' => const [
    ItemConfigAmbiente(id: 'animais', rotulo: 'Animais'),
    ItemConfigAmbiente(id: 'profissoes', rotulo: 'Profissões'),
    ItemConfigAmbiente(id: 'acoes', rotulo: 'Ações'),
    ItemConfigAmbiente(id: 'objetos', rotulo: 'Objetos'),
    ItemConfigAmbiente(id: 'esportes', rotulo: 'Esportes'),
    ItemConfigAmbiente(id: 'comidas', rotulo: 'Comidas'),
    ItemConfigAmbiente(id: 'lugares', rotulo: 'Lugares'),
    ItemConfigAmbiente(id: 'personagens', rotulo: 'Personagens'),
  ],
  'quem-sou-eu' => const [
    ItemConfigAmbiente(id: 'animais', rotulo: 'Animais'),
    ItemConfigAmbiente(id: 'profissoes', rotulo: 'Profissões'),
    ItemConfigAmbiente(id: 'contos', rotulo: 'Contos e folclore'),
    ItemConfigAmbiente(id: 'historicas', rotulo: 'Figuras históricas'),
    ItemConfigAmbiente(id: 'objetos', rotulo: 'Objetos e comidas'),
    ItemConfigAmbiente(id: 'natureza', rotulo: 'Natureza'),
  ],
  // GOLPE: a turma vota nas expansões; sem voto, base clássica
  // (Duque + Embaixador, sem A Reforma).
  'golpe' => const [
    ItemConfigAmbiente(id: 'reforma', rotulo: 'A Reforma (religiões e Asilo)'),
    ItemConfigAmbiente(id: 'especulador', rotulo: 'Especulador no lugar do Duque'),
    ItemConfigAmbiente(id: 'burocrata', rotulo: 'Burocrata no lugar do Duque'),
    ItemConfigAmbiente(id: 'inquisidor', rotulo: 'Inquisidor no lugar do Embaixador'),
    ItemConfigAmbiente(id: 'bobo', rotulo: 'Bobo da Corte no lugar do Embaixador'),
    ItemConfigAmbiente(id: 'socialista', rotulo: 'Socialista no lugar do Embaixador'),
  ],
  'devaneio' => const [
    ItemConfigAmbiente(id: 'ceu', rotulo: 'Céu e nuvens'),
    ItemConfigAmbiente(id: 'mar', rotulo: 'Mar profundo'),
    ItemConfigAmbiente(id: 'floresta', rotulo: 'Floresta viva'),
    ItemConfigAmbiente(id: 'deserto', rotulo: 'Deserto dourado'),
    ItemConfigAmbiente(id: 'cidade', rotulo: 'Cidade sonhada'),
    ItemConfigAmbiente(id: 'gelo', rotulo: 'Reino de gelo'),
  ],
  _ => const [],
};

/// Quantos itens entram por padrão em cada jogo (o anfitrião pode
/// mudar: é ele quem define a quantidade da votação).
int quantidadeItensPadrao(String jogoId) => switch (jogoId) {
  'stop' => 8,
  'ultima-palavra' => 3,
  'impostor' || 'mimica' || 'devaneio' => 4,
  'golpe' => 2,
  _ => 3,
};

/// Configuração geral padrão de cada jogo: a noite padrão é a
/// partida padrão daquele jogo (STOP escreve em 90s, FARSANTE dá
/// 45s de pista, CORPO FALA são 2 voltas de 90s...), não um
/// genérico 5/60 para todos.
ConfiguracaoGeralAmbiente configuracaoPadraoAmbiente(
  String jogoId,
) => switch (jogoId) {
  'stop' ||
  'desenho' => const ConfiguracaoGeralAmbiente(rodadas: 5, tempoSegundos: 90),
  'impostor' => const ConfiguracaoGeralAmbiente(rodadas: 5, tempoSegundos: 45),
  'mimica' || 'quem-sou-eu' => const ConfiguracaoGeralAmbiente(
    rodadas: 2,
    tempoSegundos: 90,
  ),
  'devaneio' => const ConfiguracaoGeralAmbiente(rodadas: 12, tempoSegundos: 60),
  'golpe' => const ConfiguracaoGeralAmbiente(rodadas: 1, tempoSegundos: 25),
  _ => const ConfiguracaoGeralAmbiente(),
};

/// Rótulo da votação de itens de cada jogo ("categorias" etc.).
String rotuloItensConfig(String jogoId) => switch (jogoId) {
  'stop' ||
  'ultima-palavra' ||
  'impostor' ||
  'mimica' ||
  'quem-sou-eu' => 'categorias',
  'devaneio' => 'mundos',
  'golpe' => 'expansões',
  _ => 'temas',
};

/// Configuração geral que o anfitrião monta antes de cada jogo.
/// Campos genéricos de propósito: cada jogo lê o que usa (o STOP
/// lê rodadas/tempo; o REMATE lê modo/rodadas...) e a integração
/// traduz para a configuração própria daquele jogo.
class ConfiguracaoGeralAmbiente {
  const ConfiguracaoGeralAmbiente({
    this.rodadas = 5,
    this.tempoSegundos = 60,
    this.modo = 'classico',
  });

  final int rodadas;
  final int tempoSegundos;

  /// Modo/clima geral (`classico`, `familia`, `relampago`...).
  final String modo;

  ConfiguracaoGeralAmbiente copyWith({
    int? rodadas,
    int? tempoSegundos,
    String? modo,
  }) => ConfiguracaoGeralAmbiente(
    rodadas: (rodadas ?? this.rodadas).clamp(1, 20),
    tempoSegundos: (tempoSegundos ?? this.tempoSegundos).clamp(15, 300),
    modo: modo ?? this.modo,
  );

  Map<String, Object?> toJson() => {
    'rodadas': rodadas,
    'tempoSegundos': tempoSegundos,
    'modo': modo,
  };

  static ConfiguracaoGeralAmbiente fromJson(Object? json) {
    if (json is! Map) return const ConfiguracaoGeralAmbiente();
    int inteiro(Object? v, int padrao) => v is num ? v.toInt() : padrao;
    final modo = json['modo'];
    return ConfiguracaoGeralAmbiente(
      rodadas: inteiro(json['rodadas'], 5),
      tempoSegundos: inteiro(json['tempoSegundos'], 60),
      modo: modo is String && modo.isNotEmpty ? modo : 'classico',
    ).copyWith();
  }
}

/// Um jogador dentro do ambiente. Nome/avatar/cor/estilo são os do
/// perfil (mesmos ids da sala: `avatarId`, `corId`, estilo
/// codificado `v2|ac=...`), para desenhar com `PlayerAvatar`.
class JogadorAmbiente {
  JogadorAmbiente({
    required this.id,
    required this.nome,
    this.avatarId = '',
    this.corId = '',
    this.estilo = '',
    this.ehAnfitriao = false,
    this.ehBot = false,
    this.pronto = false,
    this.conectado = true,
    this.moedasNoite = 0,
  });

  final String id;
  String nome;
  String avatarId;
  String corId;

  /// Estilo codificado do avatar (`AvatarStyle.encode()`).
  String estilo;
  bool ehAnfitriao;

  /// Bot do solo: marcado em tudo (lobby, placar, votos).
  final bool ehBot;
  bool pronto;
  bool conectado;

  /// Moedas ganhas nesta noite (placar vivo; a permanente é do
  /// ranking/loja, creditada pela integração ao registrar).
  int moedasNoite;

  Map<String, Object?> toJson() => {
    'id': id,
    'nome': nome,
    'avatarId': avatarId,
    'corId': corId,
    'estilo': estilo,
    'ehAnfitriao': ehAnfitriao,
    'ehBot': ehBot,
    'pronto': pronto,
    'conectado': conectado,
    'moedasNoite': moedasNoite,
  };

  static JogadorAmbiente? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final nome = json['nome'];
    if (id is! String || id.isEmpty || nome is! String) return null;
    String texto(Object? v) => v is String ? v : '';
    return JogadorAmbiente(
      id: id,
      nome: nome,
      avatarId: texto(json['avatarId']),
      corId: texto(json['corId']),
      estilo: texto(json['estilo']),
      ehAnfitriao: json['ehAnfitriao'] == true,
      ehBot: json['ehBot'] == true,
      pronto: json['pronto'] == true,
      conectado: json['conectado'] != false,
      moedasNoite: json['moedasNoite'] is num
          ? (json['moedasNoite'] as num).toInt()
          : 0,
    );
  }
}

/// Uma urna da noite: opções, votos de cada jogador (até
/// [votosPorPessoa] escolhas), quem já confirmou e a contagem ao
/// vivo. Serve para jogos, itens de configuração e próximo passo —
/// a regra de seleção é uma só.
class UrnaAmbiente {
  UrnaAmbiente({required List<String> opcoes, required this.votosPorPessoa})
    : opcoes = List.unmodifiable(opcoes);

  /// Ids votáveis, na ordem de exibição.
  final List<String> opcoes;

  /// Quantas escolhas cada jogador faz (ex.: 3 jogos, 8 categorias).
  final int votosPorPessoa;

  final Map<String, Set<String>> _votos = {};
  final Set<String> _confirmados = {};

  Map<String, Set<String>> get votos => Map.unmodifiable({
    for (final e in _votos.entries) e.key: Set.unmodifiable(e.value),
  });
  Set<String> get confirmados => Set.unmodifiable(_confirmados);

  Set<String> votosDe(String jogadorId) =>
      Set.unmodifiable(_votos[jogadorId] ?? const <String>{});
  bool confirmou(String jogadorId) => _confirmados.contains(jogadorId);

  /// Marca/desmarca uma opção. Quem já confirmou não muda o voto
  /// (confirmou, travou — mesma regra das respostas dos jogos).
  ResultadoAmbiente alternar(String jogadorId, String opcaoId) {
    if (!opcoes.contains(opcaoId)) {
      return const ResultadoAmbiente.recusado(
        'Essa opção não está na votação.',
      );
    }
    if (_confirmados.contains(jogadorId)) {
      return const ResultadoAmbiente.recusado(
        'Você já confirmou — o voto travou.',
      );
    }
    final meus = _votos.putIfAbsent(jogadorId, () => <String>{});
    if (meus.contains(opcaoId)) {
      meus.remove(opcaoId);
    } else {
      if (meus.length >= votosPorPessoa) {
        return ResultadoAmbiente.recusado(
          'Você já escolheu $votosPorPessoa — tire uma para trocar.',
        );
      }
      meus.add(opcaoId);
    }
    return const ResultadoAmbiente.ok();
  }

  /// Define os votos de uma vez (bots e restauração de estado).
  ResultadoAmbiente definirVotos(String jogadorId, Iterable<String> escolhas) {
    if (_confirmados.contains(jogadorId)) {
      return const ResultadoAmbiente.recusado(
        'Você já confirmou — o voto travou.',
      );
    }
    final validas = escolhas.where(opcoes.contains).toSet();
    if (validas.length > votosPorPessoa) {
      return ResultadoAmbiente.recusado(
        'São $votosPorPessoa escolhas por pessoa.',
      );
    }
    _votos[jogadorId] = validas;
    return const ResultadoAmbiente.ok();
  }

  /// Confirma o voto: exige exatamente [votosPorPessoa] escolhas
  /// (ou todas as opções, se houver menos opções que isso).
  ResultadoAmbiente confirmar(String jogadorId) {
    final exigidas = math.min(votosPorPessoa, opcoes.length);
    final meus = _votos[jogadorId]?.length ?? 0;
    if (meus < exigidas) {
      return ResultadoAmbiente.recusado(
        'Escolha $exigidas para confirmar (faltam ${exigidas - meus}).',
      );
    }
    _confirmados.add(jogadorId);
    return const ResultadoAmbiente.ok();
  }

  /// Contagem ao vivo: opção -> votos (só votos confirmados?
  /// Não: ao vivo mostra também quem ainda está escolhendo, para a
  /// turma ver a disputa acontecendo; a seleção final usa os
  /// confirmados — ver [selecionadas]).
  Map<String, int> contagem({bool apenasConfirmados = false}) {
    final resultado = {for (final opcao in opcoes) opcao: 0};
    for (final entrada in _votos.entries) {
      if (apenasConfirmados && !_confirmados.contains(entrada.key)) {
        continue;
      }
      for (final opcao in entrada.value) {
        resultado[opcao] = (resultado[opcao] ?? 0) + 1;
      }
    }
    return resultado;
  }

  /// Opções ordenadas: mais votadas primeiro (votos confirmados),
  /// empate resolvido pela chave da semente — justo e igual em
  /// todos os aparelhos. [rodada] muda a chave entre votações da
  /// mesma noite (o mesmo empate não ganha sempre).
  List<String> ordenadas({required int semente, int rodada = 0}) {
    final votos = contagem(apenasConfirmados: true);
    final lista = [...opcoes];
    lista.sort((a, b) {
      final porVotos = (votos[b] ?? 0).compareTo(votos[a] ?? 0);
      if (porVotos != 0) return porVotos;
      final chave = chaveDesempate(
        semente,
        rodada,
        a,
      ).compareTo(chaveDesempate(semente, rodada, b));
      if (chave != 0) return chave;
      return a.compareTo(b);
    });
    return lista;
  }

  /// As [quantidade] mais votadas, já na ordem da fila/resultado.
  List<String> selecionadas(
    int quantidade, {
    required int semente,
    int rodada = 0,
  }) => ordenadas(
    semente: semente,
    rodada: rodada,
  ).take(quantidade.clamp(0, opcoes.length)).toList();

  /// Quem ainda não confirmou, entre [jogadores] (para a espera
  /// mostrar quem falta, como no resto da Turmora).
  List<String> quemFalta(Iterable<String> jogadores) => [
    for (final id in jogadores)
      if (!_confirmados.contains(id)) id,
  ];

  bool todosConfirmaram(Iterable<String> jogadores) =>
      quemFalta(jogadores).isEmpty;

  Map<String, Object?> toJson() => {
    'opcoes': opcoes,
    'votosPorPessoa': votosPorPessoa,
    'votos': {for (final e in _votos.entries) e.key: e.value.toList()..sort()},
    'confirmados': _confirmados.toList()..sort(),
  };

  static UrnaAmbiente? fromJson(Object? json) {
    if (json is! Map) return null;
    final opcoesJson = json['opcoes'];
    if (opcoesJson is! List) return null;
    final opcoes = [
      for (final o in opcoesJson)
        if (o is String && o.isNotEmpty) o,
    ];
    if (opcoes.isEmpty) return null;
    final porPessoa = json['votosPorPessoa'];
    final urna = UrnaAmbiente(
      opcoes: opcoes,
      votosPorPessoa: porPessoa is num ? porPessoa.toInt().clamp(1, 99) : 1,
    );
    final votosJson = json['votos'];
    if (votosJson is Map) {
      for (final entrada in votosJson.entries) {
        final quem = entrada.key;
        final escolhas = entrada.value;
        if (quem is String && escolhas is List) {
          urna._votos[quem] = {
            for (final c in escolhas)
              if (c is String && opcoes.contains(c)) c,
          };
        }
      }
    }
    final confirmadosJson = json['confirmados'];
    if (confirmadosJson is List) {
      for (final id in confirmadosJson) {
        if (id is String) urna._confirmados.add(id);
      }
    }
    return urna;
  }
}

/// Chave de desempate: FNV-1a de `semente|rodada|id`. Determinística
/// em qualquer aparelho (inteiros de 64 bits do Dart), sem depender
/// de `hashCode` de String, que não é estável entre execuções.
int chaveDesempate(int semente, int rodada, String id) {
  var hash = 0xcbf29ce484222325;
  final texto = '$semente|$rodada|$id';
  for (final unidade in texto.codeUnits) {
    hash ^= unidade;
    hash = (hash * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
  }
  // Mistura final (splitmix64) para espalhar chaves vizinhas.
  hash ^= hash >> 30;
  hash = (hash * 0xbf58476d1ce4e5b9) & 0xFFFFFFFFFFFFFFFF;
  hash ^= hash >> 27;
  return hash;
}

/// Moedas da noite por colocação num jogo (1º ganha mais; todo
/// mundo ganha alguma coisa por jogar). A integração credita o
/// mesmo valor no ranking geral ao registrar a partida.
int moedasPorColocacao(int colocacao) => switch (colocacao) {
  1 => 30,
  2 => 20,
  3 => 15,
  _ => 10,
};

/// Resultado de um jogo já jogado na noite.
class ResultadoJogoNoite {
  const ResultadoJogoNoite({
    required this.jogoId,
    required this.pontosPorJogador,
    required this.itensSelecionados,
  });

  final String jogoId;

  /// Pontos finais daquele jogo, por id de jogador.
  final Map<String, int> pontosPorJogador;

  /// Itens que a turma votou para aquela partida (transparência).
  final List<String> itensSelecionados;

  Map<String, Object?> toJson() => {
    'jogoId': jogoId,
    'pontosPorJogador': pontosPorJogador,
    'itensSelecionados': itensSelecionados,
  };

  static ResultadoJogoNoite? fromJson(Object? json) {
    if (json is! Map) return null;
    final jogoId = json['jogoId'];
    if (jogoId is! String || jogoId.isEmpty) return null;
    final pontos = <String, int>{};
    final pontosJson = json['pontosPorJogador'];
    if (pontosJson is Map) {
      for (final e in pontosJson.entries) {
        if (e.key is String && e.value is num) {
          pontos[e.key as String] = (e.value as num).toInt();
        }
      }
    }
    final itensJson = json['itensSelecionados'];
    return ResultadoJogoNoite(
      jogoId: jogoId,
      pontosPorJogador: pontos,
      itensSelecionados: [
        if (itensJson is List)
          for (final i in itensJson)
            if (i is String) i,
      ],
    );
  }
}

/// Opções do voto entre jogos. `jogo:<id>` pede um jogo específico
/// fora da fila (entra na frente dela).
abstract final class ProximoPassoAmbiente {
  static const String proximoDaFila = 'proximo';
  static const String revanche = 'revanche';
  static const String encerrar = 'encerrar';
  static String jogoEspecifico(String jogoId) => 'jogo:$jogoId';
  static String? jogoDoPasso(String passo) =>
      passo.startsWith('jogo:') ? passo.substring(5) : null;
}

/// O ambiente da noite inteiro: jogadores, fases, urnas, fila,
/// configuração, placar e histórico. O anfitrião é a autoridade:
/// aplica as ações aqui e distribui [toJson] para a sala.
class AmbienteNoite {
  AmbienteNoite({
    required JogadorAmbiente anfitriao,
    required this.semente,
    this.votosJogosPorPessoa = 3,
    this.jogosNaFila = 3,
    this.codigoSala = '',
  }) : jogadores = [anfitriao..ehAnfitriao = true];

  AmbienteNoite._({
    required this.semente,
    required this.votosJogosPorPessoa,
    required this.jogosNaFila,
    required this.codigoSala,
    required this.jogadores,
  });

  /// Semente do desempate justo (sorteada pelo anfitrião).
  final int semente;

  /// Quantos jogos cada pessoa escolhe na votação do catálogo.
  int votosJogosPorPessoa;

  /// Quantos jogos entram na fila da noite.
  int jogosNaFila;

  /// Código da sala/QR, só para exibição no lobby.
  String codigoSala;

  final List<JogadorAmbiente> jogadores;
  FaseAmbiente fase = FaseAmbiente.lobby;

  /// Urna dos jogos (fase catálogo).
  UrnaAmbiente? urnaJogos;

  /// Fila da noite: ids de jogo na ordem de jogar (mais votado
  /// primeiro). O próximo é sempre o primeiro da lista.
  List<String> fila = [];

  /// Contagem final da votação de jogos (transparência).
  Map<String, int> contagemJogos = {};

  /// A turma está vendo o resultado da votação de jogos (antes da
  /// fila)? Sincronizado: o anfitrião avança e todos veem juntos.
  bool mostrarResultadoJogos = false;

  /// Jogo sendo configurado/jogado agora.
  String? jogoAtualId;

  /// Configuração geral montada pelo anfitrião para o jogo atual.
  ConfiguracaoGeralAmbiente configuracaoAtual =
      const ConfiguracaoGeralAmbiente();

  /// Itens votáveis do jogo atual e a urna deles.
  List<ItemConfigAmbiente> itensConfig = [];
  int quantidadeItens = 0;
  UrnaAmbiente? urnaItens;

  /// Etapa da configuração compartilhada: 0 geral do anfitrião,
  /// 1 votação de itens da turma, 2 resultado dos itens.
  /// Sincronizada no JSON para todos os celulares estarem na
  /// mesma página (o anfitrião avança).
  int etapaConfiguracao = 0;

  /// Resultado transparente da votação de itens.
  Map<String, int> contagemItens = {};
  List<String> itensSelecionados = [];

  /// Urna do próximo passo (fase entre-jogos).
  UrnaAmbiente? urnaProximo;

  /// Jogos já jogados, na ordem, com os pontos de cada um.
  final List<ResultadoJogoNoite> historico = [];

  /// Quantas votações já houve (muda a chave de desempate).
  int _rodadaVotacao = 0;
  int get rodadaVotacao => _rodadaVotacao;

  JogadorAmbiente? jogadorPorId(String id) {
    for (final jogador in jogadores) {
      if (jogador.id == id) return jogador;
    }
    return null;
  }

  JogadorAmbiente? get anfitriao {
    for (final jogador in jogadores) {
      if (jogador.ehAnfitriao) return jogador;
    }
    return jogadores.isEmpty ? null : jogadores.first;
  }

  bool ehAnfitriao(String jogadorId) => anfitriao?.id == jogadorId;

  /// Jogadores que votam (conectados; bot vota no solo).
  List<JogadorAmbiente> get votantes => [
    for (final jogador in jogadores)
      if (jogador.conectado) jogador,
  ];

  List<String> get _idsVotantes => [for (final j in votantes) j.id];

  // --- Lobby ------------------------------------------------------

  ResultadoAmbiente adicionarJogador(JogadorAmbiente jogador) {
    if (jogadorPorId(jogador.id) != null) {
      return const ResultadoAmbiente.recusado(
        'Esse jogador já está no ambiente.',
      );
    }
    if (jogadores.length >= 12) {
      return const ResultadoAmbiente.recusado(
        'O ambiente já tem 12 pessoas — a noite está cheia.',
      );
    }
    jogador.ehAnfitriao = false;
    jogadores.add(jogador);
    return const ResultadoAmbiente.ok();
  }

  /// Saiu: remove dos votos pendentes e, se era o anfitrião, o
  /// próximo humano conectado assume (bot nunca vira anfitrião).
  ResultadoAmbiente removerJogador(String jogadorId) {
    final jogador = jogadorPorId(jogadorId);
    if (jogador == null) {
      return const ResultadoAmbiente.recusado('Jogador não está no ambiente.');
    }
    final eraAnfitriao = jogador.ehAnfitriao;
    jogadores.remove(jogador);
    if (eraAnfitriao && jogadores.isNotEmpty) {
      final novo = jogadores.firstWhere(
        (j) => !j.ehBot && j.conectado,
        orElse: () => jogadores.first,
      );
      novo.ehAnfitriao = true;
    }
    return const ResultadoAmbiente.ok();
  }

  ResultadoAmbiente atualizarPersonagem(
    String jogadorId, {
    String? nome,
    String? avatarId,
    String? corId,
    String? estilo,
  }) {
    final jogador = jogadorPorId(jogadorId);
    if (jogador == null) {
      return const ResultadoAmbiente.recusado('Jogador não está no ambiente.');
    }
    if (nome != null && nome.trim().isNotEmpty) jogador.nome = nome.trim();
    if (avatarId != null) jogador.avatarId = avatarId;
    if (corId != null) jogador.corId = corId;
    if (estilo != null) jogador.estilo = estilo;
    return const ResultadoAmbiente.ok();
  }

  ResultadoAmbiente marcarPronto(String jogadorId, bool pronto) {
    final jogador = jogadorPorId(jogadorId);
    if (jogador == null) {
      return const ResultadoAmbiente.recusado('Jogador não está no ambiente.');
    }
    jogador.pronto = pronto;
    return const ResultadoAmbiente.ok();
  }

  bool get todosProntos =>
      votantes.isNotEmpty && votantes.every((j) => j.pronto);

  // --- Catálogo e votação de jogos --------------------------------

  /// Anfitrião abre o catálogo: a turma navega e vota. [votos] e
  /// [naFila] permitem ajustar na hora (ex.: noite curta = 2 jogos).
  ResultadoAmbiente abrirCatalogo(String quemPede, {int? votos, int? naFila}) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Só o anfitrião abre o catálogo.',
      );
    }
    if (fase != FaseAmbiente.lobby && fase != FaseAmbiente.fila) {
      return const ResultadoAmbiente.recusado(
        'O catálogo abre a partir do lobby.',
      );
    }
    if (votantes.length < 2) {
      return const ResultadoAmbiente.recusado(
        'Chame pelo menos mais uma pessoa (ou jogue no solo com bots).',
      );
    }
    if (votos != null) {
      votosJogosPorPessoa = votos.clamp(1, catalogoAmbiente.length);
    }
    if (naFila != null) {
      jogosNaFila = naFila.clamp(1, catalogoAmbiente.length);
    }
    _rodadaVotacao++;
    urnaJogos = UrnaAmbiente(
      opcoes: [for (final jogo in catalogoAmbiente) jogo.id],
      votosPorPessoa: votosJogosPorPessoa,
    );
    contagemJogos = {};
    mostrarResultadoJogos = false;
    fase = FaseAmbiente.catalogo;
    return const ResultadoAmbiente.ok();
  }

  ResultadoAmbiente votarJogo(String jogadorId, String jogoId) {
    if (fase != FaseAmbiente.catalogo || urnaJogos == null) {
      return const ResultadoAmbiente.recusado(
        'A votação de jogos não está aberta.',
      );
    }
    if (jogadorPorId(jogadorId) == null) {
      return const ResultadoAmbiente.recusado('Jogador não está no ambiente.');
    }
    return urnaJogos!.alternar(jogadorId, jogoId);
  }

  ResultadoAmbiente confirmarVotosJogos(String jogadorId) {
    if (fase != FaseAmbiente.catalogo || urnaJogos == null) {
      return const ResultadoAmbiente.recusado(
        'A votação de jogos não está aberta.',
      );
    }
    return urnaJogos!.confirmar(jogadorId);
  }

  bool get votacaoJogosCompleta =>
      urnaJogos?.todosConfirmaram(_idsVotantes) ?? false;

  /// Fecha a votação e monta a fila: os [jogosNaFila] mais votados,
  /// na ordem dos votos (empate pela semente). O anfitrião pode
  /// fechar antes de todos confirmarem (quem não confirmou não
  /// conta) — mas não sem nenhum voto confirmado.
  ResultadoAmbiente fecharVotacaoJogos(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Só o anfitrião fecha a votação.',
      );
    }
    if (fase != FaseAmbiente.catalogo || urnaJogos == null) {
      return const ResultadoAmbiente.recusado(
        'A votação de jogos não está aberta.',
      );
    }
    if (urnaJogos!.confirmados.isEmpty) {
      return const ResultadoAmbiente.recusado(
        'Ninguém confirmou o voto ainda.',
      );
    }
    contagemJogos = urnaJogos!.contagem(apenasConfirmados: true);
    fila = urnaJogos!.selecionadas(
      jogosNaFila,
      semente: semente,
      rodada: _rodadaVotacao,
    );
    mostrarResultadoJogos = true;
    fase = FaseAmbiente.fila;
    return const ResultadoAmbiente.ok();
  }

  /// Anfitrião sai do resultado da votação para a fila (todos os
  /// celulares acompanham pelo estado sincronizado).
  ResultadoAmbiente verFila(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'O anfitrião avança para a fila.',
      );
    }
    mostrarResultadoJogos = false;
    return const ResultadoAmbiente.ok();
  }

  // --- Configuração compartilhada ---------------------------------

  String? get proximoDaFila => fila.isEmpty ? null : fila.first;

  /// Anfitrião inicia o próximo jogo da fila: abre a configuração
  /// compartilhada dele (geral dele + votação de itens da turma).
  /// [itens] e [quantidade] permitem trocar o padrão (ex.:
  /// categorias salvas da turma, ou 6 em vez de 8).
  ResultadoAmbiente iniciarConfiguracao(
    String quemPede, {
    List<ItemConfigAmbiente>? itens,
    int? quantidade,
    ConfiguracaoGeralAmbiente? geral,
  }) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Só o anfitrião inicia o próximo jogo.',
      );
    }
    if (fase != FaseAmbiente.fila && fase != FaseAmbiente.entreJogos) {
      return const ResultadoAmbiente.recusado(
        'Configure o jogo a partir da fila ou entre jogos.',
      );
    }
    final proximo = proximoDaFila;
    if (proximo == null) {
      return const ResultadoAmbiente.recusado(
        'A fila acabou — vote nos próximos jogos ou encerre a noite.',
      );
    }
    jogoAtualId = proximo;
    configuracaoAtual = geral ?? configuracaoPadraoAmbiente(proximo);
    itensConfig = itens ?? itensConfigPadrao(proximo);
    quantidadeItens = (quantidade ?? quantidadeItensPadrao(proximo)).clamp(
      1,
      itensConfig.isEmpty ? 1 : itensConfig.length,
    );
    _rodadaVotacao++;
    urnaItens = itensConfig.isEmpty
        ? null
        : UrnaAmbiente(
            opcoes: [for (final item in itensConfig) item.id],
            votosPorPessoa: quantidadeItens,
          );
    contagemItens = {};
    itensSelecionados = [];
    etapaConfiguracao = 0;
    urnaProximo = null;
    fase = FaseAmbiente.configuracao;
    return const ResultadoAmbiente.ok();
  }

  /// Parte geral da configuração: só o anfitrião monta.
  ResultadoAmbiente definirConfiguracaoGeral(
    String quemPede,
    ConfiguracaoGeralAmbiente geral,
  ) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'A configuração geral é do anfitrião — os itens são da turma.',
      );
    }
    if (fase != FaseAmbiente.configuracao) {
      return const ResultadoAmbiente.recusado(
        'Não há jogo em configuração agora.',
      );
    }
    configuracaoAtual = geral.copyWith();
    return const ResultadoAmbiente.ok();
  }

  /// Anfitrião muda quantos itens entram (ex.: 8 categorias viram
  /// 6): reabre a urna com a nova quantidade, votos zerados.
  ResultadoAmbiente definirQuantidadeItens(String quemPede, int quantidade) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Quem define a quantidade é o anfitrião.',
      );
    }
    if (fase != FaseAmbiente.configuracao || itensConfig.isEmpty) {
      return const ResultadoAmbiente.recusado('Não há votação de itens agora.');
    }
    quantidadeItens = quantidade.clamp(1, itensConfig.length);
    _rodadaVotacao++;
    urnaItens = UrnaAmbiente(
      opcoes: [for (final item in itensConfig) item.id],
      votosPorPessoa: quantidadeItens,
    );
    contagemItens = {};
    itensSelecionados = [];
    return const ResultadoAmbiente.ok();
  }

  /// Anfitrião avança a página da configuração (geral → itens →
  /// resultado). A turma acompanha pelo estado sincronizado; na
  /// etapa dos itens, cada um vota no próprio celular.
  ResultadoAmbiente avancarEtapaConfiguracao(String quemPede, int etapa) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'O anfitrião avança a configuração.',
      );
    }
    if (fase != FaseAmbiente.configuracao) {
      return const ResultadoAmbiente.recusado(
        'Não há jogo em configuração agora.',
      );
    }
    etapaConfiguracao = etapa.clamp(0, 2);
    return const ResultadoAmbiente.ok();
  }

  ResultadoAmbiente votarItem(String jogadorId, String itemId) {
    if (fase != FaseAmbiente.configuracao || urnaItens == null) {
      return const ResultadoAmbiente.recusado(
        'A votação de itens não está aberta.',
      );
    }
    if (jogadorPorId(jogadorId) == null) {
      return const ResultadoAmbiente.recusado('Jogador não está no ambiente.');
    }
    return urnaItens!.alternar(jogadorId, itemId);
  }

  ResultadoAmbiente confirmarVotosItens(String jogadorId) {
    if (fase != FaseAmbiente.configuracao || urnaItens == null) {
      return const ResultadoAmbiente.recusado(
        'A votação de itens não está aberta.',
      );
    }
    return urnaItens!.confirmar(jogadorId);
  }

  bool get votacaoItensCompleta =>
      urnaItens?.todosConfirmaram(_idsVotantes) ?? true;

  /// Fecha a votação de itens: entram os [quantidadeItens] mais
  /// votados e a contagem completa fica guardada para mostrar.
  ResultadoAmbiente fecharVotacaoItens(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Só o anfitrião fecha a votação.',
      );
    }
    if (fase != FaseAmbiente.configuracao) {
      return const ResultadoAmbiente.recusado(
        'Não há jogo em configuração agora.',
      );
    }
    if (urnaItens == null) {
      itensSelecionados = [];
      contagemItens = {};
      etapaConfiguracao = 2;
      return const ResultadoAmbiente.ok();
    }
    if (urnaItens!.confirmados.isEmpty) {
      return const ResultadoAmbiente.recusado(
        'Ninguém confirmou o voto ainda.',
      );
    }
    contagemItens = urnaItens!.contagem(apenasConfirmados: true);
    itensSelecionados = urnaItens!.selecionadas(
      quantidadeItens,
      semente: semente,
      rodada: _rodadaVotacao,
    );
    etapaConfiguracao = 2;
    return const ResultadoAmbiente.ok();
  }

  bool get itensFechados => itensSelecionados.isNotEmpty || urnaItens == null;

  /// Anfitrião começa o jogo configurado: a integração abre a sala
  /// daquele jogo com [configuracaoAtual] + [itensSelecionados].
  ResultadoAmbiente comecarJogo(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado('Só o anfitrião começa o jogo.');
    }
    if (fase != FaseAmbiente.configuracao || jogoAtualId == null) {
      return const ResultadoAmbiente.recusado(
        'Configure o jogo antes de começar.',
      );
    }
    if (!itensFechados) {
      return const ResultadoAmbiente.recusado(
        'Feche a votação de itens antes de começar.',
      );
    }
    fase = FaseAmbiente.jogando;
    return const ResultadoAmbiente.ok();
  }

  /// Jogo cancelado antes de terminar (anfitrião voltou sem
  /// concluir, ou a sala recusou o início por gente de menos):
  /// volta para o resultado da configuração, com tempo, rodadas
  /// e itens votados preservados — tentar de novo é um toque em
  /// Começar, sem refazer a configuração inteira.
  ResultadoAmbiente cancelarJogoAtual(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado('Só o anfitrião cancela o jogo.');
    }
    if (fase != FaseAmbiente.jogando) {
      return const ResultadoAmbiente.recusado('Nenhum jogo em andamento.');
    }
    fase = FaseAmbiente.configuracao;
    etapaConfiguracao = 2;
    mostrarResultadoJogos = false;
    return const ResultadoAmbiente.ok();
  }

  /// Presença na sala: caiu/reconectou sem sair da noite (votos e
  /// placar ficam; quem está fora não segura as confirmações).
  ResultadoAmbiente definirConectado(String jogadorId, bool conectado) {
    final jogador = jogadorPorId(jogadorId);
    if (jogador == null) {
      return const ResultadoAmbiente.recusado('Jogador não está no ambiente.');
    }
    jogador.conectado = conectado;
    if (!conectado) jogador.pronto = false;
    return const ResultadoAmbiente.ok();
  }

  // --- Resultado, placar da noite e entre-jogos -------------------

  /// Fim da partida: acumula no placar da noite, credita moedas
  /// por colocação, tira o jogo da fila e volta ao ambiente
  /// (entre-jogos, com voto do próximo passo já aberto).
  ResultadoAmbiente registrarResultadoJogo(Map<String, int> pontos) {
    if (fase != FaseAmbiente.jogando || jogoAtualId == null) {
      return const ResultadoAmbiente.recusado(
        'Nenhum jogo em andamento para registrar.',
      );
    }
    final jogoId = jogoAtualId!;
    final pontosLimpos = {
      for (final e in pontos.entries)
        if (jogadorPorId(e.key) != null) e.key: e.value,
    };
    historico.add(
      ResultadoJogoNoite(
        jogoId: jogoId,
        pontosPorJogador: pontosLimpos,
        itensSelecionados: List.of(itensSelecionados),
      ),
    );
    // Moedas por colocação (empate divide a colocação melhor).
    final ordenados = [...pontosLimpos.entries]
      ..sort((a, b) => b.value.compareTo(a.value));
    var colocacao = 0;
    int? pontosAnteriores;
    for (var i = 0; i < ordenados.length; i++) {
      if (ordenados[i].value != pontosAnteriores) {
        colocacao = i + 1;
        pontosAnteriores = ordenados[i].value;
      }
      final jogador = jogadorPorId(ordenados[i].key);
      if (jogador != null) {
        jogador.moedasNoite += moedasPorColocacao(colocacao);
      }
    }
    fila.remove(jogoId);
    _abrirVotacaoProximo(jogoId);
    fase = FaseAmbiente.entreJogos;
    return const ResultadoAmbiente.ok();
  }

  void _abrirVotacaoProximo(String ultimoJogoId) {
    _rodadaVotacao++;
    final opcoes = <String>[
      if (fila.isNotEmpty) ProximoPassoAmbiente.proximoDaFila,
      ProximoPassoAmbiente.revanche,
      for (final jogo in catalogoAmbiente)
        if (jogo.id != ultimoJogoId && !fila.contains(jogo.id))
          ProximoPassoAmbiente.jogoEspecifico(jogo.id),
      ProximoPassoAmbiente.encerrar,
    ];
    urnaProximo = UrnaAmbiente(opcoes: opcoes, votosPorPessoa: 1);
  }

  /// Pontos acumulados na noite, por jogador (soma dos jogos).
  Map<String, int> get pontosNoite {
    final total = {for (final j in jogadores) j.id: 0};
    for (final resultado in historico) {
      for (final e in resultado.pontosPorJogador.entries) {
        total[e.key] = (total[e.key] ?? 0) + e.value;
      }
    }
    return total;
  }

  /// Vitórias na noite (1º lugar, empate conta para os empatados).
  Map<String, int> get vitoriasNoite {
    final total = {for (final j in jogadores) j.id: 0};
    for (final resultado in historico) {
      if (resultado.pontosPorJogador.isEmpty) continue;
      final maior = resultado.pontosPorJogador.values.reduce(math.max);
      for (final e in resultado.pontosPorJogador.entries) {
        if (e.value == maior) total[e.key] = (total[e.key] ?? 0) + 1;
      }
    }
    return total;
  }

  /// Placar da noite ordenado: pontos, depois vitórias, depois
  /// moedas, depois nome (estável em todos os aparelhos).
  List<JogadorAmbiente> get placarNoite {
    final pontos = pontosNoite;
    final vitorias = vitoriasNoite;
    final lista = [...jogadores];
    lista.sort((a, b) {
      final porPontos = (pontos[b.id] ?? 0).compareTo(pontos[a.id] ?? 0);
      if (porPontos != 0) return porPontos;
      final porVitorias = (vitorias[b.id] ?? 0).compareTo(vitorias[a.id] ?? 0);
      if (porVitorias != 0) return porVitorias;
      final porMoedas = b.moedasNoite.compareTo(a.moedasNoite);
      if (porMoedas != 0) return porMoedas;
      return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
    });
    return lista;
  }

  /// Último jogo jogado (para a revanche e o "acabou de jogar").
  String? get ultimoJogoId => historico.isEmpty ? null : historico.last.jogoId;

  ResultadoAmbiente votarProximo(String jogadorId, String passo) {
    if (fase != FaseAmbiente.entreJogos || urnaProximo == null) {
      return const ResultadoAmbiente.recusado(
        'A votação do próximo passo não está aberta.',
      );
    }
    if (jogadorPorId(jogadorId) == null) {
      return const ResultadoAmbiente.recusado('Jogador não está no ambiente.');
    }
    // Um voto só: tocar em outra opção troca o voto (antes de
    // confirmar), em vez de recusar por limite.
    final urna = urnaProximo!;
    if (!urna.confirmou(jogadorId) &&
        urna.votosDe(jogadorId).isNotEmpty &&
        !urna.votosDe(jogadorId).contains(passo)) {
      urna.definirVotos(jogadorId, const []);
    }
    return urna.alternar(jogadorId, passo);
  }

  ResultadoAmbiente confirmarVotoProximo(String jogadorId) {
    if (fase != FaseAmbiente.entreJogos || urnaProximo == null) {
      return const ResultadoAmbiente.recusado(
        'A votação do próximo passo não está aberta.',
      );
    }
    return urnaProximo!.confirmar(jogadorId);
  }

  bool get votacaoProximoCompleta =>
      urnaProximo?.todosConfirmaram(_idsVotantes) ?? false;

  /// Fecha o voto entre jogos e aplica o passo vencedor:
  /// próximo da fila / revanche (o último jogo volta para a frente
  /// da fila) / jogo específico (entra na frente) / encerrar.
  /// Devolve o passo vencedor em [passoVencedor] para a tela
  /// anunciar. Depois disso, o anfitrião chama
  /// [iniciarConfiguracao] (ou a noite já está no fim).
  String? passoVencedor;
  ResultadoAmbiente fecharVotacaoProximo(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Só o anfitrião fecha a votação.',
      );
    }
    if (fase != FaseAmbiente.entreJogos || urnaProximo == null) {
      return const ResultadoAmbiente.recusado(
        'A votação do próximo passo não está aberta.',
      );
    }
    if (urnaProximo!.confirmados.isEmpty) {
      return const ResultadoAmbiente.recusado(
        'Ninguém confirmou o voto ainda.',
      );
    }
    final vencedor = urnaProximo!
        .selecionadas(1, semente: semente, rodada: _rodadaVotacao)
        .first;
    passoVencedor = vencedor;
    final jogoEspecifico = ProximoPassoAmbiente.jogoDoPasso(vencedor);
    if (vencedor == ProximoPassoAmbiente.encerrar) {
      fase = FaseAmbiente.fim;
    } else if (vencedor == ProximoPassoAmbiente.revanche) {
      final ultimo = ultimoJogoId;
      if (ultimo != null) fila = [ultimo, ...fila];
      fase = FaseAmbiente.fila;
    } else if (jogoEspecifico != null) {
      fila = [jogoEspecifico, ...fila];
      fase = FaseAmbiente.fila;
    } else {
      // Próximo da fila (ou fila vazia: a noite se encerra).
      fase = fila.isEmpty ? FaseAmbiente.fim : FaseAmbiente.fila;
    }
    urnaProximo = null;
    return const ResultadoAmbiente.ok();
  }

  /// Anfitrião encerra a noite a qualquer momento (pódio da noite).
  ResultadoAmbiente encerrarNoite(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Só o anfitrião encerra a noite.',
      );
    }
    fase = FaseAmbiente.fim;
    return const ResultadoAmbiente.ok();
  }

  /// Volta ao lobby para outra noite com a mesma turma (placar e
  /// moedas zerados, personagens mantidos).
  ResultadoAmbiente novaNoite(String quemPede) {
    if (!ehAnfitriao(quemPede)) {
      return const ResultadoAmbiente.recusado(
        'Só o anfitrião começa outra noite.',
      );
    }
    historico.clear();
    fila = [];
    jogoAtualId = null;
    urnaJogos = null;
    urnaItens = null;
    urnaProximo = null;
    contagemJogos = {};
    contagemItens = {};
    itensSelecionados = [];
    etapaConfiguracao = 0;
    mostrarResultadoJogos = false;
    passoVencedor = null;
    for (final jogador in jogadores) {
      jogador.moedasNoite = 0;
      jogador.pronto = jogador.ehBot;
    }
    fase = FaseAmbiente.lobby;
    return const ResultadoAmbiente.ok();
  }

  // --- Bots do solo -------------------------------------------------

  /// Bots votam nos jogos conforme a personalidade (preferências
  /// em [perfisBotAmbiente]), com variação semeada: o mesmo bot
  /// tende aos favoritos, mas nem sempre vota igual.
  void botsVotamJogos(math.Random aleatorio) {
    final urna = urnaJogos;
    if (fase != FaseAmbiente.catalogo || urna == null) return;
    for (final bot in jogadores.where((j) => j.ehBot)) {
      if (urna.confirmou(bot.id)) continue;
      final perfil = perfilBotAmbiente(bot.id);
      final escolhas = _escolhasPonderadas(
        urna.opcoes,
        perfil?.preferenciaJogos ?? const {},
        urna.votosPorPessoa,
        aleatorio,
      );
      urna.definirVotos(bot.id, escolhas);
      urna.confirmar(bot.id);
    }
  }

  /// Bots votam nos itens: categorias/temas favoritos por
  /// personalidade, mesma lógica ponderada.
  void botsVotamItens(math.Random aleatorio) {
    final urna = urnaItens;
    if (fase != FaseAmbiente.configuracao || urna == null) return;
    for (final bot in jogadores.where((j) => j.ehBot)) {
      if (urna.confirmou(bot.id)) continue;
      final perfil = perfilBotAmbiente(bot.id);
      final escolhas = _escolhasPonderadas(
        urna.opcoes,
        perfil?.preferenciaItens ?? const {},
        urna.votosPorPessoa,
        aleatorio,
      );
      urna.definirVotos(bot.id, escolhas);
      urna.confirmar(bot.id);
    }
  }

  /// Bots votam no próximo passo: quem está perdendo pede revanche,
  /// quem está ganhando quer seguir a fila; ninguém vota encerrar
  /// com fila cheia (a noite solo não acaba sozinha).
  void botsVotamProximo(math.Random aleatorio) {
    final urna = urnaProximo;
    if (fase != FaseAmbiente.entreJogos || urna == null) return;
    final placar = placarNoite;
    final ultimoId = placar.isEmpty ? null : placar.last.id;
    for (final bot in jogadores.where((j) => j.ehBot)) {
      if (urna.confirmou(bot.id)) continue;
      final pesos = <String, double>{
        ProximoPassoAmbiente.proximoDaFila: 5,
        ProximoPassoAmbiente.revanche: bot.id == ultimoId ? 6 : 2,
        ProximoPassoAmbiente.encerrar: fila.isEmpty ? 3 : 0.2,
      };
      // Jogo específico favorito também entra na disputa.
      final perfil = perfilBotAmbiente(bot.id);
      if (perfil != null) {
        for (final opcao in urna.opcoes) {
          final jogoId = ProximoPassoAmbiente.jogoDoPasso(opcao);
          if (jogoId != null) {
            pesos[opcao] = (perfil.preferenciaJogos[jogoId] ?? 1) * 0.7;
          }
        }
      }
      final escolha = _escolhasPonderadas(urna.opcoes, pesos, 1, aleatorio);
      if (escolha.isNotEmpty) {
        urna.definirVotos(bot.id, escolha);
        urna.confirmar(bot.id);
      }
    }
  }

  /// Sorteio ponderado sem reposição: peso maior = mais chance de
  /// entrar nas escolhas, sem garantir (a turma de bots não vota
  /// em bloco idêntico toda noite).
  static List<String> _escolhasPonderadas(
    List<String> opcoes,
    Map<String, double> pesos,
    int quantidade,
    math.Random aleatorio,
  ) {
    final restantes = [...opcoes];
    final escolhas = <String>[];
    while (escolhas.length < quantidade && restantes.isNotEmpty) {
      var total = 0.0;
      for (final opcao in restantes) {
        total += (pesos[opcao] ?? 1).clamp(0.05, 100);
      }
      var sorteio = aleatorio.nextDouble() * total;
      var indice = restantes.length - 1;
      for (var i = 0; i < restantes.length; i++) {
        sorteio -= (pesos[restantes[i]] ?? 1).clamp(0.05, 100);
        if (sorteio <= 0) {
          indice = i;
          break;
        }
      }
      escolhas.add(restantes.removeAt(indice));
    }
    return escolhas;
  }

  // --- JSON (sincronização pela sala) -------------------------------

  static const int versaoJson = 1;

  Map<String, Object?> toJson() => {
    'versao': versaoJson,
    'semente': semente,
    'votosJogosPorPessoa': votosJogosPorPessoa,
    'jogosNaFila': jogosNaFila,
    'codigoSala': codigoSala,
    'fase': fase.name,
    'jogadores': [for (final j in jogadores) j.toJson()],
    'urnaJogos': urnaJogos?.toJson(),
    'fila': fila,
    'contagemJogos': contagemJogos,
    'mostrarResultadoJogos': mostrarResultadoJogos,
    'jogoAtualId': jogoAtualId,
    'configuracaoAtual': configuracaoAtual.toJson(),
    'itensConfig': [for (final i in itensConfig) i.toJson()],
    'quantidadeItens': quantidadeItens,
    'etapaConfiguracao': etapaConfiguracao,
    'urnaItens': urnaItens?.toJson(),
    'contagemItens': contagemItens,
    'itensSelecionados': itensSelecionados,
    'urnaProximo': urnaProximo?.toJson(),
    'historico': [for (final h in historico) h.toJson()],
    'rodadaVotacao': _rodadaVotacao,
    'passoVencedor': passoVencedor,
  };

  /// Leitura tolerante: campo lixo cai no padrão, jogador inválido
  /// é ignorado; sem nenhum jogador válido, devolve `null` (o
  /// convidado mantém o estado anterior).
  static AmbienteNoite? fromJson(Object? json) {
    if (json is! Map) return null;
    final jogadoresJson = json['jogadores'];
    if (jogadoresJson is! List) return null;
    final jogadores = <JogadorAmbiente>[];
    for (final j in jogadoresJson) {
      final jogador = JogadorAmbiente.fromJson(j);
      if (jogador != null) jogadores.add(jogador);
    }
    if (jogadores.isEmpty) return null;
    int inteiro(Object? v, int padrao) => v is num ? v.toInt() : padrao;
    List<String> textos(Object? v) => [
      if (v is List)
        for (final item in v)
          if (item is String && item.isNotEmpty) item,
    ];
    Map<String, int> contagem(Object? v) => {
      if (v is Map)
        for (final e in v.entries)
          if (e.key is String && e.value is num)
            e.key as String: (e.value as num).toInt(),
    };
    final codigo = json['codigoSala'];
    final ambiente = AmbienteNoite._(
      semente: inteiro(json['semente'], 0),
      votosJogosPorPessoa: inteiro(json['votosJogosPorPessoa'], 3).clamp(1, 12),
      jogosNaFila: inteiro(json['jogosNaFila'], 3).clamp(1, 12),
      codigoSala: codigo is String ? codigo : '',
      jogadores: jogadores,
    );
    final faseNome = json['fase'];
    ambiente.fase = FaseAmbiente.values.firstWhere(
      (f) => f.name == faseNome,
      orElse: () => FaseAmbiente.lobby,
    );
    ambiente.urnaJogos = UrnaAmbiente.fromJson(json['urnaJogos']);
    ambiente.fila = textos(json['fila']);
    ambiente.contagemJogos = contagem(json['contagemJogos']);
    ambiente.mostrarResultadoJogos = json['mostrarResultadoJogos'] == true;
    final jogoAtual = json['jogoAtualId'];
    ambiente.jogoAtualId = jogoAtual is String && jogoAtual.isNotEmpty
        ? jogoAtual
        : null;
    ambiente.configuracaoAtual = ConfiguracaoGeralAmbiente.fromJson(
      json['configuracaoAtual'],
    );
    final itensJson = json['itensConfig'];
    ambiente.itensConfig = [
      if (itensJson is List)
        for (final i in itensJson) ?ItemConfigAmbiente.fromJson(i),
    ];
    ambiente.quantidadeItens = inteiro(json['quantidadeItens'], 0);
    ambiente.etapaConfiguracao = inteiro(
      json['etapaConfiguracao'],
      0,
    ).clamp(0, 2);
    ambiente.urnaItens = UrnaAmbiente.fromJson(json['urnaItens']);
    ambiente.contagemItens = contagem(json['contagemItens']);
    ambiente.itensSelecionados = textos(json['itensSelecionados']);
    ambiente.urnaProximo = UrnaAmbiente.fromJson(json['urnaProximo']);
    final historicoJson = json['historico'];
    if (historicoJson is List) {
      for (final h in historicoJson) {
        final resultado = ResultadoJogoNoite.fromJson(h);
        if (resultado != null) ambiente.historico.add(resultado);
      }
    }
    ambiente._rodadaVotacao = inteiro(json['rodadaVotacao'], 0);
    final passo = json['passoVencedor'];
    ambiente.passoVencedor = passo is String ? passo : null;
    return ambiente;
  }
}

/// Personalidade de um bot do ambiente: nome/avatar/cor/estilo e as
/// preferências que fazem o voto dele ser coerente (o engraçado
/// puxa o REMATE, o competitivo o STOP...). Pesos relativos: 5 =
/// favorito, 1 = tanto faz, 0.3 = evita.
class PerfilBotAmbiente {
  const PerfilBotAmbiente({
    required this.id,
    required this.nome,
    required this.avatarId,
    required this.corId,
    required this.estilo,
    required this.personalidade,
    required this.preferenciaJogos,
    required this.preferenciaItens,
  });

  final String id;
  final String nome;
  final String avatarId;
  final String corId;
  final String estilo;
  final String personalidade;
  final Map<String, double> preferenciaJogos;
  final Map<String, double> preferenciaItens;

  JogadorAmbiente criarJogador() => JogadorAmbiente(
    id: id,
    nome: nome,
    avatarId: avatarId,
    corId: corId,
    estilo: estilo,
    ehBot: true,
    pronto: true,
  );
}

/// Bots da noite solo (marcados como bots em tudo). Avatares/cores/
/// estilos usam os ids reais do editor (`player_avatar.dart`), com
/// animação para o lobby vivo.
const List<PerfilBotAmbiente> perfisBotAmbiente = [
  PerfilBotAmbiente(
    id: 'bot-luna',
    nome: 'Luna',
    avatarId: 'coruja',
    corId: 'roxo',
    estilo: 'v2|ac=oculos|ex=feliz|po=reto|fu=estrelas|mo=circulo|an=piscar|pe=2|ca=castanho|ro=roxo',
    personalidade: 'engraçada',
    preferenciaJogos: {
      'ultima-palavra': 9,
      'mimica': 4,
      'desenho': 3,
      'stop': 1,
      'impostor': 2,
      'quem-sou-eu': 2,
      'devaneio': 5,
      'golpe': 3,
    },
    preferenciaItens: {
      'ceu': 5,
      'mar': 4,
      'comida': 5,
      'filme': 4,
      'personagem_famoso': 4,
      'Comida': 5,
      'Cotidiano': 4,
      'cenas': 4,
      'animais': 3,
    },
  ),
  PerfilBotAmbiente(
    id: 'bot-rafa',
    nome: 'Rafa',
    avatarId: 'robo',
    corId: 'azul',
    estilo: 'v2|ac=bone|ex=confiante|po=reto|fu=xadrez|mo=quadrado|an=aceno|pe=3|ca=preto|ro=azul',
    personalidade: 'competitivo',
    preferenciaJogos: {
      'stop': 6,
      'impostor': 4,
      'quem-sou-eu': 3,
      'ultima-palavra': 2,
      'desenho': 1,
      'mimica': 1,
      'devaneio': 2,
      'golpe': 5,
    },
    preferenciaItens: {
      'cidade': 5,
      'profissao': 4,
      'esporte': 5,
      'marca': 4,
      'lugares': 4,
      'objetos': 3,
      'Tecnologia': 4,
    },
  ),
  PerfilBotAmbiente(
    id: 'bot-bia',
    nome: 'Bia',
    avatarId: 'gato',
    corId: 'rosa',
    estilo: 'v2|ac=laco|ex=apaixonado|po=reto|fu=confete|mo=circulo|an=pulo|pe=1|ca=loiro|ro=rosa',
    personalidade: 'fofa',
    preferenciaJogos: {
      'desenho': 6,
      'quem-sou-eu': 4,
      'ultima-palavra': 3,
      'mimica': 3,
      'stop': 1,
      'impostor': 0.4,
      'devaneio': 6,
      'golpe': 2,
    },
    preferenciaItens: {
      'animal': 5,
      'fruta': 4,
      'cor': 4,
      'Família': 5,
      'animais': 5,
      'natureza': 4,
      'contos': 3,
    },
  ),
  PerfilBotAmbiente(
    id: 'bot-tomas',
    nome: 'Tomás',
    avatarId: 'mago',
    corId: 'verde',
    estilo: 'v2|ac=chapeu|ex=surpreso|po=reto|fu=estrelas|mo=escudo|an=giro|pe=4|ca=preto|ro=verde',
    personalidade: 'dramático',
    preferenciaJogos: {
      'impostor': 6,
      'quem-sou-eu': 5,
      'mimica': 3,
      'ultima-palavra': 3,
      'desenho': 2,
      'stop': 0.5,
      'devaneio': 5,
      'golpe': 8,
    },
    preferenciaItens: {
      'personagem_famoso': 5,
      'filme': 5,
      'historicas': 4,
      'Polêmicas leves': 4,
      'lugares': 3,
      'profissoes': 3,
    },
  ),
  PerfilBotAmbiente(
    id: 'bot-pedro',
    nome: 'Pedro',
    avatarId: 'pirata',
    corId: 'laranja',
    estilo: 'v2|ac=oculos-sol|ex=feliz|po=reto|fu=listras|mo=circulo|an=comemoracao|pe=5|ca=castanho|ro=laranja',
    personalidade: 'absurdo',
    preferenciaJogos: {
      'mimica': 6,
      'desenho': 4,
      'ultima-palavra': 4,
      'impostor': 2,
      'quem-sou-eu': 2,
      'stop': 1,
      'devaneio': 4,
      'golpe': 5,
    },
    preferenciaItens: {
      'floresta': 4,
      'objeto_da_casa': 5,
      'comida': 4,
      'cenas': 6,
      'acoes': 4,
      'animais': 4,
      'Romance': 3,
    },
  ),
];

PerfilBotAmbiente? perfilBotAmbiente(String id) {
  for (final perfil in perfisBotAmbiente) {
    if (perfil.id == id) return perfil;
  }
  return null;
}

/// Ambiente solo pronto para testar sozinho: você de anfitrião +
/// [quantidadeBots] bots marcados, já prontos no lobby.
AmbienteNoite ambienteSolo({
  required JogadorAmbiente jogadorLocal,
  int quantidadeBots = 5,
  int? semente,
  String codigoSala = 'SOLO',
}) {
  final ambiente = AmbienteNoite(
    anfitriao: jogadorLocal,
    semente: semente ?? math.Random().nextInt(1 << 30),
    codigoSala: codigoSala,
  );
  jogadorLocal.pronto = true;
  for (final perfil in perfisBotAmbiente.take(
    quantidadeBots.clamp(0, perfisBotAmbiente.length),
  )) {
    ambiente.adicionarJogador(perfil.criarJogador());
  }
  return ambiente;
}
