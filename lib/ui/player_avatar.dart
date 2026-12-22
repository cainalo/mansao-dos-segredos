/// Personalização do jogador da Turmora: personagem, cor, estilo e apelido.
///
/// Tudo desenhado em código ([CustomPaint], sem emoji como ícone e sem
/// imagem gerada): 24 personagens, 16 cores e um [AvatarStyle] com
/// acessório, expressão, pose, fundo, moldura, animação, tom de pele,
/// cabelo e roupa. O perfil ([PlayerProfile]) é salvo no aparelho e vale
/// para anfitrião e convidado, partida após partida; perfis nomeados
/// reutilizáveis ficam em [PlayerProfile.loadSalvos].
///
/// Contrato consumido pelas outras telas (lobby, respostas reveladas,
/// pódio): cada jogador carrega `avatarId` e `corId` (Strings) na visão
/// do jogo e no lobby. Para desenhar, basta:
///
/// ```dart
/// PlayerAvatar(avatarId: jogador['avatarId'] as String? ?? '',
///              corId: jogador['corId'] as String? ?? '', size: 44)
/// ```
///
/// Quem também carrega o estilo codificado ([AvatarStyle.encode]) passa
/// `estilo: AvatarStyle.decode(jogador['estilo'] as String?)` e ganha
/// acessório, fundo, moldura e animação. Ids desconhecidos (cliente mais
/// novo, dado antigo) caem nos padrões via funções `normalize*` — nunca
/// quebram a tela.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../multiplayer/protocol.dart' show defaultAvatarId, defaultCorId;
import 'brand.dart';

export '../multiplayer/protocol.dart' show defaultAvatarId, defaultCorId;

/// Uma opção nomeada de catálogo (personagem, acessório, fundo...).
class PlayerAvatarOption {
  const PlayerAvatarOption({required this.id, required this.name});

  final String id;
  final String name;
}

/// Uma cor nomeada de catálogo (cor do jogador, pele, cabelo, roupa).
class PlayerColorOption {
  const PlayerColorOption({
    required this.id,
    required this.name,
    required this.color,
  });

  final String id;
  final String name;
  final Color color;
}

/// Personagens disponíveis, na ordem da grade de escolha. Os 12 primeiros
/// são os originais (ids estáveis); os demais entraram depois.
const List<PlayerAvatarOption> playerAvatarOptions = [
  PlayerAvatarOption(id: 'raposa', name: 'Raposa'),
  PlayerAvatarOption(id: 'coruja', name: 'Coruja'),
  PlayerAvatarOption(id: 'gato', name: 'Gato'),
  PlayerAvatarOption(id: 'panda', name: 'Panda'),
  PlayerAvatarOption(id: 'sapo', name: 'Sapo'),
  PlayerAvatarOption(id: 'robo', name: 'Robô'),
  PlayerAvatarOption(id: 'astronauta', name: 'Astronauta'),
  PlayerAvatarOption(id: 'pirata', name: 'Pirata'),
  PlayerAvatarOption(id: 'mago', name: 'Mago'),
  PlayerAvatarOption(id: 'chef', name: 'Chef'),
  PlayerAvatarOption(id: 'fantasma', name: 'Fantasma'),
  PlayerAvatarOption(id: 'estrela', name: 'Estrela'),
  PlayerAvatarOption(id: 'cachorro', name: 'Cachorro'),
  PlayerAvatarOption(id: 'coelho', name: 'Coelho'),
  PlayerAvatarOption(id: 'urso', name: 'Urso'),
  PlayerAvatarOption(id: 'pinguim', name: 'Pinguim'),
  PlayerAvatarOption(id: 'leao', name: 'Leão'),
  PlayerAvatarOption(id: 'tartaruga', name: 'Tartaruga'),
  PlayerAvatarOption(id: 'polvo', name: 'Polvo'),
  PlayerAvatarOption(id: 'dinossauro', name: 'Dinossauro'),
  PlayerAvatarOption(id: 'unicornio', name: 'Unicórnio'),
  PlayerAvatarOption(id: 'dragaozinho', name: 'Dragão'),
  PlayerAvatarOption(id: 'humano', name: 'Humano'),
  PlayerAvatarOption(id: 'humana', name: 'Humana'),
];

/// Cores do jogador (fundo do distintivo e detalhes do personagem).
/// As 9 primeiras são as originais (ids estáveis).
const List<PlayerColorOption> playerColorOptions = [
  PlayerColorOption(id: 'amarelo', name: 'Amarelo', color: Color(0xFFFFC83D)),
  PlayerColorOption(id: 'coral', name: 'Coral', color: Color(0xFFFF586F)),
  PlayerColorOption(id: 'rosa', name: 'Rosa', color: Color(0xFFFF7AC6)),
  PlayerColorOption(id: 'roxo', name: 'Roxo', color: Color(0xFF9B6BFF)),
  PlayerColorOption(id: 'azul', name: 'Azul', color: Color(0xFF3196FF)),
  PlayerColorOption(id: 'turquesa', name: 'Turquesa', color: Color(0xFF2ED3C6)),
  PlayerColorOption(id: 'verde', name: 'Verde', color: Color(0xFF53D6B0)),
  PlayerColorOption(id: 'laranja', name: 'Laranja', color: Color(0xFFFF8A3D)),
  PlayerColorOption(id: 'vermelho', name: 'Vermelho', color: Color(0xFFE63B4E)),
  PlayerColorOption(id: 'lima', name: 'Lima', color: Color(0xFFA6E22E)),
  PlayerColorOption(id: 'ouro', name: 'Ouro', color: Color(0xFFE8A317)),
  PlayerColorOption(id: 'magenta', name: 'Magenta', color: Color(0xFFE83E8C)),
  PlayerColorOption(id: 'indigo', name: 'Índigo', color: Color(0xFF5B5BD6)),
  PlayerColorOption(id: 'ceu', name: 'Céu', color: Color(0xFF6EC6FF)),
  PlayerColorOption(id: 'vinho', name: 'Vinho', color: Color(0xFFB03060)),
  PlayerColorOption(id: 'grafite', name: 'Grafite', color: Color(0xFF5A6478)),
];

/// Acessórios desenhados por cima do personagem (`nenhum` = só o personagem,
/// que já tem os detalhes próprios dele).
const List<PlayerAvatarOption> acessorioOptions = [
  PlayerAvatarOption(id: 'nenhum', name: 'Nenhum'),
  PlayerAvatarOption(id: 'coroa', name: 'Coroa'),
  PlayerAvatarOption(id: 'chapeu', name: 'Chapéu'),
  PlayerAvatarOption(id: 'bone', name: 'Boné'),
  PlayerAvatarOption(id: 'laco', name: 'Laço'),
  PlayerAvatarOption(id: 'oculos', name: 'Óculos'),
  PlayerAvatarOption(id: 'oculos-sol', name: 'Óculos de sol'),
  PlayerAvatarOption(id: 'fone', name: 'Fone'),
  PlayerAvatarOption(id: 'bigode', name: 'Bigode'),
  PlayerAvatarOption(id: 'gravata-borboleta', name: 'Gravata borboleta'),
  PlayerAvatarOption(id: 'flor', name: 'Flor'),
  PlayerAvatarOption(id: 'chifres', name: 'Chifres'),
  PlayerAvatarOption(id: 'aureola', name: 'Auréola'),
  PlayerAvatarOption(id: 'cachecol', name: 'Cachecol'),
];

/// Expressões do rosto (olhos e boca).
const List<PlayerAvatarOption> expressaoOptions = [
  PlayerAvatarOption(id: 'feliz', name: 'Feliz'),
  PlayerAvatarOption(id: 'piscando', name: 'Piscando'),
  PlayerAvatarOption(id: 'surpreso', name: 'Surpreso'),
  PlayerAvatarOption(id: 'confiante', name: 'Confiante'),
  PlayerAvatarOption(id: 'apaixonado', name: 'Apaixonado'),
  PlayerAvatarOption(id: 'dormindo', name: 'Dormindo'),
];

/// Poses do personagem dentro do distintivo.
const List<PlayerAvatarOption> poseOptions = [
  PlayerAvatarOption(id: 'reto', name: 'Reto'),
  PlayerAvatarOption(id: 'inclinado-esq', name: 'Inclinado à esquerda'),
  PlayerAvatarOption(id: 'inclinado-dir', name: 'Inclinado à direita'),
  PlayerAvatarOption(id: 'virado', name: 'Virado'),
  PlayerAvatarOption(id: 'pulando', name: 'Pulando'),
];

/// Fundos do distintivo, atrás do personagem.
const List<PlayerAvatarOption> fundoOptions = [
  PlayerAvatarOption(id: 'liso', name: 'Liso'),
  PlayerAvatarOption(id: 'confete', name: 'Confete'),
  PlayerAvatarOption(id: 'raios', name: 'Raios'),
  PlayerAvatarOption(id: 'bolinhas', name: 'Bolinhas'),
  PlayerAvatarOption(id: 'listras', name: 'Listras'),
  PlayerAvatarOption(id: 'estrelas', name: 'Estrelas'),
  PlayerAvatarOption(id: 'xadrez', name: 'Xadrez'),
  PlayerAvatarOption(id: 'palco', name: 'Palco'),
];

/// Molduras (forma do recorte + borda) do distintivo.
const List<PlayerAvatarOption> molduraOptions = [
  PlayerAvatarOption(id: 'circulo', name: 'Círculo'),
  PlayerAvatarOption(id: 'anel-ouro', name: 'Anel de ouro'),
  PlayerAvatarOption(id: 'anel-prata', name: 'Anel de prata'),
  PlayerAvatarOption(id: 'escudo', name: 'Escudo'),
  PlayerAvatarOption(id: 'estrela', name: 'Estrela'),
  PlayerAvatarOption(id: 'hexagono', name: 'Hexágono'),
  PlayerAvatarOption(id: 'quadrado', name: 'Quadrado'),
];

/// Animações em código do distintivo (respeitam `disableAnimations`).
const List<PlayerAvatarOption> animacaoOptions = [
  PlayerAvatarOption(id: 'parado', name: 'Parado'),
  PlayerAvatarOption(id: 'pulo', name: 'Pulo'),
  PlayerAvatarOption(id: 'giro', name: 'Giro'),
  PlayerAvatarOption(id: 'piscar', name: 'Piscar'),
  PlayerAvatarOption(id: 'aceno', name: 'Aceno'),
  PlayerAvatarOption(id: 'comemoracao', name: 'Comemoração'),
];

/// Tons de pele (personagens humanos e humanoides: astronauta, pirata,
/// mago, chef).
const List<PlayerColorOption> peleOptions = [
  PlayerColorOption(id: '1', name: 'Tom 1', color: Color(0xFFF6D7B8)),
  PlayerColorOption(id: '2', name: 'Tom 2', color: Color(0xFFF0BE96)),
  PlayerColorOption(id: '3', name: 'Tom 3', color: Color(0xFFE0A173)),
  PlayerColorOption(id: '4', name: 'Tom 4', color: Color(0xFFC97E4E)),
  PlayerColorOption(id: '5', name: 'Tom 5', color: Color(0xFF9C5A33)),
  PlayerColorOption(id: '6', name: 'Tom 6', color: Color(0xFF6B3F22)),
];

/// Cores de cabelo (humano/humana; o corte é do personagem).
const List<PlayerColorOption> cabeloOptions = [
  PlayerColorOption(id: 'preto', name: 'Preto', color: Color(0xFF2B2438)),
  PlayerColorOption(id: 'castanho', name: 'Castanho', color: Color(0xFF6B4226)),
  PlayerColorOption(id: 'loiro', name: 'Loiro', color: Color(0xFFE8C15A)),
  PlayerColorOption(id: 'ruivo', name: 'Ruivo', color: Color(0xFFC85A2E)),
  PlayerColorOption(id: 'grisalho', name: 'Grisalho', color: Color(0xFFC9CED6)),
  PlayerColorOption(id: 'rosa', name: 'Rosa', color: Color(0xFFFF7AC6)),
  PlayerColorOption(id: 'azul', name: 'Azul', color: Color(0xFF3196FF)),
  PlayerColorOption(id: 'verde', name: 'Verde', color: Color(0xFF2FBF71)),
];

/// Cores de roupa (humano/humana): as 9 cores originais do jogador.
final List<PlayerColorOption> roupaOptions = playerColorOptions
    .take(9)
    .toList(growable: false);

String _normalizeOption(
  String? id,
  List<PlayerAvatarOption> options,
  String fallback,
) {
  final normalized = id?.trim().toLowerCase() ?? '';
  for (final option in options) {
    if (option.id == normalized) return normalized;
  }
  return fallback;
}

String _normalizeColor(
  String? id,
  List<PlayerColorOption> options,
  String fallback,
) {
  final normalized = id?.trim().toLowerCase() ?? '';
  for (final option in options) {
    if (option.id == normalized) return normalized;
  }
  return fallback;
}

/// Id válido do catálogo, ou o padrão para vazio/desconhecido.
String normalizeAvatarId(String? avatarId) =>
    _normalizeOption(avatarId, playerAvatarOptions, defaultAvatarId);

/// Id válido do catálogo, ou o padrão para vazio/desconhecido.
String normalizeCorId(String? corId) =>
    _normalizeColor(corId, playerColorOptions, defaultCorId);

String normalizeAcessorioId(String? id) =>
    _normalizeOption(id, acessorioOptions, AvatarStyle.padrao.acessorioId);

String normalizeExpressaoId(String? id) =>
    _normalizeOption(id, expressaoOptions, AvatarStyle.padrao.expressaoId);

String normalizePoseId(String? id) =>
    _normalizeOption(id, poseOptions, AvatarStyle.padrao.poseId);

String normalizeFundoId(String? id) =>
    _normalizeOption(id, fundoOptions, AvatarStyle.padrao.fundoId);

String normalizeMolduraId(String? id) =>
    _normalizeOption(id, molduraOptions, AvatarStyle.padrao.molduraId);

String normalizeAnimacaoId(String? id) =>
    _normalizeOption(id, animacaoOptions, AvatarStyle.padrao.animacaoId);

String normalizePeleId(String? id) =>
    _normalizeColor(id, peleOptions, AvatarStyle.padrao.peleId);

String normalizeCabeloId(String? id) =>
    _normalizeColor(id, cabeloOptions, AvatarStyle.padrao.cabeloId);

String normalizeRoupaId(String? id) =>
    _normalizeColor(id, roupaOptions, AvatarStyle.padrao.roupaId);

PlayerAvatarOption _optionOf(List<PlayerAvatarOption> options, String id) =>
    options.firstWhere((option) => option.id == id);

PlayerColorOption _colorOf(List<PlayerColorOption> options, String id) =>
    options.firstWhere((option) => option.id == id);

/// Opção do personagem (já normalizada).
PlayerAvatarOption avatarOption(String? avatarId) =>
    _optionOf(playerAvatarOptions, normalizeAvatarId(avatarId));

/// Opção da cor (já normalizada).
PlayerColorOption colorOption(String? corId) =>
    _colorOf(playerColorOptions, normalizeCorId(corId));

PlayerAvatarOption acessorioOption(String? id) =>
    _optionOf(acessorioOptions, normalizeAcessorioId(id));

PlayerAvatarOption expressaoOption(String? id) =>
    _optionOf(expressaoOptions, normalizeExpressaoId(id));

PlayerAvatarOption poseOption(String? id) =>
    _optionOf(poseOptions, normalizePoseId(id));

PlayerAvatarOption fundoOption(String? id) =>
    _optionOf(fundoOptions, normalizeFundoId(id));

PlayerAvatarOption molduraOption(String? id) =>
    _optionOf(molduraOptions, normalizeMolduraId(id));

PlayerAvatarOption animacaoOption(String? id) =>
    _optionOf(animacaoOptions, normalizeAnimacaoId(id));

PlayerColorOption peleOption(String? id) =>
    _colorOf(peleOptions, normalizePeleId(id));

PlayerColorOption cabeloOption(String? id) =>
    _colorOf(cabeloOptions, normalizeCabeloId(id));

PlayerColorOption roupaOption(String? id) =>
    _colorOf(roupaOptions, normalizeRoupaId(id));

