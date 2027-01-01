import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'models/user_profile.dart';
import 'repositories/doctrine_repository.dart';
import 'repositories/supabase_doctrine_repository.dart';
import 'screens/login_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(const DoctrineDiscoveredApp());
}

class DoctrineDiscoveredApp extends StatefulWidget {
  const DoctrineDiscoveredApp({
    super.key,
    this.repository,
    this.initialThemeMode = ThemeMode.system,
  });

  final DoctrineRepository? repository;
  final ThemeMode initialThemeMode;

  @override
  State<DoctrineDiscoveredApp> createState() => _DoctrineDiscoveredAppState();
}

class _DoctrineDiscoveredAppState extends State<DoctrineDiscoveredApp> {
  late final DoctrineRepository _repository;
  late final AppThemeController _themeController;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SupabaseDoctrineRepository();
    _themeController = AppThemeController(widget.initialThemeMode);
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeScope(
      controller: _themeController,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: _themeController,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'Doctrine Discovered',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: _AuthGate(
              repository: _repository,
              themeController: _themeController,
            ),
          );
        },
      ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate({
    required this.repository,
    required this.themeController,
  });

  final DoctrineRepository repository;
  final AppThemeController themeController;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  AuthUserSession? _session;
  bool _isRestoring = true;
  StreamSubscription<AuthUserSession?>? _authSub;

  @override
  void initState() {
    super.initState();
    _initAuth();
  }

  Future<void> _syncThemeForSession(AuthUserSession? session) async {
    if (session == null) {
      widget.themeController.setPreference(AppThemePreference.system);
      return;
    }
    try {
      final profile = await widget.repository.fetchCurrentProfile();
      if (!mounted) return;
      widget.themeController.setPreference(profile.themePreference);
    } catch (_) {
      // Keep current theme mode if profile lookup fails temporarily.
    }
  }

  Future<void> _initAuth() async {
    _authSub = widget.repository.authStateChanges.listen((session) {
      if (!mounted) return;
      setState(() {
        _session = session;
        _isRestoring = false;
      });
      _syncThemeForSession(session);
    });

    try {
      final restored = await widget.repository.restoreSession();
      if (!mounted) return;
      setState(() {
        _session = restored;
        _isRestoring = false;
      });
      await _syncThemeForSession(restored);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isRestoring = false;
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isRestoring) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final session = _session;
    if (session != null) {
      return WelcomeScreen(
        repository: widget.repository,
        username: session.username,
      );
    }

    return LoginScreen(repository: widget.repository);
  }
}
