/// Testes do GOLPE refeito: Coup com nomes da edição brasileira,
/// expansões configuráveis (Especulador, Burocrata, Inquisidor,
/// Bobo da Corte, Socialista), A Reforma (religiões + Asilo),
/// contestação clássica sem reputação e bots do solo jogando
/// tudo sem travar.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/golpe_content.dart';
import 'package:mansao_dos_segredos/game/golpe_engine.dart';
import 'package:mansao_dos_segredos/game/golpe_solo.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/multiplayer/ambiente_adapter.dart';
import 'package:mansao_dos_segredos/game/ambiente_noite.dart';

final _agora = DateTime(2026, 12, 22, 12);

List<PartyJogador> _jogadores(int n) => [
  for (var i = 0; i < n; i++)
    PartyJogador(id: 'p$i', nome: 'Jogador $i', personagem: i, cor: i),
];

GolpeGame _jogo({
  GolpeConfig config = const GolpeConfig(),
  int jogadores = 4,
  int seed = 7,
}) {
  final game = GolpeGame(
    config: config,
    jogadores: _jogadores(jogadores),
    hostId: 'p0',
    seed: seed,
  );
  game.start(_agora);
  for (var i = 0; i < jogadores; i++) {
    game.handleAction('p$i', {'kind': 'confirmar'}, _agora);
  }
  expect(game.fase, 'turno');
  return game;
}

String _ator(GolpeGame g) => g.atorId!;
List<String> _outros(GolpeGame g) => [
  for (final j in g.jogadores)
    if (j.id != _ator(g)) j.id,
];

void _cartas(GolpeGame g, String id, List<String> cartas) {
  g.estadoDe(id)!.cartas
    ..clear()
    ..addAll(cartas);
}

void _moedas(GolpeGame g, String id, int moedas) =>
    g.estadoDe(id)!.moedas = moedas;

String? _agir(GolpeGame g, String id, String acao, [String? alvo]) =>
    g.handleAction(id, {'kind': 'agir', 'acao': acao, 'alvoId': ?alvo}, _agora);

/// Passa em todas as fases abertas (contestação, depois
/// bloqueio, depois contestação do bloqueio), sem tempo.
void _passarTodos(GolpeGame g, {String? exceto}) {
  for (var volta = 0; volta < 4; volta++) {
    for (final j in g.jogadores) {
      if (j.id == exceto) continue;
      g.handleAction(j.id, {'kind': 'passar'}, _agora);
    }
  }
}

/// Resolve pendências de perder influência escolhendo a primeira.
void _perder(GolpeGame g, String id) {
  expect(g.fase, 'pendencia');
  expect(
    g.handleAction(id, {'kind': 'perder_influencia', 'indice': 0}, _agora),
    isNull,
  );
}

