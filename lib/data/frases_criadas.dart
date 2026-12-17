/// Frases criadas pelos jogadores, guardadas no aparelho.
///
/// Na fase de criação do Complete a frase, cada jogador pode
/// inventar uma frase para um quadro da partida. Quem hospeda (ou
/// joga solo) guarda as frases criadas aqui, em
/// `SharedPreferences`, e elas voltam ao sorteio das partidas
/// futuras como prompts da categoria **"Criada pela turma"** — sem
/// banco de respostas específicas, então sem resposta pronta.
///
/// O modelo ([FraseCriada]) é puro e serializável; o
/// [FrasesCriadasStore] cuida de carregar, adicionar (com dedupe por
/// texto normalizado + quadro), remover e limpar.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'complete_frase_phrases.dart';

/// Categoria exibida nas frases criadas pela turma.
const String categoriaFraseCriada = 'Criada pela turma';

/// Limite de caracteres de uma frase criada (o mesmo do motor).
const int maxCaracteresFraseCriada = 140;

/// Uma frase inventada por um jogador e guardada no aparelho.
class FraseCriada {
  const FraseCriada({
    required this.texto,
    required this.quadroId,
    required this.criadaEm,
  });

  /// Texto do desafio, como o jogador escreveu (aparado).
  final String texto;

  /// Quadro ([FraseFormato.id]) para o qual a frase foi criada.
  final String quadroId;

  /// Quando a frase foi criada/guardada.
  final DateTime criadaEm;

  /// Prompt sorteável para o motor, na categoria da turma.
  FrasePrompt toPrompt() =>
      FrasePrompt(texto, categoriaFraseCriada, formato: quadroId);

  Map<String, Object?> toJson() => {
    'texto': texto,
    'quadroId': quadroId,
    'criadaEm': criadaEm.toIso8601String(),
  };

  /// Lê de JSON; devolve `null` se o registro estiver incompleto ou
  /// inválido (texto vazio/longo demais, quadro desconhecido), para
  /// um dado velho nunca quebrar a leitura das demais frases.
  static FraseCriada? fromJson(Map<String, Object?> json) {
    final texto = json['texto'];
    final quadroId = json['quadroId'];
    if (texto is! String || quadroId is! String) return null;
    final limpo = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (limpo.isEmpty || limpo.length > maxCaracteresFraseCriada) return null;
    if (!fraseFormatos.any((formato) => formato.id == quadroId)) return null;
    final criadaEm = DateTime.tryParse('${json['criadaEm'] ?? ''}');
    return FraseCriada(
      texto: limpo,
      quadroId: quadroId,
      criadaEm: criadaEm ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FraseCriada &&
      other.texto == texto &&
      other.quadroId == quadroId &&
      other.criadaEm == criadaEm;

  @override
  int get hashCode => Object.hash(texto, quadroId, criadaEm);
}

/// Texto normalizado para dedupe: minúsculas, sem acentos e só
/// letras/números/espaço simples — "A culpa é do Wi-Fi!" e
/// "a culpa e do wifi" são a mesma frase guardada.
String normalizarTextoFraseCriada(String texto) {
  const accents = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  final buffer = StringBuffer();
  for (final char in texto.toLowerCase().split('')) {
    final plain = accents[char] ?? char;
    buffer.write(RegExp(r'[a-z0-9]').hasMatch(plain) ? plain : ' ');
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Chave de dedupe de uma frase guardada.
String chaveFraseCriada(String texto, String quadroId) =>
    '${normalizarTextoFraseCriada(texto).replaceAll(' ', '')}|$quadroId';

/// Guarda local das frases criadas pela turma, em
/// `SharedPreferences` sob uma chave própria.
class FrasesCriadasStore {
  const FrasesCriadasStore();

  /// Chave própria no `SharedPreferences`.
  static const String chave = 'turmora_frases_criadas_v1';

  /// Teto de frases guardadas; passando dele, as mais antigas saem.
  static const int limite = 200;

  /// Todas as frases guardadas, da mais antiga para a mais nova.
  /// Registro corrompido é ignorado, nunca derruba a leitura.
  Future<List<FraseCriada>> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(chave);
    if (bruto == null || bruto.isEmpty) return const [];
    Object? decoded;
    try {
      decoded = jsonDecode(bruto);
    } on FormatException {
      return const [];
    }
    if (decoded is! List) return const [];
    final frases = <FraseCriada>[];
    final chaves = <String>{};
    for (final item in decoded) {
      if (item is! Map) continue;
      final frase = FraseCriada.fromJson(item.cast<String, Object?>());
      if (frase == null) continue;
      if (!chaves.add(chaveFraseCriada(frase.texto, frase.quadroId))) {
        continue;
      }
      frases.add(frase);
    }
    return frases;
  }

  /// Prompts prontos para passar ao motor/adaptador/sessão solo
  /// (`frasesGuardadas`).
  Future<List<FrasePrompt>> carregarPrompts() async => [
    for (final frase in await carregar()) frase.toPrompt(),
  ];

  Future<void> _salvar(List<FraseCriada> frases) async {
    final prefs = await SharedPreferences.getInstance();
    final cortadas = frases.length > limite
        ? frases.sublist(frases.length - limite)
        : frases;
    await prefs.setString(
      chave,
      jsonEncode([for (final frase in cortadas) frase.toJson()]),
    );
  }

  /// Guarda uma frase criada. Devolve `true` se ela entrou;
  /// `false` se já existia (dedupe por texto normalizado + quadro)
  /// ou se é inválida (vazia, longa demais, quadro desconhecido).
  Future<bool> adicionar(
    String texto,
    String quadroId, {
    DateTime? agora,
  }) async {
    final frase = FraseCriada.fromJson({
      'texto': texto,
      'quadroId': quadroId,
      'criadaEm': (agora ?? DateTime.now()).toIso8601String(),
    });
    if (frase == null) return false;
    final frases = await carregar();
    final chaveNova = chaveFraseCriada(frase.texto, frase.quadroId);
    if (frases.any((f) => chaveFraseCriada(f.texto, f.quadroId) == chaveNova)) {
      return false;
    }
    await _salvar([...frases, frase]);
    return true;
  }

  /// Remove a frase de mesmo texto (normalizado) e quadro. Devolve
  /// `true` se alguma saiu.
  Future<bool> remover(String texto, String quadroId) async {
    final frases = await carregar();
    final chaveAlvo = chaveFraseCriada(texto, quadroId);
    final restantes = [
      for (final frase in frases)
        if (chaveFraseCriada(frase.texto, frase.quadroId) != chaveAlvo) frase,
    ];
    if (restantes.length == frases.length) return false;
    await _salvar(restantes);
    return true;
  }

  /// Apaga todas as frases guardadas do aparelho.
  Future<void> limpar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(chave);
  }
}
