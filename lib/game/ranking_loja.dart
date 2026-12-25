/// Ranking geral + moedas + loja + coleção da Turmora (frente B,
/// 2026-12-19). Tudo local, no aparelho, sem dinheiro real e sem
/// pay-to-win: moeda só entra jogando, e item de loja é só visual.
///
/// ## Como integrar (para a ligação posterior, sem retrabalho)
///
/// 1. **Registrar o fim de cada partida** — no ponto em que a tela do
///    jogo já mostra o pódio/placar final (solo e sala QR), chame uma
///    única vez por partida:
///
///    ```dart
///    final store = await RankingLojaStore.carregar();
///    final registro = await store.registrarResultado(
///      jogoId: 'complete-frase', // ver [jogosRanking]
///      participantes: [
///        ParticipanteResultado(
///          nome: perfil.nome, avatarId: perfil.avatarId,
///          corId: perfil.corId, pontos: placarFinal,
///          colocacao: 1, ehLocal: true, // o dono deste aparelho
///        ),
///        // ... os outros jogadores da mesa (humanos da sala e bots
///        // do solo, com ehBot: true nos bots).
///      ],
///    );
///    // registro.moedasGanhas / registro.marcosNovos / registro.itensNovos
///    // servem para a tela de celebração ("+42 moedas", "novo item!").
///    ```
///
///    Pontos de ranking são normalizados por colocação (ver
///    [pontosDeRanking]), então jogos com placares em escalas
///    diferentes somam de forma justa no ranking geral. Moedas só são
///    creditadas a quem tiver `ehLocal: true` — convidado da sala
///    acumula pontos no ranking deste aparelho, mas gasta as moedas
///    dele no aparelho dele. Bots acumulam pontos e aparecem no
///    ranking marcados como bots; não têm moedas nem loja.
///
/// 2. **Abrir as telas** — `RankingLojaScreen` (em
///    `lib/ui/ranking_loja_screen.dart`) recebe nome/avatar/cor/estilo
///    do perfil atual e cuida de carregar, comprar e equipar:
///
///    ```dart
///    Navigator.of(context).push(MaterialPageRoute(
///      builder: (_) => RankingLojaScreen(
///        nomeJogador: perfil.nome, avatarId: perfil.avatarId,
///        corId: perfil.corId, estiloEncode: perfil.estilo.encode(),
///      ),
///    ));
///    ```
///
/// 3. **Itens equipados chegando ao avatar** — cada item equipável
///    aponta para um campo do `AvatarStyle` (acessório, moldura, fundo
///    ou animação). [RankingLojaStore.estiloComEquipados] devolve o
///    estilo codificado já com os equipados aplicados; a integração
///    usa esse encode ao montar o perfil que viaja para a sala e ao
///    desenhar o avatar do jogador local:
///
///    ```dart
///    final estilo = AvatarStyle.decode(
///      store.estiloComEquipados(perfil.nome, perfil.estilo.encode()),
///    );
///    ```
///
///    Limitação conhecida desta frente: o editor de avatar ainda
///    oferece todas as opções de graça. Travar no editor as opções
///    que viraram item de loja (mostrando cadeado/preço) é passo da
///    integração, pois esta frente não edita `player_avatar.dart`.
///    Enquanto isso, equipar pela loja/coleção já vale em todo lugar
///    que usar [RankingLojaStore.estiloComEquipados].
///
/// Persistência: um único JSON no `SharedPreferences` sob
/// [RankingLojaStore.chavePrefs], leitura tolerante (lixo ou versão
/// futura caem nos padrões campo a campo, sem lançar).
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

/// Jogos que alimentam o ranking (id estável -> nome exibido).
/// Id fora da lista é aceito no registro e ganha nome derivado, para
/// jogo novo não precisar mexer aqui para começar a pontuar.
const Map<String, String> jogosRanking = {
  'complete-frase': 'REMATE',
  'stop': 'STOP',
  'desenho': 'RABISCO',
  'impostor': 'FARSANTE',
  'mimica': 'CORPO FALA',
  'quem-sou-eu': 'CODINOME',
  'devaneio': 'DEVANEIO',
  'golpe': 'GOLPE',
  'perfil': 'PERFIL',
  'quiz': 'Quiz da turma',
  'cidade-dorme': 'Cidade Dorme',
};

/// Nome exibido de um jogo do ranking.
String nomeDoJogo(String jogoId) {
  final conhecido = jogosRanking[jogoId];
  if (conhecido != null) return conhecido;
  final limpo = jogoId.replaceAll('-', ' ').trim();
  if (limpo.isEmpty) return 'Jogo';
  return limpo[0].toUpperCase() + limpo.substring(1);
}

/// Categorias da loja/coleção.
enum ItemCategoria {
  acessorio('Acessórios'),
  moldura('Molduras'),
  fundo('Fundos'),
  animacao('Animações'),
  especial('Especiais');

