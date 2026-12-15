import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/firebase_options.dart';
import 'services/app_data_service.dart';
import 'theme/app_theme.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AppDataService.instance.initOfflineAndConnectivity();
  if (FirebaseAuth.instance.currentUser != null) {
    await AppDataService.instance.loadCurrentUser();
    AppDataService.instance.touchActiveHeartbeat();
  }
  runApp(const ReunionUserApp());
}

class ReunionUserApp extends StatefulWidget {
  const ReunionUserApp({super.key});

  @override
  State<ReunionUserApp> createState() => _ReunionUserAppState();
}

class _ReunionUserAppState extends State<ReunionUserApp> with WidgetsBindingObserver {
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
    if (state == AppLifecycleState.resumed && FirebaseAuth.instance.currentUser != null) {
      AppDataService.instance.touchActiveHeartbeat();
      AppDataService.instance.flushOfflineOutbox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        final theme = ThemeController.instance;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: '10B',
          theme: ThemeData(
            useMaterial3: true,
            brightness: theme.isDark ? Brightness.dark : Brightness.light,
            colorSchemeSeed: theme.isDark ? const Color(0xFF10B981) : theme.primary,
          ),
          home: FirebaseAuth.instance.currentUser != null
              ? const MainShell()
              : const WelcomeScreen(),
        );
      },
    );
  }
}
