/// Banco de frases e quadros do jogo **Complete a frase**.
///
/// A partida é um programa de TV: cada rodada é um **quadro** diferente
/// ([fraseFormatos]) — completar a frase, uma palavra só, a pior
/// desculpa, título de filme, legenda, slogan absurdo, falar como um
/// personagem, opinião polêmica leve, letra inventada, bilhete de
/// geladeira e a mensagem que você nunca mandaria. Cada quadro tem
/// regra própria, tempo próprio e limite de caracteres.
///
/// O **clima** da partida filtra o banco: `familia` nunca sorteia
/// polêmicas; `polemica` puxa para as opiniões bobas e debatíveis
/// (abacaxi na pizza, feijão por cima ou por baixo do arroz…), sempre
/// sem ataque a pessoas/grupos, política partidária, religião ou
/// clichê adulto; `misto` mistura tudo. O sorteio não repete prompt
/// na partida (nem entre revanches, enquanto houver inédito).
library;

/// Um prompt sorteável de um quadro.
class FrasePrompt {
  const FrasePrompt(
    this.texto,
    this.categoria, {
    this.formato = 'completar',
    this.polemica = false,
  });

  /// Texto do desafio (frase incompleta, cena, situação…).
  final String texto;

  /// Categoria temática exibida no card da rodada.
  final String categoria;

  /// Id do quadro ([FraseFormato.id]) a que este prompt pertence.
  final String formato;

  /// Opinião polêmica leve: fora do clima família, presente no misto
  /// e protagonista no clima polêmico.
  final bool polemica;
}

/// Um quadro do programa: regra, tempo e limite próprios.
class FraseFormato {
  const FraseFormato({
    required this.id,
    required this.nome,
    required this.regra,
    required this.limiteCaracteres,
    this.fatorEscrita = 1,
    this.fatorVotacao = 1,
    this.umaPalavra = false,
    this.soComPolemica = false,
  });

  final String id;
  final String nome;

  /// A regra do quadro em uma frase, para a tela mostrar sem rodeio.
  final String regra;

  final int limiteCaracteres;

  /// Tempo de escrita/votação como fração do tempo base configurado
  /// (quadro rápido = fração menor). Com o padrão de 60s/30s, "uma
  /// palavra só" dá 30s para escrever e 21s para votar.
  final double fatorEscrita;
  final double fatorVotacao;

  /// Resposta precisa ser uma palavra só (validado pelo motor).
  final bool umaPalavra;

  /// Quadro só entra nos climas misto e polêmico.
  final bool soComPolemica;
}

/// Os 12 quadros do programa, na ordem "crescente de diversão" usada
/// como referência (o sorteio embaralha os do meio da partida).
const List<FraseFormato> fraseFormatos = [
  FraseFormato(
    id: 'completar',
    nome: 'Complete a frase',
    regra: 'Complete a frase do jeito mais engraçado que conseguir.',
    limiteCaracteres: 90,
  ),
  FraseFormato(
    id: 'uma-palavra',
    nome: 'Uma palavra só',
    regra: 'Responda com UMA palavra só. Só uma!',
    limiteCaracteres: 24,
    fatorEscrita: 0.5,
    fatorVotacao: 0.7,
    umaPalavra: true,
  ),
  FraseFormato(
    id: 'ultima-palavra',
    nome: 'Última palavra da frase',
    regra: 'Falta só a última palavra: escolha a mais engraçada.',
    limiteCaracteres: 24,
    fatorEscrita: 0.5,
    fatorVotacao: 0.7,
    umaPalavra: true,
  ),
  FraseFormato(
    id: 'pior-desculpa',
    nome: 'A pior desculpa',
    regra: 'Invente a desculpa mais absurda e convincente possível.',
    limiteCaracteres: 90,
    fatorEscrita: 0.85,
  ),
  FraseFormato(
    id: 'titulo-filme',
    nome: 'Título de filme',
    regra: 'Dê um título de filme para essa história.',
    limiteCaracteres: 60,
    fatorEscrita: 0.75,
    fatorVotacao: 0.85,
  ),
  FraseFormato(
    id: 'legenda-cena',
    nome: 'Legenda da cena',
    regra: 'Escreva a legenda perfeita para essa cena.',
    limiteCaracteres: 70,
    fatorEscrita: 0.85,
  ),
  FraseFormato(
    id: 'slogan-absurdo',
    nome: 'Slogan absurdo',
    regra: 'Crie o slogan de propaganda desse produto impossível.',
    limiteCaracteres: 60,
    fatorEscrita: 0.75,
    fatorVotacao: 0.85,
  ),
  FraseFormato(
    id: 'bilhete-geladeira',
    nome: 'Bilhete de geladeira',
    regra: 'Deixe o bilhete mais engraçado grudado na geladeira.',
    limiteCaracteres: 60,
    fatorEscrita: 0.65,
    fatorVotacao: 0.85,
  ),
  FraseFormato(
    id: 'letra-inventada',
    nome: 'Letra inventada',
    regra: 'Complete o verso da música inventada, rimando se der.',
    limiteCaracteres: 70,
    fatorEscrita: 0.85,
  ),
  FraseFormato(
    id: 'personagem',
    nome: 'Fale como um personagem',
    regra: 'Responda falando exatamente como esse personagem falaria.',
    limiteCaracteres: 90,
  ),
  FraseFormato(
    id: 'polemica',
    nome: 'Opinião polêmica',
    regra: 'Defenda essa opinião boba como se fosse a verdade absoluta.',
    limiteCaracteres: 90,
    soComPolemica: true,
  ),
  FraseFormato(
    id: 'mensagem-nunca',
    nome: 'A mensagem que você nunca mandaria',
    regra: 'Escreva a mensagem que você jamais teria coragem de enviar.',
    limiteCaracteres: 90,
  ),
];

