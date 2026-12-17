/// Banco compartilhado de perguntas dos quizzes da Turmora.
///
/// Usado pelo Quiz Clássico, pelo Quiz em Equipe e pelo modo solo, para as
/// três frentes disputarem o mesmo acervo conferido. Cada pergunta tem
/// dificuldade de 1 (aquecimento) a 3 (pergunta de final de programa) e as
/// alternativas são embaralhadas a cada partida: no banco a resposta certa
/// aparece quase sempre nas letras B/C, e sem embaralhar o grupo aprende o
/// padrão em vez de responder à pergunta.
library;

import 'dart:math';

class QuizQuestion {
  const QuizQuestion(
    this.prompt,
    this.options,
    this.answer,
    this.fact, {
    this.difficulty = 2,
  });

  final String prompt;
  final List<String> options;

  /// Índice da alternativa correta em [options].
  final int answer;

  /// Curiosidade exibida na revelação da resposta.
  final String fact;

  /// 1 = fácil, 2 = média, 3 = difícil.
  final int difficulty;

  /// Pontos-base da pergunta: as de final de programa valem mais, para a
  /// virada continuar possível até a última rodada.
  int get basePoints => 100 + (difficulty - 1) * 25;

  String get correctOption => options[answer];

  /// Cópia com as alternativas em outra ordem (resposta remapeada).
  QuizQuestion shuffled(Random random) {
    final order = List<int>.generate(options.length, (i) => i)..shuffle(random);
    return QuizQuestion(
      prompt,
      [for (final index in order) options[index]],
      order.indexOf(answer),
      fact,
      difficulty: difficulty,
    );
  }
}

/// Uma pergunta sorteada para uma partida, com a categoria de origem.
class QuizDeckEntry {
  const QuizDeckEntry(this.category, this.question);

  final String category;
  final QuizQuestion question;
}

/// Monta o baralho de uma partida: sem repetir pergunta, espalhando as
/// categorias e subindo a dificuldade rodada a rodada (aquecimento no
/// começo, pergunta valendo mais no fim), como num programa de auditório.
List<QuizDeckEntry> buildQuizDeck({
  required int count,
  required Random random,
  String? category,
}) {
  final pool = <QuizDeckEntry>[
    for (final entry in quizBank.entries)
      if (category == null || entry.key == category)
        for (final question in entry.value) QuizDeckEntry(entry.key, question),
  ]..shuffle(random);
  if (pool.length <= count) {
    return _progressive(pool, random);
  }
  // Cotas por dificuldade: cerca de um terço de aquecimento, um terço de
  // perguntas médias e o restante de difíceis, quando o banco permite.
  final quotas = <int, int>{1: (count / 3).ceil(), 3: count ~/ 3};
  quotas[2] = count - quotas[1]! - quotas[3]!;
  final picked = <QuizDeckEntry>[];
  final usedCategories = <String, int>{};
  bool tryPick(QuizDeckEntry entry, int categoryCap) {
    if (picked.contains(entry)) return false;
    if ((usedCategories[entry.category] ?? 0) >= categoryCap) return false;
    picked.add(entry);
    usedCategories[entry.category] = (usedCategories[entry.category] ?? 0) + 1;
    return true;
  }

  for (final difficulty in [1, 2, 3]) {
    var remaining = quotas[difficulty]!;
    // Primeiro tenta não repetir categoria; depois relaxa o teto.
    for (final cap in [1, 2, 99]) {
      for (final entry in pool) {
        if (remaining <= 0) break;
        if (entry.question.difficulty != difficulty) continue;
        if (tryPick(entry, cap)) remaining--;
      }
    }
  }
  for (final entry in pool) {
    if (picked.length >= count) break;
    tryPick(entry, 99);
  }
  return _progressive(picked.take(count).toList(), random);
}

List<QuizDeckEntry> _progressive(List<QuizDeckEntry> entries, Random random) {
  final shuffled = List<QuizDeckEntry>.from(entries)..shuffle(random);
  // Ordenação estável por dificuldade: dentro do mesmo nível a ordem é a
  // do embaralhamento acima.
  final indexed = shuffled.asMap().entries.toList()
    ..sort((a, b) {
      final byDifficulty = a.value.question.difficulty.compareTo(
        b.value.question.difficulty,
      );
      return byDifficulty != 0 ? byDifficulty : a.key.compareTo(b.key);
    });
  return [
    for (final entry in indexed)
      QuizDeckEntry(
        entry.value.category,
        entry.value.question.shuffled(random),
      ),
  ];
}