  const ItemCategoria(this.nome);
  final String nome;
}

/// Raridade do item (só visual: cor do selo na loja).
enum ItemRaridade {
  comum('Comum'),
  raro('Raro'),
  epico('Épico'),
  lendario('Lendário');

  const ItemRaridade(this.nome);
  final String nome;
}

/// Um item colecionável da loja.
///
/// [preco] `null` = não vendável: só vem de marco (premiação).
/// [campoEstilo]/[valorEstilo] dizem onde o item equipado entra no
/// `AvatarStyle` codificado (`ac`, `mo`, `fu`, `an`); especiais de
/// coleção têm os dois nulos e não equipam.
class ItemLoja {
  const ItemLoja({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.raridade,
    required this.descricao,
    this.preco,
    this.campoEstilo,
    this.valorEstilo,
  });

  final String id;
  final String nome;
  final ItemCategoria categoria;
  final ItemRaridade raridade;
  final String descricao;

  /// Preço em moedas, ou `null` se só vier de marco.
  final int? preco;

  /// Chave do estilo codificado (`ac`/`mo`/`fu`/`an`), se equipável.
  final String? campoEstilo;

  /// Valor dessa chave quando o item está equipado (id do catálogo
  /// de `player_avatar.dart`).
  final String? valorEstilo;

  bool get vendavel => preco != null;
  bool get equipavel => campoEstilo != null && valorEstilo != null;
}

