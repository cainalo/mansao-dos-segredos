/// Categorias do Stop criadas pela turma, guardadas no aparelho.
///
/// Espelha `frases_criadas.dart` (Complete a frase): quando um
/// jogador inventa uma categoria do Stop e ela entra numa partida,
/// quem hospeda (ou joga solo) guarda a categoria aqui, em
/// `SharedPreferences`, e ela volta a ser oferecida nas próximas
/// partidas para o anfitrião montar a lista misturando prontas e
/// da turma ([StopConfig.categoriasTurma]).
///
/// O modelo ([CategoriaTurmaGuardada]) é puro e serializável; o
/// [CategoriasTurmaStore] cuida de carregar, adicionar (com dedupe
/// por nome normalizado), remover e limpar. A validação do nome e
/// o id estável são os do motor ([sanitizarNomeCategoriaTurma],
/// [idCategoriaTurma]), para a categoria guardada entrar na partida
/// exatamente como foi criada.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../game/stop_engine.dart';

/// Uma categoria inventada pela turma e guardada no aparelho.
class CategoriaTurmaGuardada {
  const CategoriaTurmaGuardada({
    required this.nome,
    this.autorNome,
    required this.criadaEm,
  });

  /// Nome da categoria, como foi criado (aparado).
  final String nome;

  /// Quem inventou, quando conhecido (só para a tela mostrar).
  final String? autorNome;

  /// Quando a categoria foi criada/guardada.
  final DateTime criadaEm;

  /// Id estável na partida (`turma_...`), gerado do nome.
  String get id => idCategoriaTurma(nome);

  /// Categoria pronta para [StopConfig.categoriasTurma].
  /// [autorId] é o id do jogador nesta partida, se a tela quiser
  /// atribuir; o nome do autor guardado não vira id.
  StopCategoriaTurma toCategoriaTurma({String? autorId}) =>
      StopCategoriaTurma(id: id, nome: nome, autorId: autorId);

  Map<String, Object?> toJson() => {
    'nome': nome,
    if (autorNome != null) 'autorNome': autorNome,
    'criadaEm': criadaEm.toIso8601String(),
  };

  /// Lê de JSON; devolve `null` se o registro estiver incompleto ou
  /// inválido, para um dado velho nunca quebrar a leitura das
  /// demais categorias.
  static CategoriaTurmaGuardada? fromJson(Map<String, Object?> json) {
    final nome = json['nome'];
    if (nome is! String) return null;
    final limpo = sanitizarNomeCategoriaTurma(nome);
    if (limpo == null) return null;
    final autorNome = json['autorNome'];
    final criadaEm = DateTime.tryParse('${json['criadaEm'] ?? ''}');
    return CategoriaTurmaGuardada(
      nome: limpo,
      autorNome: autorNome is String && autorNome.trim().isNotEmpty
          ? autorNome.trim()
          : null,
      criadaEm: criadaEm ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CategoriaTurmaGuardada &&
      other.nome == nome &&
      other.autorNome == autorNome &&
      other.criadaEm == criadaEm;

  @override
  int get hashCode => Object.hash(nome, autorNome, criadaEm);
}

/// Chave de dedupe de uma categoria guardada: nome normalizado sem
/// espaços — "Desculpa esfarrapada" e "desculpa  ESFARRAPADA" são
/// a mesma categoria guardada.
String chaveCategoriaTurmaGuardada(String nome) =>
    normalizarRespostaStop(nome).replaceAll(' ', '');

/// Guarda local das categorias da turma, em `SharedPreferences`
/// sob uma chave própria.
class CategoriasTurmaStore {
  const CategoriasTurmaStore();

  /// Chave própria no `SharedPreferences`.
  static const String chave = 'turmora_stop_categorias_turma_v1';

  /// Teto de categorias guardadas; passando dele, as mais antigas
  /// saem.
  static const int limite = 100;

  /// Todas as categorias guardadas, da mais antiga para a mais
  /// nova. Registro corrompido é ignorado, nunca derruba a leitura.
  Future<List<CategoriaTurmaGuardada>> carregar() async {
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
    final categorias = <CategoriaTurmaGuardada>[];
    final chaves = <String>{};
    for (final item in decoded) {
      if (item is! Map) continue;
      final categoria = CategoriaTurmaGuardada.fromJson(
        item.cast<String, Object?>(),
      );
      if (categoria == null) continue;
      if (!chaves.add(chaveCategoriaTurmaGuardada(categoria.nome))) {
        continue;
      }
      categorias.add(categoria);
    }
    return categorias;
  }

  /// Categorias prontas para passar à configuração da partida
  /// (`StopConfig.categoriasTurma`), na ordem guardada.
  Future<List<StopCategoriaTurma>> carregarParaPartida() async => [
    for (final categoria in await carregar()) categoria.toCategoriaTurma(),
  ];

  Future<void> _salvar(List<CategoriaTurmaGuardada> categorias) async {
    final prefs = await SharedPreferences.getInstance();
    final cortadas = categorias.length > limite
        ? categorias.sublist(categorias.length - limite)
        : categorias;
    await prefs.setString(
      chave,
      jsonEncode([for (final categoria in cortadas) categoria.toJson()]),
    );
  }

  /// Guarda uma categoria criada pela turma. Devolve `true` se ela
  /// entrou; `false` se já existia (dedupe por nome normalizado) ou
  /// se o nome é inválido.
  Future<bool> adicionar(
    String nome, {
    String? autorNome,
    DateTime? agora,
  }) async {
    final categoria = CategoriaTurmaGuardada.fromJson({
      'nome': nome,
      'autorNome': autorNome,
      'criadaEm': (agora ?? DateTime.now()).toIso8601String(),
    });
    if (categoria == null) return false;
    final categorias = await carregar();
    final chaveNova = chaveCategoriaTurmaGuardada(categoria.nome);
    if (categorias.any(
      (c) => chaveCategoriaTurmaGuardada(c.nome) == chaveNova,
    )) {
      return false;
    }
    await _salvar([...categorias, categoria]);
    return true;
  }

  /// Guarda várias de uma vez (ex.: as aprovadas de uma partida).
  /// Devolve quantas entraram de fato (sem repetir as já guardadas).
  Future<int> adicionarTodas(
    Iterable<String> nomes, {
    String? autorNome,
    DateTime? agora,
  }) async {
    var entraram = 0;
    for (final nome in nomes) {
      if (await adicionar(nome, autorNome: autorNome, agora: agora)) {
        entraram++;
      }
    }
    return entraram;
  }

  /// Remove a categoria de mesmo nome (normalizado). Devolve `true`
  /// se alguma saiu.
  Future<bool> remover(String nome) async {
    final categorias = await carregar();
    final chaveAlvo = chaveCategoriaTurmaGuardada(nome);
    final restantes = [
      for (final categoria in categorias)
        if (chaveCategoriaTurmaGuardada(categoria.nome) != chaveAlvo) categoria,
    ];
    if (restantes.length == categorias.length) return false;
    await _salvar(restantes);
    return true;
  }

  /// Apaga todas as categorias guardadas do aparelho.
  Future<void> limpar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(chave);
  }
}