/// Quadro pelo id (ou o clássico, se o id for desconhecido).
FraseFormato formatoPorId(String id) => fraseFormatos.firstWhere(
  (formato) => formato.id == id,
  orElse: () => fraseFormatos.first,
);

/// Categorias temáticas do banco, na ordem de exibição.
const List<String> fraseCategorias = [
  'Cotidiano',
  'Escola e trabalho',
  'Família',
  'Animais',
  'Comida',
  'Tecnologia',
  'Viagem e natureza',
  'Esporte e brincadeiras',
  'Romance',
  'Polêmicas leves',
];

/// Prompts do quadro clássico (completar a frase), por categoria.
const List<FrasePrompt> _frasesCompletar = [
  // Cotidiano
  FrasePrompt('O segredo para acordar cedo é…', 'Cotidiano'),
  FrasePrompt('Quando o despertador toca pela terceira vez, eu…', 'Cotidiano'),
  FrasePrompt('A pior parte de segunda-feira é…', 'Cotidiano'),
  FrasePrompt(
    'Se eu ganhasse na loteria hoje, a primeira coisa que faria seria…',
    'Cotidiano',
  ),
  FrasePrompt('Meu superpoder inútil seria…', 'Cotidiano'),
  FrasePrompt('A fila do banco só anda quando…', 'Cotidiano'),
  FrasePrompt('O Wi-Fi cai bem na hora em que…', 'Cotidiano'),
  FrasePrompt('Dormir cedo no sábado é sinal de que…', 'Cotidiano'),
  FrasePrompt('A planta da minha casa sobrevive porque…', 'Cotidiano'),
  FrasePrompt('Quando chove bem na hora de sair, eu…', 'Cotidiano'),
  FrasePrompt('O barulho mais misterioso da minha casa é…', 'Cotidiano'),
  FrasePrompt('Se minha geladeira falasse, ela diria…', 'Cotidiano'),
  FrasePrompt('A desculpa mais criativa para chegar atrasado é…', 'Cotidiano'),
  FrasePrompt('Meu talento escondido que ninguém valoriza é…', 'Cotidiano'),
  FrasePrompt('Quando o celular fica com 1% de bateria, eu…', 'Cotidiano'),
  FrasePrompt('A visita só vai embora quando…', 'Cotidiano'),
  FrasePrompt('O vizinho sempre aparece bem na hora em que…', 'Cotidiano'),
  FrasePrompt('Se eu fosse invisível por um dia, eu…', 'Cotidiano'),
  FrasePrompt('A pior invenção da humanidade é…', 'Cotidiano'),
  FrasePrompt('Quando ninguém está olhando, eu…', 'Cotidiano'),
  FrasePrompt('O trânsito só trava quando…', 'Cotidiano'),
  FrasePrompt('Minha maior conquista adulta até hoje foi…', 'Cotidiano'),
  FrasePrompt('O plano perfeito para o domingo é…', 'Cotidiano'),
  FrasePrompt('Quando o alarme toca no feriado, eu…', 'Cotidiano'),
  FrasePrompt('A gaveta da bagunça guarda…', 'Cotidiano'),

  // Escola e trabalho
  FrasePrompt('A prova estava tão difícil que…', 'Escola e trabalho'),
  FrasePrompt('O professor só chama meu nome quando…', 'Escola e trabalho'),
  FrasePrompt('Na reunião que podia ser um e-mail, eu…', 'Escola e trabalho'),
  FrasePrompt('O trabalho em grupo sempre sobra para…', 'Escola e trabalho'),
  FrasePrompt(
    'Quando o chefe diz "é rapidinho", significa…',
    'Escola e trabalho',
  ),
  FrasePrompt('A merenda da escola era famosa por…', 'Escola e trabalho'),
  FrasePrompt('Estudar na véspera da prova é igual a…', 'Escola e trabalho'),
  FrasePrompt('O aluno que senta na frente sempre…', 'Escola e trabalho'),
  FrasePrompt('Se a impressora falasse, ela diria…', 'Escola e trabalho'),
  FrasePrompt(
    'A apresentação de slides travou bem na parte em que…',
    'Escola e trabalho',
  ),
  FrasePrompt('Meu caderno é organizado igual a…', 'Escola e trabalho'),
  FrasePrompt(
    'Quando acaba o café no escritório, acontece…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'A lição de casa comeu meu cachorro porque…',
    'Escola e trabalho',
  ),
  FrasePrompt('O recreio era o momento de…', 'Escola e trabalho'),
  FrasePrompt(
    'Se eu fosse diretor da escola por um dia, eu…',
    'Escola e trabalho',
  ),
  FrasePrompt('A segunda-feira no trabalho começa com…', 'Escola e trabalho'),
  FrasePrompt(
    'O grupo do trabalho no WhatsApp só serve para…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'Quando o sistema cai no fim do expediente, eu…',
    'Escola e trabalho',
  ),
  FrasePrompt('A cola mais criativa que já vi foi…', 'Escola e trabalho'),
  FrasePrompt(
    'Meu chefe acha que eu trabalho melhor quando…',
    'Escola e trabalho',
  ),
  FrasePrompt('A formatura só fica boa depois que…', 'Escola e trabalho'),
  FrasePrompt('Se notas fossem dinheiro, eu estaria…', 'Escola e trabalho'),
  FrasePrompt('O lanche da cantina só perde para…', 'Escola e trabalho'),
  FrasePrompt(
    'Quando a aula acaba cinco minutos antes, todo mundo…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'O e-mail marcado como urgente geralmente é sobre…',
    'Escola e trabalho',
  ),

  // Família
  FrasePrompt('Minha mãe sempre sabe quando eu…', 'Família'),
  FrasePrompt('O churrasco de família só começa depois que…', 'Família'),
  FrasePrompt('A tia que pergunta do futuro sempre aparece quando…', 'Família'),
  FrasePrompt('Meu pai conserta qualquer coisa com…', 'Família'),
  FrasePrompt('A avó acredita que chá resolve…', 'Família'),
  FrasePrompt('Na foto de família, sempre tem alguém…', 'Família'),
  FrasePrompt('O primo mais novo sempre ganha porque…', 'Família'),
  FrasePrompt('Quando a mãe chama pelo nome completo, é porque…', 'Família'),
  FrasePrompt('A sobremesa da avó é tão boa que…', 'Família'),
  FrasePrompt('Meu irmão mais velho me ensinou a…', 'Família'),
  FrasePrompt('A reunião de família termina sempre com…', 'Família'),
  FrasePrompt('Se minha família fosse um filme, o título seria…', 'Família'),
  FrasePrompt('O cachorro da família manda mais que…', 'Família'),
  FrasePrompt('Minha mãe guarda pote de sorvete para…', 'Família'),
  FrasePrompt('O tio do pavê só aparece para…', 'Família'),
  FrasePrompt('Quando falta luz em casa, a família…', 'Família'),
  FrasePrompt('A receita secreta da família leva…', 'Família'),
  FrasePrompt('Meu avô conta a mesma história sempre que…', 'Família'),
  FrasePrompt('A briga pelo controle remoto só acaba quando…', 'Família'),
  FrasePrompt('Se eu fosse o filho favorito, eu…', 'Família'),
  FrasePrompt('A mala da minha mãe tem sempre…', 'Família'),
  FrasePrompt('O almoço de domingo só termina quando…', 'Família'),
  FrasePrompt('A foto antiga da família prova que…', 'Família'),
  FrasePrompt(
    'Quando a avó diz "come só mais um pouquinho", significa…',
    'Família',
  ),
  FrasePrompt('O primo que mora longe sempre volta com…', 'Família'),

  // Animais
  FrasePrompt(
    'Se meu cachorro pudesse falar, a primeira coisa que diria seria…',
    'Animais',
  ),
  FrasePrompt('O gato derruba o copo só para…', 'Animais'),
  FrasePrompt('A galinha atravessou a rua porque…', 'Animais'),
  FrasePrompt('Se os animais tivessem reunião, o chefe seria…', 'Animais'),
  FrasePrompt('Meu peixe de aquário julga todo mundo quando…', 'Animais'),
  FrasePrompt('O papagaio aprendeu a repetir…', 'Animais'),
  FrasePrompt('Se eu fosse um animal por um dia, seria…', 'Animais'),
  FrasePrompt('A formiga carrega a folha pensando que…', 'Animais'),
  FrasePrompt('O cavalo só corre quando…', 'Animais'),
  FrasePrompt('Se as abelhas fizessem greve, o mel…', 'Animais'),
  FrasePrompt('Meu cachorro late para o carteiro porque…', 'Animais'),
  FrasePrompt('A tartaruga venceu a corrida porque…', 'Animais'),
  FrasePrompt('Se o leão fosse vegetariano, ele…', 'Animais'),
  FrasePrompt('O macaco roubou minha banana e ainda…', 'Animais'),
  FrasePrompt('A coruja fica acordada a noite toda para…', 'Animais'),
  FrasePrompt('Se os pinguins usassem roupa, eles…', 'Animais'),
  FrasePrompt('Meu gato dorme 18 horas porque…', 'Animais'),
  FrasePrompt('A vaca olha para a gente como se…', 'Animais'),
  FrasePrompt('Se o tubarão fosse bonzinho, ele…', 'Animais'),
  FrasePrompt('O esquilo esconde as nozes e depois…', 'Animais'),
  FrasePrompt('A aranha da parede já viu coisas como…', 'Animais'),
  FrasePrompt('Se eu pudesse ter um animal exótico, escolheria…', 'Animais'),
  FrasePrompt('Se o cachorro tivesse um emprego, ele seria…', 'Animais'),
  FrasePrompt('A capivara é a prova viva de que…', 'Animais'),
  FrasePrompt('Quando o gato encara o nada, ele está vendo…', 'Animais'),

  // Comida
  FrasePrompt('Pizza com abacaxi é…', 'Comida'),
  FrasePrompt('O segredo do feijão da vovó é…', 'Comida'),
  FrasePrompt('Quando a fome aperta de madrugada, eu…', 'Comida'),
  FrasePrompt('Bolo de cenoura sem cobertura é igual a…', 'Comida'),
  FrasePrompt('A pipoca do cinema custa caro porque…', 'Comida'),
  FrasePrompt('Se eu fosse um tempero, seria…', 'Comida'),
  FrasePrompt('O brigadeiro da festa some primeiro porque…', 'Comida'),
  FrasePrompt('Comer salada na segunda-feira dura até…', 'Comida'),
  FrasePrompt('A coxinha perfeita precisa ter…', 'Comida'),
  FrasePrompt('Se o chocolate acabasse no mundo, eu…', 'Comida'),
  FrasePrompt('O café só faz efeito depois que…', 'Comida'),
  FrasePrompt('Açaí com farinha é…', 'Comida'),
  FrasePrompt('Quando a mãe faz macarrão, sobra sempre…', 'Comida'),
  FrasePrompt('O pastel da feira é melhor quando…', 'Comida'),
  FrasePrompt('Se eu abrisse um restaurante, o prato da casa seria…', 'Comida'),
  FrasePrompt('A geladeira de madrugada guarda o segredo de…', 'Comida'),
  FrasePrompt('Queijo coalho na praia combina com…', 'Comida'),
  FrasePrompt('O pudim sem furinhos é…', 'Comida'),
  FrasePrompt('Quando o bolo sola, a culpa é de…', 'Comida'),
  FrasePrompt('A farofa só fica boa com…', 'Comida'),
  FrasePrompt('Se a pimenta falasse, ela diria…', 'Comida'),
  FrasePrompt('O churrasco perfeito precisa de…', 'Comida'),
  FrasePrompt('O miojo da madrugada tem gosto de…', 'Comida'),
  FrasePrompt(
    'Se a feijoada fosse uma festa, o convidado de honra seria…',
    'Comida',
  ),
  FrasePrompt('A última fatia de pizza sempre vai para…', 'Comida'),

  // Tecnologia
  FrasePrompt('Meu celular sabe mais de mim do que…', 'Tecnologia'),
  FrasePrompt('A senha que eu sempre esqueço é a do…', 'Tecnologia'),
  FrasePrompt('Quando o aplicativo atualiza, ele sempre…', 'Tecnologia'),
  FrasePrompt(
    'Se a inteligência artificial fosse minha amiga, ela…',
    'Tecnologia',
  ),
  FrasePrompt(
    'O grupo da família no WhatsApp manda bom dia com…',
    'Tecnologia',
  ),
  FrasePrompt('A bateria acaba bem na hora de…', 'Tecnologia'),
  FrasePrompt(
    'Se eu pudesse deletar um aplicativo da humanidade, seria…',
    'Tecnologia',
  ),
  FrasePrompt(
    'O robô aspirador da casa tem vida própria porque…',
    'Tecnologia',
  ),
  FrasePrompt('Quando a internet volta, todo mundo…', 'Tecnologia'),
  FrasePrompt('Meu histórico de busca revelaria que eu…', 'Tecnologia'),
  FrasePrompt('A impressora só funciona quando…', 'Tecnologia'),
  FrasePrompt('Se os emojis falassem, o mais usado diria…', 'Tecnologia'),
  FrasePrompt(
    'O despertador do celular é meu maior inimigo porque…',
    'Tecnologia',
  ),
  FrasePrompt('Quando o vídeo trava no melhor momento, eu…', 'Tecnologia'),
  FrasePrompt('A câmera do celular sempre abre na hora de…', 'Tecnologia'),
  FrasePrompt('Se eu fosse um aplicativo, seria o que…', 'Tecnologia'),
  FrasePrompt('O carregador some sempre quando…', 'Tecnologia'),
  FrasePrompt('A reunião online sempre tem alguém que…', 'Tecnologia'),
  FrasePrompt('Meu computador faz barulho de avião quando…', 'Tecnologia'),
  FrasePrompt(
    'Se a senha do Wi-Fi fosse um segredo de Estado, ela…',
    'Tecnologia',
  ),
  FrasePrompt('O autocorretor já me fez passar vergonha quando…', 'Tecnologia'),
  FrasePrompt('Quando o celular cai no chão, o coração…', 'Tecnologia'),
  FrasePrompt('Quando o Wi-Fi do vizinho aparece, eu…', 'Tecnologia'),
  FrasePrompt('A foto de perfil da minha mãe é…', 'Tecnologia'),
  FrasePrompt(
    'Se o celular tivesse sentimentos, ele reclamaria de…',
    'Tecnologia',
  ),

  // Viagem e natureza
  FrasePrompt('Na mala de viagem, nunca pode faltar…', 'Viagem e natureza'),
  FrasePrompt('O GPS recalculando a rota significa que…', 'Viagem e natureza'),
  FrasePrompt('Se eu morasse numa ilha deserta, levaria…', 'Viagem e natureza'),
  FrasePrompt('A praia perfeita precisa ter…', 'Viagem e natureza'),
  FrasePrompt('Quando o avião balança um pouquinho, eu…', 'Viagem e natureza'),
  FrasePrompt('O pôr do sol fica mais bonito com…', 'Viagem e natureza'),
  FrasePrompt('Se as árvores pudessem andar, elas…', 'Viagem e natureza'),
  FrasePrompt('Acampar é ótimo até a hora de…', 'Viagem e natureza'),
  FrasePrompt('A cachoeira gelada cura qualquer…', 'Viagem e natureza'),
  FrasePrompt(
    'Se eu fosse um explorador, meu mapa teria…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'O hotel cinco estrelas dos meus sonhos tem…',
    'Viagem e natureza',
  ),
  FrasePrompt('Quando a estrada acaba, a gente…', 'Viagem e natureza'),
  FrasePrompt('A lua cheia deixa todo mundo meio…', 'Viagem e natureza'),
  FrasePrompt(
    'Se o rio pudesse contar histórias, ele falaria de…',
    'Viagem e natureza',
  ),
  FrasePrompt('Viajar de ônibus por 12 horas ensina que…', 'Viagem e natureza'),
  FrasePrompt(
    'O souvenir mais inútil que já comprei foi…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Se eu pudesse voar, o primeiro lugar seria…',
    'Viagem e natureza',
  ),
  FrasePrompt('A montanha mais alta do mundo guarda…', 'Viagem e natureza'),
  FrasePrompt('Quando chove na praia, o plano B é…', 'Viagem e natureza'),
  FrasePrompt('O mapa do tesouro sempre começa em…', 'Viagem e natureza'),
  FrasePrompt(
    'Se a floresta tivesse um porteiro, ele diria…',
    'Viagem e natureza',
  ),
  FrasePrompt('A foto de viagem perfeita precisa de…', 'Viagem e natureza'),
  FrasePrompt('Dormir numa rede ouvindo o mar é igual a…', 'Viagem e natureza'),
  FrasePrompt('Se eu fosse um guia turístico, mostraria…', 'Viagem e natureza'),
  FrasePrompt(
    'A estrada de terra só fica boa depois que…',
    'Viagem e natureza',
  ),

  // Esporte e brincadeiras
  FrasePrompt(
    'O gol mais bonito da história foi feito com…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Se eu fosse campeão olímpico, seria em…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt('A pelada de domingo só acaba quando…', 'Esporte e brincadeiras'),
  FrasePrompt('O juiz apitou pênalti porque viu…', 'Esporte e brincadeiras'),
  FrasePrompt('Esconde-esconde fica difícil quando…', 'Esporte e brincadeiras'),
  FrasePrompt(
    'Se a bola pudesse falar, ela reclamaria de…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O troféu mais estranho que já ganhei foi…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt('Correr atrás do ônibus conta como…', 'Esporte e brincadeiras'),
  FrasePrompt('A torcida só fica quieta quando…', 'Esporte e brincadeiras'),
  FrasePrompt(
    'Se eu inventasse um esporte, ele teria…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O pega-pega na escola terminava sempre com…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt('Andar de bicicleta sem as mãos é…', 'Esporte e brincadeiras'),
  FrasePrompt(
    'A medalha de ouro dos preguiçosos iria para quem…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Se o xadrez tivesse torcida, ela gritaria…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O aquecimento antes do jogo serve para…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt('Pular corda com a turma toda exige…', 'Esporte e brincadeiras'),
  FrasePrompt(
    'A derrota mais honrosa é perder para…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Se eu fosse o técnico do time, mandaria…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O jogo de tabuleiro sempre vira briga quando…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt('Nadar no inverno é para quem…', 'Esporte e brincadeiras'),
  FrasePrompt(
    'A comemoração de gol perfeita envolve…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Se as Olimpíadas tivessem a prova de…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O recorde mundial mais bobo seria o de…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Brincar de estátua fica impossível quando…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'A final do campeonato só fica boa com…',
    'Esporte e brincadeiras',
  ),

  // Romance (leve, para todo mundo)
  FrasePrompt('O primeiro encontro perfeito termina com…', 'Romance'),
  FrasePrompt('Se eu fosse escrever um bilhete de amor, diria…', 'Romance'),
  FrasePrompt('A cantada mais furada que já ouvi foi…', 'Romance'),
  FrasePrompt('Meu coração acelera quando…', 'Romance'),
  FrasePrompt('O presente mais romântico e mais barato é…', 'Romance'),
  FrasePrompt('Se o amor fosse um esporte, eu seria…', 'Romance'),
  FrasePrompt('A música do nosso filme de romance seria sobre…', 'Romance'),
  FrasePrompt('Namorar é ótimo até a hora de…', 'Romance'),
  FrasePrompt('O sinal mais claro de que é amor é…', 'Romance'),
  FrasePrompt('Se eu pudesse jantar com meu crush, pediria…', 'Romance'),
  FrasePrompt('A declaração de amor mais corajosa envolve…', 'Romance'),
  FrasePrompt('Meu tipo ideal precisa gostar de…', 'Romance'),
  FrasePrompt('O frio na barriga aparece quando…', 'Romance'),
  FrasePrompt('Se Cupido errasse a flecha, acertaria…', 'Romance'),
  FrasePrompt('A foto de casal perfeita precisa ter…', 'Romance'),
  FrasePrompt('Esperar a mensagem da pessoa amada é igual a…', 'Romance'),
  FrasePrompt('O apelido carinhoso mais vergonhoso é…', 'Romance'),
  FrasePrompt('Se eu fosse o par romântico de um filme, eu…', 'Romance'),
  FrasePrompt('A serenata perfeita debaixo da janela teria…', 'Romance'),
  FrasePrompt('Amor de verdade é dividir…', 'Romance'),

  // Polêmicas leves (opinião boba e debatível, sem ofensa)
  FrasePrompt(
    'Abacaxi na pizza deveria ser proibido porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Feijão por cima do arroz é o único jeito certo porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Quem coloca ketchup na pizza merece…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Banho de manhã é melhor que banho à noite porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Celular na mesa do almoço deveria render…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Dormir com meia é coisa de gente que…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'O papel higiênico tem que sair por cima porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Quem ouve música no ônibus sem fone deveria…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Açaí de verdade se come com…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Grupo de WhatsApp com bom dia todo dia é…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Churrasco sem farofa é igual a…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Quem acorda às 5h por vontade própria é…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Filme dublado é melhor que legendado porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Colocar gelo no suco natural é…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'A segunda-feira deveria ser feriado porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Quem guarda o último pedaço de bolo é…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Miojo com ovo é alta gastronomia porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Sandália com meia deveria ser tendência porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Quem responde "kkk" seco no chat quer dizer…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Pão de queijo com café ganha de qualquer…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Lavar a louça na hora é coisa de quem…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'O ar-condicionado no 16 graus é para…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Quem lê o final do livro primeiro merece…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'Festa surpresa é uma péssima ideia porque…',
    'Polêmicas leves',
    polemica: true,
  ),
  FrasePrompt(
    'O melhor lugar do sofá é de quem…',
    'Polêmicas leves',
    polemica: true,
  ),
];

/// Prompts dos quadros especiais (12 por quadro).
const List<FrasePrompt> _frasesQuadros = [
  // Uma palavra só
  FrasePrompt(
    'Descreva a segunda-feira em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O que falta na sua vida? Uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva o Wi-Fi da sua casa em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'A comida da vovó em uma palavra:',
    'Comida',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O que você faria com um milhão? Uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva seu chefe/professor em uma palavra:',
    'Escola e trabalho',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O som mais irritante do mundo, em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Seu superpoder em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O que o gato pensa de você? Uma palavra:',
    'Animais',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva a fila do banco em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O segredo da felicidade em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Sua bateria do celular em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),

  // Última palavra da frase
  FrasePrompt(
    'Ele abriu a geladeira de madrugada e encontrou um…',
    'Comida',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A professora entrou na sala carregando um…',
    'Escola e trabalho',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'No meio do casamento, o noivo gritou…',
    'Romance',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O cachorro trouxe da rua um…',
    'Animais',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela ganhou na loteria e comprou primeiro um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O astronauta pousou na Lua e viu um…',
    'Viagem e natureza',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A avó guardava dentro do pote de biscoito um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'No gol da vitória, a torcida jogou no campo um…',
    'Esporte e brincadeiras',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ele acordou e o espelho mostrou um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A reunião começou e o chefe anunciou um…',
    'Escola e trabalho',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Debaixo da cama, a criança escondia um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O robô da casa aprendeu sozinho a…',
    'Tecnologia',
    formato: 'ultima-palavra',
  ),

  // A pior desculpa
  FrasePrompt(
    'Você atrasou 2 horas. Qual é a desculpa?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você comeu o último brigadeiro. Desculpa?',
    'Comida',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você esqueceu o aniversário da mãe. E aí?',
    'Família',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'A lição de casa sumiu. O que aconteceu?',
    'Escola e trabalho',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você dormiu na reunião. Justifique:',
    'Escola e trabalho',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'O vaso quebrou sozinho? Explique:',
    'Família',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você chegou com a roupa molhada. Por quê?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Perdeu o celular de novo. Qual é a história?',
    'Tecnologia',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'O cachorro está com a cara pintada. Quem fez?',
    'Animais',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você faltou ao jogo do time. Motivo?',
    'Esporte e brincadeiras',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'A geladeira ficou vazia. Quem foi?',
    'Comida',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você respondeu a mensagem 3 dias depois. Por quê?',
    'Tecnologia',
    formato: 'pior-desculpa',
  ),

  // Título de filme
  FrasePrompt(
    'Um gato vira prefeito da cidade. Título do filme:',
    'Animais',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A avó entra para um time de corrida. Título:',
    'Família',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O Wi-Fi some do planeta por um dia. Título:',
    'Tecnologia',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Um brigadeiro gigante ameaça a festa. Título:',
    'Comida',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O despertador ganha vida e se vinga. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Dois rivais disputam o último pão de queijo. Título:',
    'Comida',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A turma fica presa no elevador da escola. Título:',
    'Escola e trabalho',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Um peixe sonha em conhecer o mar. Título:',
    'Animais',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O vizinho barulhento tem um segredo. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A viagem de ônibus dura 3 dias. Título:',
    'Viagem e natureza',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O time perdedor treina com uma capivara. Título:',
    'Esporte e brincadeiras',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Ela se apaixona pelo entregador de pizza. Título:',
    'Romance',
    formato: 'titulo-filme',
  ),

  // Legenda da cena
  FrasePrompt(
    'Foto: o gato sentado no teclado do computador. Legenda:',
    'Animais',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a família inteira dormindo no sofá depois do almoço. Legenda:',
    'Família',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você com guarda-chuva virado pelo vento. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o cachorro com cara de quem aprontou. Legenda:',
    'Animais',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a fila gigante no primeiro dia de aula. Legenda:',
    'Escola e trabalho',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o bolo de aniversário caindo no chão. Legenda:',
    'Comida',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: todo mundo olhando o celular na mesa. Legenda:',
    'Tecnologia',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o jogador comemorando o gol contra. Legenda:',
    'Esporte e brincadeiras',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a mala que não fecha de jeito nenhum. Legenda:',
    'Viagem e natureza',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o bebê comendo espaguete com as mãos. Legenda:',
    'Família',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você acordando às 5h da manhã. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o casal dividindo um guarda-chuva minúsculo. Legenda:',
    'Romance',
    formato: 'legenda-cena',
  ),

  // Slogan absurdo
  FrasePrompt(
    'Produto: guarda-chuva com buracos. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: óculos para galinhas. Slogan:',
    'Animais',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: despertador que foge de você. Slogan:',
    'Tecnologia',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: pizza de sopa. Slogan:',
    'Comida',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: meia que some sozinha na máquina. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: aplicativo que desliga o celular dos outros. Slogan:',
    'Tecnologia',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: cadeira que abraça quem senta. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: perfume com cheiro de pão quente. Slogan:',
    'Comida',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: bicicleta sem rodas. Slogan:',
    'Esporte e brincadeiras',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: travesseiro que conta histórias. Slogan:',
    'Família',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: caneta que escreve sozinha a lição. Slogan:',
    'Escola e trabalho',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: chinelo com GPS para não se perder. Slogan:',
    'Viagem e natureza',
    formato: 'slogan-absurdo',
  ),
  // Bilhete de geladeira
  FrasePrompt(
    'Bilhete para quem comeu seu pudim:',
    'Comida',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que a visita vem aí:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para o irmão que ronca:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a louça na pia:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem usa seu carregador:',
    'Tecnologia',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete de bom dia para a família:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que o gato aprontou:',
    'Animais',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre o último pedaço de pizza:',
    'Comida',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem acorda cedo fazendo barulho:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete romântico grudado na geladeira:',
    'Romance',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a reunião de família:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete misterioso sem assinatura:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),

  // Letra inventada
  FrasePrompt(
    '"Acordei de manhã e o sol me disse…" Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"Meu coração bate forte quando você…" Complete:',
    'Romance',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"Na estrada da vida, eu só quero…" Complete:',
    'Viagem e natureza',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"O gato subiu no telhado e cantou…" Complete:',
    'Animais',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"Segunda-feira chegou e eu…" Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"Comi feijoada e depois eu…" Complete:',
    'Comida',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"Se o Wi-Fi cair, meu amor…" Complete:',
    'Tecnologia',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"A vovó fez um bolo e a turma…" Complete:',
    'Família',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"Corri atrás do ônibus e…" Complete o verso:',
    'Esporte e brincadeiras',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"No recreio da escola, eu…" Complete:',
    'Escola e trabalho',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"A chuva caiu e o meu plano…" Complete:',
    'Viagem e natureza',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '"Dancei na sala sozinho e…" Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),

  // Fale como um personagem
  FrasePrompt(
    'Como a VÓ: o neto chegou tarde em casa. Ela diz:',
    'Família',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um NARRADOR ESPORTIVO: você escovou os dentes. Narre:',
    'Esporte e brincadeiras',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um PIRATA: o tesouro era só meias velhas. Ele diz:',
    'Viagem e natureza',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um ROBÔ: ele aprendeu a sentir fome. Ele diz:',
    'Tecnologia',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um PROFESSOR: a turma não fez a lição. Ele diz:',
    'Escola e trabalho',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um BEBÊ: a papinha estava horrível. Ele "diz":',
    'Família',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um DETETIVE: sumiu o último brigadeiro. Ele diz:',
    'Comida',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um GATO: o humano sentou no seu lugar. Ele pensa:',
    'Animais',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um REI: o reino ficou sem Wi-Fi. Ele decreta:',
    'Tecnologia',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um SUPER-HERÓI: seu poder é dobrar roupa. Ele anuncia:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um EXTRATERRESTRE: ele viu um churrasco pela 1ª vez. Diz:',
    'Comida',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um POETA: ele declara amor pela pizza. Ele recita:',
    'Romance',
    formato: 'personagem',
  ),

  // Opinião polêmica (defenda o indefensável bobo)
  FrasePrompt(
    'Defenda: abacaxi na pizza é uma obra de arte porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: feijão por baixo do arroz é o certo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: dormir com meia é elegante porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: a segunda-feira é o melhor dia porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: ketchup combina com tudo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: filme dublado ganha do legendado porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: sandália com meia é alta moda porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: acordar às 5h é um prazer porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: miojo é o prato mais completo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: grupo de bom dia no WhatsApp é cultura porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: ler o final do livro primeiro é inteligente porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: ar-condicionado no 16 é o ideal porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),

  // A mensagem que você nunca mandaria
  FrasePrompt(
    'Mensagem para o chefe numa segunda-feira de manhã:',
    'Escola e trabalho',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o professor depois da prova difícil:',
    'Escola e trabalho',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a mãe pedindo para faltar na reunião de família:',
    'Família',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o vizinho barulhento às 3h da manhã:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o crush depois de 3 dias de silêncio:',
    'Romance',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o grupo da família saindo do grupo:',
    'Tecnologia',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o amigo que sempre atrasa:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o técnico depois da derrota do time:',
    'Esporte e brincadeiras',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a avó recusando o terceiro prato:',
    'Família',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o gato que derrubou o copo de novo:',
    'Animais',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o despertador na segunda-feira:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para quem comeu seu lanche na geladeira do trabalho:',
    'Comida',
    formato: 'mensagem-nunca',
  ),
];

/// Todas as frases do jogo: quadro clássico + quadros especiais.
const List<FrasePrompt> frasePrompts = [..._frasesCompletar, ..._frasesQuadros];

/// Quantos prompts existem por quadro (para guia e testes).
Map<String, int> get fraseContagemPorFormato => {
  for (final formato in fraseFormatos)
    formato.id: frasePrompts.where((p) => p.formato == formato.id).length,
};

/// Quantos prompts existem por categoria temática.
Map<String, int> get fraseContagemPorCategoria => {
  for (final categoria in fraseCategorias)
    categoria: frasePrompts.where((p) => p.categoria == categoria).length,
};

/// Respostas automáticas do **Robô da Mansão** (48), usadas quando um
/// jogador não envia a resposta a tempo. Entram na votação como qualquer
/// outra; só a mais votada do robô pontua, e só metade dos pontos, para
/// ele não dominar a turma (mas ainda pode vencer, para vergonha geral).
const List<String> roboRespostas = [
  'foi o mordomo, com certeza.',
  'culpa do Wi-Fi.',
  'eu nem estava lá, mas apoio.',
  'isso aí é segredo da mansão.',
  'pergunta para o gato.',
  'só depois do café.',
  'foi sem querer querendo.',
  'a culpa é da segunda-feira.',
  'ninguém viu, ninguém sabe.',
  'isso rende um filme.',
  'melhor não comentar.',
  'foi o destino (e um pouco de preguiça).',
  'a avó já sabia.',
  'isso é trabalho para o Robô da Mansão.',
  'confia, vai dar certo.',
  'só quem viveu sabe.',
  'foi por uma boa causa: lanche.',
  'o plano era perfeito até aqui.',
  'isso merece um troféu de papelão.',
  'eu li no grupo da família.',
  'a resposta está na geladeira.',
  'foi o vizinho, sempre é o vizinho.',
  'isso aí nem o detetive resolve.',
  'porque sim, ué.',
  'isso aí foi ideia do gato.',
  'anota aí: culpa da gravidade.',
  'eu vi, mas não conto.',
  'só depois da sobremesa.',
  'o mordomo aprova essa versão.',
  'isso merece replay em câmera lenta.',
  'foi o vento, ele sempre apronta.',
  'isso aí estava no manual da mansão.',
  'pergunta de novo depois do almoço.',
  'eu culpo a gaveta da bagunça.',
  'isso merece uma placa na parede.',
  'foi estratégia, confia.',
  'o gato viu tudo e aprovou.',
  'isso aí nem a avó explica.',
  'só acontece nas segundas-feiras.',
  'foi um teste, vocês passaram.',
  'a mansão inteira ouviu isso.',
  'isso rende capítulo de novela.',
  'eu estava carregando a bateria.',
  'culpa do despertador, de novo.',
  'isso aí foi obra do acaso.',
  'anota: nunca mais na sexta-feira.',
  'o mordomo jura que não foi ele.',
  'isso merece biscoito de prêmio.',
];

/// Respostas do robô por quadro: cada quadro pede um tipo de texto
/// (uma palavra só, título, slogan…), então o robô tem repertório
/// próprio para não entregar o disfarce. Quadros sem lista usam
/// [roboRespostas].
const Map<String, List<String>> roboRespostasPorFormato = {
  'uma-palavra': [
    'caos.',
    'soneca.',
    'Wi-Fi.',
    'brigadeiro.',
    'socorro.',
    'segunda-feira.',
    'preguiça.',
    'lanche.',
    'mistério.',
    'capivara.',
  ],
  'ultima-palavra': [
    'pinguim.',
    'brigadeiro.',
    'segredo.',
    'trombone.',
    'unicórnio.',
    'paradoxo.',
    'sanduba.',
    'fantasma.',
    'abacaxi.',
    'troféu.',
  ],
  'pior-desculpa': [
    'o gato escondeu meu despertador no telhado.',
    'fui abduzido por uma fila de banco.',
    'meu chinelo fugiu e eu fui atrás dele.',
    'a geladeira me chamou para uma reunião urgente.',
    'o trânsito estava ensaiando uma coreografia.',
    'meu Wi-Fi entrou de férias sem avisar.',
    'fiquei preso num abraço da avó, sem saída.',
    'o mordomo trocou todos os relógios da casa.',
  ],
  'titulo-filme': [
    'O Retorno do Brigadeiro Perdido',
    'Capivara: A Missão',
    'Segunda-feira Nunca Mais',
    'O Mistério da Meia Sumida',
    'Vovó Turbo 2: A Vingança',
    'Sem Wi-Fi, Sem Piedade',
    'O Último Pedaço de Pizza',
    'Dormindo no Ponto',
  ],
  'legenda-cena': [
    'eu avisei, mas ninguém ouve o robô.',
    'segunda-feira, o filme.',
    'isso aqui vai render história no almoço de domingo.',
    'a cara de quem viu a fatura do cartão.',
    'ninguém viu nada, segue o jogo.',
    'o antes e depois que ninguém pediu.',
    'pura elegância, zero arrependimento.',
    'foi o gato. sempre é o gato.',
  ],
  'slogan-absurdo': [
    'porque o normal já era!',
    'compre um, leve o problema junto!',
    'o futuro chegou, e ele é estranho!',
    'satisfação garantida ou seu tédio de volta!',
    'tão bom que nem a gente entende!',
    'o produto que sua avó aprovaria!',
    'inovação que ninguém pediu!',
    'experimente uma vez, conte para sempre!',
  ],
  'bilhete-geladeira': [
    'quem pegou meu pudim: eu sei onde você mora. (aqui)',
    'não mexer: é do robô. assinado: o robô.',
    'a louça não se lava sozinha. já testei.',
    'reunião de família domingo. tragam sobremesa e paciência.',
    'o gato aprontou de novo. boa sorte.',
    'último pedaço de pizza é de quem chegar primeiro. valendo!',
    'bom dia! café na garrafa e vergonha nenhuma.',
    'sumiu meu carregador. recompensa: um abraço.',
  ],
  'letra-inventada': [
    'e dançou até o sol nascer de novo.',
    'com um prato de brigadeiro na mão.',
    'e a turma inteira cantou junto.',
    'sem Wi-Fi, sem rumo, sem vergonha.',
    'e o gato virou o astro do show.',
    'na batida do coração da vovó.',
    'e todo mundo esqueceu a segunda-feira.',
    'com farofa, alegria e confete.',
  ],
  'personagem': [
    'meu neto, senta aqui que a vó fez bolo e sermão.',
    'ELE VAI, ELE VAI… E TROPEÇA NA PRÓPRIA ELEGÂNCIA!',
    'arrr, esse tesouro não paga nem o aluguel do navio!',
    'bip. fome detectada. iniciando modo sanduíche.',
    'quem não fez a lição, levanta a mão e a criatividade.',
    'foi o mordomo, no salão, com a colher de brigadeiro.',
    'humanos… tão previsíveis, tão fofos.',
    'decreto real: ninguém fica sem lanche neste reino!',
  ],
  'polemica': [
    'e quem discorda nunca provou direito, simples assim.',
    'a ciência do meu paladar já provou isso faz tempo.',
    'tradição é tradição, o resto é invenção da internet.',
    'quem não gosta é porque ainda não teve coragem de tentar.',
    'isso separa os fracos dos que têm paladar de verdade.',
    'minha avó fazia assim e ela nunca errou em nada.',
    'o debate acabou: meu gosto é o argumento final.',
    'daqui a cem anos vão me dar razão, anotem aí.',
  ],
  'mensagem-nunca': [
    'oi, só passando para dizer que a reunião podia ser um cochilo.',
    'professor, a prova estava ótima… para quem estudou outra matéria.',
    'mãe, amo a família, mas domingo eu vou fingir que viajei.',
    'vizinho, seu karaokê às 3h merece um troféu. de silêncio.',
    'oi sumido(a), meu orgulho pediu para eu não mandar isso.',
    'família, saí do grupo mas levo o amor e os memes comigo.',
    'amigo, você atrasa tanto que já virou fuso horário próprio.',
    'vó, o terceiro prato é lindo, mas eu já virei o próprio pudim.',
  ],
};
