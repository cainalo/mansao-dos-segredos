import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'ui/catalog_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Retrato e modo imersivo: a experiência ocupa a tela inteira.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const TurmoraCatalogApp());
}
