import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/stop_categorias_turma.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const store = CategoriasTurmaStore();
  final agora = DateTime(2026, 12, 17, 20);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('guardar, listar e converter para a partida', () async {
    expect(await store.carregar(), isEmpty);
    expect(
      await store.adicionar(
        '  Desculpa   esfarrapada ',
        autorNome: 'Beto',
        agora: agora,
      ),
      isTrue,
    );
    expect(await store.adicionar('Superpoder inútil', agora: agora), isTrue);
    final guardadas = await store.carregar();
    expect(guardadas.map((c) => c.nome), [
      'Desculpa esfarrapada',
      'Superpoder inútil',
    ]);
    expect(guardadas.first.autorNome, 'Beto');
    expect(guardadas.first.id, 'turma_desculpa_esfarrapada');
    final paraPartida = await store.carregarParaPartida();
    expect(paraPartida.map((c) => c.id), [
      'turma_desculpa_esfarrapada',
      'turma_superpoder_inutil',
    ]);
  });

  test('dedupe por nome normalizado e nome inválido não guarda', () async {
    expect(await store.adicionar('Desculpa esfarrapada'), isTrue);
    expect(await store.adicionar('desculpa  ESFARRAPADA'), isFalse);
    expect(await store.adicionar('x'), isFalse);
    expect(await store.adicionar('   '), isFalse);
    expect(await store.adicionar('12345'), isFalse);
    expect((await store.carregar()).length, 1);
    // adicionarTodas conta só as novas.
    expect(
      await store.adicionarTodas([
        'Desculpa esfarrapada',
        'Nome de banda',
        'nome de BANDA',
      ]),
      1,
    );
    expect((await store.carregar()).length, 2);
  });

  test('remover por nome normalizado e limpar', () async {
    await store.adicionar('Uma inventada');
    await store.adicionar('Outra inventada');
    expect(await store.remover('UMA inventada'), isTrue);
    expect(await store.remover('não existe aqui'), isFalse);
    expect((await store.carregar()).single.nome, 'Outra inventada');
    await store.limpar();
    expect(await store.carregar(), isEmpty);
  });

  test('teto guarda as mais novas; registro corrompido é ignorado', () async {
    for (var i = 0; i < CategoriasTurmaStore.limite + 5; i++) {
      await store.adicionar('Categoria inventada $i', agora: agora);
    }
    final guardadas = await store.carregar();
    expect(guardadas.length, CategoriasTurmaStore.limite);
    expect(guardadas.first.nome, 'Categoria inventada 5');

    SharedPreferences.setMockInitialValues({
      CategoriasTurmaStore.chave: jsonEncode([
        {'nome': 'Válida da turma', 'criadaEm': '2026-12-17T20:00:00'},
        {'nome': ''},
        'lixo',
        {'semNome': true},
        {'nome': 'válida DA TURMA'},
      ]),
    });
    final lidas = await store.carregar();
    expect(lidas.single.nome, 'Válida da turma');

    SharedPreferences.setMockInitialValues({
      CategoriasTurmaStore.chave: 'não é json',
    });
    expect(await store.carregar(), isEmpty);
  });
}