/// Catálogo da loja. Preços pensados para o ganho típico de uma
/// partida (ver [moedasDaPartida]: ~25 moedas para quem fica por
/// último, ~60 para quem vence): comum sai em 2–5 partidas, raro em
/// 5–8, épico em 9–13 e o lendário é projeto de umas 20 partidas.
const List<ItemLoja> catalogoLoja = [
  // Acessórios.
  ItemLoja(
    id: 'ac-flor',
    nome: 'Flor no cabelo',
    categoria: ItemCategoria.acessorio,
    raridade: ItemRaridade.comum,
    preco: 80,
    descricao: 'Um toque de primavera no personagem.',
    campoEstilo: 'ac',
    valorEstilo: 'flor',
  ),
  ItemLoja(
    id: 'ac-oculos-sol',
    nome: 'Óculos de sol',
    categoria: ItemCategoria.acessorio,
    raridade: ItemRaridade.comum,
    preco: 120,
    descricao: 'Para quem joga sem perder a pose.',
    campoEstilo: 'ac',
    valorEstilo: 'oculos-sol',
  ),
  ItemLoja(
    id: 'ac-cachecol',
    nome: 'Cachecol aconchego',
    categoria: ItemCategoria.acessorio,
    raridade: ItemRaridade.comum,
    preco: 150,
    descricao: 'Quentinho, igual à turma reunida.',
    campoEstilo: 'ac',
    valorEstilo: 'cachecol',
  ),
  ItemLoja(
    id: 'ac-fone',
    nome: 'Fone da turma',
    categoria: ItemCategoria.acessorio,
    raridade: ItemRaridade.raro,
    preco: 220,
    descricao: 'Trilha própria tocando, foco total.',
    campoEstilo: 'ac',
    valorEstilo: 'fone',
  ),
  ItemLoja(
    id: 'ac-chifres',
    nome: 'Chifres travessos',
    categoria: ItemCategoria.acessorio,
    raridade: ItemRaridade.raro,
    preco: 280,
    descricao: 'Para o impostor assumir de vez.',
    campoEstilo: 'ac',
    valorEstilo: 'chifres',
  ),
  ItemLoja(
    id: 'ac-aureola',
    nome: 'Auréola',
    categoria: ItemCategoria.acessorio,
    raridade: ItemRaridade.epico,
    preco: 420,
    descricao: 'Inocente. Sempre inocente.',
    campoEstilo: 'ac',
    valorEstilo: 'aureola',
  ),
  ItemLoja(
    id: 'ac-coroa',
    nome: 'Coroa real',
    categoria: ItemCategoria.acessorio,
    raridade: ItemRaridade.lendario,
    preco: 800,
    descricao: 'A peça mais cobiçada da Turmora.',
    campoEstilo: 'ac',
    valorEstilo: 'coroa',
  ),
  // Molduras.
  ItemLoja(
    id: 'mo-hexagono',
    nome: 'Moldura hexágono',
    categoria: ItemCategoria.moldura,
    raridade: ItemRaridade.comum,
    preco: 160,
    descricao: 'Geométrica e direta ao ponto.',
    campoEstilo: 'mo',
    valorEstilo: 'hexagono',
  ),
  ItemLoja(
    id: 'mo-anel-prata',
    nome: 'Anel de prata',
    categoria: ItemCategoria.moldura,
    raridade: ItemRaridade.raro,
    preco: 260,
    descricao: 'Brilho discreto de vice-campeão.',
    campoEstilo: 'mo',
    valorEstilo: 'anel-prata',
  ),
  ItemLoja(
    id: 'mo-escudo',
    nome: 'Moldura escudo',
    categoria: ItemCategoria.moldura,
    raridade: ItemRaridade.raro,
    preco: 320,
    descricao: 'Defende o placar com honra.',
    campoEstilo: 'mo',
    valorEstilo: 'escudo',
  ),
  ItemLoja(
    id: 'mo-estrela',
    nome: 'Moldura estrela',
    categoria: ItemCategoria.moldura,
    raridade: ItemRaridade.epico,
    preco: 460,
    descricao: 'Nasceu para o pódio.',
    campoEstilo: 'mo',
    valorEstilo: 'estrela',
  ),
  ItemLoja(
    id: 'mo-anel-ouro',
    nome: 'Anel de ouro',
    categoria: ItemCategoria.moldura,
    raridade: ItemRaridade.epico,
    preco: 540,
    descricao: 'Ouro de verdade, ganho jogando.',
    campoEstilo: 'mo',
    valorEstilo: 'anel-ouro',
  ),
  // Fundos.
  ItemLoja(
    id: 'fu-listras',
    nome: 'Fundo listras',
    categoria: ItemCategoria.fundo,
    raridade: ItemRaridade.comum,
    preco: 90,
    descricao: 'Listras festivas atrás do personagem.',
    campoEstilo: 'fu',
    valorEstilo: 'listras',
  ),
  ItemLoja(
    id: 'fu-xadrez',
    nome: 'Fundo xadrez',
    categoria: ItemCategoria.fundo,
    raridade: ItemRaridade.comum,
    preco: 150,
    descricao: 'Tabuleiro de quem pensa duas jogadas à frente.',
    campoEstilo: 'fu',
    valorEstilo: 'xadrez',
  ),
  ItemLoja(
    id: 'fu-estrelas',
    nome: 'Fundo estrelas',
    categoria: ItemCategoria.fundo,
    raridade: ItemRaridade.raro,
    preco: 240,
    descricao: 'Um céu inteiro só para você.',
    campoEstilo: 'fu',
    valorEstilo: 'estrelas',
  ),
  ItemLoja(
    id: 'fu-raios',
    nome: 'Fundo raios',
    categoria: ItemCategoria.fundo,
    raridade: ItemRaridade.raro,
    preco: 300,
    descricao: 'Energia de quem responde primeiro.',
    campoEstilo: 'fu',
    valorEstilo: 'raios',
  ),
  ItemLoja(
    id: 'fu-palco',
    nome: 'Fundo palco',
    categoria: ItemCategoria.fundo,
    raridade: ItemRaridade.epico,
    preco: 440,
    descricao: 'Holofotes: a turma inteira olhando.',
    campoEstilo: 'fu',
    valorEstilo: 'palco',
  ),
  // Animações.
  ItemLoja(
    id: 'an-pulo',
    nome: 'Animação pulo',
    categoria: ItemCategoria.animacao,
    raridade: ItemRaridade.comum,
    preco: 130,
    descricao: 'Pulinhos de quem não para quieto.',
    campoEstilo: 'an',
    valorEstilo: 'pulo',
  ),
  ItemLoja(
    id: 'an-aceno',
    nome: 'Animação aceno',
    categoria: ItemCategoria.animacao,
    raridade: ItemRaridade.comum,
    preco: 180,
    descricao: 'Acena para a turma toda hora.',
    campoEstilo: 'an',
    valorEstilo: 'aceno',
  ),
  ItemLoja(
    id: 'an-giro',
    nome: 'Animação giro',
    categoria: ItemCategoria.animacao,
    raridade: ItemRaridade.raro,
    preco: 260,
    descricao: 'Gira de alegria a cada vitória.',
    campoEstilo: 'an',
    valorEstilo: 'giro',
  ),
  ItemLoja(
    id: 'an-comemoracao',
    nome: 'Animação comemoração',
    categoria: ItemCategoria.animacao,
    raridade: ItemRaridade.epico,
    preco: 430,
    descricao: 'Festa completa no distintivo.',
    campoEstilo: 'an',
    valorEstilo: 'comemoracao',
  ),
  // Especiais: só de marco, não vendem.
  ItemLoja(
    id: 'esp-primeira-vitoria',
    nome: 'Troféu primeira vitória',
    categoria: ItemCategoria.especial,
    raridade: ItemRaridade.raro,
    descricao: 'Vença a sua primeira partida.',
  ),
  ItemLoja(
    id: 'esp-polivalente',
    nome: 'Medalha polivalente',
    categoria: ItemCategoria.especial,
    raridade: ItemRaridade.epico,
    descricao: 'Vença em 3 jogos diferentes.',
  ),
  ItemLoja(
    id: 'esp-veterano',
    nome: 'Medalha veterano',
    categoria: ItemCategoria.especial,
    raridade: ItemRaridade.epico,
    descricao: 'Complete 25 partidas.',
  ),
  ItemLoja(
    id: 'esp-lenda',
    nome: 'Estrela da lenda',
    categoria: ItemCategoria.especial,
    raridade: ItemRaridade.lendario,
    descricao: 'Acumule 4.000 pontos no ranking geral.',
  ),
];

