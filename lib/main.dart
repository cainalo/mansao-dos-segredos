import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'services/sound_service.dart';
import 'ui/home_screen.dart';
import 'ui/host_presenter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Retrato e modo imersivo: a experiência ocupa a tela inteira.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Carrega volume/mudo salvos sem travar a abertura; a tela inicial dá
  // o play no tema assim que aparece.
  unawaited(ServicoDeSom.instancia.inicializar());
  // O apresentador Turi ganha trilha: fase, quadro e momento genérico
  // viram som pelos mapas da frente de som (sem efeito duplicado: com
  // onPhase/onQuadro ligados, o apresentador não chama onMoment nas
  // fases/quadros do Complete a frase).
  HostPresenter.onPhase = ServicoDeSom.instancia.tocarFase;
  HostPresenter.onQuadro = (desafio, grandeFinal) =>
      ServicoDeSom.instancia.tocarQuadro(desafio, grandeFinal: grandeFinal);
  HostPresenter.onMoment = (moment, family) {
    final efeito = efeitoParaMomento(moment);
    if (efeito != null) ServicoDeSom.instancia.efeito(efeito);
  };
  runApp(const TurmoraApp());
}
