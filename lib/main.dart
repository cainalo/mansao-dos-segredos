import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'services/sound_service.dart';
import 'ui/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Retrato e modo imersivo: a experiência ocupa a tela inteira.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Carrega volume/mudo salvos sem travar a abertura; a tela inicial dá
  // o play no tema assim que aparece.
  unawaited(ServicoDeSom.instancia.inicializar());
  runApp(const TurmoraApp());
}
