/// Conteúdo do **DEVANEIO** (dica, carta e sonho): o baralho tem
/// 192 cartas ilustradas **geradas por IA a pedido do Cainã**, uma
/// cena concreta, surrealista e sem sentido para cada combinação
/// de céu, astro, paisagem, estrutura, criatura e objeto —
/// elemento principal grande, ação absurda e estilo próprio
/// por carta, a pedido do Cainã em 2026-12-22. Nenhuma arte de terceiros entra;
/// as tabelas abaixo continuam sendo a descrição semântica de cada
/// imagem, para os bots lerem dicas e escolherem cartas coerentes.
///
/// Cada carta carrega **etiquetas** (o mundo, os elementos e um
/// clima: solidão, viagem, segredo…). São elas que os bots do solo
/// usam para dar dica, escolher carta que combina e votar — e que
/// o banco de dicas transforma em frases para o narrador robô.
library;

/// Um mundo do baralho (item votável na configuração/noite).
class DevaneioMundo {
  const DevaneioMundo(this.id, this.nome, this.detalhe);
  final String id;
  final String nome;
  final String detalhe;
}

const List<DevaneioMundo> devaneioMundos = [
  DevaneioMundo('ceu', 'Céu e nuvens', 'ilhas flutuantes e vento'),
  DevaneioMundo('mar', 'Mar profundo', 'ondas, faróis e baleias'),
  DevaneioMundo('floresta', 'Floresta viva', 'árvores que guardam segredo'),
  DevaneioMundo('deserto', 'Deserto dourado', 'dunas, sol e miragem'),
  DevaneioMundo('cidade', 'Cidade sonhada', 'telhados, relógios e portas'),
  DevaneioMundo('gelo', 'Reino de gelo', 'aurora, neve e silêncio'),
];

bool devaneioMundoValido(String id) =>
    devaneioMundos.any((mundo) => mundo.id == id);

String devaneioNomeMundo(String id) {
  for (final mundo in devaneioMundos) {
    if (mundo.id == id) return mundo.nome;
  }
  return id;
}

/// Elementos que compõem uma carta. Os índices viajam na visão da
/// sala (JSON pequeno); o [DevaneioCarta.id] escolhe a imagem
/// gerada correspondente, igual em todos os celulares.
const List<String> devaneioAstros = [
  'lua',
  'sol',
  'estrela',
  'cometa',
  'eclipse',
  'aurora',
];
const List<String> devaneioPaisagens = [
  'ilha',
  'montanha',
  'rio',
  'duna',
  'nuvem',
  'cachoeira',
];
const List<String> devaneioEstruturas = [
  'farol',
  'escada',
  'porta',
  'castelo',
  'ponte',
  'casa-arvore',
  'relogio',
  'barco',
];
const List<String> devaneioCriaturas = [
  'baleia',
  'raposa',
  'passaro',
  'tartaruga',
  'gato',
  'cervo',
  'peixe',
  'borboleta',
];
const List<String> devaneioObjetos = [
  'chave',
  'guarda-chuva',
  'balao',
  'livro',
  'espelho',
  'sino',
  'vela',
  'coroa',
];

/// Climas que uma carta pode sugerir (a etiqueta “poética”).
const List<String> devaneioClimas = [
  'solidao',
  'viagem',
  'segredo',
  'festa',
  'calma',
  'perigo',
  'infancia',
  'tempo',
  'saudade',
  'liberdade',
];

/// Uma carta do baralho do DEVANEIO.
class DevaneioCarta {
  const DevaneioCarta({
    required this.id,
    required this.mundo,
    required this.ceu,
    required this.astro,
    required this.paisagem,
    required this.estrutura,
    required this.criatura,
    required this.objeto,
    required this.clima,
    required this.semente,
  });

  final int id;
  final String mundo;

  /// Índice da paleta de céu (0..5) que a tela usa no gradiente.
  final int ceu;
  final String astro;
  final String paisagem;
  final String estrutura;
  final String criatura;
  final String objeto;
  final String clima;

  /// Semente histórica da combinação; mantida no protocolo da sala
  /// para compatibilidade, embora a arte venha do asset por [id].
  final int semente;

  /// Imagem gerada desta carta, embutida no app.
  String get imagem =>
      'assets/images/devaneio/cartas/carta-${id.toString().padLeft(2, '0')}.webp';

  /// Etiquetas para bots/dicas: mundo, elementos e clima.
  Set<String> get etiquetas => {
    mundo,
    astro,
    paisagem,
    estrutura,
    criatura,
    objeto,
    clima,
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'mundo': mundo,
    'ceu': ceu,
    'astro': astro,
    'paisagem': paisagem,
    'estrutura': estrutura,
    'criatura': criatura,
    'objeto': objeto,
    'clima': clima,
    'semente': semente,
  };

