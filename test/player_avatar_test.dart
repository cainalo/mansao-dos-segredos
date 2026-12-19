import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/ui/player_avatar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('catálogo de personalização', () {
    test('pelo menos 12 personagens e 8 cores, ids únicos', () {
      expect(playerAvatarOptions.length, greaterThanOrEqualTo(12));
      expect(playerColorOptions.length, greaterThanOrEqualTo(8));
      expect(
        playerAvatarOptions.map((option) => option.id).toSet().length,
        playerAvatarOptions.length,
      );
      expect(
        playerColorOptions.map((option) => option.id).toSet().length,
        playerColorOptions.length,
      );
      for (final option in [...playerAvatarOptions]) {
        expect(option.name, isNotEmpty);
      }
    });

    test('padrões existem no catálogo', () {
      expect(
        playerAvatarOptions.any((option) => option.id == defaultAvatarId),
        isTrue,
      );
      expect(
        playerColorOptions.any((option) => option.id == defaultCorId),
        isTrue,
      );
    });

    test('ids desconhecidos ou vazios caem no padrão', () {
      expect(normalizeAvatarId('coruja'), 'coruja');
      expect(normalizeAvatarId(' CORUJA '), 'coruja');
      expect(normalizeAvatarId('dragao'), defaultAvatarId);
      expect(normalizeAvatarId(''), defaultAvatarId);
      expect(normalizeAvatarId(null), defaultAvatarId);
      expect(normalizeCorId('roxo'), 'roxo');
      expect(normalizeCorId('dourado'), defaultCorId);
      expect(normalizeCorId(null), defaultCorId);
      expect(corDoJogador('inexistente'), corDoJogador(defaultCorId));
    });
  });

  group('persistência do perfil', () {
    test('salva e carrega nome, avatar e cor', () async {
      SharedPreferences.setMockInitialValues({});
      const profile = PlayerProfile(
        nome: 'Cainã',
        avatarId: 'mago',
        corId: 'roxo',
      );
      await profile.save();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('turmora_perfil_nome'), 'Cainã');
      expect(prefs.getString('turmora_perfil_avatar'), 'mago');
      expect(prefs.getString('turmora_perfil_cor'), 'roxo');

      expect(await PlayerProfile.load(), profile);
    });

    test('sem nada salvo, padrões; nome antigo é aproveitado', () async {
      SharedPreferences.setMockInitialValues({'mp_nome': 'Ana'});
      final profile = await PlayerProfile.load();
      expect(profile.nome, 'Ana');
      expect(profile.avatarId, defaultAvatarId);
      expect(profile.corId, defaultCorId);
    });

    test('perfil salvo com id desconhecido volta normalizado', () async {
      SharedPreferences.setMockInitialValues({
        'turmora_perfil_nome': 'Beto',
        'turmora_perfil_avatar': 'dragao',
        'turmora_perfil_cor': 'dourado',
      });
      final profile = await PlayerProfile.load();
      expect(profile.avatarId, defaultAvatarId);
      expect(profile.corId, defaultCorId);
    });
  });

  testWidgets('todos os personagens desenham sem erro', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final avatar in playerAvatarOptions)
                for (final cor in playerColorOptions.take(2))
                  PlayerAvatar(avatarId: avatar.id, corId: cor.id, size: 64),
              // Ids desconhecidos também desenham (padrão).
              const PlayerAvatar(avatarId: '???', corId: '', size: 64),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(PlayerAvatar), findsNWidgets(playerAvatarOptions.length * 2 + 1));
  });

  testWidgets('seletor mostra prévia, grade e cores', (tester) async {
    SharedPreferences.setMockInitialValues({});
    PlayerProfile? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlayerProfilePicker(
              initial: const PlayerProfile(nome: 'Ana'),
              onChanged: (profile) => chosen = profile,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Personagem'), findsOneWidget);
    expect(find.text('Cor'), findsOneWidget);
    expect(find.text('Coruja'), findsWidgets);

    await tester.tap(find.text('Coruja').last);
    await tester.pump();
    expect(chosen?.avatarId, 'coruja');

    // A escolha já ficou salva para a próxima partida.
    final saved = await PlayerProfile.load();
    expect(saved.avatarId, 'coruja');
  });
}