/// Item do catálogo pelo id, ou `null` se desconhecido.
ItemLoja? itemDoCatalogo(String id) {
  for (final item in catalogoLoja) {
    if (item.id == id) return item;
  }
  return null;
}

/// Um marco de premiação: ao bater a meta, ganha moedas e, em alguns,
/// um item especial exclusivo (que a loja não vende).
class MarcoPremiacao {
  const MarcoPremiacao({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.moedas,
    this.itemId,
  });

  final String id;
  final String nome;
  final String descricao;
  final int moedas;
  final String? itemId;
}

/// Marcos avaliados a cada partida registrada e a cada compra.
const List<MarcoPremiacao> marcosPremiacao = [
  MarcoPremiacao(
    id: 'primeira-partida',
    nome: 'Primeira partida',
    descricao: 'Você entrou para a Turmora!',
    moedas: 30,
  ),
  MarcoPremiacao(
    id: 'primeira-vitoria',
    nome: 'Primeira vitória',
    descricao: 'O primeiro troféu a gente nunca esquece.',
    moedas: 50,
    itemId: 'esp-primeira-vitoria',
  ),
  MarcoPremiacao(
    id: 'partidas-5',
    nome: 'Esquentando',
    descricao: '5 partidas jogadas.',
    moedas: 40,
  ),
  MarcoPremiacao(
    id: 'partidas-10',
    nome: 'Frequentador',
    descricao: '10 partidas jogadas.',
    moedas: 80,
  ),
  MarcoPremiacao(
    id: 'partidas-25',
    nome: 'Veterano da turma',
    descricao: '25 partidas jogadas.',
    moedas: 150,
    itemId: 'esp-veterano',
  ),
  MarcoPremiacao(
    id: 'partidas-50',
    nome: 'Quase morador',
    descricao: '50 partidas jogadas.',
    moedas: 300,
  ),
  MarcoPremiacao(
    id: 'pontos-500',
    nome: 'Subindo no ranking',
    descricao: '500 pontos no ranking geral.',
    moedas: 60,
  ),
  MarcoPremiacao(
    id: 'pontos-1500',
    nome: 'Nome respeitado',
    descricao: '1.500 pontos no ranking geral.',
    moedas: 150,
  ),
  MarcoPremiacao(
    id: 'pontos-4000',
    nome: 'Lenda da Turmora',
    descricao: '4.000 pontos no ranking geral.',
    moedas: 400,
    itemId: 'esp-lenda',
  ),
  MarcoPremiacao(
    id: 'vencer-3-jogos',
    nome: 'Polivalente',
    descricao: 'Vitórias em 3 jogos diferentes.',
    moedas: 120,
    itemId: 'esp-polivalente',
  ),
  MarcoPremiacao(
    id: 'colecao-5',
    nome: 'Colecionador',
    descricao: '5 itens na coleção.',
    moedas: 100,
  ),
  MarcoPremiacao(
    id: 'colecao-10',
    nome: 'Coleção respeitável',
    descricao: '10 itens na coleção.',
    moedas: 250,
  ),
];

/// Pontos de ranking de uma partida, normalizados por colocação para
/// jogos com placares em escalas diferentes somarem justo:
/// 1º = 100, 2º = 75, 3º = 55, 4º = 40, 5º = 30, 6º = 22, 7º = 16,
/// 8º = 12, 9º = 8, demais = 5, mais um bônus de desempenho de até
/// 20 pelo placar bruto (`pontos ~/ 5`, teto 20).
int pontosDeRanking({required int colocacao, required int pontos}) {
  const porColocacao = [100, 75, 55, 40, 30, 22, 16, 12, 8];
  final base = colocacao >= 1 && colocacao <= porColocacao.length
      ? porColocacao[colocacao - 1]
      : 5;
  final bonus = math.min(math.max(pontos, 0) ~/ 5, 20);
  return base + bonus;
}

/// Moedas ganhas numa partida pelo jogador local: 15 por participar,
/// bônus de colocação (1º = 35 … 5º = 8, demais = 4) e até 10 pelo
/// placar bruto. Vencedor típico leva ~55–60; último, ~20–25.
int moedasDaPartida({required int colocacao, required int pontos}) {
  const porColocacao = [35, 25, 18, 12, 8];
  final bonusColocacao = colocacao >= 1 && colocacao <= porColocacao.length
      ? porColocacao[colocacao - 1]
      : 4;
  final bonusPontos = math.min(math.max(pontos, 0) ~/ 10, 10);
  return 15 + bonusColocacao + bonusPontos;
}

