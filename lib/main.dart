import 'package:material_ui/material_ui.dart';

import 'screens/login_screen.dart';

void main() {
  runApp(const DoctrineDiscoveredApp());
}

class DoctrineDiscoveredApp extends StatelessWidget {
  const DoctrineDiscoveredApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Doctrine Discovered',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 87, 46, 46),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}
