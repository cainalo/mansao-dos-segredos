/// Cartas e regras de palpite dos jogos Relâmpago (Mímica e Desenho).
///
/// Bancos em pt-BR pensados para festa em família: situações engraçadas e
/// reconhecíveis, sem clichês adultos. Cada carta traz apelidos aceitos
/// (formas que o grupo naturalmente digita) e, quando ajuda, uma dica só
/// para quem mima/desenha.
library;

import 'dart:math';

/// Uma carta secreta de Mímica ou Desenho Relâmpago.
class RelampagoCard {
  const RelampagoCard(
    this.category,
    this.word, {
    this.aliases = const [],
    this.tip,
    this.level = 1,
  });

  final String category;
  final String word;

  /// Outras respostas que contam como acerto (sem acento/caixa na comparação).
  final List<String> aliases;

  /// Dica de palco/prancheta, visível só para quem interpreta/desenha.
  final String? tip;

  /// 1 = fácil, 2 = média, 3 = desafio. Só calibra a expectativa do grupo;
  /// não muda os pontos (a carta sorteada não deve virar loteria).
  final int level;

  String get levelLabel => switch (level) {
    1 => 'Fácil',
    2 => 'Média',
    _ => 'Desafio',
  };

  /// Dica exibida a quem interpreta/desenha (a da carta ou a da categoria).
  String get performerTip =>
      tip ??
      _categoryTips[category] ??
      'Comece pelo gesto ou contorno mais reconhecível.';

  static const Map<String, String> _categoryTips = {
    'Animais':
        'Mostre o tamanho, o jeito de andar e um detalhe marcante do bicho.',
    'Ações':
        'Faça a ação em câmera lenta primeiro; depois repita no ritmo normal.',
    'Profissões':
        'Mostre a ferramenta de trabalho e o gesto típico da profissão.',
    'Esportes':
        'Mostre o equipamento imaginário e o movimento principal do esporte.',
    'Objetos': 'Desenhe o contorno no ar e mostre como o objeto é usado.',
    'Situações': 'Encene o começo, o problema e a reação — nessa ordem.',
    'Cenas': 'Entre no personagem: postura, expressão e um gesto repetido.',
    'Comida': 'Mostre o formato e como se come ou se prepara.',
    'Natureza': 'Comece pela paisagem maior e só depois entre no detalhe.',
    'Transportes': 'Mostre o formato, as rodas/asas e como ele se move.',
    'Lugares':
        'Mostre o elemento mais famoso do lugar antes do cenário inteiro.',
  };
}

