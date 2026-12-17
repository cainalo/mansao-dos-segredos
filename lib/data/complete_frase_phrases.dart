/// Banco de frases e quadros do jogo **Complete a frase**.
///
/// A partida é um programa de TV: cada rodada é um **quadro** diferente
/// ([fraseFormatos]) — completar a frase, uma palavra só, a pior
/// desculpa, título de filme, legenda, slogan absurdo, falar como um
/// personagem, opinião polêmica leve, letra inventada, bilhete de
/// geladeira, a mensagem que você nunca mandaria e a **rodada
/// tripla** (três itens de uma vez). Cada quadro tem regra própria,
/// tempo próprio e limite de caracteres.
///
/// Parte do banco brinca com o próprio grupo: prompts com
/// [FrasePrompt.comNome] trazem o marcador `{nome}` no texto, que o
/// motor substitui pelo nome de um participante real da partida
/// (ex.: “Coisas que {nome} faz quando acorda:”).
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
    this.comNome = false,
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

  /// O texto traz o marcador `{nome}`, substituído pelo motor pelo
  /// nome de um participante real da partida. Todo prompt com
  /// [comNome] contém exatamente um `{nome}`; nenhum outro contém.
  final bool comNome;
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
    this.itens = 1,
  });

  final String id;
  final String nome;

  /// A regra do quadro em uma frase, para a tela mostrar sem rodeio.
  final String regra;

  /// Limite de caracteres da resposta (por item, quando [itens] > 1).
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

  /// Quantos itens a resposta tem (1 na maioria dos quadros; 3 na
  /// rodada tripla, um item por campo).
  final int itens;
}