/// Um participante do resultado de uma partida.
class ParticipanteResultado {
  const ParticipanteResultado({
    required this.nome,
    this.avatarId = '',
    this.corId = '',
    this.pontos = 0,
    this.colocacao,
    this.ehBot = false,
    this.ehLocal = false,
  });

  final String nome;
  final String avatarId;
  final String corId;

  /// Placar bruto dentro do jogo (escala própria de cada jogo).
  final int pontos;

  /// 1 = vencedor. Se `null`, é derivado da ordem dos [pontos].
  final int? colocacao;

  final bool ehBot;

  /// Dono deste aparelho: é quem recebe as moedas da partida.
  final bool ehLocal;
}

/// O que um registro de partida rendeu ao jogador local, para a tela
/// de celebração mostrar sem precisar reler a loja.
class RegistroPartida {
  const RegistroPartida({
    required this.pontosRankingGanhos,
    required this.moedasGanhas,
    required this.marcosNovos,
    required this.itensNovos,
  });

  /// Pontos de ranking somados pelo jogador local (0 se ninguém
  /// estava marcado como local).
  final int pontosRankingGanhos;

  /// Moedas creditadas ao jogador local, já incluindo as dos marcos.
  final int moedasGanhas;

  final List<MarcoPremiacao> marcosNovos;
  final List<ItemLoja> itensNovos;
}

/// Resultado de uma tentativa de compra.
enum CompraResultado {
  ok('Item comprado!'),
  semMoedas('Moedas insuficientes — jogue mais um pouco.'),
  jaTem('Você já tem este item.'),
  naoVendavel('Este item só vem de premiação.'),
  desconhecido('Item não encontrado.');

  const CompraResultado(this.mensagem);
  final String mensagem;
}

/// Perfil de um jogador no ranking deste aparelho: pontos por jogo e
/// total, partidas/vitórias, moedas, coleção e equipados.
class RankingPerfil {
  RankingPerfil({
    required this.nome,
    this.avatarId = '',
    this.corId = '',
    this.ehBot = false,
    Map<String, int>? pontosPorJogo,
    Map<String, int>? vitoriasPorJogo,
    this.partidas = 0,
    this.vitorias = 0,
    this.moedas = 0,
    Set<String>? itens,
    Map<String, String>? equipados,
    Set<String>? marcos,
    this.ultimaPartida,
  }) : pontosPorJogo = pontosPorJogo ?? {},
       vitoriasPorJogo = vitoriasPorJogo ?? {},
       itens = itens ?? {},
       equipados = equipados ?? {},
       marcos = marcos ?? {};

  String nome;
  String avatarId;
  String corId;
  bool ehBot;
  final Map<String, int> pontosPorJogo;
  final Map<String, int> vitoriasPorJogo;
  int partidas;
  int vitorias;
  int moedas;

  /// Ids dos itens desbloqueados (comprados ou de marco).
  final Set<String> itens;

  /// Categoria (nome do enum) -> id do item equipado nela.
  final Map<String, String> equipados;

  /// Ids dos marcos já premiados (não premia duas vezes).
  final Set<String> marcos;

  DateTime? ultimaPartida;

  /// Chave de identidade no aparelho: nome normalizado.
  String get chave => chaveDoNome(nome);

  int get pontosTotais =>
      pontosPorJogo.values.fold(0, (soma, pontos) => soma + pontos);

  int pontosNoJogo(String jogoId) => pontosPorJogo[jogoId] ?? 0;

  bool temItem(String itemId) => itens.contains(itemId);

  bool estaEquipado(String itemId) => equipados.values.contains(itemId);

  Map<String, Object?> toJson() => {
    'nome': nome,
    'avatarId': avatarId,
    'corId': corId,
    'ehBot': ehBot,
    'pontosPorJogo': pontosPorJogo,
    'vitoriasPorJogo': vitoriasPorJogo,
    'partidas': partidas,
    'vitorias': vitorias,
    'moedas': moedas,
    'itens': itens.toList(),
    'equipados': equipados,
    'marcos': marcos.toList(),
    'ultimaPartida': ultimaPartida?.toIso8601String(),
  };