/// Banco da Mímica Relâmpago: tudo é mimável sem falar, escrever ou
/// apontar para objetos da sala.
const List<RelampagoCard> mimicaBank = [
  // Animais
  RelampagoCard(
    'Animais',
    'pinguim escorregando no gelo',
    aliases: ['pinguim'],
    tip: 'Ande com os pés juntinhos e depois escorregue de barriga.',
  ),
  RelampagoCard(
    'Animais',
    'canguru com filhote na bolsa',
    aliases: ['canguru'],
  ),
  RelampagoCard(
    'Animais',
    'caranguejo andando de lado',
    aliases: ['caranguejo'],
  ),
  RelampagoCard('Animais', 'girafa comendo folha alta', aliases: ['girafa']),
  RelampagoCard('Animais', 'macaco comendo banana', aliases: ['macaco']),
  RelampagoCard(
    'Animais',
    'tartaruga atravessando a rua',
    aliases: ['tartaruga'],
    level: 2,
  ),
  RelampagoCard(
    'Animais',
    'galinha botando ovo',
    aliases: ['galinha'],
    level: 2,
  ),
  RelampagoCard(
    'Animais',
    'elefante tomando banho de tromba',
    aliases: ['elefante'],
    level: 2,
  ),
  RelampagoCard('Animais', 'sapo pulando na lagoa', aliases: ['sapo']),
  RelampagoCard(
    'Animais',
    'coruja virando a cabeça',
    aliases: ['coruja'],
    level: 2,
  ),
  RelampagoCard(
    'Animais',
    'cachorro cavando buraco',
    aliases: ['cachorro', 'cachorro cavando'],
  ),
  RelampagoCard(
    'Animais',
    'peixe fora da água',
    aliases: ['peixe'],
    level: 2,
    tip: 'Pule e abra e feche a boca sem fazer som.',
  ),
  // Ações
  RelampagoCard('Ações', 'escovar os dentes', aliases: ['escovando os dentes']),
  RelampagoCard(
    'Ações',
    'andar na lua',
    aliases: ['astronauta na lua', 'caminhar na lua'],
  ),
  RelampagoCard(
    'Ações',
    'fazer bolo',
    aliases: ['bolo', 'fazendo bolo', 'assar bolo'],
  ),
  RelampagoCard(
    'Ações',
    'perder o ônibus',
    aliases: ['ônibus', 'perdendo o ônibus', 'correr atrás do ônibus'],
    level: 2,
    tip: 'Corra, acene, e mostre a decepção quando ele vai embora.',
  ),
  RelampagoCard(
    'Ações',
    'abrir um guarda-chuva no vento',
    aliases: ['guarda-chuva', 'abrir guarda-chuva'],
    level: 2,
  ),
  RelampagoCard(
    'Ações',
    'tirar uma selfie',
    aliases: ['selfie', 'tirando selfie'],
  ),
  RelampagoCard(
    'Ações',
    'trocar lâmpada',
    aliases: ['lâmpada', 'trocando lâmpada'],
  ),
  RelampagoCard(
    'Ações',
    'andar de bicicleta sem as mãos',
    aliases: ['bicicleta', 'andar de bicicleta'],
    level: 2,
  ),
  RelampagoCard(
    'Ações',
    'pisar em casca de banana',
    aliases: ['casca de banana', 'escorregar na banana'],
    level: 2,
  ),
  RelampagoCard(
    'Ações',
    'tentar não espirrar',
    aliases: ['espirrar', 'espirro'],
    level: 3,
    tip: 'Segure, segure… e mostre o alívio ou a explosão silenciosa.',
  ),
  RelampagoCard(
    'Ações',
    'carregar sacolas pesadas',
    aliases: ['sacolas', 'carregando sacolas'],
  ),
  RelampagoCard(
    'Ações',
    'procurar as chaves no bolso',
    aliases: ['chaves', 'procurando chaves'],
    level: 2,
  ),
  RelampagoCard('Ações', 'dançar forró', aliases: ['forró', 'dançando']),
  RelampagoCard('Ações', 'tomar sopa quente', aliases: ['sopa', 'sopa quente']),
  RelampagoCard(
    'Ações',
    'amarrar o cadarço',
    aliases: ['cadarço', 'amarrando cadarço'],
  ),
  RelampagoCard(
    'Ações',
    'passar roupa',
    aliases: ['ferro de passar', 'passando roupa'],
  ),
  // Profissões
  RelampagoCard(
    'Profissões',
    'maestro regendo orquestra',
    aliases: ['maestro'],
  ),
  RelampagoCard(
    'Profissões',
    'bombeiro apagando incêndio',
    aliases: ['bombeiro'],
  ),
  RelampagoCard(
    'Profissões',
    'mágico tirando coelho da cartola',
    aliases: ['mágico', 'coelho da cartola'],
  ),
  RelampagoCard(
    'Profissões',
    'dentista examinando paciente',
    aliases: ['dentista'],
    level: 2,
  ),
  RelampagoCard(
    'Profissões',
    'cabeleireiro cortando cabelo',
    aliases: ['cabeleireiro', 'barbeiro'],
  ),
  RelampagoCard(
    'Profissões',
    'fotógrafo em casamento',
    aliases: ['fotógrafo'],
    level: 2,
  ),
  RelampagoCard(
    'Profissões',
    'pescador fisgando peixe grande',
    aliases: ['pescador', 'pescando'],
  ),
  RelampagoCard(
    'Profissões',
    'professor escrevendo no quadro',
    aliases: ['professor', 'professora'],
  ),
  RelampagoCard(
    'Profissões',
    'cirurgião operando',
    aliases: ['cirurgião', 'médico operando'],
    level: 3,
  ),
  RelampagoCard(
    'Profissões',
    'garçom equilibrando bandeja',
    aliases: ['garçom', 'bandeja'],
    level: 2,
  ),
  // Esportes
  RelampagoCard('Esportes', 'jogar boliche', aliases: ['boliche']),
  RelampagoCard('Esportes', 'jogar tênis', aliases: ['tênis']),
  RelampagoCard(
    'Esportes',
    'nadar borboleta',
    aliases: ['nadar', 'natação'],
    level: 2,
  ),
  RelampagoCard('Esportes', 'cobrar pênalti', aliases: ['pênalti', 'futebol']),
  RelampagoCard(
    'Esportes',
    'levantar peso',
    aliases: ['levantamento de peso', 'halterofilismo'],
  ),
  RelampagoCard(
    'Esportes',
    'surfar onda gigante',
    aliases: ['surfar', 'surfe'],
    level: 2,
  ),
  RelampagoCard('Esportes', 'lutar boxe', aliases: ['boxe', 'boxeador']),
  RelampagoCard('Esportes', 'andar de skate', aliases: ['skate']),
  // Situações
  RelampagoCard(
    'Situações',
    'fila do banco andando devagar',
    aliases: ['fila', 'fila do banco'],
    level: 3,
  ),
  RelampagoCard(
    'Situações',
    'celular sem bateria',
    aliases: ['celular descarregado', 'sem bateria'],
    level: 2,
  ),
  RelampagoCard(
    'Situações',
    'chuva sem guarda-chuva',
    aliases: ['tomar chuva', 'chuva'],
    level: 2,
  ),
  RelampagoCard(
    'Situações',
    'comer limão azedo',
    aliases: ['limão', 'limão azedo'],
  ),
  RelampagoCard(
    'Situações',
    'sonolento na aula',
    aliases: ['sono', 'dormindo na aula'],
    level: 2,
  ),
  RelampagoCard(
    'Situações',
    'medo de barata',
    aliases: ['barata', 'medo'],
    level: 2,
  ),
  RelampagoCard(
    'Situações',
    'ganhar na loteria',
    aliases: ['loteria', 'ganhou na loteria'],
  ),
  RelampagoCard(
    'Situações',
    'bebê aprendendo a andar',
    aliases: ['bebê andando', 'bebê'],
    level: 2,
  ),
  RelampagoCard('Situações', 'robô sem bateria', aliases: ['robô'], level: 2),
  RelampagoCard(
    'Situações',
    'estátua de praça',
    aliases: ['estátua'],
    level: 3,
    tip: 'Fique imóvel e só pisque quando ninguém estiver olhando.',
  ),
  RelampagoCard(
    'Situações',
    'espelho que imita tudo',
    aliases: ['espelho'],
    level: 3,
  ),
  RelampagoCard(
    'Situações',
    'vento levando o chapéu',
    aliases: ['chapéu voando', 'vento'],
    level: 2,
  ),
  // Cenas
  RelampagoCard(
    'Cenas',
    'super-herói voando',
    aliases: ['super-herói', 'super herói'],
  ),
  RelampagoCard(
    'Cenas',
    'pirata procurando tesouro',
    aliases: ['pirata', 'tesouro'],
  ),
  RelampagoCard(
    'Cenas',
    'vampiro fugindo do sol',
    aliases: ['vampiro'],
    level: 2,
  ),
  RelampagoCard('Cenas', 'zumbi andando', aliases: ['zumbi']),
  RelampagoCard('Cenas', 'rei colocando a coroa', aliases: ['rei', 'coroa']),
  RelampagoCard(
    'Cenas',
    'palhaço equilibrando pratos',
    aliases: ['palhaço'],
    level: 2,
  ),
  RelampagoCard('Cenas', 'detetive com lupa', aliases: ['detetive', 'lupa']),
  RelampagoCard('Cenas', 'astronauta flutuando', aliases: ['astronauta']),
  RelampagoCard(
    'Cenas',
    'múmia saindo do sarcófago',
    aliases: ['múmia'],
    level: 2,
  ),
  RelampagoCard(
    'Cenas',
    'cowboy laçando boi',
    aliases: ['cowboy', 'vaqueiro'],
    level: 2,
  ),
  RelampagoCard('Cenas', 'sereia nadando', aliases: ['sereia'], level: 3),
  RelampagoCard('Cenas', 'fantasma assustando', aliases: ['fantasma']),
];

