/// Iniciar um jogo dentro da noite começa a partida DIRETO,
/// com a configuração votada — sem capa, sem escolha de modo e
/// sem tela de configuração do jogo (relato do Cainã em
/// 2026-12-19: configurava no ambiente e caía no setup).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/ambiente_noite.dart';
import 'package:mansao_dos_segredos/multiplayer/ambiente_adapter.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';
import 'package:mansao_dos_segredos/ui/desenho_screen.dart';
import 'package:mansao_dos_segredos/ui/devaneio_screen.dart';
import 'package:mansao_dos_segredos/ui/golpe_screen.dart';
import 'package:mansao_dos_segredos/ui/impostor_screen.dart';
import 'package:mansao_dos_segredos/ui/integracao_turmora.dart';
import 'package:mansao_dos_segredos/ui/mimica_screen.dart';
import 'package:mansao_dos_segredos/ui/perfil_screen.dart';
import 'package:mansao_dos_segredos/ui/player_avatar.dart';
import 'package:mansao_dos_segredos/ui/quem_sou_eu_screen.dart';
import 'package:mansao_dos_segredos/ui/solo_frase_screen.dart';
import 'package:mansao_dos_segredos/ui/stop_screen.dart';

void main() {
  const geral = ConfiguracaoGeralAmbiente(
    rodadas: 3,
    tempoSegundos: 90,
    modo: 'classico',
  );
  const perfil = PlayerProfile(nome: 'Cainã');

  test('noite solo: cada jogo abre na tela de partida, não no setup', () {
    final esperado = <JogoTurmora, Type>{
      JogoTurmora.remate: SoloFraseGameScreen,
      JogoTurmora.stop: StopSoloGameScreen,
      JogoTurmora.rabisco: DesenhoSoloScreen,
      JogoTurmora.farsante: ImpostorSoloScreen,
      JogoTurmora.corpoFala: MimicaSoloScreen,
      JogoTurmora.codinome: QuemSouEuSoloScreen,
      JogoTurmora.devaneio: DevaneioSoloScreen,
      JogoTurmora.golpe: GolpeSoloScreen,
      JogoTurmora.perfil: PerfilCartasScreen,
    };
    final setups = <Type>{
      CompleteFraseSetupScreen,
      SoloFraseSetupScreen,
      StopSetupScreen,
      StopSoloSetupScreen,
      DesenhoSetupScreen,
      ImpostorSetupScreen,
      MimicaSetupScreen,
      QuemSouEuSetupScreen,
      DevaneioSetupScreen,
      GolpeSetupScreen,
    };
    for (final jogo in JogoTurmora.values) {
      final tela = telaPartidaSoloDaNoite(
        jogo: jogo,
        geral: geral,
        itens: const [],
        perfil: perfil,
        quantidadeBots: 5,
      );
      expect(tela.runtimeType, esperado[jogo], reason: jogo.nome);
      expect(setups.contains(tela.runtimeType), isFalse, reason: jogo.nome);
    }
  });

  test('configuração votada vale na partida solo da noite', () {
    final stop = telaPartidaSoloDaNoite(
      jogo: JogoTurmora.stop,
      geral: geral,
      itens: const ['comida', 'animal', 'cidade', 'nome'],
      perfil: perfil,
      quantidadeBots: 5,
    ) as StopSoloGameScreen;
    expect(stop.config.rodadas, 3);
    expect(stop.config.segundosEscrita, 90);
    expect(stop.config.categoriasEscolhidasIds, [
      'comida',
      'animal',
      'cidade',
      'nome',
    ]);

    final remate = telaPartidaSoloDaNoite(
      jogo: JogoTurmora.remate,
      geral: geral,
      itens: const ['familia'],
      perfil: perfil,
      quantidadeBots: 5,
    ) as SoloFraseGameScreen;
    expect(remate.config.fraseConfig.rounds, 3);
    expect(remate.config.fraseConfig.writeSeconds, 90);
    expect(remate.config.fraseConfig.categorias, ['familia']);
    // Tempo votado é o tempo da partida: nada de ritmo rápido
    // encolhendo o que a turma configurou no ambiente.
    expect(remate.config.fastPace, isFalse);
  });

  test('tradução da noite é a mesma no solo e no multiplayer', () {
    expect(configStopNoite(geral, const []).rodadas, 3);
    expect(configRemateNoite(geral, const []).writeSeconds, 90);
    expect(configRabiscoNoite(geral, const []).tempoDesenho, 90);
    expect(configFarsanteNoite(geral, const []).rodadas, 3);
    expect(configCorpoFalaNoite(geral, const []).voltas, 3);
    expect(configCodinomeNoite(geral, const []).segundosVez, 90);
  });
}