  static DevaneioCarta? fromJson(Object? json) {
    if (json is! Map) return null;
    String texto(String chave) =>
        json[chave] is String ? json[chave] as String : '';
    int numero(String chave) =>
        json[chave] is num ? (json[chave] as num).round() : 0;
    final carta = DevaneioCarta(
      id: numero('id'),
      mundo: texto('mundo'),
      ceu: numero('ceu'),
      astro: texto('astro'),
      paisagem: texto('paisagem'),
      estrutura: texto('estrutura'),
      criatura: texto('criatura'),
      objeto: texto('objeto'),
      clima: texto('clima'),
      semente: numero('semente'),
    );
    return carta.mundo.isEmpty ? null : carta;
  }
}

/// O baralho completo: 192 cartas combinatórias (32 por mundo),
/// geradas deterministicamente em duas levas — cada mundo mistura
/// os elementos em ritmos diferentes para nenhuma carta ser “a
/// mesma com outra cor”. Sem repetição de combinação.
final List<DevaneioCarta> devaneioBaralho = _gerarBaralho();

List<DevaneioCarta> _gerarBaralho() {
  final cartas = <DevaneioCarta>[];
  var id = 0;
  // Duas levas de 96 (ids 0–95 e 96–191): a segunda desloca os
  // ritmos para nenhuma combinação se repetir entre as levas.
  for (var leva = 0; leva < 2; leva++) {
    for (var m = 0; m < devaneioMundos.length; m++) {
      for (var i = 0; i < 16; i++) {
        cartas.add(
          DevaneioCarta(
            id: id++,
            mundo: devaneioMundos[m].id,
            ceu: (m + i + leva * 3) % 6,
            astro:
                devaneioAstros[(i + leva * 3 + m * 2) % devaneioAstros.length],
            paisagem: devaneioPaisagens[
                (i * 2 + leva * 3 + m) % devaneioPaisagens.length],
            estrutura: devaneioEstruturas[
                (i * 3 + leva * 4 + m * 5) % devaneioEstruturas.length],
            criatura: devaneioCriaturas[
                (i * 5 + leva * 2 + m * 3) % devaneioCriaturas.length],
            objeto:
                devaneioObjetos[(i * 7 + leva * 5 + m) % devaneioObjetos.length],
            clima: devaneioClimas[
                (i * 3 + leva * 5 + m * 7) % devaneioClimas.length],
            semente: 1000 + id * 137,
          ),
        );
      }
    }
  }
  return cartas;
}

/// Carta pelo id; `null` se não existir.
DevaneioCarta? devaneioCartaPorId(int id) {
  if (id < 0 || id >= devaneioBaralho.length) return null;
  return devaneioBaralho[id];
}

