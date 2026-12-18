/// Conteúdo do **Quem sou eu?**: perguntas prontas de sim/não e o
/// banco de identidades secretas (a da testa de cada jogador).
///
/// Cada identidade tem nome, categoria e o conjunto de atributos
/// verdadeiros para ela — um atributo por pergunta pronta. O que
/// não está no conjunto é "não": é assim que o app responde na hora
/// às perguntas prontas, sem precisar da turma votar. Identidades
/// criadas pela turma não têm atributos (o motor responde "não sei"
/// às perguntas prontas e a turma responde às livres).
///
/// As identidades são reconhecíveis e divertidas, sem celebridade
/// viva: animais, profissões, personagens de contos e folclore,
/// figuras históricas, objetos (com algumas comidas) e natureza.
/// Dentro de cada categoria, quase toda identidade tem uma
/// assinatura de atributos única — dá para deduzir quem você é só
/// com as perguntas prontas (teste de unicidade no arquivo de
/// testes, tolerando poucas colisões).
library;

/// Uma pergunta pronta de sim/não, ligada a um atributo.
class QuemSouEuPergunta {
  const QuemSouEuPergunta({
    required this.id,
    required this.texto,
    required this.palavrasChave,
  });

  /// Id do atributo que a pergunta testa (ex.: `voo`).
  final String id;

  /// Texto mostrado na tela ("Eu voo?").
  final String texto;

  /// Palavras (normalizadas, sem acento) que indicam que uma
  /// pergunta livre fala deste atributo — os bots do solo usam para
  /// responder à pergunta livre do humano pela verdade.
  final List<String> palavrasChave;
}

/// As 24 perguntas prontas, na ordem de exibição (das mais gerais
/// para as mais específicas, para ajudar quem está deduzindo).
const List<QuemSouEuPergunta> quemSouEuPerguntas = [
  QuemSouEuPergunta(
    id: 'vivo',
    texto: 'Sou um ser vivo?',
    palavrasChave: ['ser vivo', 'vivo', 'viva', 'vida'],
  ),
  QuemSouEuPergunta(
    id: 'humano',
    texto: 'Sou humano?',
    palavrasChave: ['humano', 'humana', 'pessoa', 'gente'],
  ),
  QuemSouEuPergunta(
    id: 'animal',
    texto: 'Sou um animal?',
    palavrasChave: ['animal', 'bicho'],
  ),
  QuemSouEuPergunta(
    id: 'verdade',
    texto: 'Sou de verdade?',
    palavrasChave: ['de verdade', 'real', 'existe', 'existiu'],
  ),
  QuemSouEuPergunta(
    id: 'historia',
    texto: 'Sou de história ou contos?',
    palavrasChave: ['historia', 'conto', 'lenda', 'livro', 'folclore'],
  ),
  QuemSouEuPergunta(
    id: 'objeto',
    texto: 'Sou um objeto?',
    palavrasChave: ['objeto', 'coisa'],
  ),
  QuemSouEuPergunta(
    id: 'voo',
    texto: 'Eu voo?',
    palavrasChave: ['voo', 'voar', 'voa', 'voando'],
  ),
  QuemSouEuPergunta(
    id: 'nado',
    texto: 'Eu nado?',
    palavrasChave: ['nado', 'nadar', 'nada', 'nadando'],
  ),
  QuemSouEuPergunta(
    id: 'agua',
    texto: 'Moro na água?',
    palavrasChave: ['moro na agua', 'vive na agua', 'agua', 'mar', 'oceano'],
  ),
  QuemSouEuPergunta(
    id: 'quatroPatas',
    texto: 'Tenho quatro patas?',
    palavrasChave: ['quatro patas', '4 patas', 'patas'],
  ),
  QuemSouEuPergunta(
    id: 'asas',
    texto: 'Tenho asas?',
    palavrasChave: ['asas', 'asa'],
  ),
  QuemSouEuPergunta(
    id: 'maiorCarro',
    texto: 'Sou maior que um carro?',
    palavrasChave: ['maior que um carro', 'maior que', 'gigante', 'enorme'],
  ),
  QuemSouEuPergunta(
    id: 'chapeu',
    texto: 'Uso chapéu ou coroa?',
    palavrasChave: ['chapeu', 'coroa', 'bone', 'gorro', 'capacete', 'turbante'],
  ),
  QuemSouEuPergunta(
    id: 'uniforme',
    texto: 'Uso uniforme?',
    palavrasChave: ['uniforme', 'farda', 'armadura'],
  ),
  QuemSouEuPergunta(
    id: 'barba',
    texto: 'Tenho barba?',
    palavrasChave: ['barba', 'bigode'],
  ),
  QuemSouEuPergunta(
    id: 'oculos',
    texto: 'Uso óculos?',
    palavrasChave: ['oculos'],
  ),
  QuemSouEuPergunta(
    id: 'poderes',
    texto: 'Tenho poderes?',
    palavrasChave: ['poderes', 'poder', 'magia', 'magico', 'superpoder'],
  ),
  QuemSouEuPergunta(
    id: 'comida',
    texto: 'Trabalho com comida?',
    palavrasChave: ['trabalho com comida', 'cozinha', 'cozinheiro', 'alimento'],
  ),
  QuemSouEuPergunta(
    id: 'comivel',
    texto: 'Posso ser comido?',
    palavrasChave: ['ser comido', 'comido', 'comivel', 'comer', 'come'],
  ),
  QuemSouEuPergunta(
    id: 'filmes',
    texto: 'Apareço em filmes?',
    palavrasChave: ['filmes', 'filme', 'cinema', 'desenho animado'],
  ),
  QuemSouEuPergunta(
    id: 'musica',
    texto: 'Sou famoso por música?',
    palavrasChave: ['musica', 'cantor', 'cantora', 'canta', 'instrumento'],
  ),
  QuemSouEuPergunta(
    id: 'salva',
    texto: 'Trabalho salvando pessoas?',
    palavrasChave: ['salvando', 'salva', 'resgate', 'socorro'],
  ),
  QuemSouEuPergunta(
    id: 'noturno',
    texto: 'Sou noturno?',
    palavrasChave: ['noturno', 'noturna', 'noite', 'madrugada'],
  ),
  QuemSouEuPergunta(
    id: 'espada',
    texto: 'Uso espada ou ferramenta?',
    palavrasChave: ['espada', 'ferramenta', 'arma', 'instrumento de trabalho'],
  ),
];

