/// Base comum dos jogos de festa da Turmora (Desenho, Impostor,
/// Mímica, Quem sou eu? e os próximos da fila).
///
/// Cada jogo tem motor puro próprio, mas todos compartilham:
/// jogador com pontos/presença, confirmação de etapa por todo
/// mundo (regra do Cainã: tempo só na hora de responder; o resto
/// avança quando todos confirmam), normalização de texto para
/// conferir palpites, bots com personalidade e sorteio sem repetir
/// enquanto houver conteúdo inédito.
library;

import 'dart:math';

/// Jogador genérico de um jogo de festa.
class PartyJogador {
  PartyJogador({
    required this.id,
    required this.nome,
    this.personagem = 0,
    this.cor = 0,
    this.ehBot = false,
    this.estilo = '',
  });

  final String id;
  final String nome;

  /// Índice no catálogo de personagens (`playerAvatarOptions`).
  final int personagem;

  /// Índice no catálogo de cores (`playerColorOptions`).
  final int cor;

  final bool ehBot;

  /// Estilo personalizado do avatar, codificado no mesmo formato
  /// da sala (`v2|ac=...|ex=...`); vazio = sem personalização extra.
  /// Viaja em [toJson] para jogadores/placar/ator/autor mostrarem o
  /// avatar completo em qualquer jogo de festa.
  final String estilo;

  int pontos = 0;
  bool conectado = true;

  Map<String, Object?> toJson({int? pontosRodada}) => {
    'id': id,
    'nome': nome,
    'personagem': personagem,
    'cor': cor,
    'pontos': pontos,
    'pontosRodada': ?pontosRodada,
    'conectado': conectado,
    'ehBot': ehBot,
    'estilo': estilo,
  };
}

/// Todos os conectados já confirmaram a etapa?
bool partyTodosConfirmaram(
  List<PartyJogador> jogadores,
  Set<String> confirmados,
) {
  final ativos = jogadores.where((j) => j.conectado).toList();
  if (ativos.isEmpty) return false;
  return ativos.every((j) => confirmados.contains(j.id));
}

/// Placar ordenado (maior primeiro; empate mantém a ordem da sala).
List<Map<String, Object?>> partyPlacar(
  List<PartyJogador> jogadores, {
  Map<String, int> pontosRodada = const {},
}) {
  final ordenados = [...jogadores];
  ordenados.sort((a, b) {
    final porPontos = b.pontos.compareTo(a.pontos);
    if (porPontos != 0) return porPontos;
    return jogadores.indexOf(a).compareTo(jogadores.indexOf(b));
  });
  return [
    for (var i = 0; i < ordenados.length; i++)
      {...ordenados[i].toJson(pontosRodada: pontosRodada[ordenados[i].id] ?? 0), 'posicao': i + 1},
  ];
}

