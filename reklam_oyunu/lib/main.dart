/// CRYBO RUN — Reklamın ta kendisi olan oyun.
import 'package:flutter/material.dart';

import 'menu_screen.dart';
import 'save_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final save = await SaveData.load();
  runApp(CryboRunApp(save: save));
}

class CryboRunApp extends StatelessWidget {
  const CryboRunApp({super.key, required this.save});

  final SaveData save;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CROWD RUN — Reklam Oyunu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.amber,
          brightness: Brightness.dark,
        ),
      ),
      home: MenuScreen(save: save),
    );
  }
}
