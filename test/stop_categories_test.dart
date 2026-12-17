import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/stop_categories.dart';

void main() {
  group('banco de categorias do Stop', () {
    test('contagens reais: categorias, temas e respostas', () {
      expect(stopCategorias, hasLength(41));
      final total = stopCategorias.fold<int>(
        0,
        (soma, c) => soma + c.respostas.length,
      );
      // ignore: avoid_print
      print('Stop: 41 categorias, $total respostas no banco');
      expect(total, greaterThanOrEqualTo(2240));

      int comTema(String tema) =>
          stopCategorias.where((c) => c.temas.contains(tema)).length;
      expect(comTema('classico'), 28);
      expect(comTema('familia'), 27);
      expect(comTema('criativa'), 13);
      expect(comTema('polemica'), 6);
    });

    test('ids únicos em snake_case sem acento, temas válidos', () {
      final ids = stopCategorias.map((c) => c.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      final snake = RegExp(r'^[a-z0-9]+(_[a-z0-9]+)*$');
      const temasValidos = {'classico', 'familia', 'criativa', 'polemica'};
      for (final categoria in stopCategorias) {
        expect(categoria.id, matches(snake), reason: categoria.id);
        expect(categoria.nome.trim(), isNotEmpty, reason: categoria.id);
        expect(categoria.temas, isNotEmpty, reason: categoria.id);
        expect(
          categoria.temas.difference(temasValidos),
          isEmpty,
          reason: categoria.id,
        );
        // Polêmica leve nunca entra no pool família.
        expect(
          categoria.temas.contains('familia') &&
              categoria.temas.contains('polemica'),
          isFalse,
          reason: categoria.id,
        );
      }
    });

    test('cada categoria tem 48+ respostas, sem duplicadas', () {
      for (final categoria in stopCategorias) {
        expect(
          categoria.respostas.length,
          greaterThanOrEqualTo(48),
          reason: categoria.id,
        );
        final normalizadas = categoria.respostas.map(stopNormalizar).toList();
        expect(
          normalizadas.toSet(),
          hasLength(normalizadas.length),
          reason: 'duplicada em ${categoria.id}',
        );
        for (final resposta in categoria.respostas) {
          expect(resposta.trim(), resposta, reason: categoria.id);
          expect(stopNormalizar(resposta), isNotEmpty, reason: resposta);
        }
      }
    });

    test('cobertura: toda letra normal aparece em 39+ categorias', () {
      final cobertura = <String, int>{};
      for (final letra in stopLetrasNormais) {
        cobertura[letra] = stopCategorias
            .where(
              (c) => c.respostas.any(
                (r) => stopNormalizar(r).startsWith(letra.toLowerCase()),
              ),
            )
            .length;
      }
      final media = cobertura.values.reduce((a, b) => a + b) / cobertura.length;
      // ignore: avoid_print
      print('Cobertura por letra normal: $cobertura (média $media)');
      for (final entrada in cobertura.entries) {
        expect(
          entrada.value,
          greaterThanOrEqualTo(39),
          reason: 'letra ${entrada.key}',
        );
      }
      expect(media, greaterThan(40));
    });

    test('clássicas cobrem quase toda letra normal (18 de 19 ou mais)', () {
      for (final categoria in stopCategorias.where(
        (c) => c.temas.contains('classico'),
      )) {
        final cobertas = stopLetrasNormais
            .where(
              (letra) => categoria.respostas.any(
                (r) => stopNormalizar(r).startsWith(letra.toLowerCase()),
              ),
            )
            .length;
        expect(cobertas, greaterThanOrEqualTo(18), reason: categoria.id);
      }
    });

    test('letras normais e difíceis não se sobrepõem', () {
      expect(stopLetrasNormais, hasLength(19));
      expect(stopLetrasNormais.toSet(), hasLength(19));
      expect(
        stopLetrasNormais.toSet().intersection(stopLetrasDificeis.toSet()),
        isEmpty,
      );
      expect(
        stopLetrasDificeis,
        containsAll(['H', 'K', 'Q', 'W', 'X', 'Y', 'Z']),
      );
      for (final letra in [...stopLetrasNormais, ...stopLetrasDificeis]) {
        expect(letra, matches(RegExp(r'^[A-Z]$')));
      }
    });
  });

  group('stopCategoriasDoTema', () {
    test('pools conforme o contrato documentado', () {
      final classico = stopCategoriasDoTema('classico');
      expect(classico, hasLength(35));
      expect(classico.any((c) => c.temas.contains('polemica')), isFalse);

      final familia = stopCategoriasDoTema('familia');
      expect(familia, hasLength(27));
      expect(familia.every((c) => c.temas.contains('familia')), isTrue);
      expect(familia.any((c) => c.temas.contains('polemica')), isFalse);

      final polemica = stopCategoriasDoTema('polemica');
      expect(polemica, hasLength(stopCategorias.length));
      expect(polemica.where((c) => c.temas.contains('polemica')), hasLength(6));

      final criativa = stopCategoriasDoTema('criativa');
      expect(criativa, hasLength(13));
      expect(criativa.every((c) => c.temas.contains('criativa')), isTrue);
    });

    test('aceita caixa/acento e tema desconhecido devolve vazio', () {
      expect(stopCategoriasDoTema('Clássico'), hasLength(35));
      expect(stopCategoriasDoTema('POLÊMICA'), hasLength(41));
      expect(stopCategoriasDoTema('inexistente'), isEmpty);
      expect(stopCategoriasDoTema(''), isEmpty);
    });
  });

  group('stopNormalizar e stopRespostasPara', () {
    test('normalização tira acento, caixa e pontuação', () {
      expect(stopNormalizar('Árvore'), 'arvore');
      expect(stopNormalizar('ÇÃÕ'), 'cao');
      expect(stopNormalizar('  Pão   de  Queijo! '), 'pao de queijo');
      expect(stopNormalizar('E.T.'), 'et');
      expect(stopNormalizar('Úrsula'), 'ursula');
      expect(stopNormalizar(''), '');
    });

    test('só devolve respostas com a inicial certa', () {
      for (final categoria in stopCategorias) {
        for (final letra in [...stopLetrasNormais, ...stopLetrasDificeis]) {
          for (final resposta in stopRespostasPara(categoria.id, letra)) {
            expect(
              stopNormalizar(resposta).startsWith(letra.toLowerCase()),
              isTrue,
              reason: '${categoria.id}/$letra: $resposta',
            );
          }
        }
      }
    });

    test('inicial com acento/caixa equivale à letra normalizada', () {
      expect(stopRespostasPara('fruta', 'Á'), stopRespostasPara('fruta', 'a'));
      expect(stopRespostasPara('fruta', 'a'), contains('abacaxi'));
      expect(stopRespostasPara('nome_de_pessoa', 'H'), contains('Helena'));
      expect(
        stopRespostasPara('desculpa_para_faltar', 'b'),
        contains('Bateu o carro'),
      );
    });

    test('categoria ou letra inválida devolve vazio', () {
      expect(stopRespostasPara('nao_existe', 'A'), isEmpty);
      expect(stopRespostasPara('fruta', ''), isEmpty);
      expect(stopRespostasPara('fruta', '1'), isEmpty);
    });
  });
}
