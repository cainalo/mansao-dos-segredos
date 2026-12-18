/// Banco de palavras da **Mímica**: só coisa atuável com o corpo,
/// sem falar — nada de conceito abstrato impossível.
///
/// Cada palavra tem categoria, dificuldade (1 fácil, 2 média,
/// 3 difícil), um ícone de uma lista fechada de nomes simples
/// (a tela mapeia nome → `IconData`, com fallback) e 2–3 pistas
/// visuais curtas e específicas: são os gestos que o bot do modo
/// solo "faz" em sequência para o humano adivinhar, e servem de
/// inspiração para quem atua de verdade.
library;

/// Uma palavra atuável da Mímica.
class MimicaPalavra {
  const MimicaPalavra(
    this.palavra,
    this.categoria,
    this.dificuldade,
    this.icone,
    this.pistas,
  );

  final String palavra;

  /// Id da categoria (ver [mimicaCategorias]).
  final String categoria;

  /// 1 fácil, 2 média, 3 difícil.
  final int dificuldade;

  /// Nome simples de ícone Material (lista fechada; a tela mapeia).
  final String icone;

  /// Gestos curtos e específicos, em ordem de revelação no solo.
  final List<String> pistas;

  Map<String, Object?> toJson() => {
    'palavra': palavra,
    'categoria': categoria,
    'dificuldade': dificuldade,
    'icone': icone,
    'pistas': pistas,
  };

  factory MimicaPalavra.fromJson(Map<String, Object?> json) => MimicaPalavra(
    json['palavra'] is String ? json['palavra'] as String : '',
    json['categoria'] is String ? json['categoria'] as String : 'acoes',
    json['dificuldade'] is num ? (json['dificuldade'] as num).round() : 2,
    json['icone'] is String ? json['icone'] as String : 'emoji_people',
    json['pistas'] is List
        ? [
            for (final pista in json['pistas'] as List)
              if (pista is String) pista,
          ]
        : const [],
  );
}

/// Categoria de palavras da Mímica.
class MimicaCategoria {
  const MimicaCategoria(this.id, this.nome, this.icone, this.descricao);

  final String id;
  final String nome;
  final String icone;
  final String descricao;
}

/// As 8 categorias do jogo.
const List<MimicaCategoria> mimicaCategorias = [
  MimicaCategoria(
    'animais',
    'Animais',
    'pets',
    'Bichos de quatro patas, asas e barbatanas',
  ),
  MimicaCategoria(
    'profissoes',
    'Profissões',
    'work',
    'Quem trabalha com o quê',
  ),
  MimicaCategoria(
    'acoes',
    'Ações',
    'directions_run',
    'Coisas que a gente faz todo dia',
  ),
  MimicaCategoria('objetos', 'Objetos', 'chair', 'Coisas da casa e da rua'),
  MimicaCategoria(
    'esportes',
    'Esportes',
    'sports_soccer',
    'Jogo, corrida e medalha',
  ),
  MimicaCategoria('comidas', 'Comidas', 'restaurant', 'Para dar água na boca'),
  MimicaCategoria('lugares', 'Lugares', 'beach_access', 'Onde a cena acontece'),
  MimicaCategoria(
    'personagens',
    'Personagens',
    'theater_comedy',
    'Figuras que todo mundo conhece',
  ),
];

String mimicaCategoriaNome(String id) {
  for (final categoria in mimicaCategorias) {
    if (categoria.id == id) return categoria.nome;
  }
  return id;
}

bool mimicaCategoriaValida(String id) =>
    mimicaCategorias.any((c) => c.id == id);

