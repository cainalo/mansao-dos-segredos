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
  runApp(const _SomNoCicloDeVida(child: TurmoraApp()));
}

/// Pausa a trilha quando o app vai para segundo plano e retoma ao
/// voltar, para a música não seguir tocando fora do jogo nem
/// reiniciar do zero na volta (quem guarda o momento é o serviço).
class _SomNoCicloDeVida extends StatefulWidget {
  const _SomNoCicloDeVida({required this.child});

  final Widget child;

  @override
  State<_SomNoCicloDeVida> createState() => _SomNoCicloDeVidaState();
}

class _SomNoCicloDeVidaState extends State<_SomNoCicloDeVida>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        ServicoDeSom.instancia.pausarParaSegundoPlano();
      case AppLifecycleState.resumed:
        ServicoDeSom.instancia.retomarDoSegundoPlano();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