void main() {
  group('configuração e conteúdo', () {
    test('nomes exatos da edição brasileira e expansões', () {
      expect(golpeNomePapel('duque'), 'Duque');
      expect(golpeNomePapel('assassino'), 'Assassino');
      expect(golpeNomePapel('capitao'), 'Capitão');
      expect(golpeNomePapel('embaixador'), 'Embaixador');
      expect(golpeNomePapel('condessa'), 'Condessa');
      expect(golpeNomePapel('inquisidor'), 'Inquisidor');
      expect(golpeNomePapel('especulador'), 'Especulador');
      expect(golpeNomePapel('burocrata'), 'Burocrata');
      expect(golpeNomePapel('bobo'), 'Bobo da Corte');
      expect(golpeNomePapel('socialista'), 'Socialista');
      expect(golpeNomeAcao('ajuda'), 'Ajuda Externa');
      expect(golpeNomeAcao('golpe'), 'Golpe de Estado');
      expect(golpeNomeAcao('taxar'), 'Taxar');
      expect(golpeNomeAcao('assassinar'), 'Assassinar');
      expect(golpeNomeAcao('extorquir'), 'Extorquir');
      expect(golpeNomeAcao('trocar'), 'Trocar');
      expect(golpeNomeAcao('apostar'), 'Apostar');
      expect(golpeNomeAcao('cooperar'), 'Cooperar');
      expect(golpeNomeAcao('examinar'), 'Examinar');
      expect(golpeNomeAcao('desordem'), 'Desordem');
      expect(golpeNomeAcao('compartilhar'), 'Compartilhar');
      expect(golpeNomeAcao('conversao'), 'Conversão');
      expect(golpeNomeAcao('corrupcao'), 'Corrupção');
    });

    test('config sanitiza, serializa e resume', () {
      const config = GolpeConfig(
        slotDuque: 'x',
        slotEmbaixador: 'bobo',
        reforma: true,
        religiaoInicial: 'protestante',
      );
      final s = config.sanitized();
      expect(s.resumo, contains('sem tempo'));
      expect(s.slotDuque, 'duque');
      expect(s.slotEmbaixador, 'bobo');
      final volta = GolpeConfig.fromJson(s.toJson());
      expect(volta.slotEmbaixador, 'bobo');
      expect(volta.reforma, isTrue);
      expect(volta.religiaoInicial, 'protestante');
      expect(s.resumo, contains('Bobo da Corte'));
      expect(s.resumo, contains('A Reforma'));
    });

    test('cópias da Corte: 3 até 6, 4 com 7-8, 5 com 9-10', () {
      expect(_jogo(jogadores: 6).copiasPorPapel, 3);
      expect(_jogo(jogadores: 7).copiasPorPapel, 4);
      expect(_jogo(jogadores: 8).copiasPorPapel, 4);
      expect(_jogo(jogadores: 9).copiasPorPapel, 5);
      expect(_jogo(jogadores: 10).copiasPorPapel, 5);
    });

    test('começa com 2 influências e 2 moedas', () {
      final g = _jogo();
      for (final j in g.jogadores) {
        expect(g.influenciasDe(j.id), 2);
        expect(g.moedasDe(j.id), 2);
      }
      expect(g.cartasNaCorte, 15 - 8);
    });

    test('noite: itens votados viram expansões', () {
      final config = configGolpeNoite(
        const ConfiguracaoGeralAmbiente(tempoSegundos: 25),
        ['reforma', 'burocrata', 'socialista'],
      );
      expect(config.reforma, isTrue);
      expect(config.slotDuque, 'burocrata');
      expect(config.slotEmbaixador, 'socialista');
      final base = configGolpeNoite(
        const ConfiguracaoGeralAmbiente(),
        const [],
      );
      expect(base.slotDuque, 'duque');
      expect(base.slotEmbaixador, 'embaixador');
      expect(base.reforma, isFalse);
    });
  });

  group('base', () {
    test('Renda +1 incontestável e Ajuda Externa bloqueável', () {
      final g = _jogo();
      final ator = _ator(g);
      expect(_agir(g, ator, 'renda'), isNull);
      expect(g.moedasDe(ator), 3);
      // Próximo turno: Ajuda Externa bloqueada pelo Duque.
      final ator2 = _ator(g);
      final bloqueador = _outros(g).first;
      _cartas(g, bloqueador, ['duque', 'condessa']);
      expect(_agir(g, ator2, 'ajuda'), isNull);
      expect(g.fase, 'janela');
      expect(
        g.handleAction(bloqueador, {
          'kind': 'bloquear',
          'papel': 'duque',
        }, _agora),
        isNull,
      );
      _passarTodos(g, exceto: bloqueador);
      expect(g.moedasDe(ator2), 2, reason: 'ajuda bloqueada não paga');
    });

    test('Taxar contestado verdadeiro: contestador perde, carta troca', () {
      final g = _jogo();
      final ator = _ator(g);
      final contestador = _outros(g).first;
      _cartas(g, ator, ['duque', 'condessa']);
      final corteAntes = g.cartasNaCorte;
      _agir(g, ator, 'taxar');
      g.handleAction(contestador, {'kind': 'contestar'}, _agora);
      _perder(g, contestador);
      expect(g.influenciasDe(contestador), 1);
      expect(g.moedasDe(ator), 5, reason: 'Taxar acontece, sem reputação');
      expect(g.cartasNaCorte, corteAntes);
      expect(g.estadoDe(ator)!.cartas.length, 2);
    });

    test('Taxar blefe contestado: alegante perde, sem +3', () {
      final g = _jogo();
      final ator = _ator(g);
      final contestador = _outros(g).first;
      _cartas(g, ator, ['capitao', 'condessa']);
      _agir(g, ator, 'taxar');
      g.handleAction(contestador, {'kind': 'contestar'}, _agora);
      _perder(g, ator);
      expect(g.influenciasDe(ator), 1);
      expect(g.moedasDe(ator), 2);
      expect(g.moedasDe(contestador), 2, reason: 'sem twist de reputação');
    });

    test('Assassinar: Condessa bloqueia; bloqueio falso perde as duas', () {
      final g = _jogo();
      final ator = _ator(g);
      final alvo = _outros(g).first;
      _moedas(g, ator, 5);
      _cartas(g, ator, ['assassino', 'duque']);
      _cartas(g, alvo, ['capitao', 'embaixador']);
      _agir(g, ator, 'assassinar', alvo);
      // Fase de contestação: bloquear ainda não pode.
      expect(g.viewFor(alvo, _agora)['etapaJanela'], 'contestacao');
      expect(
        g.handleAction(alvo, {'kind': 'bloquear', 'papel': 'condessa'}, _agora),
        isNotNull,
      );
      // Todos passam na contestação (o alvo por último)…
      for (final id in _outros(g)) {
        g.handleAction(id, {'kind': 'passar'}, _agora);
      }
      // …e só então abre a fase de bloqueio, esperando o alvo.
      expect(g.fase, 'janela');
      expect(g.viewFor(alvo, _agora)['etapaJanela'], 'bloqueio');
      expect(g.viewFor(alvo, _agora)['possoBloquearCom'], ['condessa']);
      g.handleAction(alvo, {'kind': 'bloquear', 'papel': 'condessa'}, _agora);
      expect(g.fase, 'janela_bloqueio');
      g.handleAction(ator, {'kind': 'contestar'}, _agora);
      _perder(g, alvo);
      _perder(g, alvo);
      expect(g.eliminado(alvo), isTrue);
      expect(g.moedasDe(ator), 2, reason: 'custo de 3 não volta');
    });

    test('Assassinato contestado pelo alvo e verdadeiro: perde as duas', () {
      final g = _jogo();
      final ator = _ator(g);
      final alvo = _outros(g).first;
      _moedas(g, ator, 5);
      _cartas(g, ator, ['assassino', 'duque']);
      _agir(g, ator, 'assassinar', alvo);
      g.handleAction(alvo, {'kind': 'contestar'}, _agora);
      _perder(g, alvo);
      _perder(g, alvo);
      expect(g.eliminado(alvo), isTrue);
    });

    test(
      'Extorquir tira 1 se o alvo só tiver 1; bloqueia Capitão/Embaixador',
      () {
        final g = _jogo();
        final ator = _ator(g);
        final alvo = _outros(g).first;
        _moedas(g, alvo, 1);
        _cartas(g, ator, ['capitao', 'duque']);
        _agir(g, ator, 'extorquir', alvo);
        // Contestação primeiro: ainda não dá para bloquear.
        expect(g.viewFor(alvo, _agora)['etapaJanela'], 'contestacao');
        expect(g.viewFor(alvo, _agora)['possoBloquearCom'], isEmpty);
        for (final id in _outros(g)) {
          g.handleAction(id, {'kind': 'passar'}, _agora);
        }
        final view = g.viewFor(alvo, _agora);
        expect(view['etapaJanela'], 'bloqueio');
        expect(view['possoBloquearCom'], ['capitao', 'embaixador']);
        g.handleAction(alvo, {'kind': 'passar'}, _agora);
        expect(g.moedasDe(alvo), 0);
        expect(g.moedasDe(ator), 3);
      },
    );

    test('Trocar do Embaixador compra 2 e devolve 2', () {
      final g = _jogo();
      final ator = _ator(g);
      _cartas(g, ator, ['embaixador', 'condessa']);
      _agir(g, ator, 'trocar');
      _passarTodos(g, exceto: ator);
      expect(g.fase, 'pendencia');
      final view = g.viewFor(ator, _agora);
      expect((view['opcoesTroca'] as List).length, 4);
      g.handleAction(ator, {
        'kind': 'trocar',
        'manter': [0, 2],
      }, _agora);
      expect(g.influenciasDe(ator), 2);
      expect(g.cartasNaCorte, 7);
    });

    test('Golpe de Estado obrigatório com 10+', () {
      final g = _jogo();
      final ator = _ator(g);
      _moedas(g, ator, 10);
      expect(_agir(g, ator, 'renda'), isNotNull);
      final view = g.viewFor(ator, _agora);
      expect(view['acoesPossiveis'], ['golpe']);
      _agir(g, ator, 'golpe', _outros(g).first);
      _perder(g, _outros(g).first);
      expect(g.moedasDe(ator), 3);
    });
  });

  group('expansões', () {
    test('Especulador Apostar ganha igual até 5; blefe entrega tudo', () {
      final g = _jogo(config: const GolpeConfig(slotDuque: 'especulador'));
      final ator = _ator(g);
      _moedas(g, ator, 4);
      _cartas(g, ator, ['especulador', 'condessa']);
      _agir(g, ator, 'apostar');
      _passarTodos(g, exceto: ator);
      expect(g.moedasDe(ator), 8);

      final g2 = _jogo(config: const GolpeConfig(slotDuque: 'especulador'));
      final ator2 = _ator(g2);
      final contestador = _outros(g2).first;
      _moedas(g2, ator2, 4);
      _cartas(g2, ator2, ['capitao', 'condessa']);
      _agir(g2, ator2, 'apostar');
      g2.handleAction(contestador, {'kind': 'contestar'}, _agora);
      expect(g2.moedasDe(ator2), 0);
      expect(g2.moedasDe(contestador), 6);
      _perder(g2, ator2);
    });

    test('Burocrata Cooperar pega 3 e dá 1', () {
      final g = _jogo(config: const GolpeConfig(slotDuque: 'burocrata'));
      final ator = _ator(g);
      final alvo = _outros(g).first;
      _cartas(g, ator, ['burocrata', 'condessa']);
      _agir(g, ator, 'cooperar', alvo);
      _passarTodos(g, exceto: ator);
      expect(g.moedasDe(ator), 4);
      expect(g.moedasDe(alvo), 3);
    });

    test('Inquisidor Trocar 1/1 e Examinar forçando troca', () {
      final g = _jogo(config: const GolpeConfig(slotEmbaixador: 'inquisidor'));
      final ator = _ator(g);
      _cartas(g, ator, ['inquisidor', 'condessa']);
      _agir(g, ator, 'trocar_inquisidor');
      _passarTodos(g, exceto: ator);
      final view = g.viewFor(ator, _agora);
      expect((view['opcoesTroca'] as List).length, 3);
      g.handleAction(ator, {
        'kind': 'trocar',
        'manter': [0, 1],
      }, _agora);

      final g2 = _jogo(config: const GolpeConfig(slotEmbaixador: 'inquisidor'));
      final ator2 = _ator(g2);
      final alvo = _outros(g2).first;
      _cartas(g2, ator2, ['inquisidor', 'condessa']);
      _cartas(g2, alvo, ['duque', 'capitao']);
      _agir(g2, ator2, 'examinar', alvo);
      _passarTodos(g2, exceto: ator2);
      expect(g2.fase, 'pendencia');
      g2.handleAction(alvo, {'kind': 'examinar_escolher', 'indice': 0}, _agora);
      final view2 = g2.viewFor(ator2, _agora);
      expect((view2['cartaExaminada'] as Map)['papel'], 'duque');
      // A carta examinada não vaza para terceiros.
      final terceiro = _outros(g2).last;
      expect(g2.viewFor(terceiro, _agora)['cartaExaminada'], isNull);
      g2.handleAction(ator2, {
        'kind': 'examinar_decidir',
        'forcar': true,
      }, _agora);
      expect(g2.estadoDe(alvo)!.cartas.length, 2);
      expect(g2.fase, 'turno');
    });

    test('Bobo da Corte Desordem completa e bloqueio de Desordem', () {
      final g = _jogo(config: const GolpeConfig(slotEmbaixador: 'bobo'));
      final ator = _ator(g);
      final alvo = _outros(g).first;
      _cartas(g, ator, ['bobo', 'condessa']);
      _cartas(g, alvo, ['duque', 'capitao']);
      _agir(g, ator, 'desordem', alvo);
      for (final id in _outros(g)) {
        g.handleAction(id, {'kind': 'passar'}, _agora);
      }
      final view = g.viewFor(alvo, _agora);
      expect(view['etapaJanela'], 'bloqueio');
      expect(view['possoBloquearCom'], ['bobo']);
      g.handleAction(alvo, {'kind': 'passar'}, _agora);
      g.handleAction(alvo, {'kind': 'desordem_alvo', 'indice': 0}, _agora);
      final viewAtor = g.viewFor(ator, _agora);
      expect((viewAtor['opcoesTroca'] as List).length, 4);
      // Mantém as duas primeiras, devolve a do alvo (índice 3).
      g.handleAction(ator, {
        'kind': 'desordem',
        'manter': [0, 1],
        'devolverAlvo': 3,
      }, _agora);
      expect(g.influenciasDe(ator), 2);
      expect(g.influenciasDe(alvo), 2);
      expect(g.estadoDe(alvo)!.cartas, contains('duque'));
      expect(g.fase, 'turno');
    });

    test('Socialista Compartilhar moeda e carta, devolve embaralhado', () {
      final g = _jogo(config: const GolpeConfig(slotEmbaixador: 'socialista'));
      final ator = _ator(g);
      final outros = _outros(g);
      _cartas(g, ator, ['socialista', 'condessa']);
      _agir(g, ator, 'compartilhar');
      _passarTodos(g, exceto: ator);
      expect(g.fase, 'pendencia');
      // Primeiro dá moeda, segundo dá carta, terceiro dá moeda.
      g.handleAction(outros[0], {
        'kind': 'compartilhar_escolher',
        'moeda': true,
      }, _agora);
      g.handleAction(outros[1], {
        'kind': 'compartilhar_escolher',
        'indice': 0,
      }, _agora);
      expect(g.influenciasDe(outros[1]), 1);
      g.handleAction(outros[2], {
        'kind': 'compartilhar_escolher',
        'moeda': true,
      }, _agora);
      // Ator junta uma da mão e escolhe ficar.
      g.handleAction(ator, {
        'kind': 'compartilhar_juntar',
        'indice': 1,
      }, _agora);
      final view = g.viewFor(ator, _agora);
      expect((view['boloCompartilhar'] as List).length, 2);
      g.handleAction(ator, {'kind': 'compartilhar_ficar', 'indice': 0}, _agora);
      expect(g.moedasDe(ator), 4);
      expect(g.influenciasDe(ator), 2);
      expect(g.influenciasDe(outros[1]), 2, reason: 'recebeu carta de volta');
      expect(g.fase, 'turno');
    });
  });

  group('A Reforma', () {
    GolpeGame reforma() => _jogo(
      config: const GolpeConfig(reforma: true, religiaoInicial: 'catolico'),
    );

    test('religiões alternam a partir do inicial', () {
      final g = reforma();
      final religioes = [for (final j in g.jogadores) g.religiaoDe(j.id)];
      expect(religioes.where((r) => r == 'catolico').length, 2);
      expect(religioes.where((r) => r == 'protestante').length, 2);
      expect(g.religiaoDe(_ator(g)), 'catolico');
      expect(g.asilo, 0);
    });

    test('mesma religião não ataca nem bloqueia Ajuda; contestar pode', () {
      final g = reforma();
      final ator = _ator(g);
      final mesma = _outros(g)
          .firstWhere((id) => g.religiaoDe(id) == g.religiaoDe(ator));
      final outra = _outros(g)
          .firstWhere((id) => g.religiaoDe(id) != g.religiaoDe(ator));
      _moedas(g, ator, 8);
      expect(_agir(g, ator, 'golpe', mesma), isNotNull);
      _moedas(g, ator, 5);
      expect(_agir(g, ator, 'assassinar', mesma), isNotNull);
      expect(_agir(g, ator, 'extorquir', mesma), isNotNull);
      // Ajuda Externa: mesma religião não bloqueia, outra bloqueia.
      _agir(g, ator, 'ajuda');
      expect(g.viewFor(mesma, _agora)['possoBloquearCom'], isEmpty);
      expect(g.viewFor(outra, _agora)['possoBloquearCom'], ['duque']);
      _passarTodos(g, exceto: ator);
      expect(g.moedasDe(ator), 7);
    });

    test('Conversão paga ao Asilo: 1 a si, 2 a outro', () {
      final g = reforma();
      final ator = _ator(g);
      final antes = g.religiaoDe(ator);
      _agir(g, ator, 'conversao', ator);
      expect(g.religiaoDe(ator), isNot(antes));
      expect(g.asilo, 1);
      expect(g.moedasDe(ator), 1);
      final ator2 = _ator(g);
      final alvo = _outros(g).first;
      _moedas(g, ator2, 4);
      final religiaoAlvo = g.religiaoDe(alvo);
      _agir(g, ator2, 'conversao', alvo);
      expect(g.religiaoDe(alvo), isNot(religiaoAlvo));
      expect(g.asilo, 3);
    });

    test('Corrupção leva o Asilo; contestada com Duque admite e perde', () {
      final g = reforma();
      final ator = _ator(g);
      _agir(g, ator, 'conversao', ator); // Asilo = 1
      final ator2 = _ator(g);
      _cartas(g, ator2, ['capitao', 'condessa']);
      _agir(g, ator2, 'corrupcao');
      _passarTodos(g, exceto: ator2);
      expect(g.asilo, 0);
      expect(g.moedasDe(ator2), 3);

      final g2 = reforma();
      final a1 = _ator(g2);
      _agir(g2, a1, 'conversao', a1);
      final a2 = _ator(g2);
      final contestador = _outros(g2).first;
      _cartas(g2, a2, ['duque', 'condessa']);
      _agir(g2, a2, 'corrupcao');
      g2.handleAction(contestador, {'kind': 'contestar'}, _agora);
      _perder(g2, a2);
      expect(g2.asilo, 1, reason: 'devolveu: Asilo intacto');
      expect(g2.influenciasDe(a2), 1);
    });

    test('Corrupção honesta contestada mostra, substitui e leva', () {
      final g = reforma();
      final a1 = _ator(g);
      _agir(g, a1, 'conversao', a1);
      final a2 = _ator(g);
      final contestador = _outros(g).first;
      _cartas(g, a2, ['capitao', 'condessa']);
      _agir(g, a2, 'corrupcao');
      g.handleAction(contestador, {'kind': 'contestar'}, _agora);
      _perder(g, contestador);
      expect(g.asilo, 0);
      expect(g.moedasDe(a2), 3);
      expect(g.influenciasDe(a2), 2);
    });

    test('todos vivos da mesma religião libera ataque', () {
      final g = reforma();
      final ator = _ator(g);
      for (final j in g.jogadores) {
        g.estadoDe(j.id)!.religiao = 'catolico';
      }
      _moedas(g, ator, 8);
      expect(_agir(g, ator, 'golpe', _outros(g).first), isNull);
    });
  });

  group('sem tempo, fases em sequência', () {
    test('tick com relógio adiantado não avança turno nem janela', () {
      final g = _jogo();
      final ator = _ator(g);
      final depois = _agora.add(const Duration(hours: 5));
      g.tick(depois);
      expect(g.fase, 'turno');
      expect(g.atorId, ator);
      expect(g.secondsLeft(depois), 0);
      _cartas(g, ator, ['duque', 'condessa']);
      _agir(g, ator, 'taxar');
      g.tick(depois);
      expect(g.fase, 'janela');
      expect(g.viewFor(_outros(g).first, depois)['etapaJanela'], 'contestacao');
      expect(g.moedasDe(ator), 2, reason: 'não executou por tempo');
    });

    test('contestação espera todos; depois bloqueio espera o alvo', () {
      final g = _jogo();
      final ator = _ator(g);
      final alvo = _outros(g).first;
      _moedas(g, ator, 5);
      _cartas(g, ator, ['assassino', 'duque']);
      _cartas(g, alvo, ['condessa', 'capitao']);
      _agir(g, ator, 'assassinar', alvo);
      // Um passa, os outros não: continua na contestação.
      g.handleAction(_outros(g).last, {'kind': 'passar'}, _agora);
      g.tick(_agora.add(const Duration(hours: 1)));
      expect(g.viewFor(alvo, _agora)['etapaJanela'], 'contestacao');
      for (final id in _outros(g)) {
        g.handleAction(id, {'kind': 'passar'}, _agora);
      }
      expect(g.viewFor(alvo, _agora)['etapaJanela'], 'bloqueio');
      // Quem não é o alvo não responde no bloqueio.
      final terceiro = _outros(g).last;
      expect(g.viewFor(terceiro, _agora)['possoPassar'], isFalse);
      g.tick(_agora.add(const Duration(hours: 2)));
      expect(g.fase, 'janela', reason: 'bloqueio espera o alvo, sem tempo');
      g.handleAction(alvo, {'kind': 'bloquear', 'papel': 'condessa'}, _agora);
      expect(g.fase, 'janela_bloqueio');
      _passarTodos(g, exceto: alvo);
      expect(g.influenciasDe(alvo), 2, reason: 'bloqueio valeu');
    });

    test('Ajuda Externa vai direto ao bloqueio', () {
      final g = _jogo();
      final ator = _ator(g);
      _agir(g, ator, 'ajuda');
      expect(g.viewFor(_outros(g).first, _agora)['etapaJanela'], 'bloqueio');
      _passarTodos(g, exceto: ator);
      expect(g.moedasDe(ator), 4);
    });
  });

  group('solo com bots', () {
    for (final (nome, config) in [
      ('base', const GolpeConfig()),
      (
        'especulador+inquisidor+reforma',
        const GolpeConfig(
          slotDuque: 'especulador',
          slotEmbaixador: 'inquisidor',
          reforma: true,
        ),
      ),
      (
        'burocrata+bobo',
        const GolpeConfig(slotDuque: 'burocrata', slotEmbaixador: 'bobo'),
      ),
      (
        'socialista+reforma',
        const GolpeConfig(slotEmbaixador: 'socialista', reforma: true),
      ),
    ]) {
      test('bots jogam $nome até o fim sem travar', () {
        final session = GolpeSoloSession(
          config: config,
          quantidadeBots: 5,
          seed: 42,
        );
        var passos = 0;
        while (!session.isFinished && passos++ < 4000) {
          final view = session.view;
          final fase = view['fase'];
          if (fase == 'explicacao' || fase == 'resultado') {
            session.action('confirmar');
          } else if (fase == 'turno' && view['possoAgir'] == true) {
            final acoes = [
              for (final a in view['acoesPossiveis'] as List) a as String,
            ];
            final acao = acoes.contains('renda') ? 'renda' : acoes.first;
            final alvos = [
              for (final id in view['alvosPossiveis'] as List) id as String,
            ];
            session.action('agir', {
              'acao': acao,
              if (alvos.isNotEmpty) 'alvoId': alvos.first,
            });
          } else if ((fase == 'janela' || fase == 'janela_bloqueio') &&
              view['possoPassar'] == true) {
            session.action('passar');
          } else if (fase == 'pendencia') {
            final pendencia = (view['pendencia'] as Map)
                .cast<String, Object?>();
            if (pendencia['jogadorId'] == GolpeSoloSession.humanId) {
              switch (pendencia['tipo']) {
                case 'perder_influencia':
                case 'examinar_escolher':
                case 'desordem_alvo':
                case 'compartilhar_juntar':
                case 'compartilhar_ficar':
                  session.action('${pendencia['tipo']}', {'indice': 0});
                case 'trocar_cartas':
                  final minhas = (view['minhasCartas'] as List).length;
                  session.action('trocar', {
                    'manter': [for (var i = 0; i < minhas; i++) i],
                  });
                case 'examinar_decidir':
                  session.action('examinar_decidir', {'forcar': false});
                case 'desordem_trocar':
                  final minhas = (view['minhasCartas'] as List).length;
                  final opcoes = (view['opcoesTroca'] as List).length;
                  session.action('desordem', {
                    'manter': [for (var i = 0; i < minhas; i++) i],
                    'devolverAlvo': opcoes - 1,
                  });
                case 'compartilhar_escolher':
                  final moedas =
                      (view['jogadores'] as List).cast<Map>().firstWhere(
                            (j) => j['id'] == GolpeSoloSession.humanId,
                          )['moedas']
                          as int;
                  if (moedas >= 1) {
                    session.action('compartilhar_escolher', {'moeda': true});
                  } else {
                    session.action('compartilhar_escolher', {'indice': 0});
                  }
              }
            }
          }
          session.avancarTempo(const Duration(seconds: 1));
        }
        expect(session.isFinished, isTrue, reason: 'passos=$passos');
        expect(session.game.vencedorId, isNotNull);
      });
    }
  });
}