/// Palavras que apontam para cada etiqueta — é assim que um bot
/// “lê” a dica escrita por uma pessoa (e como ele escolhe a carta
/// que combina). Chaves sem acento, comparadas já normalizadas.
const Map<String, List<String>> devaneioPalavrasEtiqueta = {
  'ceu': ['ceu', 'nuvem', 'vento', 'voar', 'alto', 'flutua', 'asa'],
  'mar': ['mar', 'onda', 'agua', 'praia', 'mergulho', 'profundo', 'sal'],
  'floresta': ['floresta', 'arvore', 'mata', 'verde', 'folha', 'bosque'],
  'deserto': ['deserto', 'areia', 'duna', 'seco', 'miragem', 'calor'],
  'cidade': ['cidade', 'rua', 'telhado', 'janela', 'bairro', 'predio'],
  'gelo': ['gelo', 'neve', 'frio', 'inverno', 'branco', 'congelado'],
  'lua': ['lua', 'noite', 'luar', 'madrugada'],
  'sol': ['sol', 'manha', 'dia', 'amanhecer', 'brilho'],
  'estrela': ['estrela', 'brilha', 'desejo', 'ponto de luz'],
  'cometa': ['cometa', 'risco', 'passando', 'rapido no ceu'],
  'eclipse': ['eclipse', 'sombra', 'escureceu', 'apagou'],
  'aurora': ['aurora', 'cores no ceu', 'faixa de cor'],
  'ilha': ['ilha', 'sozinha no alto', 'pedaco de terra'],
  'montanha': ['montanha', 'pico', 'subida', 'topo'],
  'rio': ['rio', 'correnteza', 'margem'],
  'duna': ['duna', 'curva de areia'],
  'nuvem': ['nuvem', 'algodao', 'fofo'],
  'cachoeira': ['cachoeira', 'queda', 'despenca'],
  'farol': ['farol', 'guia', 'luz que avisa'],
  'escada': ['escada', 'degrau', 'subindo'],
  'porta': ['porta', 'entrada', 'atravessar', 'outro lado'],
  'castelo': ['castelo', 'torre', 'reino'],
  'ponte': ['ponte', 'atravessa', 'liga'],
  'casa-arvore': ['casa na arvore', 'cabana', 'esconderijo'],
  'relogio': ['relogio', 'hora', 'ponteiro', 'atrasado'],
  'barco': ['barco', 'vela no mar', 'navegando', 'porto'],
  'baleia': ['baleia', 'gigante do mar', 'canto fundo'],
  'raposa': ['raposa', 'esperta', 'laranja'],
  'passaro': ['passaro', 'voando', 'bico', 'pena'],
  'tartaruga': ['tartaruga', 'devagar', 'casco'],
  'gato': ['gato', 'ronrono', 'bigode'],
  'cervo': ['cervo', 'chifre', 'galhada'],
  'peixe': ['peixe', 'nadando', 'escama'],
  'borboleta': ['borboleta', 'voo leve', 'metamorfose'],
  'chave': ['chave', 'abre', 'tranca', 'fechadura'],
  'guarda-chuva': ['guarda-chuva', 'chuva', 'abrigo'],
  'balao': ['balao', 'subindo devagar', 'festa no ar'],
  'livro': ['livro', 'historia', 'pagina', 'ler'],
  'espelho': ['espelho', 'reflexo', 'me vi'],
  'sino': ['sino', 'badalo', 'tocou'],
  'vela': ['vela', 'chama', 'acendeu', 'cera'],
  'coroa': ['coroa', 'rei', 'rainha', 'trono'],
  'solidao': ['sozinho', 'solidao', 'ninguem', 'vazio', 'quieto demais'],
  'viagem': ['viagem', 'partida', 'estrada', 'longe', 'ir embora'],
  'segredo': ['segredo', 'escondido', 'ninguem sabe', 'guardado'],
  'festa': ['festa', 'celebracao', 'alegria', 'danca'],
  'calma': ['calma', 'paz', 'respira', 'descanso', 'sereno'],
  'perigo': ['perigo', 'medo', 'cuidado', 'ameaca', 'tensao'],
  'infancia': ['infancia', 'crianca', 'brincadeira', 'quintal'],
  'tempo': ['tempo', 'passando', 'ontem', 'amanha', 'espera'],
  'saudade': ['saudade', 'lembranca', 'falta', 'antigamente'],
  'liberdade': ['liberdade', 'livre', 'solta', 'sem dono', 'horizonte'],
};

