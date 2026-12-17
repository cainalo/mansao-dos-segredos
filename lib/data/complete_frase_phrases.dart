/// Banco de frases do jogo **Complete a frase**.
///
/// Frases incompletas engraçadas em pt-BR, para todo mundo, sem clichês
/// adultos, organizadas por categoria. O sorteio da partida embaralha o
/// baralho e tira sem repetição.
library;

/// Uma frase incompleta para os jogadores completarem.
class FrasePrompt {
  const FrasePrompt(this.texto, this.categoria);

  /// Texto incompleto, terminando em reticências.
  final String texto;

  /// Categoria exibida no card da rodada.
  final String categoria;
}

/// Categorias do banco, na ordem de exibição.
const List<String> fraseCategorias = [
  'Cotidiano',
  'Escola e trabalho',
  'Família',
  'Animais',
  'Comida',
  'Tecnologia',
];

/// Todas as frases do jogo (150: 25 por categoria).
const List<FrasePrompt> frasePrompts = [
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
];

/// Respostas automáticas do **Robô da Mansão**, usadas quando um jogador
/// não envia a resposta a tempo. Entram na votação como qualquer outra e
/// o robô acumula pontos no placar (para vergonha geral se ele vencer).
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
];
