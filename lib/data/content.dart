/// Conteúdo procedural do jogo: listas grandes combinadas a cada partida
/// para o jogo nunca repetir a mesma história.
library;

/// Personagem sorteável: nome e se usa o retrato da dama (true) ou do
/// cavalheiro (false).
class CharacterSeed {
  const CharacterSeed(this.name, this.female);
  final String name;
  final bool female;
}

const characters = <CharacterSeed>[
  CharacterSeed('Condessa Valentina', true),
  CharacterSeed('Barão Otávio', false),
  CharacterSeed('Madame Celeste', true),
  CharacterSeed('Dr. Aurélio Prado', false),
  CharacterSeed('Senhorita Beatriz', true),
  CharacterSeed('Coronel Baltazar', false),
  CharacterSeed('Viúva Hermínia', true),
  CharacterSeed('Professor Eusébio', false),
  CharacterSeed('Dona Lúcia Ferraz', true),
  CharacterSeed('Capitão Rodrigo', false),
  CharacterSeed('Madame Odete', true),
  CharacterSeed('Juiz Serafim', false),
  CharacterSeed('Senhorita Clara', true),
  CharacterSeed('Conde Maximiliano', false),
  CharacterSeed('Dona Amélia', true),
  CharacterSeed('Padre Anselmo', false),
  CharacterSeed('Madame Violeta', true),
  CharacterSeed('Engenheiro Túlio', false),
  CharacterSeed('Senhorita Rosa', true),
  CharacterSeed('Duque Fernando', false),
  CharacterSeed('Dona Marta Vieira', true),
  CharacterSeed('Poeta Leandro', false),
  CharacterSeed('Madame Sofia', true),
  CharacterSeed('Banqueiro Horácio', false),
  CharacterSeed('Senhorita Alice', true),
  CharacterSeed('General Cássio', false),
  CharacterSeed('Dona Elvira', true),
  CharacterSeed('Inventor Nicolau', false),
  CharacterSeed('Madame Helena', true),
  CharacterSeed('Advogado Plínio', false),
  CharacterSeed('Senhorita Júlia', true),
  CharacterSeed('Marquês Eduardo', false),
  CharacterSeed('Dona Cecília', true),
  CharacterSeed('Maestro Vicente', false),
  CharacterSeed('Madame Aurora', true),
  CharacterSeed('Cronista Baltazar Filho', false),
];

const professions = <String>[
  'colecionador de antiguidades',
  'restaurador de quadros',
  'joalheiro da corte',
  'arquivista da família',
  'chef de cozinha renomado',
  'jardineiro-chefe',
  'bibliotecário',
  'relojoeiro',
  'negociante de vinhos',
  'pianista de salão',
  'cartógrafo',
  'botânico',
  'ourives',
  'leiloeiro',
  'governanta antiga',
  'motorista da família',
  'fotógrafo de retratos',
  'professor de esgrima',
  'astrônomo amador',
  'negociante de tecidos',
  'encadernador de livros raros',
  'perfumista',
  'caçador de tesouros aposentado',
  'tabelião',
  'médico da família',
  'arquiteto',
  'negociante de especiarias',
  'afinador de pianos',
  'criador de cavalos',
  'historiador',
];

const secrets = <String>[
  'deve uma fortuna em jogos de cartas',
  'esconde cartas de amor antigas na biblioteca',
  'coleciona chaves que não abrem nada',
  'finge conhecer vinhos, mas não distingue nenhum',
  'já foi expulso de três bailes por dançar mal',
  'guarda um mapa do tesouro desenhado à mão',
  'tem medo de escuro desde criança',
  'escreve poemas ruins assinados com pseudônimo',
  'comeu o bolo inteiro da festa passada',
  'deve favores a metade da cidade',
  'coleciona miniaturas de navios',
  'já se perdeu dentro da própria casa',
  'guarda um diário com fofocas de todos os convidados',
  'fala sozinho com os quadros da parede',
  'escondeu um gato no quarto de hóspedes',
  'apostou no cavalo errado três vezes seguidas',
  'tem uma coleção secreta de leques',
  'já trocou os nomes dos convidados num jantar inteiro',
  'guarda moedas antigas dentro de um livro oco',
  'sonha em fugir para o mar',
  'coleciona sinos de igrejas distantes',
  'já dormiu durante uma ópera famosa',
  'esconde doces nos bolsos do casaco',
  'tem um primo que se parece exatamente com ele',
  'já vendeu um quadro falso sem saber',
  'guarda uma chave dourada que nunca usou',
  'coleciona receitas de família rivais',
  'já foi confundido com o mordomo duas vezes',
  'tem pavor de trovões',
  'esconde um violino desafinado no sótão',
];