/// Dicas prontas do narrador robô, por etiqueta. Frases curtas e
/// poéticas — nem óbvias demais (todo mundo acerta e o narrador
/// não pontua), nem impossíveis.
const Map<String, List<String>> devaneioDicasEtiqueta = {
  'ceu': ['Onde o vento mora', 'Quase dá para tocar', 'O chão ficou para trás'],
  'mar': [
    'O fundo também sonha',
    'Sal na memória',
    'Quem mergulha, volta diferente',
  ],
  'floresta': [
    'A mata guarda o que ouviu',
    'Verde por todos os lados',
    'Folha que vira caminho',
  ],
  'deserto': [
    'A sede inventa imagens',
    'Areia até onde a vista cansa',
    'Calor de meio-dia',
  ],
  'cidade': [
    'Telhados que se conhecem',
    'A rua dormindo acordada',
    'Janelas acesas',
  ],
  'gelo': ['O silêncio tem cor', 'Frio que abraça', 'Branco sem fim'],
  'lua': ['A noite emprestou a luz', 'Madrugada acesa', 'Quem vigia o sono'],
  'sol': ['A manhã chegou primeiro', 'Brilho que acorda', 'Dia de começar'],
  'estrela': ['Um desejo pendurado', 'Ponto de luz teimoso', 'Brilha de longe'],
  'cometa': ['Passou riscando', 'Visita rápida', 'O céu piscou'],
  'eclipse': [
    'A sombra engoliu o dia',
    'Escureceu de repente',
    'Um anel no escuro',
  ],
  'aurora': ['O céu pintou faixas', 'Cores dançando no alto', 'Cortina de luz'],
  'ilha': [
    'Um pedaço de terra sozinho',
    'Longe de tudo, no alto',
    'Terra que flutua',
  ],
  'montanha': ['O topo chama', 'Subida sem pressa', 'Pico de pedra e nuvem'],
  'rio': ['A água sabe o caminho', 'Correnteza mansa', 'Margem que acompanha'],
  'duna': ['Curva desenhada pelo vento', 'Areia em onda', 'Montanha macia'],
  'nuvem': ['Algodão do céu', 'Fofo por fora', 'Chão de vapor'],
  'cachoeira': ['A água despenca cantando', 'Queda sem medo', 'Rio que voa'],
  'farol': [
    'Luz que avisa de longe',
    'Guia de quem volta',
    'Olho aceso na costa',
  ],
  'escada': [
    'Degrau depois de degrau',
    'Subindo para onde?',
    'A subida é a história',
  ],
  'porta': ['O outro lado espera', 'Entrar muda tudo', 'Fechada, mas chamando'],
  'castelo': [
    'Torre de conto antigo',
    'Reino em miniatura',
    'Pedra e bandeira',
  ],
  'ponte': [
    'Liga o que estava longe',
    'Atravessar é decidir',
    'Arco sobre o vazio',
  ],
  'casa-arvore': [
    'Esconderijo com vista',
    'Casa que a árvore abraça',
    'Quintal no alto',
  ],
  'relogio': [
    'A hora não espera',
    'Ponteiros teimosos',
    'Atrasado para o sonho',
  ],
  'barco': [
    'Partida com vela cheia',
    'Porto ficou pequeno',
    'Navegar é preciso',
  ],
  'baleia': [
    'Gigante que canta fundo',
    'O mar tem dono manso',
    'Canto que atravessa a água',
  ],
  'raposa': [
    'Esperta e silenciosa',
    'Laranja no meio do verde',
    'Quem observa antes',
  ],
  'passaro': ['Asa aberta, rumo certo', 'Pena ao vento', 'O céu é caminho'],
  'tartaruga': ['Devagar também chega', 'Casa nas costas', 'Pressa nenhuma'],
  'gato': [
    'Ronrono de madrugada',
    'Bigode que fareja segredo',
    'Dono do telhado',
  ],
  'cervo': ['Galhada como galhos', 'Majestade da mata', 'Olhar que não foge'],
  'peixe': ['Nadando contra a corrente', 'Escama que brilha', 'Rio por dentro'],
  'borboleta': [
    'Voo que muda de forma',
    'Leveza com cor',
    'Antes era outra coisa',
  ],
  'chave': [
    'Abre o que estava guardado',
    'Tranca e promessa',
    'Pequena, mas decide',
  ],
  'guarda-chuva': [
    'Abrigo portátil',
    'Chuva lá fora, calma aqui',
    'Teto de pano',
  ],
  'balao': ['Subindo sem pressa', 'Festa que voa', 'Ar quente, coração leve'],
  'livro': [
    'Página que vira mundo',
    'História esperando leitor',
    'Ler é viajar parado',
  ],
  'espelho': ['Me vi do outro lado', 'Reflexo que responde', 'Quem é esse aí?'],
  'sino': [
    'Badalo que acorda a vila',
    'Som que chama',
    'Tocou, todo mundo olhou',
  ],
  'vela': [
    'Chama pequena, coragem grande',
    'Luz que treme',
    'Acendeu no escuro',
  ],
  'coroa': [
    'Peso de quem manda',
    'Trono vazio esperando',
    'Realeza de brincadeira',
  ],
  'solidao': ['Ninguém por perto', 'O vazio faz eco', 'Só eu e o horizonte'],
  'viagem': ['A partida já começou', 'Longe de casa', 'Estrada que chama'],
  'segredo': [
    'Ninguém sabe, só eu',
    'Guardado a sete chaves',
    'Escondido de propósito',
  ],
  'festa': ['Hoje é dia de celebrar', 'Alegria espalhada', 'Música no ar'],
  'calma': [
    'Respira, está tudo bem',
    'Paz de fim de tarde',
    'Descanso merecido',
  ],
  'perigo': ['Cuidado onde pisa', 'O medo fareja', 'Tensão no ar'],
  'infancia': ['Quintal da memória', 'Brincadeira antiga', 'Tempo de criança'],
  'tempo': [
    'Ontem ainda mora aqui',
    'A espera também conta',
    'O relógio da vida',
  ],
  'saudade': [
    'Falta que aperta',
    'Lembrança boa que dói',
    'Antigamente era assim',
  ],
  'liberdade': ['Sem dono, sem cerca', 'Horizonte aberto', 'Solta no vento'],
};

/// Etiquetas que uma dica escrita sugere (para os bots lerem a
/// dica de uma pessoa). [dicaNormalizada] já vem sem acento e em
/// minúsculas (ver `partyNormalizar`).
Set<String> devaneioEtiquetasDaDica(String dicaNormalizada) {
  final achadas = <String>{};
  if (dicaNormalizada.trim().isEmpty) return achadas;
  for (final entrada in devaneioPalavrasEtiqueta.entries) {
    for (final palavra in entrada.value) {
      if (dicaNormalizada.contains(palavra)) {
        achadas.add(entrada.key);
        break;
      }
    }
  }
  return achadas;
}

/// Quantas etiquetas [carta] compartilha com [etiquetas] — a
/// “semelhança” que os bots usam para escolher e votar.
int devaneioSemelhanca(DevaneioCarta carta, Set<String> etiquetas) =>
    carta.etiquetas.intersection(etiquetas).length;
