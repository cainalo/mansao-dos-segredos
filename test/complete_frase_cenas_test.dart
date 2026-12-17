import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';
import 'package:mansao_dos_segredos/multiplayer/complete_frase_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';

/// Feedback do Cainã no aparelho (2026-12-17): as cenas de explicação
/// sumiam sozinhas sem dar tempo de ler, e na primeira rodada do modo
/// clássico a tela não rolava nem aceitava toque para responder.
void main() {
  testWidgets('cenas explicativas só avançam no toque e a primeira rodada do '
      'solo clássico aceita digitar e enviar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = SoloSession(
      humanName: 'Cainã',
      humanAvatarId: 'raposa',
      humanCorId: 'amarelo',
      config: const SoloConfig(
        fraseConfig: FraseConfig(modo: FraseConfig.modoClassico),
        botCount: 5,
      ),
      random: Random(42),
    );
    final now = DateTime(2026, 12, 17, 13);
    session.start(now);
    final actions = <Map<String, Object?>>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompleteFraseView(
            view: session.view(now),
            isHost: true,
            onAction: actions.add,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Cena de abertura do apresentador: tempo passando não avança.
    expect(find.text('Continuar'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    expect(
      find.text('Continuar'),
      findsOneWidget,
      reason: 'a cena de abertura não pode sair sozinha',
    );
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    // Cena que explica o quadro da rodada: idem, só no toque.
    expect(find.text('Entendi, vamos lá'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    expect(
      find.text('Entendi, vamos lá'),
      findsOneWidget,
      reason: 'a explicação do quadro não pode sair sozinha',
    );
    await tester.tap(find.text('Entendi, vamos lá'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    // Primeira rodada: campo alcançável (rolando se precisar),
    // digitar e enviar funciona.
    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    await tester.ensureVisible(field);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(field, 'com a turma inteira rindo junto');
    await tester.pump(const Duration(milliseconds: 300));
    final send = find.text('Enviar resposta');
    await tester.ensureVisible(send);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(send);
    await tester.pump(const Duration(milliseconds: 300));

    // As cenas avisaram abertura/fechamento para pausar o relógio, e
    // a resposta foi enviada uma única vez.
    final kinds = [for (final action in actions) action['kind']];
    expect(kinds, contains('cena_aberta'));
    expect(kinds.lastIndexOf('cena_fechada'), greaterThan(0));
    final respostas = actions.where((a) => a['kind'] == 'resposta').toList();
    expect(respostas, hasLength(1));
    expect(respostas.single['texto'], 'com a turma inteira rindo junto');
  });

  test('solo: relógio e bots esperam a cena explicativa fechar', () {
    final session = SoloSession(
      humanName: 'Cainã',
      humanAvatarId: 'raposa',
      humanCorId: 'amarelo',
      config: const SoloConfig(
        fraseConfig: FraseConfig(modo: FraseConfig.modoClassico),
        botCount: 5,
      ),
      random: Random(42),
    );
    final t0 = DateTime(2026, 12, 17, 13);
    session.start(t0);
    final tempoDaFase = session.view(t0)['tempoDaFase'] as int;
    expect(session.view(t0)['segundosRestantes'], tempoDaFase);

    // Cena de abertura aberta: dez minutos de leitura não comem
    // nenhum segundo da escrita, e nenhum bot responde antes.
    expect(session.humanAction({'kind': 'cena_aberta'}, t0), isNull);
    final depoisDaLeitura = t0.add(const Duration(minutes: 10));
    session.step(depoisDaLeitura);
    final viewPausada = session.view(depoisDaLeitura);
    expect(viewPausada['fase'], 'escrita');
    expect(viewPausada['relogioPausado'], isTrue);
    expect(
      viewPausada['segundosRestantes'],
      tempoDaFase,
      reason: 'o tempo da fase não pode diminuir com a cena aberta',
    );
    expect(viewPausada['quantosResponderam'], 0);

    // Toque para avançar: o relógio volta a correr do mesmo ponto.
    expect(
      session.humanAction({'kind': 'cena_fechada'}, depoisDaLeitura),
      isNull,
    );
    final doisSegundosDepois = depoisDaLeitura.add(const Duration(seconds: 2));
    session.step(doisSegundosDepois);
    final viewCorrendo = session.view(doisSegundosDepois);
    expect(viewCorrendo['relogioPausado'], isFalse);
    expect(viewCorrendo['segundosRestantes'], tempoDaFase - 2);

    // E os bots agem normalmente depois da retomada.
    var now = doisSegundosDepois;
    var guard = 0;
    while (session.view(now)['quantosResponderam'] == 0 && guard++ < 120) {
      now = now.add(const Duration(seconds: 1));
      session.step(now);
    }
    expect(session.view(now)['quantosResponderam'], greaterThan(0));
  });

  test('sala: relógio só retoma quando o último leitor avança', () {
    var agora = DateTime(2026, 12, 17, 20);
    final adapter = CompleteFraseAdapter(
      config: const FraseConfig(
        rounds: 1,
        writeSeconds: 60,
        voteSeconds: 30,
        resultsSeconds: 15,
      ),
      random: Random(3),
      clock: () => agora,
    );
    final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
    for (final nome in ['Ana', 'Beto']) {
      final player = room.join(name: nome, code: 'ABCD').player!;
      room.setReady(player.id, true);
    }
    expect(room.start(room.host.id).ok, isTrue);
    expect(adapter.viewFor(room.host.id)['segundosRestantes'], 60);

    // Dois jogadores lendo a explicação: tempo congelado.
    final ana = room.players[1];
    expect(room.act(room.host.id, {'kind': 'cena_aberta'}).ok, isTrue);
    expect(room.act(ana.id, {'kind': 'cena_aberta'}).ok, isTrue);
    agora = agora.add(const Duration(minutes: 10));
    expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
    expect(adapter.viewFor(room.host.id)['relogioPausado'], isTrue);
    expect(adapter.viewFor(room.host.id)['segundosRestantes'], 60);

    // Um avançou, o outro ainda lê: continua pausado.
    expect(room.act(room.host.id, {'kind': 'cena_fechada'}).ok, isTrue);
    agora = agora.add(const Duration(minutes: 5));
    expect(adapter.viewFor(room.host.id)['segundosRestantes'], 60);

    // Último toque: o relógio volta a correr de onde parou.
    expect(room.act(ana.id, {'kind': 'cena_fechada'}).ok, isTrue);
    agora = agora.add(const Duration(seconds: 5));
    expect(adapter.viewFor(room.host.id)['relogioPausado'], isFalse);
    expect(adapter.viewFor(room.host.id)['segundosRestantes'], 55);
    adapter.dispose();
  });
}