const quizBank = <String, List<QuizQuestion>>{
  'Conhecimentos gerais': [
    QuizQuestion(
      'Qual é o maior oceano da Terra?',
      ['Atlântico', 'Índico', 'Pacífico', 'Ártico'],
      2,
      'O Pacífico cobre a maior área entre os oceanos.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quantos lados tem um dodecágono?',
      ['10', '11', '12', '14'],
      2,
      'Dodecágono é um polígono de doze lados.',
    ),
    QuizQuestion(
      'Qual é a moeda oficial do Japão?',
      ['Won', 'Iene', 'Yuan', 'Ringgit'],
      1,
      'A moeda japonesa é o iene.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual destes animais é um marsupial?',
      ['Lêmure', 'Coala', 'Lontra', 'Panda'],
      1,
      'O coala é um marsupial australiano.',
    ),
    QuizQuestion(
      'Qual é a capital da Austrália?',
      ['Sydney', 'Melbourne', 'Camberra', 'Perth'],
      2,
      'Camberra é a capital; Sydney é a cidade mais populosa.',
    ),
    QuizQuestion(
      'Qual é o símbolo químico do ouro?',
      ['Ag', 'Au', 'Fe', 'Pb'],
      1,
      'Au vem do latim aurum.',
    ),
    QuizQuestion(
      'Quantos minutos há em duas horas e meia?',
      ['120', '135', '150', '180'],
      2,
      'Duas horas são 120 minutos; mais meia hora soma 30.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual instrumento mede a pressão atmosférica?',
      ['Higrômetro', 'Barômetro', 'Anemômetro', 'Sismógrafo'],
      1,
      'O barômetro mede a pressão atmosférica.',
    ),
    QuizQuestion(
      'Qual é o maior planeta do Sistema Solar?',
      ['Terra', 'Saturno', 'Júpiter', 'Netuno'],
      2,
      'Júpiter é tão grande que caberiam mais de mil Terras dentro dele.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual destes metais é líquido à temperatura ambiente?',
      ['Alumínio', 'Mercúrio', 'Cobre', 'Zinco'],
      1,
      'O mercúrio funde a cerca de 39 graus abaixo de zero.',
      difficulty: 2,
    ),
  ],
  'História': [
    QuizQuestion(
      'Qual cidade foi a capital do Império Bizantino?',
      ['Atenas', 'Roma', 'Constantinopla', 'Alexandria'],
      2,
      'Constantinopla foi o centro político bizantino.',
    ),
    QuizQuestion(
      'Em que século começou a Revolução Francesa?',
      ['XVII', 'XVIII', 'XIX', 'XX'],
      1,
      'A Revolução Francesa começou em 1789.',
    ),
    QuizQuestion(
      'Qual civilização construiu Machu Picchu?',
      ['Maia', 'Asteca', 'Inca', 'Olmeca'],
      2,
      'A cidade foi construída pelos incas.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual documento inglês limitou o poder do rei em 1215?',
      [
        'Bill of Rights',
        'Magna Carta',
        'Petição de Direito',
        'Édito de Nantes',
      ],
      1,
      'A Magna Carta foi selada em 1215.',
    ),
    QuizQuestion(
      'Qual faraó teve seu túmulo encontrado quase intacto em 1922?',
      ['Ramsés II', 'Tutancâmon', 'Quéops', 'Akhenaton'],
      1,
      'O túmulo de Tutancâmon foi descoberto por Howard Carter.',
    ),
    QuizQuestion(
      'Qual cidade foi destruída pela erupção do Vesúvio em 79 d.C.?',
      ['Atenas', 'Pompeia', 'Cartago', 'Esparta'],
      1,
      'Pompeia ficou soterrada pelas cinzas e materiais vulcânicos.',
    ),
    QuizQuestion(
      'Quem foi o primeiro imperador romano?',
      ['Júlio César', 'Augusto', 'Nero', 'Constantino'],
      1,
      'Otávio Augusto tornou-se o primeiro imperador romano.',
    ),
    QuizQuestion(
      'Em qual país começou a Revolução Industrial?',
      ['França', 'Alemanha', 'Inglaterra', 'Itália'],
      2,
      'A Revolução Industrial começou na Inglaterra no século XVIII.',
    ),
    QuizQuestion(
      'Qual império construiu o Coliseu, em Roma?',
      ['Império Grego', 'Império Romano', 'Império Persa', 'Império Otomano'],
      1,
      'O Coliseu foi inaugurado no ano 80 d.C., durante o Império Romano.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Em que ano caiu o Muro de Berlim?',
      ['1979', '1989', '1991', '2001'],
      1,
      'O muro caiu em 9 de novembro de 1989, abrindo caminho para a reunificação alemã.',
      difficulty: 2,
    ),
  ],
  'Ciência': [
    QuizQuestion(
      'Qual planeta gira mais lentamente em torno do próprio eixo?',
      ['Marte', 'Vênus', 'Júpiter', 'Mercúrio'],
      1,
      'Vênus leva cerca de 243 dias terrestres para completar uma rotação.',
    ),
    QuizQuestion(
      'Qual organela produz a maior parte do ATP celular?',
      ['Ribossomo', 'Lisossomo', 'Mitocôndria', 'Núcleo'],
      2,
      'A mitocôndria participa da respiração celular.',
    ),
    QuizQuestion(
      'Qual é a velocidade aproximada da luz no vácuo?',
      ['30 mil km/s', '150 mil km/s', '300 mil km/s', '1 milhão km/s'],
      2,
      'A luz percorre cerca de 300 mil quilômetros por segundo.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual partícula tem carga elétrica negativa?',
      ['Próton', 'Nêutron', 'Elétron', 'Fóton'],
      2,
      'O elétron possui carga negativa.',
    ),
    QuizQuestion(
      'Como se chama a passagem do sólido diretamente ao gasoso?',
      ['Fusão', 'Sublimação', 'Condensação', 'Solidificação'],
      1,
      'Sublimação é a passagem direta para o estado gasoso.',
    ),
    QuizQuestion(
      'Qual é o gás mais abundante na atmosfera terrestre?',
      ['Oxigênio', 'Nitrogênio', 'Dióxido de carbono', 'Hidrogênio'],
      1,
      'O nitrogênio representa aproximadamente 78% da atmosfera.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é a unidade de medida da corrente elétrica?',
      ['Volt', 'Watt', 'Ampère', 'Ohm'],
      2,
      'A corrente elétrica é medida em ampères.',
    ),
    QuizQuestion(
      'Como se chama o centro de um átomo?',
      ['Íon', 'Núcleo', 'Molécula', 'Elétron'],
      1,
      'O núcleo concentra prótons e nêutrons.',
    ),
    QuizQuestion(
      'Qual é a fórmula química da água?',
      ['CO₂', 'H₂O', 'O₂', 'NaCl'],
      1,
      'Cada molécula de água tem dois átomos de hidrogênio e um de oxigênio.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quantos ossos tem, aproximadamente, o esqueleto de um adulto?',
      ['186', '206', '226', '256'],
      1,
      'Um adulto tem em geral 206 ossos; bebês nascem com mais, que se fundem ao longo do crescimento.',
      difficulty: 2,
    ),
  ],
  'Geografia': [
    QuizQuestion(
      'Qual é o país com maior extensão territorial?',
      ['Canadá', 'China', 'Rússia', 'Estados Unidos'],
      2,
      'A Rússia é o maior país em área territorial.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é a capital da Nova Zelândia?',
      ['Auckland', 'Wellington', 'Christchurch', 'Hamilton'],
      1,
      'Wellington é a capital neozelandesa.',
    ),
    QuizQuestion(
      'Em qual continente está o deserto do Atacama?',
      ['África', 'Ásia', 'América do Sul', 'Oceania'],
      2,
      'O Atacama fica no norte do Chile.',
    ),
    QuizQuestion(
      'Qual rio atravessa a cidade de Paris?',
      ['Reno', 'Sena', 'Tâmisa', 'Danúbio'],
      1,
      'O rio Sena atravessa Paris.',
    ),
    QuizQuestion(
      'Qual cordilheira separa, em grande parte, a Europa da Ásia?',
      ['Alpes', 'Andes', 'Urais', 'Himalaia'],
      2,
      'Os montes Urais são uma referência tradicional dessa divisão.',
      difficulty: 3,
    ),
    QuizQuestion(
      'Qual é a capital do Canadá?',
      ['Toronto', 'Vancouver', 'Ottawa', 'Montreal'],
      2,
      'Ottawa é a capital federal do Canadá.',
    ),
    QuizQuestion(
      'Qual linha imaginária divide a Terra em hemisférios Norte e Sul?',
      [
        'Trópico de Câncer',
        'Meridiano de Greenwich',
        'Linha do Equador',
        'Círculo Polar Ártico',
      ],
      2,
      'A Linha do Equador está à mesma distância dos polos.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Em qual oceano ficam as ilhas Maldivas?',
      ['Atlântico', 'Índico', 'Pacífico', 'Ártico'],
      1,
      'As Maldivas ficam no oceano Índico.',
    ),
    QuizQuestion(
      'Qual é a montanha mais alta da Terra acima do nível do mar?',
      ['K2', 'Everest', 'Aconcágua', 'Mont Blanc'],
      1,
      'O Everest tem cerca de 8.849 metros de altitude.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é o maior deserto quente do mundo?',
      ['Gobi', 'Atacama', 'Saara', 'Kalahari'],
      2,
      'O Saara, no norte da África, tem área comparável à dos Estados Unidos.',
      difficulty: 2,
    ),
  ],
  'Cultura e artes': [
    QuizQuestion(
      'Quem pintou A Noite Estrelada?',
      ['Monet', 'Van Gogh', 'Picasso', 'Dalí'],
      1,
      'A obra foi pintada por Vincent van Gogh em 1889.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual compositor escreveu As Quatro Estações?',
      ['Mozart', 'Bach', 'Vivaldi', 'Beethoven'],
      2,
      'Antonio Vivaldi compôs os quatro concertos.',
    ),
    QuizQuestion(
      'Em qual cidade fica o Museu do Louvre?',
      ['Roma', 'Madri', 'Paris', 'Viena'],
      2,
      'O Louvre fica em Paris, na França.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual escritor criou Dom Quixote?',
      ['Cervantes', 'Dante', 'Camões', 'Boccaccio'],
      0,
      'Miguel de Cervantes publicou a obra em duas partes.',
    ),
    QuizQuestion(
      'Qual movimento artístico é associado a Claude Monet?',
      ['Cubismo', 'Impressionismo', 'Surrealismo', 'Barroco'],
      1,
      'Monet foi um dos principais nomes do Impressionismo.',
    ),
    QuizQuestion(
      'Qual instrumento musical possui 88 teclas na configuração tradicional?',
      ['Acordeão', 'Piano', 'Harpa', 'Cravo'],
      1,
      'O piano moderno padrão possui 88 teclas.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual manifestação afro-brasileira tradicional do Recôncavo Baiano reúne música, dança e roda?',
      ['Frevo', 'Maracatu', 'Samba de roda', 'Baião'],
      2,
      'O samba de roda é uma manifestação tradicional do Recôncavo Baiano.',
      difficulty: 3,
    ),
    QuizQuestion(
      'Qual técnica artística utiliza pequenas peças coloridas para formar imagens?',
      ['Gravura', 'Mosaico', 'Afresco', 'Aquarela'],
      1,
      'O mosaico organiza pequenas peças para compor uma imagem.',
    ),
    QuizQuestion(
      'Quem pintou a Mona Lisa?',
      ['Michelangelo', 'Rafael', 'Leonardo da Vinci', 'Rembrandt'],
      2,
      'Leonardo da Vinci pintou a obra no início do século XVI.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Como se chama a arte japonesa de dobrar papel?',
      ['Ikebana', 'Origami', 'Caligrafia', 'Bonsai'],
      1,
      'No origami, figuras são formadas só com dobras, sem cortes nem cola.',
      difficulty: 1,
    ),
  ],

  'Literatura': [
    QuizQuestion(
      'Quem escreveu Os Lusíadas?',
      ['Eça de Queirós', 'Luís de Camões', 'Fernando Pessoa', 'Gil Vicente'],
      1,
      'Luís de Camões publicou a epopeia em 1572.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quem é o autor de Fahrenheit 451?',
      ['George Orwell', 'Ray Bradbury', 'Aldous Huxley', 'H. G. Wells'],
      1,
      'Ray Bradbury publicou o romance distópico em 1953.',
    ),
    QuizQuestion(
      'A Odisseia é tradicionalmente atribuída a quem?',
      ['Sófocles', 'Virgílio', 'Homero', 'Platão'],
      2,
      'A tradição atribui a Odisseia ao poeta grego Homero.',
    ),
    QuizQuestion(
      'Quem escreveu O Pequeno Príncipe?',
      [
        'Júlio Verne',
        'Antoine de Saint-Exupéry',
        'Victor Hugo',
        'Albert Camus',
      ],
      1,
      'O escritor e aviador francês publicou o livro em 1943.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quem escreveu Grande Sertão: Veredas?',
      ['Graciliano Ramos', 'Guimarães Rosa', 'Jorge Amado', 'José de Alencar'],
      1,
      'João Guimarães Rosa publicou o romance em 1956.',
    ),
    QuizQuestion(
      'Qual personagem é o protagonista de Dom Casmurro?',
      ['Brás Cubas', 'Bentinho', 'Rubião', 'Quincas Borba'],
      1,
      'Bento Santiago, conhecido como Bentinho, narra a história.',
    ),
    QuizQuestion(
      'Quem criou a personagem Sherlock Holmes?',
      [
        'Agatha Christie',
        'Arthur Conan Doyle',
        'Edgar Allan Poe',
        'J. R. R. Tolkien',
      ],
      1,
      'Arthur Conan Doyle criou o detetive em 1887.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual romance começa com a frase “Alguém devia ter caluniado Josef K.”?',
      ['O Processo', 'A Metamorfose', 'O Castelo', 'Crime e Castigo'],
      0,
      'O Processo é um romance de Franz Kafka.',
      difficulty: 3,
    ),
    QuizQuestion(
      'Quem escreveu Dom Casmurro?',
      [
        'José de Alencar',
        'Machado de Assis',
        'Lima Barreto',
        'Aluísio Azevedo',
      ],
      1,
      'Machado de Assis publicou o romance em 1899.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é o nome do navio do capitão Ahab em Moby Dick?',
      ['Pequod', 'Nautilus', 'Hispaniola', 'Santa Maria'],
      0,
      'O Pequod é o navio baleeiro comandado por Ahab no romance de Herman Melville.',
      difficulty: 3,
    ),
  ],
  'Cinema e TV': [
    QuizQuestion(
      'Quem dirigiu Jurassic Park, lançado em 1993?',
      ['James Cameron', 'Steven Spielberg', 'George Lucas', 'Tim Burton'],
      1,
      'Steven Spielberg dirigiu o filme baseado no romance de Michael Crichton.',
    ),
    QuizQuestion(
      'Qual estúdio produziu Toy Story?',
      ['DreamWorks', 'Pixar', 'Studio Ghibli', 'Illumination'],
      1,
      'Toy Story foi o primeiro longa-metragem totalmente feito em computação gráfica.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quem criou a saga Star Wars?',
      ['Ridley Scott', 'George Lucas', 'Christopher Nolan', 'Peter Jackson'],
      1,
      'George Lucas criou a franquia Star Wars.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual diretor japonês realizou A Viagem de Chihiro?',
      ['Akira Kurosawa', 'Hayao Miyazaki', 'Makoto Shinkai', 'Isao Takahata'],
      1,
      'Hayao Miyazaki dirigiu o filme do Studio Ghibli.',
    ),
    QuizQuestion(
      'Qual filme sul-coreano venceu o Oscar de melhor filme na cerimônia de 2020?',
      ['Oldboy', 'Minari', 'Parasita', 'A Criada'],
      2,
      'Parasita, de Bong Joon-ho, venceu o prêmio de melhor filme.',
    ),
    QuizQuestion(
      'Quem dirigiu O Poderoso Chefão?',
      [
        'Martin Scorsese',
        'Francis Ford Coppola',
        'Brian De Palma',
        'Stanley Kubrick',
      ],
      1,
      'Francis Ford Coppola dirigiu o filme de 1972.',
    ),
    QuizQuestion(
      'Em qual série aparece a cidade fictícia de Hawkins?',
      ['Dark', 'Stranger Things', 'The Last of Us', 'Lost'],
      1,
      'Hawkins é a cidade central de Stranger Things.',
    ),
    QuizQuestion(
      'Qual atriz interpretou Dorothy no filme O Mágico de Oz de 1939?',
      ['Audrey Hepburn', 'Judy Garland', 'Grace Kelly', 'Julie Andrews'],
      1,
      'Judy Garland interpretou Dorothy Gale.',
      difficulty: 3,
    ),
    QuizQuestion(
      'Em qual filme aparece o personagem Jack Dawson?',
      ['Titanic', 'Avatar', 'Interestelar', 'Gladiador'],
      0,
      'Jack Dawson é o protagonista vivido por Leonardo DiCaprio em Titanic.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quem dirigiu o filme brasileiro Cidade de Deus, de 2002?',
      [
        'Walter Salles',
        'Fernando Meirelles',
        'José Padilha',
        'Kleber Mendonça Filho',
      ],
      1,
      'Fernando Meirelles dirigiu o filme, com codireção de Kátia Lund.',
      difficulty: 2,
    ),
  ],
  'Matemática e lógica': [
    QuizQuestion(
      'Qual é o menor número primo?',
      ['0', '1', '2', '3'],
      2,
      'O número 2 é o único número primo par.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quanto é 15% de 200?',
      ['15', '20', '30', '35'],
      2,
      'Dez por cento de 200 é 20; cinco por cento é 10.',
    ),
    QuizQuestion(
      'Qual é a raiz quadrada de 144?',
      ['10', '11', '12', '14'],
      2,
      '12 multiplicado por 12 resulta em 144.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quantos graus somam os ângulos internos de um triângulo plano?',
      ['90°', '180°', '270°', '360°'],
      1,
      'A soma dos ângulos internos de qualquer triângulo plano é 180 graus.',
    ),
    QuizQuestion(
      'Qual número completa a sequência 2, 3, 5, 8, 13, ...?',
      ['18', '20', '21', '24'],
      2,
      'Na sequência de Fibonacci, cada termo é a soma dos dois anteriores.',
    ),
    QuizQuestion(
      'Se todos os bloops são razzies e todos os razzies são lazzies, o que é necessariamente verdade?',
      [
        'Todo lazzie é bloop',
        'Todo bloop é lazzie',
        'Nenhum bloop é lazzie',
        'Nenhuma conclusão',
      ],
      1,
      'A relação de inclusão é transitiva: bloops pertencem ao conjunto dos lazzies.',
    ),
    QuizQuestion(
      'Qual é o resultado de 7 ao quadrado?',
      ['14', '42', '49', '56'],
      2,
      'Sete ao quadrado é sete vezes sete.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Um relógio marca 3h. Qual é o menor ângulo entre os ponteiros?',
      ['45°', '60°', '90°', '120°'],
      2,
      'Às três em ponto, os ponteiros formam um ângulo reto.',
    ),
    QuizQuestion(
      'Quanto é 9 × 7?',
      ['56', '63', '72', '81'],
      1,
      'Nove vezes sete é igual a 63.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é o próximo número primo depois de 13?',
      ['15', '16', '17', '19'],
      2,
      'Entre 13 e 17, todos os números têm divisores além de 1 e deles mesmos.',
      difficulty: 2,
    ),
  ],
  'Natureza e animais': [
    QuizQuestion(
      'Qual processo as plantas usam para transformar luz em energia química?',
      ['Fermentação', 'Fotossíntese', 'Respiração pulmonar', 'Germinação'],
      1,
      'Na fotossíntese, a energia luminosa participa da produção de açúcares.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é o maior animal terrestre atualmente?',
      ['Rinoceronte-branco', 'Elefante-africano', 'Girafa', 'Hipopótamo'],
      1,
      'O elefante-africano é o maior animal terrestre vivo.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual mamífero é capaz de realizar voo verdadeiro?',
      ['Esquilo-voador', 'Morcego', 'Lêmure', 'Colugo'],
      1,
      'Morcegos são os únicos mamíferos com voo ativo.',
    ),
    QuizQuestion(
      'Como se chama o processo pelo qual uma lagarta se transforma em borboleta?',
      ['Muda', 'Metamorfose', 'Hibernação', 'Polinização'],
      1,
      'A metamorfose completa inclui fases de larva, pupa e adulto.',
    ),
    QuizQuestion(
      'Qual destes animais é conhecido por mudar de cor usando células especiais da pele?',
      ['Camaleão', 'Coelho', 'Capivara', 'Pinguim'],
      0,
      'Camaleões usam células especializadas para alterar padrões e cores da pele.',
      difficulty: 3,
    ),
    QuizQuestion(
      'Qual bioma brasileiro é conhecido por árvores retorcidas e estação seca marcada?',
      ['Pampa', 'Pantanal', 'Cerrado', 'Mata de Araucárias'],
      2,
      'O Cerrado apresenta vegetação adaptada à sazonalidade e ao fogo.',
    ),
    QuizQuestion(
      'Qual é o maior felino das Américas?',
      ['Puma', 'Onça-pintada', 'Jaguatirica', 'Lince'],
      1,
      'A onça-pintada é o maior felino das Américas.',
    ),
    QuizQuestion(
      'O que as abelhas transportam entre flores durante a polinização?',
      ['Sementes', 'Pólen', 'Seiva', 'Clorofila'],
      1,
      'O transporte de pólen ajuda na reprodução de muitas plantas.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quantas patas tem uma aranha?',
      ['Seis', 'Oito', 'Dez', 'Doze'],
      1,
      'Aranhas são aracnídeos: têm oito patas, e não seis como os insetos.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual destes é o maior primata do mundo?',
      ['Chimpanzé', 'Orangotango', 'Gorila', 'Babuíno'],
      2,
      'O gorila-oriental é o maior primata vivo.',
      difficulty: 2,
    ),
  ],
  'Esportes': [
    QuizQuestion(
      'Quantos jogadores de cada equipe ficam em campo no futebol?',
      ['9', '10', '11', '12'],
      2,
      'Cada equipe inicia uma partida oficial com onze jogadores em campo.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Em qual superfície é disputado tradicionalmente o torneio de Wimbledon?',
      ['Saibro', 'Grama', 'Quadra dura', 'Carpete'],
      1,
      'Wimbledon é conhecido por suas quadras de grama.',
    ),
    QuizQuestion(
      'Quantos pontos vale um arremesso convertido de fora do arco no basquete?',
      ['1', '2', '3', '4'],
      2,
      'Um arremesso atrás da linha de três pontos vale três pontos.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quantos jogadores por equipe ficam em quadra no vôlei?',
      ['5', '6', '7', '8'],
      1,
      'Cada equipe joga com seis atletas em quadra.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é a distância oficial de uma maratona?',
      ['21,1 km', '40 km', '42,195 km', '45 km'],
      2,
      'A maratona tem 42,195 quilômetros.',
    ),
    QuizQuestion(
      'Em qual esporte se disputa a competição chamada Tour de France?',
      ['Atletismo', 'Ciclismo', 'Automobilismo', 'Esqui'],
      1,
      'O Tour de France é uma das principais provas do ciclismo de estrada.',
    ),
    QuizQuestion(
      'Quantos anéis aparecem no símbolo olímpico?',
      ['4', '5', '6', '7'],
      1,
      'O símbolo olímpico é composto por cinco anéis entrelaçados.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual modalidade utiliza florete, espada e sabre?',
      ['Arco e flecha', 'Esgrima', 'Pentatlo', 'Hóquei'],
      1,
      'Florete, espada e sabre são as três armas da esgrima esportiva.',
    ),
    QuizQuestion(
      'Em qual esporte se vence com um xeque-mate?',
      ['Damas', 'Xadrez', 'Go', 'Dominó'],
      1,
      'No xadrez, o xeque-mate encerra a partida com o rei sem escapatória.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual país sediou a primeira Copa do Mundo de futebol, em 1930?',
      ['Brasil', 'Argentina', 'Uruguai', 'Itália'],
      2,
      'O Uruguai sediou e venceu a primeira Copa do Mundo.',
      difficulty: 2,
    ),
  ],
  'Brasil': [
    QuizQuestion(
      'Qual é a capital do estado do Amazonas?',
      ['Belém', 'Manaus', 'Porto Velho', 'Boa Vista'],
      1,
      'Manaus fica às margens do rio Negro, perto do encontro com o Solimões.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual é o maior estado brasileiro em área territorial?',
      ['Pará', 'Mato Grosso', 'Amazonas', 'Minas Gerais'],
      2,
      'O Amazonas é maior que muitos países, com mais de 1,5 milhão de quilômetros quadrados.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual cidade brasileira é conhecida como Cidade Maravilhosa?',
      ['Salvador', 'Rio de Janeiro', 'Recife', 'Fortaleza'],
      1,
      'O apelido do Rio de Janeiro se popularizou no início do século XX.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Em que ano foi proclamada a República no Brasil?',
      ['1822', '1888', '1889', '1930'],
      2,
      'A República foi proclamada em 15 de novembro de 1889.',
      difficulty: 2,
    ),
    QuizQuestion(
      'Qual foi a primeira capital do Brasil?',
      ['Rio de Janeiro', 'Salvador', 'São Paulo', 'Olinda'],
      1,
      'Salvador foi a capital do Brasil de 1549 até 1763.',
      difficulty: 2,
    ),
    QuizQuestion(
      'Qual bioma ocupa a maior parte do território brasileiro?',
      ['Cerrado', 'Caatinga', 'Amazônia', 'Mata Atlântica'],
      2,
      'A Amazônia ocupa cerca de metade do território brasileiro.',
      difficulty: 2,
    ),
    QuizQuestion(
      'Quem pintou a obra Abaporu, de 1928?',
      ['Anita Malfatti', 'Tarsila do Amaral', 'Di Cavalcanti', 'Portinari'],
      1,
      'Tarsila do Amaral pintou o Abaporu, símbolo do movimento antropofágico.',
      difficulty: 2,
    ),
    QuizQuestion(
      'Qual rio tem a maior vazão de água do mundo?',
      ['Nilo', 'Mississipi', 'Amazonas', 'Yangtzé'],
      2,
      'O Amazonas despeja no Atlântico mais água que qualquer outro rio.',
      difficulty: 2,
    ),
  ],
  'Tecnologia e cotidiano': [
    QuizQuestion(
      'Qual destes é um navegador de internet?',
      ['Editor de texto', 'Firefox', 'Planilha', 'Antivírus'],
      1,
      'O Firefox é um navegador; os demais são outros tipos de programa.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Em computação, o que é um bug?',
      [
        'Um vírus de celular',
        'Um erro em um programa',
        'Um tipo de cabo',
        'Uma senha fraca',
      ],
      1,
      'Bug é um defeito que faz o programa se comportar de forma inesperada.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Qual aparelho mede a temperatura do corpo?',
      ['Barômetro', 'Termômetro', 'Cronômetro', 'Velocímetro'],
      1,
      'O termômetro clínico mede a temperatura corporal.',
      difficulty: 1,
    ),
    QuizQuestion(
      'Quantos bits formam um byte?',
      ['Quatro', 'Oito', 'Dezesseis', 'Mil'],
      1,
      'Um byte é formado por oito bits.',
      difficulty: 2,
    ),
    QuizQuestion(
      'O que significa a sigla WWW, dos endereços de sites?',
      [
        'World Wide Web',
        'Web World Wide',
        'Wide World Web',
        'World Web Window',
      ],
      0,
      'WWW vem de World Wide Web, a teia mundial de páginas ligadas por links.',
      difficulty: 2,
    ),
    QuizQuestion(
      'Qual unidade mede a frequência, como a das ondas de rádio?',
      ['Volt', 'Hertz', 'Litro', 'Pascal'],
      1,
      'O hertz mede ciclos por segundo.',
      difficulty: 2,
    ),
    QuizQuestion(
      'Quem é considerado o inventor da World Wide Web?',
      ['Bill Gates', 'Steve Jobs', 'Tim Berners-Lee', 'Alan Turing'],
      2,
      'Tim Berners-Lee criou a web em 1989, trabalhando no CERN.',
      difficulty: 3,
    ),
    QuizQuestion(
      'Qual empresa criou o sistema Android antes de ele ser comprado pelo Google?',
      ['Samsung', 'Android Inc.', 'Motorola', 'Nokia'],
      1,
      'A Android Inc. foi fundada em 2003 e comprada pelo Google em 2005.',
      difficulty: 3,
    ),
  ],
};
