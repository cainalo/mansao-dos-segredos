// Sincronização do estilo personalizado do avatar: bots com estilos
// próprios e válidos, e o estilo aparecendo nos mapas de jogador do
// solo (Complete a frase, Stop e jogos de festa), no mesmo contrato
// da sala QR (`estilo` codificado ao lado de avatarId/corId).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/game/solo_bots.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';
import 'package:mansao_dos_segredos/game/stop_solo.dart';
import 'package:mansao_dos_segredos/multiplayer/protocol.dart';
import 'package:mansao_dos_segredos/ui/player_avatar.dart';

const estiloHumano =
    'v2|ac=coroa|ex=confiante|po=reto|fu=raios'
    '|mo=anel-ouro|an=pulo|pe=3|ca=preto|ro=vermelho';

void expectEstiloValido(String estilo) {
  expect(estilo, isNotEmpty);
  // Passa na sanitização do fio sem mudar nada…
  expect(sanitizeEstilo(estilo), estilo);
  // …e todos os ids existem no catálogo: decodificar e recodificar
  // devolve a mesma String (nada caiu no padrão por id desconhecido).
  expect(AvatarStyle.decode(estilo).encode(), estilo);
}

void main() {
  group('bots com estilo próprio', () {
    test('bots do Complete a frase/Stop têm estilos distintos e válidos', () {
      final estilos = [for (final bot in soloBotCast) bot.estilo];
      expect(estilos.toSet().length, soloBotCast.length);
      for (final bot in soloBotCast) {
        expectEstiloValido(bot.estilo);
        // Exposto no mapa do bot, no contrato da visão.
        expect(bot.toMap()['estilo'], bot.estilo);
        expect(bot.toMap()['avatarId'], bot.avatarId);
        expect(bot.toMap()['corId'], bot.corId);
      }
    });

    test('bots dos jogos de festa têm estilos distintos e válidos', () {
      final estilos = [for (final bot in partyBots) bot.estiloAvatar];
      expect(estilos.toSet().length, partyBots.length);
      for (final bot in partyBots) {
        expectEstiloValido(bot.estiloAvatar);
      }
    });

    test('mesa solo dos jogos de festa carrega humano e bots com estilo', () {
      final jogadores = partyJogadoresSolo(
        nomeHumano: 'Cainã',
        personagemHumano: 0,
        corHumano: 0,
        estiloHumano: estiloHumano,
        quantidadeBots: 5,
        random: Random(7),
      );
      expect(jogadores.first.toJson()['estilo'], estiloHumano);
      final estilosBots = [
        for (final jogador in jogadores.skip(1)) jogador.toJson()['estilo'],
      ];
      expect(estilosBots.toSet().length, estilosBots.length);
      for (final estilo in estilosBots) {
        expectEstiloValido(estilo! as String);
      }
      // O placar (mesmo mapa) também carrega.
      for (final linha in partyPlacar(jogadores)) {
        expect(linha['estilo'], isNotEmpty);
      }
    });
  });

  group('solo expõe o estilo na visão', () {
    test('Complete a frase solo: perfis e jogadores com estilo', () {
      final session = SoloSession(
        humanName: 'Cainã',
        humanAvatarId: 'raposa',
        humanCorId: 'amarelo',
        humanEstilo: estiloHumano,
        config: const SoloConfig(botCount: 3),
        random: Random(11),
      );
      session.start(DateTime(2026, 12, 19, 20));
      final view = session.view(DateTime(2026, 12, 19, 20));
      final perfis = view['perfis']! as Map;
      expect((perfis[SoloSession.humanId] as Map)['estilo'], estiloHumano);
      for (final bot in session.bots) {
        expect((perfis[bot.id] as Map)['estilo'], bot.estilo);
      }
      final jogadores = view['jogadores']! as List;
      for (final jogador in jogadores) {
        expect((jogador as Map)['estilo'], isNotEmpty);
      }
    });

    test('Stop solo: perfis, jogadores e placar com estilo', () {
      final session = StopSoloSession(
        humanName: 'Cainã',
        humanAvatarId: 'raposa',
        humanCorId: 'laranja',
        humanEstilo: estiloHumano,
        seed: 9,
      );
      final view = session.view(DateTime(2026, 12, 19, 20));
      final perfis = view['perfis']! as Map;
      expect((perfis[StopSoloSession.humanId] as Map)['estilo'], estiloHumano);
      for (final bot in session.bots) {
        expect((perfis[bot.id] as Map)['estilo'], bot.estilo);
      }
      for (final key in const ['jogadores', 'placar']) {
        for (final jogador in view[key]! as List) {
          expect((jogador as Map)['estilo'], isNotEmpty, reason: key);
        }
      }
      // Validação continua anônima: nada de estilo identificando autor.
      for (final resposta in view['validacaoRespostas']! as List) {
        expect((resposta as Map).containsKey('estilo'), isFalse);
      }
    });
  });
}
