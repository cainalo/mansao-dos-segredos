import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'game/valedorn_story.dart';
import 'services/sound_service.dart';
import 'ui/host_presenter.dart';
import 'ui/catalog_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Retrato e modo imersivo: a experiência ocupa a tela inteira.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Carrega volume/mudo salvos sem travar a abertura; o catálogo dá o
  // play no tema assim que aparece.
  unawaited(ServicoDeSom.instancia.inicializar());
  // O apresentador Turi ganha trilha: cada momento vira um efeito.
  HostPresenter.onMoment = (moment, family) {
    final efeito = switch (moment) {
      HostMoment.abertura || HostMoment.comecou => EfeitoSonoro.vinheta,
      HostMoment.suspense || HostMoment.votacao => EfeitoSonoro.tensao,
      HostMoment.celebracao => EfeitoSonoro.vitoria,
      HostMoment.revelacao || HostMoment.placar => EfeitoSonoro.acerto,
      HostMoment.ultimaRodada => EfeitoSonoro.contagem,
      _ => null,
    };
    if (efeito != null) ServicoDeSom.instancia.efeito(efeito);
  };
  // Cues narrativos do RPG ligados aos efeitos sintetizados.
  valedornSoundHook = (cue, nodeId) {
    final efeito = switch (cue) {
      ValedornCue.scene || ValedornCue.choice => EfeitoSonoro.toque,
      ValedornCue.combatStart ||
      ValedornCue.heavyTelegraph => EfeitoSonoro.tensao,
      ValedornCue.victory || ValedornCue.ending => EfeitoSonoro.vitoria,
      ValedornCue.defeat => EfeitoSonoro.derrota,
    };
    ServicoDeSom.instancia.efeito(efeito);
  };
  runApp(const TurmoraCatalogApp());
}