/// A cor em si, para anéis, bordas e destaques ao redor do avatar.
Color corDoJogador(String? corId) => colorOption(corId).color;

/// Estilo do avatar além de personagem e cor: acessório, expressão, pose,
/// fundo, moldura, animação, pele, cabelo e roupa.
///
/// Imutável e codificável numa String compacta para viajar no protocolo
/// e no SharedPreferences:
///
/// `v2|ac=coroa|ex=feliz|po=reto|fu=confete|mo=ouro|an=pulo|pe=2|ca=castanho|ro=azul`
///
/// [decode] é tolerante: lixo, versão futura, chaves desconhecidas e ids
/// fora do catálogo caem nos padrões campo a campo, sem lançar.
class AvatarStyle {
  const AvatarStyle({
    this.acessorioId = 'nenhum',
    this.expressaoId = 'feliz',
    this.poseId = 'reto',
    this.fundoId = 'confete',
    this.molduraId = 'circulo',
    this.animacaoId = 'parado',
    this.peleId = '2',
    this.cabeloId = 'castanho',
    this.roupaId = 'azul',
  });

  /// Estilo padrão (o visual histórico do distintivo).
  static const AvatarStyle padrao = AvatarStyle();

  final String acessorioId;
  final String expressaoId;
  final String poseId;
  final String fundoId;
  final String molduraId;
  final String animacaoId;

  /// Tom de pele (`'1'`..`'6'`, ver [peleOptions]).
  final String peleId;

  /// Cor do cabelo (ver [cabeloOptions]).
  final String cabeloId;

  /// Cor da roupa (ver [roupaOptions]).
  final String roupaId;

  /// Cópia com os campos trocados (ids normalizados contra o catálogo).
  AvatarStyle copyWith({
    String? acessorioId,
    String? expressaoId,
    String? poseId,
    String? fundoId,
    String? molduraId,
    String? animacaoId,
    String? peleId,
    String? cabeloId,
    String? roupaId,
  }) {
    return AvatarStyle(
      acessorioId: normalizeAcessorioId(acessorioId ?? this.acessorioId),
      expressaoId: normalizeExpressaoId(expressaoId ?? this.expressaoId),
      poseId: normalizePoseId(poseId ?? this.poseId),
      fundoId: normalizeFundoId(fundoId ?? this.fundoId),
      molduraId: normalizeMolduraId(molduraId ?? this.molduraId),
      animacaoId: normalizeAnimacaoId(animacaoId ?? this.animacaoId),
      peleId: normalizePeleId(peleId ?? this.peleId),
      cabeloId: normalizeCabeloId(cabeloId ?? this.cabeloId),
      roupaId: normalizeRoupaId(roupaId ?? this.roupaId),
    );
  }

  /// Este estilo com todos os ids validados contra o catálogo.
  AvatarStyle get normalizado => copyWith();

  /// String compacta e estável para protocolo/persistência.
  String encode() {
    final style = normalizado;
    return 'v2'
        '|ac=${style.acessorioId}'
        '|ex=${style.expressaoId}'
        '|po=${style.poseId}'
        '|fu=${style.fundoId}'
        '|mo=${style.molduraId}'
        '|an=${style.animacaoId}'
        '|pe=${style.peleId}'
        '|ca=${style.cabeloId}'
        '|ro=${style.roupaId}';
  }

  /// Lê um estilo codificado; qualquer lixo vira padrão, campo a campo.
  static AvatarStyle decode(String? encoded) {
    if (encoded == null || encoded.trim().isEmpty) return padrao;
    var style = padrao;
    for (final part in encoded.split('|')) {
      final separator = part.indexOf('=');
      if (separator <= 0) continue; // versão ('v2') ou lixo: ignora.
      final key = part.substring(0, separator).trim().toLowerCase();
      final value = part.substring(separator + 1).trim();
      style = switch (key) {
        'ac' => style.copyWith(acessorioId: value),
        'ex' => style.copyWith(expressaoId: value),
        'po' => style.copyWith(poseId: value),
        'fu' => style.copyWith(fundoId: value),
        'mo' => style.copyWith(molduraId: value),
        'an' => style.copyWith(animacaoId: value),
        'pe' => style.copyWith(peleId: value),
        'ca' => style.copyWith(cabeloId: value),
        'ro' => style.copyWith(roupaId: value),
        _ => style, // chave de versão futura: ignora.
      };
    }
    return style;
  }

  /// Estilo sorteado (botão Aleatorizar e bots). Acessório sai em ~3 de
  /// cada 4 sorteios; o resto é uniforme nos catálogos.
  static AvatarStyle aleatorio(math.Random random) {
    String pick(List<PlayerAvatarOption> options) =>
        options[random.nextInt(options.length)].id;
    String pickColor(List<PlayerColorOption> options) =>
        options[random.nextInt(options.length)].id;
    return AvatarStyle(
      acessorioId: random.nextInt(4) == 0
          ? 'nenhum'
          : pick(acessorioOptions.skip(1).toList(growable: false)),
      expressaoId: pick(expressaoOptions),
      poseId: pick(poseOptions),
      fundoId: pick(fundoOptions),
      molduraId: pick(molduraOptions),
      animacaoId: pick(animacaoOptions),
      peleId: pickColor(peleOptions),
      cabeloId: pickColor(cabeloOptions),
      roupaId: pickColor(roupaOptions),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AvatarStyle &&
      other.acessorioId == acessorioId &&
      other.expressaoId == expressaoId &&
      other.poseId == poseId &&
      other.fundoId == fundoId &&
      other.molduraId == molduraId &&
      other.animacaoId == animacaoId &&
      other.peleId == peleId &&
      other.cabeloId == cabeloId &&
      other.roupaId == roupaId;

  @override
  int get hashCode => Object.hash(
    acessorioId,
    expressaoId,
    poseId,
    fundoId,
    molduraId,
    animacaoId,
    peleId,
    cabeloId,
    roupaId,
  );

  @override
  String toString() => 'AvatarStyle(${encode()})';
}

/// Perfil salvo do jogador neste aparelho: apelido, personagem, cor e
/// estilo. Além do perfil atual, dá para guardar até [maxPerfisSalvos]
/// perfis nomeados reutilizáveis ([loadSalvos]/[salvarSalvo]/[apagarSalvo]).
class PlayerProfile {
  const PlayerProfile({
    this.nome = '',
    this.avatarId = defaultAvatarId,
    this.corId = defaultCorId,
    this.estilo = AvatarStyle.padrao,
  });

  /// Apelido exibido na sala (pode estar vazio antes da primeira escolha).
  final String nome;
  final String avatarId;
  final String corId;
  final AvatarStyle estilo;

  static const String nomeKey = 'turmora_perfil_nome';
  static const String avatarKey = 'turmora_perfil_avatar';
  static const String corKey = 'turmora_perfil_cor';
  static const String estiloKey = 'turmora_perfil_estilo';
  static const String salvosKey = 'turmora_perfis_salvos';

  /// Teto de perfis nomeados guardados; ao passar, o mais antigo sai.
  static const int maxPerfisSalvos = 8;

  /// Chave antiga do nome (pré-personalização), lida como reserva e
  /// mantida em sincronia para telas antigas continuarem vendo o nome.
  static const String legacyNomeKey = 'mp_nome';

  PlayerProfile copyWith({
    String? nome,
    String? avatarId,
    String? corId,
    AvatarStyle? estilo,
  }) {
    return PlayerProfile(
      nome: nome ?? this.nome,
      avatarId: normalizeAvatarId(avatarId ?? this.avatarId),
      corId: normalizeCorId(corId ?? this.corId),
      estilo: (estilo ?? this.estilo).normalizado,
    );
  }

  /// Carrega o perfil salvo; sem nada salvo, devolve os padrões.
  static Future<PlayerProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    return PlayerProfile(
      nome: prefs.getString(nomeKey) ?? prefs.getString(legacyNomeKey) ?? '',
      avatarId: normalizeAvatarId(prefs.getString(avatarKey)),
      corId: normalizeCorId(prefs.getString(corKey)),
      estilo: AvatarStyle.decode(prefs.getString(estiloKey)),
    );
  }

  /// Salva o perfil para as próximas partidas.
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(nomeKey, nome.trim());
    await prefs.setString(avatarKey, normalizeAvatarId(avatarId));
    await prefs.setString(corKey, normalizeCorId(corId));
    await prefs.setString(estiloKey, estilo.encode());
    await prefs.setString(legacyNomeKey, nome.trim());
  }

  Map<String, Object?> toJson() => {
    'nome': nome.trim(),
    'avatarId': normalizeAvatarId(avatarId),
    'corId': normalizeCorId(corId),
    'estilo': estilo.encode(),
  };

  /// Lê um perfil de JSON tolerando campos faltando ou de outro tipo.
  static PlayerProfile fromJson(Object? json) {
    if (json is! Map) return const PlayerProfile();
    String text(String key) {
      final value = json[key];
      return value is String ? value : '';
    }

    return PlayerProfile(
      nome: text('nome'),
      avatarId: normalizeAvatarId(text('avatarId')),
      corId: normalizeCorId(text('corId')),
      estilo: AvatarStyle.decode(text('estilo')),
    );
  }

  /// Perfis nomeados salvos, do mais recente para o mais antigo.
  static Future<List<PlayerProfile>> loadSalvos() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(salvosKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .map(PlayerProfile.fromJson)
          .where((profile) => profile.nome.trim().isNotEmpty)
          .take(maxPerfisSalvos)
          .toList(growable: false);
    } on FormatException {
      return const [];
    }
  }

  static Future<List<PlayerProfile>> _saveSalvos(
    List<PlayerProfile> salvos,
  ) async {
    final capped = salvos.take(maxPerfisSalvos).toList(growable: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      salvosKey,
      jsonEncode([for (final profile in capped) profile.toJson()]),
    );
    return capped;
  }

  /// Guarda [profile] como perfil nomeado reutilizável (o nome é a chave:
  /// salvar com o mesmo nome substitui e volta para a frente da lista).
  /// Devolve a lista atualizada, já com o teto de [maxPerfisSalvos].
  static Future<List<PlayerProfile>> salvarSalvo(PlayerProfile profile) async {
    final nome = profile.nome.trim().isEmpty
        ? avatarOption(profile.avatarId).name
        : profile.nome.trim();
    final salvos = await loadSalvos();
    return _saveSalvos([
      profile.copyWith(nome: nome),
      for (final salvo in salvos)
        if (salvo.nome.trim().toLowerCase() != nome.toLowerCase()) salvo,
    ]);
  }

  /// Apaga o perfil nomeado [nome]. Devolve a lista atualizada.
  static Future<List<PlayerProfile>> apagarSalvo(String nome) async {
    final salvos = await loadSalvos();
    return _saveSalvos([
      for (final salvo in salvos)
        if (salvo.nome.trim().toLowerCase() != nome.trim().toLowerCase()) salvo,
    ]);
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerProfile &&
      other.nome == nome &&
      other.avatarId == avatarId &&
      other.corId == corId &&
      other.estilo == estilo;

  @override
  int get hashCode => Object.hash(nome, avatarId, corId, estilo);

  @override
  String toString() => 'PlayerProfile($nome, $avatarId, $corId, $estilo)';
}

/// Distintivo do personagem: forma da moldura na cor do jogador, fundo,
/// personagem com pose/expressão e acessório, tudo desenhado em código.
/// Ids desconhecidos viram o padrão.
///
/// Animação: [animado] `null` (padrão) anima só quando [size] >= 40 —
/// distintivos pequenos em listas ficam parados e não gastam ticker.
/// `true` força (respeitando `MediaQuery.disableAnimations`), `false`
/// desliga sempre (grades do editor usam `false`). A animação em si vem
/// de [AvatarStyle.animacaoId]; `parado` nunca anima.
class PlayerAvatar extends StatefulWidget {
  const PlayerAvatar({
    super.key,
    required this.avatarId,
    required this.corId,
    this.size = 48,
    this.estilo,
    this.animado,
  });

  final String avatarId;
  final String corId;
  final double size;

  /// Estilo completo; `null` usa [AvatarStyle.padrao].
  final AvatarStyle? estilo;

  /// Ver a documentação da classe: `null` = automático por tamanho.
  final bool? animado;

  @override
  State<PlayerAvatar> createState() => _PlayerAvatarState();
}