  static RankingPerfil? fromJson(Object? json) {
    if (json is! Map) return null;
    final nome = json['nome'];
    if (nome is! String || nome.trim().isEmpty) return null;
    Map<String, int> mapaInt(Object? valor) {
      if (valor is! Map) return {};
      return {
        for (final entrada in valor.entries)
          if (entrada.key is String && entrada.value is num)
            entrada.key as String: (entrada.value as num).toInt(),
      };
    }

    Set<String> conjunto(Object? valor) {
      if (valor is! List) return {};
      return {
        for (final item in valor)
          if (item is String) item,
      };
    }

    Map<String, String> mapaTexto(Object? valor) {
      if (valor is! Map) return {};
      return {
        for (final entrada in valor.entries)
          if (entrada.key is String && entrada.value is String)
            entrada.key as String: entrada.value as String,
      };
    }

    int inteiro(Object? valor) => valor is num ? valor.toInt() : 0;
    String texto(Object? valor) => valor is String ? valor : '';
    final ultima = json['ultimaPartida'];
    return RankingPerfil(
      nome: nome.trim(),
      avatarId: texto(json['avatarId']),
      corId: texto(json['corId']),
      ehBot: json['ehBot'] == true,
      pontosPorJogo: mapaInt(json['pontosPorJogo']),
      vitoriasPorJogo: mapaInt(json['vitoriasPorJogo']),
      partidas: inteiro(json['partidas']),
      vitorias: inteiro(json['vitorias']),
      moedas: inteiro(json['moedas']),
      itens: conjunto(json['itens']),
      equipados: mapaTexto(json['equipados']),
      marcos: conjunto(json['marcos']),
      ultimaPartida: ultima is String ? DateTime.tryParse(ultima) : null,
    );
  }
}

/// Normaliza o nome para chave: apara, minúsculas, espaços simples.
String chaveDoNome(String nome) =>
    nome.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Bots do elenco solo que já nascem no ranking com pontos simulados
/// (marcados como bots), para o ranking não começar vazio e o jogador
/// ter quem ultrapassar. Quando uma partida solo de verdade é
/// registrada com o mesmo nome, os pontos reais somam nestes.
const List<({String nome, String avatarId, String corId, int pontos})>
_botsIniciais = [
  (nome: 'Luca', avatarId: 'estrela', corId: 'amarelo', pontos: 620),
  (nome: 'Luna', avatarId: 'raposa', corId: 'laranja', pontos: 540),
  (nome: 'Téo', avatarId: 'coruja', corId: 'azul', pontos: 470),
  (nome: 'Cléo', avatarId: 'mago', corId: 'roxo', pontos: 390),
  (nome: 'Mia', avatarId: 'gato', corId: 'rosa', pontos: 310),
  (nome: 'Bento', avatarId: 'panda', corId: 'verde', pontos: 230),
  (nome: 'Nina', avatarId: 'sapo', corId: 'turquesa', pontos: 160),
  (nome: 'Dudu', avatarId: 'chef', corId: 'coral', pontos: 90),
];

/// Loja/ranking persistentes deste aparelho. Carregue com [carregar],
/// use os métodos e cada mutação já salva sozinha.
class RankingLojaStore {
  RankingLojaStore._(this._perfis);

  /// Chave única no `SharedPreferences`.
  static const String chavePrefs = 'turmora_ranking_loja_v1';

  final Map<String, RankingPerfil> _perfis;

  /// Store vazio em memória (testes e prévia), sem tocar o disco.
  /// Com [comBotsIniciais], já nasce com os bots simulados.
  factory RankingLojaStore.memoria({bool comBotsIniciais = true}) {
    final store = RankingLojaStore._({});
    if (comBotsIniciais) store._semearBots();
    return store;
  }

