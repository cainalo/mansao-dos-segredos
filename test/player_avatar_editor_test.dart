import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/ui/player_avatar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AvatarStyle encode/decode', () {
    test('roundtrip preserva todos os campos', () {
      const estilo = AvatarStyle(
        acessorioId: 'coroa',
        expressaoId: 'apaixonado',
        poseId: 'pulando',
        fundoId: 'raios',
        molduraId: 'anel-ouro',
        animacaoId: 'comemoracao',
        peleId: '5',
        cabeloId: 'ruivo',
        roupaId: 'verde',
      );
      expect(
        estilo.encode(),
        'v2|ac=coroa|ex=apaixonado|po=pulando|fu=raios|mo=anel-ouro'
        '|an=comemoracao|pe=5|ca=ruivo|ro=verde',
      );
      expect(AvatarStyle.decode(estilo.encode()), estilo);
      expect(
        AvatarStyle.decode(AvatarStyle.padrao.encode()),
        AvatarStyle.padrao,
      );
    });

    test('lixo, vazio e versão futura caem nos padrões sem lançar', () {
      expect(AvatarStyle.decode(null), AvatarStyle.padrao);
      expect(AvatarStyle.decode(''), AvatarStyle.padrao);
      expect(AvatarStyle.decode('   '), AvatarStyle.padrao);
      expect(AvatarStyle.decode('lixo qualquer'), AvatarStyle.padrao);
      expect(AvatarStyle.decode('|||||'), AvatarStyle.padrao);
      expect(
        AvatarStyle.decode('v99|ac=coroa|zz=1'),
        const AvatarStyle(acessorioId: 'coroa'),
      );
      // Id fora do catálogo cai no padrão só naquele campo.
      expect(
        AvatarStyle.decode('v2|ac=capacete|fu=raios|pe=42'),
        const AvatarStyle(fundoId: 'raios'),
      );
      // Sem versão e com espaços/caixa alta também lê.
      expect(
        AvatarStyle.decode(' AC = Bone | fu = palco '),
        const AvatarStyle(acessorioId: 'bone', fundoId: 'palco'),
      );
    });

    test('copyWith normaliza e igualdade/hash funcionam', () {
      final estilo = AvatarStyle.padrao.copyWith(acessorioId: ' COROA ');
      expect(estilo.acessorioId, 'coroa');
      expect(estilo, const AvatarStyle(acessorioId: 'coroa'));
      expect(estilo.hashCode, const AvatarStyle(acessorioId: 'coroa').hashCode);
      expect(
        AvatarStyle.padrao.copyWith(fundoId: 'inexistente'),
        AvatarStyle.padrao,
      );
    });

    test('aleatorio sempre gera ids válidos do catálogo', () {
      for (var seed = 0; seed < 200; seed++) {
        final estilo = AvatarStyle.aleatorio(math.Random(seed));
        expect(acessorioOptions.any((o) => o.id == estilo.acessorioId), isTrue);
        expect(expressaoOptions.any((o) => o.id == estilo.expressaoId), isTrue);
        expect(poseOptions.any((o) => o.id == estilo.poseId), isTrue);
        expect(fundoOptions.any((o) => o.id == estilo.fundoId), isTrue);
        expect(molduraOptions.any((o) => o.id == estilo.molduraId), isTrue);
        expect(animacaoOptions.any((o) => o.id == estilo.animacaoId), isTrue);
        expect(peleOptions.any((o) => o.id == estilo.peleId), isTrue);
        expect(cabeloOptions.any((o) => o.id == estilo.cabeloId), isTrue);
        expect(roupaOptions.any((o) => o.id == estilo.roupaId), isTrue);
        expect(AvatarStyle.decode(estilo.encode()), estilo);
      }
    });
  });

  group('catálogos', () {
    test('tamanhos mínimos, ids únicos e nomes pt-BR', () {
      final catalogos = <String, List<PlayerAvatarOption>>{
        'personagens': playerAvatarOptions,
        'acessórios': acessorioOptions,
        'expressões': expressaoOptions,
        'poses': poseOptions,
        'fundos': fundoOptions,
        'molduras': molduraOptions,
        'animações': animacaoOptions,
      };
      expect(playerAvatarOptions.length, greaterThanOrEqualTo(24));
      expect(acessorioOptions.length, greaterThanOrEqualTo(13));
      expect(expressaoOptions.length, greaterThanOrEqualTo(6));
      expect(poseOptions.length, greaterThanOrEqualTo(5));
      expect(fundoOptions.length, greaterThanOrEqualTo(8));
      expect(molduraOptions.length, greaterThanOrEqualTo(7));
      expect(animacaoOptions.length, greaterThanOrEqualTo(6));
      expect(playerColorOptions.length, greaterThanOrEqualTo(16));
      expect(peleOptions.length, greaterThanOrEqualTo(6));
      expect(cabeloOptions.length, greaterThanOrEqualTo(8));
      expect(roupaOptions.length, greaterThanOrEqualTo(9));
      for (final entry in catalogos.entries) {
        expect(
          entry.value.map((o) => o.id).toSet().length,
          entry.value.length,
          reason: 'ids duplicados em ${entry.key}',
        );
        for (final option in entry.value) {
          expect(option.name, isNotEmpty, reason: '${entry.key}/${option.id}');
        }
      }
      for (final options in [playerColorOptions, peleOptions, cabeloOptions]) {
        expect(options.map((o) => o.id).toSet().length, options.length);
      }
    });

    test('ids antigos de personagem e cor continuam existindo', () {
      for (final id in const [
        'raposa',
        'coruja',
        'gato',
        'panda',
        'sapo',
        'robo',
        'astronauta',
        'pirata',
        'mago',
        'chef',
        'fantasma',
        'estrela',
      ]) {
        expect(playerAvatarOptions.any((o) => o.id == id), isTrue, reason: id);
      }
      for (final id in const [
        'amarelo',
        'coral',
        'rosa',
        'roxo',
        'azul',
        'turquesa',
        'verde',
        'laranja',
        'vermelho',
      ]) {
        expect(playerColorOptions.any((o) => o.id == id), isTrue, reason: id);
      }
      // Novos personagens pedidos.
      for (final id in const [
        'cachorro',
        'coelho',
        'urso',
        'pinguim',
        'leao',
        'tartaruga',
        'polvo',
        'dinossauro',
        'unicornio',
        'humano',
        'humana',
      ]) {
        expect(playerAvatarOptions.any((o) => o.id == id), isTrue, reason: id);
      }
    });
  });

  group('persistência', () {
    test('perfil com estilo salva e carrega', () async {
      SharedPreferences.setMockInitialValues({});
      const profile = PlayerProfile(
        nome: 'Cainã',
        avatarId: 'humana',
        corId: 'magenta',
        estilo: AvatarStyle(
          acessorioId: 'flor',
          fundoId: 'palco',
          molduraId: 'escudo',
          animacaoId: 'aceno',
          peleId: '4',
          cabeloId: 'preto',
          roupaId: 'coral',
        ),
      );
      await profile.save();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('turmora_perfil_estilo'), profile.estilo.encode());
      expect(await PlayerProfile.load(), profile);
    });

    test('perfis salvos: salvar, listar, substituir, apagar e teto', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await PlayerProfile.loadSalvos(), isEmpty);

      await PlayerProfile.salvarSalvo(
        const PlayerProfile(nome: 'Ana', avatarId: 'coruja', corId: 'roxo'),
      );
      var salvos = await PlayerProfile.salvarSalvo(
        const PlayerProfile(
          nome: 'Beto',
          avatarId: 'pinguim',
          corId: 'azul',
          estilo: AvatarStyle(acessorioId: 'cachecol'),
        ),
      );
      expect(salvos.map((p) => p.nome), ['Beto', 'Ana']);
      expect(salvos.first.estilo.acessorioId, 'cachecol');

      // Mesmo nome substitui e volta para a frente, sem duplicar.
      salvos = await PlayerProfile.salvarSalvo(
        const PlayerProfile(nome: 'ana', avatarId: 'gato', corId: 'verde'),
      );
      expect(salvos.length, 2);
      expect(salvos.first.avatarId, 'gato');

      salvos = await PlayerProfile.apagarSalvo('Beto');
      expect(salvos.map((p) => p.nome), ['ana']);
      expect((await PlayerProfile.loadSalvos()).length, 1);

      // Teto de 8: os mais antigos saem.
      SharedPreferences.setMockInitialValues({});
      for (var i = 0; i < 10; i++) {
        salvos = await PlayerProfile.salvarSalvo(
          PlayerProfile(nome: 'Perfil $i'),
        );
      }
      expect(salvos.length, PlayerProfile.maxPerfisSalvos);
      expect(salvos.first.nome, 'Perfil 9');
      expect(salvos.any((p) => p.nome == 'Perfil 0'), isFalse);
      expect(salvos.any((p) => p.nome == 'Perfil 1'), isFalse);
    });

    test('salvos com JSON quebrado voltam vazios', () async {
      SharedPreferences.setMockInitialValues({
        'turmora_perfis_salvos': 'não é json',
      });
      expect(await PlayerProfile.loadSalvos(), isEmpty);
      SharedPreferences.setMockInitialValues({
        'turmora_perfis_salvos': '[{"nome":"Ana","avatarId":"dragao2"}]',
      });
      final salvos = await PlayerProfile.loadSalvos();
      expect(salvos.single.nome, 'Ana');
      expect(salvos.single.avatarId, defaultAvatarId);
    });
  });

  group('renderização', () {
    testWidgets('toda moldura × fundo, acessório e personagem desenha', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                children: [
                  for (final moldura in molduraOptions)
                    for (final fundo in fundoOptions)
                      PlayerAvatar(
                        avatarId: 'raposa',
                        corId: 'azul',
                        size: 48,
                        animado: false,
                        estilo: AvatarStyle(
                          molduraId: moldura.id,
                          fundoId: fundo.id,
                        ),
                      ),
                  for (final acessorio in acessorioOptions)
                    for (final size in const [32.0, 48.0, 104.0])
                      PlayerAvatar(
                        avatarId: 'humana',
                        corId: 'coral',
                        size: size,
                        animado: false,
                        estilo: AvatarStyle(acessorioId: acessorio.id),
                      ),
                  for (final avatar in playerAvatarOptions)
                    for (final expressao in expressaoOptions)
                      PlayerAvatar(
                        avatarId: avatar.id,
                        corId: 'roxo',
                        size: 64,
                        animado: false,
                        estilo: AvatarStyle(
                          expressaoId: expressao.id,
                          poseId: 'pulando',
                          acessorioId: 'oculos',
                          fundoId: 'estrelas',
                          molduraId: 'hexagono',
                        ),
                      ),
                  for (final pose in poseOptions)
                    PlayerAvatar(
                      avatarId: 'dragaozinho',
                      corId: 'verde',
                      size: 104,
                      animado: false,
                      estilo: AvatarStyle(poseId: pose.id),
                    ),
                  // Estilo com ids inválidos também desenha (padrões).
                  const PlayerAvatar(
                    avatarId: '???',
                    corId: '',
                    size: 48,
                    animado: false,
                    estilo: AvatarStyle(
                      acessorioId: 'x',
                      fundoId: 'y',
                      molduraId: 'z',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'animação roda, respeita tamanho/disableAnimations e não vaza',
      (tester) async {
        for (final animacao in animacaoOptions.skip(1)) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: PlayerAvatar(
                  avatarId: 'estrela',
                  corId: 'amarelo',
                  size: 104,
                  estilo: AvatarStyle(animacaoId: animacao.id),
                ),
              ),
            ),
          );
          expect(
            find.descendant(
              of: find.byType(PlayerAvatar),
              matching: find.byType(AnimatedBuilder),
            ),
            findsOneWidget,
            reason: animacao.id,
          );
          await tester.pump(const Duration(milliseconds: 350));
          expect(tester.takeException(), isNull);
          // Remover da árvore dispõe o ticker: nada continua agendado.
          await tester.pumpWidget(const MaterialApp(home: SizedBox()));
          await tester.pump(const Duration(seconds: 2));
          expect(tester.takeException(), isNull);
        }

        // Pequeno (<40) não anima no automático; animado:false nunca anima.
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: PlayerAvatar(
                avatarId: 'estrela',
                corId: 'amarelo',
                size: 32,
                estilo: AvatarStyle(animacaoId: 'pulo'),
              ),
            ),
          ),
        );
        expect(
          find.descendant(
            of: find.byType(PlayerAvatar),
            matching: find.byType(AnimatedBuilder),
          ),
          findsNothing,
        );

        // disableAnimations desliga mesmo forçando animado:true.
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: PlayerAvatar(
                  avatarId: 'estrela',
                  corId: 'amarelo',
                  size: 104,
                  animado: true,
                  estilo: AvatarStyle(animacaoId: 'pulo'),
                ),
              ),
            ),
          ),
        );
        expect(
          find.descendant(
            of: find.byType(PlayerAvatar),
            matching: find.byType(AnimatedBuilder),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('editor', () {
    Future<PlayerProfile?> pumpEditor(
      WidgetTester tester, {
      PlayerProfile initial = const PlayerProfile(nome: 'Ana'),
      required void Function(PlayerProfile) onChanged,
    }) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlayerProfilePicker(
                initial: initial,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return null;
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      final finder = find.text(text).last;
      await tester.ensureVisible(finder);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(finder);
      await tester.pump(const Duration(milliseconds: 350));
    }

    testWidgets('troca acessório, fundo e moldura pelas abas', (tester) async {
      PlayerProfile? chosen;
      await pumpEditor(tester, onChanged: (p) => chosen = p);

      await tapText(tester, 'Acessório');
      await tapText(tester, 'Coroa');
      expect(chosen?.estilo.acessorioId, 'coroa');

      await tapText(tester, 'Fundo');
      await tapText(tester, 'Raios');
      expect(chosen?.estilo.fundoId, 'raios');
      expect(chosen?.estilo.acessorioId, 'coroa');

      await tapText(tester, 'Moldura');
      await tapText(tester, 'Escudo');
      expect(chosen?.estilo.molduraId, 'escudo');

      await tapText(tester, 'Animação');
      await tapText(tester, 'Pulo');
      expect(chosen?.estilo.animacaoId, 'pulo');

      // Tudo já salvo para a próxima partida.
      final saved = await PlayerProfile.load();
      expect(saved.estilo, chosen?.estilo);
      expect(tester.takeException(), isNull);
    });

    testWidgets('aleatoriza e desfaz volta ao estado anterior', (tester) async {
      PlayerProfile? chosen;
      const initial = PlayerProfile(nome: 'Ana');
      await pumpEditor(tester, initial: initial, onChanged: (p) => chosen = p);

      // Desfazer (ícone com tooltip) começa desabilitado.
      final desfazer = find.descendant(
        of: find.byTooltip('Desfazer'),
        matching: find.byType(OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(desfazer).onPressed, isNull);

      await tapText(tester, 'Aleatorizar');
      expect(chosen, isNotNull);
      expect(chosen, isNot(initial));
      expect(chosen?.nome, 'Ana');

      await tester.ensureVisible(desfazer);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(desfazer);
      await tester.pump(const Duration(milliseconds: 350));
      expect(chosen, initial);
      expect(tester.widget<OutlinedButton>(desfazer).onPressed, isNull);
    });

    testWidgets('salva perfil nomeado, aplica e apaga pela aba Perfis', (
      tester,
    ) async {
      PlayerProfile? chosen;
      await pumpEditor(
        tester,
        initial: const PlayerProfile(nome: 'Ana', avatarId: 'coruja'),
        onChanged: (p) => chosen = p,
      );

      await tapText(tester, 'Perfis');
      await tester.pump();
      expect(find.text('Nenhum perfil salvo ainda.'), findsOneWidget);

      await tapText(tester, 'Salvar como "Ana"');
      await tester.pump();
      expect(find.text('Ana'), findsWidgets);
      expect((await PlayerProfile.loadSalvos()).single.nome, 'Ana');

      // Troca o personagem e reaplica o perfil salvo.
      await tapText(tester, 'Personagem');
      await tapText(tester, 'Gato');
      expect(chosen?.avatarId, 'gato');
      await tapText(tester, 'Perfis');
      await tester.pump();
      // Toca no cartão do perfil salvo (o subtítulo dele).
      await tapText(tester, 'Coruja · Amarelo · Confete');
      expect(chosen?.avatarId, 'coruja');

      // Apaga pelo botão de lixeira.
      final apagar = find.byTooltip('Apagar perfil Ana');
      await tester.ensureVisible(apagar);
      await tester.pump();
      await tester.tap(apagar);
      await tester.pump();
      expect(await PlayerProfile.loadSalvos(), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('contraste personagem × fundo', () {
    Future<Color> pixel(
      WidgetTester tester,
      GlobalKey chave,
      int x,
      int y,
    ) async {
      final boundary =
          chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      late ByteData bytes;
      late int largura;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        largura = image.width;
        bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      });
      final i = (y * largura + x) * 4;
      return Color.fromARGB(
        bytes.getUint8(i + 3),
        bytes.getUint8(i),
        bytes.getUint8(i + 1),
        bytes.getUint8(i + 2),
      );
    }

    Future<GlobalKey> pumpAvatar(
      WidgetTester tester, {
      required String avatarId,
      required String corId,
      AvatarStyle estilo = const AvatarStyle(fundoId: 'liso'),
    }) async {
      final chave = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: chave,
                child: PlayerAvatar(
                  avatarId: avatarId,
                  corId: corId,
                  size: 100,
                  estilo: estilo,
                  animado: false,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return chave;
    }

    testWidgets('fundo é profundo em todas as cores; moldura é a cor viva', (
      tester,
    ) async {
      for (final cor in playerColorOptions) {
        final chave = await pumpAvatar(tester, avatarId: 'sapo', corId: cor.id);
        // Canto interno do distintivo, fora da placa: só fundo.
        final fundo = await pixel(tester, chave, 12, 24);
        expect(
          fundo.computeLuminance(),
          lessThan(0.30),
          reason: 'fundo ${cor.id} claro demais: $fundo',
        );
        // Topo do anel da moldura: a cor do jogador, viva.
        final moldura = await pixel(tester, chave, 50, 2);
        expect(
          (moldura.r - cor.color.r).abs() +
              (moldura.g - cor.color.g).abs() +
              (moldura.b - cor.color.b).abs(),
          lessThan(0.35),
          reason: 'moldura ${cor.id} longe da cor: $moldura',
        );
      }
    });

    testWidgets('acessório na cor do jogador salta do fundo da mesma cor', (
      tester,
    ) async {
      // Boné verde do sapo em fundo verde: antes sumia, agora a copa
      // (cor viva) fica bem mais clara que o fundo profundo.
      final chave = await pumpAvatar(
        tester,
        avatarId: 'sapo',
        corId: 'verde',
        estilo: const AvatarStyle(acessorioId: 'bone', fundoId: 'liso'),
      );
      final fundo = await pixel(tester, chave, 12, 24);
      final bone = await pixel(tester, chave, 50, 21);
      expect(
        bone.computeLuminance() - fundo.computeLuminance(),
        greaterThan(0.15),
        reason: 'boné $bone vs fundo $fundo',
      );
    });
  });

  group('editor sem rolagem vertical', () {
    Future<void> abrirFolha(
      WidgetTester tester,
      Size tamanho, {
      PlayerProfile initial = const PlayerProfile(
        nome: 'Cainã',
        avatarId: 'sapo',
        corId: 'verde',
        estilo: AvatarStyle(acessorioId: 'bone', fundoId: 'raios'),
      ),
    }) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () =>
                      showPlayerProfileSheet(context, initial: initial),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    double maiorAvatar(WidgetTester tester) => tester
        .widgetList<PlayerAvatar>(find.byType(PlayerAvatar))
        .map((avatar) => avatar.size)
        .reduce(math.max);

    testWidgets('prévia protagonista, grade paginada, nada rola na vertical', (
      tester,
    ) async {
      await abrirFolha(tester, const Size(390, 844));
      expect(find.text('Seu personagem'), findsOneWidget);
      // Bem maior que os 104 de antes.
      expect(maiorAvatar(tester), greaterThanOrEqualTo(170));
      // Rolagem só horizontal (abas); grade travada, paginada.
      for (final scroll in tester.widgetList<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      )) {
        expect(scroll.scrollDirection, Axis.horizontal);
      }
      for (final grade in tester.widgetList<GridView>(find.byType(GridView))) {
        expect(grade.physics, isA<NeverScrollableScrollPhysics>());
      }
      expect(find.text('1 de 3'), findsOneWidget);
      await tester.tap(find.byTooltip('Próxima página'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2 de 3'), findsOneWidget);
      expect(find.text('Cachorro'), findsOneWidget);
      await tester.tap(find.byTooltip('Página anterior'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1 de 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('deitado e tela pequena cabem sem estourar', (tester) async {
      await abrirFolha(tester, const Size(844, 390));
      expect(maiorAvatar(tester), greaterThanOrEqualTo(118));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Pronto'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      await abrirFolha(tester, const Size(360, 640));
      expect(maiorAvatar(tester), greaterThanOrEqualTo(118));
      expect(find.text('1 de 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Rosto abre uma sub-decisão por vez', (tester) async {
      await abrirFolha(
        tester,
        const Size(390, 844),
        initial: const PlayerProfile(
          nome: 'Cainã',
          avatarId: 'humana',
          corId: 'rosa',
          estilo: AvatarStyle(cabeloId: 'rosa', roupaId: 'rosa'),
        ),
      );
      await tester.ensureVisible(find.text('Rosto').first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Rosto').first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Feliz'), findsOneWidget);

      await tester.tap(find.text('Pele').first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tom 6'), findsOneWidget);
      expect(find.text('Feliz'), findsNothing);

      await tester.tap(find.text('Cabelo').first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Grisalho'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