class _PlayerAvatarState extends State<PlayerAvatar>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  String? _controllerAnimacao;

  AvatarStyle get _estilo => (widget.estilo ?? AvatarStyle.padrao).normalizado;

  bool get _querAnimar =>
      (widget.animado ?? widget.size >= 40) && _estilo.animacaoId != 'parado';

  static Duration _duracao(String animacaoId) => switch (animacaoId) {
    'pulo' => const Duration(milliseconds: 900),
    'giro' => const Duration(milliseconds: 2400),
    'piscar' => const Duration(milliseconds: 2800),
    'aceno' => const Duration(milliseconds: 1600),
    'comemoracao' => const Duration(milliseconds: 1100),
    _ => const Duration(milliseconds: 1000),
  };

  void _syncController() {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final deveAnimar = _querAnimar && !disableAnimations;
    if (!deveAnimar) {
      _controller?.dispose();
      _controller = null;
      _controllerAnimacao = null;
      return;
    }
    if (_controller != null && _controllerAnimacao == _estilo.animacaoId) {
      return;
    }
    _controller?.dispose();
    _controllerAnimacao = _estilo.animacaoId;
    _controller = AnimationController(
      vsync: this,
      duration: _duracao(_estilo.animacaoId),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(PlayerAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncController();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// Transformação da animação no instante [t] (0..1, em loop).
  Matrix4 _transform(double t) {
    final size = widget.size;
    final wave = math.sin(2 * math.pi * t);
    return switch (_estilo.animacaoId) {
      // Sobe e desce suave, com leve achatamento ao pousar.
      'pulo' => Matrix4.translationValues(
        0,
        -math.sin(math.pi * t) * size * 0.09,
        0,
      ),
      // Balanço de rotação vai-e-volta (nunca giro contínuo enjoativo).
      'giro' => Matrix4.rotationZ(wave * 0.13),
      // Achatamento vertical breve uma vez por ciclo.
      'piscar' => Matrix4.diagonal3Values(
        1,
        1 - 0.07 * math.max(0, 1 - (t - 0.5).abs() / 0.07),
        1,
      ),
      // Inclinação oscilante a partir da base, como acenando.
      'aceno' =>
        Matrix4.translationValues(0, size / 2, 0) *
            Matrix4.rotationZ(math.sin(4 * math.pi * t) * 0.07) *
            Matrix4.translationValues(0, -size / 2, 0),
      // Pulo com escala e balanço: festa.
      'comemoracao' =>
        Matrix4.translationValues(0, -math.sin(math.pi * t) * size * 0.11, 0) *
            Matrix4.rotationZ(wave * 0.06) *
            Matrix4.diagonal3Values(
              1 + 0.045 * math.sin(math.pi * t),
              1 + 0.045 * math.sin(math.pi * t),
              1,
            ),
      _ => Matrix4.identity(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final avatar = avatarOption(widget.avatarId);
    final cor = colorOption(widget.corId);
    final estilo = _estilo;
    final acessorio = acessorioOption(estilo.acessorioId);
    final badge = SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _PlayerAvatarPainter(
          avatarId: avatar.id,
          cor: cor.color,
          estilo: estilo,
        ),
      ),
    );
    final controller = _controller;
    return Semantics(
      image: true,
      label:
          'Personagem ${avatar.name}, cor ${cor.name}'
          '${acessorio.id == 'nenhum' ? '' : ', acessório ${acessorio.name}'}',
      child: controller == null
          ? badge
          : AnimatedBuilder(
              animation: controller,
              builder: (context, child) => Transform(
                transform: _transform(controller.value),
                alignment: Alignment.center,
                child: child,
              ),
              child: badge,
            ),
    );
  }
}

/// Cartão tocável do perfil atual (home, criar sala, entrar na sala):
/// personagem, apelido e convite para personalizar.
class PlayerProfileCard extends StatelessWidget {
  const PlayerProfileCard({
    super.key,
    required this.profile,
    required this.onTap,
  });

  final PlayerProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nome = profile.nome.trim();
    final cor = corDoJogador(profile.corId);
    final acessorio = acessorioOption(profile.estilo.acessorioId);
    return Semantics(
      button: true,
      label: nome.isEmpty
          ? 'Escolher seu personagem'
          : 'Seu personagem: ${avatarOption(profile.avatarId).name}, '
                'apelido $nome. Toque para personalizar',
      child: Material(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cor.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                PlayerAvatar(
                  avatarId: profile.avatarId,
                  corId: profile.corId,
                  size: 52,
                  estilo: profile.estilo,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SEU PERSONAGEM',
                        style: TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nome.isEmpty ? 'Escolha como a turma vai te ver' : nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${avatarOption(profile.avatarId).name} · '
                        '${colorOption(profile.corId).name}'
                        '${acessorio.id == 'nenhum' ? '' : ' · ${acessorio.name}'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: cor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: cor.withValues(alpha: 0.55)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.palette_rounded, size: 13, color: cor),
                      const SizedBox(width: 5),
                      Text(
                        'Personalizar',
                        style: TextStyle(
                          color: cor,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Editor de perfil: prévia protagonista animada ao vivo, apelido e abas
/// de uma decisão por vez (Personagem, Cor, Acessório, Rosto, Fundo,
/// Moldura, Animação, Perfis). Sem rolagem vertical: as grades paginam
/// (setas/pontinhos/arrastar) e a aba Rosto abre uma sub-decisão por vez.
/// Salva a cada escolha e avisa [onChanged]; tem Aleatorizar, Desfazer
/// (histórico) e perfis nomeados reutilizáveis. Precisa de altura
/// limitada (a folha de [showPlayerProfileSheet] dá isso).
class PlayerProfilePicker extends StatefulWidget {
  const PlayerProfilePicker({super.key, required this.initial, this.onChanged});

  final PlayerProfile initial;
  final ValueChanged<PlayerProfile>? onChanged;

  @override
  State<PlayerProfilePicker> createState() => _PlayerProfilePickerState();
}

class _EditorTab {
  const _EditorTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

const List<_EditorTab> _editorTabs = [
  _EditorTab('Personagem', Icons.face_rounded),
  _EditorTab('Cor', Icons.palette_rounded),
  _EditorTab('Acessório', Icons.auto_awesome_rounded),
  _EditorTab('Rosto', Icons.sentiment_satisfied_rounded),
  _EditorTab('Fundo', Icons.wallpaper_rounded),
  _EditorTab('Moldura', Icons.filter_frames_rounded),
  _EditorTab('Animação', Icons.animation_rounded),
  _EditorTab('Perfis', Icons.bookmarks_rounded),
];

class _PlayerProfilePickerState extends State<PlayerProfilePicker> {
  late PlayerProfile _profile;
  late final TextEditingController _nomeController;
  final math.Random _random = math.Random();
  final List<PlayerProfile> _historico = [];
  List<PlayerProfile> _salvos = const [];
  String? _mensagemPerfis;
  int _tab = 0;

  /// Página atual da grade paginada da decisão aberta.
  int _page = 0;

  /// Sub-decisão aberta na aba Rosto (Expressão, Pose, Pele...).
  int _rostoSecao = 0;

  /// Itens por página da última grade montada (para abrir a aba já
  /// na página da opção selecionada).
  int _pageSize = 12;

  @override
  void initState() {
    super.initState();
    _profile = widget.initial;
    _nomeController = TextEditingController(text: widget.initial.nome);
    PlayerProfile.loadSalvos().then((salvos) {
      if (mounted) setState(() => _salvos = salvos);
    });
  }

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  /// Aplica [profile], salva e avisa. [registrar] guarda o estado anterior
  /// no histórico do Desfazer (digitar o nome não entra no histórico).
  void _update(PlayerProfile profile, {bool registrar = true}) {
    if (profile == _profile) return;
    setState(() {
      if (registrar) {
        _historico.add(_profile);
        if (_historico.length > 30) _historico.removeAt(0);
      }
      _profile = profile;
    });
    profile.save();
    widget.onChanged?.call(profile);
  }

  void _updateEstilo(AvatarStyle estilo) =>
      _update(_profile.copyWith(estilo: estilo));

  void _aleatorizar() {
    var sorteado = _profile;
    // Evita o sorteio "igual ao atual", que parece botão quebrado.
    for (
      var tentativa = 0;
      tentativa < 6 && sorteado == _profile;
      tentativa++
    ) {
      sorteado = _profile.copyWith(
        avatarId:
            playerAvatarOptions[_random.nextInt(playerAvatarOptions.length)].id,
        corId:
            playerColorOptions[_random.nextInt(playerColorOptions.length)].id,
        estilo: AvatarStyle.aleatorio(_random),
      );
    }
    _update(sorteado);
  }

  void _desfazer() {
    if (_historico.isEmpty) return;
    final anterior = _historico.removeLast();
    _nomeController.text = anterior.nome;
    setState(() => _profile = anterior);
    anterior.save();
    widget.onChanged?.call(anterior);
  }

  Future<void> _salvarPerfil() async {
    final salvos = await PlayerProfile.salvarSalvo(_profile);
    if (!mounted) return;
    setState(() {
      _salvos = salvos;
      _mensagemPerfis =
          'Perfil "${salvos.first.nome}" salvo. '
          'Toque num perfil para aplicar.';
    });
  }

  Future<void> _apagarPerfil(PlayerProfile salvo) async {
    final salvos = await PlayerProfile.apagarSalvo(salvo.nome);
    if (!mounted) return;
    setState(() {
      _salvos = salvos;
      _mensagemPerfis = 'Perfil "${salvo.nome}" apagado.';
    });
  }

  void _aplicarPerfil(PlayerProfile salvo) {
    _nomeController.text = salvo.nome;
    _update(salvo);
    setState(() => _mensagemPerfis = 'Perfil "${salvo.nome}" aplicado.');
  }

  /// Página (na grade paginada) onde está a opção selecionada da aba.
  int _paginaDoSelecionado(int aba) {
    if (_pageSize <= 0) return 0;
    final estilo = _profile.estilo;
    final (ids, selecionado) = switch (aba) {
      0 => ([for (final o in playerAvatarOptions) o.id], _profile.avatarId),
      1 => ([for (final o in playerColorOptions) o.id], _profile.corId),
      2 => ([for (final o in acessorioOptions) o.id], estilo.acessorioId),
      4 => ([for (final o in fundoOptions) o.id], estilo.fundoId),
      5 => ([for (final o in molduraOptions) o.id], estilo.molduraId),
      6 => ([for (final o in animacaoOptions) o.id], estilo.animacaoId),
      _ => (const <String>[], ''),
    };
    final indice = ids.indexOf(selecionado);
    return indice < 0 ? 0 : indice ~/ _pageSize;
  }

  void _irParaAba(int aba) {
    setState(() {
      _tab = aba;
      _page = _paginaDoSelecionado(aba);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largura = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 390.0;
        // Sem altura limitada (uso dentro de rolagem/teste), o editor
        // assume uma altura fixa em vez de estourar com Expanded.
        if (!constraints.maxHeight.isFinite) {
          return SizedBox(height: 700, child: _editor(largura, 700));
        }
        return _editor(largura, constraints.maxHeight);
      },
    );
  }

  Widget _editor(double largura, double altura) {
    final cor = corDoJogador(_profile.corId);
    final deitado = largura > altura && altura < 560;
    if (deitado) {
      // Deitado: prévia protagonista à esquerda, decisão à direita.
      // Nada rola na vertical; as grades paginam.
      final preview = (altura - 124).clamp(118.0, 180.0);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: (largura * 0.36).clamp(250.0, 330.0),
            child: Column(
              children: [
                Expanded(child: _previewPanel(cor, preview)),
                const SizedBox(height: 10),
                _nomeEAcoes(cor, compacto: true),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _abas(cor),
                const SizedBox(height: 8),
                Expanded(child: _tabContent(cor)),
              ],
            ),
          ),
        ],
      );
    }
    // Em pé: a prévia é a protagonista (bem maior que os 104 de
    // antes), uma decisão por vez embaixo, sem rolagem vertical.
    final preview = ((altura - 330) * 0.62)
        .clamp(118.0, 205.0)
        .clamp(0.0, largura * 0.62);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _previewPanel(cor, preview),
        const SizedBox(height: 10),
        _nomeEAcoes(cor),
        const SizedBox(height: 10),
        _abas(cor),
        const SizedBox(height: 8),
        Expanded(child: _tabContent(cor)),
      ],
    );
  }

  /// Palco da prévia: avatar grande sobre placa na cor do jogador,
  /// nome e resumo numa linha só.
  Widget _previewPanel(Color cor, double preview) {
    final acessorio = acessorioOption(_profile.estilo.acessorioId);
    final nome = _profile.nome.trim().isEmpty
        ? avatarOption(_profile.avatarId).name
        : _profile.nome.trim();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cor.withValues(alpha: 0.18), cor.withValues(alpha: 0.05)],
        ),
        border: Border.all(color: cor.withValues(alpha: 0.40)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: Tween<double>(begin: 0.82, end: 1).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
              ),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: PlayerAvatar(
              key: ValueKey<String>(
                '${_profile.avatarId}-${_profile.corId}-'
                '${_profile.estilo.encode()}',
              ),
              avatarId: _profile.avatarId,
              corId: _profile.corId,
              size: preview,
              estilo: _profile.estilo,
            ),
          ),
          const SizedBox(height: 5),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: nome,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextSpan(
                  text:
                      '  ·  ${avatarOption(_profile.avatarId).name} · '
                      '${colorOption(_profile.corId).name}'
                      '${acessorio.id == 'nenhum' ? '' : ' · ${acessorio.name}'}',
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Apelido + Aleatorizar + Desfazer numa linha só. [compacto]
  /// (deitado, coluna estreita): Aleatorizar vira só ícone.
  Widget _nomeEAcoes(Color cor, {bool compacto = false}) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 52,
            child: TextField(
              controller: _nomeController,
              maxLength: 24,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Seu apelido',
                counterText: '',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
              ),
              onChanged: (value) =>
                  _update(_profile.copyWith(nome: value), registrar: false),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Aleatorizar',
          child: SizedBox(
            width: compacto ? 52 : null,
            height: 52,
            child: FilledButton.icon(
              onPressed: _aleatorizar,
              icon: const Icon(Icons.casino_rounded, size: 19),
              label: compacto
                  ? const SizedBox.shrink()
                  : const Text(
                      'Aleatorizar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
              style: FilledButton.styleFrom(
                backgroundColor: cor,
                foregroundColor: TurmoraColors.ink,
                padding: EdgeInsets.symmetric(horizontal: compacto ? 0 : 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Desfazer',
          child: SizedBox(
            width: 52,
            height: 52,
            child: OutlinedButton(
              onPressed: _historico.isEmpty ? null : _desfazer,
              style: OutlinedButton.styleFrom(
                foregroundColor: TurmoraColors.paper,
                padding: EdgeInsets.zero,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Icon(Icons.undo_rounded, size: 20),
            ),
          ),
        ),
      ],
    );
  }

  /// Abas: uma decisão por vez (rolagem só na horizontal).
  Widget _abas(Color cor) {
    return SizedBox(
      height: 48,
      // Row rolável (não ListView): as 8 abas nascem construídas,
      // para semântica e testes acharem também as de fora da tela.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var index = 0; index < _editorTabs.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              Builder(
                builder: (context) {
                  final tab = _editorTabs[index];
                  final selected = index == _tab;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: 'Editar ${tab.label}',
                    child: Material(
                      color: selected
                          ? cor.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _irParaAba(index),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: selected
                                  ? cor
                                  : Colors.white.withValues(alpha: 0.1),
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                tab.icon,
                                size: 16,
                                color: selected ? cor : TurmoraColors.muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                tab.label,
                                style: TextStyle(
                                  color: selected
                                      ? TurmoraColors.paper
                                      : TurmoraColors.muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tabContent(Color cor) {
    return switch (_tab) {
      0 => _optionGrid(
        options: playerAvatarOptions,
        selectedId: _profile.avatarId,
        semanticsPrefix: 'Personagem',
        cor: cor,
        preview: (option, size) => PlayerAvatar(
          avatarId: option.id,
          corId: _profile.corId,
          size: size,
          // Sem acessório na grade: o personagem aparece limpo.
          estilo: _profile.estilo.copyWith(acessorioId: 'nenhum'),
          animado: false,
        ),
        onTap: (option) => _update(_profile.copyWith(avatarId: option.id)),
      ),
      1 => _colorGrid(
        options: playerColorOptions,
        selectedId: _profile.corId,
        semanticsPrefix: 'Cor',
        cor: cor,
        onTap: (option) => _update(_profile.copyWith(corId: option.id)),
      ),
      2 => _optionGrid(
        options: acessorioOptions,
        selectedId: _profile.estilo.acessorioId,
        semanticsPrefix: 'Acessório',
        cor: cor,
        preview: (option, size) => _previewEstilo(
          _profile.estilo.copyWith(acessorioId: option.id),
          size,
        ),
        onTap: (option) =>
            _updateEstilo(_profile.estilo.copyWith(acessorioId: option.id)),
      ),
      3 => _rostoTab(cor),
      4 => _optionGrid(
        options: fundoOptions,
        selectedId: _profile.estilo.fundoId,
        semanticsPrefix: 'Fundo',
        cor: cor,
        preview: (option, size) =>
            _previewEstilo(_profile.estilo.copyWith(fundoId: option.id), size),
        onTap: (option) =>
            _updateEstilo(_profile.estilo.copyWith(fundoId: option.id)),
      ),
      5 => _optionGrid(
        options: molduraOptions,
        selectedId: _profile.estilo.molduraId,
        semanticsPrefix: 'Moldura',
        cor: cor,
        preview: (option, size) => _previewEstilo(
          _profile.estilo.copyWith(molduraId: option.id),
          size,
        ),
        onTap: (option) =>
            _updateEstilo(_profile.estilo.copyWith(molduraId: option.id)),
      ),
      6 => _optionGrid(
        options: animacaoOptions,
        selectedId: _profile.estilo.animacaoId,
        semanticsPrefix: 'Animação',
        cor: cor,
        // Prévia animada de verdade: cada opção se mexe do seu jeito.
        preview: (option, size) => PlayerAvatar(
          avatarId: _profile.avatarId,
          corId: _profile.corId,
          size: size,
          estilo: _profile.estilo.copyWith(animacaoId: option.id),
          animado: true,
        ),
        onTap: (option) =>
            _updateEstilo(_profile.estilo.copyWith(animacaoId: option.id)),
      ),
      _ => _perfisTab(cor),
    };
  }

  Widget _previewEstilo(AvatarStyle estilo, double size) => PlayerAvatar(
    avatarId: _profile.avatarId,
    corId: _profile.corId,
    size: size,
    estilo: estilo,
    animado: false,
  );

  /// Grade paginada sem rolagem vertical: cabe inteira na área da
  /// decisão; o que não cabe vai para a página seguinte (setas,
  /// pontinhos ou arrastar para o lado).
  Widget _gradePaginada<T>({
    required List<T> options,
    required Widget Function(T option, double previewSize, bool compact) tile,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largura = constraints.maxWidth;
        final altura = constraints.maxHeight;
        final cols = ((largura + 10) / 80).floor().clamp(3, 6);
        // Primeira passada reservando a barra de páginas; se couber
        // tudo numa página, a barra some e a grade ganha a altura.
        var gridAltura = altura - 44;
        var rows = _linhasDaGrade(gridAltura, options.length, cols);
        var pageSize = cols * rows;
        final paginas = (options.length / pageSize).ceil();
        if (paginas <= 1) {
          gridAltura = altura;
          rows = _linhasDaGrade(gridAltura, options.length, cols);
          pageSize = cols * rows;
        }
        _pageSize = pageSize;
        final pagina = _page.clamp(0, paginas - 1);
        final tileLargura = (largura - (cols - 1) * 10) / cols;
        final tileAltura = (gridAltura - (rows - 1) * 10) / rows;
        final compact = tileAltura < 88;
        // A prévia do cartão encolhe com o cartão: nunca estoura.
        final previewSize = (tileAltura - (compact ? 32 : 52)).clamp(
          26.0,
          72.0,
        );
        final inicio = pagina * pageSize;
        final fim = math.min(inicio + pageSize, options.length);
        return Column(
          children: [
            Expanded(
              child: GestureDetector(
                onHorizontalDragEnd: (details) {
                  final velocidade = details.primaryVelocity ?? 0;
                  if (velocidade < -240 && pagina < paginas - 1) {
                    setState(() => _page = pagina + 1);
                  } else if (velocidade > 240 && pagina > 0) {
                    setState(() => _page = pagina - 1);
                  }
                },
                child: GridView.count(
                  crossAxisCount: cols,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: tileLargura / tileAltura,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = inicio; i < fim; i++)
                      tile(options[i], previewSize, compact),
                  ],
                ),
              ),
            ),
            if (paginas > 1) _paginacao(paginas, pagina),
          ],
        );
      },
    );
  }

  int _linhasDaGrade(double gridAltura, int total, int cols) {
    final desejadas = gridAltura >= 252
        ? 3
        : gridAltura >= 118
        ? 2
        : 1;
    final necessarias = (total / cols).ceil();
    return math.min(desejadas, math.max(1, necessarias));
  }

  /// Barra de páginas: setas, pontinhos e "página X de Y".
  Widget _paginacao(int paginas, int pagina) {
    return SizedBox(
      height: 44,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Página anterior',
            onPressed: pagina > 0
                ? () => setState(() => _page = pagina - 1)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
            color: TurmoraColors.paper,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          ),
          for (var i = 0; i < paginas; i++)
            Container(
              width: i == pagina ? 18 : 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              decoration: BoxDecoration(
                color: i == pagina
                    ? TurmoraColors.yellow
                    : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          const SizedBox(width: 8),
          Text(
            '${pagina + 1} de $paginas',
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            tooltip: 'Próxima página',
            onPressed: pagina < paginas - 1
                ? () => setState(() => _page = pagina + 1)
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
            color: TurmoraColors.paper,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          ),
        ],
      ),
    );
  }

  /// Grade de opções com prévia do avatar + nome (significado não é só cor).
  Widget _optionGrid({
    required List<PlayerAvatarOption> options,
    required String selectedId,
    required String semanticsPrefix,
    required Color cor,
    required Widget Function(PlayerAvatarOption option, double size) preview,
    required ValueChanged<PlayerAvatarOption> onTap,
  }) {
    return _gradePaginada<PlayerAvatarOption>(
      options: options,
      tile: (option, previewSize, compact) => _OptionTile(
        label: option.name,
        semanticsLabel: '$semanticsPrefix ${option.name}',
        selected: option.id == selectedId,
        cor: cor,
        compact: compact,
        onTap: () => onTap(option),
        child: preview(option, previewSize),
      ),
    );
  }

  /// Grade de cores com amostra + nome.
  Widget _colorGrid({
    required List<PlayerColorOption> options,
    required String selectedId,
    required String semanticsPrefix,
    required Color cor,
    required ValueChanged<PlayerColorOption> onTap,
  }) {
    return _gradePaginada<PlayerColorOption>(
      options: options,
      tile: (option, previewSize, compact) {
        final selected = option.id == selectedId;
        final amostra = previewSize - 6;
        return _OptionTile(
          label: option.name,
          semanticsLabel: '$semanticsPrefix ${option.name}',
          selected: selected,
          cor: cor,
          compact: compact,
          onTap: () => onTap(option),
          child: Container(
            width: amostra,
            height: amostra,
            decoration: BoxDecoration(
              color: option.color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.25),
                width: selected ? 3 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: option.color.withValues(alpha: 0.45),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: selected
                ? const Icon(
                    Icons.check_rounded,
                    color: TurmoraColors.ink,
                    size: 22,
                  )
                : null,
          ),
        );
      },
    );
  }

  /// Aba Rosto: uma sub-decisão por vez (Expressão, Pose, Pele,
  /// Cabelo, Roupa), cada uma na sua grade paginada.
  Widget _rostoTab(Color cor) {
    final estilo = _profile.estilo;
    const secoes = ['Expressão', 'Pose', 'Pele', 'Cabelo', 'Roupa'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 44,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < secoes.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Builder(
                    builder: (context) {
                      final selected = i == _rostoSecao;
                      return Semantics(
                        button: true,
                        selected: selected,
                        label: 'Editar ${secoes[i]}',
                        child: Material(
                          color: selected
                              ? TurmoraColors.yellow.withValues(alpha: 0.18)
                              : Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setState(() {
                              _rostoSecao = i;
                              _page = 0;
                            }),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selected
                                      ? TurmoraColors.yellow
                                      : Colors.white.withValues(alpha: 0.1),
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  secoes[i],
                                  style: TextStyle(
                                    color: selected
                                        ? TurmoraColors.paper
                                        : TurmoraColors.muted,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: switch (_rostoSecao) {
            0 => _optionGrid(
              options: expressaoOptions,
              selectedId: estilo.expressaoId,
              semanticsPrefix: 'Expressão',
              cor: cor,
              preview: (option, size) =>
                  _previewEstilo(estilo.copyWith(expressaoId: option.id), size),
              onTap: (option) =>
                  _updateEstilo(estilo.copyWith(expressaoId: option.id)),
            ),
            1 => _optionGrid(
              options: poseOptions,
              selectedId: estilo.poseId,
              semanticsPrefix: 'Pose',
              cor: cor,
              preview: (option, size) =>
                  _previewEstilo(estilo.copyWith(poseId: option.id), size),
              onTap: (option) =>
                  _updateEstilo(estilo.copyWith(poseId: option.id)),
            ),
            2 => _colorGrid(
              options: peleOptions,
              selectedId: estilo.peleId,
              semanticsPrefix: 'Tom de pele',
              cor: cor,
              onTap: (option) =>
                  _updateEstilo(estilo.copyWith(peleId: option.id)),
            ),
            3 => _colorGrid(
              options: cabeloOptions,
              selectedId: estilo.cabeloId,
              semanticsPrefix: 'Cabelo',
              cor: cor,
              onTap: (option) =>
                  _updateEstilo(estilo.copyWith(cabeloId: option.id)),
            ),
            _ => _colorGrid(
              options: roupaOptions,
              selectedId: estilo.roupaId,
              semanticsPrefix: 'Roupa',
              cor: cor,
              onTap: (option) =>
                  _updateEstilo(estilo.copyWith(roupaId: option.id)),
            ),
          },
        ),
      ],
    );
  }

  /// Aba Perfis: salvar o atual e aplicar/apagar os guardados,
  /// paginados sem rolagem vertical.
  Widget _perfisTab(Color cor) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Salvar (48) + recado (18) + respiros; o resto é a lista
        // (linhas de 56 + 8 de respiro).
        final listaAltura = constraints.maxHeight - 84;
        var porPagina = ((listaAltura + 8) / 64).floor().clamp(1, 8);
        var paginas = _salvos.isEmpty ? 1 : (_salvos.length / porPagina).ceil();
        if (paginas > 1) {
          porPagina = ((listaAltura - 44 + 8) / 64).floor().clamp(1, 8);
          paginas = (_salvos.length / porPagina).ceil();
        }
        final pagina = _page.clamp(0, paginas - 1);
        final inicio = pagina * porPagina;
        final fim = math.min(inicio + porPagina, _salvos.length);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _salvarPerfil,
                icon: const Icon(Icons.bookmark_add_rounded, size: 19),
                label: Text(
                  _profile.nome.trim().isEmpty
                      ? 'Salvar perfil atual'
                      : 'Salvar como "${_profile.nome.trim()}"',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: TurmoraColors.yellow,
                  foregroundColor: TurmoraColors.ink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 18,
              child: Text(
                _mensagemPerfis ??
                    'Até ${PlayerProfile.maxPerfisSalvos} perfis; toque '
                        'para aplicar. Mesmo nome substitui.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _salvos.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum perfil salvo ainda.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TurmoraColors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = inicio; i < fim; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _perfilSalvoTile(_salvos[i]),
                          ),
                      ],
                    ),
            ),
            if (paginas > 1) _paginacao(paginas, pagina),
          ],
        );
      },
    );
  }

  Widget _perfilSalvoTile(PlayerProfile salvo) {
    return Material(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _aplicarPerfil(salvo),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: corDoJogador(salvo.corId).withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              PlayerAvatar(
                avatarId: salvo.avatarId,
                corId: salvo.corId,
                size: 40,
                estilo: salvo.estilo,
                animado: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      salvo.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '${avatarOption(salvo.avatarId).name} · '
                      '${colorOption(salvo.corId).name} · '
                      '${fundoOption(salvo.estilo.fundoId).name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Aplicar perfil ${salvo.nome}',
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: TurmoraColors.mint,
                    size: 24,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Apagar perfil ${salvo.nome}',
                onPressed: () => _apagarPerfil(salvo),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: TurmoraColors.coral,
                ),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cartão de opção do editor: prévia, nome, borda/sombra e alvo ≥ 48dp.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.semanticsLabel,
    required this.selected,
    required this.cor,
    required this.onTap,
    required this.child,
    this.compact = false,
  });

  final String label;
  final String semanticsLabel;
  final bool selected;
  final Color cor;
  final VoidCallback onTap;
  final Widget child;

  /// Grade apertada (tela baixa/deitada): nome numa linha só.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: Material(
        color: selected
            ? cor.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: EdgeInsets.symmetric(
              vertical: compact ? 4 : 7,
              horizontal: 4,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? cor : Colors.white.withValues(alpha: 0.08),
                width: selected ? 2 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: cor.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                child,
                SizedBox(height: compact ? 2 : 4),
                Text(
                  label,
                  maxLines: compact ? 1 : 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? TurmoraColors.paper : TurmoraColors.muted,
                    fontSize: compact ? 10 : 11,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Abre o editor de perfil em folha inferior e devolve o perfil escolhido
/// (já salvo a cada toque). A folha ocupa quase a tela inteira e nada
/// rola na vertical: prévia grande, uma decisão por vez, grades
/// paginadas (ver [PlayerProfilePicker]).
Future<PlayerProfile?> showPlayerProfileSheet(
  BuildContext context, {
  required PlayerProfile initial,
}) {
  var current = initial;
  return showModalBottomSheet<PlayerProfile>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xF212141C),
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      side: BorderSide(
        color: TurmoraColors.mint.withValues(alpha: 0.8),
        width: 1.4,
      ),
    ),
    builder: (sheetContext) {
      final tela = MediaQuery.sizeOf(sheetContext);
      final deitado = tela.width > tela.height;
      return SafeArea(
        top: false,
        child: SizedBox(
          height: tela.height * (deitado ? 0.98 : 0.96),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Seu personagem',
                      style: TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (tela.height >= 700) ...[
                      const SizedBox(height: 2),
                      const Text(
                        'Vale para todas as partidas, no lobby e no pódio.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Expanded(
                      child: PlayerProfilePicker(
                        initial: initial,
                        onChanged: (profile) => current = profile,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () =>
                            Navigator.of(sheetContext).pop(current),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text(
                          'Pronto',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: TurmoraColors.yellow,
                          foregroundColor: TurmoraColors.ink,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Arte do distintivo (CustomPaint, espaço de desenho 100×100).
// Ordem: fundo (recortado pela moldura) → personagem com pose/expressão →
// acessório por cima → borda da moldura.
// ---------------------------------------------------------------------------

class _PlayerAvatarPainter extends CustomPainter {
  const _PlayerAvatarPainter({
    required this.avatarId,
    required this.cor,
    required this.estilo,
  });

  final String avatarId;
  final Color cor;
  final AvatarStyle estilo;

  static const Color _ink = Color(0xFF2A2140);
  static const Color _cream = Color(0xFFFFF3E0);
  static const Color _gold = Color(0xFFFFC83D);
  static const Color _goldDark = Color(0xFFD9930D);

  /// Creme do contorno adesivo (separa personagem/acessório do fundo e
  /// um do outro sem depender das cores escolhidas).
  static const Color _creamClaro = Color(0xFFFFF6E8);

  /// Tinta translúcida do anel externo do contorno: define o creme
  /// também sobre fundos claros do padrão.
  static final Color _inkAlpha = _ink.withValues(alpha: 0.55);

  /// Base profunda para onde a cor do jogador é puxada no fundo.
  static const Color _fundoBase = Color(0xFF17112E);

  void _personagemCompleto(Canvas c) {
    _character(c);
    _accessory(c);
  }

  bool get _acessorioComContorno => switch (estilo.acessorioId) {
    'nenhum' || 'oculos' || 'oculos-sol' || 'aureola' => false,
    _ => true,
  };

  /// Desenha [desenho] como silhueta sólida de [cor], dilatada de
  /// [raio] (unidades do espaço 100×100): o contorno adesivo.
  void _silhueta(
    Canvas c,
    void Function(Canvas) desenho, {
    required double raio,
    required Color cor,
  }) {
    c.saveLayer(
      const Rect.fromLTRB(-14, -14, 114, 120),
      Paint()
        ..colorFilter = ColorFilter.mode(cor, BlendMode.srcIn)
        ..imageFilter = ImageFilter.dilate(radiusX: raio, radiusY: raio),
    );
    desenho(c);
    c.restore();
  }

  /// Placa/halo atrás do personagem: disco levemente claro com anel na
  /// cor do jogador, para o personagem "sentar" separado do padrão.
  void _placa(Canvas c) {
    final centro = const Offset(50, 53);
    final rect = Rect.fromCircle(center: centro, radius: 42);
    c.drawCircle(
      centro,
      42,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.13),
            Colors.white.withValues(alpha: 0.04),
          ],
        ).createShader(rect),
    );
    c.drawCircle(
      centro,
      42,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = cor.withValues(alpha: 0.38),
    );
  }

  Color get _pele => peleOption(estilo.peleId).color;
  Color get _cabelo => cabeloOption(estilo.cabeloId).color;
  Color get _roupa => roupaOption(estilo.roupaId).color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 100;
    canvas.save();
    canvas.translate(
      (size.width - size.shortestSide) / 2,
      (size.height - size.shortestSide) / 2,
    );
    canvas.scale(scale);

    final frame = _framePath(estilo.molduraId);
    canvas.save();
    canvas.clipPath(frame);
    _background(canvas);
    _placa(canvas);
    // Sombra de chão da pose pulando, atrás do personagem.
    if (estilo.poseId == 'pulando') {
      _ellipse(canvas, 50, 93, 46, 9, Colors.black.withValues(alpha: 0.30));
    }
    canvas.save();
    _applyPose(canvas);
    // Molduras apertadas encolhem o personagem para caber com folga.
    if (estilo.molduraId == 'estrela' || estilo.molduraId == 'escudo') {
      canvas.translate(50, 54);
      canvas.scale(0.88);
      canvas.translate(-50, -54);
    }
    _ellipse(canvas, 50, 92, 58, 13, Colors.black.withValues(alpha: 0.20));
    // Contorno adesivo consistente: anel tinta por fora e creme por
    // dentro, seguindo a silhueta inteira (personagem + acessório).
    // É o que separa o desenho do fundo em qualquer combinação de cor
    // (sapo verde em fundo verde, estrela em fundo amarelo...).
    _silhueta(canvas, _personagemCompleto, raio: 2.9, cor: _inkAlpha);
    _silhueta(canvas, _personagemCompleto, raio: 1.9, cor: _creamClaro);
    _character(canvas);
    // Acessório com contorno próprio contra o personagem (coroa dourada
    // na estrela amarela, boné verde na cabeça do sapo...). Óculos e
    // auréola são traço fino e ganham sublinhado no próprio desenho.
    if (_acessorioComContorno) {
      _silhueta(canvas, _accessory, raio: 1.5, cor: _creamClaro);
    }
    _accessory(canvas);
    if (estilo.expressaoId == 'dormindo') _zzz(canvas);
    canvas.restore();
    // Brilho de acabamento no topo, sobre tudo.
    _ellipse(canvas, 34, 16, 52, 26, Colors.white.withValues(alpha: 0.08));
    canvas.restore();

    _frameBorder(canvas, frame);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlayerAvatarPainter old) =>
      old.avatarId != avatarId || old.cor != cor || old.estilo != estilo;

  // --- moldura -------------------------------------------------------------

  Path _framePath(String molduraId) {
    return switch (molduraId) {
      'anel-ouro' || 'anel-prata' =>
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: 44)),
      'escudo' =>
        Path()
          ..moveTo(50, 3)
          ..lineTo(88, 14)
          ..lineTo(88, 46)
          ..quadraticBezierTo(88, 78, 50, 97)
          ..quadraticBezierTo(12, 78, 12, 46)
          ..lineTo(12, 14)
          ..close(),
      'estrela' => _starPath(50, 51, 49, 40.5),
      'hexagono' => _polyPath([
        for (var i = 0; i < 6; i++)
          Offset(
            50 + 48 * math.cos(-math.pi / 2 + i * math.pi / 3),
            50 + 48 * math.sin(-math.pi / 2 + i * math.pi / 3),
          ),
      ]),
      'quadrado' =>
        Path()..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(3, 3, 97, 97),
            const Radius.circular(20),
          ),
        ),
      _ =>
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: 49)),
    };
  }

  void _frameBorder(Canvas c, Path frame) {
    switch (estilo.molduraId) {
      case 'anel-ouro':
        _ring(c, const [Color(0xFFFFE29A), _gold, _goldDark, _gold]);
      case 'anel-prata':
        _ring(c, const [
          Color(0xFFF4F6FA),
          Color(0xFFC9CED6),
          Color(0xFF8E97A8),
          Color(0xFFC9CED6),
        ]);
      case 'escudo':
      case 'hexagono':
      case 'quadrado':
        // Moldura na cor viva do jogador: é ela que carrega a cor
        // escolhida agora que o fundo é profundo.
        c.drawPath(
          frame,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.4
            ..strokeJoin = StrokeJoin.round
            ..color = cor,
        );
        c.drawPath(
          frame,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white.withValues(alpha: 0.65),
        );
      case 'estrela':
        c.drawPath(
          frame,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.6
            ..strokeJoin = StrokeJoin.round
            ..color = _goldDark,
        );
        c.drawPath(
          frame,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white.withValues(alpha: 0.55),
        );
      default:
        // Anel na cor viva + fio claro por dentro: o distintivo não
        // some nem em superfícies da mesma cor do jogador.
        c.drawCircle(
          const Offset(50, 50),
          48,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.4
            ..color = cor,
        );
        c.drawCircle(
          const Offset(50, 50),
          46.1,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = Colors.white.withValues(alpha: 0.45),
        );
    }
  }

  void _ring(Canvas c, List<Color> colors) {
    final rect = Rect.fromCircle(center: const Offset(50, 50), radius: 47);
    c.drawCircle(
      const Offset(50, 50),
      47,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..shader = SweepGradient(colors: colors).createShader(rect),
    );
    c.drawCircle(
      const Offset(50, 50),
      43.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.black.withValues(alpha: 0.18),
    );
    // Brilho do metal no topo.
    c.drawArc(
      Rect.fromCircle(center: const Offset(50, 50), radius: 47),
      math.pi * 1.15,
      math.pi * 0.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.75),
    );
  }

  // --- fundo ---------------------------------------------------------------

  void _background(Canvas c) {
    final bounds = const Rect.fromLTRB(0, 0, 100, 100);
    if (estilo.fundoId == 'palco') {
      c.drawRect(
        bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A2050), Color(0xFF120D2B)],
          ).createShader(bounds),
      );
      // Cone de luz do refletor na cor do jogador + chão do palco.
      _poly(c, const [
        Offset(38, 0),
        Offset(62, 0),
        Offset(92, 100),
        Offset(8, 100),
      ], cor.withValues(alpha: 0.24));
      _ellipse(c, 50, 96, 92, 22, cor.withValues(alpha: 0.30));
      _ellipse(c, 50, 94, 64, 15, Colors.white.withValues(alpha: 0.14));
      return;
    }

    // Fundo profundo derivado da cor do jogador: a cor viva fica no
    // padrão, na placa e na moldura; atrás do personagem ela vira um
    // tom escuro da mesma família, que não colide com a cor do
    // personagem nem com acessórios na cor do jogador (boné, laço,
    // cachecol...), que passam a saltar do fundo.
    c.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(cor, _fundoBase, 0.50)!,
            Color.lerp(cor, _fundoBase, 0.66)!,
            Color.lerp(cor, _fundoBase, 0.80)!,
          ],
        ).createShader(bounds),
    );
    final white = cor.withValues(alpha: 0.50);
    final dark = Colors.black.withValues(alpha: 0.22);
    switch (estilo.fundoId) {
      case 'confete':
        for (final dot in const [
          Offset(16, 24),
          Offset(84, 20),
          Offset(12, 62),
          Offset(88, 66),
          Offset(26, 12),
          Offset(72, 88),
          Offset(18, 86),
          Offset(90, 40),
        ]) {
          c.drawCircle(dot, 2.2, _fill(white));
        }
        for (final (x, y, angle) in const [
          (24.0, 44.0, 0.6),
          (78.0, 34.0, -0.5),
          (66.0, 12.0, 0.9),
          (30.0, 90.0, -0.8),
        ]) {
          c.save();
          c.translate(x, y);
          c.rotate(angle);
          _rrect(c, 0, 0, 7, 2.6, 1.3, white);
          c.restore();
        }
      case 'raios':
        for (var i = 0; i < 12; i++) {
          if (i.isOdd) continue;
          final a1 = i * math.pi / 6;
          final a2 = (i + 1) * math.pi / 6;
          _poly(c, [
            const Offset(50, 52),
            Offset(50 + 78 * math.cos(a1), 52 + 78 * math.sin(a1)),
            Offset(50 + 78 * math.cos(a2), 52 + 78 * math.sin(a2)),
          ], cor.withValues(alpha: 0.30));
        }
      case 'bolinhas':
        for (var row = 0; row < 6; row++) {
          for (var col = 0; col < 6; col++) {
            final x = 8 + col * 17.0 + (row.isOdd ? 8.5 : 0);
            final y = 8 + row * 17.0;
            c.drawCircle(Offset(x, y), 3.4, _fill(cor.withValues(alpha: 0.42)));
          }
        }
      case 'listras':
        c.save();
        c.translate(50, 50);
        c.rotate(-0.6);
        for (var x = -80.0; x < 80; x += 18) {
          c.drawRect(
            Rect.fromLTWH(x, -80, 8, 160),
            _fill(cor.withValues(alpha: 0.32)),
          );
        }
        c.restore();
      case 'estrelas':
        for (final (x, y, r) in const [
          (16.0, 20.0, 4.5),
          (84.0, 16.0, 5.5),
          (12.0, 58.0, 3.6),
          (88.0, 62.0, 4.2),
          (26.0, 88.0, 3.8),
          (74.0, 88.0, 4.6),
          (50.0, 10.0, 3.2),
        ]) {
          _star(c, x, y, r, Colors.white.withValues(alpha: 0.55));
        }
      case 'xadrez':
        for (var row = 0; row < 5; row++) {
          for (var col = 0; col < 5; col++) {
            if ((row + col).isEven) continue;
            c.drawRect(
              Rect.fromLTWH(col * 20.0, row * 20.0, 20, 20),
              _fill(dark),
            );
          }
        }
      default:
        break; // liso: só o degradê.
    }
  }

  // --- pose ----------------------------------------------------------------

  void _applyPose(Canvas c) {
    switch (estilo.poseId) {
      case 'inclinado-esq':
        c.translate(50, 60);
        c.rotate(-0.11);
        c.translate(-50, -60);
      case 'inclinado-dir':
        c.translate(50, 60);
        c.rotate(0.11);
        c.translate(-50, -60);
      case 'virado':
        c.translate(100, 0);
        c.scale(-1, 1);
      case 'pulando':
        c.translate(0, -5);
        c.translate(50, 60);
        c.rotate(-0.05);
        c.translate(-50, -60);
      default:
        break;
    }
  }

  // --- acessório (por cima do personagem) ----------------------------------

  void _accessory(Canvas c) {
    switch (estilo.acessorioId) {
      case 'coroa':
        _polyO(c, const [
          Offset(33, 26),
          Offset(33, 11),
          Offset(42, 19),
          Offset(50, 8),
          Offset(58, 19),
          Offset(67, 11),
          Offset(67, 26),
        ], _gold);
        _rrect(c, 50, 27, 34, 5, 2.5, _goldDark);
        _circle(c, 50, 20, 2.6, const Color(0xFFE63B4E));
        _circle(c, 40, 21, 2, const Color(0xFF3196FF));
        _circle(c, 60, 21, 2, const Color(0xFF53D6B0));
      case 'chapeu':
        _ellipse(c, 50, 30, 58, 11, _ink);
        _rrect(c, 50, 17, 34, 27, 4, const Color(0xFF3A315E));
        _rrectO(c, 50, 27, 34, 7, 3, cor);
        _ellipse(c, 42, 10, 18, 7, Colors.white.withValues(alpha: 0.16));
      case 'bone':
        c.drawArc(
          Rect.fromCenter(center: const Offset(50, 34), width: 52, height: 40),
          math.pi,
          math.pi,
          true,
          _fill(cor),
        );
        c.drawArc(
          Rect.fromCenter(center: const Offset(50, 34), width: 52, height: 40),
          math.pi,
          math.pi,
          true,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9
            ..color = _ink.withValues(alpha: 0.28),
        );
        _ellipseO(c, 50, 34, 62, 10, _darken(cor, 0.22));
        _circle(c, 50, 15, 3.4, _darken(cor, 0.3));
        c.drawArc(
          Rect.fromCenter(center: const Offset(50, 34), width: 34, height: 38),
          math.pi * 1.08,
          math.pi * 0.84,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _darken(cor, 0.25),
        );
      case 'laco':
        _bow(c, 70, 22, 15, cor);
      case 'oculos':
        _glasses(c, dark: false);
      case 'oculos-sol':
        _glasses(c, dark: true);
      case 'fone':
        c.drawArc(
          Rect.fromCenter(center: const Offset(50, 56), width: 66, height: 72),
          math.pi * 1.02,
          math.pi * 0.96,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round
            ..color = _ink,
        );
        _rrectO(c, 16, 58, 13, 24, 6, cor);
        _rrectO(c, 84, 58, 13, 24, 6, cor);
        _rrect(c, 16, 58, 6, 15, 3, _darken(cor, 0.3));
        _rrect(c, 84, 58, 6, 15, 3, _darken(cor, 0.3));
        _circle(c, 16, 58, 2.4, Colors.white.withValues(alpha: 0.8));
        _circle(c, 84, 58, 2.4, Colors.white.withValues(alpha: 0.8));
      case 'bigode':
        _ellipseO(c, 40, 71, 22, 9, const Color(0xFF4A3226));
        _ellipseO(c, 60, 71, 22, 9, const Color(0xFF4A3226));
        _ellipse(c, 50, 69, 10, 6, const Color(0xFF4A3226));
      case 'gravata-borboleta':
        _bow(c, 50, 90, 15, cor);
      case 'flor':
        for (var i = 0; i < 5; i++) {
          final angle = -math.pi / 2 + i * 2 * math.pi / 5;
          final petala = Offset(
            72 + 6.5 * math.cos(angle),
            24 + 6.5 * math.sin(angle),
          );
          c.drawCircle(petala, 5.2, _fill(const Color(0xFFFF7AC6)));
          c.drawCircle(
            petala,
            5.2,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = _ink.withValues(alpha: 0.25),
          );
        }
        _circle(c, 72, 24, 4.2, _gold);
        _circle(c, 70.6, 22.6, 1.4, Colors.white);
      case 'chifres':
        _polyO(c, const [
          Offset(30, 30),
          Offset(20, 10),
          Offset(38, 20),
        ], const Color(0xFFE63B4E));
        _polyO(c, const [
          Offset(70, 30),
          Offset(80, 10),
          Offset(62, 20),
        ], const Color(0xFFE63B4E));
      case 'aureola':
        c.save();
        c.translate(50, 12);
        c.rotate(-0.08);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 36, height: 11),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7.6
            ..color = _ink.withValues(alpha: 0.35),
        );
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 36, height: 11),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..color = _gold,
        );
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 36, height: 11),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Colors.white.withValues(alpha: 0.7),
        );
        c.restore();
      case 'cachecol':
        _ellipseO(c, 50, 92, 62, 20, cor);
        _rrectO(c, 50, 86, 46, 11, 5.5, _darken(cor, 0.14));
        _rrectO(c, 68, 96, 13, 20, 4, _darken(cor, 0.08));
        for (final x in const [63.0, 68.0, 73.0]) {
          c.drawLine(
            Offset(x, 104),
            Offset(x, 108),
            Paint()
              ..strokeWidth = 2
              ..strokeCap = StrokeCap.round
              ..color = _darken(cor, 0.3),
          );
        }
        for (final x in const [34.0, 46.0, 58.0]) {
          c.drawLine(
            Offset(x, 82),
            Offset(x, 90),
            Paint()
              ..strokeWidth = 2.4
              ..color = Colors.white.withValues(alpha: 0.35),
          );
        }
      default:
        break; // nenhum
    }
  }

  void _bow(Canvas c, double x, double y, double w, Color color) {
    _polyO(c, [
      Offset(x, y),
      Offset(x - w, y - w * 0.55),
      Offset(x - w, y + w * 0.55),
    ], color);
    _polyO(c, [
      Offset(x, y),
      Offset(x + w, y - w * 0.55),
      Offset(x + w, y + w * 0.55),
    ], color);
    _circle(c, x, y, w * 0.3, _darken(color, 0.25));
    _circle(c, x - w * 0.08, y - w * 0.1, w * 0.1, Colors.white);
  }

  double get _eyeY => switch (avatarId) {
    'coruja' => 48,
    'gato' => 54,
    'panda' => 53,
    'sapo' => 35,
    'robo' => 50,
    'astronauta' => 56,
    'pirata' => 54,
    'mago' => 52,
    'chef' => 60,
    'fantasma' => 54,
    'coelho' => 56,
    'pinguim' => 44,
    'tartaruga' => 48,
    'polvo' => 56,
    'dinossauro' => 48,
    'humano' || 'humana' => 56,
    _ => 51,
  };

  void _glasses(Canvas c, {required bool dark}) {
    final y = _eyeY;
    final lens = dark ? _ink : Colors.white.withValues(alpha: 0.16);
    final frame = dark ? _ink : const Color(0xFF3A315E);
    if (dark) {
      _rrect(c, 38, y, 24, 16, 6, lens);
      _rrect(c, 62, y, 24, 16, 6, lens);
      for (final x in const [38.0, 62.0]) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y), width: 24, height: 16),
            const Radius.circular(6),
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _creamClaro.withValues(alpha: 0.85),
        );
      }
      _rrect(c, 34, y - 4, 12, 4.5, 2.2, Colors.white.withValues(alpha: 0.35));
      _rrect(c, 58, y - 4, 12, 4.5, 2.2, Colors.white.withValues(alpha: 0.35));
    } else {
      _circle(c, 38, y, 10.5, lens);
      _circle(c, 62, y, 10.5, lens);
      for (final x in const [38.0, 62.0]) {
        c.drawCircle(
          Offset(x, y),
          11,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.4
            ..color = _creamClaro.withValues(alpha: 0.85),
        );
        c.drawCircle(
          Offset(x, y),
          11,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = frame,
        );
      }
    }
    c.drawLine(
      Offset(48, y - 2),
      Offset(52, y - 2),
      Paint()
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..color = frame,
    );
    c.drawLine(
      Offset(27, y - 2),
      Offset(17, y - 6),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = frame,
    );
    c.drawLine(
      Offset(73, y - 2),
      Offset(83, y - 6),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = frame,
    );
  }

  // --- peças reutilizáveis -------------------------------------------------

  Paint _fill(Color color) => Paint()..color = color;

  void _circle(Canvas c, double x, double y, double r, Color color) =>
      c.drawCircle(Offset(x, y), r, _fill(color));

  void _ellipse(
    Canvas c,
    double x,
    double y,
    double w,
    double h,
    Color color,
  ) => c.drawOval(
    Rect.fromCenter(center: Offset(x, y), width: w, height: h),
    _fill(color),
  );

  /// Elipse com contorno (acabamento dos corpos/cabeças: separa a
  /// peça do fundo e das peças vizinhas de cor parecida).
  void _ellipseO(
    Canvas c,
    double x,
    double y,
    double w,
    double h,
    Color color,
  ) {
    final rect = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
    c.drawOval(rect, _fill(color));
    c.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..color = _ink.withValues(alpha: 0.22),
    );
  }

  /// Polígono preenchido com contorno tinta translúcido.
  void _polyO(Canvas c, List<Offset> points, Color color) {
    final path = _polyPath(points);
    c.drawPath(path, _fill(color));
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..color = _ink.withValues(alpha: 0.25),
    );
  }

  /// Retângulo arredondado preenchido com contorno tinta translúcido.
  void _rrectO(
    Canvas c,
    double x,
    double y,
    double w,
    double h,
    double radius,
    Color color,
  ) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, y), width: w, height: h),
      Radius.circular(radius),
    );
    c.drawRRect(rrect, _fill(color));
    c.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _ink.withValues(alpha: 0.25),
    );
  }

  void _rrect(
    Canvas c,
    double x,
    double y,
    double w,
    double h,
    double radius,
    Color color,
  ) => c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, y), width: w, height: h),
      Radius.circular(radius),
    ),
    _fill(color),
  );

  Path _polyPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    path.close();
    return path;
  }

  void _poly(Canvas c, List<Offset> points, Color color) =>
      c.drawPath(_polyPath(points), _fill(color));

  Path _starPath(double cx, double cy, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        cx + radius * math.cos(angle),
        cy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  void _star(Canvas c, double cx, double cy, double r, Color color) =>
      c.drawPath(_starPath(cx, cy, r, r * 0.52), _fill(color));

  void _heart(Canvas c, double x, double y, double s, Color color) {
    final path = Path()
      ..moveTo(x, y + s * 0.85)
      ..cubicTo(
        x - s * 1.25,
        y + s * 0.1,
        x - s * 0.72,
        y - s * 0.95,
        x,
        y - s * 0.32,
      )
      ..cubicTo(
        x + s * 0.72,
        y - s * 0.95,
        x + s * 1.25,
        y + s * 0.1,
        x,
        y + s * 0.85,
      )
      ..close();
    c.drawPath(path, _fill(color));
  }

  Color _lighten(Color color, double amount) =>
      Color.lerp(color, Colors.white, amount)!;

  Color _darken(Color color, double amount) =>
      Color.lerp(color, Colors.black, amount)!;

  void _cheeks(Canvas c, double y, {double spread = 17}) {
    final paint = _fill(const Color(0xFFFF8FA3).withValues(alpha: 0.52));
    c.drawOval(
      Rect.fromCenter(center: Offset(50 - spread, y), width: 11, height: 6.5),
      paint,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(50 + spread, y), width: 11, height: 6.5),
      paint,
    );
  }

  /// Cachecol/roupa na cor do jogador, na base do distintivo, com
  /// contorno para não fundir com corpo de cor parecida.
  void _scarf(Canvas c) {
    _ellipseO(c, 50, 108, 78, 36, _darken(cor, 0.10));
    _ellipseO(c, 50, 102, 66, 28, cor);
    _rrectO(c, 63, 94, 11, 17, 4, _darken(cor, 0.16));
  }

  void _zzz(Canvas c) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.9);
    void z(double x, double y, double s) {
      final path = Path()
        ..moveTo(x, y)
        ..lineTo(x + s, y)
        ..lineTo(x, y + s)
        ..lineTo(x + s, y + s);
      c.drawPath(path, paint);
    }

    z(72, 30, 7);
    z(80, 19, 9);
  }

  // --- expressão (olhos e boca) --------------------------------------------

  /// Olho redondo com brilho.
  void _eye(Canvas c, double x, double y, double r, {Color iris = _ink}) {
    _circle(c, x, y, r, Colors.white);
    _circle(c, x, y + r * 0.08, r * 0.60, iris);
    _circle(c, x - r * 0.22, y - r * 0.24, r * 0.22, Colors.white);
    _circle(
      c,
      x + r * 0.24,
      y + r * 0.30,
      r * 0.10,
      Colors.white.withValues(alpha: 0.85),
    );
  }

  /// Olho de pontinho (personagens minimalistas).
  void _dotEye(Canvas c, double x, double y, double r) {
    _circle(c, x, y, r, _ink);
    _circle(c, x - r * 0.32, y - r * 0.32, r * 0.34, Colors.white);
  }

  void _closedEye(
    Canvas c,
    double x,
    double y,
    double r, {
    Color color = _ink,
  }) {
    c.drawArc(
      Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 1.7),
      math.pi * 1.08,
      math.pi * 0.84,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, r * 0.42)
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  void _brow(Canvas c, double x, double y, double w, {required bool left}) {
    c.drawLine(
      Offset(x - w / 2, y + (left ? 0.7 : -0.7)),
      Offset(x + w / 2, y + (left ? -0.7 : 0.7)),
      Paint()
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..color = _ink.withValues(alpha: 0.8),
    );
  }

  /// Par de olhos redondos já na expressão do estilo.
  void _eyePair(
    Canvas c,
    double lx,
    double rx,
    double y,
    double r, {
    Color iris = _ink,
  }) {
    switch (estilo.expressaoId) {
      case 'piscando':
        _closedEye(c, lx, y, r);
        _eye(c, rx, y, r, iris: iris);
      case 'dormindo':
        _closedEye(c, lx, y, r);
        _closedEye(c, rx, y, r);
      case 'apaixonado':
        _heart(c, lx, y, r * 0.95, const Color(0xFFFF4D6D));
        _heart(c, rx, y, r * 0.95, const Color(0xFFFF4D6D));
      case 'surpreso':
        _eye(c, lx, y, r * 1.28, iris: iris);
        _eye(c, rx, y, r * 1.28, iris: iris);
      case 'confiante':
        _eye(c, lx, y, r, iris: iris);
        _eye(c, rx, y, r, iris: iris);
        _brow(c, lx, y - r - 2.6, r * 1.9, left: true);
        _brow(c, rx, y - r - 2.6, r * 1.9, left: false);
      default:
        _eye(c, lx, y, r, iris: iris);
        _eye(c, rx, y, r, iris: iris);
    }
  }

  /// Par de olhos de pontinho já na expressão do estilo. [onDark] para
  /// olhos sobre mancha escura (panda): fechado vira arco branco.
  void _dotEyePair(
    Canvas c,
    double lx,
    double rx,
    double y,
    double r, {
    bool onDark = false,
  }) {
    final closedColor = onDark ? Colors.white : _ink;
    void dot(double x) {
      if (onDark) {
        _circle(c, x, y, r * 1.08, Colors.white);
        _circle(c, x, y + r * 0.08, r * 0.62, _ink);
        _circle(c, x - r * 0.24, y - r * 0.26, r * 0.22, Colors.white);
      } else {
        _dotEye(c, x, y, r);
      }
    }

    switch (estilo.expressaoId) {
      case 'piscando':
        _closedEye(c, lx, y, r * 1.15, color: closedColor);
        dot(rx);
      case 'dormindo':
        _closedEye(c, lx, y, r * 1.15, color: closedColor);
        _closedEye(c, rx, y, r * 1.15, color: closedColor);
      case 'apaixonado':
        _heart(c, lx, y, r * 1.05, const Color(0xFFFF4D6D));
        _heart(c, rx, y, r * 1.05, const Color(0xFFFF4D6D));
      case 'surpreso':
        _eye(c, lx, y, r * 1.5);
        _eye(c, rx, y, r * 1.5);
      case 'confiante':
        dot(lx);
        dot(rx);
        _brow(c, lx, y - r - 3, r * 2.6, left: true);
        _brow(c, rx, y - r - 3, r * 2.6, left: false);
      default:
        dot(lx);
        dot(rx);
    }
  }

  /// Boca já na expressão do estilo.
  void _mouth(Canvas c, double x, double y, double w, {Color color = _ink}) {
    switch (estilo.expressaoId) {
      case 'surpreso':
        _ellipse(c, x, y + 3, w * 0.42, w * 0.52, color);
        _ellipse(
          c,
          x,
          y + 3 + w * 0.12,
          w * 0.24,
          w * 0.2,
          const Color(0xFFFF8FA3),
        );
      case 'dormindo':
        _ellipse(c, x, y + 2.5, w * 0.3, w * 0.36, color);
      case 'confiante':
        // Sorriso de canto, só de um lado.
        c.drawArc(
          Rect.fromCenter(
            center: Offset(x + w * 0.14, y),
            width: w * 0.85,
            height: w * 0.6,
          ),
          0.32 * math.pi,
          0.42 * math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..color = color,
        );
      case 'apaixonado':
      case 'piscando':
        // Sorriso aberto com língua.
        final path = Path()
          ..moveTo(x - w / 2, y)
          ..quadraticBezierTo(x, y + w * 0.62, x + w / 2, y)
          ..quadraticBezierTo(x, y + w * 0.2, x - w / 2, y)
          ..close();
        c.drawPath(path, _fill(color));
        _ellipse(
          c,
          x,
          y + w * 0.3,
          w * 0.44,
          w * 0.24,
          const Color(0xFFFF8FA3),
        );
      default:
        c.drawArc(
          Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.72),
          0.25 * math.pi,
          0.5 * math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..color = color,
        );
    }
  }

  void _character(Canvas c) {
    switch (avatarId) {
      case 'coruja':
        _coruja(c);
      case 'gato':
        _gato(c);
      case 'panda':
        _panda(c);
      case 'sapo':
        _sapo(c);
      case 'robo':
        _robo(c);
      case 'astronauta':
        _astronauta(c);
      case 'pirata':
        _pirata(c);
      case 'mago':
        _mago(c);
      case 'chef':
        _chef(c);
      case 'fantasma':
        _fantasma(c);
      case 'estrela':
        _estrela(c);
      case 'cachorro':
        _cachorro(c);
      case 'coelho':
        _coelho(c);
      case 'urso':
        _urso(c);
      case 'pinguim':
        _pinguim(c);
      case 'leao':
        _leao(c);
      case 'tartaruga':
        _tartaruga(c);
      case 'polvo':
        _polvo(c);
      case 'dinossauro':
        _dinossauro(c);
      case 'unicornio':
        _unicornio(c);
      case 'dragaozinho':
        _dragao(c);
      case 'humano':
        _humano(c, feminina: false);
      case 'humana':
        _humano(c, feminina: true);
      default:
        _raposa(c);
    }
  }

  // --- personagens originais (acabamento reforçado) ------------------------

  void _raposa(Canvas c) {
    const fur = Color(0xFFF07D2B);
    // Orelhas pontudas com ponta escura.
    _poly(c, const [Offset(26, 38), Offset(24, 12), Offset(44, 26)], fur);
    _poly(c, const [Offset(74, 38), Offset(76, 12), Offset(56, 26)], fur);
    _poly(c, const [
      Offset(30, 33),
      Offset(29, 20),
      Offset(39, 27),
    ], const Color(0xFFFFD9B8));
    _poly(c, const [
      Offset(70, 33),
      Offset(71, 20),
      Offset(61, 27),
    ], const Color(0xFFFFD9B8));
    _ellipseO(c, 50, 57, 58, 54, fur);
    // Bochechas claras e focinho arredondado.
    _ellipse(c, 36, 68, 26, 24, _cream);
    _ellipse(c, 64, 68, 26, 24, _cream);
    _ellipse(c, 50, 72, 30, 24, _cream);
    _eyePair(c, 39, 61, 51, 4.8);
    _ellipse(c, 50, 67, 10, 7.5, _ink);
    _circle(c, 47.5, 65, 1.6, Colors.white.withValues(alpha: 0.75));
    _mouth(c, 50, 71, 12);
    _cheeks(c, 63, spread: 21);
    _scarf(c);
  }

  void _coruja(Canvas c) {
    const feathers = Color(0xFF8A5A3B);
    const belly = Color(0xFFE8C39A);
    _poly(c, const [Offset(28, 30), Offset(26, 14), Offset(42, 24)], feathers);
    _poly(c, const [Offset(72, 30), Offset(74, 14), Offset(58, 24)], feathers);
    _ellipseO(c, 50, 57, 58, 62, feathers);
    _ellipse(c, 50, 75, 34, 30, belly);
    // Peninhas da barriga.
    for (final (x, y) in const [(42.0, 70.0), (58.0, 70.0), (50.0, 78.0)]) {
      c.drawArc(
        Rect.fromCenter(center: Offset(x, y), width: 9, height: 7),
        0.15 * math.pi,
        0.7 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = _darken(belly, 0.25),
      );
    }
    // Discos faciais e olhos enormes.
    _circle(c, 38, 48, 13, _cream);
    _circle(c, 62, 48, 13, _cream);
    _eyePair(c, 38, 62, 48, 7.5, iris: const Color(0xFF5B3A1E));
    _poly(c, const [
      Offset(44, 58),
      Offset(56, 58),
      Offset(50, 66),
    ], const Color(0xFFF5A623));
    _cheeks(c, 60, spread: 21);
    // Gravata-borboleta na cor do jogador.
    _bow(c, 50, 88, 10, cor);
  }

  void _gato(Canvas c) {
    const fur = Color(0xFF8B7FB8);
    _poly(c, const [Offset(27, 40), Offset(25, 15), Offset(45, 27)], fur);
    _poly(c, const [Offset(73, 40), Offset(75, 15), Offset(55, 27)], fur);
    _poly(c, const [
      Offset(31, 34),
      Offset(30, 22),
      Offset(40, 28),
    ], const Color(0xFFFFB3C7));
    _poly(c, const [
      Offset(69, 34),
      Offset(70, 22),
      Offset(60, 28),
    ], const Color(0xFFFFB3C7));
    _ellipseO(c, 50, 58, 58, 54, fur);
    // Listras da testa.
    final stripe = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = _darken(fur, 0.3);
    for (final x in const [42.0, 50.0, 58.0]) {
      c.drawLine(Offset(x, 33), Offset(x, 40), stripe);
    }
    _ellipse(c, 50, 70, 32, 22, const Color(0xFFF1EAFB));
    _eyePair(c, 39, 61, 54, 5.2, iris: const Color(0xFF2E7D5B));
    _poly(c, const [
      Offset(46, 65),
      Offset(54, 65),
      Offset(50, 69.5),
    ], const Color(0xFFFF8FA3));
    _mouth(c, 50, 69, 12);
    // Bigodes.
    final whisker = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.75);
    for (final dy in const [-3.0, 2.0]) {
      c.drawLine(Offset(32, 66 + dy), Offset(19, 64 + dy * 1.4), whisker);
      c.drawLine(Offset(68, 66 + dy), Offset(81, 64 + dy * 1.4), whisker);
    }
    // Coleira com guizo na cor do jogador.
    _rrect(c, 50, 84, 34, 8, 4, cor);
    _circle(c, 50, 89.5, 4.4, _gold);
    _circle(c, 48.6, 88.1, 1.4, Colors.white);
  }

  void _panda(Canvas c) {
    _circle(c, 30, 31, 11, _ink);
    _circle(c, 70, 31, 11, _ink);
    _circle(c, 30, 31, 5, const Color(0xFFFFB3C7));
    _circle(c, 70, 31, 5, const Color(0xFFFFB3C7));
    _ellipseO(c, 50, 58, 60, 56, Colors.white);
    // Manchas dos olhos inclinadas.
    c.save();
    c.translate(38, 54);
    c.rotate(-0.5);
    _ellipse(c, 0, 0, 13.5, 18, _ink);
    c.restore();
    c.save();
    c.translate(62, 54);
    c.rotate(0.5);
    _ellipse(c, 0, 0, 13.5, 18, _ink);
    c.restore();
    _dotEyePair(c, 38, 62, 53, 3.1, onDark: true);
    _ellipse(c, 50, 66, 9, 6.5, _ink);
    _mouth(c, 50, 69, 13);
    _cheeks(c, 68, spread: 20);
    // Laço na cor do jogador.
    _bow(c, 70, 22, 9.5, cor);
  }

  void _sapo(Canvas c) {
    const green = Color(0xFF4CAF50);
    const light = Color(0xFFD9F2C4);
    _ellipseO(c, 50, 62, 62, 50, green);
    _ellipse(c, 50, 76, 38, 26, light);
    // Olhos saltados no topo.
    _circle(c, 34, 36, 11, green);
    _circle(c, 66, 36, 11, green);
    _eyePair(c, 34, 66, 35, 7.5);
    // Sorriso largo de sapo (na expressão escolhida).
    _mouth(c, 50, 60, 34);
    _cheeks(c, 66, spread: 22);
    // Coroa na cor do jogador.
    _poly(c, const [
      Offset(40, 22),
      Offset(40, 11),
      Offset(46, 17),
      Offset(50, 9),
      Offset(54, 17),
      Offset(60, 11),
      Offset(60, 22),
    ], cor);
    _circle(c, 50, 17, 2.4, Colors.white.withValues(alpha: 0.85));
  }

  void _robo(Canvas c) {
    const metal = Color(0xFFB9C4D6);
    const darkMetal = Color(0xFF7E8CA6);
    // Antena com luz na cor do jogador.
    c.drawLine(
      const Offset(50, 26),
      const Offset(50, 14),
      Paint()
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = darkMetal,
    );
    _circle(c, 50, 11, 5.5, cor);
    _circle(c, 48.2, 9.2, 1.8, Colors.white);
    // Orelhas-botão.
    _rrect(c, 19, 54, 9, 18, 4, darkMetal);
    _rrect(c, 81, 54, 9, 18, 4, darkMetal);
    _rrect(c, 50, 56, 58, 56, 16, metal);
    _rrect(c, 50, 33, 44, 7, 3.5, _lighten(metal, 0.35));
    // Tela do rosto.
    _rrect(c, 50, 54, 46, 38, 12, const Color(0xFF22304D));
    // Olhos de LED na expressão escolhida.
    switch (estilo.expressaoId) {
      case 'piscando':
        _rrect(c, 39, 50, 9, 3, 1.5, cor);
        _circle(c, 61, 50, 5, cor);
        _circle(c, 59.5, 48.5, 1.6, Colors.white);
      case 'dormindo':
        _rrect(c, 39, 50, 9, 3, 1.5, cor);
        _rrect(c, 61, 50, 9, 3, 1.5, cor);
      case 'apaixonado':
        _heart(c, 39, 50, 5.2, const Color(0xFFFF4D6D));
        _heart(c, 61, 50, 5.2, const Color(0xFFFF4D6D));
      case 'surpreso':
        _circle(c, 39, 50, 6.6, cor);
        _circle(c, 61, 50, 6.6, cor);
        _circle(c, 37, 48, 2, Colors.white);
        _circle(c, 59, 48, 2, Colors.white);
      case 'confiante':
        _circle(c, 39, 50, 5, cor);
        _circle(c, 61, 50, 5, cor);
        _rrect(c, 39, 45.5, 11, 3.4, 1.7, const Color(0xFF22304D));
        _rrect(c, 61, 45.5, 11, 3.4, 1.7, const Color(0xFF22304D));
      default:
        _circle(c, 39, 50, 5, cor);
        _circle(c, 61, 50, 5, cor);
        _circle(c, 37.5, 48.5, 1.6, Colors.white);
        _circle(c, 59.5, 48.5, 1.6, Colors.white);
    }
    // Boca: grade de alto-falante (O de surpresa/dormindo).
    if (estilo.expressaoId == 'surpreso' || estilo.expressaoId == 'dormindo') {
      c.drawCircle(
        const Offset(50, 65),
        4.4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = _lighten(cor, 0.15),
      );
    } else {
      for (var i = 0; i < 4; i++) {
        _rrect(c, 41 + i * 6.0, 64, 3.4, 8, 1.7, _lighten(cor, 0.15));
      }
    }
    _ellipse(c, 33, 64, 9, 5.5, const Color(0xFFFF8FA3).withValues(alpha: 0.8));
    _ellipse(c, 67, 64, 9, 5.5, const Color(0xFFFF8FA3).withValues(alpha: 0.8));
    _circle(c, 32, 79, 2.6, const Color(0xFFFF586F));
    _circle(c, 68, 79, 2.6, const Color(0xFF53D6B0));
  }

  void _astronauta(Canvas c) {
    // Traje na base, detalhes na cor do jogador.
    _ellipse(c, 50, 106, 70, 38, Colors.white);
    _rrect(c, 50, 92, 30, 10, 5, cor);
    _circle(c, 50, 92, 3, Colors.white);
    // Capacete.
    _circle(c, 50, 52, 34, Colors.white);
    // Viseira.
    _ellipse(c, 50, 54, 54, 48, const Color(0xFF2B3A67));
    _ellipseO(c, 50, 57, 44, 40, _pele);
    _ellipse(c, 50, 40, 34, 13, _cabelo);
    _dotEyePair(c, 41, 59, 56, 3.4);
    _mouth(c, 50, 62, 14);
    _cheeks(c, 65, spread: 15);
    // Reflexo do vidro.
    c.drawArc(
      Rect.fromCenter(center: const Offset(50, 54), width: 46, height: 40),
      math.pi * 1.05,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    _circle(c, 72, 34, 3, Colors.white.withValues(alpha: 0.8));
  }

  void _pirata(Canvas c) {
    // Barba ao redor do queixo.
    _ellipseO(c, 50, 70, 54, 42, const Color(0xFF4A3226));
    _ellipseO(c, 50, 52, 50, 48, _pele);
    _ellipse(c, 50, 82, 40, 20, const Color(0xFF4A3226));
    // Bandana na cor do jogador, com nó lateral.
    c.drawArc(
      Rect.fromCenter(center: const Offset(50, 50), width: 54, height: 50),
      math.pi,
      math.pi,
      true,
      _fill(cor),
    );
    _rrect(c, 50, 38, 54, 10, 5, _darken(cor, 0.12));
    _poly(c, const [Offset(76, 40), Offset(88, 34), Offset(84, 50)], cor);
    _poly(c, const [
      Offset(78, 44),
      Offset(90, 48),
      Offset(82, 58),
    ], _darken(cor, 0.15));
    _circle(c, 40, 32, 2.4, Colors.white.withValues(alpha: 0.8));
    _circle(c, 58, 29, 2.4, Colors.white.withValues(alpha: 0.8));
    // Tapa-olho.
    c.drawLine(
      const Offset(26, 44),
      const Offset(74, 58),
      Paint()
        ..strokeWidth = 3.4
        ..color = _ink,
    );
    _circle(c, 62, 55, 7.8, _ink);
    // Olho visível na expressão escolhida.
    switch (estilo.expressaoId) {
      case 'piscando':
      case 'dormindo':
        _closedEye(c, 38, 54, 4.4);
      case 'apaixonado':
        _heart(c, 38, 54, 4.4, const Color(0xFFFF4D6D));
      case 'surpreso':
        _eye(c, 38, 54, 5.6);
      case 'confiante':
        _eye(c, 38, 54, 4.4);
        _brow(c, 38, 47, 9, left: true);
      default:
        _eye(c, 38, 54, 4.4);
    }
    // Sorriso acima da barba + brinco dourado.
    _mouth(c, 50, 66, 15);
    _cheeks(c, 63, spread: 18);
    c.drawCircle(
      const Offset(24, 64),
      4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = _gold,
    );
  }

  void _mago(Canvas c) {
    // Barba branca longa.
    _ellipse(c, 50, 76, 46, 48, const Color(0xFFF4F1FA));
    _poly(c, const [
      Offset(34, 84),
      Offset(66, 84),
      Offset(50, 99),
    ], const Color(0xFFF4F1FA));
    _ellipseO(c, 50, 52, 48, 42, _pele);
    _dotEyePair(c, 41, 59, 52, 3.4);
    _ellipse(c, 50, 59, 7, 8.5, _darken(_pele, 0.14));
    _cheeks(c, 61, spread: 17);
    // Bigode sobre a barba.
    _ellipse(c, 42, 67, 17, 8, const Color(0xFFF4F1FA));
    _ellipse(c, 58, 67, 17, 8, const Color(0xFFF4F1FA));
    // Chapéu pontudo na cor do jogador, com estrelas.
    _poly(c, const [
      Offset(30, 42),
      Offset(58, 6),
      Offset(66, 14),
      Offset(70, 42),
    ], cor);
    _ellipse(c, 50, 43, 58, 13, _darken(cor, 0.18));
    _star(c, 52, 26, 5, _gold);
    _star(c, 43, 36, 3.6, Colors.white.withValues(alpha: 0.9));
    _circle(c, 60, 34, 2.2, Colors.white.withValues(alpha: 0.9));
  }

  void _chef(Canvas c) {
    _ellipseO(c, 50, 62, 50, 48, _pele);
    _eyePair(c, 40, 60, 60, 4.4);
    _cheeks(c, 70, spread: 18);
    // Bigode simpático, sem esconder a boca.
    _ellipse(c, 42, 71, 17, 7.5, const Color(0xFF4A3226));
    _ellipse(c, 58, 71, 17, 7.5, const Color(0xFF4A3226));
    _mouth(c, 50, 77, 12);
    // Toque de chef: nuvem branca + faixa.
    _circle(c, 34, 38, 13, Colors.white);
    _circle(c, 50, 30, 16, Colors.white);
    _circle(c, 66, 38, 13, Colors.white);
    _rrect(c, 50, 45, 46, 13, 6, Colors.white);
    _rrect(c, 50, 50, 46, 5, 2.5, const Color(0xFFE3E0F2));
    // Lenço no pescoço na cor do jogador.
    _poly(c, const [Offset(36, 86), Offset(64, 86), Offset(50, 99)], cor);
    _circle(c, 50, 90, 3.6, _darken(cor, 0.25));
  }

  void _fantasma(Canvas c) {
    // Corpo com barra ondulada.
    final body = Path()
      ..moveTo(26, 88)
      ..lineTo(26, 52)
      ..arcToPoint(
        const Offset(74, 52),
        radius: const Radius.circular(24),
        clockwise: true,
      )
      ..lineTo(74, 88)
      ..quadraticBezierTo(68, 80, 62, 88)
      ..quadraticBezierTo(56, 80, 50, 88)
      ..quadraticBezierTo(44, 80, 38, 88)
      ..quadraticBezierTo(32, 80, 26, 88)
      ..close();
    c.drawPath(body, _fill(const Color(0xFFF7F5FF)));
    c.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.black.withValues(alpha: 0.08),
    );
    // Bracinhos.
    _ellipse(c, 24, 66, 14, 9, const Color(0xFFF7F5FF));
    _ellipse(c, 76, 66, 14, 9, const Color(0xFFF7F5FF));
    // Olhos ovais na expressão escolhida.
    switch (estilo.expressaoId) {
      case 'piscando':
        _closedEye(c, 41, 54, 4.6);
        _ellipse(c, 59, 54, 8, 12, _ink);
        _circle(c, 57.5, 50, 1.8, Colors.white);
      case 'dormindo':
        _closedEye(c, 41, 54, 4.6);
        _closedEye(c, 59, 54, 4.6);
      case 'apaixonado':
        _heart(c, 41, 54, 5, const Color(0xFFFF4D6D));
        _heart(c, 59, 54, 5, const Color(0xFFFF4D6D));
      case 'surpreso':
        _ellipse(c, 41, 54, 10, 15, _ink);
        _ellipse(c, 59, 54, 10, 15, _ink);
        _circle(c, 39, 49, 2.2, Colors.white);
        _circle(c, 57, 49, 2.2, Colors.white);
      case 'confiante':
        _ellipse(c, 41, 54, 8, 12, _ink);
        _ellipse(c, 59, 54, 8, 12, _ink);
        _brow(c, 41, 45, 10, left: true);
        _brow(c, 59, 45, 10, left: false);
      default:
        _ellipse(c, 41, 54, 8, 12, _ink);
        _ellipse(c, 59, 54, 8, 12, _ink);
        _circle(c, 39.5, 50, 1.8, Colors.white);
        _circle(c, 57.5, 50, 1.8, Colors.white);
    }
    if (estilo.expressaoId == 'feliz') {
      _ellipse(c, 50, 66, 8, 10, _ink);
      _ellipse(c, 50, 69, 5.5, 4.5, const Color(0xFFFF8FA3));
    } else {
      _mouth(c, 50, 65, 14);
    }
    _cheeks(c, 64, spread: 16);
    // Laço na cor do jogador.
    _bow(c, 65, 29, 9.5, cor);
  }

  void _estrela(Canvas c) {
    final star = _starPath(50, 52, 38, 19.8);
    c.drawPath(star, _fill(_gold));
    c.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = _goldDark.withValues(alpha: 0.55),
    );
    _eyePair(c, 41, 59, 50, 5);
    _mouth(c, 50, 57, 17);
    _cheeks(c, 60, spread: 15);
    // Brilhinhos nas pontas, na cor do jogador.
    _star(c, 50, 24, 4.5, Colors.white.withValues(alpha: 0.9));
    _circle(c, 28, 42, 2.4, cor);
    _circle(c, 72, 42, 2.4, cor);
  }

  // --- personagens novos ---------------------------------------------------

  void _cachorro(Canvas c) {
    const fur = Color(0xFFD9A05B);
    const dark = Color(0xFF8A5A3B);
    // Orelhas caídas.
    _ellipseO(c, 24, 54, 17, 36, dark);
    _ellipseO(c, 76, 54, 17, 36, dark);
    _ellipse(c, 25, 56, 8, 24, const Color(0xFFFFB3C7).withValues(alpha: 0.55));
    _ellipse(c, 75, 56, 8, 24, const Color(0xFFFFB3C7).withValues(alpha: 0.55));
    _ellipseO(c, 50, 56, 56, 54, fur);
    // Mancha suave ao redor do olho esquerdo.
    _ellipse(c, 38, 49, 21, 23, dark.withValues(alpha: 0.55));
    // Focinho claro, nariz e língua.
    _ellipse(c, 50, 70, 34, 24, _cream);
    _ellipse(c, 50, 63, 13, 9, _ink);
    _circle(c, 46.5, 61, 2, Colors.white.withValues(alpha: 0.7));
    _mouth(c, 50, 70, 16);
    if (estilo.expressaoId == 'feliz' || estilo.expressaoId == 'piscando') {
      _rrect(c, 50, 79, 10, 11, 5, const Color(0xFFFF8FA3));
      c.drawLine(
        const Offset(50, 76),
        const Offset(50, 84),
        Paint()
          ..strokeWidth = 1.8
          ..color = const Color(0xFFE56B8C),
      );
    }
    _eyePair(c, 39, 61, 50, 4.8);
    _cheeks(c, 64, spread: 21);
    // Coleira com medalha na cor do jogador.
    _rrect(c, 50, 88, 38, 8, 4, cor);
    _circle(c, 50, 94, 4.8, _gold);
    _star(c, 50, 94, 2.8, _goldDark);
  }

  void _coelho(Canvas c) {
    const fur = Color(0xFFF2EEF7);
    const pink = Color(0xFFFFB3C7);
    // Orelhas longas (uma levemente caída).
    c.save();
    c.translate(36, 30);
    c.rotate(-0.1);
    _ellipseO(c, 0, -8, 15, 42, fur);
    _ellipse(c, 0, -8, 7.5, 30, pink);
    c.restore();
    c.save();
    c.translate(64, 30);
    c.rotate(0.22);
    _ellipseO(c, 0, -8, 15, 42, fur);
    _ellipse(c, 0, -8, 7.5, 30, pink);
    c.restore();
    _ellipseO(c, 50, 60, 54, 50, fur);
    _eyePair(c, 40, 60, 56, 4.8, iris: const Color(0xFF7A4A8C));
    _poly(c, const [
      Offset(46, 65),
      Offset(54, 65),
      Offset(50, 69),
    ], const Color(0xFFFF8FA3));
    _mouth(c, 50, 69, 12);
    // Dentinhos discretos.
    _rrect(c, 50, 75, 9.5, 8, 2.5, Colors.white);
    c.drawLine(
      const Offset(50, 72.5),
      const Offset(50, 79.5),
      Paint()
        ..strokeWidth = 1.6
        ..color = const Color(0xFFD8D2E8),
    );
    _cheeks(c, 66, spread: 19);
    // Gravata-borboleta na cor do jogador.
    _bow(c, 50, 88, 11, cor);
  }

  void _urso(Canvas c) {
    const fur = Color(0xFF9C6B43);
    const muzzle = Color(0xFFE8C39A);
    _circle(c, 28, 32, 13, fur);
    _circle(c, 72, 32, 13, fur);
    _circle(c, 28, 32, 6, const Color(0xFFFFB3C7));
    _circle(c, 72, 32, 6, const Color(0xFFFFB3C7));
    _ellipseO(c, 50, 58, 60, 56, fur);
    _ellipse(c, 50, 70, 34, 26, muzzle);
    _ellipse(c, 50, 63, 13, 9, _ink);
    _circle(c, 46.5, 61, 2, Colors.white.withValues(alpha: 0.7));
    _mouth(c, 50, 70, 15);
    _eyePair(c, 39, 61, 52, 4.6);
    _cheeks(c, 64, spread: 21);
    _scarf(c);
  }

  void _pinguim(Canvas c) {
    const body = Color(0xFF2B3A67);
    // Pés laranja.
    _ellipse(c, 36, 94, 18, 8, const Color(0xFFF5A623));
    _ellipse(c, 64, 94, 18, 8, const Color(0xFFF5A623));
    // Nadadeiras.
    _ellipse(c, 20, 66, 14, 30, body);
    _ellipse(c, 80, 66, 14, 30, body);
    _ellipseO(c, 50, 58, 58, 70, body);
    // Barriga e rosto brancos.
    _ellipse(c, 50, 68, 40, 48, Colors.white);
    _ellipse(c, 50, 46, 42, 36, Colors.white);
    _eyePair(c, 41, 59, 44, 4.6);
    // Bico.
    _poly(c, const [
      Offset(43, 52),
      Offset(57, 52),
      Offset(50, 60),
    ], const Color(0xFFF5A623));
    _cheeks(c, 54, spread: 17);
    // Cachecol na cor do jogador.
    _rrect(c, 50, 66, 42, 11, 5.5, cor);
    _rrect(c, 66, 77, 11, 17, 4, _darken(cor, 0.12));
    for (final x in const [62.5, 66.0, 69.5]) {
      c.drawLine(
        Offset(x, 84),
        Offset(x, 88),
        Paint()
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = _darken(cor, 0.3),
      );
    }
    c.drawLine(
      const Offset(38, 62),
      const Offset(38, 70),
      Paint()
        ..strokeWidth = 2.4
        ..color = Colors.white.withValues(alpha: 0.4),
    );
    c.drawLine(
      const Offset(50, 62),
      const Offset(50, 70),
      Paint()
        ..strokeWidth = 2.4
        ..color = Colors.white.withValues(alpha: 0.4),
    );
  }

  void _leao(Canvas c) {
    const mane = Color(0xFFE07B2A);
    const maneDark = Color(0xFFC25E14);
    const face = Color(0xFFF2C078);
    // Juba em pétalas ao redor.
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      _circle(
        c,
        50 + 33 * math.cos(angle),
        54 + 33 * math.sin(angle),
        13,
        i.isEven ? mane : maneDark,
      );
    }
    _circle(c, 50, 54, 36, mane);
    _ellipseO(c, 50, 56, 52, 50, face);
    // Orelhas.
    _circle(c, 32, 36, 8, face);
    _circle(c, 68, 36, 8, face);
    _circle(c, 32, 36, 4, const Color(0xFFFFB3C7));
    _circle(c, 68, 36, 4, const Color(0xFFFFB3C7));
    _ellipse(c, 50, 68, 30, 22, _cream);
    _poly(c, const [
      Offset(44, 62),
      Offset(56, 62),
      Offset(50, 68),
    ], const Color(0xFFB04A5A));
    _mouth(c, 50, 69, 14);
    _eyePair(c, 40, 60, 52, 4.6, iris: const Color(0xFF6B4226));
    _cheeks(c, 63, spread: 19);
    _circle(c, 50, 25, 7, maneDark);
  }

  void _tartaruga(Canvas c) {
    const shell = Color(0xFF2E7D5B);
    const skin = Color(0xFF8FD694);
    // Casco atrás da cabeça, com desenho de placas.
    _ellipseO(c, 50, 68, 80, 56, shell);
    _ellipse(c, 50, 68, 62, 42, _lighten(shell, 0.16));
    _ellipse(c, 50, 68, 34, 26, _lighten(shell, 0.28));
    for (final (x, y, r) in const [
      (30.0, 58.0, 7.0),
      (70.0, 58.0, 7.0),
      (36.0, 80.0, 6.0),
      (64.0, 80.0, 6.0),
    ]) {
      _circle(c, x, y, r, _darken(shell, 0.12));
    }
    for (final x in const [34.0, 50.0, 66.0]) {
      c.drawArc(
        Rect.fromCenter(center: Offset(x, 72), width: 20, height: 16),
        0.1 * math.pi,
        0.8 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = _darken(shell, 0.18).withValues(alpha: 0.6),
      );
    }
    // Patinhas.
    _ellipse(c, 18, 88, 16, 10, skin);
    _ellipse(c, 82, 88, 16, 10, skin);
    // Cabeça.
    _ellipseO(c, 50, 48, 48, 46, skin);
    _eyePair(c, 41, 59, 48, 4.8);
    _mouth(c, 50, 58, 15);
    _cheeks(c, 57, spread: 16);
    // Florzinha na cor do jogador.
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / 5;
      _circle(c, 68 + 5 * math.cos(angle), 30 + 5 * math.sin(angle), 4.2, cor);
    }
    _circle(c, 68, 30, 3.4, _gold);
  }

  void _polvo(Canvas c) {
    const skin = Color(0xFFB388FF);
    const dark = Color(0xFF8E63E8);
    // Tentáculos ondulados na base.
    for (var i = 0; i < 5; i++) {
      final x = 28 + i * 11.0;
      _ellipseO(c, x, 87, 13, 25, i.isEven ? skin : dark);
      _circle(c, x, 91, 2.6, Colors.white.withValues(alpha: 0.65));
    }
    // Cabeça em cúpula.
    final head = Path()
      ..moveTo(24, 84)
      ..lineTo(24, 54)
      ..arcToPoint(
        const Offset(76, 54),
        radius: const Radius.circular(26),
        clockwise: true,
      )
      ..lineTo(76, 84)
      ..close();
    c.drawPath(head, _fill(skin));
    c.drawPath(
      head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.black.withValues(alpha: 0.10),
    );
    // Pintinhas.
    _circle(c, 36, 36, 3.4, dark.withValues(alpha: 0.6));
    _circle(c, 62, 30, 2.6, dark.withValues(alpha: 0.6));
    _circle(c, 68, 44, 2.2, dark.withValues(alpha: 0.6));
    _eyePair(c, 40, 60, 56, 5.6, iris: const Color(0xFF4A2E8C));
    _mouth(c, 50, 66, 15);
    _cheeks(c, 66, spread: 18);
    // Estrela do mar na cor do jogador.
    _star(c, 70, 34, 6, cor);
    _circle(c, 70, 34, 1.8, Colors.white.withValues(alpha: 0.85));
  }

  void _dinossauro(Canvas c) {
    const skin = Color(0xFF66BB6A);
    const belly = Color(0xFFD9F2C4);
    // Espinhos nas costas (topo), na cor do jogador.
    for (final (x, y, s) in const [
      (32.0, 26.0, 9.0),
      (46.0, 18.0, 11.0),
      (60.0, 18.0, 11.0),
      (72.0, 26.0, 9.0),
    ]) {
      _poly(c, [
        Offset(x - s / 2, y + s * 0.7),
        Offset(x, y - s * 0.7),
        Offset(x + s / 2, y + s * 0.7),
      ], cor);
    }
    _ellipseO(c, 50, 58, 58, 56, skin);
    // Focinho.
    _ellipse(c, 50, 71, 40, 26, belly);
    _circle(c, 43, 65, 1.8, _darken(skin, 0.35));
    _circle(c, 57, 65, 1.8, _darken(skin, 0.35));
    _mouth(c, 50, 72, 18);
    // Dentinhos de fora.
    _poly(c, const [
      Offset(40, 76),
      Offset(45, 76),
      Offset(42.5, 82),
    ], Colors.white);
    _poly(c, const [
      Offset(55, 76),
      Offset(60, 76),
      Offset(57.5, 82),
    ], Colors.white);
    _eyePair(c, 39, 61, 48, 5, iris: const Color(0xFF2E5B33));
    _cheeks(c, 60, spread: 21);
  }

  void _unicornio(Canvas c) {
    const fur = Color(0xFFF7F5FF);
    // Crina colorida dos lados (cor do jogador + rosa).
    _ellipse(c, 24, 58, 17, 46, cor);
    _ellipse(c, 76, 58, 17, 46, const Color(0xFFFF7AC6));
    _ellipse(c, 27, 44, 14, 26, const Color(0xFF6EC6FF));
    _ellipse(c, 73, 44, 14, 26, _gold);
    // Orelhas.
    _poly(c, const [Offset(30, 38), Offset(27, 18), Offset(43, 29)], fur);
    _poly(c, const [Offset(70, 38), Offset(73, 18), Offset(57, 29)], fur);
    _poly(c, const [
      Offset(33, 33),
      Offset(32, 24),
      Offset(39, 29),
    ], const Color(0xFFFFB3C7));
    _poly(c, const [
      Offset(67, 33),
      Offset(68, 24),
      Offset(61, 29),
    ], const Color(0xFFFFB3C7));
    _ellipseO(c, 50, 58, 54, 56, fur);
    // Chifre dourado com listras.
    _poly(c, const [Offset(44, 30), Offset(50, 6), Offset(56, 30)], _gold);
    for (final (y, w) in const [(24.0, 9.0), (18.0, 6.4), (12.5, 3.8)]) {
      c.drawLine(
        Offset(50 - w / 2, y),
        Offset(50 + w / 2, y - 2),
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = _goldDark,
      );
    }
    // Topete.
    _ellipse(c, 50, 32, 30, 13, cor);
    // Focinho rosa.
    _ellipse(c, 50, 73, 30, 21, const Color(0xFFFFD6E8));
    _circle(c, 43, 70, 2.2, const Color(0xFFE56B8C));
    _circle(c, 57, 70, 2.2, const Color(0xFFE56B8C));
    _mouth(c, 50, 74, 13);
    _eyePair(c, 40, 60, 54, 5, iris: const Color(0xFF7A4A8C));
    // Cílios.
    final lash = Paint()
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    c.drawLine(const Offset(35.5, 51), const Offset(32.5, 49), lash);
    c.drawLine(const Offset(64.5, 51), const Offset(67.5, 49), lash);
    _cheeks(c, 64, spread: 19);
  }

  void _dragao(Canvas c) {
    const skin = Color(0xFF2FBF9B);
    const belly = Color(0xFFD9F2C4);
    // Chifres creme.
    _poly(c, const [Offset(32, 34), Offset(26, 15), Offset(42, 25)], _cream);
    _poly(c, const [Offset(68, 34), Offset(74, 15), Offset(58, 25)], _cream);
    // Orelhas/franjas laterais na cor do jogador.
    _poly(c, const [Offset(26, 48), Offset(10, 40), Offset(16, 60)], cor);
    _poly(c, const [Offset(74, 48), Offset(90, 40), Offset(84, 60)], cor);
    _ellipseO(c, 50, 58, 56, 56, skin);
    // Placas da testa.
    _ellipse(c, 50, 36, 20, 11, _darken(skin, 0.16));
    _ellipse(c, 50, 71, 38, 26, belly);
    _circle(c, 43, 65, 1.9, _darken(skin, 0.4));
    _circle(c, 57, 65, 1.9, _darken(skin, 0.4));
    _mouth(c, 50, 72, 17);
    // Presinhas.
    _poly(c, const [
      Offset(39, 75),
      Offset(44, 75),
      Offset(41.5, 82),
    ], Colors.white);
    _poly(c, const [
      Offset(56, 75),
      Offset(61, 75),
      Offset(58.5, 82),
    ], Colors.white);
    _eyePair(c, 39, 61, 50, 5, iris: const Color(0xFF14532D));
    _cheeks(c, 61, spread: 20);
  }

  /// Humano/humana: pele, cabelo e roupa vêm do estilo.
  void _humano(Canvas c, {required bool feminina}) {
    final pele = _pele;
    final cabelo = _cabelo;
    final roupa = _roupa;
    if (feminina) {
      // Cabelo longo atrás do rosto e dos ombros.
      _ellipseO(c, 50, 60, 66, 78, cabelo);
    }
    // Roupa/ombros na base.
    _ellipseO(c, 50, 108, 72, 40, roupa);
    _poly(c, const [
      Offset(40, 90),
      Offset(60, 90),
      Offset(50, 102),
    ], _darken(roupa, 0.2));
    if (feminina) {
      // Colar dourado.
      c.drawArc(
        Rect.fromCenter(center: const Offset(50, 88), width: 26, height: 18),
        0.2 * math.pi,
        0.6 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = _gold,
      );
      _circle(c, 50, 97, 3, _gold);
    } else {
      _rrect(c, 50, 94, 34, 5, 2.5, Colors.white.withValues(alpha: 0.5));
    }
    // Pescoço e orelhas.
    _rrect(c, 50, 84, 16, 14, 5, _darken(pele, 0.12));
    _circle(c, 26, 58, 6.5, pele);
    _circle(c, 74, 58, 6.5, pele);
    // Rosto.
    _ellipseO(c, 50, 56, 50, 54, pele);
    // Cabelo: franja/topete.
    if (feminina) {
      c.drawArc(
        Rect.fromCenter(center: const Offset(50, 54), width: 52, height: 56),
        math.pi * 1.02,
        math.pi * 0.96,
        true,
        _fill(cabelo),
      );
      _ellipse(c, 50, 34, 44, 16, cabelo);
      _ellipseO(c, 27, 66, 13, 34, cabelo);
      _ellipseO(c, 73, 66, 13, 34, cabelo);
      // Presilha na cor do jogador, com fio tinta para não sumir em
      // cabelo da mesma cor.
      _star(c, 68, 38, 5, cor);
      c.drawPath(
        _starPath(68, 38, 5, 2.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round
          ..color = _ink.withValues(alpha: 0.35),
      );
    } else {
      c.drawArc(
        Rect.fromCenter(center: const Offset(50, 52), width: 52, height: 52),
        math.pi * 1.04,
        math.pi * 0.92,
        true,
        _fill(cabelo),
      );
      _ellipse(c, 44, 31, 38, 16, cabelo);
      _ellipse(c, 62, 36, 20, 11, cabelo);
      _circle(c, 36, 39, 6, cabelo);
      _circle(c, 48, 41, 6.5, cabelo);
      _circle(c, 60, 39, 6, cabelo);
    }
    // Sobrancelhas na cor do cabelo.
    final brow = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = _darken(cabelo, 0.05).withValues(alpha: 0.85);
    c.drawArc(
      Rect.fromCenter(center: const Offset(40, 50), width: 13, height: 8),
      math.pi * 1.15,
      math.pi * 0.7,
      false,
      brow,
    );
    c.drawArc(
      Rect.fromCenter(center: const Offset(60, 50), width: 13, height: 8),
      math.pi * 1.15,
      math.pi * 0.7,
      false,
      brow,
    );
    _eyePair(c, 40, 60, 56, 4.6, iris: const Color(0xFF4A3226));
    if (feminina) {
      final lash = Paint()
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = _ink;
      c.drawLine(const Offset(35.5, 53), const Offset(32.5, 51), lash);
      c.drawLine(const Offset(64.5, 53), const Offset(67.5, 51), lash);
    }
    // Narizinho discreto e boca.
    c.drawArc(
      Rect.fromCenter(center: const Offset(50, 64), width: 6, height: 7),
      0.05 * math.pi,
      0.75 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = _darken(pele, 0.30),
    );
    if (feminina && estilo.expressaoId == 'feliz') {
      _ellipse(c, 50, 72, 13, 7, const Color(0xFFE56B8C));
      _ellipse(c, 50, 70.5, 13, 5, pele);
    }
    _mouth(c, 50, 70, 15);
    _cheeks(c, 66, spread: 17);
  }
}