const motives = <String>[
  'precisava pagar uma dívida antiga',
  'queria o objeto para sua coleção',
  'tinha uma rixa antiga com o dono da mansão',
  'prometeu o objeto a um comprador misterioso',
  'queria provar que o sistema de segurança era falho',
  'estava sendo chantageado',
  'queria financiar uma viagem para longe',
  'acreditava que o objeto pertencia à sua família',
  'queria impressionar alguém no baile',
  'precisava do dinheiro para salvar seu negócio',
  'tinha ciúmes do dono da mansão',
  'queria trocar o objeto por um segredo',
  'apostou que conseguiria roubá-lo',
  'queria se vingar de uma humilhação antiga',
  'sonhava com o objeto desde criança',
  'devia um favor perigoso',
  'queria doar o objeto anonimamente',
  'acreditava numa lenda sobre o objeto',
  'queria impedir que o objeto fosse vendido',
  'precisava esconder um erro do passado',
  'queria começar uma vida nova em outra cidade',
  'tinha uma dívida de honra',
  'queria proteger alguém da família',
  'foi desafiado por um rival',
];

const stolenObjects = <String>[
  'o cálice de ouro da família',
  'o colar de esmeraldas da condessa',
  'a chave dourada do cofre',
  'o relógio de bolso do barão',
  'a coroa de pérolas',
  'o anel de rubi ancestral',
  'a caixa de música de marfim',
  'o cálice de cristal lapidado',
  'a adaga cerimonial de prata',
  'o broche de diamantes',
  'a estatueta de jade',
  'o medalhão com o retrato secreto',
  'a taça dos fundadores',
  'o leque bordado a ouro',
  'a bússola do capitão',
  'o sinete da família',
  'a tiara de safiras',
  'o grimório encadernado em couro',
  'a flauta de ébano',
  'o espelho de mão dourado',
  'a garrafa do vinho mais antigo da adega',
  'o mapa original da mansão',
  'a partitura manuscrita do maestro',
  'a moeda de ouro dos fundadores',
];

const scenarios = <String>[
  'Baile de máscaras na mansão',
  'Jantar de gala sob tempestade',
  'Aniversário da condessa',
  'Leilão beneficente de antiguidades',
  'Noite de ópera particular',
  'Festa de inauguração da nova ala',
  'Reunião de família após anos',
  'Sarau de poesia e vinho',
];

/// Cômodos da mansão: nome e posição (x, y em 0..1) para desenhar o mapa.
class RoomSeed {
  const RoomSeed(this.name, this.x, this.y);
  final String name;
  final double x;
  final double y;
}

const rooms = <RoomSeed>[
  RoomSeed('Hall de Entrada', 0.50, 0.88),
  RoomSeed('Salão de Baile', 0.22, 0.66),
  RoomSeed('Biblioteca', 0.78, 0.66),
  RoomSeed('Sala de Jantar', 0.50, 0.62),
  RoomSeed('Cozinha', 0.18, 0.40),
  RoomSeed('Escritório', 0.82, 0.40),
  RoomSeed('Quarto de Hóspedes', 0.30, 0.18),
  RoomSeed('Capela', 0.70, 0.18),
  RoomSeed('Adega', 0.50, 0.38),
  RoomSeed('Jardim', 0.50, 0.06),
];

/// Ligações iniciais entre cômodos (índices em [rooms]).
const roomLinks = <List<int>>[
  [0, 1], [0, 3], [0, 2],
  [1, 3], [1, 4],
  [2, 3], [2, 5],
  [3, 8],
  [4, 8], [4, 6],
  [5, 8], [5, 7],
  [6, 9], [7, 9],
  [6, 7],
];

const interrogationQuestions = <String>[
  'Onde você estava na última noite?',
  'Você viu alguém perto do local do roubo?',
  'Você conhece bem os cômodos da mansão?',
  'Alguém pode confirmar onde você estava?',
  'Você ouviu algum barulho estranho à noite?',
  'Você tinha algum motivo para querer o objeto roubado?',
  'Em quem você mais desconfia aqui?',
  'Você notou algo fora do lugar na mansão?',
  'Você já esteve na adega esta noite?',
  'Você conhece as passagens da mansão?',
  'Quem você viu acordado durante a noite?',
  'Você guarda algum segredo dos outros convidados?',
  'Você tocou em alguma coisa valiosa hoje?',
  'Por que você veio a esta festa?',
  'Você viu o mordomo durante a noite?',
  'O que você estava fazendo quando as luzes falharam?',
];

/// Fragmentos verdadeiros que a testemunha pode receber; {comodo} e
/// {objeto} são substituídos pela verdade do jogo.
const witnessFragments = <String>[
  'Você ouviu passos apressados vindos de {comodo}.',
  'Um perfume forte pairava perto de {comodo}.',
  'Você viu uma sombra esguia sair de {comodo}.',
  'Um tilintar metálico veio da direção de {comodo}.',
  'Você encontrou um fio de tecido preso na porta de {comodo}.',
  'Alguém sussurrou sobre {objeto} atrás da cortina.',
  'Você notou pegadas de lama perto de {comodo}.',
  'Um relógio bateu fora de hora enquanto você passava por {comodo}.',
];