/// Pergunta pronta pelo id do atributo (`null` se desconhecida).
QuemSouEuPergunta? quemSouEuPerguntaPorId(String id) {
  for (final pergunta in quemSouEuPerguntas) {
    if (pergunta.id == id) return pergunta;
  }
  return null;
}

/// Uma categoria de identidades que o anfitrião liga/desliga.
class QuemSouEuCategoria {
  const QuemSouEuCategoria({
    required this.id,
    required this.nome,
    required this.descricao,
  });

  final String id;
  final String nome;
  final String descricao;
}

/// Categorias do banco, na ordem da configuração.
const List<QuemSouEuCategoria> quemSouEuCategorias = [
  QuemSouEuCategoria(
    id: 'animais',
    nome: 'Animais',
    descricao: 'Do cachorro à baleia que canta.',
  ),
  QuemSouEuCategoria(
    id: 'profissoes',
    nome: 'Profissões',
    descricao: 'Bombeiro, cozinheiro, astronauta…',
  ),
  QuemSouEuCategoria(
    id: 'contos',
    nome: 'Contos e folclore',
    descricao: 'Dragões, fadas, saci e sereia.',
  ),
  QuemSouEuCategoria(
    id: 'historicas',
    nome: 'Figuras históricas',
    descricao: 'Einstein, Joana d\'Arc, Pelé…',
  ),
  QuemSouEuCategoria(
    id: 'objetos',
    nome: 'Objetos e comidas',
    descricao: 'Avião, violão, pizza e brigadeiro.',
  ),
  QuemSouEuCategoria(
    id: 'natureza',
    nome: 'Natureza',
    descricao: 'Sol, lua, vulcão e arco-íris.',
  ),
];

/// Id da categoria das identidades criadas pela turma.
const String quemSouEuCategoriaTurma = 'turma';

/// Nome de exibição de uma categoria (inclui a da turma).
String quemSouEuNomeCategoria(String id) {
  if (id == quemSouEuCategoriaTurma) return 'Da turma';
  for (final categoria in quemSouEuCategorias) {
    if (categoria.id == id) return categoria.nome;
  }
  return id;
}

/// Uma identidade secreta do banco.
class QuemSouEuIdentidade {
  const QuemSouEuIdentidade(this.nome, this.categoria, this.atributos);

  final String nome;
  final String categoria;

  /// Atributos verdadeiros (ids das perguntas prontas). O resto é
  /// "não".
  final Set<String> atributos;

  bool tem(String atributo) => atributos.contains(atributo);

  /// Assinatura para o teste de unicidade dentro da categoria.
  String get assinatura {
    final ordenados = atributos.toList()..sort();
    return ordenados.join(',');
  }
}