/// Banco do Desenho Relâmpago: substantivos desenháveis com contorno
/// reconhecível, alguns com um toque absurdo para render risada.
const List<RelampagoCard> desenhoBank = [
  // Animais
  RelampagoCard('Animais', 'tartaruga'),
  RelampagoCard('Animais', 'polvo'),
  RelampagoCard('Animais', 'girafa'),
  RelampagoCard(
    'Animais',
    'pinguim de cachecol',
    aliases: ['pinguim'],
    level: 2,
  ),
  RelampagoCard('Animais', 'elefante'),
  RelampagoCard('Animais', 'coruja'),
  RelampagoCard('Animais', 'caranguejo'),
  RelampagoCard(
    'Animais',
    'cavalo-marinho',
    aliases: ['cavalo marinho'],
    level: 2,
  ),
  RelampagoCard(
    'Animais',
    'pato astronauta',
    aliases: ['pato'],
    level: 3,
    tip: 'Desenhe o pato primeiro; o capacete redondo entrega a graça.',
  ),
  RelampagoCard('Animais', 'abelha'),
  RelampagoCard('Animais', 'jacaré', aliases: ['crocodilo']),
  RelampagoCard('Animais', 'borboleta'),
  // Comida
  RelampagoCard('Comida', 'hambúrguer', aliases: ['hamburger']),
  RelampagoCard('Comida', 'abacaxi'),
  RelampagoCard('Comida', 'pipoca'),
  RelampagoCard('Comida', 'sorvete derretendo', aliases: ['sorvete'], level: 2),
  RelampagoCard('Comida', 'pizza'),
  RelampagoCard('Comida', 'bolo de aniversário', aliases: ['bolo'], level: 2),
  RelampagoCard('Comida', 'melancia'),
  RelampagoCard('Comida', 'ovo frito', aliases: ['ovo'], level: 2),
  RelampagoCard(
    'Comida',
    'cachorro-quente',
    aliases: ['cachorro quente', 'hot dog'],
  ),
  RelampagoCard('Comida', 'queijo com buracos', aliases: ['queijo']),
  // Natureza
  RelampagoCard('Natureza', 'vulcão em erupção', aliases: ['vulcão'], level: 2),
  RelampagoCard('Natureza', 'cachoeira'),
  RelampagoCard('Natureza', 'girassol'),
  RelampagoCard('Natureza', 'arco-íris', aliases: ['arco iris']),
  RelampagoCard('Natureza', 'ilha com palmeira', aliases: ['ilha'], level: 2),
  RelampagoCard(
    'Natureza',
    'neve caindo no pinheiro',
    aliases: ['pinheiro', 'neve'],
    level: 2,
  ),
  RelampagoCard('Natureza', 'lua cheia', aliases: ['lua']),
  RelampagoCard('Natureza', 'tornado', level: 2),
  RelampagoCard('Natureza', 'cacto no deserto', aliases: ['cacto']),
  RelampagoCard('Natureza', 'cogumelo'),
  // Objetos
  RelampagoCard('Objetos', 'guarda-chuva', aliases: ['guarda chuva']),
  RelampagoCard('Objetos', 'ampulheta', level: 2),
  RelampagoCard('Objetos', 'binóculo', aliases: ['binóculos'], level: 2),
  RelampagoCard('Objetos', 'violão'),
  RelampagoCard('Objetos', 'óculos de sol', aliases: ['óculos']),
  RelampagoCard('Objetos', 'chave'),
  RelampagoCard('Objetos', 'tesoura'),
  RelampagoCard('Objetos', 'lâmpada acesa', aliases: ['lâmpada']),
  RelampagoCard('Objetos', 'mochila'),
  RelampagoCard(
    'Objetos',
    'relógio despertador',
    aliases: ['despertador', 'relógio'],
    level: 2,
  ),
  RelampagoCard('Objetos', 'cadeado', level: 2),
  RelampagoCard('Objetos', 'balão de festa', aliases: ['balão']),
  // Transportes
  RelampagoCard('Transportes', 'helicóptero'),
  RelampagoCard('Transportes', 'bicicleta'),
  RelampagoCard('Transportes', 'submarino'),
  RelampagoCard('Transportes', 'foguete'),
  RelampagoCard('Transportes', 'barco a vela', aliases: ['barco', 'veleiro']),
  RelampagoCard('Transportes', 'trem'),
  RelampagoCard(
    'Transportes',
    'balão de ar quente',
    aliases: ['balão'],
    level: 2,
  ),
  RelampagoCard(
    'Transportes',
    'caminhão de bombeiros',
    aliases: ['caminhão'],
    level: 2,
  ),
  RelampagoCard('Transportes', 'patins', level: 2),
  RelampagoCard('Transportes', 'ônibus escolar', aliases: ['ônibus']),
  // Profissões
  RelampagoCard('Profissões', 'astronauta'),
  RelampagoCard('Profissões', 'bombeiro'),
  RelampagoCard(
    'Profissões',
    'mágico com cartola',
    aliases: ['mágico'],
    level: 2,
  ),
  RelampagoCard('Profissões', 'pirata'),
  RelampagoCard(
    'Profissões',
    'chef de cozinha',
    aliases: ['chef', 'cozinheiro'],
  ),
  RelampagoCard('Profissões', 'palhaço'),
  RelampagoCard('Profissões', 'rei com coroa', aliases: ['rei'], level: 2),
  RelampagoCard(
    'Profissões',
    'detetive com lupa',
    aliases: ['detetive'],
    level: 3,
  ),
  // Esportes
  RelampagoCard('Esportes', 'basquete', aliases: ['bola de basquete', 'cesta']),
  RelampagoCard('Esportes', 'surfe', aliases: ['prancha de surfe', 'surfista']),
  RelampagoCard('Esportes', 'boliche', aliases: ['pinos de boliche']),
  RelampagoCard('Esportes', 'futebol', aliases: ['bola de futebol']),
  RelampagoCard('Esportes', 'tênis', aliases: ['raquete']),
  RelampagoCard('Esportes', 'skate'),
  // Lugares
  RelampagoCard('Lugares', 'castelo'),
  RelampagoCard('Lugares', 'farol'),
  RelampagoCard('Lugares', 'pirâmide'),
  RelampagoCard('Lugares', 'ponte levadiça', aliases: ['ponte'], level: 3),
  RelampagoCard('Lugares', 'casa na árvore', aliases: ['casa'], level: 2),
  RelampagoCard('Lugares', 'roda-gigante', aliases: ['roda gigante'], level: 2),
  RelampagoCard('Lugares', 'igreja com torre', aliases: ['igreja'], level: 2),
  RelampagoCard('Lugares', 'tenda de circo', aliases: ['circo'], level: 2),
];

