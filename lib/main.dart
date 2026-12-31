import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'repositories/doctrine_repository.dart';
import 'repositories/supabase_doctrine_repository.dart';
import 'screens/login_screen.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(const DoctrineDiscoveredApp());
}

class DoctrineDiscoveredApp extends StatelessWidget {
  const DoctrineDiscoveredApp({
    super.key,
    this.repository,
  });

  final DoctrineRepository? repository;

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? SupabaseDoctrineRepository();

    return MaterialApp(
      title: 'Doctrine Discovered',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E4057),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: _AuthGate(repository: repo),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate({required this.repository});

  final DoctrineRepository repository;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final Future<AuthUserSession?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = widget.repository.restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthUserSession?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final session = snapshot.data;
        if (session != null) {
          return WelcomeScreen(
            repository: widget.repository,
            username: session.username,
          );
        }

        return LoginScreen(repository: widget.repository);
      },
    );
  }
}