  /// Carrega do aparelho; na primeira vez, semeia os bots simulados.
  static Future<RankingLojaStore> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chavePrefs);
    if (raw == null || raw.isEmpty) {
      final store = RankingLojaStore.memoria();
      await store.salvar();
      return store;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['perfis'] is! List) {
        return RankingLojaStore.memoria();
      }
      final perfis = <String, RankingPerfil>{};
      for (final bruto in decoded['perfis'] as List) {
        final perfil = RankingPerfil.fromJson(bruto);
        if (perfil != null) perfis[perfil.chave] = perfil;
      }
      return RankingLojaStore._(perfis);
    } on FormatException {
      return RankingLojaStore.memoria();
    }
  }

  void _semearBots() {
    // Pontos simulados repartidos entre os jogos principais, com
    // partidas/vitórias coerentes com o total.
    const jogos = ['complete-frase', 'stop', 'desenho', 'impostor'];
    for (final bot in _botsIniciais) {
      final porJogo = <String, int>{};
      var restante = bot.pontos;
      for (var i = 0; i < jogos.length; i++) {
        final fatia = i == jogos.length - 1
            ? restante
            : (bot.pontos * [0.4, 0.3, 0.2][i]).round();
        porJogo[jogos[i]] = fatia;
        restante -= fatia;
      }
      final perfil = RankingPerfil(
        nome: bot.nome,
        avatarId: bot.avatarId,
        corId: bot.corId,
        ehBot: true,
        pontosPorJogo: porJogo,
        partidas: (bot.pontos / 55).round(),
        vitorias: (bot.pontos / 220).round(),
      );
      _perfis[perfil.chave] = perfil;
    }
  }

  /// Salva o estado atual no aparelho.
  Future<void> salvar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      chavePrefs,
      jsonEncode({
        'versao': 1,
        'perfis': [for (final perfil in _perfis.values) perfil.toJson()],
      }),
    );
  }

  /// Perfil de [nome], ou `null` se ainda não jogou neste aparelho.
  RankingPerfil? perfil(String nome) => _perfis[chaveDoNome(nome)];

  /// Perfil de [nome], criando um zerado se não existir (não salva;
  /// quem chama decide quando persistir).
  RankingPerfil garantirPerfil(
    String nome, {
    String avatarId = '',
    String corId = '',
    bool ehBot = false,
  }) {
    final chave = chaveDoNome(nome);
    final existente = _perfis[chave];
    if (existente != null) {
      if (avatarId.isNotEmpty) existente.avatarId = avatarId;
      if (corId.isNotEmpty) existente.corId = corId;
      if (ehBot) existente.ehBot = true;
      return existente;
    }
    final novo = RankingPerfil(
      nome: nome.trim(),
      avatarId: avatarId,
      corId: corId,
      ehBot: ehBot,
    );
    _perfis[chave] = novo;
    return novo;
  }

  /// Ranking ordenado: geral, ou só de [jogoId] se informado.
  /// Desempate: vitórias, depois menos partidas, depois nome.
  /// No ranking de um jogo, quem nunca pontuou nele fica fora.
  List<RankingPerfil> ranking({String? jogoId}) {
    final lista = _perfis.values
        .where((perfil) => jogoId == null || perfil.pontosNoJogo(jogoId) > 0)
        .toList();
    int pontosDe(RankingPerfil perfil) =>
        jogoId == null ? perfil.pontosTotais : perfil.pontosNoJogo(jogoId);
    lista.sort((a, b) {
      final porPontos = pontosDe(b).compareTo(pontosDe(a));
      if (porPontos != 0) return porPontos;
      final porVitorias = b.vitorias.compareTo(a.vitorias);
      if (porVitorias != 0) return porVitorias;
      final porPartidas = a.partidas.compareTo(b.partidas);
      if (porPartidas != 0) return porPartidas;
      return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
    });
    return lista;
  }

  /// Registra o resultado de uma partida: soma pontos de ranking a
  /// todos os participantes, credita moedas ao jogador local, avalia
  /// marcos dele e salva. Colocação ausente é derivada dos pontos
  /// (empate divide a melhor colocação).
  Future<RegistroPartida> registrarResultado({
    required String jogoId,
    required List<ParticipanteResultado> participantes,
    DateTime? data,
  }) async {
    final agora = data ?? DateTime.now();
    var pontosLocais = 0;
    var moedasLocais = 0;
    RankingPerfil? perfilLocal;

    for (final participante in participantes) {
      if (participante.nome.trim().isEmpty) continue;
      final colocacao =
          participante.colocacao ??
          1 +
              participantes
                  .where((outro) => outro.pontos > participante.pontos)
                  .length;
      final perfil = garantirPerfil(
        participante.nome,
        avatarId: participante.avatarId,
        corId: participante.corId,
        ehBot: participante.ehBot,
      );
      final ganhos = pontosDeRanking(
        colocacao: colocacao,
        pontos: participante.pontos,
      );
      perfil.pontosPorJogo[jogoId] = perfil.pontosNoJogo(jogoId) + ganhos;
      perfil.partidas += 1;
      if (colocacao == 1) {
        perfil.vitorias += 1;
        perfil.vitoriasPorJogo[jogoId] =
            (perfil.vitoriasPorJogo[jogoId] ?? 0) + 1;
      }
      perfil.ultimaPartida = agora;
      if (participante.ehLocal && !participante.ehBot) {
        perfilLocal = perfil;
        pontosLocais += ganhos;
        final moedas = moedasDaPartida(
          colocacao: colocacao,
          pontos: participante.pontos,
        );
        perfil.moedas += moedas;
        moedasLocais += moedas;
      }
    }

    var marcosNovos = const <MarcoPremiacao>[];
    var itensNovos = const <ItemLoja>[];
    if (perfilLocal != null) {
      final premiacao = _avaliarMarcos(perfilLocal);
      marcosNovos = premiacao.marcos;
      itensNovos = premiacao.itens;
      moedasLocais += premiacao.moedas;
    }
    await salvar();
    return RegistroPartida(
      pontosRankingGanhos: pontosLocais,
      moedasGanhas: moedasLocais,
      marcosNovos: marcosNovos,
      itensNovos: itensNovos,
    );
  }

  /// Compra [itemId] para [nome] com as moedas dele. Em caso de
  /// sucesso já equipa o item (se equipável), avalia marcos de
  /// coleção e salva.
  Future<CompraResultado> comprar(String nome, String itemId) async {
    final item = itemDoCatalogo(itemId);
    if (item == null) return CompraResultado.desconhecido;
    if (!item.vendavel) return CompraResultado.naoVendavel;
    final perfil = garantirPerfil(nome);
    if (perfil.temItem(itemId)) return CompraResultado.jaTem;
    if (perfil.moedas < item.preco!) return CompraResultado.semMoedas;
    perfil.moedas -= item.preco!;
    perfil.itens.add(itemId);
    if (item.equipavel) {
      perfil.equipados[item.categoria.name] = itemId;
    }
    _avaliarMarcos(perfil);
    await salvar();
    return CompraResultado.ok;
  }

  /// Equipa um item já desbloqueado (troca o da mesma categoria).
  /// Devolve `false` se o jogador não tem o item ou ele não equipa.
  Future<bool> equipar(String nome, String itemId) async {
    final item = itemDoCatalogo(itemId);
    final jogador = perfil(nome);
    if (item == null || jogador == null || !item.equipavel) return false;
    if (!jogador.temItem(itemId)) return false;
    jogador.equipados[item.categoria.name] = itemId;
    await salvar();
    return true;
  }

  /// Desequipa a categoria do item (volta ao visual padrão dela).
  Future<bool> desequipar(String nome, String itemId) async {
    final item = itemDoCatalogo(itemId);
    final jogador = perfil(nome);
    if (item == null || jogador == null) return false;
    if (jogador.equipados[item.categoria.name] != itemId) return false;
    jogador.equipados.remove(item.categoria.name);
    await salvar();
    return true;
  }

  /// Itens desbloqueados de [nome], na ordem do catálogo.
  List<ItemLoja> colecao(String nome) {
    final jogador = perfil(nome);
    if (jogador == null) return const [];
    return [
      for (final item in catalogoLoja)
        if (jogador.temItem(item.id)) item,
    ];
  }

  /// Estilo codificado com os itens equipados de [nome] aplicados
  /// por cima de [estiloEncode] (formato `v2|ac=...|mo=...`, ver
  /// `AvatarStyle.encode`). Sem perfil ou sem equipados, devolve o
  /// encode original.
  String estiloComEquipados(String nome, String estiloEncode) {
    final jogador = perfil(nome);
    if (jogador == null || jogador.equipados.isEmpty) return estiloEncode;
    final campos = <String, String>{};
    for (final parte in estiloEncode.split('|')) {
      final separador = parte.indexOf('=');
      if (separador <= 0) continue;
      campos[parte.substring(0, separador)] = parte.substring(separador + 1);
    }
    for (final itemId in jogador.equipados.values) {
      final item = itemDoCatalogo(itemId);
      if (item != null && item.equipavel) {
        campos[item.campoEstilo!] = item.valorEstilo!;
      }
    }
    if (campos.isEmpty) return estiloEncode;
    final ordem = ['ac', 'ex', 'po', 'fu', 'mo', 'an', 'pe', 'ca', 'ro'];
    final partes = [
      'v2',
      for (final chave in ordem)
        if (campos.containsKey(chave)) '$chave=${campos[chave]}',
      for (final entrada in campos.entries)
        if (!ordem.contains(entrada.key)) '${entrada.key}=${entrada.value}',
    ];
    return partes.join('|');
  }

  /// Premia os marcos que [perfil] acabou de bater (uma vez cada):
  /// credita as moedas e desbloqueia o item especial, se houver.
  ({List<MarcoPremiacao> marcos, List<ItemLoja> itens, int moedas})
  _avaliarMarcos(RankingPerfil perfil) {
    bool bateu(String id) => switch (id) {
      'primeira-partida' => perfil.partidas >= 1,
      'primeira-vitoria' => perfil.vitorias >= 1,
      'partidas-5' => perfil.partidas >= 5,
      'partidas-10' => perfil.partidas >= 10,
      'partidas-25' => perfil.partidas >= 25,
      'partidas-50' => perfil.partidas >= 50,
      'pontos-500' => perfil.pontosTotais >= 500,
      'pontos-1500' => perfil.pontosTotais >= 1500,
      'pontos-4000' => perfil.pontosTotais >= 4000,
      'vencer-3-jogos' =>
        perfil.vitoriasPorJogo.values.where((v) => v > 0).length >= 3,
      'colecao-5' => perfil.itens.length >= 5,
      'colecao-10' => perfil.itens.length >= 10,
      _ => false,
    };
    final marcos = <MarcoPremiacao>[];
    final itens = <ItemLoja>[];
    var moedas = 0;
    for (final marco in marcosPremiacao) {
      if (perfil.marcos.contains(marco.id) || !bateu(marco.id)) continue;
      perfil.marcos.add(marco.id);
      perfil.moedas += marco.moedas;
      moedas += marco.moedas;
      marcos.add(marco);
      final itemId = marco.itemId;
      if (itemId != null && !perfil.temItem(itemId)) {
        perfil.itens.add(itemId);
        final item = itemDoCatalogo(itemId);
        if (item != null) itens.add(item);
      }
    }
    return (marcos: marcos, itens: itens, moedas: moedas);
  }
}
