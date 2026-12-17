import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/party_game_screens.dart';

Map<String, Object?> _votingView() => {
  'gameId': 'cidade-dorme',
  'phase': 'voting',
  'role': 'cidadao',
  'description': 'Discuta durante o dia e participe das votações.',
  'allies': const [],
  'inbox': const [],
  'canVote': true,
  'hasVoted': false,
  'voteSubmittedCount': 0,
  'voteEligibleCount': 4,
  'requiredVotesToExpel': 1,
  'voteTargets': [
    {'id': 'p2', 'name': 'Bia'},
    {'id': 'p3', 'name': 'Caio'},
  ],
  'public': {
    'night': 1,
    'phase': 'voting',
    'log': const [],
    'players': [
      {'id': 'p1', 'name': 'Ana', 'alive': true},
      {'id': 'p2', 'name': 'Bia', 'alive': true},
      {'id': 'p3', 'name': 'Caio', 'alive': true},
      {'id': 'p4', 'name': 'Davi', 'alive': true},
    ],
  },
};

void main() {
  testWidgets('voto exige confirmação e oferece abstenção', (tester) async {
    final actions = <Map<String, Object?>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CidadeDormeView(view: _votingView(), onAction: actions.add),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Abster-se'), findsOneWidget);
    await tester.ensureVisible(find.text('Votar para eliminar').first);
    await tester.tap(find.text('Votar para eliminar').first);
    await tester.pump();
    // Um toque só seleciona; nada foi enviado ainda.
    expect(actions, isEmpty);
    await tester.ensureVisible(find.textContaining('Confirmar: votar em Bia'));
    await tester.tap(find.textContaining('Confirmar: votar em Bia'));
    await tester.pump();
    expect(actions, [
      {'kind': 'voto', 'targetId': 'p2'},
    ]);
  });

  testWidgets('papel secreto pode ser escondido', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CidadeDormeView(view: _votingView(), onAction: (_) {}),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Cidadão'), findsOneWidget);
    await tester.tap(find.byTooltip('Esconder meu papel'));
    await tester.pump();
    expect(find.text('Papel escondido'), findsOneWidget);
    expect(find.text('Cidadão'), findsNothing);
  });
}
