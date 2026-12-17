import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/valedorn_story.dart';
import 'package:mansao_dos_segredos/ui/solo_classics_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Crônicas de Valedorn — narrativa', () {
    test('grafo íntegro: todo destino existe e o fim é alcançável', () {
      for (final node in valedornNodes.values) {
        for (final choice in node.choices) {
          expect(
            valedornNodes.containsKey(choice.next),
            isTrue,
            reason: '${choice.id} aponta para ${choice.next}',
          );
        }
        if (node.kind == ValedornNodeKind.combat) {
          expect(node.enemyIndex, inInclusiveRange(0, 3));
          expect(valedornNodes.containsKey(node.nextOnVictory), isTrue);
        }
      }
      // BFS ignorando travas: existe caminho do início ao fim.
      final seen = <String>{valedornStartNode};
      final queue = [valedornStartNode];
      while (queue.isNotEmpty) {
        final node = valedornNodes[queue.removeAt(0)]!;
        final nexts = [
          ...node.choices.map((c) => c.next),
          if (node.nextOnVictory != null) node.nextOnVictory!,
        ];
        for (final next in nexts) {
          if (seen.add(next)) queue.add(next);
        }
      }
      expect(seen, contains('fim'));
      expect(seen.length, valedornNodes.length);
    });

    test(
      'cinco capítulos, quatro combates e escolha duradoura por capítulo',
      () {
        final chapters = valedornNodes.values.map((n) => n.chapter).toSet();
        expect(chapters, {1, 2, 3, 4, 5});
        final combats = valedornNodes.values
            .where((n) => n.kind == ValedornNodeKind.combat)
            .toList();
        expect(combats.map((n) => n.chapter), [1, 2, 4, 5]);
        expect(combats.map((n) => n.enemyIndex), [0, 1, 2, 3]);
        for (var chapter = 1; chapter <= 5; chapter++) {
          final durable = valedornNodes.values
              .where((n) => n.chapter == chapter)
              .expand((n) => n.choices)
              .where((c) => c.flags.isNotEmpty);
          expect(durable, isNotEmpty, reason: 'capítulo $chapter');
        }
      },
    );

    test('escolhas geram aliados, virtudes e consequências lembradas', () {
      final state = ValedornStoryState();
      expect(state.choose('ajudar_mira'), isNotNull);
      expect(state.nodeId, 'c1_combate');
      expect(state.allies, contains('Mira Vell'));
      expect(state.compaixao, 1);
      expect(state.lastConsequence, contains('Mira'));
      // O texto do capítulo 2 reconhece a aliada.
      state.nodeId = 'c2_abertura';
      expect(
        valedornNodeText(state.node, state),
        contains('Mira caminha ao seu lado'),
      );
    });

    test('escolha bloqueada sem a flag não avança', () {
      final state = ValedornStoryState(nodeId: 'c4_abertura');
      expect(state.choose('pronunciar_nome'), isNull);
      expect(state.nodeId, 'c4_abertura');
      state.flags.add('nome_guardiao');
      expect(state.choose('pronunciar_nome'), isNotNull);
      expect(state.nodeId, 'c4_combate');
    });

    test('estado serializa e retoma com escolhas e virtudes', () {
      final state = ValedornStoryState();
      state.choose('seguir_sino');
      state.nodeId = 'c1_desfecho';
      state.choose('poupar_vess');
      final restored = ValedornStoryState.fromJson(
        jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>,
      );
      expect(restored.nodeId, 'c2_abertura');
      expect(restored.choices, ['seguir_sino', 'poupar_vess']);
      expect(restored.allies, contains('Vess'));
      expect(restored.coragem, 1);
      expect(restored.compaixao, 1);
      // Save corrompido cai no início, sem quebrar.
      expect(
        ValedornStoryState.fromJson({'nodeId': 'nada'}).nodeId,
        valedornStartNode,
      );
    });

    test('finais e classificação refletem o caminho', () {
      ValedornStoryState caminho(List<String> flags) =>
          ValedornStoryState(nodeId: 'fim', flags: flags.toSet())
            ..compaixao = 6
            ..coragem = 4
            ..astucia = 3;
      final sino = valedornEnding(
        caminho(['final_sino', 'mira_aliada', 'aliados_presentes']),
        heroClass: 'Batedor',
        level: 4,
        hpRatio: 0.8,
        potions: 2,
      );
      final cinzas = valedornEnding(
        caminho(['final_cinzas']),
        heroClass: 'Batedor',
        level: 4,
        hpRatio: 0.8,
        potions: 2,
      );
      final irmaos = valedornEnding(
        caminho(['final_irmaos', 'vess_poupado']),
        heroClass: 'Guardião',
        level: 5,
        hpRatio: 0.3,
        potions: 0,
      );
      expect(sino.title, isNot(cinzas.title));
      expect(irmaos.title, isNot(sino.title));
      expect(sino.paragraphs.join(), contains('Mira Vell'));
      expect(irmaos.paragraphs.join(), contains('Vess'));
      expect(sino.rank, startsWith('S'));
      // Mesmo caminho, chegar por um fio derruba a classificação.
      final fio = valedornEnding(
        caminho(['final_sino']),
        heroClass: 'Batedor',
        level: 4,
        hpRatio: 0.05,
        potions: 0,
      );
      expect(fio.rank, isNot(startsWith('S')));
    });

    test('progressão aparece na história: títulos por classe e nível', () {
      expect(
        valedornLevelTitle('Guardião', 1),
        isNot(valedornLevelTitle('Guardião', 5)),
      );
      expect(
        valedornLevelTitle('Arcanista', 99),
        valedornLevelTitle('Arcanista', 5),
      );
      expect(valedornGrowthLine('Batedor', 3), contains('Olhos do bosque'));
      expect(valedornCast.length, greaterThanOrEqualTo(5));
      expect(valedornCombatContexts.length, 4);
      for (final context in valedornCombatContexts) {
        expect(context.heavyWarning, contains('Defender'));
      }
    });
  });

  group('Crônicas de Valedorn — tela', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('classe, primeira decisão e combate contextualizado', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: SoloRpgScreen()));
      await tester.pumpAndSettle();
      expect(find.text('ESCOLHA SUA CLASSE'), findsOneWidget);
      expect(find.textContaining('cinco lugares'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Batedor'), 200);
      await tester.tap(find.text('Batedor'));
      await tester.pumpAndSettle();

      // Uma decisão por vez, com a cena do capítulo em destaque.
      expect(find.textContaining('CAPÍTULO 1 DE 5'), findsOneWidget);
      expect(find.text('O QUE VOCÊ FAZ?'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ajudar Mira a erguer a carroça'),
        200,
      );
      expect(find.textContaining('Mira'), findsWidgets);
      await tester.tap(find.text('Ajudar Mira a erguer a carroça'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Saqueador das Cinzas'), findsWidgets);
      await tester.scrollUntilVisible(find.text('Ataque'), 200);
      expect(find.text('Ataque'), findsOneWidget);
      expect(find.text('Especial'), findsOneWidget);
      expect(find.textContaining('Nível 1'), findsWidgets);
    });

    testWidgets('progresso salvo retoma no capítulo com as escolhas', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final story = ValedornStoryState()
        ..choose('ajudar_mira')
        ..nodeId = 'c3_abertura';
      SharedPreferences.setMockInitialValues({
        'turmora_classic_rpg': jsonEncode({
          'class': 'Guardião',
          'hp': 90,
          'energy': 4,
          'enemy': 64,
          'xp': 90,
          'gold': 20,
          'potions': 2,
          'story': story.toJson(),
        }),
      });

      await tester.pumpWidget(const MaterialApp(home: SoloRpgScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('CAPÍTULO 3 DE 5'), findsOneWidget);
      expect(find.textContaining('Pedra-Sino'), findsWidgets);
      expect(find.textContaining('Aliados: Mira Vell'), findsOneWidget);
      expect(find.text('O QUE VOCÊ FAZ?'), findsOneWidget);
    });
  });
}
