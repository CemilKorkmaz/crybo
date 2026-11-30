/// API Cümbüşü — public-apis listesindeki ücretsiz API'lerin mobil vitrini.
import 'package:flutter/material.dart';

import 'favorites.dart';
import 'home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FavoritesStore.instance.load();
  runApp(const ApiCumbusuApp());
}

class ApiCumbusuApp extends StatelessWidget {
  const ApiCumbusuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'API Cümbüşü',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