/// Os 13 quadros do programa, na ordem "crescente de diversão" usada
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
  FraseFormato(
    id: 'tripla',
    nome: 'Rodada tripla',
    regra:
        'Escreva três itens — um em cada campo. O trio mais engraçado vence!',
    limiteCaracteres: 40,
    fatorEscrita: 1.4,
    fatorVotacao: 1.2,
    itens: 3,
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

/// Todas as frases do jogo, quadro a quadro (o clássico primeiro).
const List<FrasePrompt> frasePrompts = [
  // ===== Complete a frase (221) =====
  FrasePrompt(
    'Coisas que {nome} faz quando acorda:',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse prefeito por um dia, a primeira lei seria…',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt('O talento mais inútil de {nome} é…', 'Cotidiano', comNome: true),
  FrasePrompt(
    'Quando {nome} diz “já estou chegando”, na verdade ainda está…',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} ganhasse na loteria, a compra mais besta seria…',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt(
    'A desculpa oficial de {nome} para não lavar a louça é…',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt(
    'O plano de aposentadoria de {nome} envolve…',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse um eletrodoméstico, seria um… porque…',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt(
    'O que {nome} faz quando ninguém está olhando:',
    'Cotidiano',
    comNome: true,
  ),
  FrasePrompt('A gaveta da bagunça de casa guarda, no fundo, um…', 'Cotidiano'),
  FrasePrompt(
    'O despertador toca, eu desligo e negocio comigo mesmo…',
    'Cotidiano',
  ),
  FrasePrompt(
    'Segunda-feira de manhã, meu cérebro funciona igual a…',
    'Cotidiano',
  ),
  FrasePrompt('A fila anda rápido justamente quando eu…', 'Cotidiano'),
  FrasePrompt(
    'Se eu pudesse trocar de lugar com meu travesseiro, eu…',
    'Cotidiano',
  ),
  FrasePrompt('O barulho que a geladeira faz de madrugada é ela…', 'Cotidiano'),
  FrasePrompt(
    'Quando falta luz, a primeira coisa que todo mundo faz é…',
    'Cotidiano',
  ),
  FrasePrompt('Minha planta sobrevive à base de…', 'Cotidiano'),
  FrasePrompt('O vizinho resolveu furar a parede bem na hora de…', 'Cotidiano'),
  FrasePrompt(
    'Se a minha sombra pudesse pedir demissão, ela diria…',
    'Cotidiano',
  ),
  FrasePrompt(
    'A visita que não vai embora só entende a indireta quando…',
    'Cotidiano',
  ),
  FrasePrompt('Meu superpoder inútil seria conseguir…', 'Cotidiano'),
  FrasePrompt('Dormir cedo no sábado virou meu esporte porque…', 'Cotidiano'),
  FrasePrompt(
    'Quando o chuveiro fica gelado no meio do banho, eu…',
    'Cotidiano',
  ),
  FrasePrompt('A pior hora para o celular tocar é bem quando…', 'Cotidiano'),
  FrasePrompt(
    'Se eu fosse invisível por uma hora, a primeira travessura seria…',
    'Cotidiano',
  ),
  FrasePrompt('O sofá me prende com a força de…', 'Cotidiano'),
  FrasePrompt(
    'Se {nome} fosse o professor por um dia, a primeira regra seria…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'A desculpa de {nome} quando a lição some é…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'Na apresentação em grupo, {nome} sempre fica com a parte de…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse o chefe, a reunião de segunda começaria com…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'O caderno de {nome} é organizado igual a…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'Quando {nome} diz “estudei bastante”, quer dizer que…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'O lanche que {nome} esconde na mochila é…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} ganhasse um troféu na escola/trabalho, seria por…',
    'Escola e trabalho',
    comNome: true,
  ),
  FrasePrompt(
    'A prova estava tão difícil que até o professor…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'Quando o chefe fala “é rapidinho”, já sei que vou…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'O trabalho em grupo sempre sobra para quem…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'A impressora decide travar exatamente quando…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'Estudar na véspera da prova é igual a tentar…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'O aluno da frente sempre sabe a resposta porque…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'Na reunião que podia ser um e-mail, eu finjo que anoto…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'Se notas virassem dinheiro, eu estaria morando…',
    'Escola e trabalho',
  ),
  FrasePrompt('O recreio era o momento sagrado de…', 'Escola e trabalho'),
  FrasePrompt('A merenda da escola tinha fama de…', 'Escola e trabalho'),
  FrasePrompt(
    'Quando acaba o café no escritório, o clima vira…',
    'Escola e trabalho',
  ),
  FrasePrompt('Meu chefe acha que eu rendo mais quando…', 'Escola e trabalho'),
  FrasePrompt('A cola mais criativa que já vi envolvia…', 'Escola e trabalho'),
  FrasePrompt(
    'Se eu fosse diretor da escola, o recreio duraria…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'O grupo do trabalho no WhatsApp só serve para…',
    'Escola e trabalho',
  ),
  FrasePrompt(
    'A apresentação travou bem no slide em que…',
    'Escola e trabalho',
  ),
  FrasePrompt('Formatura boa é aquela que termina com…', 'Escola e trabalho'),
  FrasePrompt(
    'Na casa de {nome}, quem manda de verdade é…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse o filho favorito, o privilégio seria…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'A mãe de {nome} chama pelo nome completo quando…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'No churrasco, {nome} é a pessoa encarregada de…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'Se a família de {nome} fosse uma novela, o vilão seria…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'O segredo que a avó de {nome} guarda na bolsa é…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'Quando {nome} visita a avó, sai de lá carregando…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} herdasse a casa da família, a primeira reforma seria…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'O primo de {nome} que mora longe sempre volta trazendo…',
    'Família',
    comNome: true,
  ),
  FrasePrompt(
    'Minha mãe sabe que eu aprontei só pelo jeito que eu…',
    'Família',
  ),
  FrasePrompt('O tio do pavê só aparece para fazer a piada e…', 'Família'),
  FrasePrompt('A avó acredita que chá de boldo resolve até…', 'Família'),
  FrasePrompt(
    'Na foto de família, sempre tem alguém piscando e outro…',
    'Família',
  ),
  FrasePrompt(
    'Meu pai conserta qualquer coisa com fita isolante e…',
    'Família',
  ),
  FrasePrompt(
    'Quando a mãe diz “come só mais um pouquinho”, ela quer dizer…',
    'Família',
  ),
  FrasePrompt(
    'A sobremesa da avó é tão boa que a família briga por…',
    'Família',
  ),
  FrasePrompt('O cachorro da família dorme no melhor lugar porque…', 'Família'),
  FrasePrompt('Minha mãe guarda pote de sorvete cheio de…', 'Família'),
  FrasePrompt(
    'A briga pelo controle remoto só acaba quando alguém…',
    'Família',
  ),
  FrasePrompt('O almoço de domingo só termina de verdade quando…', 'Família'),
  FrasePrompt('Meu avô conta a mesma história toda vez que alguém…', 'Família'),
  FrasePrompt('A mala da minha mãe tem sempre, por precaução, um…', 'Família'),
  FrasePrompt('Quando falta luz, minha família se reúne para…', 'Família'),
  FrasePrompt(
    'A receita secreta da família leva um ingrediente que ninguém admite:',
    'Família',
  ),
  FrasePrompt(
    'Se minha família fosse um time, eu jogaria na posição de…',
    'Família',
  ),
  FrasePrompt(
    'A visita de parente distante sempre termina com alguém oferecendo…',
    'Família',
  ),
  FrasePrompt(
    'Se {nome} fosse um animal, seria um… porque…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'O cachorro de {nome} faz cara de julgamento quando…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'Se o gato de {nome} pudesse falar, a primeira reclamação seria…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'Na reunião dos animais, {nome} seria escolhido para…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'O animal que mais combina com o humor de {nome} de manhã é…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} adotasse um animal exótico, escolheria um…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'O papagaio da casa de {nome} aprendeu a repetir…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse treinador de capivaras, ensinaria elas a…',
    'Animais',
    comNome: true,
  ),
  FrasePrompt(
    'Se meu cachorro pudesse falar, ele me denunciaria por…',
    'Animais',
  ),
  FrasePrompt('O gato derruba o copo da mesa só para provar que…', 'Animais'),
  FrasePrompt('A capivara é a prova viva de que a calma vence…', 'Animais'),
  FrasePrompt(
    'Quando o gato encara o nada fixamente, ele está vendo…',
    'Animais',
  ),
  FrasePrompt('Se as abelhas entrassem em greve, o mel viraria…', 'Animais'),
  FrasePrompt('A galinha atravessou a rua fugindo de…', 'Animais'),
  FrasePrompt('Meu peixe de aquário me julga toda vez que eu…', 'Animais'),
  FrasePrompt(
    'Se o leão resolvesse virar vegetariano, o cardápio seria…',
    'Animais',
  ),
  FrasePrompt(
    'A formiga carrega uma folha dez vezes maior pensando…',
    'Animais',
  ),
  FrasePrompt('O macaco roubou minha banana e ainda fez cara de…', 'Animais'),
  FrasePrompt('Se os pinguins usassem roupa, o desfile seria de…', 'Animais'),
  FrasePrompt(
    'A tartaruga venceu a corrida porque a lebre parou para…',
    'Animais',
  ),
  FrasePrompt('Se o tubarão fosse bonzinho, ele trabalharia como…', 'Animais'),
  FrasePrompt('A coruja passa a noite acordada vigiando…', 'Animais'),
  FrasePrompt(
    'Se eu pudesse ter um dinossauro de estimação, ele dormiria…',
    'Animais',
  ),
  FrasePrompt(
    'O esquilo esconde as nozes e depois esquece igual a quem…',
    'Animais',
  ),
  FrasePrompt('A aranha do canto do teto já presenciou cenas como…', 'Animais'),
  FrasePrompt(
    'Se os cachorros tivessem carteira de trabalho, o meu seria…',
    'Animais',
  ),
  FrasePrompt(
    'O prato que {nome} faria para impressionar alguém é…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} abrisse um restaurante, o prato da casa seria…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'A última fatia de pizza sempre vai parar na mão de {nome} porque…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'O lanche de madrugada favorito de {nome} é…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse um tempero, seria… porque…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'Na festa, {nome} some da pista e reaparece perto de…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'O brigadeiro que {nome} esconde na geladeira fica atrás de…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse jurado de programa de culinária, eliminaria quem…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'A comida que {nome} diz que não gosta, mas come escondido, é…',
    'Comida',
    comNome: true,
  ),
  FrasePrompt(
    'O segredo do feijão da vovó é um ingrediente que ela nega:',
    'Comida',
  ),
  FrasePrompt('Quando a fome aperta de madrugada, a geladeira vira…', 'Comida'),
  FrasePrompt(
    'Bolo de cenoura sem cobertura de chocolate é igual a…',
    'Comida',
  ),
  FrasePrompt('A pipoca do cinema custa caro porque vem com…', 'Comida'),
  FrasePrompt('Comer salada na segunda-feira dura até aparecer…', 'Comida'),
  FrasePrompt('A coxinha perfeita precisa ter a massa, o recheio e…', 'Comida'),
  FrasePrompt(
    'Se o chocolate acabasse no mundo, eu substituiria por…',
    'Comida',
  ),
  FrasePrompt('O café só faz efeito depois da…', 'Comida'),
  FrasePrompt('Açaí de verdade, para mim, combina com…', 'Comida'),
  FrasePrompt('O pastel da feira fica perfeito acompanhado de…', 'Comida'),
  FrasePrompt('Queijo coalho na praia combina com areia e…', 'Comida'),
  FrasePrompt(
    'Pudim sem furinhos é uma polêmica que só se resolve com…',
    'Comida',
  ),
  FrasePrompt('Quando o bolo sola, a culpa oficial é de…', 'Comida'),
  FrasePrompt('A farofa do churrasco só fica boa com…', 'Comida'),
  FrasePrompt('Miojo de madrugada tem gosto de liberdade e…', 'Comida'),
  FrasePrompt(
    'Se a feijoada fosse uma festa, o convidado de honra seria…',
    'Comida',
  ),
  FrasePrompt('A geladeira de madrugada guarda o segredo de quem…', 'Comida'),
  FrasePrompt(
    'O celular de {nome} sabe mais segredos do que…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'A senha que {nome} sempre esquece é a do…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse um aplicativo, seria o que serve para…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'O histórico de busca de {nome} revelaria uma obsessão por…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'Quando o Wi-Fi cai, {nome} entra em modo…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'A foto de perfil de {nome} passa a impressão de que…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} ficasse sem celular por um dia, a primeira crise seria por…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'O grupo de família de {nome} manda bom dia com imagem de…',
    'Tecnologia',
    comNome: true,
  ),
  FrasePrompt(
    'Meu celular fica com 1% de bateria bem na hora de…',
    'Tecnologia',
  ),
  FrasePrompt(
    'Quando o aplicativo atualiza sozinho, ele sempre muda…',
    'Tecnologia',
  ),
  FrasePrompt('O robô aspirador da casa já aprendeu a fugir de…', 'Tecnologia'),
  FrasePrompt(
    'A reunião online sempre tem alguém que esquece o microfone e…',
    'Tecnologia',
  ),
  FrasePrompt(
    'O autocorretor já me fez passar vergonha trocando…',
    'Tecnologia',
  ),
  FrasePrompt(
    'Quando o vídeo trava no melhor momento, eu aperto…',
    'Tecnologia',
  ),
  FrasePrompt(
    'A câmera frontal abre sozinha bem na hora em que eu…',
    'Tecnologia',
  ),
  FrasePrompt(
    'O carregador some da tomada porque alguém sempre…',
    'Tecnologia',
  ),
  FrasePrompt('Se os emojis falassem, o mais usado diria…', 'Tecnologia'),
  FrasePrompt(
    'Meu computador faz barulho de avião decolando quando…',
    'Tecnologia',
  ),
  FrasePrompt(
    'Quando a internet volta depois de cair, a casa inteira…',
    'Tecnologia',
  ),
  FrasePrompt(
    'A impressora só funciona quando a gente ameaça ela com…',
    'Tecnologia',
  ),
  FrasePrompt(
    'Se eu pudesse deletar um botão da internet, seria o de…',
    'Tecnologia',
  ),
  FrasePrompt(
    'O despertador do celular é meu maior inimigo porque ele sabe…',
    'Tecnologia',
  ),
  FrasePrompt(
    'Quando o celular cai no chão, o coração só volta depois de…',
    'Tecnologia',
  ),
  FrasePrompt(
    'A senha do Wi-Fi da casa é um segredo guardado igual a…',
    'Tecnologia',
  ),
  FrasePrompt(
    'Se o celular tivesse sentimentos, ele reclamaria que eu…',
    'Tecnologia',
  ),
  FrasePrompt(
    'Na mala de {nome} nunca falta, por precaução, um…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} morasse numa ilha deserta, levaria escondido…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'O GPS recalculando com {nome} no volante significa que…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse guia turístico da própria cidade, mostraria primeiro…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'A foto de viagem que {nome} posta sempre esconde que…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} pudesse voar, o primeiro pouso seria em…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'Acampando com {nome}, quem monta a barraca errado é…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'O souvenir mais inútil que {nome} já comprou foi…',
    'Viagem e natureza',
    comNome: true,
  ),
  FrasePrompt(
    'Na mala de viagem, eu sempre esqueço justamente…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Quando o avião balança um pouquinho, eu finjo que estou…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Acampar é maravilhoso até a hora de ir ao banheiro e…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'A cachoeira gelada cura qualquer mau humor e também…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Se as árvores pudessem andar, elas fugiriam de…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'O hotel dos meus sonhos teria, no quarto, um…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Viajar 12 horas de ônibus ensina que o vizinho de poltrona sempre…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Quando chove na praia, o plano B oficial é…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'O mapa do tesouro da minha infância começava atrás de…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Se a floresta tivesse um porteiro, ele barraria quem…',
    'Viagem e natureza',
  ),
  FrasePrompt('Dormir numa rede ouvindo o mar é igual a…', 'Viagem e natureza'),
  FrasePrompt(
    'A estrada de terra só fica boa depois que passa…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Se eu fosse explorador, meu diário de bordo começaria com…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'A lua cheia deixa todo mundo meio lobisomem de…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'O pôr do sol fica perfeito com um lanche de…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Quando a estrada acaba e vira trilha, a gente descobre que…',
    'Viagem e natureza',
  ),
  FrasePrompt(
    'Se {nome} fosse campeão olímpico, seria na modalidade inventada de…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'Na pelada de domingo, {nome} sempre é escolhido para…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'A comemoração de gol de {nome} envolve dançar igual a…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} inventasse um esporte, as regras teriam…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'O troféu mais estranho que {nome} já ganhou foi por…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'Quando {nome} perde no jogo de tabuleiro, a desculpa é…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse técnico do time, a primeira ordem seria…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'A medalha de ouro da preguiça iria para {nome} por conseguir…',
    'Esporte e brincadeiras',
    comNome: true,
  ),
  FrasePrompt(
    'A pelada de domingo só acaba quando a bola some em…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O juiz apitou pênalti porque viu, com certeza absoluta, um…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Esconde-esconde fica impossível quando o esconderijo perfeito é…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Se a bola pudesse falar, ela reclamaria de ser chutada por…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Correr atrás do ônibus deveria contar como treino de…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'A torcida só fica em silêncio absoluto quando…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O pega-pega da escola terminava sempre com alguém caindo em…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Andar de bicicleta sem as mãos é o auge de quem já…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Se o xadrez tivesse torcida organizada, ela gritaria…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Pular corda com a turma toda exige coordenação e…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'A derrota mais honrosa é perder para a avó no…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O jogo de tabuleiro vira briga de família quando alguém…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Nadar no inverno é só para quem perdeu uma aposta sobre…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Se as Olimpíadas tivessem prova de soneca, o recorde seria de…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O recorde mundial mais bobo de quebrar seria o de…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'Brincar de estátua fica impossível quando alguém faz…',
    'Esporte e brincadeiras',
  ),
  FrasePrompt(
    'O bilhete de amor que {nome} escreveria diria…',
    'Romance',
    comNome: true,
  ),
  FrasePrompt(
    'Se {nome} fosse o par romântico de um filme, a cena famosa seria…',
    'Romance',
    comNome: true,
  ),
  FrasePrompt(
    'A cantada que {nome} jamais teria coragem de usar é…',
    'Romance',
    comNome: true,
  ),
  FrasePrompt(
    'O presente barato e romântico que {nome} daria é…',
    'Romance',
    comNome: true,
  ),
  FrasePrompt(
    'Se o Cupido mirasse em {nome}, acertaria sem querer…',
    'Romance',
    comNome: true,
  ),
  FrasePrompt(
    'O apelido carinhoso que combinaria com {nome} é…',
    'Romance',
    comNome: true,
  ),
  FrasePrompt(
    'O primeiro encontro perfeito termina com os dois dividindo…',
    'Romance',
  ),
  FrasePrompt(
    'Meu coração acelera quando a pessoa me manda mensagem dizendo…',
    'Romance',
  ),
  FrasePrompt(
    'Se o amor fosse um esporte, eu seria reserva porque…',
    'Romance',
  ),
  FrasePrompt('Namorar é ótimo até chegar a hora de conhecer…', 'Romance'),
  FrasePrompt(
    'O sinal mais claro de que é amor é a pessoa dividir…',
    'Romance',
  ),
  FrasePrompt(
    'Se eu pudesse jantar com meu crush, pediria o prato mais…',
    'Romance',
  ),
  FrasePrompt(
    'A declaração mais corajosa que já vi envolvia um cartaz e…',
    'Romance',
  ),
  FrasePrompt('Meu tipo ideal precisa gostar de pizza e de…', 'Romance'),
  FrasePrompt(
    'O frio na barriga aparece quando o “digitando…” some e…',
    'Romance',
  ),
  FrasePrompt(
    'A foto de casal perfeita precisa ter os dois rindo de…',
    'Romance',
  ),
  FrasePrompt(
    'Esperar a resposta da pessoa amada é igual a esperar…',
    'Romance',
  ),
  FrasePrompt('Amor de verdade é dividir a última batata frita e…', 'Romance'),
  FrasePrompt(
    'A serenata debaixo da janela perfeita teria violão e…',
    'Romance',
  ),
  // ===== Rodada tripla (90) =====
  FrasePrompt(
    'Três coisas que você diria para um assaltante não te assaltar:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três desculpas para chegar atrasado que ninguém acreditaria:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você levaria para uma ilha deserta (sem celular):',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três superpoderes inúteis que você aceitaria ter:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que somem misteriosamente dentro de casa:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três barulhos que te acordam de madrugada:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você faz quando falta luz:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três compras besta que você faria se ganhasse na loteria:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que a visita faz que você finge não ver:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três talentos inúteis que mereciam um troféu:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que {nome} faz antes de sair de casa:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três objetos que {nome} sempre perde:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três frases que {nome} fala toda semana:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} levaria para o fim do mundo:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três manias de {nome} que o grupo já percebeu:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três frases clássicas de mãe que todo mundo já ouviu:',
    'Família',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que a avó sempre coloca na sua bolsa:',
    'Família',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três perguntas que a tia faz no almoço de família:',
    'Família',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que só acontecem no churrasco de família:',
    'Família',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três itens que moram eternamente na mala da mãe:',
    'Família',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três desculpas para fugir da reunião de família:',
    'Família',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que a família de {nome} sempre discute:',
    'Família',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três apelidos que {nome} já teve em casa:',
    'Família',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} herdou da família (boas ou não):',
    'Família',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que o tio do pavê fala todo ano:',
    'Família',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três comidas que você defenderia até o fim:',
    'Comida',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que nunca podem faltar na geladeira:',
    'Comida',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três lanches de madrugada perfeitos:',
    'Comida',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três comidas que você come escondido:',
    'Comida',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três ingredientes que estragam qualquer prato:',
    'Comida',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você colocaria numa pizza proibida:',
    'Comida',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três comidas que {nome} comeria todo dia sem enjoar:',
    'Comida',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três pratos que {nome} jamais deveria cozinhar para visitas:',
    'Comida',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} belisca antes do almoço ficar pronto:',
    'Comida',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três sobremesas que causam briga na família:',
    'Comida',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você faz quando o Wi-Fi cai:',
    'Tecnologia',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três aplicativos que você deletaria da humanidade:',
    'Tecnologia',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três senhas que você sempre esquece (sem revelar as de verdade):',
    'Tecnologia',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três mensagens que você já mandou para a pessoa errada:',
    'Tecnologia',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que seu celular sabe sobre você:',
    'Tecnologia',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três fotos que {nome} tem vergonha de mostrar da galeria:',
    'Tecnologia',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três grupos de WhatsApp que {nome} queria sair em silêncio:',
    'Tecnologia',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} pesquisa de madrugada:',
    'Tecnologia',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três emojis que resumem sua semana:',
    'Tecnologia',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que um robô doméstico faria de errado:',
    'Tecnologia',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que seu cachorro/gato faz para te manipular:',
    'Animais',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três animais que dariam péssimos colegas de quarto:',
    'Animais',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que um papagaio aprenderia na sua casa:',
    'Animais',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três empregos que um gato aceitaria:',
    'Animais',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três animais que combinam com a personalidade de {nome}:',
    'Animais',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que o pet de {nome} já destruiu ou destruiria:',
    'Animais',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três animais que você chamaria para uma festa:',
    'Animais',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que a capivara faz melhor que você:',
    'Animais',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três desculpas para não entregar a lição/trabalho:',
    'Escola e trabalho',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que acontecem na reunião que podia ser um e-mail:',
    'Escola e trabalho',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três itens indispensáveis na mochila de um estudante:',
    'Escola e trabalho',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três frases que o professor/chefe fala e você já decora:',
    'Escola e trabalho',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você faria se fosse diretor/chefe por um dia:',
    'Escola e trabalho',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três matérias/tarefas que {nome} fingiria dominar numa entrevista:',
    'Escola e trabalho',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} faz para parecer ocupado(a):',
    'Escola e trabalho',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três lanchinhos que {nome} esconde na gaveta/mochila:',
    'Escola e trabalho',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três tipos de colega de grupo que todo mundo conhece:',
    'Escola e trabalho',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você sempre esquece na mala:',
    'Viagem e natureza',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três lugares absurdos onde você tiraria uma soneca:',
    'Viagem e natureza',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três souvenirs inúteis que você compraria mesmo assim:',
    'Viagem e natureza',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que dão errado em toda viagem em grupo:',
    'Viagem e natureza',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três destinos que combinam com o estilo de {nome}:',
    'Viagem e natureza',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} faria se perdesse o ônibus numa cidade estranha:',
    'Viagem e natureza',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três itens de sobrevivência para um acampamento desastroso:',
    'Viagem e natureza',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três fotos de viagem que todo mundo posta igual:',
    'Viagem e natureza',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três esportes inventados que deveriam ir para as Olimpíadas:',
    'Esporte e brincadeiras',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três desculpas de quem perdeu a pelada:',
    'Esporte e brincadeiras',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três comemorações de gol exageradas:',
    'Esporte e brincadeiras',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três brincadeiras de criança que adulto ainda ama:',
    'Esporte e brincadeiras',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três modalidades em que {nome} ganharia medalha fácil:',
    'Esporte e brincadeiras',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} faz quando está perdendo no jogo:',
    'Esporte e brincadeiras',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três troféus bobos que você já mereceu:',
    'Esporte e brincadeiras',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três cantadas furadas que jamais deveriam funcionar:',
    'Romance',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três presentes românticos baratos e perfeitos:',
    'Romance',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três sinais de que a pessoa está a fim de você:',
    'Romance',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que {nome} faria num primeiro encontro desastroso:',
    'Romance',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três apelidos carinhosos que combinariam com {nome}:',
    'Romance',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três músicas para uma serenata improvisada:',
    'Romance',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você diria para o seu eu de 10 anos atrás:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três regras absurdas para a casa dos seus sonhos:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três coisas que você faria se o dia tivesse 30 horas:',
    'Cotidiano',
    formato: 'tripla',
  ),
  FrasePrompt(
    'Três segredos bobos que {nome} esconde do grupo:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que {nome} faz quando está com vergonha:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três promessas de Ano-Novo que {nome} quebraria em janeiro:',
    'Cotidiano',
    formato: 'tripla',
    comNome: true,
  ),
  FrasePrompt(
    'Três coisas que só quem mora sozinho entende:',
    'Cotidiano',
    formato: 'tripla',
  ),
  // ===== Opinião polêmica (75) =====
  FrasePrompt(
    'Defenda: abacaxi na pizza é alta gastronomia porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: feijão por baixo do arroz é o jeito certo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: ketchup combina até com pizza porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: dormir de meia é sinal de elegância porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: a segunda-feira é o melhor dia da semana porque…',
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
    'Defenda: sandália com meia deveria ser moda porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: acordar às 5h da manhã é um prazer porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: miojo com ovo é um banquete completo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: grupo de “bom dia” no WhatsApp é cultura porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: ler o final do livro primeiro é inteligência porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: ar-condicionado no 16 graus é o ideal porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: banho de manhã ganha do banho à noite porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: papel higiênico saindo por baixo é o correto porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: açaí com farinha é a única versão respeitável porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: churrasco sem farofa continua perfeito porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: gelo no suco natural melhora tudo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: festa surpresa é uma péssima ideia porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: o melhor lugar do sofá é de quem chegou por último porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: celular na mesa do almoço deveria ser liberado porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem coloca açúcar no feijão merece ser julgado porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem ouve música no ônibus sem fone deveria…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem guarda o último pedaço de bolo sem avisar é…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem responde só “kkk” no chat na verdade quer dizer…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem lava a louça só no dia seguinte está certo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem come pizza com garfo e faca está…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem coloca leite no café “para esfriar” na verdade…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem acorda o grupo todo com áudio de 5 minutos merece…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem fura a fila “só para perguntar uma coisa” é…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem deixa o carrinho no meio do corredor do mercado deveria…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem fala “é rapidinho” e demora uma hora merece…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem come o lanche dos outros na geladeira do trabalho é…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem assiste série pulando a abertura está perdendo…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem dorme no cinema pagou o ingresso para…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Quem coloca a toalha molhada em cima da cama é…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: pão de queijo ganha de qualquer croissant porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: brigadeiro de panela é melhor que o de festa porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: farofa é o prato principal, o resto é acompanhamento, porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: coxinha ganha de empada em qualquer disputa porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: café sem açúcar é só sofrimento disfarçado porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: pipoca doce ganha da salgada porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: bolo de cenoura sem cobertura continua campeão porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: pastel de feira com caldo de cana é o combo supremo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: pudim com furinhos é o pudim de verdade porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: maionese na salada de domingo é obrigatória porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: arroz soltinho é superestimado porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: queijo coalho com melado é uma obra-prima porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: tapioca ganha do pão francês no café da manhã porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: feijoada só presta no sábado porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: a última fatia de pizza deveria ir para quem pagou porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: chinelo é calçado formal o bastante porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: pijama deveria ser aceito na padaria porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: meia furada ainda tem muita vida útil porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: guarda-chuva é inútil no Brasil porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: ventilador no rosto a noite toda é terapia porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: soneca depois do almoço deveria ser lei porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: feriado na quarta-feira é melhor que na sexta porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: aniversário deveria durar uma semana porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: presente em dinheiro é o mais romântico porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: foto impressa ganha de foto no celular porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: carta escrita à mão ainda vence o WhatsApp porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: jogo de tabuleiro ganha de videogame porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: praia com chuva ainda é praia porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: piscina ganha do mar porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: montanha ganha da praia porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: {nome} tem o pior gosto musical do grupo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
    comNome: true,
  ),
  FrasePrompt(
    'Defenda: {nome} seria o primeiro eliminado num reality show porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
    comNome: true,
  ),
  FrasePrompt(
    'Defenda: {nome} é a pessoa mais dramática do grupo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
    comNome: true,
  ),
  FrasePrompt(
    'Defenda: ninguém deveria deixar {nome} escolher o filme porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
    comNome: true,
  ),
  FrasePrompt(
    'Defenda: {nome} ganharia um concurso de preguiça porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
    comNome: true,
  ),
  FrasePrompt(
    'Defenda: quem chega atrasado em tudo tem um charme porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: organizar a gaveta da bagunça é perda de tempo porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: fazer a cama todo dia é encenação porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: responder e-mail na hora é exagero porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  FrasePrompt(
    'Defenda: reunião em pé deveria ser o padrão porque…',
    'Polêmicas leves',
    formato: 'polemica',
    polemica: true,
  ),
  // ===== Uma palavra só (53) =====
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
    'O som mais irritante do mundo, em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Seu superpoder dos sonhos em uma palavra:',
    'Cotidiano',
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
    'Descreva acordar com o despertador em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O que você faria com um milhão? Uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva a visita que não vai embora em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O cheiro da casa da avó em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva o trânsito das 18h em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O que a gaveta da bagunça guarda? Uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva dormir até tarde no domingo em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O barulho da obra do vizinho em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva {nome} antes do café em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
    comNome: true,
  ),
  FrasePrompt(
    'Descreva {nome} dançando em uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
    comNome: true,
  ),
  FrasePrompt(
    'O que {nome} mais quer agora? Uma palavra:',
    'Cotidiano',
    formato: 'uma-palavra',
    comNome: true,
  ),
  FrasePrompt(
    'Descreva o Wi-Fi da sua casa em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Sua bateria do celular agora, em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O grupo da família no WhatsApp em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva ficar sem internet em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'A reunião online de hoje em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O que seu celular diria de você? Uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva a galeria de fotos de {nome} em uma palavra:',
    'Tecnologia',
    formato: 'uma-palavra',
    comNome: true,
  ),
  FrasePrompt(
    'A comida da vovó em uma palavra:',
    'Comida',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva a última fatia de pizza em uma palavra:',
    'Comida',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O brigadeiro da festa em uma palavra:',
    'Comida',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva comer feijoada e deitar em uma palavra:',
    'Comida',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O cheiro de pão quente em uma palavra:',
    'Comida',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'A fome de madrugada em uma palavra:',
    'Comida',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva o almoço de domingo em uma palavra:',
    'Família',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'A mala da mãe em uma palavra:',
    'Família',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O tio do pavê em uma palavra:',
    'Família',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva a foto antiga da família em uma palavra:',
    'Família',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O abraço da avó em uma palavra:',
    'Família',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva {nome} no churrasco de família em uma palavra:',
    'Família',
    formato: 'uma-palavra',
    comNome: true,
  ),
  FrasePrompt(
    'O que o gato pensa de você? Uma palavra:',
    'Animais',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva uma capivara em uma palavra:',
    'Animais',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O cachorro esperando o passeio em uma palavra:',
    'Animais',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva o papagaio da vizinha em uma palavra:',
    'Animais',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva seu professor/chefe em uma palavra:',
    'Escola e trabalho',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'A prova de hoje em uma palavra:',
    'Escola e trabalho',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O recreio/intervalo em uma palavra:',
    'Escola e trabalho',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva a reunião de segunda em uma palavra:',
    'Escola e trabalho',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva a mala que não fecha em uma palavra:',
    'Viagem e natureza',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'O pôr do sol na praia em uma palavra:',
    'Viagem e natureza',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva viajar de ônibus por 12 horas em uma palavra:',
    'Viagem e natureza',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva o gol aos 45 do segundo tempo em uma palavra:',
    'Esporte e brincadeiras',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'A pelada de domingo em uma palavra:',
    'Esporte e brincadeiras',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva perder no jogo de tabuleiro em uma palavra:',
    'Esporte e brincadeiras',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva o frio na barriga em uma palavra:',
    'Romance',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'A mensagem do crush em uma palavra:',
    'Romance',
    formato: 'uma-palavra',
  ),
  FrasePrompt(
    'Descreva o primeiro encontro em uma palavra:',
    'Romance',
    formato: 'uma-palavra',
  ),
  // ===== Última palavra da frase (50) =====
  FrasePrompt(
    'Ele abriu a geladeira de madrugada e encontrou um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela ganhou na loteria e comprou primeiro um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ele acordou, olhou no espelho e viu um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A visita chegou trazendo de presente um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O vizinho bateu na porta segurando um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela abriu a gaveta da bagunça e achou um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'No meio da faxina, apareceu debaixo do sofá um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ele foi ao mercado comprar pão e voltou com um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A caixa misteriosa no correio continha um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela espirrou tão forte que saiu voando um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    '{nome} abriu a mochila e tirou de lá um…',
    'Cotidiano',
    formato: 'ultima-palavra',
    comNome: true,
  ),
  FrasePrompt(
    'Na festa surpresa, {nome} entrou carregando um…',
    'Cotidiano',
    formato: 'ultima-palavra',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} acordou no meio da noite abraçado(a) com um…',
    'Cotidiano',
    formato: 'ultima-palavra',
    comNome: true,
  ),
  FrasePrompt(
    'A avó guardava dentro do pote de biscoito um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Debaixo da cama, a criança escondia um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Na foto de família, o tio apareceu segurando um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A mãe abriu a bolsa e tirou, por precaução, um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O primo chegou da viagem trazendo na mala um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'No almoço de domingo, a sobremesa era um…',
    'Família',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O cachorro trouxe da rua, orgulhoso, um…',
    'Animais',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O gato deixou no tapete, de presente, um…',
    'Animais',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A galinha botou, para surpresa geral, um…',
    'Animais',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'No zoológico, o macaco roubou do visitante um…',
    'Animais',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A capivara atravessou a rua carregando um…',
    'Animais',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A professora entrou na sala carregando um…',
    'Escola e trabalho',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A reunião começou e o chefe anunciou um…',
    'Escola e trabalho',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Na mochila do aluno, a inspetora achou um…',
    'Escola e trabalho',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ele colou na prova usando apenas um…',
    'Escola e trabalho',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A apresentação travou e na tela apareceu um…',
    'Escola e trabalho',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O bolo de aniversário escondia, no meio, um…',
    'Comida',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela mordeu o pastel e encontrou dentro um…',
    'Comida',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O churrasqueiro serviu, como especialidade, um…',
    'Comida',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Na feira, o vendedor ofereceu de brinde um…',
    'Comida',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O robô da casa aprendeu sozinho a fazer um…',
    'Tecnologia',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela abriu o celular e a primeira notificação era um…',
    'Tecnologia',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O grupo da família mandou, às 5h da manhã, um…',
    'Tecnologia',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ele pesquisou no Google e o resultado foi um…',
    'Tecnologia',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O astronauta pousou na Lua e viu um…',
    'Viagem e natureza',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Na ilha deserta, a garrafa no mar continha um…',
    'Viagem e natureza',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O piloto anunciou que no compartimento havia um…',
    'Viagem e natureza',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela abriu a mala no hotel e encontrou um…',
    'Viagem e natureza',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'No gol da vitória, a torcida jogou no campo um…',
    'Esporte e brincadeiras',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O juiz expulsou o jogador por causa de um…',
    'Esporte e brincadeiras',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'A medalha de ouro foi entregue junto com um…',
    'Esporte e brincadeiras',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'No meio do casamento, o noivo gritou um…',
    'Romance',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela abriu o bilhete de amor e leu um…',
    'Romance',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O Cupido errou a flecha e acertou um…',
    'Romance',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'O mágico tirou da cartola, sem querer, um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  FrasePrompt(
    'Ela ganhou um presente embrulhado e era um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  // ===== A pior desculpa (50) =====
  FrasePrompt(
    'Você atrasou duas horas. Qual é a desculpa?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você chegou com a roupa toda molhada. Por quê?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você faltou ao compromisso e só avisou no dia seguinte. Motivo?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você dormiu até o meio-dia num dia importante. Explique:',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você perdeu as chaves de casa de novo. Como foi?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você apareceu com um galo na testa. O que aconteceu?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você esqueceu de regar as plantas por um mês. Defesa:',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você quebrou o vaso da sala. Quem foi, então?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você chegou em casa com areia até no bolso. História:',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você sumiu o fim de semana inteiro sem avisar. Justifique:',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você comeu o último brigadeiro da festa. Desculpa?',
    'Comida',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'A geladeira amanheceu vazia. Quem foi?',
    'Comida',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você comeu o lanche que tinha nome na geladeira. E aí?',
    'Comida',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'O bolo de aniversário está com uma fatia faltando. Explique:',
    'Comida',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você bebeu o último gole do refrigerante de todo mundo. Defesa:',
    'Comida',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você esqueceu o aniversário da mãe. E agora?',
    'Família',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você não foi ao almoço de domingo. Motivo oficial:',
    'Família',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'O cachorro está com a cara pintada. Quem fez isso?',
    'Família',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você dormiu no sofá durante a visita dos parentes. Justifique:',
    'Família',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você escondeu o controle remoto da família. Por quê?',
    'Família',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'A lição de casa sumiu misteriosamente. O que aconteceu?',
    'Escola e trabalho',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você dormiu na reunião/aula. Justifique sem rir:',
    'Escola e trabalho',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você entregou o trabalho com uma semana de atraso. Motivo:',
    'Escola e trabalho',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você colou na prova e foi pego(a). Sua defesa:',
    'Escola e trabalho',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você faltou à apresentação em grupo. História completa:',
    'Escola e trabalho',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você respondeu a mensagem três dias depois. Por quê?',
    'Tecnologia',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Perdeu o celular de novo. Qual é a história desta vez?',
    'Tecnologia',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você mandou o áudio para o grupo errado. Explique:',
    'Tecnologia',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você curtiu a foto antiga do crush sem querer. Defesa:',
    'Tecnologia',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você ficou online e não respondeu ninguém. Motivo:',
    'Tecnologia',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você faltou ao jogo do time. Motivo convincente:',
    'Esporte e brincadeiras',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você fez gol contra. Como você explica isso?',
    'Esporte e brincadeiras',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você perdeu no jogo de tabuleiro e virou a mesa. Justifique:',
    'Esporte e brincadeiras',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'O gato derrubou a televisão. Você estava onde?',
    'Animais',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'O cachorro comeu o chinelo de visita. Quem é o culpado?',
    'Animais',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você esqueceu o encontro marcado. Desculpa romântica:',
    'Romance',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você chamou a pessoa pelo nome errado. Como sai dessa?',
    'Romance',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você perdeu o ônibus da viagem em grupo. História:',
    'Viagem e natureza',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você voltou da praia queimado(a) igual camarão. Explique:',
    'Viagem e natureza',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    '{nome} chegou atrasado(a) de novo. Invente a desculpa perfeita:',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    'Defenda {nome}, que comeu o pudim de todo mundo:',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} dormiu e perdeu o compromisso. Invente a desculpa:',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} quebrou o celular pela terceira vez. Como foi?',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} esqueceu o aniversário de alguém do grupo. Defesa:',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} sumiu do grupo por uma semana. Onde estava?',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} chegou com o cabelo todo bagunçado na foto oficial. Explique:',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} perdeu a aposta e não quer pagar. Justifique:',
    'Cotidiano',
    formato: 'pior-desculpa',
    comNome: true,
  ),
  FrasePrompt(
    'Você travou a porta do banheiro por dentro. História:',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você confundiu o dia da festa e apareceu uma semana antes. E aí?',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  FrasePrompt(
    'Você derrubou suco na roupa branca da visita. Defesa:',
    'Cotidiano',
    formato: 'pior-desculpa',
  ),
  // ===== Título de filme (50) =====
  FrasePrompt(
    'Um gato vira prefeito da cidade. Título do filme:',
    'Animais',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Um peixe de aquário sonha em conhecer o mar. Título:',
    'Animais',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Uma capivara lidera uma fuga do zoológico. Título:',
    'Animais',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O cachorro da família guarda um segredo enorme. Título:',
    'Animais',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Uma galinha vira detetive particular. Título:',
    'Animais',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A avó entra para um time de corrida de rua. Título:',
    'Família',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A família inteira fica presa no elevador no Natal. Título:',
    'Família',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O tio do pavê finalmente conta a piada perfeita. Título:',
    'Família',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A mãe descobre o grupo secreto dos filhos. Título:',
    'Família',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O primo que mora longe volta com uma mala misteriosa. Título:',
    'Família',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O Wi-Fi some do planeta por um dia inteiro. Título:',
    'Tecnologia',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O celular ganha vida e se vinga do dono. Título:',
    'Tecnologia',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A inteligência artificial aprende a fazer fofoca. Título:',
    'Tecnologia',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O grupo da família no WhatsApp vira um reality show. Título:',
    'Tecnologia',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Um brigadeiro gigante ameaça a festa de aniversário. Título:',
    'Comida',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Dois rivais disputam o último pão de queijo da padaria. Título:',
    'Comida',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A cozinheira guarda a receita que pode salvar a cidade. Título:',
    'Comida',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Um pastel de feira vira objeto de desejo nacional. Título:',
    'Comida',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O despertador ganha vida e declara guerra ao dono. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O vizinho barulhento escondia um segredo no apartamento. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Ela acorda e todo mundo trocou de corpo com ela. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O sofá da sala é o portal para outro mundo. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A gaveta da bagunça guarda o destino da humanidade. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A turma fica presa na escola durante a tempestade. Título:',
    'Escola e trabalho',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O aluno que nunca estudou tira a maior nota. Título:',
    'Escola e trabalho',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A reunião de segunda-feira nunca mais termina. Título:',
    'Escola e trabalho',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O professor aposentado volta para uma última aula. Título:',
    'Escola e trabalho',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A viagem de ônibus de 12 horas dura três dias. Título:',
    'Viagem e natureza',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Ela perde o mapa e encontra a cidade que não existe. Título:',
    'Viagem e natureza',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O hotel na praia tinha um quarto que ninguém abria. Título:',
    'Viagem e natureza',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Dois estranhos trocam as malas no aeroporto. Título:',
    'Viagem e natureza',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O time perdedor treina com uma capivara como técnico. Título:',
    'Esporte e brincadeiras',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A final do campeonato é decidida por um pênalti polêmico. Título:',
    'Esporte e brincadeiras',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A avó vira a estrela do time de vôlei do bairro. Título:',
    'Esporte e brincadeiras',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Ela se apaixona pelo entregador de pizza. Título:',
    'Romance',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Dois rivais disputam o mesmo coração e a mesma fatia de bolo. Título:',
    'Romance',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O bilhete de amor chega dez anos atrasado. Título:',
    'Romance',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    '{nome} acorda famoso(a) do nada. Título do filme:',
    'Cotidiano',
    formato: 'titulo-filme',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} vira prefeito(a) por acidente. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
    comNome: true,
  ),
  FrasePrompt(
    'A vida de {nome} virando um filme de ação. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} fica preso(a) no elevador com o grupo todo. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
    comNome: true,
  ),
  FrasePrompt(
    '{nome} descobre um superpoder completamente inútil. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
    comNome: true,
  ),
  FrasePrompt(
    'Um robô doméstico decide tirar férias. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A planta da sala testemunha um crime. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O carteiro conhece o segredo de toda a rua. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Ela herda uma casa com um quarto proibido. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O relógio da praça para exatamente à meia-noite. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'O último ônibus da noite leva para um lugar estranho. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'Um espelho mostra o futuro de quem olha. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  FrasePrompt(
    'A biblioteca guarda um livro que ninguém pode abrir. Título:',
    'Cotidiano',
    formato: 'titulo-filme',
  ),
  // ===== Legenda da cena (50) =====
  FrasePrompt(
    'Foto: o gato sentado bem no teclado do computador. Legenda:',
    'Animais',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o cachorro com cara de quem aprontou e sabe. Legenda:',
    'Animais',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a capivara tomando sol como se fosse dona da praia. Legenda:',
    'Animais',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o papagaio olhando para a câmera com deboche. Legenda:',
    'Animais',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o peixe de aquário encarando você fixamente. Legenda:',
    'Animais',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a família inteira dormindo no sofá depois do almoço. Legenda:',
    'Família',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o bebê comendo espaguete com as mãos. Legenda:',
    'Família',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a avó servindo o terceiro prato sem perguntar. Legenda:',
    'Família',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: todo mundo piscando na foto oficial da família. Legenda:',
    'Família',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o tio contando a mesma história pela décima vez. Legenda:',
    'Família',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você com o guarda-chuva virado pelo vento. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você acordando às 5h da manhã de segunda. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a fila gigante na porta do banco. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você fingindo que entendeu a explicação. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a visita dormindo no sofá com a boca aberta. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você depois de subir cinco andares de escada. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a fila no primeiro dia de aula. Legenda:',
    'Escola e trabalho',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a turma inteira fingindo que estudou. Legenda:',
    'Escola e trabalho',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o professor olhando para a prova em branco. Legenda:',
    'Escola e trabalho',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você apresentando o trabalho que fez de madrugada. Legenda:',
    'Escola e trabalho',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o bolo de aniversário caindo no chão. Legenda:',
    'Comida',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a última fatia de pizza sendo disputada. Legenda:',
    'Comida',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você de madrugada, de pijama, na frente da geladeira. Legenda:',
    'Comida',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o churrasqueiro provando a carne “para testar”. Legenda:',
    'Comida',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: todo mundo olhando o celular na mesa do almoço. Legenda:',
    'Tecnologia',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você com 1% de bateria longe de casa. Legenda:',
    'Tecnologia',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a reunião online com todo mundo de pijama. Legenda:',
    'Tecnologia',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o robô aspirador preso embaixo do sofá. Legenda:',
    'Tecnologia',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o jogador comemorando o gol contra sem perceber. Legenda:',
    'Esporte e brincadeiras',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a torcida em silêncio depois do pênalti perdido. Legenda:',
    'Esporte e brincadeiras',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você chegando por último na corrida e comemorando. Legenda:',
    'Esporte e brincadeiras',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a mala que não fecha de jeito nenhum. Legenda:',
    'Viagem e natureza',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você queimado(a) de sol igual a um camarão. Legenda:',
    'Viagem e natureza',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o grupo perdido com o mapa de cabeça para baixo. Legenda:',
    'Viagem e natureza',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o casal dividindo um guarda-chuva minúsculo. Legenda:',
    'Romance',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você esperando a mensagem que não chega. Legenda:',
    'Romance',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: {nome} acordando de um cochilo no sofá. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: {nome} tentando parecer natural numa foto. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: {nome} depois de comer feijoada. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: {nome} dançando sozinho(a) na sala. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: {nome} com cara de quem esqueceu o compromisso. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: {nome} segurando o riso numa hora séria. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: {nome} olhando a fatura do cartão. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: {nome} fingindo que sabe cozinhar. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
    comNome: true,
  ),
  FrasePrompt(
    'Foto: o elevador parado entre dois andares. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você tentando abrir um pote impossível. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: a planta da casa pedindo socorro. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: você no espelho antes da festa. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  FrasePrompt(
    'Foto: o despertador sendo desligado pela quinta vez. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  // ===== Slogan absurdo (50) =====
  FrasePrompt(
    'Produto: guarda-chuva com buracos estratégicos. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: meia que some sozinha na máquina de lavar. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: cadeira que abraça quem senta. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: despertador que foge de você pelo quarto. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: óculos para enxergar a segunda-feira com otimismo. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: travesseiro que conta histórias para dormir. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: chinelo com GPS para nunca se perder. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: espelho que só mostra a versão descansada de você. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: óculos de sol para galinhas. Slogan:',
    'Animais',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: perfume para cachorro com cheiro de churrasco. Slogan:',
    'Animais',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: tradutor de miados para humanos. Slogan:',
    'Animais',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: academia exclusiva para capivaras. Slogan:',
    'Animais',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: pizza de sopa. Slogan:',
    'Comida',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: perfume com cheiro de pão quente. Slogan:',
    'Comida',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: brigadeiro que nunca acaba. Slogan:',
    'Comida',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: café que já vem com a segunda xícara. Slogan:',
    'Comida',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: farofa em spray. Slogan:',
    'Comida',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: aplicativo que desliga o celular dos outros. Slogan:',
    'Tecnologia',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: Wi-Fi que funciona só quando você não precisa. Slogan:',
    'Tecnologia',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: robô que responde o grupo da família por você. Slogan:',
    'Tecnologia',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: bateria que dura até o fim da festa. Slogan:',
    'Tecnologia',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: caneta que escreve a lição sozinha. Slogan:',
    'Escola e trabalho',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: mochila que organiza a vida do estudante. Slogan:',
    'Escola e trabalho',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: café de escritório que resolve reuniões. Slogan:',
    'Escola e trabalho',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: bicicleta sem rodas. Slogan:',
    'Esporte e brincadeiras',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: tênis que corre por você na segunda-feira. Slogan:',
    'Esporte e brincadeiras',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: bola que sempre entra no gol certo. Slogan:',
    'Esporte e brincadeiras',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: mala que faz as malas sozinha. Slogan:',
    'Viagem e natureza',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: protetor solar com cheiro de férias. Slogan:',
    'Viagem e natureza',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: mapa que esconde os lugares chatos. Slogan:',
    'Viagem e natureza',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: pote de sorvete que guarda feijão sem enganar ninguém. Slogan:',
    'Família',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: controle remoto que nunca some no sofá. Slogan:',
    'Família',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: chá da avó que resolve qualquer problema. Slogan:',
    'Família',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: perfume que faz o crush responder na hora. Slogan:',
    'Romance',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: bilhete de amor que se escreve sozinho. Slogan:',
    'Romance',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: o shampoo oficial de {nome}. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
    comNome: true,
  ),
  FrasePrompt(
    'A marca de café que {nome} lançaria. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
    comNome: true,
  ),
  FrasePrompt(
    'Produto: o aplicativo de soneca de {nome}. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
    comNome: true,
  ),
  FrasePrompt(
    'Produto: guarda-sol portátil para dias nublados. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: despertador com cheiro de café. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: meia antiderrapante para dançar na cozinha. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: óculos que apagam a fatura do cartão. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: cadeira de praia que vira cama. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: guarda-chuva que avisa quando vai chover. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: relógio que anda mais devagar no fim de semana. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: escova de dentes que canta parabéns. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: tapete que esconde a sujeira da visita. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: luminária que imita o pôr do sol. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  // ===== Bilhete de geladeira (50) =====
  FrasePrompt(
    'Bilhete para quem comeu seu pudim sem avisar:',
    'Comida',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre o último pedaço de pizza:',
    'Comida',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que o bolo é só para domingo:',
    'Comida',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem bebe o último gole e guarda a garrafa vazia:',
    'Comida',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre o lanche com nome na geladeira:',
    'Comida',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que a visita vem aí (arrumem a casa):',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para o irmão/irmã que ronca a casa inteira:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete de bom dia para a família inteira:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a reunião de família de domingo:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem usa o banheiro por uma hora:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete da avó deixando comida pronta:',
    'Família',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a louça acumulada na pia:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem acorda cedo fazendo barulho:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete misterioso, sem assinatura, grudado na geladeira:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que acabou o papel higiênico:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem deixa a toalha molhada na cama:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre o lixo que ninguém tira:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem pegou seu carregador de novo:',
    'Tecnologia',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando a senha nova do Wi-Fi (sem revelar de verdade):',
    'Tecnologia',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem fica no celular durante o almoço:',
    'Tecnologia',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que o gato aprontou de novo:',
    'Animais',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para o cachorro que rouba chinelo:',
    'Animais',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre o peixe que precisa de comida:',
    'Animais',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete romântico grudado na geladeira:',
    'Romance',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete de desculpas com um coração desenhado:',
    'Romance',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete lembrando da prova de amanhã:',
    'Escola e trabalho',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre o trabalho que vence hoje:',
    'Escola e trabalho',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para {nome}, que comeu o pudim de todo mundo:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete de aniversário para {nome} na geladeira:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete avisando que {nome} está de castigo da louça:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete para {nome} não esquecer o compromisso:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete misterioso endereçado a {nome}:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete de bom dia só para {nome}:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete sobre o carregador que {nome} sempre pega:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete pedindo para {nome} tirar o lixo:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
    comNome: true,
  ),
  FrasePrompt(
    'Bilhete avisando que a geladeira está em greve:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a sobremesa escondida no fundo:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para quem abre a geladeira e fica pensando:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete de despedida de quem vai viajar:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a planta que precisa de água:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que hoje ninguém cozinha:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete para o vizinho que emprestou açúcar:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre o sorvete que “sumiu”:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete de parabéns para quem lavou a louça:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que o café está pronto:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a visita que dormiu no sofá:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete final, dramático, de quem saiu de casa:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete sobre a marmita esquecida na geladeira:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  FrasePrompt(
    'Bilhete avisando que a luz vai faltar:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  // ===== Letra inventada (50) =====
  FrasePrompt(
    '“Acordei de manhã e o sol me disse…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Segunda-feira chegou e eu…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Dancei na sala sozinho e…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O despertador tocou e meu coração…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Fui ao mercado comprar pão e…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“A fila do banco andou e eu…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Quando a luz acabou, a gente…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Meu sofá me chamou e eu…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Meu coração bate forte quando você…” Complete:',
    'Romance',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Se o amor é uma estrada, eu…” Complete o verso:',
    'Romance',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Te vi na padaria e meu mundo…” Complete:',
    'Romance',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Escrevi seu nome na areia e o mar…” Complete:',
    'Romance',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Comi feijoada e depois eu…” Complete:',
    'Comida',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O brigadeiro acabou e a festa…” Complete o verso:',
    'Comida',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Na feira, o pastel me chamou e…” Complete:',
    'Comida',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Café da manhã sem pão de queijo é…” Complete:',
    'Comida',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O gato subiu no telhado e cantou…” Complete:',
    'Animais',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Meu cachorro latiu para a lua e…” Complete o verso:',
    'Animais',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“A capivara nadou rio abaixo e…” Complete:',
    'Animais',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Se o Wi-Fi cair, meu amor…” Complete:',
    'Tecnologia',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Meu celular descarregou e eu…” Complete o verso:',
    'Tecnologia',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Mandei mensagem e o ‘digitando…’…” Complete:',
    'Tecnologia',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“A vovó fez um bolo e a turma…” Complete:',
    'Família',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“No almoço de domingo, o tio…” Complete o verso:',
    'Família',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Minha mãe chamou meu nome inteiro e eu…” Complete:',
    'Família',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Na estrada da vida, eu só quero…” Complete:',
    'Viagem e natureza',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“A chuva caiu na praia e o meu plano…” Complete:',
    'Viagem e natureza',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Peguei o ônibus errado e fui parar…” Complete o verso:',
    'Viagem e natureza',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Corri atrás do ônibus e…” Complete o verso:',
    'Esporte e brincadeiras',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O gol saiu aos 45 e a torcida…” Complete:',
    'Esporte e brincadeiras',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Perdi no tabuleiro e virei…” Complete o verso:',
    'Esporte e brincadeiras',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“No recreio da escola, eu…” Complete:',
    'Escola e trabalho',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“A prova chegou e minha mente…” Complete o verso:',
    'Escola e trabalho',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Na reunião de segunda, eu…” Complete:',
    'Escola e trabalho',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“{nome} acordou cantando e…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
    comNome: true,
  ),
  FrasePrompt(
    '“Se {nome} fosse uma música, o refrão diria…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
    comNome: true,
  ),
  FrasePrompt(
    '“{nome} dançou na cozinha e…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
    comNome: true,
  ),
  FrasePrompt(
    '“Quando o verão chegar, eu vou…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O relógio bateu meia-noite e…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Guardei meu segredo numa caixa e…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“A cidade dormiu e eu fiquei…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Se eu pudesse voar, pousaria…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O vento levou meu chapéu e…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Na varanda de casa, o pôr do sol…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Prometi que ia dormir cedo, mas…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O espelho me olhou e disse…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Entrei na festa sem conhecer ninguém e…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“A saudade bateu na porta e…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“Se a vida é um palco, eu entro…” Complete o verso:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  FrasePrompt(
    '“O trem partiu e eu fiquei…” Complete:',
    'Cotidiano',
    formato: 'letra-inventada',
  ),
  // ===== Fale como um personagem (50) =====
  FrasePrompt(
    'Como a VÓ: o neto chegou tarde em casa. Ela diz:',
    'Família',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como a MÃE: ela achou a toalha molhada na cama. Ela diz:',
    'Família',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como o TIO DO PAVÊ: chegou a hora da piada. Ele diz:',
    'Família',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um BEBÊ: a papinha estava horrível. Ele “diz”:',
    'Família',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como o AVÔ: ele vai contar a história pela milésima vez. Começa:',
    'Família',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um NARRADOR ESPORTIVO: você escovou os dentes. Narre:',
    'Esporte e brincadeiras',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um TÉCNICO: o time perdeu de goleada. Ele explica:',
    'Esporte e brincadeiras',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um JOGADOR: você fez o gol da vitória. Comemore falando:',
    'Esporte e brincadeiras',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um PIRATA: o tesouro era só meias velhas. Ele diz:',
    'Viagem e natureza',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um GUIA TURÍSTICO: o ponto turístico é uma padaria. Ele apresenta:',
    'Viagem e natureza',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um EXPLORADOR: ele achou uma trilha que leva à geladeira. Ele relata:',
    'Viagem e natureza',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um ROBÔ: ele aprendeu a sentir fome. Ele diz:',
    'Tecnologia',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como uma INTELIGÊNCIA ARTIFICIAL: ela foi convidada para o churrasco. Ela responde:',
    'Tecnologia',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como o CELULAR: ele está com 1% de bateria. Ele implora:',
    'Tecnologia',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como o WI-FI: ele caiu bem na hora do filme. Ele se explica:',
    'Tecnologia',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um PROFESSOR: a turma não fez a lição. Ele diz:',
    'Escola e trabalho',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um DIRETOR DE ESCOLA: o recreio vai ser dobrado. Ele anuncia:',
    'Escola e trabalho',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um CHEFE: a reunião vai durar “só cinco minutos”. Ele avisa:',
    'Escola e trabalho',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um DETETIVE: sumiu o último brigadeiro. Ele diz:',
    'Comida',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um CHEF FAMOSO: o prato é miojo com ovo. Ele apresenta:',
    'Comida',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um EXTRATERRESTRE: ele provou feijoada pela primeira vez. Ele diz:',
    'Comida',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como uma PIZZA: ela está prestes a ser comida. Ela se despede:',
    'Comida',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um GATO: o humano sentou no seu lugar. Ele pensa:',
    'Animais',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um CACHORRO: o dono chegou em casa. Ele “fala”:',
    'Animais',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como uma CAPIVARA: todo mundo está estressado, menos ela. Ela diz:',
    'Animais',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um REI: o reino ficou sem Wi-Fi. Ele decreta:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um SUPER-HERÓI: seu poder é dobrar roupa perfeitamente. Ele anuncia:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um POETA: ele declara amor pela pizza. Ele recita:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um VENDEDOR DE FEIRA: ele precisa vender guarda-chuva no sol. Ele grita:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um MÁGICO: o truque deu errado na frente de todo mundo. Ele diz:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um FANTASMA: ele assombra a casa, mas tem medo do gato. Ele diz:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um VAMPIRO: ele foi convidado para um almoço de domingo. Ele responde:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um DETETIVE DE NOVELA: ele descobriu quem comeu o pudim. Ele revela:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um GALÃ DE NOVELA: ele declara amor na padaria. Ele diz:',
    'Romance',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como o CUPIDO: ele errou a flecha de novo. Ele se explica:',
    'Romance',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como {nome} daqui a 50 anos contando essa história para os netos:',
    'Cotidiano',
    formato: 'personagem',
    comNome: true,
  ),
  FrasePrompt(
    'Como um NARRADOR DE DOCUMENTÁRIO sobre {nome} acordando. Narre:',
    'Cotidiano',
    formato: 'personagem',
    comNome: true,
  ),
  FrasePrompt(
    'Como a MÃE de {nome} chamando para o almoço. Ela diz:',
    'Cotidiano',
    formato: 'personagem',
    comNome: true,
  ),
  FrasePrompt(
    'Como um DETETIVE investigando o sumiço do lanche de {nome}. Ele diz:',
    'Cotidiano',
    formato: 'personagem',
    comNome: true,
  ),
  FrasePrompt(
    'Como {nome} apresentando um programa de TV. A abertura do programa:',
    'Cotidiano',
    formato: 'personagem',
    comNome: true,
  ),
  FrasePrompt(
    'Como o CELULAR de {nome} reclamando da vida. Ele diz:',
    'Cotidiano',
    formato: 'personagem',
    comNome: true,
  ),
  FrasePrompt(
    'Como um ASTRONAUTA: ele esqueceu a escova de dentes na Terra. Ele avisa:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um SAMURAI: a batalha é pela última fatia de pizza. Ele declara:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um PROFESSOR DE DANÇA: a turma é de capivaras. Ele instrui:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um LOCUTOR DE RÁDIO: a notícia é que acabou o café. Ele anuncia:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um BRUXO: a poção virou sopa de feijão. Ele explica:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um GUARDA DE MUSEU: alguém encostou na obra. Ele adverte:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como um CAPITÃO DE NAVIO: o mar é a piscina do clube. Ele ordena:',
    'Cotidiano',
    formato: 'personagem',
  ),
  // ===== A mensagem que você nunca mandaria (50) =====
  FrasePrompt(
    'Mensagem para o chefe numa segunda-feira de manhã:',
    'Escola e trabalho',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o professor depois da prova impossível:',
    'Escola e trabalho',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o colega de grupo que não fez nada:',
    'Escola e trabalho',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a turma avisando que você não estudou:',
    'Escola e trabalho',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a mãe pedindo para faltar à reunião de família:',
    'Família',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a avó recusando o terceiro prato:',
    'Família',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o tio pedindo para parar com a piada do pavê:',
    'Família',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o irmão/irmã que pegou sua roupa:',
    'Família',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o vizinho barulhento às 3h da manhã:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o amigo que sempre atrasa uma hora:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o despertador na segunda-feira:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a visita que não vai embora nunca:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para quem fura a fila “só para perguntar”:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o carteiro que sempre toca na hora do cochilo:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o crush depois de três dias de silêncio:',
    'Romance',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o ex pedindo a camiseta de volta:',
    'Romance',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem de declaração que você apagou dez vezes:',
    'Romance',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o grupo da família saindo do grupo:',
    'Tecnologia',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para quem manda áudio de cinco minutos:',
    'Tecnologia',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a operadora depois que a internet caiu:',
    'Tecnologia',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o técnico depois da derrota do time:',
    'Esporte e brincadeiras',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o amigo que fez gol contra:',
    'Esporte e brincadeiras',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o juiz do jogo de domingo:',
    'Esporte e brincadeiras',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o gato que derrubou o copo de novo:',
    'Animais',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o cachorro que comeu seu chinelo:',
    'Animais',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para quem comeu seu lanche na geladeira do trabalho:',
    'Comida',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a pizzaria pedindo desculpa pelo pedido gigante:',
    'Comida',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a geladeira de madrugada:',
    'Comida',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a companhia aérea depois do voo atrasado:',
    'Viagem e natureza',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o grupo da viagem avisando que você se perdeu:',
    'Viagem e natureza',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem que {nome} nunca mandaria para o grupo:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem de desculpas que {nome} deveria mandar e não manda:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem que você mandaria para {nome} às 3h da manhã:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem para {nome} pedindo o carregador de volta:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem sincera demais para {nome} sobre o estilo escolhido hoje:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem que {nome} escreveria para o próprio despertador:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem de aniversário exagerada para {nome}:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem para {nome} avisando da aposta perdida:',
    'Cotidiano',
    formato: 'mensagem-nunca',
    comNome: true,
  ),
  FrasePrompt(
    'Mensagem para o seu eu do passado avisando do futuro:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a planta que você esqueceu de regar:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o sofá agradecendo pelo cochilo:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a segunda-feira pedindo trégua:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o espelho depois de uma noite mal dormida:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a fatura do cartão pedindo piedade:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o travesseiro depois de um dia longo:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a chuva que estragou o passeio:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o relógio pedindo mais cinco minutos:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para a geladeira pedindo um lanche milagroso:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  FrasePrompt(
    'Mensagem para o passado pedindo uma segunda chance:',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
  // ===== Última palavra da frase (50) =====
  FrasePrompt(
    'Ela abriu o guarda-roupa e caiu de lá um…',
    'Cotidiano',
    formato: 'ultima-palavra',
  ),
  // ===== Legenda da cena (50) =====
  FrasePrompt(
    'Foto: você tentando não rir numa reunião séria. Legenda:',
    'Cotidiano',
    formato: 'legenda-cena',
  ),
  // ===== Slogan absurdo (50) =====
  FrasePrompt(
    'Produto: guarda-chuva que se abre sozinho na bolsa. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  FrasePrompt(
    'Produto: óculos de descanso para quem não dormiu. Slogan:',
    'Cotidiano',
    formato: 'slogan-absurdo',
  ),
  // ===== Bilhete de geladeira (50) =====
  FrasePrompt(
    'Bilhete avisando que o pudim tem dono e testemunha:',
    'Cotidiano',
    formato: 'bilhete-geladeira',
  ),
  // ===== Fale como um personagem (50) =====
  FrasePrompt(
    'Como um JORNALISTA: a notícia é que o gato fugiu de casa. Ele anuncia:',
    'Cotidiano',
    formato: 'personagem',
  ),
  FrasePrompt(
    'Como uma SEREIA: ela foi convidada para um churrasco. Ela responde:',
    'Cotidiano',
    formato: 'personagem',
  ),
  // ===== A mensagem que você nunca mandaria (50) =====
  FrasePrompt(
    'Mensagem para o grupo avisando que você vai dormir cedo (mentira):',
    'Cotidiano',
    formato: 'mensagem-nunca',
  ),
];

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

/// Respostas automáticas do **Robô da Mansão**, usadas quando um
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
  'a capivara aprovou, então está aprovado.',
  'isso aí estava no roteiro, eu só segui.',
  'culpa da gaveta que range de madrugada.',
  'o grupo votou e eu só obedeci.',
];

/// Respostas do robô por quadro: cada quadro pede um tipo de texto
/// (uma palavra só, título, slogan, três itens…), então o robô tem
/// repertório próprio para não entregar o disfarce. Quadros sem lista
/// usam [roboRespostas]. Na rodada tripla, cada resposta traz os três
/// itens separados por quebra de linha.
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
    'fome.',
    'replay.',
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
    'capivara.',
    'mordomo.',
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
    'a capivara atravessou e eu respeitei o momento.',
    'meu travesseiro negociou mais cinco minutos.',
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
    'O Mordomo Sabe Demais',
    'Três Itens e um Segredo',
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
    'a capivara vendo tudo e julgando em silêncio.',
    'replay disso aí, por favor.',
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
    'testado por capivaras exigentes!',
    'o robô usa e recomenda (foi obrigado).',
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
    'o pudim tem dono e testemunha. não testem.',
    'café pronto. quem acordar por último lava a xícara.',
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
    'e a capivara fez o backing vocal.',
    'no refrão que ninguém decorou.',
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
    'senhoras e senhores, o gato assumiu o programa!',
    'a notícia é grave: acabou o café da mansão.',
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
    'a capivara concorda comigo, e ela nunca erra.',
    'o mordomo provou e pediu bis. caso encerrado.',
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
    'grupo, vou dormir cedo hoje. (mentira, mas com carinho)',
    'despertador, a gente precisa conversar sobre limites.',
  ],
  'tripla': [
    'café\nsoneca\nWi-Fi de volta',
    'o gato fez\nninguém viu\nfoi sem querer',
    'brigadeiro\nmais brigadeiro\no último brigadeiro',
    'culpa do mordomo\nculpa do vizinho\nculpa da segunda-feira',
    'um abraço da avó\num prato de bolo\numa soneca merecida',
    'capivara\nmais capivara\ncapivara de chapéu',
    'não fui eu\nnão vi nada\npergunta para o gato',
    'pizza\nrefrigerante gelado\nninguém olhando',
    'dormir cedo\nacordar tarde\nrepetir amanhã',
    'segredo da mansão\nmistério do pudim\no mordomo sabe',
    'um troféu de papelão\num replay em câmera lenta\num biscoito de prêmio',
    'fome\nsono\nvontade de lanche',
  ],
};