/// O banco completo de identidades.
///
/// Convenções dos atributos: animais são `vivo animal verdade`;
/// profissões, `vivo humano verdade`; contos e folclore têm
/// `historia` (e não `verdade`); figuras históricas têm `humano
/// verdade historia` (não estão vivas); objetos, `objeto verdade`;
/// natureza, `verdade` e o que couber.
const List<QuemSouEuIdentidade> quemSouEuIdentidades = [
  // --- Animais -------------------------------------------------
  QuemSouEuIdentidade('Cachorro', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'salva',
  }),
  QuemSouEuIdentidade('Gato', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'noturno',
  }),
  QuemSouEuIdentidade('Cavalo', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
  }),
  QuemSouEuIdentidade('Vaca', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'comivel',
  }),
  QuemSouEuIdentidade('Coelho', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'historia',
  }),
  QuemSouEuIdentidade('Elefante', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'maiorCarro',
    'nado',
    'filmes',
  }),
  QuemSouEuIdentidade('Girafa', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Hipopótamo', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'maiorCarro',
    'agua',
    'nado',
  }),
  QuemSouEuIdentidade('Rinoceronte', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'maiorCarro',
    'noturno',
  }),
  QuemSouEuIdentidade('Leão', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'filmes',
    'chapeu',
  }),
  QuemSouEuIdentidade('Tigre', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'nado',
    'noturno',
  }),
  QuemSouEuIdentidade('Urso', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'maiorCarro',
    'nado',
  }),
  QuemSouEuIdentidade('Panda', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'filmes',
  }),
  QuemSouEuIdentidade('Lobo', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'noturno',
    'historia',
  }),
  QuemSouEuIdentidade('Raposa', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'filmes',
    'historia',
  }),
  QuemSouEuIdentidade('Macaco', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'filmes',
  }),
  QuemSouEuIdentidade('Esquilo', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'filmes',
    'comida',
  }),
  QuemSouEuIdentidade('Canguru', 'animais', {'vivo', 'animal', 'verdade'}),
  QuemSouEuIdentidade('Tartaruga marinha', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'nado',
    'agua',
  }),
  QuemSouEuIdentidade('Jacaré', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'quatroPatas',
    'nado',
    'agua',
    'noturno',
  }),
  QuemSouEuIdentidade('Tubarão', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'nado',
    'agua',
    'filmes',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Baleia', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'nado',
    'agua',
    'maiorCarro',
    'musica',
  }),
  QuemSouEuIdentidade('Golfinho', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'nado',
    'agua',
    'salva',
  }),
  QuemSouEuIdentidade('Polvo', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'nado',
    'agua',
    'poderes',
  }),
  QuemSouEuIdentidade('Foca', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'nado',
    'agua',
    'filmes',
  }),
  QuemSouEuIdentidade('Pinguim', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'nado',
    'agua',
    'filmes',
    'uniforme',
  }),
  QuemSouEuIdentidade('Águia', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'voo',
    'asas',
    'historia',
  }),
  QuemSouEuIdentidade('Coruja', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'voo',
    'asas',
    'noturno',
    'historia',
  }),
  QuemSouEuIdentidade('Morcego', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'voo',
    'asas',
    'noturno',
  }),
  QuemSouEuIdentidade('Pato', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'voo',
    'asas',
    'nado',
    'comivel',
  }),
  QuemSouEuIdentidade('Cisne', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'voo',
    'asas',
    'nado',
  }),
  QuemSouEuIdentidade('Galinha', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'asas',
    'comivel',
  }),
  QuemSouEuIdentidade('Avestruz', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'asas',
  }),
  QuemSouEuIdentidade('Pavão', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'asas',
    'chapeu',
  }),
  QuemSouEuIdentidade('Borboleta', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'voo',
    'asas',
  }),
  QuemSouEuIdentidade('Abelha', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'voo',
    'asas',
    'comida',
  }),
  QuemSouEuIdentidade('Aranha', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'musica',
  }),
  QuemSouEuIdentidade('Cobra', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'noturno',
  }),
  QuemSouEuIdentidade('Sapo', 'animais', {
    'vivo',
    'animal',
    'verdade',
    'nado',
    'historia',
  }),

  // --- Profissões ----------------------------------------------
  QuemSouEuIdentidade('Bombeiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'salva',
    'espada',
    'agua',
  }),
  QuemSouEuIdentidade('Policial', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'espada',
    'salva',
  }),
  QuemSouEuIdentidade('Carteiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
  }),
  QuemSouEuIdentidade('Motoboy', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'chapeu',
  }),
  QuemSouEuIdentidade('Médico', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'salva',
    'oculos',
  }),
  QuemSouEuIdentidade('Veterinário', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'salva',
  }),
  QuemSouEuIdentidade('Dentista', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'espada',
    'oculos',
  }),
  QuemSouEuIdentidade('Piloto de avião', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'voo',
  }),
  QuemSouEuIdentidade('Astronauta', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'voo',
    'filmes',
  }),
  QuemSouEuIdentidade('Marinheiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'agua',
  }),
  QuemSouEuIdentidade('Pescador', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'agua',
    'comida',
    'espada',
  }),
  QuemSouEuIdentidade('Mergulhador', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'nado',
    'agua',
    'uniforme',
  }),
  QuemSouEuIdentidade('Salva-vidas', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'nado',
    'salva',
  }),
  QuemSouEuIdentidade('Jogador de futebol', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'uniforme',
    'filmes',
  }),
  QuemSouEuIdentidade('Fazendeiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'chapeu',
    'comida',
    'espada',
  }),
  QuemSouEuIdentidade('Jardineiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'chapeu',
  }),
  QuemSouEuIdentidade('Pedreiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'chapeu',
    'espada',
  }),
  QuemSouEuIdentidade('Barbeiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'espada',
    'barba',
  }),
  QuemSouEuIdentidade('Mecânico', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'espada',
    'uniforme',
  }),
  QuemSouEuIdentidade('Eletricista', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'espada',
  }),
  QuemSouEuIdentidade('Cozinheiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'comida',
    'chapeu',
    'uniforme',
    'espada',
  }),
  QuemSouEuIdentidade('Padeiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'comida',
    'uniforme',
  }),
  QuemSouEuIdentidade('Garçom', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'comida',
  }),
  QuemSouEuIdentidade('Açougueiro', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'comida',
    'espada',
  }),
  QuemSouEuIdentidade('Professor', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'oculos',
    'historia',
  }),
  QuemSouEuIdentidade('Bibliotecário', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'oculos',
  }),
  QuemSouEuIdentidade('Escritor', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'historia',
  }),
  QuemSouEuIdentidade('Poeta', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'historia',
    'musica',
  }),
  QuemSouEuIdentidade('Cientista', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'oculos',
    'espada',
  }),
  QuemSouEuIdentidade('Detetive', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'chapeu',
    'oculos',
    'filmes',
  }),
  QuemSouEuIdentidade('Espião', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'filmes',
    'noturno',
  }),
  QuemSouEuIdentidade('Fotógrafo', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'espada',
    'filmes',
  }),
  QuemSouEuIdentidade('Ator', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'filmes',
  }),
  QuemSouEuIdentidade('Cantor', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'musica',
  }),
  QuemSouEuIdentidade('Violinista', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'musica',
    'espada',
  }),
  QuemSouEuIdentidade('DJ', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'musica',
    'noturno',
  }),
  QuemSouEuIdentidade('Bailarina', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'musica',
    'filmes',
  }),
  QuemSouEuIdentidade('Palhaço', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'chapeu',
    'filmes',
  }),
  QuemSouEuIdentidade('Mágico', 'profissoes', {
    'vivo',
    'humano',
    'verdade',
    'chapeu',
    'poderes',
  }),

  // --- Contos e folclore ---------------------------------------
  QuemSouEuIdentidade('Papai Noel', 'contos', {
    'humano',
    'historia',
    'filmes',
    'chapeu',
    'barba',
    'poderes',
    'voo',
  }),
  QuemSouEuIdentidade('Coelhinho da Páscoa', 'contos', {
    'animal',
    'historia',
    'comida',
  }),
  QuemSouEuIdentidade('Fada madrinha', 'contos', {
    'humano',
    'historia',
    'poderes',
    'asas',
    'voo',
    'espada',
    'filmes',
  }),
  QuemSouEuIdentidade('Bruxa', 'contos', {
    'humano',
    'historia',
    'poderes',
    'chapeu',
    'voo',
    'noturno',
  }),
  QuemSouEuIdentidade('Mago', 'contos', {
    'humano',
    'historia',
    'poderes',
    'barba',
    'chapeu',
    'filmes',
    'espada',
  }),
  QuemSouEuIdentidade('Dragão', 'contos', {
    'animal',
    'historia',
    'poderes',
    'voo',
    'asas',
    'filmes',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Unicórnio', 'contos', {
    'animal',
    'historia',
    'poderes',
    'quatroPatas',
    'filmes',
  }),
  QuemSouEuIdentidade('Sereia', 'contos', {
    'humano',
    'historia',
    'nado',
    'agua',
    'musica',
    'filmes',
  }),
  QuemSouEuIdentidade('Lobisomem', 'contos', {
    'humano',
    'animal',
    'historia',
    'noturno',
    'filmes',
  }),
  QuemSouEuIdentidade('Vampiro', 'contos', {
    'humano',
    'historia',
    'noturno',
    'poderes',
    'filmes',
    'voo',
  }),
  QuemSouEuIdentidade('Fantasma', 'contos', {
    'historia',
    'noturno',
    'poderes',
    'filmes',
    'voo',
  }),
  QuemSouEuIdentidade('Zumbi', 'contos', {
    'humano',
    'historia',
    'noturno',
    'filmes',
  }),
  QuemSouEuIdentidade('Pirata', 'contos', {
    'humano',
    'historia',
    'filmes',
    'chapeu',
    'espada',
    'barba',
  }),
  QuemSouEuIdentidade('Cavaleiro', 'contos', {
    'humano',
    'historia',
    'espada',
    'uniforme',
    'filmes',
  }),
  QuemSouEuIdentidade('Princesa', 'contos', {
    'humano',
    'historia',
    'filmes',
    'chapeu',
    'musica',
  }),
  QuemSouEuIdentidade('Príncipe', 'contos', {
    'humano',
    'historia',
    'filmes',
    'chapeu',
    'espada',
  }),
  QuemSouEuIdentidade('Rei', 'contos', {
    'humano',
    'historia',
    'chapeu',
    'barba',
  }),
  QuemSouEuIdentidade('Rainha', 'contos', {
    'humano',
    'historia',
    'chapeu',
    'filmes',
  }),
  QuemSouEuIdentidade('Chapeuzinho Vermelho', 'contos', {
    'humano',
    'historia',
    'chapeu',
    'comida',
    'filmes',
  }),
  QuemSouEuIdentidade('Lobo Mau', 'contos', {
    'animal',
    'historia',
    'filmes',
    'quatroPatas',
  }),
  QuemSouEuIdentidade('Porquinho construtor', 'contos', {
    'animal',
    'historia',
    'quatroPatas',
    'espada',
  }),
  QuemSouEuIdentidade('Pinóquio', 'contos', {'historia', 'filmes', 'objeto'}),
  QuemSouEuIdentidade('Peter Pan', 'contos', {
    'humano',
    'historia',
    'voo',
    'filmes',
    'chapeu',
    'espada',
  }),
  QuemSouEuIdentidade('Sininho', 'contos', {
    'humano',
    'historia',
    'voo',
    'asas',
    'poderes',
    'filmes',
  }),
  QuemSouEuIdentidade('Aladim', 'contos', {
    'humano',
    'historia',
    'filmes',
    'chapeu',
    'voo',
  }),
  QuemSouEuIdentidade('Gênio da lâmpada', 'contos', {
    'humano',
    'historia',
    'poderes',
    'filmes',
    'musica',
  }),
  QuemSouEuIdentidade('Cinderela', 'contos', {
    'humano',
    'historia',
    'filmes',
    'musica',
  }),
  QuemSouEuIdentidade('Branca de Neve', 'contos', {
    'humano',
    'historia',
    'filmes',
    'musica',
    'comida',
  }),
  QuemSouEuIdentidade('Rapunzel', 'contos', {
    'humano',
    'historia',
    'filmes',
    'espada',
  }),
  QuemSouEuIdentidade('Saci-Pererê', 'contos', {
    'humano',
    'historia',
    'poderes',
    'chapeu',
    'noturno',
  }),
  QuemSouEuIdentidade('Curupira', 'contos', {
    'humano',
    'historia',
    'poderes',
    'noturno',
  }),
  QuemSouEuIdentidade('Iara', 'contos', {
    'humano',
    'historia',
    'nado',
    'agua',
    'musica',
    'poderes',
  }),
  QuemSouEuIdentidade('Boto-cor-de-rosa', 'contos', {
    'animal',
    'historia',
    'nado',
    'agua',
    'poderes',
  }),
  QuemSouEuIdentidade('Mula sem cabeça', 'contos', {
    'animal',
    'historia',
    'poderes',
    'noturno',
    'quatroPatas',
  }),
  QuemSouEuIdentidade('Boitatá', 'contos', {
    'animal',
    'historia',
    'poderes',
    'noturno',
    'agua',
  }),
  QuemSouEuIdentidade('Cuca', 'contos', {
    'humano',
    'animal',
    'historia',
    'noturno',
    'poderes',
    'musica',
  }),
  QuemSouEuIdentidade('Homem do saco', 'contos', {
    'humano',
    'historia',
    'noturno',
  }),
  QuemSouEuIdentidade('Fada do dente', 'contos', {
    'humano',
    'historia',
    'poderes',
    'noturno',
    'voo',
    'asas',
  }),
  QuemSouEuIdentidade('Duende', 'contos', {
    'humano',
    'historia',
    'poderes',
    'chapeu',
  }),
  QuemSouEuIdentidade('Troll', 'contos', {
    'humano',
    'historia',
    'maiorCarro',
    'noturno',
  }),
  QuemSouEuIdentidade('Gigante', 'contos', {
    'humano',
    'historia',
    'maiorCarro',
    'filmes',
  }),
  QuemSouEuIdentidade('Anão da floresta', 'contos', {
    'humano',
    'historia',
    'barba',
    'chapeu',
    'espada',
    'musica',
  }),
  QuemSouEuIdentidade('Robin Hood', 'contos', {
    'humano',
    'historia',
    'espada',
    'chapeu',
    'filmes',
    'salva',
  }),
  QuemSouEuIdentidade('Monstro de Frankenstein', 'contos', {
    'humano',
    'historia',
    'filmes',
    'maiorCarro',
    'noturno',
  }),
  QuemSouEuIdentidade('Múmia', 'contos', {
    'humano',
    'historia',
    'filmes',
    'noturno',
    'poderes',
  }),

  // --- Figuras históricas --------------------------------------
  QuemSouEuIdentidade('Albert Einstein', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'oculos',
    'filmes',
  }),
  QuemSouEuIdentidade('Leonardo da Vinci', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'barba',
    'espada',
  }),
  QuemSouEuIdentidade('Santos Dumont', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'voo',
    'chapeu',
  }),
  QuemSouEuIdentidade('Marie Curie', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'espada',
  }),
  QuemSouEuIdentidade('Isaac Newton', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'comida',
  }),
  QuemSouEuIdentidade('Galileu Galilei', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'barba',
    'oculos',
    'espada',
  }),
  QuemSouEuIdentidade('Cleópatra', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'chapeu',
    'filmes',
  }),
  QuemSouEuIdentidade('Júlio César', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'chapeu',
    'espada',
  }),
  QuemSouEuIdentidade('Napoleão Bonaparte', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'chapeu',
    'uniforme',
  }),
  QuemSouEuIdentidade('Joana d\'Arc', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'espada',
    'uniforme',
    'salva',
  }),
  QuemSouEuIdentidade('Dom Pedro I', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'barba',
    'espada',
    'chapeu',
  }),
  QuemSouEuIdentidade('Princesa Isabel', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'chapeu',
  }),
  QuemSouEuIdentidade('Tiradentes', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'barba',
  }),
  QuemSouEuIdentidade('Machado de Assis', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'oculos',
    'barba',
  }),
  QuemSouEuIdentidade('Beethoven', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'musica',
  }),
  QuemSouEuIdentidade('Mozart', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'musica',
    'chapeu',
  }),
  QuemSouEuIdentidade('Bach', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'musica',
    'oculos',
  }),
  QuemSouEuIdentidade('Frida Kahlo', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'filmes',
    'espada',
  }),
  QuemSouEuIdentidade('Van Gogh', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'barba',
    'espada',
    'filmes',
  }),
  QuemSouEuIdentidade('Pelé', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'filmes',
    'uniforme',
  }),
  QuemSouEuIdentidade('Ayrton Senna', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'filmes',
    'uniforme',
    'chapeu',
  }),
  QuemSouEuIdentidade('Carmen Miranda', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'musica',
    'filmes',
    'chapeu',
  }),
  QuemSouEuIdentidade('Chiquinha Gonzaga', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'musica',
    'filmes',
  }),
  QuemSouEuIdentidade('Oscar Niemeyer', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'oculos',
    'espada',
  }),
  QuemSouEuIdentidade('Zumbi dos Palmares', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'espada',
    'salva',
  }),
  QuemSouEuIdentidade('Anita Garibaldi', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'espada',
    'uniforme',
  }),
  QuemSouEuIdentidade('Marechal Rondon', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'uniforme',
    'chapeu',
    'oculos',
  }),
  QuemSouEuIdentidade('Getúlio Vargas', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'chapeu',
    'oculos',
  }),
  QuemSouEuIdentidade('Juscelino Kubitschek', 'historicas', {
    'humano',
    'verdade',
    'historia',
    'filmes',
  }),

  // --- Objetos e comidas ---------------------------------------
  QuemSouEuIdentidade('Avião', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'asas',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Helicóptero', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'maiorCarro',
    'salva',
  }),
  QuemSouEuIdentidade('Foguete', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'maiorCarro',
    'filmes',
  }),
  QuemSouEuIdentidade('Balão de ar quente', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Pipa', 'objetos', {'objeto', 'verdade', 'voo'}),
  QuemSouEuIdentidade('Drone', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'filmes',
  }),
  QuemSouEuIdentidade('Navio', 'objetos', {
    'objeto',
    'verdade',
    'agua',
    'nado',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Submarino', 'objetos', {
    'objeto',
    'verdade',
    'agua',
    'nado',
    'maiorCarro',
    'noturno',
  }),
  QuemSouEuIdentidade('Barco a vela', 'objetos', {
    'objeto',
    'verdade',
    'agua',
    'nado',
  }),
  QuemSouEuIdentidade('Boia salva-vidas', 'objetos', {
    'objeto',
    'verdade',
    'agua',
    'nado',
    'salva',
  }),
  QuemSouEuIdentidade('Trem', 'objetos', {
    'objeto',
    'verdade',
    'maiorCarro',
    'filmes',
  }),
  QuemSouEuIdentidade('Ônibus', 'objetos', {'objeto', 'verdade', 'maiorCarro'}),
  QuemSouEuIdentidade('Bicicleta', 'objetos', {'objeto', 'verdade'}),
  QuemSouEuIdentidade('Violão', 'objetos', {'objeto', 'verdade', 'musica'}),
  QuemSouEuIdentidade('Piano', 'objetos', {
    'objeto',
    'verdade',
    'musica',
    'filmes',
  }),
  QuemSouEuIdentidade('Tambor', 'objetos', {
    'objeto',
    'verdade',
    'musica',
    'espada',
  }),
  QuemSouEuIdentidade('Flauta', 'objetos', {
    'objeto',
    'verdade',
    'musica',
    'historia',
  }),
  QuemSouEuIdentidade('Robô', 'objetos', {
    'objeto',
    'verdade',
    'filmes',
    'poderes',
  }),
  QuemSouEuIdentidade('Celular', 'objetos', {
    'objeto',
    'verdade',
    'filmes',
    'noturno',
  }),
  QuemSouEuIdentidade('Geladeira', 'objetos', {'objeto', 'verdade', 'comida'}),
  QuemSouEuIdentidade('Liquidificador', 'objetos', {
    'objeto',
    'verdade',
    'comida',
    'espada',
  }),
  QuemSouEuIdentidade('Martelo', 'objetos', {'objeto', 'verdade', 'espada'}),
  QuemSouEuIdentidade('Tesoura', 'objetos', {
    'objeto',
    'verdade',
    'espada',
    'filmes',
  }),
  QuemSouEuIdentidade('Vassoura', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'historia',
  }),
  QuemSouEuIdentidade('Lanterna', 'objetos', {'objeto', 'verdade', 'noturno'}),
  QuemSouEuIdentidade('Vela', 'objetos', {
    'objeto',
    'verdade',
    'noturno',
    'historia',
  }),
  QuemSouEuIdentidade('Despertador', 'objetos', {
    'objeto',
    'verdade',
    'noturno',
    'musica',
  }),
  QuemSouEuIdentidade('Guarda-chuva', 'objetos', {'objeto', 'verdade', 'agua'}),
  QuemSouEuIdentidade('Óculos de sol', 'objetos', {
    'objeto',
    'verdade',
    'oculos',
  }),
  QuemSouEuIdentidade('Chapéu', 'objetos', {'objeto', 'verdade', 'chapeu'}),
  QuemSouEuIdentidade('Coroa', 'objetos', {
    'objeto',
    'verdade',
    'chapeu',
    'historia',
  }),
  QuemSouEuIdentidade('Espada', 'objetos', {
    'objeto',
    'verdade',
    'espada',
    'historia',
  }),
  QuemSouEuIdentidade('Varinha mágica', 'objetos', {
    'objeto',
    'verdade',
    'poderes',
    'historia',
  }),
  QuemSouEuIdentidade('Tapete voador', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'poderes',
    'historia',
  }),
  QuemSouEuIdentidade('Lâmpada mágica', 'objetos', {
    'objeto',
    'verdade',
    'poderes',
    'historia',
    'filmes',
  }),
  QuemSouEuIdentidade('Extintor de incêndio', 'objetos', {
    'objeto',
    'verdade',
    'salva',
  }),
  QuemSouEuIdentidade('Paraquedas', 'objetos', {
    'objeto',
    'verdade',
    'voo',
    'salva',
  }),
  QuemSouEuIdentidade('Livro', 'objetos', {'objeto', 'verdade', 'historia'}),
  QuemSouEuIdentidade('Mapa do tesouro', 'objetos', {
    'objeto',
    'verdade',
    'historia',
    'filmes',
  }),
  QuemSouEuIdentidade('Telescópio', 'objetos', {
    'objeto',
    'verdade',
    'noturno',
    'espada',
  }),
  QuemSouEuIdentidade('Microscópio', 'objetos', {
    'objeto',
    'verdade',
    'espada',
    'oculos',
  }),
  QuemSouEuIdentidade('Pizza', 'objetos', {
    'objeto',
    'verdade',
    'comivel',
    'filmes',
  }),
  QuemSouEuIdentidade('Brigadeiro', 'objetos', {
    'objeto',
    'verdade',
    'comivel',
    'historia',
  }),
  QuemSouEuIdentidade('Sorvete', 'objetos', {
    'objeto',
    'verdade',
    'comivel',
    'agua',
  }),
  QuemSouEuIdentidade('Bolo de aniversário', 'objetos', {
    'objeto',
    'verdade',
    'comivel',
    'historia',
    'musica',
  }),
  QuemSouEuIdentidade('Espetinho', 'objetos', {
    'objeto',
    'verdade',
    'comivel',
    'espada',
  }),

  // --- Natureza ------------------------------------------------
  QuemSouEuIdentidade('Sol', 'natureza', {'verdade', 'maiorCarro'}),
  QuemSouEuIdentidade('Lua', 'natureza', {'verdade', 'noturno', 'maiorCarro'}),
  QuemSouEuIdentidade('Estrela', 'natureza', {
    'verdade',
    'noturno',
    'maiorCarro',
    'filmes',
  }),
  QuemSouEuIdentidade('Nuvem', 'natureza', {'verdade', 'voo', 'agua'}),
  QuemSouEuIdentidade('Chuva', 'natureza', {'verdade', 'agua'}),
  QuemSouEuIdentidade('Neve', 'natureza', {'verdade', 'agua', 'filmes'}),
  QuemSouEuIdentidade('Arco-íris', 'natureza', {'verdade', 'poderes', 'agua'}),
  QuemSouEuIdentidade('Montanha', 'natureza', {
    'verdade',
    'maiorCarro',
    'historia',
  }),
  QuemSouEuIdentidade('Vulcão', 'natureza', {
    'verdade',
    'maiorCarro',
    'poderes',
  }),
  QuemSouEuIdentidade('Rio', 'natureza', {'verdade', 'agua', 'nado'}),
  QuemSouEuIdentidade('Mar', 'natureza', {
    'verdade',
    'agua',
    'nado',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Árvore', 'natureza', {'verdade', 'vivo'}),
  QuemSouEuIdentidade('Flor', 'natureza', {'verdade', 'vivo', 'filmes'}),
  QuemSouEuIdentidade('Cacto', 'natureza', {'verdade', 'vivo', 'espada'}),
  QuemSouEuIdentidade('Girassol', 'natureza', {'verdade', 'vivo', 'historia'}),
  QuemSouEuIdentidade('Palmeira', 'natureza', {'verdade', 'vivo', 'agua'}),
  QuemSouEuIdentidade('Cogumelo', 'natureza', {
    'verdade',
    'vivo',
    'filmes',
    'historia',
  }),
  QuemSouEuIdentidade('Ilha', 'natureza', {
    'verdade',
    'agua',
    'maiorCarro',
    'filmes',
  }),
  QuemSouEuIdentidade('Deserto', 'natureza', {
    'verdade',
    'maiorCarro',
    'filmes',
  }),
  QuemSouEuIdentidade('Floresta', 'natureza', {
    'verdade',
    'vivo',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Vento', 'natureza', {'verdade', 'voo', 'poderes'}),
  QuemSouEuIdentidade('Raio', 'natureza', {'verdade', 'poderes', 'noturno'}),
  QuemSouEuIdentidade('Aurora boreal', 'natureza', {
    'verdade',
    'noturno',
    'poderes',
    'filmes',
  }),
  QuemSouEuIdentidade('Cometa', 'natureza', {
    'verdade',
    'voo',
    'noturno',
    'maiorCarro',
  }),
  QuemSouEuIdentidade('Planeta Terra', 'natureza', {
    'verdade',
    'maiorCarro',
    'agua',
  }),
];

/// Identidades do banco nas categorias ligadas. Lista vazia =
/// nenhuma do banco (partida só com identidades da turma).
List<QuemSouEuIdentidade> quemSouEuIdentidadesDasCategorias(
  List<String> categorias,
) {
  if (categorias.isEmpty) return const [];
  final ligadas = categorias.toSet();
  return [
    for (final identidade in quemSouEuIdentidades)
      if (ligadas.contains(identidade.categoria)) identidade,
  ];
}