/// Normaliza um palpite para comparação: minúsculas, sem acentos,
/// só letras/números/espaço.
String normaliseGuess(String value) => value
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('à', 'a')
    .replaceAll('ã', 'a')
    .replaceAll('â', 'a')
    .replaceAll('é', 'e')
    .replaceAll('ê', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ô', 'o')
    .replaceAll('õ', 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ç', 'c')
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim();

const Set<String> _articles = {
  'o',
  'a',
  'os',
  'as',
  'um',
  'uma',
  'uns',
  'umas',
  'de',
  'do',
  'da',
  'dos',
  'das',
  'no',
  'na',
  'em',
  'e',
};

/// Forma comparável: sem artigos e com plural simples aparado
/// ("pinguins" e "o pinguim" encontram "pinguim").
String _comparable(String value) {
  final tokens = normaliseGuess(value)
      .split(' ')
      .where((token) => token.isNotEmpty && !_articles.contains(token))
      .map((token) {
        if (token.length <= 3) return token;
        if (token.endsWith('oes')) {
          return '${token.substring(0, token.length - 3)}ao';
        }
        if (token.endsWith('ns')) {
          return '${token.substring(0, token.length - 2)}m';
        }
        if (token.endsWith('s') && !token.endsWith('ss')) {
          return token.substring(0, token.length - 1);
        }
        return token;
      })
      .toList();
  return tokens.join(' ');
}

/// O palpite acerta a carta? Aceita a palavra, os apelidos e variações
/// de artigo/plural/acento. Não aceita pedaços soltos além dos apelidos
/// curados, para o acerto continuar sendo descoberta de verdade.
bool guessMatchesCard(String guess, RelampagoCard card) {
  final comparable = _comparable(guess);
  if (comparable.isEmpty) return false;
  if (comparable == _comparable(card.word)) return true;
  return card.aliases.any((alias) => comparable == _comparable(alias));
}

/// Feedback de proximidade para quem palpitou (só essa pessoa vê):
/// 'perto' quando o palpite divide uma palavra importante com a resposta
/// ou erra por poucas letras; 'longe' nos demais casos.
String guessFeedback(String guess, RelampagoCard card) {
  final guessTokens = _comparable(guess)
      .split(' ')
      .where((t) => t.length >= 3)
      .toSet();
  final answerTokens = <String>{
    ..._comparable(card.word).split(' '),
    for (final alias in card.aliases) ..._comparable(alias).split(' '),
  }.where((t) => t.length >= 3).toSet();
  if (guessTokens.intersection(answerTokens).isNotEmpty) return 'perto';
  for (final guessToken in guessTokens) {
    for (final answerToken in answerTokens) {
      if (answerToken.length >= 5 &&
          _editDistance(guessToken, answerToken) <= 2) {
        return 'perto';
      }
    }
  }
  return 'longe';
}

int _editDistance(String a, String b) {
  if ((a.length - b.length).abs() > 2) return 3;
  var previous = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final current = <int>[i];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      current.add(
        [
          current[j - 1] + 1,
          previous[j] + 1,
          previous[j - 1] + cost,
        ].reduce(min),
      );
    }
    previous = current;
  }
  return previous[b.length];
}

/// Baralho embaralhado sem repetir carta e evitando a mesma categoria
/// em rodadas seguidas (quando o banco permite).
List<RelampagoCard> shuffledRelampagoDeck(
  List<RelampagoCard> bank,
  Random random,
) {
  final remaining = List<RelampagoCard>.from(bank)..shuffle(random);
  final deck = <RelampagoCard>[];
  while (remaining.isNotEmpty) {
    var index = remaining.indexWhere(
      (card) => deck.isEmpty || card.category != deck.last.category,
    );
    if (index < 0) index = 0;
    deck.add(remaining.removeAt(index));
  }
  return deck;
}
