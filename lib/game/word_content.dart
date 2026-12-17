/// Palavras e pistas compartilhadas entre a forca solo e a cooperativa.
library;

class WordPuzzle {
  const WordPuzzle(this.word, this.hint, this.category);
  final String word, hint, category;
}

const wordBank = [
  WordPuzzle('FAROL', 'Torre com luz que orienta embarcações.', 'LUGARES'),
  WordPuzzle('MOSAICO', 'Imagem formada por pequenas peças.', 'ARTE'),
  WordPuzzle('BOSQUE', 'Área com muitas árvores.', 'NATUREZA'),
  WordPuzzle('ORBITA', 'Trajeto de um corpo ao redor de outro.', 'CIÊNCIA'),
  WordPuzzle('TEATRO', 'Lugar de palco, atores e plateia.', 'CULTURA'),
  WordPuzzle('BRONZE', 'Liga metálica de cobre e estanho.', 'MATERIAIS'),
  WordPuzzle('PIRATA', 'Navegador que atacava embarcações.', 'HISTÓRIA'),
  WordPuzzle('NEBULA', 'Nuvem de gás e poeira no espaço.', 'ASTRONOMIA'),
  WordPuzzle(
    'INTERESTELAR',
    'Filme de ficção científica sobre uma viagem através de um buraco de minhoca.',
    'CINEMA',
  ),
  WordPuzzle(
    'GLADIADOR',
    'Épico histórico ambientado no Império Romano.',
    'CINEMA',
  ),
  WordPuzzle(
    'CASABLANCA',
    'Clássico do cinema ambientado durante a Segunda Guerra Mundial.',
    'CINEMA',
  ),
  WordPuzzle(
    'MATRIX',
    'Filme em que a realidade cotidiana é uma simulação.',
    'CINEMA',
  ),
  WordPuzzle(
    'METAMORFOSE',
    'Romance de Franz Kafka em que Gregor Samsa acorda transformado.',
    'LITERATURA',
  ),
  WordPuzzle(
    'QUIXOTE',
    'Cavaleiro criado por Miguel de Cervantes.',
    'LITERATURA',
  ),
  WordPuzzle(
    'ODISSEIA',
    'Poema épico sobre o retorno de Ulisses para casa.',
    'LITERATURA',
  ),
  WordPuzzle(
    'CAPITU',
    'Personagem de olhos de ressaca em Dom Casmurro.',
    'LITERATURA',
  ),
  WordPuzzle(
    'RENASCIMENTO',
    'Movimento cultural europeu que valorizou a arte e a ciência clássicas.',
    'HISTÓRIA',
  ),
  WordPuzzle(
    'CONSTANTINOPLA',
    'Antigo nome da cidade que hoje é Istambul.',
    'HISTÓRIA',
  ),
  WordPuzzle(
    'MESOPOTAMIA',
    'Região histórica situada entre os rios Tigre e Eufrates.',
    'HISTÓRIA',
  ),
  WordPuzzle(
    'INDEPENDENCIA',
    'Condição política de um país que deixa de ser colônia.',
    'HISTÓRIA',
  ),
  WordPuzzle(
    'FOTOSSINTESE',
    'Processo pelo qual plantas convertem energia luminosa em energia química.',
    'CIÊNCIA',
  ),
  WordPuzzle(
    'MITOCONDRIA',
    'Organela celular associada à produção de ATP.',
    'CIÊNCIA',
  ),
  WordPuzzle(
    'GRAVITACAO',
    'Interação responsável pela atração entre corpos com massa.',
    'CIÊNCIA',
  ),
  WordPuzzle(
    'ELETROMAGNETISMO',
    'Área da física que estuda a relação entre eletricidade e magnetismo.',
    'CIÊNCIA',
  ),
  WordPuzzle(
    'ARQUIPELAGO',
    'Conjunto de ilhas próximas umas das outras.',
    'GEOGRAFIA',
  ),
  WordPuzzle(
    'CORDILHEIRA',
    'Conjunto extenso de montanhas ligadas entre si.',
    'GEOGRAFIA',
  ),
  WordPuzzle(
    'MEDITERRANEO',
    'Mar localizado entre a Europa, a África e a Ásia.',
    'GEOGRAFIA',
  ),
  WordPuzzle(
    'ANTARTIDA',
    'Continente que abriga o Polo Sul geográfico.',
    'GEOGRAFIA',
  ),
  WordPuzzle(
    'ORNITORRINCO',
    'Mamífero australiano que põe ovos e possui bico semelhante ao de pato.',
    'NATUREZA',
  ),
  WordPuzzle(
    'BIODIVERSIDADE',
    'Variedade de formas de vida em uma região ou no planeta.',
    'NATUREZA',
  ),
  WordPuzzle(
    'BORBOLETA',
    'Inseto que passa pelas fases de lagarta e crisálida.',
    'NATUREZA',
  ),
  WordPuzzle(
    'IMPRESSIONISMO',
    'Movimento artístico associado a Monet e às pinturas de luz e cor.',
    'CULTURA',
  ),
  WordPuzzle(
    'ESCULTURA',
    'Arte de criar formas tridimensionais em materiais diversos.',
    'CULTURA',
  ),
  WordPuzzle(
    'CRIPTOGRAFIA',
    'Técnica de proteger informações por meio de códigos.',
    'TECNOLOGIA',
  ),
  WordPuzzle(
    'ALGORITMO',
    'Sequência de passos para resolver um problema.',
    'TECNOLOGIA',
  ),
  WordPuzzle(
    'PROGRAMACAO',
    'Atividade de escrever instruções para computadores.',
    'TECNOLOGIA',
  ),
  WordPuzzle(
    'INTEROPERABILIDADE',
    'Capacidade de sistemas diferentes trocarem dados e funcionarem juntos.',
    'TECNOLOGIA',
  ),
  WordPuzzle(
    'MINOTAURO',
    'Criatura mitológica com corpo humano e cabeça de touro.',
    'MITOLOGIA',
  ),
  WordPuzzle(
    'PERSEFONE',
    'Figura da mitologia grega ligada ao mundo dos mortos e às estações.',
    'MITOLOGIA',
  ),
  WordPuzzle(
    'HERCULES',
    'Herói grego conhecido por realizar doze trabalhos.',
    'MITOLOGIA',
  ),
  WordPuzzle(
    'ODIN',
    'Principal deus associado à sabedoria na mitologia nórdica.',
    'MITOLOGIA',
  ),
  // Palavras mais leves e cotidianas: a forca cooperativa sorteia só
  // palavras de 5 a 12 letras, então o banco precisa de opções
  // acessíveis para a turma inteira, não só termos difíceis.
  WordPuzzle('PIPOCA', 'Milho estourado que acompanha um bom filme.', 'COMIDA'),
  WordPuzzle(
    'VIOLAO',
    'Instrumento de cordas tocado com os dedos ou palheta.',
    'MÚSICA',
  ),
  WordPuzzle(
    'CACHOEIRA',
    'Queda de água natural, ótima para um banho gelado.',
    'NATUREZA',
  ),
  WordPuzzle(
    'BICICLETA',
    'Tem duas rodas, pedais e dispensa combustível.',
    'TRANSPORTE',
  ),
  WordPuzzle(
    'GIRASSOL',
    'Flor amarela que acompanha o movimento do sol.',
    'NATUREZA',
  ),
  WordPuzzle(
    'TARTARUGA',
    'Animal de casco duro e passo bem tranquilo.',
    'ANIMAIS',
  ),
  WordPuzzle(
    'CHOCOLATE',
    'Doce feito a partir do cacau, sucesso em qualquer festa.',
    'COMIDA',
  ),
  WordPuzzle('AQUARIO', 'Caixa de vidro onde peixes moram e nadam.', 'ANIMAIS'),
  WordPuzzle(
    'BIBLIOTECA',
    'Lugar silencioso cheio de estantes e histórias.',
    'LUGARES',
  ),
  WordPuzzle(
    'FOGUETE',
    'Veículo que leva astronautas para fora da Terra.',
    'CIÊNCIA',
  ),
  WordPuzzle(
    'PINGUIM',
    'Ave que não voa, nada muito bem e vive no frio.',
    'ANIMAIS',
  ),
  WordPuzzle(
    'CARNAVAL',
    'Festa brasileira de fantasias, samba e confete.',
    'CULTURA',
  ),
  WordPuzzle(
    'ABACAXI',
    'Fruta tropical de coroa espetada e polpa amarela.',
    'COMIDA',
  ),
  WordPuzzle(
    'TELEFONE',
    'Aparelho que encurtou a distância entre as pessoas.',
    'TECNOLOGIA',
  ),
  WordPuzzle(
    'MONTANHA',
    'Elevação natural bem alta, desafio de escaladores.',
    'GEOGRAFIA',
  ),
  WordPuzzle(
    'RELAMPAGO',
    'Clarão rápido no céu durante uma tempestade.',
    'NATUREZA',
  ),
  WordPuzzle('SANFONA', 'Instrumento de fole, estrela do forró.', 'MÚSICA'),
  WordPuzzle(
    'BRIGADEIRO',
    'Docinho brasileiro de chocolate enrolado em granulado.',
    'COMIDA',
  ),
  WordPuzzle('ESQUELETO', 'Conjunto de ossos que sustenta o corpo.', 'CIÊNCIA'),
  WordPuzzle(
    'FUTEBOL',
    'Esporte em que onze de cada lado disputam uma bola.',
    'ESPORTE',
  ),
  WordPuzzle(
    'MARACUJA',
    'Fruta azedinha famosa pelo suco que acalma.',
    'COMIDA',
  ),
  WordPuzzle('XADREZ', 'Jogo de tabuleiro com rei, rainha e cavalos.', 'JOGOS'),
  WordPuzzle('PIJAMA', 'Roupa confortável feita para dormir.', 'COTIDIANO'),
  WordPuzzle(
    'LANTERNA',
    'Fonte de luz portátil para enxergar no escuro.',
    'COTIDIANO',
  ),
  WordPuzzle(
    'CANGURU',
    'Animal australiano que salta e carrega o filhote na bolsa.',
    'ANIMAIS',
  ),
  WordPuzzle(
    'ORQUESTRA',
    'Grande conjunto de músicos regido por um maestro.',
    'MÚSICA',
  ),
  WordPuzzle(
    'PIRAMIDE',
    'Construção monumental de base quadrada no Egito.',
    'HISTÓRIA',
  ),
  WordPuzzle(
    'SORVETE',
    'Sobremesa gelada servida na casquinha ou no potinho.',
    'COMIDA',
  ),
];