/// O banco completo: 320 palavras (40 por categoria).
const List<MimicaPalavra> mimicaPalavras = [
  // ---------------------------------------------------------- Animais
  MimicaPalavra('Cachorro', 'animais', 1, 'pets', [
    'De quatro, abanando um rabo imaginário',
    'Latindo sem som e cavando o chão com as patas',
  ]),
  MimicaPalavra('Gato', 'animais', 1, 'pets', [
    'Lambendo a própria pata e passando no rosto',
    'Arqueando as costas e eriçando o pelo',
  ]),
  MimicaPalavra('Elefante', 'animais', 1, 'pets', [
    'Braço virando tromba, balançando devagar',
    'Pisando pesado e abanando orelhas enormes',
  ]),
  MimicaPalavra('Macaco', 'animais', 1, 'pets', [
    'Coçando a cabeça e as axilas',
    'Descascando uma banana imaginária e pulando',
  ]),
  MimicaPalavra('Cavalo', 'animais', 1, 'pets', [
    'Galopando no lugar segurando rédeas',
    'Relinchando e batendo o casco no chão',
  ]),
  MimicaPalavra('Pato', 'animais', 1, 'pets', [
    'Andando balançando o quadril de um lado pro outro',
    'Bico abrindo e fechando, nadando em fila',
  ]),
  MimicaPalavra('Sapo', 'animais', 1, 'pets', [
    'Agachado, pulando com as pernas abertas',
    'Bochechas inflando como um papo',
  ]),
  MimicaPalavra('Peixe', 'animais', 1, 'pool', [
    'Mãos juntas nadando em zigue-zague',
    'Boca abrindo e fechando fazendo bolhas',
  ]),
  MimicaPalavra('Borboleta', 'animais', 1, 'pets', [
    'Braços abrindo e fechando como asas',
    'Voando leve de flor em flor',
  ]),
  MimicaPalavra('Leão', 'animais', 1, 'pets', [
    'Mãos em garra e juba enorme em volta da cabeça',
    'Rugindo com o peito estufado',
  ]),
  MimicaPalavra('Galinha', 'animais', 1, 'pets', [
    'Braços dobrados batendo como asinhas',
    'Bicando o chão e ciscando com o pé',
  ]),
  MimicaPalavra('Vaca', 'animais', 1, 'pets', [
    'Mastigando devagar, de lado, sem parar',
    'Chifres com os dedos e ordenhando',
  ]),
  MimicaPalavra('Porco', 'animais', 1, 'pets', [
    'Nariz virando focinho, fuçando o chão',
    'Rolando na lama imaginária, feliz',
  ]),
  MimicaPalavra('Coelho', 'animais', 1, 'pets', [
    'Orelhas compridas com os braços pra cima',
    'Pulinhos curtos roendo uma cenoura',
  ]),
  MimicaPalavra('Urso', 'animais', 1, 'pets', [
    'Andando pesado com garras pra frente',
    'Abraçando uma árvore e coçando as costas nela',
  ]),
  MimicaPalavra('Pinguim', 'animais', 1, 'pets', [
    'Braços colados no corpo, andando balançando',
    'Escorregando de barriga no gelo',
  ]),
  MimicaPalavra('Canguru', 'animais', 2, 'pets', [
    'Pulando com as mãos curtinhas no peito',
    'Um filhote espiando da bolsa da barriga',
  ]),
  MimicaPalavra('Girafa', 'animais', 2, 'pets', [
    'Pescoço bem esticado alcançando folhas altas',
    'Mastigando folhas lá no topo da árvore',
  ]),
  MimicaPalavra('Tartaruga', 'animais', 2, 'pets', [
    'Andando lentíssimo com uma casca nas costas',
    'Encolhendo a cabeça pra dentro do casco',
  ]),
  MimicaPalavra('Coruja', 'animais', 2, 'pets', [
    'Olhos arregalados girando a cabeça inteira',
    'Asas dobradas, imóvel no galho',
  ]),
  MimicaPalavra('Abelha', 'animais', 2, 'pets', [
    'Voando em zigue-zague fazendo zumbido com a boca fechada',
    'Pousando na flor e mostrando o ferrão',
  ]),
  MimicaPalavra('Aranha', 'animais', 2, 'pets', [
    'Oito pernas se mexendo, descendo por um fio',
    'Tecendo uma teia no ar com as mãos',
  ]),
  MimicaPalavra('Caranguejo', 'animais', 2, 'pool', [
    'Andando de lado com garras abrindo e fechando',
    'Olhos saltados mexendo pra todo lado',
  ]),
  MimicaPalavra('Polvo', 'animais', 2, 'pool', [
    'Oito braços ondulando ao mesmo tempo',
    'Soltando tinta e fugindo de costas',
  ]),
  MimicaPalavra('Tubarão', 'animais', 2, 'pool', [
    'Barbatana cortando a água, nadando em círculo',
    'Boca enorme cheia de dentes abrindo devagar',
  ]),
  MimicaPalavra('Golfinho', 'animais', 2, 'pool', [
    'Saltando em arco e mergulhando de novo',
    'Equilibrando uma bola no focinho',
  ]),
  MimicaPalavra('Morcego', 'animais', 2, 'pets', [
    'Pendurado de cabeça pra baixo, asas enroladas',
    'Voando errático na noite, desviando de tudo',
  ]),
  MimicaPalavra('Esquilo', 'animais', 2, 'pets', [
    'Guardando nozes nas bochechas estufadas',
    'Subindo correndo num tronco e parando de repente',
  ]),
  MimicaPalavra('Formiga', 'animais', 2, 'pets', [
    'Carregando uma folha dez vezes maior que o corpo',
    'Andando em fila, antenas mexendo',
  ]),
  MimicaPalavra('Camaleão', 'animais', 3, 'pets', [
    'Olhos girando cada um pra um lado',
    'Língua comprida disparando pra pegar o inseto',
    'Mudando de cor encostando em cada lugar',
  ]),
  MimicaPalavra('Preguiça', 'animais', 3, 'pets', [
    'Pendurada de cabeça pra baixo, quase imóvel',
    'Um braço se mexendo em câmera lentíssima',
  ]),
  MimicaPalavra('Ovelha', 'animais', 1, 'pets', [
    'Corpo todo fofo de lã, pastando',
    'Balindo e seguindo o rebanho',
  ]),
  MimicaPalavra('Cabra', 'animais', 2, 'pets', [
    'Subindo numa pedra impossível, equilibrada',
    'Comendo qualquer coisa, até papel',
  ]),
  MimicaPalavra('Jacaré', 'animais', 2, 'pool', [
    'Só os olhos fora da água, imóvel',
    'Bocão abrindo com fileiras de dentes',
  ]),
  MimicaPalavra('Hipopótamo', 'animais', 3, 'pool', [
    'Barrigão submerso, só orelhinhas de fora',
    'Boca gigante abrindo num bocejo',
  ]),
  MimicaPalavra('Zebra', 'animais', 2, 'pets', [
    'Listras desenhadas pelo corpo todo com os dedos',
    'Galopando e relinchando na savana',
  ]),
  MimicaPalavra('Pavão', 'animais', 3, 'pets', [
    'Cauda abrindo como um leque enorme atrás',
    'Desfilando orgulhoso, peito estufado',
  ]),
  MimicaPalavra('Caracol', 'animais', 2, 'pets', [
    'Anteninhas com olhos na ponta, bem devagar',
    'Casinha enrolada nas costas',
  ]),
  MimicaPalavra('Lobo', 'animais', 2, 'pets', [
    'Focinho pra cima uivando pra lua',
    'Farejando o chão seguindo um rastro',
  ]),
  MimicaPalavra('Tigre', 'animais', 2, 'pets', [
    'Espreitando abaixado, pronto pro bote',
    'Listras no corpo e garras enormes',
  ]),

  // -------------------------------------------------------- Profissões
  MimicaPalavra('Médico', 'profissoes', 1, 'local_hospital', [
    'Escutando o peito com um estetoscópio imaginário',
    'Pedindo pra abrir a boca e dizer "aaah" sem som',
  ]),
  MimicaPalavra('Professor', 'profissoes', 1, 'school', [
    'Escrevendo num quadro e apontando pra turma',
    'Chamando atenção batendo a régua na mesa',
  ]),
  MimicaPalavra('Bombeiro', 'profissoes', 1, 'work', [
    'Segurando uma mangueira forte mirando nas chamas',
    'Subindo uma escada enorme com capacete',
  ]),
  MimicaPalavra('Policial', 'profissoes', 1, 'work', [
    'Apitando e fazendo sinal de pare com a mão',
    'Algemando alguém e revistando',
  ]),
  MimicaPalavra('Chef de cozinha', 'profissoes', 1, 'restaurant', [
    'Chapéu alto, provando a comida com a colher',
    'Virando a frigideira com um malabarismo',
  ]),
  MimicaPalavra('Dentista', 'profissoes', 2, 'local_hospital', [
    'Máscara no rosto, broca fazendo barulhinho com a boca',
    'Pedindo pra abrir bem a boca',
  ]),
  MimicaPalavra('Cabeleireiro', 'profissoes', 1, 'content_cut', [
    'Tesoura cortando o ar em volta de uma cabeça',
    'Secador soprando e escova girando',
  ]),
  MimicaPalavra('Pedreiro', 'profissoes', 2, 'work', [
    'Assentando tijolo por tijolo com a colher de massa',
    'Carregando um saco pesado no ombro',
  ]),
  MimicaPalavra('Pintor de parede', 'profissoes', 2, 'brush', [
    'Rolo subindo e descendo na parede',
    'Escada, lata de tinta e respingo no rosto',
  ]),
  MimicaPalavra('Carteiro', 'profissoes', 2, 'work', [
    'Bolsa cheia no ombro, entregando cartas',
    'Pedalando e parando em cada caixa de correio',
  ]),
  MimicaPalavra('Motorista de ônibus', 'profissoes', 2, 'directions_car', [
    'Volante enorme girando, trocando a marcha',
    'Abrindo a porta e cobrando a passagem',
  ]),
  MimicaPalavra('Piloto de avião', 'profissoes', 2, 'flight', [
    'Mãos nos controles, decolando e inclinando',
    'Falando no microfone com os passageiros',
  ]),
  MimicaPalavra('Garçom', 'profissoes', 1, 'restaurant', [
    'Bandeja equilibrada numa mão só, desviando das mesas',
    'Anotando o pedido no bloquinho',
  ]),
  MimicaPalavra('Fotógrafo', 'profissoes', 1, 'camera_alt', [
    'Câmera no olho, clicando e trocando a lente',
    'Ajeitando a pose de alguém e contando nos dedos',
  ]),
  MimicaPalavra('Músico', 'profissoes', 1, 'music_note', [
    'Tocando um violão imaginário com emoção',
    'Fechando os olhos no solo da guitarra',
  ]),
  MimicaPalavra('Cantor', 'profissoes', 1, 'music_note', [
    'Microfone na mão, nota aguda com a mão no peito',
    'Pedindo pra plateia cantar junto',
  ]),
  MimicaPalavra('Ator de teatro', 'profissoes', 2, 'theater_comedy', [
    'Drama exagerado, mão na testa, desmaiando',
    'Agradecendo os aplausos com reverência',
  ]),
  MimicaPalavra('Juiz', 'profissoes', 2, 'work', [
    'Martelinho batendo na mesa pedindo silêncio',
    'Toga, óculos e cara séria lendo a sentença',
  ]),
  MimicaPalavra('Advogado', 'profissoes', 3, 'work', [
    'Pasta cheia de papéis, argumentando sem parar',
    'Apontando pro júri com discurso inflamado',
  ]),
  MimicaPalavra('Veterinário', 'profissoes', 2, 'pets', [
    'Examinando um cachorrinho imaginário na mesa',
    'Dando vacina e fazendo carinho pra acalmar',
  ]),
  MimicaPalavra('Agricultor', 'profissoes', 2, 'work', [
    'Enxada cavando a terra sob o sol',
    'Semeando punhados de sementes andando',
  ]),
  MimicaPalavra('Pescador', 'profissoes', 1, 'pool', [
    'Lançando a vara e esperando, paciente',
    'Puxando um peixe enorme que escapa',
  ]),
  MimicaPalavra('Mecânico', 'profissoes', 2, 'directions_car', [
    'Deitado embaixo do carro mexendo com a chave',
    'Mãos sujas de graxa limpando no pano',
  ]),
  MimicaPalavra('Eletricista', 'profissoes', 3, 'work', [
    'Fios desencapados, testando com a chave de fenda',
    'Levando um choquinho e sacudindo a mão',
  ]),
  MimicaPalavra('Encanador', 'profissoes', 3, 'shower', [
    'Apertando um cano que vaza água pra todo lado',
    'Chave inglesa gigante girando',
  ]),
  MimicaPalavra('Jardineiro', 'profissoes', 2, 'home', [
    'Podando a cerca viva com tesourão',
    'Regando as flores com mangueira',
  ]),
  MimicaPalavra('Padeiro', 'profissoes', 2, 'restaurant', [
    'Sovando a massa com força na bancada',
    'Tirando pães quentinhos do forno',
  ]),
  MimicaPalavra('Açougueiro', 'profissoes', 3, 'restaurant', [
    'Cutelo enorme cortando no cepo de madeira',
    'Avental e faca afiando uma na outra',
  ]),
  MimicaPalavra('Costureira', 'profissoes', 2, 'work', [
    'Pedal da máquina de costura, guiando o tecido',
    'Agulha e linha remendando uma calça',
  ]),
  MimicaPalavra('Programador', 'profissoes', 3, 'computer', [
    'Digitando rápido sem olhar pro teclado',
    'Coçando a cabeça olhando um erro na tela',
    'Café do lado, madrugada inteira acordado',
  ]),
  MimicaPalavra('Cientista', 'profissoes', 2, 'science', [
    'Misturando tubos de ensaio que borbulham',
    'Explosãozinha e cabelo todo arrepiado',
  ]),
  MimicaPalavra('Astronauta', 'profissoes', 2, 'flight', [
    'Flutuando devagar, sem gravidade',
    'Capacete redondo e passos na lua',
  ]),
  MimicaPalavra('Mergulhador', 'profissoes', 2, 'pool', [
    'Máscara e tubo, nadando devagar',
    'Bolhas subindo, sinal de OK com a mão',
  ]),
  MimicaPalavra('Salva-vidas', 'profissoes', 2, 'beach_access', [
    'Apitando da cadeira alta da praia',
    'Correndo e mergulhando pra resgatar alguém',
  ]),
  MimicaPalavra('Barbeiro', 'profissoes', 2, 'content_cut', [
    'Navalha deslizando com cuidado no rosto',
    'Espuma de barbear e toalha quente',
  ]),
  MimicaPalavra('Maquiadora', 'profissoes', 3, 'brush', [
    'Pincelzinho passando pó no rosto de alguém',
    'Batom, rímel e espelho conferindo',
  ]),
  MimicaPalavra('DJ', 'profissoes', 2, 'music_note', [
    'Fone num ouvido só, girando o disco',
    'Mão pra cima comandando a pista',
  ]),
  MimicaPalavra('Repórter', 'profissoes', 3, 'camera_alt', [
    'Microfone na mão falando pra câmera',
    'Entrevistando alguém na rua correndo',
  ]),
  MimicaPalavra('Entregador', 'profissoes', 2, 'directions_bike', [
    'Mochila quadrada nas costas, moto acelerando',
    'Tocando a campainha com a pizza na mão',
  ]),
  MimicaPalavra('Babá', 'profissoes', 3, 'child_care', [
    'Ninando um bebê no colo, balançando',
    'Mamadeira pronta e fralda pra trocar',
  ]),

  // ------------------------------------------------------------ Ações
  MimicaPalavra('Escovar os dentes', 'acoes', 1, 'shower', [
    'Escova indo e vindo na boca, espuma imaginária',
    'Cuspindo na pia e enxaguando',
  ]),
  MimicaPalavra('Tomar banho', 'acoes', 1, 'shower', [
    'Chuveiro na cabeça, ensaboando o corpo todo',
    'Cantando debaixo da água',
  ]),
  MimicaPalavra('Dormir', 'acoes', 1, 'bed', [
    'Cabeça no travesseiro, ronco sem som',
    'Virando de lado e puxando o cobertor',
  ]),
  MimicaPalavra('Acordar atrasado', 'acoes', 2, 'bed', [
    'Despertador tocando, pulando da cama assustado',
    'Vestindo a roupa correndo, sapato trocado',
  ]),
  MimicaPalavra('Comer macarrão', 'acoes', 1, 'restaurant', [
    'Enrolando o espaguete no garfo sem parar',
    'Fio pendurado sugado de uma vez',
  ]),
  MimicaPalavra('Beber café quente', 'acoes', 2, 'local_cafe', [
    'Soprando a xícara antes do primeiro gole',
    'Queimando a língua e fazendo careta',
  ]),
  MimicaPalavra('Dirigir no trânsito', 'acoes', 2, 'directions_car', [
    'Volante, buzina e cara de impaciência',
    'Freando de repente e xingando sem som',
  ]),
  MimicaPalavra('Andar de bicicleta', 'acoes', 1, 'directions_bike', [
    'Pedalando e segurando o guidão',
    'Campainha e desvio de um buraco',
  ]),
  MimicaPalavra('Nadar', 'acoes', 1, 'pool', [
    'Braçadas alternadas virando a cabeça pra respirar',
    'Mergulho e pernada forte',
  ]),
  MimicaPalavra('Dançar forró', 'acoes', 2, 'music_note', [
    'Dois pra lá, dois pra cá, coladinho',
    'Girando a parceira imaginária',
  ]),
  MimicaPalavra('Jogar videogame', 'acoes', 2, 'computer', [
    'Controle na mão, corpo inclinando nas curvas',
    'Comemorando a fase vencida',
  ]),
  MimicaPalavra('Digitar no celular', 'acoes', 1, 'phone', [
    'Polegares voando na telinha',
    'Rindo sozinho olhando a tela',
  ]),
  MimicaPalavra('Tirar selfie', 'acoes', 1, 'camera_alt', [
    'Braço esticado, biquinho e ângulo de cima',
    'Conferindo a foto e tirando outra',
  ]),
  MimicaPalavra('Ler um livro', 'acoes', 1, 'school', [
    'Página virando, olhos seguindo as linhas',
    'Bocejando e cochilando com o livro no rosto',
  ]),
  MimicaPalavra('Estudar pra prova', 'acoes', 2, 'school', [
    'Caderno, marca-texto e cara de desespero',
    'Repetindo a matéria olhando pro teto',
  ]),
  MimicaPalavra('Fazer academia', 'acoes', 1, 'fitness_center', [
    'Levantando peso com careta de esforço',
    'Flexão de braço contando nos dedos',
  ]),
  MimicaPalavra('Correr da chuva', 'acoes', 2, 'directions_run', [
    'Mochila na cabeça correndo',
    'Pulando poças e se molhando todo',
  ]),
  MimicaPalavra('Abrir guarda-chuva quebrado', 'acoes', 3, 'beach_access', [
    'Guarda-chuva virando do avesso com o vento',
    'Lutando pra fechar ele de novo',
  ]),
  MimicaPalavra('Assobiar', 'acoes', 2, 'music_note', [
    'Lábios em biquinho, melodia sem som',
    'Mãos no bolso, passeando tranquilo',
  ]),
  MimicaPalavra('Espirrar', 'acoes', 1, 'local_hospital', [
    'Nariz coçando, cabeça indo pra trás',
    'Espirro enorme no cotovelo',
  ]),
  MimicaPalavra('Bocejar', 'acoes', 1, 'bed', [
    'Boca abrindo devagar, mão tapando',
    'Olhos lacrimejando de sono',
  ]),
  MimicaPalavra('Rir até chorar', 'acoes', 2, 'emoji_people', [
    'Barriga doendo de tanto rir',
    'Enxugando lágrima e tentando parar',
  ]),
  MimicaPalavra('Chorar de cebola', 'acoes', 3, 'restaurant', [
    'Cortando cebola e piscando sem parar',
    'Lágrima escorrendo, afastando o rosto',
  ]),
  MimicaPalavra('Provar limão', 'acoes', 2, 'restaurant', [
    'Mordendo a fatia e encolhendo todo',
    'Cara azeda, olho fechado apertado',
  ]),
  MimicaPalavra('Queimar a língua', 'acoes', 3, 'restaurant', [
    'Comida quente demais, abanando a boca',
    'Soprando e pedindo água com gesto',
  ]),
  MimicaPalavra('Procurar as chaves', 'acoes', 2, 'home', [
    'Batendo nos bolsos um por um',
    'Revirando a bolsa inteira no chão',
  ]),
  MimicaPalavra('Esperar o ônibus', 'acoes', 2, 'directions_car', [
    'Olhando o relógio e o fim da rua',
    'Acenando pro ônibus que passa direto',
  ]),
  MimicaPalavra('Fazer fila', 'acoes', 2, 'emoji_people', [
    'Passinho curto atrás de alguém invisível',
    'Espichando o pescoço pra ver se anda',
  ]),
  MimicaPalavra('Carregar sacolas pesadas', 'acoes', 2, 'home', [
    'Duas mãos cheias de sacola cortando os dedos',
    'Tentando abrir a porta com o cotovelo',
  ]),
  MimicaPalavra('Trocar lâmpada', 'acoes', 3, 'home', [
    'Subindo na cadeira, rosqueando pra cima',
    'Testando o interruptor e comemorando',
  ]),
  MimicaPalavra('Pendurar quadro torto', 'acoes', 3, 'home', [
    'Ajeitando o quadro e recuando pra conferir',
    'Inclinando a cabeça: continua torto',
  ]),
  MimicaPalavra('Passar roupa', 'acoes', 2, 'home', [
    'Ferro deslizando na camisa esticada',
    'Vapor subindo, dobrando a roupa',
  ]),
  MimicaPalavra('Lavar louça', 'acoes', 1, 'home', [
    'Esponja girando no prato com espuma',
    'Pilha de pratos limpos crescendo',
  ]),
  MimicaPalavra('Varrer a casa', 'acoes', 1, 'home', [
    'Vassoura juntando a sujeira num montinho',
    'Pá recolhendo e jogando no lixo',
  ]),
  MimicaPalavra('Regar plantas', 'acoes', 2, 'home', [
    'Regador inclinando em cada vasinho',
    'Conferindo a terra com o dedo',
  ]),
  MimicaPalavra('Passear com cachorro', 'acoes', 2, 'pets', [
    'Guia na mão sendo puxado pra frente',
    'Saquinho na mão esperando o cachorro',
  ]),
  MimicaPalavra('Fazer as malas', 'acoes', 2, 'flight', [
    'Roupa dobrada apertando pra caber',
    'Sentando na mala pra fechar o zíper',
  ]),
  MimicaPalavra('Montar barraca', 'acoes', 3, 'beach_access', [
    'Varetas cruzando, lona esticando',
    'Martelando as estacas no chão',
  ]),
  MimicaPalavra('Acender fogueira', 'acoes', 3, 'beach_access', [
    'Gravetos em pirâmide, soprando a fumacinha',
    'Esquentando as mãos no fogo',
  ]),
  MimicaPalavra('Soltar pipa', 'acoes', 2, 'beach_access', [
    'Linha desenrolando, olhando pro céu',
    'Puxando e soltando pra pipa subir',
  ]),

  // ----------------------------------------------------------- Objetos
  MimicaPalavra('Geladeira', 'objetos', 2, 'kitchen', [
    'Porta grande abrindo, luz acendendo no rosto',
    'Procurando comida de madrugada, de pijama',
  ]),
  MimicaPalavra('Fogão', 'objetos', 2, 'kitchen', [
    'Quatro bocas, panela fervendo',
    'Acendendo com fósforo e recuando da chama',
  ]),
  MimicaPalavra('Micro-ondas', 'objetos', 2, 'kitchen', [
    'Prato girando lá dentro, contando os segundos',
    'Apito final e vapor saindo',
  ]),
  MimicaPalavra('Liquidificador', 'objetos', 2, 'kitchen', [
    'Tampa segurando com força enquanto treme tudo',
    'Barulho alto tampando os ouvidos',
  ]),
  MimicaPalavra('Cafeteira', 'objetos', 3, 'local_cafe', [
    'Água pingando devagar no coador',
    'Cheiro de café subindo, olhos fechados',
  ]),
  MimicaPalavra('Sofá', 'objetos', 1, 'chair', [
    'Afundando nas almofadas, pernas esticadas',
    'Procurando o controle entre as almofadas',
  ]),
  MimicaPalavra('Cama', 'objetos', 1, 'bed', [
    'Deitando e se ajeitando no colchão',
    'Pulando na cama como criança',
  ]),
  MimicaPalavra('Espelho', 'objetos', 2, 'home', [
    'Ajeitando o cabelo olhando pra frente',
    'Fazendo careta pra si mesmo',
  ]),
  MimicaPalavra('Televisão', 'objetos', 1, 'tv', [
    'Tela grande, trocando de canal sem parar',
    'Assistindo jogo e gritando gol sem som',
  ]),
  MimicaPalavra('Computador', 'objetos', 1, 'computer', [
    'Monitor, teclado e mouse clicando',
    'Tela travada: batendo na mesa',
  ]),
  MimicaPalavra('Celular', 'objetos', 1, 'phone', [
    'Telinha na mão, rolando com o polegar',
    'Atendendo e falando andando pela casa',
  ]),
  MimicaPalavra('Relógio de parede', 'objetos', 2, 'home', [
    'Ponteiros girando, tique-taque com a cabeça',
    'Cucô saindo da portinha',
  ]),
  MimicaPalavra('Despertador', 'objetos', 2, 'bed', [
    'Sininho tremendo e tocando sem parar',
    'Mão batendo pra desligar, ainda dormindo',
  ]),
  MimicaPalavra('Ventilador', 'objetos', 2, 'home', [
    'Hélices girando, cabelo voando',
    'Falando na frente dele com voz tremida',
  ]),
  MimicaPalavra('Ar-condicionado', 'objetos', 3, 'home', [
    'Controle apontando pra cima, bip',
    'Ar gelado descendo, cobertor até o nariz',
  ]),
  MimicaPalavra('Máquina de lavar', 'objetos', 2, 'home', [
    'Roupa girando na janela redonda',
    'Centrifugando e tremendo a casa toda',
  ]),
  MimicaPalavra('Aspirador de pó', 'objetos', 2, 'home', [
    'Empurrando o bocal pra frente e pra trás',
    'Fio enrolando e puxando a tomada',
  ]),
  MimicaPalavra('Escada', 'objetos', 1, 'home', [
    'Subindo degrau por degrau segurando o corrimão',
    'Descendo correndo e pulando o último',
  ]),
  MimicaPalavra('Porta giratória', 'objetos', 3, 'home', [
    'Empurrando e girando junto com a porta',
    'Saindo tonto do outro lado',
  ]),
  MimicaPalavra('Elevador', 'objetos', 2, 'home', [
    'Botão apertado, esperando olhando pra cima',
    'Porta abrindo, todo mundo apertado lá dentro',
  ]),
  MimicaPalavra('Bicicleta', 'objetos', 1, 'directions_bike', [
    'Duas rodas, pedal e guidão',
    'Sininho tocando pra avisar',
  ]),
  MimicaPalavra('Motocicleta', 'objetos', 2, 'directions_car', [
    'Acelerando com a mão direita, capacete',
    'Inclinando na curva',
  ]),
  MimicaPalavra('Carro', 'objetos', 1, 'directions_car', [
    'Volante, buzina e cinto de segurança',
    'Estacionando de ré olhando pra trás',
  ]),
  MimicaPalavra('Ônibus', 'objetos', 2, 'directions_car', [
    'Porta abrindo com chiado, catraca girando',
    'Segurando na barra balançando',
  ]),
  MimicaPalavra('Trem', 'objetos', 2, 'directions_car', [
    'Vagões em fila, apito longo',
    'Balanço ritmado nos trilhos',
  ]),
  MimicaPalavra('Avião', 'objetos', 1, 'flight', [
    'Asas abertas decolando e inclinando',
    'Turbulência sacudindo todo mundo',
  ]),
  MimicaPalavra('Helicóptero', 'objetos', 3, 'flight', [
    'Hélice girando em cima da cabeça',
    'Pousando devagar com vento forte',
  ]),
  MimicaPalavra('Barco a vela', 'objetos', 3, 'sailing', [
    'Vela estufada com o vento, leme na mão',
    'Balançando nas ondas',
  ]),
  MimicaPalavra('Guarda-chuva', 'objetos', 1, 'beach_access', [
    'Abrindo por cima da cabeça na chuva',
    'Fechando e sacudindo as gotas',
  ]),
  MimicaPalavra('Óculos de sol', 'objetos', 1, 'beach_access', [
    'Colocando os óculos com pose de estrela',
    'Abaixando os óculos pra olhar por cima',
  ]),
  MimicaPalavra('Chapéu', 'objetos', 1, 'emoji_people', [
    'Colocando e ajeitando a aba',
    'Tirando pra cumprimentar com reverência',
  ]),
  MimicaPalavra('Mochila', 'objetos', 1, 'school', [
    'Alças nos ombros, pesada de livros',
    'Procurando algo no fundo dela',
  ]),
  MimicaPalavra('Violão', 'objetos', 1, 'music_note', [
    'Braço do instrumento e dedos nas cordas',
    'Batida ritmada com a mão direita',
  ]),
  MimicaPalavra('Piano', 'objetos', 2, 'music_note', [
    'Dedos correndo nas teclas, dos dois lados',
    'Pedal no pé e postura elegante',
  ]),
  MimicaPalavra('Bateria', 'objetos', 2, 'music_note', [
    'Baquetas batendo em tudo ao redor',
    'Bumbo com o pé marcando o ritmo',
  ]),
  MimicaPalavra('Trompete', 'objetos', 3, 'music_note', [
    'Bochechas infladas soprando forte',
    'Dedos apertando as válvulas',
  ]),
  MimicaPalavra('Câmera fotográfica', 'objetos', 2, 'camera_alt', [
    'Visor no olho, foco girando na lente',
    'Flash estourando e todo mundo piscando',
  ]),
  MimicaPalavra('Tesoura', 'objetos', 1, 'content_cut', [
    'Dois dedos abrindo e fechando as lâminas',
    'Cortando papel em linha reta',
  ]),
  MimicaPalavra('Martelo', 'objetos', 1, 'work', [
    'Pregando um prego na parede',
    'Martelando o próprio dedo e soprando',
  ]),
  MimicaPalavra('Chave de fenda', 'objetos', 3, 'work', [
    'Girando o parafuso apertando aos poucos',
    'Trocando a ponta e tentando de novo',
  ]),

  // ---------------------------------------------------------- Esportes
  MimicaPalavra('Futebol', 'esportes', 1, 'sports_soccer', [
    'Chutando a bola e comemorando o gol',
    'Driblando e caindo pedindo falta',
  ]),
  MimicaPalavra('Basquete', 'esportes', 1, 'sports_basketball', [
    'Quicando a bola e arremessando pra cesta',
    'Enterrada pendurado no aro',
  ]),
  MimicaPalavra('Vôlei', 'esportes', 2, 'sports_volleyball', [
    'Saque por cima e manchete recebendo',
    'Cortada forte e bloqueio na rede',
  ]),
  MimicaPalavra('Tênis', 'esportes', 2, 'sports_tennis', [
    'Raquete rebatendo de um lado pro outro',
    'Saque jogando a bolinha pra cima',
  ]),
  MimicaPalavra('Natação', 'esportes', 1, 'pool', [
    'Mergulho da borda e braçada forte',
    'Virada na parede e chegada batendo a mão',
  ]),
  MimicaPalavra('Corrida de cem metros', 'esportes', 2, 'directions_run', [
    'Posição de largada, tiro e explosão',
    'Chegada inclinando o peito na fita',
  ]),
  MimicaPalavra('Maratona', 'esportes', 3, 'directions_run', [
    'Correndo horas, pegando copinho de água',
    'Últimos metros cambaleando até a linha',
  ]),
  MimicaPalavra('Ciclismo', 'esportes', 2, 'directions_bike', [
    'Pedalando curvado, capacete apertado',
    'Sprint final levantando do selim',
  ]),
  MimicaPalavra('Surfe', 'esportes', 2, 'surfing', [
    'Deitado remando, levantando na prancha',
    'Equilibrando na onda de braços abertos',
  ]),
  MimicaPalavra('Skate', 'esportes', 2, 'skateboarding', [
    'Um pé empurrando, outro na prancha',
    'Manobra girando e caindo sentado',
  ]),
  MimicaPalavra('Judô', 'esportes', 3, 'fitness_center', [
    'Pegada no quimono e projeção por cima do ombro',
    'Reverência antes da luta',
  ]),
  MimicaPalavra('Boxe', 'esportes', 2, 'fitness_center', [
    'Luvas grandes, jab e esquiva',
    'Sino tocando e levantando os braços',
  ]),
  MimicaPalavra('Capoeira', 'esportes', 3, 'fitness_center', [
    'Ginga balançando e chute giratório',
    'Roda e berimbau imaginário',
  ]),
  MimicaPalavra('Ginástica olímpica', 'esportes', 3, 'fitness_center', [
    'Mortal pra trás e aterrissagem firme',
    'Braços pra cima saudando os juízes',
  ]),
  MimicaPalavra('Levantamento de peso', 'esportes', 2, 'fitness_center', [
    'Barra pesadíssima subindo tremendo',
    'Veias saltando, segurando no alto',
  ]),
  MimicaPalavra('Arco e flecha', 'esportes', 3, 'fitness_center', [
    'Corda puxada até a bochecha, um olho fechado',
    'Flecha voando e acertando o centro',
  ]),
  MimicaPalavra('Golfe', 'esportes', 3, 'sports_soccer', [
    'Taco balançando devagar, olho na bolinha',
    'Bolinha caindo no buraco: comemoração contida',
  ]),
  MimicaPalavra('Boliche', 'esportes', 2, 'sports_soccer', [
    'Bola pesada rolando pela pista',
    'Strike: todos os pinos caindo',
  ]),
  MimicaPalavra('Sinuca', 'esportes', 3, 'sports_soccer', [
    'Taco mirando, uma mão de apoio na mesa',
    'Bola caçapada e giz na ponta do taco',
  ]),
  MimicaPalavra('Xadrez', 'esportes', 3, 'school', [
    'Peça movida devagar, mão no queixo pensando',
    'Relógio apertado a cada jogada',
  ]),
  MimicaPalavra('Escalada', 'esportes', 3, 'fitness_center', [
    'Mãos e pés procurando apoio na parede',
    'Corda e mosquetão, olhando pra baixo',
  ]),
  MimicaPalavra('Paraquedas', 'esportes', 3, 'flight', [
    'Caindo de braços abertos no céu',
    'Puxando a cordinha e flutuando devagar',
  ]),
  MimicaPalavra('Esqui', 'esportes', 3, 'fitness_center', [
    'Descendo a montanha em zigue-zague',
    'Bastões fincando e neve voando',
  ]),
  MimicaPalavra('Patinação no gelo', 'esportes', 3, 'fitness_center', [
    'Deslizando de um pé só, braços abertos',
    'Giro rápido e pose final',
  ]),
  MimicaPalavra('Remo', 'esportes', 3, 'rowing', [
    'Remadas sincronizadas pra trás',
    'Barco comprido cortando o rio',
  ]),
  MimicaPalavra('Vela', 'esportes', 3, 'sailing', [
    'Puxando a corda e desviando do mastro',
    'Barco inclinando com o vento',
  ]),
  MimicaPalavra('Mergulho com cilindro', 'esportes', 3, 'pool', [
    'Máscara, cilindro nas costas, bolhas',
    'Nadando devagar entre peixes',
  ]),
  MimicaPalavra('Corrida de revezamento', 'esportes', 3, 'directions_run', [
    'Bastão passado correndo pra próxima pessoa',
    'Olhando pra trás esticando a mão',
  ]),
  MimicaPalavra('Salto em altura', 'esportes', 3, 'directions_run', [
    'Corrida curvada e salto de costas',
    'Caindo no colchão comemorando',
  ]),
  MimicaPalavra('Lançamento de dardo', 'esportes', 3, 'directions_run', [
    'Corrida com o dardo no ombro',
    'Arremesso longo e torcida seguindo o voo',
  ]),
  MimicaPalavra('Tênis de mesa', 'esportes', 2, 'sports_tennis', [
    'Raquetinha rápida, bolinha pingando',
    'Efeito cortado e comemoração',
  ]),
  MimicaPalavra('Badminton', 'esportes', 3, 'sports_tennis', [
    'Peteca flutuando devagar no ar',
    'Smash rápido pra baixo',
  ]),
  MimicaPalavra('Handebol', 'esportes', 3, 'sports_handball', [
    'Bola quicando e arremesso pulando',
    'Goleiro espalhando braços e pernas',
  ]),
  MimicaPalavra('Rúgbi', 'esportes', 3, 'sports_rugby', [
    'Bola oval debaixo do braço correndo',
    'Mergulho no try atrás da linha',
  ]),
  MimicaPalavra('Beisebol', 'esportes', 3, 'sports_baseball', [
    'Taco girando e bola voando longe',
    'Correndo pelas bases',
  ]),
  MimicaPalavra('Hóquei no gelo', 'esportes', 3, 'sports_hockey', [
    'Patins deslizando, taco empurrando o disco',
    'Chute forte pro gol',
  ]),
  MimicaPalavra('Luta livre', 'esportes', 3, 'fitness_center', [
    'Entrada triunfal acenando pra torcida',
    'Pulando da corda mais alta do ringue',
  ]),
  MimicaPalavra('Ioga', 'esportes', 2, 'self_improvement', [
    'Postura da árvore, um pé só, mãos juntas',
    'Respiração profunda de olhos fechados',
  ]),
  MimicaPalavra('Dança de salão', 'esportes', 2, 'music_note', [
    'Postura elegante girando pelo salão',
    'Mergulho final da parceira',
  ]),
  MimicaPalavra('Pesca esportiva', 'esportes', 3, 'pool', [
    'Vara dobrando com o peixe fisgado',
    'Foto segurando o peixe e soltando de volta',
  ]),

  // ----------------------------------------------------------- Comidas
  MimicaPalavra('Pizza', 'comidas', 1, 'restaurant', [
    'Fatia saindo com queijo esticando',
    'Girando a massa no ar como pizzaiolo',
  ]),
  MimicaPalavra('Hambúrguer', 'comidas', 1, 'restaurant', [
    'Sanduíche alto apertado com as duas mãos',
    'Mordida enorme e molho escorrendo',
  ]),
  MimicaPalavra('Sorvete', 'comidas', 1, 'icecream', [
    'Casquinha lambida antes de derreter',
    'Bola caindo no chão: tristeza',
  ]),
  MimicaPalavra('Bolo de aniversário', 'comidas', 1, 'cake', [
    'Velinhas sopradas de uma vez',
    'Fatia cortada e parabéns batendo palma',
  ]),
  MimicaPalavra('Pipoca', 'comidas', 1, 'movie', [
    'Milho estourando pulando na panela',
    'Balde enorme no cinema, mão cheia',
  ]),
  MimicaPalavra('Chocolate', 'comidas', 1, 'cake', [
    'Barra quebrada em quadradinhos',
    'Derretendo na boca de olhos fechados',
  ]),
  MimicaPalavra('Banana', 'comidas', 1, 'restaurant', [
    'Descascando de cima pra baixo',
    'Escorregando na casca jogada no chão',
  ]),
  MimicaPalavra('Melancia', 'comidas', 2, 'restaurant', [
    'Fatia enorme em meia-lua, mordendo',
    'Cuspindo sementinha longe',
  ]),
  MimicaPalavra('Abacaxi', 'comidas', 2, 'restaurant', [
    'Coroa de folhas em cima da cabeça',
    'Casca espinhuda descascada em espiral',
  ]),
  MimicaPalavra('Morango', 'comidas', 2, 'restaurant', [
    'Frutinha vermelha mordida pela pontinha',
    'Chantilly em cima, comendo com colher',
  ]),
  MimicaPalavra('Queijo', 'comidas', 2, 'restaurant', [
    'Fatia cheia de buracos',
    'Fio de queijo derretido esticando',
  ]),
  MimicaPalavra('Ovo frito', 'comidas', 2, 'restaurant', [
    'Quebrando a casca na borda da frigideira',
    'Gema mole estourando no pão',
  ]),
  MimicaPalavra('Sushi', 'comidas', 3, 'restaurant', [
    'Hashi pegando a peça e mergulhando no molho',
    'Wasabi forte subindo pelo nariz',
  ]),
  MimicaPalavra('Espaguete', 'comidas', 1, 'restaurant', [
    'Garfo enrolando sem fim',
    'Fio sugado balançando no queixo',
  ]),
  MimicaPalavra('Feijoada', 'comidas', 3, 'restaurant', [
    'Panela enorme de feijão preto fervendo',
    'Couve fatiada fininha e laranja do lado',
  ]),
  MimicaPalavra('Churrasco', 'comidas', 2, 'restaurant', [
    'Espeto girando na brasa, fumaça subindo',
    'Faca fatiando a picanha no espeto',
  ]),
  MimicaPalavra('Pastel de feira', 'comidas', 3, 'restaurant', [
    'Pastel crocante mordido, vapor saindo',
    'Caldo de cana gelado pra acompanhar',
  ]),
  MimicaPalavra('Coxinha', 'comidas', 2, 'restaurant', [
    'Formato de gotinha mordido pela ponta',
    'Recheio de frango desfiado aparecendo',
  ]),
  MimicaPalavra('Pão de queijo', 'comidas', 2, 'restaurant', [
    'Bolinha quentinha partida ao meio',
    'Queijo puxando entre as metades',
  ]),
  MimicaPalavra('Açaí', 'comidas', 3, 'icecream', [
    'Tigela roxa gelada com granola por cima',
    'Colherada que congela o cérebro',
  ]),
  MimicaPalavra('Brigadeiro', 'comidas', 2, 'cake', [
    'Bolinha enrolada no granulado',
    'Panela raspada com a colher',
  ]),
  MimicaPalavra('Pudim', 'comidas', 3, 'cake', [
    'Desenformando e tremendo todo',
    'Calda de caramelo escorrendo',
  ]),
  MimicaPalavra('Salada', 'comidas', 2, 'restaurant', [
    'Folhas verdes misturadas na tigela grande',
    'Garfo espetando tomate-cereja que escapa',
  ]),
  MimicaPalavra('Sopa quente', 'comidas', 2, 'restaurant', [
    'Colher soprada antes de provar',
    'Vapor subindo embaçando os óculos',
  ]),
  MimicaPalavra('Café', 'comidas', 1, 'local_cafe', [
    'Xicrinha pequena, gole curto',
    'Olhos abrindo de repente: acordou',
  ]),
  MimicaPalavra('Suco de laranja', 'comidas', 2, 'local_cafe', [
    'Laranja espremida girando no espremedor',
    'Canudinho e copo gelado suando',
  ]),
  MimicaPalavra('Refrigerante', 'comidas', 2, 'local_cafe', [
    'Latinha abrindo com chiado e espuma',
    'Arroto segurado depois do gole',
  ]),
  MimicaPalavra('Milho cozido', 'comidas', 3, 'restaurant', [
    'Espiga segurada nas pontas, mordendo em fileira',
    'Manteiga derretendo e salpicando sal',
  ]),
  MimicaPalavra('Batata frita', 'comidas', 1, 'restaurant', [
    'Palitinhos pegos de três em três',
    'Ketchup apertado em zigue-zague',
  ]),
  MimicaPalavra('Cachorro-quente', 'comidas', 2, 'restaurant', [
    'Pão comprido com salsicha e batata palha',
    'Molho escorrendo pelo canto da boca',
  ]),
  MimicaPalavra('Tapioca', 'comidas', 3, 'restaurant', [
    'Goma espalhada na frigideira virando disco',
    'Dobrada ao meio com queijo derretendo',
  ]),
  MimicaPalavra('Cuscuz', 'comidas', 3, 'restaurant', [
    'Cuscuzeira no vapor, desenformando',
    'Manteiga derretendo por cima',
  ]),
  MimicaPalavra('Farofa', 'comidas', 3, 'restaurant', [
    'Colherada seca fazendo tossir',
    'Pedindo água com a boca cheia',
  ]),
  MimicaPalavra('Vinagrete', 'comidas', 3, 'restaurant', [
    'Tomate e cebola picadinhos na tigela',
    'Colherada por cima do churrasco',
  ]),
  MimicaPalavra('Maçã', 'comidas', 1, 'restaurant', [
    'Mordida crocante na fruta vermelha',
    'Polindo a maçã na camisa antes',
  ]),
  MimicaPalavra('Uva', 'comidas', 2, 'restaurant', [
    'Cacho pendurado, uma uva de cada vez',
    'Jogando a uva pra cima e pegando com a boca',
  ]),
  MimicaPalavra('Limão', 'comidas', 2, 'restaurant', [
    'Fatias espremidas no peixe',
    'Cara azeda só de olhar',
  ]),
  MimicaPalavra('Pimenta', 'comidas', 2, 'restaurant', [
    'Gotinha só e a boca pegando fogo',
    'Abanando a língua e pedindo leite',
  ]),
  MimicaPalavra('Alho', 'comidas', 3, 'restaurant', [
    'Dente amassado e picado bem fininho',
    'Bafo forte afastando todo mundo',
  ]),
  MimicaPalavra('Cebola', 'comidas', 2, 'restaurant', [
    'Camadas descascadas uma a uma',
    'Olhos lacrimejando cortando',
  ]),

  // ------------------------------------------------------------ Lugares
  MimicaPalavra('Praia', 'lugares', 1, 'beach_access', [
    'Guarda-sol aberto e toalha na areia',
    'Onda molhando o pé e pulando pra trás',
  ]),
  MimicaPalavra('Escola', 'lugares', 1, 'school', [
    'Mochila nas costas, sinal tocando',
    'Carteira enfileirada e quadro na frente',
  ]),
  MimicaPalavra('Hospital', 'lugares', 1, 'local_hospital', [
    'Maca sendo empurrada correndo pelo corredor',
    'Soro pingando do lado da cama',
  ]),
  MimicaPalavra('Cinema', 'lugares', 1, 'movie', [
    'Tela gigante, pipoca no colo',
    'Luz apagando e todo mundo quietinho',
  ]),
  MimicaPalavra('Parque', 'lugares', 1, 'home', [
    'Balanço indo e voltando bem alto',
    'Piquenique na grama com toalha xadrez',
  ]),
  MimicaPalavra('Zoológico', 'lugares', 2, 'pets', [
    'Grade e animal enorme do outro lado',
    'Criança apontando e imitando o bicho',
  ]),
  MimicaPalavra('Biblioteca', 'lugares', 2, 'school', [
    'Estantes altíssimas de livros, silêncio',
    'Dedo na boca pedindo "shhh"',
  ]),
  MimicaPalavra('Mercado', 'lugares', 1, 'restaurant', [
    'Carrinho empurrado entre prateleiras',
    'Fila do caixa com a cesta cheia',
  ]),
  MimicaPalavra('Feira livre', 'lugares', 3, 'restaurant', [
    'Barraca de frutas, feirante chamando',
    'Provando um pedacinho oferecido',
  ]),
  MimicaPalavra('Padaria', 'lugares', 2, 'restaurant', [
    'Vitrine de pães, senha na mão',
    'Pão quentinho saindo do forno',
  ]),
  MimicaPalavra('Farmácia', 'lugares', 2, 'local_hospital', [
    'Balcão e prateleiras de remédio',
    'Medindo a pressão com a braçadeira',
  ]),
  MimicaPalavra('Banco', 'lugares', 2, 'work', [
    'Porta giratória e senha esperando',
    'Caixa eletrônico contando as notas',
  ]),
  MimicaPalavra('Correios', 'lugares', 3, 'work', [
    'Encomenda pesada na balança',
    'Selo colado e carta na caixinha',
  ]),
  MimicaPalavra('Aeroporto', 'lugares', 2, 'flight', [
    'Mala de rodinha correndo pro portão',
    'Painel de voos e anúncio chamando',
  ]),
  MimicaPalavra('Rodoviária', 'lugares', 3, 'directions_car', [
    'Ônibus encostando na plataforma',
    'Despedida com abraço e aceno na janela',
  ]),
  MimicaPalavra('Estádio de futebol', 'lugares', 2, 'sports_soccer', [
    'Arquibancada pulando e cantando',
    'Ola girando pelo estádio todo',
  ]),
  MimicaPalavra('Academia', 'lugares', 1, 'fitness_center', [
    'Esteira correndo sem sair do lugar',
    'Espelho enorme e pesos enfileirados',
  ]),
  MimicaPalavra('Piscina', 'lugares', 1, 'pool', [
    'Borda e mergulho de bomba',
    'Boia redonda e protetor solar',
  ]),
  MimicaPalavra('Cachoeira', 'lugares', 2, 'pool', [
    'Água caindo de bem alto fazendo névoa',
    'Entrando embaixo da queda gelada',
  ]),
  MimicaPalavra('Montanha', 'lugares', 2, 'beach_access', [
    'Pico nevado desenhado com os braços',
    'Escalando com mochila e cajado',
  ]),
  MimicaPalavra('Floresta', 'lugares', 2, 'home', [
    'Árvores altas fechando o céu',
    'Trilha estreita e passarinho cantando',
  ]),
  MimicaPalavra('Deserto', 'lugares', 3, 'beach_access', [
    'Dunas de areia até onde a vista alcança',
    'Sol forte, língua de fora de sede',
    'Miragem de oásis que some',
  ]),
  MimicaPalavra('Ilha deserta', 'lugares', 3, 'beach_access', [
    'Coqueiro solitário e mar em volta',
    'Mensagem na garrafa jogada no mar',
  ]),
  MimicaPalavra('Fazenda', 'lugares', 2, 'pets', [
    'Curral, galo cantando ao amanhecer',
    'Trator passando e poeira subindo',
  ]),
  MimicaPalavra('Circo', 'lugares', 2, 'theater_comedy', [
    'Lona listrada e picadeiro redondo',
    'Trapézio balançando lá no alto',
  ]),
  MimicaPalavra('Teatro', 'lugares', 2, 'theater_comedy', [
    'Cortina vermelha abrindo devagar',
    'Plateia aplaudindo de pé',
  ]),
  MimicaPalavra('Museu', 'lugares', 3, 'school', [
    'Quadro famoso atrás da cordinha',
    'Guia falando baixinho e todo mundo olhando',
  ]),
  MimicaPalavra('Aquário', 'lugares', 3, 'pool', [
    'Vidro gigante com tubarão passando',
    'Mão no vidro e peixe vindo olhar',
  ]),
  MimicaPalavra('Shopping', 'lugares', 2, 'home', [
    'Escada rolante e vitrines brilhando',
    'Sacolas de compras nos dois braços',
  ]),
  MimicaPalavra('Restaurante', 'lugares', 1, 'restaurant', [
    'Cardápio enorme aberto na mesa',
    'Garçom anotando e prato chegando fumegante',
  ]),
  MimicaPalavra('Hotel', 'lugares', 2, 'bed', [
    'Recepção e chave do quarto entregue',
    'Café da manhã de buffet sem fim',
  ]),
  MimicaPalavra('Acampamento', 'lugares', 3, 'beach_access', [
    'Barraca montada e fogueira acesa',
    'Lanterna no escuro ouvindo grilo',
  ]),
  MimicaPalavra('Caverna', 'lugares', 3, 'home', [
    'Entrada escura e eco da voz',
    'Morcegos voando e gota pingando',
  ]),
  MimicaPalavra('Castelo', 'lugares', 2, 'home', [
    'Torres com bandeira e ponte levadiça',
    'Fosso em volta e portão enorme',
  ]),
  MimicaPalavra('Farol', 'lugares', 3, 'beach_access', [
    'Torre listrada girando a luz no mar',
    'Navio desviando das pedras',
  ]),
  MimicaPalavra('Ponte', 'lugares', 2, 'directions_car', [
    'Arco ligando as duas margens do rio',
    'Carros passando por cima, barco por baixo',
  ]),
  MimicaPalavra('Túnel', 'lugares', 3, 'directions_car', [
    'Escuro de repente e luz no fim',
    'Buzina ecoando lá dentro',
  ]),
  MimicaPalavra('Elevador lotado', 'lugares', 3, 'home', [
    'Todo mundo apertado olhando pra porta',
    'Parando em cada andar',
  ]),
  MimicaPalavra('Sala de aula', 'lugares', 1, 'school', [
    'Quadro cheio de conta e giz',
    'Mão levantada querendo responder',
  ]),
  MimicaPalavra('Cozinha', 'lugares', 1, 'kitchen', [
    'Panela no fogo e cheiro bom',
    'Geladeira abrindo toda hora',
  ]),

  // ------------------------------------------------------- Personagens
  MimicaPalavra('Palhaço', 'personagens', 1, 'theater_comedy', [
    'Nariz redondo e sapato enorme',
    'Torta na cara e risada exagerada',
  ]),
  MimicaPalavra('Mágico', 'personagens', 1, 'theater_comedy', [
    'Cartola e coelho saindo de dentro',
    'Varinha girando: abracadabra sem som',
  ]),
  MimicaPalavra('Super-herói', 'personagens', 1, 'emoji_people', [
    'Capa voando, pose de peito estufado',
    'Voando com um braço pra frente',
  ]),
  MimicaPalavra('Vilão de desenho', 'personagens', 2, 'theater_comedy', [
    'Risada maligna esfregando as mãos',
    'Bigode torcido e plano secreto',
  ]),
  MimicaPalavra('Princesa', 'personagens', 1, 'theater_comedy', [
    'Vestido rodado e coroinha',
    'Acenando da varanda do castelo',
  ]),
  MimicaPalavra('Rei', 'personagens', 1, 'theater_comedy', [
    'Coroa pesada e manto arrastando',
    'Sentado no trono dando ordens',
  ]),
  MimicaPalavra('Rainha', 'personagens', 1, 'theater_comedy', [
    'Coroa brilhante e cetro na mão',
    'Aceno elegante de mãozinha',
  ]),
  MimicaPalavra('Cavaleiro medieval', 'personagens', 2, 'theater_comedy', [
    'Armadura pesada rangendo a cada passo',
    'Espada e escudo lutando com dragão',
  ]),
  MimicaPalavra('Pirata', 'personagens', 1, 'theater_comedy', [
    'Tapa-olho e perna de pau',
    'Mapa do tesouro e papagaio no ombro',
  ]),
  MimicaPalavra('Bruxa', 'personagens', 2, 'theater_comedy', [
    'Chapéu pontudo e vassoura voadora',
    'Caldeirão borbulhando com poção verde',
  ]),
  MimicaPalavra('Fantasma', 'personagens', 1, 'theater_comedy', [
    'Lençol branco flutuando devagar',
    'Braços pra frente fazendo "buuu" sem som',
  ]),
  MimicaPalavra('Vampiro', 'personagens', 2, 'theater_comedy', [
    'Capa preta cobrindo metade do rosto',
    'Presas aparecendo e fugindo do alho',
  ]),
  MimicaPalavra('Zumbi', 'personagens', 2, 'theater_comedy', [
    'Andando arrastando os pés, braços esticados',
    'Cabeça pendendo pro lado',
  ]),
  MimicaPalavra('Robô', 'personagens', 1, 'computer', [
    'Movimentos travados em ângulo reto',
    'Antena na cabeça e voz metálica sem som',
  ]),
  MimicaPalavra('Alienígena', 'personagens', 2, 'flight', [
    'Cabeça enorme e olhos grandes',
    'Dedos compridos fazendo sinal de paz',
  ]),
  MimicaPalavra('Sereia', 'personagens', 2, 'pool', [
    'Cauda de peixe balançando na pedra',
    'Cantando e penteando o cabelo comprido',
  ]),
  MimicaPalavra('Dragão', 'personagens', 2, 'theater_comedy', [
    'Asas enormes e fogo saindo da boca',
    'Guardando uma montanha de ouro',
  ]),
  MimicaPalavra('Unicórnio', 'personagens', 3, 'pets', [
    'Chifre espiralado na testa',
    'Crina colorida galopando no arco-íris',
  ]),
  MimicaPalavra('Fada', 'personagens', 2, 'theater_comedy', [
    'Asinhas transparentes batendo rápido',
    'Varinha soltando pozinho brilhante',
  ]),
  MimicaPalavra('Duende', 'personagens', 3, 'theater_comedy', [
    'Chapéu pontudo e orelhas de ponta',
    'Escondendo um pote de ouro no fim do arco-íris',
  ]),
  MimicaPalavra('Gigante', 'personagens', 2, 'emoji_people', [
    'Passos que tremem o chão',
    'Abaixando pra olhar as casinhas minúsculas',
  ]),
  MimicaPalavra('Anão de jardim', 'personagens', 3, 'home', [
    'Barba branca comprida e chapéu vermelho',
    'Imóvel segurando uma lanterninha',
  ]),
  MimicaPalavra('Espantalho', 'personagens', 3, 'home', [
    'Braços abertos em cruz, chapéu de palha',
    'Corvo pousando no ombro sem medo',
  ]),
  MimicaPalavra('Boneco de neve', 'personagens', 2, 'emoji_people', [
    'Três bolas empilhadas e nariz de cenoura',
    'Derretendo devagar no sol',
  ]),
  MimicaPalavra('Papai Noel', 'personagens', 1, 'cake', [
    'Barriga redonda e barba branca',
    'Saco de presentes nas costas, descendo a chaminé',
  ]),
  MimicaPalavra('Coelho da Páscoa', 'personagens', 2, 'pets', [
    'Orelhas grandes e cesta de ovos coloridos',
    'Escondendo ovo atrás da planta',
  ]),
  MimicaPalavra('Cupido', 'personagens', 3, 'theater_comedy', [
    'Arco e flecha mirando num coração',
    'Asinhas pequenas e fralda de anjinho',
  ]),
  MimicaPalavra('Anjo', 'personagens', 2, 'theater_comedy', [
    'Asas brancas e auréola brilhando',
    'Harpa tocando nas nuvens',
  ]),
  MimicaPalavra('Diabinho de desenho', 'personagens', 3, 'theater_comedy', [
    'Chifrinhos e tridente na mão',
    'Sussurrando ideia travessa no ouvido',
  ]),
  MimicaPalavra('Detetive', 'personagens', 2, 'camera_alt', [
    'Lupa enorme examinando pegadas',
    'Chapéu e caderninho de anotações',
  ]),
  MimicaPalavra('Cowboy', 'personagens', 2, 'theater_comedy', [
    'Chapéu, laço girando sobre a cabeça',
    'Duelo ao meio-dia, mão perto do coldre',
  ]),
  MimicaPalavra('Ninja', 'personagens', 2, 'fitness_center', [
    'Todo de preto, só os olhos de fora',
    'Sumindo numa nuvem de fumaça',
  ]),
  MimicaPalavra('Samurai', 'personagens', 3, 'fitness_center', [
    'Katana desembainhada devagar',
    'Postura firme e reverência',
  ]),
  MimicaPalavra('Gladiador', 'personagens', 3, 'fitness_center', [
    'Capacete de crista e escudo redondo',
    'Arena lotada pedindo o polegar',
  ]),
  MimicaPalavra('Faraó', 'personagens', 3, 'theater_comedy', [
    'Cajado e chicote cruzados no peito',
    'Pirâmide atrás e pose de estátua',
  ]),
  MimicaPalavra('Múmia', 'personagens', 2, 'theater_comedy', [
    'Todo enrolado em faixas, andando duro',
    'Braços esticados saindo do sarcófago',
  ]),
  MimicaPalavra('Esqueleto', 'personagens', 2, 'theater_comedy', [
    'Ossos chacoalhando a cada passo',
    'Dançando com as costelas aparecendo',
  ]),
  MimicaPalavra('Lobisomem', 'personagens', 3, 'pets', [
    'Lua cheia e corpo se transformando',
    'Uivo longo com garras pra lua',
  ]),
  MimicaPalavra('Homem das cavernas', 'personagens', 3, 'home', [
    'Clava enorme arrastando no chão',
    'Roupa de pele de bicho e cabelo bagunçado',
  ]),
  MimicaPalavra('Bebê', 'personagens', 1, 'child_care', [
    'Engatinhando e chupando chupeta',
    'Chorando e pedindo colo com os bracinhos',
  ]),
];

/// Palavras de uma categoria (banco pronto).
List<MimicaPalavra> mimicaPalavrasDaCategoria(String categoria) => [
  for (final palavra in mimicaPalavras)
    if (palavra.categoria == categoria) palavra,
];