/// Normaliza para comparar palpites: minúsculas, sem acento, sem
/// pontuação, espaços únicos.
String partyNormalizar(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  final buffer = StringBuffer();
  for (final char in texto.toLowerCase().split('')) {
    final i = de.indexOf(char);
    final c = i >= 0 ? para[i] : char;
    if (RegExp(r'[a-z0-9 ]').hasMatch(c)) buffer.write(c);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Palpite acerta a resposta? Aceita igualdade normalizada, artigo
/// a mais/menos e erro de digitação pequeno em palavras longas.
bool partyPalpiteAcerta(String palpite, String resposta) {
  var p = partyNormalizar(palpite);
  var r = partyNormalizar(resposta);
  if (p.isEmpty || r.isEmpty) return false;
  for (final artigo in ['o ', 'a ', 'os ', 'as ', 'um ', 'uma ']) {
    if (p.startsWith(artigo)) p = p.substring(artigo.length);
    if (r.startsWith(artigo)) r = r.substring(artigo.length);
  }
  if (p == r) return true;
  if (r.length >= 6 && _distancia(p, r) <= 1) return true;
  if (r.length >= 10 && _distancia(p, r) <= 2) return true;
  return false;
}

int _distancia(String a, String b) {
  final m = a.length, n = b.length;
  if ((m - n).abs() > 2) return 99;
  var anterior = List<int>.generate(n + 1, (j) => j);
  for (var i = 1; i <= m; i++) {
    final atual = [i, ...List<int>.filled(n, 0)];
    for (var j = 1; j <= n; j++) {
      final custo = a[i - 1] == b[j - 1] ? 0 : 1;
      atual[j] = [
        anterior[j] + 1,
        atual[j - 1] + 1,
        anterior[j - 1] + custo,
      ].reduce(min);
    }
    anterior = atual;
  }
  return anterior[n];
}

/// Sorteia sem repetir enquanto houver itens não usados; quando o
/// banco acaba, recomeça (mas nunca repete o último de imediato).
class PartySorteio<T> {
  PartySorteio(this._itens, this._random);

  final List<T> _itens;
  final Random _random;
  final Set<int> _usados = {};
  int? _ultimo;

  T proximo() {
    if (_itens.isEmpty) throw StateError('banco vazio');
    var livres = [
      for (var i = 0; i < _itens.length; i++)
        if (!_usados.contains(i)) i,
    ];
    if (livres.isEmpty) {
      _usados.clear();
      livres = [
        for (var i = 0; i < _itens.length; i++)
          if (i != _ultimo || _itens.length == 1) i,
      ];
    }
    final escolhido = livres[_random.nextInt(livres.length)];
    _usados.add(escolhido);
    _ultimo = escolhido;
    return _itens[escolhido];
  }
}

/// Personalidade de bot do modo solo: nome, personagem, cor e o
/// jeito de jogar (velocidade e ousadia variam por jogo).
class PartyBot {
  const PartyBot({
    required this.nome,
    required this.personagem,
    required this.cor,
    required this.estilo,
    required this.velocidade,
    required this.habilidade,
    this.estiloAvatar = '',
  });

  final String nome;
  final int personagem;
  final int cor;

  /// Rótulo curto do estilo ('engraçado', 'sério', 'caótico'…).
  final String estilo;

  /// 0 (devagar) a 1 (relâmpago): ritmo das ações do bot.
  final double velocidade;

  /// 0 (perdido) a 1 (craque): chance de acertar/jogar bem.
  final double habilidade;

  /// Estilo personalizado do avatar do bot (acessório, fundo,
  /// moldura, animação…), no formato codificado da sala. Não
  /// confundir com [estilo], que é o rótulo de personalidade.
  final String estiloAvatar;
}

/// Elenco fixo de bots da Turmora (mesma turma em todos os jogos).
const List<PartyBot> partyBots = [
  PartyBot(nome: 'Bia', personagem: 0, cor: 1, estilo: 'engraçada', velocidade: 0.75, habilidade: 0.65, estiloAvatar: 'v2|ac=laco|ex=feliz|po=pulando|fu=confete|mo=circulo|an=comemoracao|pe=2|ca=preto|ro=amarelo'),
  PartyBot(nome: 'Rafa', personagem: 2, cor: 4, estilo: 'competitivo', velocidade: 0.9, habilidade: 0.8, estiloAvatar: 'v2|ac=bone|ex=confiante|po=reto|fu=raios|mo=escudo|an=pulo|pe=3|ca=preto|ro=vermelho'),
  PartyBot(nome: 'Lulu', personagem: 3, cor: 2, estilo: 'caótica', velocidade: 0.6, habilidade: 0.45, estiloAvatar: 'v2|ac=chifres|ex=piscando|po=virado|fu=xadrez|mo=estrela|an=giro|pe=1|ca=rosa|ro=turquesa'),
  PartyBot(nome: 'Theo', personagem: 1, cor: 3, estilo: 'observador', velocidade: 0.45, habilidade: 0.85, estiloAvatar: 'v2|ac=oculos|ex=feliz|po=reto|fu=listras|mo=quadrado|an=parado|pe=2|ca=castanho|ro=azul'),
  PartyBot(nome: 'Maju', personagem: 4, cor: 6, estilo: 'criativa', velocidade: 0.7, habilidade: 0.7, estiloAvatar: 'v2|ac=flor|ex=apaixonado|po=inclinado-esq|fu=bolinhas|mo=hexagono|an=aceno|pe=4|ca=castanho|ro=verde'),
  PartyBot(nome: 'Davi', personagem: 5, cor: 7, estilo: 'apressado', velocidade: 0.95, habilidade: 0.5, estiloAvatar: 'v2|ac=bone|ex=surpreso|po=inclinado-dir|fu=raios|mo=circulo|an=pulo|pe=3|ca=preto|ro=laranja'),
  PartyBot(nome: 'Nina', personagem: 6, cor: 5, estilo: 'detetive', velocidade: 0.55, habilidade: 0.9, estiloAvatar: 'v2|ac=oculos|ex=piscando|po=reto|fu=palco|mo=quadrado|an=parado|pe=2|ca=preto|ro=roxo'),
  PartyBot(nome: 'Caio', personagem: 7, cor: 8, estilo: 'zoeiro', velocidade: 0.8, habilidade: 0.4, estiloAvatar: 'v2|ac=oculos-sol|ex=feliz|po=pulando|fu=confete|mo=anel-prata|an=comemoracao|pe=5|ca=loiro|ro=coral'),
  PartyBot(nome: 'Iris', personagem: 8, cor: 0, estilo: 'poeta', velocidade: 0.5, habilidade: 0.75, estiloAvatar: 'v2|ac=flor|ex=apaixonado|po=inclinado-esq|fu=bolinhas|mo=anel-prata|an=aceno|pe=1|ca=castanho|ro=azul'),
  PartyBot(nome: 'Enzo', personagem: 9, cor: 4, estilo: 'confiante', velocidade: 0.85, habilidade: 0.6, estiloAvatar: 'v2|ac=coroa|ex=confiante|po=reto|fu=estrelas|mo=anel-ouro|an=piscar|pe=3|ca=preto|ro=amarelo'),
  PartyBot(nome: 'Valen', personagem: 10, cor: 2, estilo: 'misteriosa', velocidade: 0.65, habilidade: 0.7, estiloAvatar: 'v2|ac=aureola|ex=dormindo|po=virado|fu=estrelas|mo=estrela|an=giro|pe=1|ca=preto|ro=turquesa'),
  PartyBot(nome: 'Otto', personagem: 11, cor: 6, estilo: 'lógico', velocidade: 0.4, habilidade: 0.85, estiloAvatar: 'v2|ac=oculos|ex=confiante|po=reto|fu=xadrez|mo=hexagono|an=parado|pe=2|ca=grisalho|ro=verde'),
];

/// Monta os jogadores do solo: humano primeiro, depois [quantidade]
/// bots sorteados sem repetir nome.
List<PartyJogador> partyJogadoresSolo({
  required String nomeHumano,
  required int personagemHumano,
  required int corHumano,
  required int quantidadeBots,
  required Random random,
  String estiloHumano = '',
}) {
  final bots = [...partyBots]..shuffle(random);
  return [
    PartyJogador(
      id: 'humano',
      nome: nomeHumano.trim().isEmpty ? 'Você' : nomeHumano.trim(),
      personagem: personagemHumano,
      cor: corHumano,
      estilo: estiloHumano,
    ),
    for (var i = 0; i < quantidadeBots && i < bots.length; i++)
      PartyJogador(
        id: 'bot${i + 1}',
        nome: bots[i].nome,
        personagem: bots[i].personagem,
        cor: bots[i].cor,
        ehBot: true,
        estilo: bots[i].estiloAvatar,
      ),
  ];
}

/// Bot do elenco pelo nome (para a sessão solo recuperar estilo).
PartyBot? partyBotPorNome(String nome) {
  for (final bot in partyBots) {
    if (bot.nome == nome) return bot;
  }
  return null;
}
